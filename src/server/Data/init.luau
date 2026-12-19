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
		handlers = {} :: { [string]: (player: any, section: any, body: any, scope: Scope) -> boolean? },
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

	-- Entrega uma mensagem (de ctx.data.sendAsync) à seção do módulo. Só marca como
	-- processada se o módulo a tratou; senão ela fica na fila do perfil para a próxima vez.
	local function deliver(
		player: any,
		profile: any,
		scope: Scope,
		failed: { [string]: string },
		message: any,
		processed: () -> ()
	)
		if type(message) ~= "table" or type(message.module) ~= "string" then
			log:warn("mensagem sem módulo no perfil de %s (%s): descartada", tostring(player.Name), scope)
			processed()
			return
		end
		local name = message.module
		local handler = self.handlers[name]
		local section = profile.Data.modules[name]
		if handler == nil or section == nil or failed[name] then
			return
		end
		local ok, result = pcall(handler, player, section, message.body, scope)
		if not ok then
			log:error("%s: erro ao tratar uma mensagem de %s: %s", name, tostring(player.Name), tostring(result))
		elseif result ~= false then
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
				deliver(player, profile, scope, failed, message, processed)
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

		-- Trata as mensagens mandadas por sendAsync: fn(player, seção, corpo, escopo).
		-- Devolva false para deixar a mensagem na fila (tenta de novo depois).
		function api.onMessage(fn: (player: any, section: any, body: any, scope: Scope) -> boolean?)
			self.handlers[name] = fn
		end

		-- Manda uma mudança para a seção do módulo no perfil de um jogador, online aqui,
		-- em outro servidor ou offline (chega quando o perfil abrir). scope: "global" ou
		-- "player" (desta cidade). Devolve se a mensagem foi entregue ou guardada.
		function api.sendAsync(scope: Scope, userId: number, body: any): (boolean, string?)
			declared(scope)
			if scope == "city" then
				error("sendAsync não manda mensagens para o estado da cidade", 2)
			end
			local bodyProblem = Schema.jsonProblem(body, "mensagem")
			if bodyProblem then
				error(bodyProblem, 2)
			end
			if self.handlers[name] == nil then
				error(`{name} não tem onMessage para tratar a mensagem`, 2)
			end
			for player, session in self.sessions do
				if player.UserId == userId and session.ready and not session.left then
					local profile = session.profiles[scope]
					local own = section(session, scope)
					if profile and own then
						local ok, result = pcall(self.handlers[name], player, own, Schema.deepCopy(body), scope)
						if not ok then
							return false, tostring(result)
						end
						if result ~= false then
							return true, nil
						end
					end
					break
				end
			end
			local storeName, key = locate(scope, userId)
			local store = storeFor(storeName)
			local ok, result = pcall(store.MessageAsync, store, key, { module = name, body = body })
			if not ok then
				return false, tostring(result)
			end
			if result == false then
				return false, "o banco de dados não aceitou a mensagem agora"
			end
			return true, nil
		end

		-- Grava agora (ex.: logo depois de uma compra com Robux).
		function api.saveNow(player: any)
			local session = sessionFor(player)
			if session then
				for _, profile in session.profiles do
					profile:Save()
				end
			end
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
