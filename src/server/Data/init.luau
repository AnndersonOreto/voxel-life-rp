--!strict
-- Perfis de dados (ProfileStore) em três escopos:
--   global  → do jogador, vale em todas as cidades (Cash, VIP, horas globais, staff, punições, compras)
--   player  → do jogador numa cidade e temporada (money, nível, inventário, profissão...)
--   city    → estado da cidade (imóveis, empresas, Tesouro, leis, eleições, estoque)
--
-- Bloqueio de sessão: a ProfileStore garante que um perfil só fica aberto num servidor.
-- Se outro servidor tomar a sessão, o jogador é desconectado aqui (os dados seguem lá).
-- Salvamento: a cada 5 minutos, ao sair e ao fechar o servidor (feito pela ProfileStore);
-- cada gravação vira uma versão que o Roblox guarda por 30 dias (base do rollback).
--
-- Cada módulo declara DataSchema no manifesto (veja Schema.luau) e recebe em ctx.data
-- só a própria seção de cada perfil.
--
-- Operações com quem não está aqui (VOX-11): ctx.data.sendAsync manda uma mudança para a
-- seção do módulo no perfil de qualquer jogador: online aqui (aplica na hora), em outro
-- servidor (caixa de entrada do perfil + aviso ao vivo pela ProfileStore/MessagingService)
-- ou offline (fica na caixa de entrada e é aplicada quando o perfil abrir). A escrita na
-- caixa de entrada é atômica e respeita o bloqueio de sessão. Toda operação tem um ID:
-- repetir o mesmo ID não aplica duas vezes. ctx.data.transactAsync junta várias operações
-- (comprador e vendedor) e desfaz as já feitas se uma falhar.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Logger = require(ReplicatedStorage.Shared.Core.Logger)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Keys = require(script.Keys)
local Schema = require(script.Schema)

type Scope = Keys.Scope
type Logger = Types.Logger

local DataService = {}

-- Quanto esperar a última gravação ao liberar um jogador (troca de cidade, rollback).
DataService.RELEASE_TIMEOUT = 20
-- IDs de operações aplicadas: por quanto tempo e quantos guardar em cada perfil.
DataService.OPS_KEEP_SECONDS = 60 * 60 * 24 * 60
DataService.OPS_MAX = 1000
-- Avisos guardados para quando o jogador entrar (os mais antigos saem).
DataService.NOTICES_MAX = 30
-- Tentativas de desfazer uma operação de uma transação que falhou.
DataService.UNDO_ATTEMPTS = 3

-- Uma "loja" no formato da ProfileStore (ProfileStore.New(nome), o .Mock dela ou um falso).
export type StoreFactory = (storeName: string) -> any

export type Options = {
	-- De onde vêm as lojas. Padrão: a ProfileStore de verdade.
	stores: StoreFactory?,
	-- Cidade deste servidor. nil = sem dados de cidade (Lobby).
	city: { id: string, season: number }?,
	log: Logger?,
	-- Os testes trocam o serviço de jogadores por um falso.
	players: any?,
	-- os.time (para os IDs de operações e avisos). Os testes trocam.
	clock: (() -> number)?,
	-- Gerador de IDs de operação. Padrão: HttpService:GenerateGUID.
	newId: (() -> string)?,
}

-- Um aviso para o jogador ("Sua casa foi vendida por $X"): chave de texto e variáveis.
export type Notice = { key: string, args: { [string]: any }? }

-- Opções de sendAsync.
export type SendOptions = {
	-- ID único da operação. Repetir o mesmo ID não aplica de novo. Padrão: um novo.
	id: string?,
	-- Aviso mostrado ao jogador quando a operação for aplicada (na hora, se ele estiver
	-- online, ou quando entrar).
	notice: Notice?,
	-- Outra cidade (só no escopo "player"). Padrão: a deste servidor.
	city: CityRef?,
}

-- Uma cidade numa temporada.
export type CityRef = { id: string, season: number }

-- Um passo de transactAsync.
export type Step = {
	scope: Scope,
	userId: number,
	body: any,
	-- Corpo que desfaz este passo, se um passo seguinte falhar.
	undo: any?,
	notice: Notice?,
}

export type StartOptions = {
	-- Texto no idioma do jogador (para a mensagem de desconexão).
	text: ((key: string, player: any) -> string)?,
}

type Session = {
	player: any,
	profiles: { [Scope]: any },
	failed: { [Scope]: { [string]: string } },
	ready: boolean,
	left: boolean,
	releasing: boolean,
}

local function defaultStores(): StoreFactory
	local packages = ServerScriptService:WaitForChild("ServerPackages", 10)
	local module = packages and packages:FindFirstChild("ProfileStore")
	if module == nil then
		error(
			"ProfileStore não encontrada em ServerScriptService.ServerPackages: rode wally install e reinicie o rojo serve",
			0
		)
	end
	local ProfileStore = require(module) :: any
	local cache: { [string]: any } = {}
	return function(storeName: string): any
		local store = cache[storeName]
		if store == nil then
			store = ProfileStore.New(storeName)
			cache[storeName] = store
		end
		return store
	end
end

-- Espera um sinal com limite de tempo. Devolve true se ele disparou.
local function waitSignal(signal: any, timeout: number): boolean
	local fired = false
	local thread = coroutine.running()
	local connection
	connection = signal:Connect(function()
		if not fired then
			fired = true
			connection:Disconnect()
			task.spawn(thread, true)
		end
	end)
	task.delay(timeout, function()
		if not fired then
			fired = true
			connection:Disconnect()
			task.spawn(thread, false)
		end
	end)
	return coroutine.yield()
end

function DataService.new(options: Options?)
	local opts: Options = options or {}
	local log = opts.log or Logger.new("Data")
	local clock = opts.clock or os.time
	local newId = opts.newId or function(): string
		return HttpService:GenerateGUID(false)
	end
	local storeFor = opts.stores or defaultStores()
	local city = opts.city
	local playerService = opts.players or Players

	local self = {
		log = log,
		city = city,
		schemas = {} :: { [string]: Schema.DataSchema },
		sessions = {} :: { [any]: Session },
		-- (player) quando os perfis do jogador ficam prontos.
		playerReady = Signal.new(),
		-- () quando o estado da cidade fica pronto.
		cityReady = Signal.new(),
		cityProfile = nil :: any,
		cityFailed = {} :: { [string]: string },
		-- Quem trata as mensagens de cada módulo (ctx.data.onMessage).
		handlers = {} :: { [string]: (player: any, section: any, body: any, scope: Scope) -> any },
		-- (player, notice) quando há um aviso para um jogador online aqui.
		noticed = Signal.new(),
		-- Transações que falharam e não puderam ser totalmente desfeitas (para a staff).
		unfinished = {} :: { any },
		started = false,
		closed = false,
		textOf = function(key: string, _player: any): string
			return key
		end,
	}

	local function scopesInUse(): { Scope }
		local list = { "global" :: Scope }
		if city then
			table.insert(list, "player")
		end
		return list
	end

	local function locate(scope: Scope, userId: number?, cityId: string?, season: number?): (string, string)
		local cityName = cityId or (city and city.id)
		local citySeason = season or (city and city.season)
		return Keys.locate(scope, userId, cityName, citySeason)
	end

	local function prepare(profile: any, scope: Scope, label: string): { [string]: string }
		local root, outcome = Schema.prepare(profile.Data, scope, self.schemas)
		profile.Data = root
		for _, note in outcome.notes do
			log:info("%s: %s", label, note)
		end
		for _, problem in outcome.failed do
			log:error("%s: %s — o módulo fica sem esses dados até corrigir", label, problem)
		end
		return outcome.failed
	end

	-- Guarda o ID de uma operação aplicada e esquece os muito antigos.
	local function remember(root: any, id: string)
		local now = clock()
		root.ops[id] = now
		local count = 0
		local oldestId, oldestAt = nil, math.huge
		for key, at in root.ops do
			if now - at > DataService.OPS_KEEP_SECONDS then
				root.ops[key] = nil
			else
				count += 1
				if at < oldestAt then
					oldestId, oldestAt = key, at
				end
			end
		end
		if count > DataService.OPS_MAX and oldestId then
			root.ops[oldestId] = nil
		end
	end

	-- Guarda um aviso no perfil e, se o jogador estiver online aqui, avisa na hora.
	local function addNotice(player: any, root: any, notice: any, live: boolean)
		if type(notice) ~= "table" or type(notice.key) ~= "string" then
			return
		end
		local entry = { key = notice.key, args = notice.args, at = clock() }
		if live then
			self.noticed:Fire(player, entry)
			return
		end
		table.insert(root.notices, entry)
		while #root.notices > DataService.NOTICES_MAX do
			table.remove(root.notices, 1)
		end
	end

	-- Aplica uma operação na seção do módulo. Devolve:
	--   "applied"    aplicada agora
	--   "duplicate"  já tinha sido aplicada (mesmo ID)
	--   "rejected"   o módulo recusou (devolveu um texto com o motivo); não fica na fila
	--   "later"      o módulo não está pronto ou pediu para tentar depois; fica na fila
	local function applyOp(
		player: any,
		profile: any,
		scope: Scope,
		failed: { [string]: string },
		message: any,
		live: boolean
	): (string, string?)
		local root = profile.Data
		local id = message.id
		if type(id) == "string" and root.ops[id] then
			return "duplicate", nil
		end
		local name = message.module
		local handler = self.handlers[name]
		local section = root.modules[name]
		if handler == nil or section == nil or failed[name] then
			return "later", nil
		end
		local ok, result = pcall(handler, player, section, Schema.deepCopy(message.body), scope)
		if not ok then
			log:error("%s: erro ao tratar uma operação de %s: %s", name, tostring(player.Name), tostring(result))
			return "later", tostring(result)
		end
		if result == false then
			return "later", nil
		end
		if type(result) == "string" then
			return "rejected", result
		end
		if type(id) == "string" then
			remember(root, id)
		end
		addNotice(player, root, message.notice, live)
		return "applied", nil
	end

	-- Entrega uma mensagem da caixa de entrada do perfil (de ctx.data.sendAsync). Só sai
	-- da fila se foi aplicada, repetida ou recusada; senão fica para a próxima vez.
	local function deliver(
		player: any,
		profile: any,
		scope: Scope,
		failed: { [string]: string },
		message: any,
		processed: () -> (),
		live: boolean
	)
		if type(message) ~= "table" or type(message.module) ~= "string" then
			log:warn("mensagem sem módulo no perfil de %s (%s): descartada", tostring(player.Name), scope)
			processed()
			return
		end
		local status, reason = applyOp(player, profile, scope, failed, message, live)
		if status == "rejected" then
			log:warn(
				"%s recusou uma operação de %s (%s): %s",
				message.module,
				tostring(player.Name),
				tostring(message.id),
				tostring(reason)
			)
		end
		if status ~= "later" then
			processed()
		end
	end

	local function kick(player: any, key: string)
		local message = self.textOf(key, player)
		local ok, problem = pcall(function()
			player:Kick(message)
		end)
		if not ok then
			log:warn("não consegui desconectar %s: %s", tostring(player.Name), tostring(problem))
		end
	end

	-- Abre uma sessão sem deixar um erro da ProfileStore derrubar quem chamou.
	-- Devolve o perfil ou nil, e o erro (se houve).
	local function openSession(storeName: string, key: string, sessionOptions: any?): (any, string?)
		local store = storeFor(storeName)
		local ok, result = pcall(store.StartSessionAsync, store, key, sessionOptions)
		if not ok then
			return nil, tostring(result)
		end
		return result, nil
	end

	local function endSessions(session: Session)
		for _, profile in session.profiles do
			if profile:IsActive() then
				profile:EndSession()
			end
		end
	end

	-- Carrega os perfis de um jogador que entrou.
	local function load(player: any)
		local session: Session = {
			player = player,
			profiles = {},
			failed = {},
			ready = false,
			left = false,
			releasing = false,
		}
		self.sessions[player] = session
		local function cancelled(): boolean
			return session.left
		end
		for _, scope in scopesInUse() do
			local storeName, key = locate(scope, player.UserId)
			local profile, problem = openSession(storeName, key, { Cancel = cancelled })
			if profile == nil then
				if not session.left then
					log:error(
						"não consegui abrir os dados (%s) de %s%s",
						scope,
						tostring(player.Name),
						if problem then `: {problem}` else ""
					)
					kick(player, "core.data.loadFailed")
				end
				endSessions(session)
				if self.sessions[player] == session then
					self.sessions[player] = nil
				end
				return
			end
			session.profiles[scope] = profile
			profile:AddUserId(player.UserId)
			session.failed[scope] = prepare(profile, scope, `{player.Name} ({scope})`)
			local failed = session.failed[scope]
			profile:MessageHandler(function(message: any, processed: () -> ())
				deliver(player, profile, scope, failed, message, processed, session.ready)
			end)
			profile.OnSessionEnd:Connect(function()
				-- Outro servidor tomou a sessão, ou o rollback/limpeza da staff a encerrou.
				if not session.left and not session.releasing then
					log:warn("a sessão de dados de %s (%s) foi encerrada por fora", tostring(player.Name), scope)
					kick(player, "core.data.sessionEnded")
				end
			end)
		end
		if session.left then
			endSessions(session)
			return
		end
		session.ready = true
		log:info("dados de %s prontos", tostring(player.Name))
		self.playerReady:Fire(player)
		-- Avisos que chegaram enquanto ele estava fora.
		for _, profile in session.profiles do
			local waiting = profile.Data.notices
			profile.Data.notices = {}
			for _, entry in waiting do
				self.noticed:Fire(player, entry)
			end
		end
	end

	local function unload(player: any)
		local session = self.sessions[player]
		if session == nil then
			return
		end
		session.left = true
		self.sessions[player] = nil
		endSessions(session)
	end

	local function loadCity()
		if city == nil then
			return
		end
		local storeName, key = locate("city")
		while self.cityProfile == nil and not self.closed do
			local profile, problem = openSession(storeName, key)
			if profile and self.closed then
				profile:EndSession()
				return
			end
			if profile then
				self.cityFailed = prepare(profile, "city", `cidade {key}`)
				profile.OnSessionEnd:Connect(function()
					if self.cityProfile == profile then
						self.cityProfile = nil
						log:error("a sessão do estado da cidade %s foi encerrada por outro servidor", key)
					end
				end)
				self.cityProfile = profile
				log:info("estado da cidade %s pronto", key)
				self.cityReady:Fire()
				return
			end
			if problem and string.find(problem, "already loaded in this session", 1, true) then
				-- Erro de programação (dois serviços na mesma cidade no mesmo servidor): não adianta tentar de novo.
				log:error("o estado da cidade %s já está aberto neste servidor", key)
				return
			end
			log:error(
				"não consegui abrir o estado da cidade %s%s; tento de novo em 30 s",
				key,
				if problem then ` ({problem})` else ""
			)
			task.wait(30)
		end
	end

	-- Liga o serviço: carrega quem já está e quem entrar, e o estado da cidade.
	function self.start(startOptions: StartOptions?)
		assert(not self.started, "o serviço de dados já começou")
		self.started = true
		if startOptions and startOptions.text then
			self.textOf = startOptions.text
		end
		playerService.PlayerAdded:Connect(function(player: any)
			task.spawn(load, player)
		end)
		playerService.PlayerRemoving:Connect(unload)
		for _, player in playerService:GetPlayers() do
			if self.sessions[player] == nil then
				task.spawn(load, player)
			end
		end
		task.spawn(loadCity)
	end

	local function sessionFor(player: any): Session?
		local session = self.sessions[player]
		if session and session.ready and not session.left then
			return session
		end
		return nil
	end

	-- Encerra o serviço: grava e solta todos os perfis abertos (jogadores e cidade), sem
	-- desconectar ninguém. O jogo não precisa (a ProfileStore grava ao fechar o servidor);
	-- serve para os testes simularem um servidor que fechou.
	function self.close()
		self.closed = true
		for player in self.sessions do
			self.releaseAsync(player)
		end
		local profile = self.cityProfile
		if profile and profile:IsActive() then
			local done = profile.OnAfterSave
			self.cityProfile = nil
			profile:EndSession()
			waitSignal(done, DataService.RELEASE_TIMEOUT)
		end
	end

	-- Libera o perfil da cidade e espera a última gravação (o restart, antes do servidor
	-- novo da mesma cidade abrir). Os módulos param de ver os dados da cidade aqui.
	function self.releaseCityAsync(): boolean
		local profile = self.cityProfile
		if profile == nil or not profile:IsActive() then
			return true
		end
		local done = profile.OnAfterSave
		self.cityProfile = nil
		profile:EndSession()
		return waitSignal(done, DataService.RELEASE_TIMEOUT)
	end

	-- Libera os perfis de um jogador e espera a última gravação (antes de trocar de cidade).
	function self.releaseAsync(player: any): boolean
		local session = self.sessions[player]
		if session == nil then
			return true
		end
		session.releasing = true
		local saved = true
		for _, profile in session.profiles do
			if profile:IsActive() then
				local done = profile.OnAfterSave
				profile:EndSession()
				saved = waitSignal(done, DataService.RELEASE_TIMEOUT) and saved
			end
		end
		session.left = true
		self.sessions[player] = nil
		return saved
	end

	-- A parte de um módulo: o que vai em ctx.data.
	function self.forModule(name: string, schema: any)
		local problem = Schema.validate(schema)
		if problem then
			error(problem, 0)
		end
		if schema then
			self.schemas[name] = schema
		end

		local function declared(scope: Scope)
			if schema == nil or schema[scope] == nil then
				error(`{name} não declarou DataSchema.{scope}`, 3)
			end
		end

		local function section(session: Session?, scope: Scope): any
			if session == nil then
				return nil
			end
			local profile = session.profiles[scope]
			local failed = session.failed[scope]
			if profile == nil or not profile:IsActive() or (failed and failed[name]) then
				return nil
			end
			return profile.Data.modules[name]
		end

		-- A cidade pedida, se não é a deste servidor. Os dados globais não são de cidade nenhuma.
		local function elsewhere(scope: Scope, other: CityRef?): CityRef?
			if scope == "global" or other == nil then
				return nil
			elseif city and other.id == city.id and other.season == city.season then
				return nil
			end
			return other
		end

		local api = {}

		-- Seção do módulo no perfil do jogador nesta cidade (nil se ainda não carregou).
		function api.player(player: any): any
			declared("player")
			return section(sessionFor(player), "player")
		end

		-- Seção do módulo no perfil global do jogador.
		function api.global(player: any): any
			declared("global")
			return section(sessionFor(player), "global")
		end

		-- Seção do módulo no estado da cidade.
		function api.city(): any
			declared("city")
			local profile = self.cityProfile
			if profile == nil or not profile:IsActive() or self.cityFailed[name] then
				return nil
			end
			return profile.Data.modules[name]
		end

		function api.isReady(player: any): boolean
			return sessionFor(player) ~= nil
		end

		-- Espera os dados do jogador (até timeout segundos). Devolve se ficaram prontos.
		function api.waitForPlayer(player: any, timeout: number?): boolean
			local limit = os.clock() + (timeout or 60)
			while sessionFor(player) == nil and os.clock() < limit do
				if self.sessions[player] == nil and player.Parent == nil then
					return false
				end
				task.wait(0.1)
			end
			return sessionFor(player) ~= nil
		end

		-- Chama fn(player) para quem já está pronto e para quem ficar pronto depois.
		function api.onPlayerReady(fn: (player: any) -> ())
			local connection = self.playerReady:Connect(fn)
			for player, session in self.sessions do
				if session.ready and not session.left then
					task.spawn(fn, player)
				end
			end
			return connection
		end

		-- Chama fn() quando o estado da cidade estiver pronto (na hora, se já estiver).
		function api.onCityReady(fn: () -> ())
			local connection = self.cityReady:Connect(fn)
			if self.cityProfile then
				task.spawn(fn)
			end
			return connection
		end

		-- Lê (só leitura) a seção do módulo no perfil de qualquer jogador, online aqui ou
		-- offline: uma cópia, já no formato atual (padrões e migrações), e os corpos das
		-- operações deste módulo que ainda esperam na fila do perfil (sendAsync para quem
		-- estava offline), e se ele está com o perfil aberto em algum servidor agora (online).
		-- other: o perfil dele em outra cidade (escopo "player").
		-- Devolve (nil, {}, false) se o jogador nunca jogou; erro se o banco falhar.
		function api.peekAsync(scope: Scope, userId: number, other: CityRef?): (any, { any }, boolean)
			declared(scope)
			if scope == "city" then
				error("peekAsync lê só os perfis dos jogadores", 2)
			end
			local away = elsewhere(scope, other)
			for player, session in self.sessions do
				if player.UserId == userId and not session.left and away == nil then
					local live = section(session, scope)
					if live then
						return Schema.deepCopy(live), {}, true
					end
				end
			end
			local storeName, key = locate(scope, userId, away and away.id, away and away.season)
			local view = storeFor(storeName):GetAsync(key)
			if view == nil or view.Data == nil then
				return nil, {}, false
			end
			-- Sessão aberta em outro servidor (a ProfileStore marca ao abrir e tira ao fechar).
			local online = (view :: any).Session ~= nil
			-- A fila de mensagens da ProfileStore (campo interno da versão 1.0.3).
			local pending = {}
			for _, update in (view :: any).global_updates or {} do
				local queued = type(update) == "table" and update[2]
				if type(queued) == "table" and queued.module == name then
					table.insert(pending, Schema.deepCopy(queued.body))
				end
			end
			local root, outcome = Schema.prepare(Schema.deepCopy(view.Data), scope, { [name] = schema })
			if outcome.failed[name] then
				return nil, pending, online
			end
			return root.modules[name], pending, online
		end

		-- Lê (só leitura) a seção do módulo no estado de uma cidade: uma cópia. nil se ela ainda
		-- não tem dados; erro se o banco falhar.
		function api.peekCityAsync(other: CityRef?): any
			declared("city")
			local away = elsewhere("player", other)
			if away == nil then
				local live = api.city()
				return if live then Schema.deepCopy(live) else nil
			end
			local storeName, key = locate("city", nil, away.id, away.season)
			local view = storeFor(storeName):GetAsync(key)
			if view == nil or view.Data == nil then
				return nil
			end
			local root, outcome = Schema.prepare(Schema.deepCopy(view.Data), "city", { [name] = schema })
			return if outcome.failed[name] then nil else root.modules[name]
		end

		-- Trata as mensagens mandadas por sendAsync: fn(player, seção, corpo, escopo).
		-- Devolva false para deixar a mensagem na fila (tenta de novo depois).
		function api.onMessage(fn: (player: any, section: any, body: any, scope: Scope) -> boolean?)
			self.handlers[name] = fn
		end

		-- Manda uma operação para a seção do módulo no perfil de um jogador: online aqui
		-- (aplica na hora), em outro servidor (chega ao vivo) ou offline (chega quando o
		-- perfil abrir). scope: "global" ou "player" (desta cidade, ou de sendOptions.city).
		-- O onMessage do módulo devolve: nada/true = aplicada; false = tentar depois;
		-- um texto = recusada (o motivo). Recusa só é vista na hora se o jogador estiver aqui.
		-- Devolve (entregue ou guardada?, problema, id da operação).
		function api.sendAsync(
			scope: Scope,
			userId: number,
			body: any,
			sendOptions: SendOptions?
		): (boolean, string?, string)
			declared(scope)
			if scope == "city" then
				error("sendAsync não manda mensagens para o estado da cidade", 2)
			end
			local bodyProblem = Schema.jsonProblem(body, "mensagem")
				or (sendOptions and sendOptions.notice and Schema.jsonProblem(sendOptions.notice, "aviso"))
			if bodyProblem then
				error(bodyProblem, 2)
			end
			if self.handlers[name] == nil then
				error(`{name} não tem onMessage para tratar a mensagem`, 2)
			end
			local message = {
				module = name,
				body = body,
				id = (sendOptions and sendOptions.id) or newId(),
				notice = sendOptions and sendOptions.notice,
			}
			local away = elsewhere(scope, sendOptions and sendOptions.city)
			for player, session in self.sessions do
				if player.UserId == userId and session.ready and not session.left and away == nil then
					local profile = session.profiles[scope]
					if profile and profile:IsActive() then
						local status, reason = applyOp(player, profile, scope, session.failed[scope], message, true)
						if status == "applied" or status == "duplicate" then
							return true, nil, message.id
						end
						if status == "rejected" then
							return false, reason, message.id
						end
					end
					break
				end
			end
			local storeName, key = locate(scope, userId, away and away.id, away and away.season)
			local store = storeFor(storeName)
			local ok, result = pcall(store.MessageAsync, store, key, message)
			if not ok then
				return false, tostring(result), message.id
			end
			if result == false then
				return false, "o banco de dados não aceitou a mensagem agora", message.id
			end
			return true, nil, message.id
		end

		-- Várias operações que valem juntas (ex.: tirar do comprador e dar ao vendedor).
		-- Aplica na ordem; se uma falhar, desfaz as anteriores com o undo de cada uma.
		-- Ponha primeiro o passo que pode ser recusado (o de quem está aqui, ex.: o saldo
		-- do comprador): passos de quem está offline só são aplicados depois e não podem
		-- ser recusados na hora. Devolve (deu certo?, problema, id da transação).
		function api.transactAsync(steps: { Step }, transactionId: string?): (boolean, string?, string)
			local tx = transactionId or newId()
			for index, step in steps do
				local ok, stepProblem =
					api.sendAsync(step.scope, step.userId, step.body, { id = `{tx}:{index}`, notice = step.notice })
				if not ok then
					log:warn("%s: transação %s falhou no passo %d: %s", name, tx, index, tostring(stepProblem))
					local pending = {}
					for back = index - 1, 1, -1 do
						local done = steps[back]
						if done.undo == nil then
							table.insert(pending, back)
							continue
						end
						local undone = false
						for _ = 1, DataService.UNDO_ATTEMPTS do
							undone = api.sendAsync(done.scope, done.userId, done.undo, { id = `{tx}:{back}:undo` })
							if undone then
								break
							end
						end
						if not undone then
							table.insert(pending, back)
						end
					end
					if #pending > 0 then
						log:error(
							"%s: transação %s ficou pela metade (passos sem desfazer: %s)",
							name,
							tx,
							table.concat(pending, ", ")
						)
						table.insert(self.unfinished, {
							module = name,
							id = tx,
							failedStep = index,
							pending = pending,
							problem = stepProblem,
							at = clock(),
						})
					end
					return false, stepProblem, tx
				end
			end
			return true, nil, tx
		end

		-- Grava agora (ex.: logo depois de uma compra com Robux).
		-- Grava e solta os dados do jogador aqui, esperando a gravação (true se gravou). Só
		-- para quem vai levar o jogador a outro servidor (ex.: o restart da cidade): depois
		-- disso, nenhum módulo vê mais os dados dele neste servidor.
		function api.releaseAsync(player: any): boolean
			return self.releaseAsync(player)
		end

		-- O mesmo para o perfil da cidade (o restart, antes do servidor novo abrir).
		function api.releaseCityAsync(): boolean
			return self.releaseCityAsync()
		end

		function api.saveNow(player: any)
			local session = sessionFor(player)
			if session then
				for _, profile in session.profiles do
					profile:Save()
				end
			end
		end

		-- Grava e espera até a seção gravada no banco passar em check(seção). É a prova de que a
		-- mudança não se perde (compra com Robux). false: não gravou dentro do tempo.
		function api.savedAsync(player: any, scope: Scope, check: (stored: any) -> boolean, timeout: number?): boolean
			declared(scope)
			local session = self.sessions[player]
			local profile = session and session.profiles[scope]
			if profile == nil then
				return false
			end
			local function saved(): boolean
				local root = profile.LastSavedData
				local stored = root and root.modules and root.modules[name]
				return stored ~= nil and check(stored)
			end
			local limit = os.clock() + (timeout or 60)
			if not saved() and profile:IsActive() then
				profile:Save()
			end
			while not saved() do
				local left = limit - os.clock()
				if left <= 0 then
					return false
				end
				-- Se o jogador sair agora, a última gravação também conta.
				waitSignal(profile.OnAfterSave, math.min(left, 5))
			end
			return true
		end

		return table.freeze(api)
	end

	-- Ferramentas da staff (usadas pelos comandos /data no motor de comandos).
	local admin = {}

	-- Perfil aberto aqui, se houver.
	local function liveProfile(scope: Scope, userId: number?, cityId: string?, season: number?): any
		if scope == "city" then
			local profile = self.cityProfile
			if profile and city and (cityId or city.id) == city.id and (season or city.season) == city.season then
				return profile
			end
			return nil
		end
		if cityId and city and cityId ~= city.id then
			return nil
		end
		for player, session in self.sessions do
			if player.UserId == userId and session.profiles[scope] then
				return session.profiles[scope]
			end
		end
		return nil
	end

	local function onlinePlayer(userId: number?): any
		for player in self.sessions do
			if player.UserId == userId then
				return player
			end
		end
		return nil
	end

	-- Dados de um perfil (cópia), de quem está online aqui ou direto do banco.
	function admin.inspectAsync(scope: Scope, userId: number?, cityId: string?, season: number?)
		local live = liveProfile(scope, userId, cityId, season)
		if live then
			return { data = Schema.deepCopy(live.Data), here = true, session = live.Session }
		end
		local storeName, key = locate(scope, userId, cityId, season)
		local view = storeFor(storeName):GetAsync(key)
		if view == nil then
			return nil
		end
		return { data = Schema.deepCopy(view.Data), here = false, session = view.Session }
	end

	-- Últimas versões salvas (mais nova primeiro): { version, time }.
	function admin.versionsAsync(scope: Scope, userId: number?, cityId: string?, season: number?, limit: number?)
		local storeName, key = locate(scope, userId, cityId, season)
		local query = storeFor(storeName):VersionQuery(key, Enum.SortDirection.Descending)
		local list = {}
		for _ = 1, limit or 10 do
			local view = query:NextAsync()
			if view == nil then
				break
			end
			table.insert(list, {
				version = view.KeyInfo and view.KeyInfo.Version,
				time = view.KeyInfo and math.floor(view.KeyInfo.UpdatedTime / 1000),
			})
		end
		return list
	end

	-- Grava agora os perfis de um jogador online aqui e devolve a versão de cada escopo.
	function admin.snapshotAsync(player: any): { [string]: string }?
		local session = sessionFor(player)
		if session == nil then
			return nil
		end
		local versions = {}
		for scope, profile in session.profiles do
			local done = profile.OnAfterSave
			profile:Save()
			if waitSignal(done, DataService.RELEASE_TIMEOUT) and profile.KeyInfo then
				versions[scope] = profile.KeyInfo.Version
			end
		end
		return versions
	end

	-- Troca o perfil atual por outro conteúdo (versão antiga ou zerado). Quem estiver
	-- online aqui é desconectado antes; em outro servidor, na próxima gravação de lá.
	local function overwriteAsync(
		scope: Scope,
		userId: number?,
		cityId: string?,
		season: number?,
		version: string?,
		kickKey: string
	): (boolean, string?)
		if scope == "city" and liveProfile("city", nil, cityId, season) then
			return false, "o estado desta cidade está aberto neste servidor; faça isso com a cidade em manutenção"
		end
		local player = if scope ~= "city" then onlinePlayer(userId) else nil
		if player then
			-- Primeiro grava e solta os perfis, depois desconecta.
			local released = self.releaseAsync(player)
			kick(player, kickKey)
			if not released then
				return false, "a última gravação do jogador não terminou; tente de novo"
			end
		end
		local storeName, key = locate(scope, userId, cityId, season)
		local view = storeFor(storeName):GetAsync(key, version)
		if view == nil then
			return false, if version then `versão não encontrada: {version}` else "perfil não encontrado"
		end
		if version == nil then
			view.Data = {}
		end
		view:SetAsync()
		log:warn(
			"staff: %s do perfil %s/%s (%s)",
			if version then "rollback" else "limpeza",
			storeName,
			key,
			version or "zerado"
		)
		return true, nil
	end

	function admin.rollbackAsync(scope: Scope, userId: number?, version: string, cityId: string?, season: number?)
		return overwriteAsync(scope, userId, cityId, season, version, "core.data.restored")
	end

	function admin.wipeAsync(scope: Scope, userId: number?, cityId: string?, season: number?)
		return overwriteAsync(scope, userId, cityId, season, nil, "core.data.wiped")
	end

	-- Situação dos dados de um jogador online aqui.
	-- Transações que falharam e não puderam ser desfeitas neste servidor (para a staff).
	function admin.unfinished(): { any }
		return table.clone(self.unfinished)
	end

	function admin.status(player: any)
		local session = self.sessions[player]
		if session == nil then
			return { loaded = false }
		end
		local failed = {}
		for scope, modules in session.failed do
			for name, problem in modules do
				table.insert(failed, `{scope}/{name}: {problem}`)
			end
		end
		table.sort(failed)
		return { loaded = session.ready, failed = failed }
	end

	self.admin = table.freeze(admin)

	return self
end

return DataService
