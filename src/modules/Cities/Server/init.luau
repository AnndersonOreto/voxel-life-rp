--!strict
-- Runtime do Cities no servidor. No Lobby: tela, fila e teleporte para as cidades.
-- Na Cidade: sinal de vida, chamada da fila, requisito na chegada, horas globais, /lobby e
-- o restart (a cada restartHours ou por /city restart), levando todos ao servidor novo.

local HttpService = game:GetService("HttpService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TeleportService = game:GetService("TeleportService")

local City = require(ServerScriptService.Server.City)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local CityServer = require(script.CityServer)
local Lobby = require(script.Lobby)
local Registry = require(script.Registry)
local Rules = require(ReplicatedStorage.Modules.Cities.Rules)

local Cities = {}

-- Pedidos de restart entre servidores (/city restart de outra cidade ou do Lobby).
Cities.RESTART_TOPIC = "VoxelCidadeRestart"
-- Atributo no Workspace no último trecho antes do restart (compras grandes bloqueadas).
Cities.LOCK_ATTRIBUTE = "VoxelRestarting"

local context: Types.Context
local registry: any
local lobby: any
local city: any

-- Horas globais do jogador (somando todas as cidades). nil se os dados não carregaram.
function Cities.globalHours(player: any): number?
	local saved = context.data and context.data.global(player)
	return if saved then saved.playSeconds / 3600 else nil
end

-- Restart: quantos segundos faltam (nil no Lobby ou sem restart marcado).
function Cities.restartIn(): number?
	return city and city.restartIn()
end

-- Restart: true no último trecho antes do restart e durante a troca. Módulos de compra
-- (imóveis, veículos, lojas grandes) devem recusar a compra enquanto for true.
function Cities.purchasesLocked(): boolean
	return city ~= nil and (city.locked or city.migrating)
end

-- Cidades configuradas ({ id, kind }).
function Cities.list(): { Rules.CityDef }
	return (Rules.cityList(context.config.cities))
end

-- Nome para mostrar: "Geral 1", "VIP 1"...
function Cities.displayName(cityId: string, target: any?): string
	local def = Rules.find(Cities.list(), cityId)
	if def == nil then
		return cityId
	end
	return context.text(`cities.kind.{def.kind}`, { number = Rules.number(cityId) }, target)
end

local function facts(player: any): Rules.Facts
	local perms = context.perms
	return {
		hours = Cities.globalHours(player) or 0,
		vip = perms ~= nil and perms.has(player, "cities.vip"),
		bypass = perms ~= nil and perms.has(player, "cities.bypass"),
	}
end

local function teleportGroup(players: { any }, placeId: number, reservedId: string?, data: any): (boolean, string?)
	local options = Instance.new("TeleportOptions")
	if reservedId then
		options.ReservedServerId = reservedId
	end
	options:SetTeleportData(data)
	local ok, problem
	for attempt = 1, 3 do
		ok, problem = pcall(function()
			TeleportService:TeleportAsync(placeId, players, options)
		end)
		if ok then
			return true, nil
		end
		task.wait(attempt)
	end
	return false, tostring(problem)
end

local function teleport(player: any, placeId: number, reservedId: string?, data: any): (boolean, string?)
	return teleportGroup({ player }, placeId, reservedId, data)
end

local function places(): { lobby: number, city: number }?
	return City.placesOf(game.GameId)
end

local function now(): number
	return os.time()
end

local function playerList(): { any }
	return Players:GetPlayers()
end

local function setupLobby(ctx: Types.Context)
	lobby = Lobby.new({
		registry = registry,
		config = ctx.config,
		now = now,
		players = playerList,
		facts = facts,
		teleport = function(player: any, cityId: string, reservedId: string): (boolean, string?)
			local where = places()
			if where == nil then
				return false, "esta experiência não tem o lugar Cidade (veja City.PLACES)"
			end
			return teleport(player, where.city, reservedId, { city = cityId })
		end,
		push = function(player: any, payload: any)
			ctx.net:fire("Cities", player, payload)
		end,
		text = function(player: any, key: string, args: any): string
			return ctx.text(key, args, player)
		end,
		log = ctx.log,
	})

	ctx.net:handle("Join", function(player: Player, cityId: string): any
		if ctx.data then
			ctx.data.waitForPlayer(player, 10)
		end
		local state, text = lobby.joinAsync(player, cityId)
		return { state = state, text = text }
	end)
	ctx.net:on("LeaveQueue", function(player: Player)
		lobby.leaveAsync(player)
		lobby.pushTo(player)
	end)

	local function onPlayer(player: Player)
		-- Voltou da cidade com um aviso (ex.: não cumpria o requisito)?
		local joinData = player:GetJoinData()
		local data = joinData and joinData.TeleportData
		if type(data) == "table" and type(data.notice) == "string" and string.sub(data.notice, 1, 7) == "cities." then
			local args = if type(data.args) == "table" then data.args else nil
			lobby.notice(player, ctx.text(data.notice, args, player))
		end
		task.defer(function()
			if ctx.data then
				ctx.data.waitForPlayer(player, 10)
			end
			lobby.pushTo(player)
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		lobby.removed(player)
	end)
	TeleportService.TeleportInitFailed:Connect(function(player: Player, result: Enum.TeleportResult, message: string)
		lobby.teleportFailed(player, result, message)
	end)
end

local function toLobby(player: any, notice: string?, args: { [string]: any }?)
	local where = places()
	if where == nil then
		player:Kick(context.text(notice or "cities.err.noLobby", args, player))
		return
	end
	task.spawn(function()
		local ok, problem = teleport(player, where.lobby, nil, { notice = notice, args = args })
		if not ok then
			context.log:warn("não consegui mandar %s ao Lobby: %s", tostring(player.Name), tostring(problem))
		end
	end)
end

-- Restart: aviso a todos (chat e faixa na tela, cada um no seu idioma).
local function announceRestart(key: string, args: { [string]: any }?, seconds: number?)
	for _, player in Players:GetPlayers() do
		local values = table.clone(args or {})
		if type(values.time) == "number" then
			values.time = Cities.formatTime(values.time, player)
		end
		context.net:fire("Restart", player, context.text(key, values, player), seconds or 0)
	end
end

-- "10 min", "45 s" (o aviso do restart).
function Cities.formatTime(seconds: number, player: any?): string
	local whole = math.max(math.ceil(seconds), 0)
	if whole >= 60 then
		return context.text("cities.restart.minutes", { count = math.ceil(whole / 60) }, player)
	end
	return context.text("cities.restart.seconds", { count = whole }, player)
end

-- Restart: grava e solta os dados de todos, depois leva o grupo junto ao servidor novo.
-- Quem não foi levado tenta de novo sozinho; depois de restartKickSeconds, sai com aviso.
local function migrate(serverId: string)
	local where = places()
	local cityId = city and city.cityId
	if where == nil or cityId == nil then
		context.log:warn("restart sem o lugar Cidade (veja City.PLACES): os jogadores ficam aqui")
		return
	end
	announceRestart("cities.restart.now", nil, 0)
	local data = { city = cityId, restart = true }
	local players = Players:GetPlayers()
	local released = 0
	for _, player in players do
		task.spawn(function()
			if context.data then
				context.data.releaseAsync(player)
			end
			released += 1
		end)
	end
	local waitUntil = os.clock() + 15
	while released < #players and os.clock() < waitUntil do
		task.wait(0.2)
	end
	if context.data then
		context.data.releaseCityAsync()
	end
	-- Em grupos de até 50 (o limite de um teleporte).
	for first = 1, #players, 50 do
		local group = table.move(players, first, math.min(first + 49, #players), 1, {})
		local ok, problem = teleportGroup(group, where.city, serverId, data)
		if not ok then
			context.log:warn("teleporte do grupo falhou (%s): tentando um a um", tostring(problem))
			for _, player in group do
				task.spawn(teleport, player, where.city, serverId, data)
			end
		end
	end
	task.delay(context.config.restartKickSeconds, function()
		for _, player in Players:GetPlayers() do
			player:Kick(context.text("cities.restart.kick", nil, player))
		end
	end)
end

-- Chegou num servidor que não é mais a cidade: vai para o atual.
local function redirect(player: any, serverId: string)
	local where = places()
	local cityId = city and city.cityId
	if where == nil or cityId == nil then
		return
	end
	task.spawn(function()
		if context.data then
			context.data.releaseAsync(player)
		end
		local ok, problem = teleport(player, where.city, serverId, { city = cityId, restart = true })
		if not ok then
			context.log:warn("não consegui mandar %s ao servidor atual: %s", tostring(player.Name), tostring(problem))
			player:Kick(context.text("cities.restart.kick", nil, player))
		end
	end)
end

local function setupCity(ctx: Types.Context)
	local cityId = ctx.city and ctx.city.id
	city = CityServer.new({
		registry = registry,
		config = ctx.config,
		now = now,
		players = playerList,
		jobId = game.JobId,
		cityId = if cityId and Rules.find(Cities.list(), cityId) then cityId else nil,
		facts = facts,
		toLobby = toLobby,
		global = function(player: any): any
			return ctx.data and ctx.data.global(player)
		end,
		log = ctx.log,
		serverId = game.PrivateServerId,
		newId = function(): string
			return HttpService:GenerateGUID(false)
		end,
		announce = announceRestart,
		setLocked = function(on: boolean)
			workspace:SetAttribute(Cities.LOCK_ATTRIBUTE, if on then true else nil)
		end,
		migrate = migrate,
		redirect = redirect,
	})

	local function onPlayer(player: Player)
		local joinData = player:GetJoinData()
		local data = joinData and joinData.TeleportData
		if type(data) == "table" then
			city.learnCity(data.city)
		end
		task.spawn(function()
			if ctx.data and not ctx.data.waitForPlayer(player, 15) then
				return
			end
			city.count(player)
			city.arrived(player)
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		city.removed(player)
	end)
	game:BindToClose(function()
		city.countAll()
		city.closeAsync()
	end)
end

local function setupCommands(ctx: Types.Context)
	local commands = ctx.commands
	if commands == nil then
		return
	end

	local function line(call: any, def: Rules.CityDef, entry: any): string
		local online = Rules.online(entry, now(), ctx.config.offlineAfterSeconds)
		return call.text("cities.list.line", {
			name = Cities.displayName(def.id, call.player),
			id = def.id,
			players = if online then entry.players else 0,
			max = if online then entry.max else ctx.config.maxPlayers,
			queue = if online then entry.queueSize or 0 else 0,
			state = call.text(if online then "cities.state.online" else "cities.state.offline"),
		})
	end

	local function known(call: any, cityId: string): Rules.CityDef?
		local def = Rules.find(Cities.list(), cityId)
		if def == nil then
			call.fail("cities.err.unknown", { city = cityId })
		end
		return def
	end

	commands.on("city", function(call)
		if ctx.place == "lobby" then
			call.reply("cities.here.lobby")
			return
		end
		local id = city and city.cityId or (ctx.city and ctx.city.id) or "?"
		call.reply("cities.here.city", {
			name = Cities.displayName(id, call.player),
			id = id,
			players = #Players:GetPlayers(),
			max = ctx.config.maxPlayers,
		})
		local left = Cities.restartIn()
		if left then
			call.reply("cities.restart.next", { time = Cities.formatTime(left, call.player) })
		end
	end)

	commands.on("city list", function(call)
		local entries = registry.readAllAsync()
		if entries == nil then
			call.fail("cities.err.registry")
			return
		end
		local lines = {}
		for _, def in Cities.list() do
			table.insert(lines, line(call, def, entries[def.id]))
		end
		call.raw(table.concat(lines, "\n"))
	end)

	commands.on("city status", function(call)
		local def = known(call, call.args.city)
		if def == nil then
			return
		end
		local entries = registry.readAllAsync() or {}
		local entry = entries[def.id]
		call.raw(line(call, def, entry))
		if entry then
			call.reply("cities.status.detail", {
				ago = now() - entry.at,
				pending = entry.pending or 0,
				job = entry.jobId or "-",
			})
			if type(entry.restartAt) == "number" then
				call.reply("cities.restart.next", {
					time = Cities.formatTime(math.max(entry.restartAt - now(), 0), call.player),
				})
			end
		end
	end)

	commands.on("city restart", function(call)
		local def = known(call, call.args.city)
		if def == nil then
			return
		end
		local seconds = call.args.warning or 600
		local here = city and city.cityId
		if here == def.id then
			if city.migrating or city.stale then
				call.fail("cities.restart.already")
				return
			end
			city.schedule(seconds)
		else
			local ok = pcall(MessagingService.PublishAsync, MessagingService, Cities.RESTART_TOPIC, {
				city = def.id,
				seconds = seconds,
			})
			if not ok then
				call.fail("cities.err.registry")
				return
			end
		end
		call.ok("cities.restart.scheduled", {
			name = Cities.displayName(def.id, call.player),
			time = Cities.formatTime(seconds, call.player),
		})
	end)

	commands.on("lobby", function(call)
		if ctx.place == "lobby" then
			call.reply("cities.here.lobby")
			return
		end
		call.reply("cities.lobby.going")
		toLobby(call.player)
	end)

	commands.on("queue list", function(call)
		local def = known(call, call.args.city)
		if def == nil then
			return
		end
		local head = registry.headAsync(def.id, 20)
		if head == nil then
			call.fail("cities.err.registry")
			return
		end
		if #head == 0 then
			call.reply("cities.queue.empty", { name = Cities.displayName(def.id, call.player) })
			return
		end
		local lines = {}
		for index, item in head do
			local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, item.userId)
			local label = if ok then name else tostring(item.userId)
			table.insert(lines, `{index}. {label}{if item.vip then " [VIP]" else ""}`)
		end
		call.raw(table.concat(lines, "\n"))
	end)

	commands.on("queue skip", function(call)
		local target = call.args.target
		local ids = {}
		for _, def in Cities.list() do
			table.insert(ids, def.id)
		end
		local cityId = registry.skipAsync(ids, target.userId, ctx.config.queueMinutes * 60, Rules.SKIP_KEY)
		if cityId == nil then
			call.fail("cities.queue.notIn", { name = target.name })
			return
		end
		call.ok("cities.queue.skipped", { name = target.name, city = Cities.displayName(cityId, call.player) })
	end)
end

function Cities.init(ctx: Types.Context)
	context = ctx
	local _, problems = Rules.cityList(ctx.config.cities)
	for _, problem in problems do
		ctx.log:warn("configuração: %s", problem)
	end
	registry = Registry.new()
	-- Ficha do jogador no painel de admin: horas globais (só de quem está neste servidor).
	if ctx.panel then
		ctx.panel.profile(function(target: any, viewer: any): any
			local hours = target.player and Cities.globalHours(target.player)
			if hours == nil then
				return nil
			end
			return {
				{
					label = ctx.text("cities.profile.hours", nil, viewer),
					value = ctx.text("cities.profile.hoursValue", { hours = string.format("%.1f", hours) }, viewer),
				},
			}
		end)
	end
	if ctx.place == "lobby" then
		setupLobby(ctx)
	else
		setupCity(ctx)
	end
	setupCommands(ctx)
end

function Cities.start(ctx: Types.Context)
	if lobby then
		while true do
			lobby.refreshAsync()
			task.wait(ctx.config.lobbyRefreshSeconds)
		end
	end
	if city then
		-- /city restart vindo de outro servidor.
		local listening = pcall(
			MessagingService.SubscribeAsync,
			MessagingService,
			Cities.RESTART_TOPIC,
			function(packet)
				local message = packet.Data
				if type(message) == "table" and message.city == city.cityId and type(message.seconds) == "number" then
					if not city.migrating and not city.stale then
						city.schedule(math.clamp(message.seconds, 10, 3600))
					end
				end
			end
		)
		if not listening then
			ctx.log:warn("sem MessagingService: /city restart só vale de dentro desta cidade")
		end
		city.checkStaleAsync()
		local lastCount = now()
		while true do
			city.tickRestart()
			city.beatAsync()
			if now() - lastCount >= 30 then
				city.countAll()
				lastCount = now()
			end
			task.wait(ctx.config.heartbeatSeconds)
		end
	end
end

return Cities
