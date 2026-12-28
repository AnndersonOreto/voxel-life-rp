--!strict
-- Ajudantes para os testes dos módulos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Interaction = require(ReplicatedStorage.Shared.Core.Interaction)
local Localization = require(ReplicatedStorage.Shared.Core.Localization)
local Logger = require(ReplicatedStorage.Shared.Core.Logger)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Resolver = require(ServerScriptService.Server.Permissions.Resolver)
local Schema = require(ServerScriptService.Server.Data.Schema)

local Helpers = {}

-- Carrega uma cópia nova de um ModuleScript. Use para módulos com estado (como os runtimes),
-- para o teste não mexer no módulo que o jogo está usando nem herdar estado de outro teste.
function Helpers.requireFresh(moduleScript: ModuleScript): any
	local copy = moduleScript:Clone()
	copy.Name = `{moduleScript.Name}__teste`
	copy.Parent = moduleScript.Parent -- mantém os require relativos (script.Parent) funcionando
	local ok, result = pcall(require, copy)
	copy:Destroy()
	if not ok then
		error(result, 2)
	end
	return result
end

export type FakeNet = {
	handlers: { [string]: (...any) -> ...any },
	listeners: { [string]: (...any) -> () },
	fired: { { any } }, -- { nome, jogador, ... } de fire()
	firedAll: { { any } }, -- { nome, ... } de fireAll()
	handle: (self: FakeNet, name: string, handler: (...any) -> ...any) -> (),
	on: (self: FakeNet, name: string, handler: (...any) -> ()) -> (),
	fire: (self: FakeNet, name: string, ...any) -> (),
	fireAll: (self: FakeNet, name: string, ...any) -> (),
	invoke: (self: FakeNet, name: string, ...any) -> ...any,
}

-- Um ctx.net falso: guarda os handlers registrados e o que o módulo enviou.
-- Para simular o cliente: net.handlers.NomeDoRemote(jogadorFalso, ...).
function Helpers.makeNet(): FakeNet
	local net = {
		handlers = {},
		listeners = {},
		fired = {},
		firedAll = {},
	} :: FakeNet
	function net.handle(self: FakeNet, name: string, handler: (...any) -> ...any)
		self.handlers[name] = handler
	end
	function net.on(self: FakeNet, name: string, handler: (...any) -> ())
		self.listeners[name] = handler
	end
	function net.fire(self: FakeNet, name: string, ...: any)
		table.insert(self.fired, { name, ... })
	end
	function net.fireAll(self: FakeNet, name: string, ...: any)
		table.insert(self.firedAll, { name, ... })
	end
	function net.invoke(self: FakeNet, name: string, ...: any): ...any
		local handler = self.handlers[name]
		assert(handler, `FakeNet: nenhum handler para {name}`)
		return handler(...)
	end
	return net
end

-- Um ctx completo para chamar init/start de um módulo nos testes.
-- overrides troca qualquer campo (ex.: { config = {...}, getModule = function(nome) ... end }).
-- Os textos vêm dos arquivos de idioma do jogo (src/shared/Lang).
function Helpers.makeContext(manifest: Types.Manifest, overrides: { [string]: any }?): Types.Context & { net: FakeNet }
	local config = table.clone(manifest.Config or {})
	local texts = Localization.contextFunctions(Localization.new(Text.load(ReplicatedStorage.Shared.Lang)))
	local ctx = {
		name = manifest.name,
		side = "Server",
		manifest = manifest,
		config = config,
		configChanged = Signal.new(),
		log = Logger.new(manifest.name),
		net = Helpers.makeNet(),
		getModule = function(name: string): any
			error(`getModule("{name}") não foi preparado neste teste`)
		end,
		text = texts.text,
		plural = texts.plural,
		language = texts.language,
		languageChanged = texts.languageChanged,
		data = Helpers.fakeData(manifest.DataSchema),
		perms = Helpers.fakePerms(),
		guard = Helpers.fakeGuard(),
		commands = Helpers.fakeCommands(),
		chat = Helpers.fakeChat(),
		interact = Helpers.fakeInteract(),
		hud = Helpers.fakeHud(),
		phone = Helpers.fakePhone(),
		setLanguage = function(player: any, language: string)
			player.Language = language
			texts.languageChanged:Fire(player, language)
		end,
		purchases = Helpers.fakePurchases(),
	}
	local writable: any = ctx
	for key, value in overrides or {} do
		writable[key] = value
	end
	return writable
end

-- Uma fonte de configuração falsa para o Loader (no lugar do LiveConfig).
--   local source = Helpers.fakeConfigSource({ Economy = { salary = 200 } })
--   source.data.Economy = { salary = 300 }; source.changed:Fire()   -- "publicou" um ajuste
function Helpers.fakeConfigSource(initial: { [string]: any }?): any
	local source = { data = initial or {}, changed = Signal.new(), refreshes = 0 }
	function source.read(name: string): any
		return source.data[name]
	end
	function source.setLocal(name: string, key: string, value: any)
		source.data[name] = source.data[name] or {}
		source.data[name][key] = value
		source.changed:Fire()
	end
	function source.clearLocal(name: string, key: string?)
		if key and source.data[name] then
			source.data[name][key] = nil
		else
			source.data[name] = nil
		end
		source.changed:Fire()
	end
	function source.refresh()
		source.refreshes += 1
		source.changed:Fire()
	end
	return source
end

-- Dados salvos falsos para ctx.data: cada jogador começa com os padrões do DataSchema,
-- tudo em memória. Extras para o teste:
--   data.unready(player)  -- finge que os dados do jogador ainda não carregaram
--   data.saves[player]    -- quantas vezes saveNow foi chamado
--   data.deliver(scope, player, body) -- mensagem que esperava o jogador entrar: chega antes de
--                            ctx.data.player existir, só com a seção
function Helpers.fakeData(schema: any): any
	local sections: { [string]: { [any]: any } } = { player = {}, global = {} }
	local cityData = if schema and schema.city then Schema.deepCopy(schema.city) else nil
	local notReady: { [any]: boolean } = {}
	local data = { saves = {} :: { [any]: number }, ready = Signal.new() }

	local function sectionFor(scope: string, player: any): any
		if schema == nil or schema[scope] == nil then
			error(`o módulo não declarou DataSchema.{scope}`, 3)
		end
		if notReady[player] then
			return nil
		end
		local bucket = sections[scope]
		if bucket[player] == nil then
			bucket[player] = Schema.deepCopy(schema[scope])
		end
		return bucket[player]
	end

	function data.player(player: any): any
		return sectionFor("player", player)
	end
	function data.global(player: any): any
		return sectionFor("global", player)
	end
	function data.city(): any
		if schema == nil or schema.city == nil then
			error("o módulo não declarou DataSchema.city", 2)
		end
		return cityData
	end
	function data.isReady(player: any): boolean
		return not notReady[player]
	end
	function data.waitForPlayer(player: any): boolean
		return not notReady[player]
	end
	function data.onPlayerReady(fn: (player: any) -> ())
		return data.ready:Connect(fn)
	end
	function data.onCityReady(fn: () -> ())
		task.spawn(fn)
		return data.ready:Connect(function() end)
	end
	function data.saveNow(player: any)
		data.saves[player] = (data.saves[player] or 0) + 1
	end
	function data.unready(player: any)
		notReady[player] = true
	end
	-- releaseAsync/releaseCityAsync: data.released lista os jogadores soltos; data.cityReleased.
	data.released = {} :: { any }
	data.cityReleased = false
	function data.releaseAsync(player: any): boolean
		table.insert(data.released, player)
		notReady[player] = true
		return true
	end
	function data.releaseCityAsync(): boolean
		data.cityReleased = true
		return true
	end

	-- Operações (sendAsync/transactAsync): data.sent lista { scope, userId, body, options }.
	-- Quem estiver em data.online[userId] = player recebe na hora (no onMessage do módulo);
	-- os outros ficam só na lista, como se estivessem offline.
	data.sent = {} :: { any }
	data.online = {} :: { [number]: any }
	data.applied = {} :: { [string]: boolean }
	local handler: ((player: any, section: any, body: any, scope: string) -> any)? = nil
	local counter = 0
	function data.onMessage(fn: (player: any, section: any, body: any, scope: string) -> any)
		handler = fn
	end
	function data.sendAsync(scope: string, userId: number, body: any, options: any?): (boolean, string?, string)
		if data.sendFails then
			return false, "banco de dados fora (teste)", ""
		end
		counter += 1
		local id = (options and options.id) or `fake-{counter}`
		table.insert(data.sent, { scope = scope, userId = userId, body = body, options = options, id = id })
		local player = if options and options.city then nil else data.online[userId]
		if player == nil or data.applied[id] then
			return true, nil, id
		end
		assert(handler, "o módulo não tem onMessage")
		local result = handler(player, sectionFor(scope, player), Schema.deepCopy(body), scope)
		if type(result) == "string" then
			return false, result, id
		end
		data.applied[id] = true
		return true, nil, id
	end
	function data.deliver(scope: string, player: any, body: any): any
		local section = sectionFor(scope, player)
		notReady[player] = true
		assert(handler, "o módulo não tem onMessage")
		local result = handler(player, section, Schema.deepCopy(body), scope)
		notReady[player] = nil
		return result
	end
	-- peekAsync: a seção de quem está em data.online, senão a de data.stored[escopo][userId]
	-- (como se estivesse salva), senão nil (nunca jogou), mais os corpos mandados com
	-- sendAsync para quem estava offline, e se está online (data.online aqui, ou
	-- data.elsewhere[userId] = true em outro servidor). data.peekFails = true simula o banco fora
	-- (data.sendFails, no sendAsync). Outra cidade: data.cities[id] = { city = seção, player = { [userId] = seção } }.
	data.stored = { player = {}, global = {} } :: { [string]: { [number]: any } }
	data.peekFails = false
	data.sendFails = false
	data.cities = {} :: { [string]: any }
	data.elsewhere = {} :: { [number]: boolean }
	function data.peekCityAsync(other: any?): any
		if data.peekFails then
			error("banco de dados fora (teste)")
		end
		local found = if other then data.cities[other.id] and data.cities[other.id].city else cityData
		return if found then Schema.deepCopy(found) else nil
	end
	function data.peekAsync(scope: string, userId: number, other: any?): (any, { any }, boolean)
		if data.peekFails then
			error("banco de dados fora (teste)")
		end
		if other then
			local there = data.cities[other.id]
			local found = there and there.player and there.player[userId]
			return if found then Schema.deepCopy(found) else nil, {}, false
		end
		local player = data.online[userId]
		if player then
			return Schema.deepCopy(sectionFor(scope, player)), {}, true
		end
		local pending = {}
		for _, sent in data.sent do
			if sent.scope == scope and sent.userId == userId and not data.applied[sent.id] then
				table.insert(pending, Schema.deepCopy(sent.body))
			end
		end
		local stored = data.stored[scope][userId]
		if stored == nil and #pending > 0 and schema and schema[scope] then
			stored = schema[scope]
		end
		return if stored then Schema.deepCopy(stored) else nil, pending, data.elsewhere[userId] == true
	end
	function data.transactAsync(steps: { any }, transactionId: string?): (boolean, string?, string)
		counter += 1
		local tx = transactionId or `fake-tx-{counter}`
		for index, step in steps do
			local ok, problem =
				data.sendAsync(step.scope, step.userId, step.body, { id = `{tx}:{index}`, notice = step.notice })
			if not ok then
				for back = index - 1, 1, -1 do
					local done = steps[back]
					if done.undo ~= nil then
						data.sendAsync(done.scope, done.userId, done.undo, { id = `{tx}:{back}:undo` })
					end
				end
				return false, problem, tx
			end
		end
		return true, nil, tx
	end
	return data
end

-- Permissões falsas para ctx.perms: ninguém tem nada até o teste dar.
--   perms.grant(player, "eco.give")        -- dá uma permissão
--   perms.setLimit(player, "staff.mute.max", 60)
--   perms.roles[player]["pm.comandante"]   -- cargos ligados pelo módulo
function Helpers.fakePerms(): any
	local granted: { [any]: { [string]: boolean } } = {}
	local limits: { [any]: { [string]: number } } = {}
	local perms =
		{ roles = {} :: { [any]: { [string]: boolean } }, defined = {} :: { [string]: any }, changed = Signal.new() }
	function perms.grant(player: any, node: string)
		granted[player] = granted[player] or {}
		granted[player][node] = true
	end
	function perms.has(player: any, node: string): boolean
		return granted[player] ~= nil and granted[player][node] == true
	end
	function perms.setLimit(player: any, key: string, value: number)
		limits[player] = limits[player] or {}
		limits[player][key] = value
	end
	function perms.limit(player: any, key: string): number?
		return limits[player] and limits[player][key]
	end
	function perms.defineRole(name: string, definition: any)
		perms.defined[name] = definition
	end
	-- Cargo para rankAsync: perms.ranks[player ou userId] = { peso, dono? } (padrão { 0, false }).
	perms.ranks = {} :: { [any]: { any } }
	-- Grupos para groupsOf: perms.groups[player] = { "dono", "vip" } (padrão: só "default").
	perms.groups = {} :: { [any]: { string } }
	function perms.groupsOf(player: any): { string }
		return perms.groups[player] or { "default" }
	end
	function perms.rankAsync(target: any): (number?, boolean)
		local rank = perms.ranks[target]
		if rank == nil and type(target) ~= "number" then
			rank = perms.ranks[target.UserId]
		end
		if rank == false then
			return nil, false
		end
		rank = rank or { 0, false }
		return rank[1], rank[2] == true
	end
	function perms.outranksAsync(actor: any, target: any): boolean?
		local actorWeight, actorOwner = perms.rankAsync(actor)
		local targetWeight, targetOwner = perms.rankAsync(target)
		if actorWeight == nil or targetWeight == nil then
			return nil
		end
		return Resolver.outranks(actorWeight, actorOwner, targetWeight, targetOwner)
	end
	-- Grupos com fim: perms.expires[userId][grupo] = os.time do fim (0 = sem fim), no relógio
	-- perms.now. perms.extended lista { userId, grupo, segundos, opções }.
	perms.now = 0
	perms.expires = {} :: { [number]: { [string]: number? } }
	perms.extended = {} :: { any }
	function perms.expiresAt(player: any, group: string): number?
		local expires = perms.expires[player.UserId] and perms.expires[player.UserId][group]
		return if expires and (expires == 0 or expires > perms.now) then expires else nil
	end
	perms.online = {} :: { [number]: boolean }
	function perms.expiresAtAsync(userId: number, group: string): (number?, boolean)
		assert(not perms.peekFails, "banco de dados fora (teste)")
		return perms.expiresAt({ UserId = userId }, group), perms.online[userId] == true
	end
	function perms.extendAsync(userId: number, group: string, seconds: number?, options: any?): (boolean, string?)
		if perms.sendFails then
			return false, "banco de dados fora (teste)"
		end
		table.insert(perms.extended, { userId, group, seconds, options })
		local groups = perms.expires[userId] or {}
		perms.expires[userId] = groups
		if seconds == nil then
			groups[group] = nil
		elseif groups[group] ~= 0 then
			local expires = math.max(groups[group] or perms.now, perms.now) + seconds
			groups[group] = if expires > perms.now then expires else nil
		end
		return true, nil
	end
	function perms.setRole(player: any, name: string, on: boolean)
		perms.roles[player] = perms.roles[player] or {}
		perms.roles[player][name] = if on then true else nil
	end
	return perms
end

-- Comandos falsos para ctx.commands: o módulo registra com on() e o teste roda com run().
--   local replies = commands.run(player, "warn", { target = ..., reason = "..." })
--   replies = { { kind = "ok"|"info"|"error", key, args } } (raw: { kind, text })
function Helpers.fakeCommands(): any
	local commands = { handlers = {} :: { [string]: (call: any) -> () }, notified = {} :: { any } }
	function commands.on(path: string, fn: (call: any) -> ())
		commands.handlers[path] = fn
	end
	-- notified = { { permissão, chave, args } } avisados à staff.
	function commands.notify(permission: string, key: string, args: { [string]: any }?)
		table.insert(commands.notified, { permission, key, args or {} })
	end
	-- people = { [texto] = { userId, name, player? } }: quem resolveAsync acha.
	commands.people = {} :: { [string]: any }
	function commands.resolveAsync(text: string): (any, string?, any)
		local found = commands.people[text]
		if found then
			return found, nil, nil
		end
		return nil, "core.cmd.err.player", { value = text }
	end
	-- extra entra no call (ex.: { city = "geral-2" } como se viesse de -c).
	function commands.run(player: any, path: string, args: { [string]: any }?, extra: { [string]: any }?): { any }
		local handler = commands.handlers[path]
		assert(handler, `/{path} não foi registrado`)
		local replies = {}
		local function reply(kind: string)
			return function(key: string, replyArgs: { [string]: any }?)
				table.insert(replies, { kind = kind, key = key, args = replyArgs or {} })
			end
		end
		local call: { [string]: any } = {
			player = player,
			path = path,
			args = args or {},
			reply = reply("info"),
			ok = reply("ok"),
			fail = reply("error"),
			raw = function(text: string, kind: string?)
				table.insert(replies, { kind = kind or "info", text = text })
			end,
			text = function(key: string): string
				return key
			end,
		}
		for key, value in extra or {} do
			call[key] = value
		end
		handler(call)
		return replies
	end
	return commands
end

-- Guardas falsas para ctx.guard: tudo passa até o teste mandar o contrário.
--   guard.far[player] = true        -- near() devolve false para esse jogador
--   guard.flags                      -- { { player, kind, detail } } sinalizados
--   guard.cooldown segue a regra de verdade (por jogador e chave), com guard.now como relógio
function Helpers.fakeGuard(): any
	local guard = { far = {} :: { [any]: boolean }, flags = {} :: { any }, now = 0, teleports = {} :: { any } }
	local readyAt: { [any]: { [string]: number } } = {}
	function guard.near(player: any, _target: any, _maxDistance: number): boolean
		if guard.far[player] then
			table.insert(guard.flags, { player, "distance", "longe" })
			return false
		end
		return true
	end
	function guard.cooldown(player: any, key: string, seconds: number): boolean
		local byPlayer = readyAt[player] or {}
		readyAt[player] = byPlayer
		if byPlayer[key] and guard.now < byPlayer[key] then
			return false
		end
		byPlayer[key] = guard.now + seconds
		return true
	end
	function guard.flag(player: any, kind: string, detail: string)
		table.insert(guard.flags, { player, kind, detail })
	end
	function guard.allowTeleport(player: any)
		table.insert(guard.teleports, player)
	end
	-- guard.exempted[player][motivo] = true enquanto o anti-trapaça não confere o movimento dele.
	guard.exempted = {} :: { [any]: { [string]: boolean } }
	function guard.exempt(player: any, reason: string, on: boolean)
		guard.exempted[player] = guard.exempted[player] or {}
		guard.exempted[player][reason] = if on then true else nil
	end
	return guard
end

-- Chat falso para ctx.chat: o teste "fala" e pergunta se entregaria.
--   chat.say(player, "oi")              -- roda os onMessage do módulo (canal RBXGeneral)
--   chat.delivers(senderId, recipientId, mensagem?) -- o que os canDeliver do módulo decidiriam
function Helpers.fakeChat(): any
	local chat = { deliver = {} :: { any }, listeners = {} :: { any } }
	function chat.canDeliver(fn: any)
		table.insert(chat.deliver, fn)
	end
	function chat.onMessage(fn: any)
		table.insert(chat.listeners, fn)
	end
	function chat.say(player: any, text: string, channel: string?)
		for _, fn in chat.listeners do
			fn(player, text, channel or "RBXGeneral")
		end
	end
	function chat.delivers(senderId: number, recipientId: number, message: any?): boolean
		for _, fn in chat.deliver do
			if fn(senderId, recipientId, message or {}) == false then
				return false
			end
		end
		return true
	end
	return chat
end

-- Pontos de interação falsos para ctx.interact: o teste usa o ponto no lugar do jogador.
--   interact.use(player, "venda", { preco = 10 })            -- o que o use do módulo devolve
--   interact.choose(player, "venda", { preco = 10 }, "agua") -- e o choose
function Helpers.fakeInteract(): any
	local interact = { specs = {} :: { [string]: any }, closed = {} :: { any }, used = Signal.new(), refreshed = 0 }
	local function point(kind: string, fields: { [string]: any }?): any
		return { id = `teste-{kind}-1`, kind = kind, fields = fields or {} }
	end
	function interact.on(kind: string, spec: any)
		local problem = Interaction.checkSpec(spec)
		assert(problem == nil, problem)
		interact.specs[kind] = spec
	end
	function interact.refresh(_kind: string)
		interact.refreshed += 1
	end
	function interact.close(player: any)
		table.insert(interact.closed, player)
	end
	function interact.use(player: any, kind: string, fields: { [string]: any }?): any
		return interact.specs[kind].use(player, point(kind, fields))
	end
	function interact.choose(player: any, kind: string, fields: { [string]: any }?, optionId: string): any
		return interact.specs[kind].choose(player, point(kind, fields), optionId)
	end
	return interact
end

-- Notificações falsas do celular (servidor): phone.sent lista { player, chave, args }.
function Helpers.fakePhone(): any
	local phone = { sent = {} :: { any } }
	function phone.notify(player: any, key: string, args: any)
		table.insert(phone.sent, { player, key, args })
	end
	return phone
end

-- Avisos falsos da HUD (servidor): hud.labels lista { player, lugar, chave, args, extra } e
-- hud.cleared, { player, lugar }.
function Helpers.fakeHud(): any
	local hud = { labels = {} :: { any }, cleared = {} :: { any } }
	function hud.label(player: any, place: string, key: string, args: any, extra: any)
		table.insert(hud.labels, { player, place, key, args, extra })
	end
	function hud.clear(player: any, place: string)
		table.insert(hud.cleared, { player, place })
	end
	return hud
end

-- Compras falsas para ctx.purchases: o teste "compra" com purchases.buy(player, "vip"), que
-- devolve o que o grant do módulo respondeu.
function Helpers.fakePurchases(): any
	local purchases = { products = {} :: { [string]: any }, missing = {} :: { [string]: boolean }, count = 0 }
	function purchases.product(key: string, product: any)
		purchases.products[key] = product
	end
	function purchases.available(key: string): boolean
		return not purchases.missing[key]
	end
	function purchases.buy(player: any, key: string): any
		purchases.count += 1
		return purchases.products[key].grant(player, {
			PurchaseId = `compra-{purchases.count}`,
			PlayerId = player.UserId,
			ProductId = 1,
			CurrencySpent = 1,
		})
	end
	return purchases
end

-- Um jogador falso. Language e LocaleId decidem o idioma (padrão: pt-br).
function Helpers.fakePlayer(fields: { [string]: any }?): any
	local player = { Name = "Testador", DisplayName = "Testador", UserId = 1, LocaleId = "pt-br" }
	for key, value in fields or {} do
		player[key] = value
	end
	function player.GetAttribute(self: any, name: string): any
		return if name == Localization.ATTRIBUTE then self.Language else nil
	end
	return player
end

return Helpers
