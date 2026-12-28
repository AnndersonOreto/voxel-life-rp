--!strict
-- Runtime do Cities no servidor. No Lobby: tela, fila e teleporte para as cidades.
-- Na Cidade: sinal de vida, chamada da fila, requisito na chegada, horas globais, /lobby e
-- o restart (a cada restartHours ou por /city restart), levando todos ao servidor novo.
-- Nos dois: o estado que a staff muda pelo jogo (lista de cidades com o bloqueio,
-- manutenção e whitelist) e as temporadas.

local HttpService = game:GetService("HttpService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TeleportService = game:GetService("TeleportService")
local TextService = game:GetService("TextService")

local City = require(ServerScriptService.Server.City)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local CityServer = require(script.CityServer)
local Lobby = require(script.Lobby)
local Registry = require(script.Registry)
local Rules = require(ReplicatedStorage.Modules.Cities.Rules)
local State = require(script.State)

local Cities = {}

-- Pedidos de restart entre servidores (/city restart de outra cidade ou do Lobby).
Cities.RESTART_TOPIC = "VoxelCidadeRestart"
-- Atributo no Workspace no último trecho antes do restart (compras grandes bloqueadas).
Cities.LOCK_ATTRIBUTE = "VoxelRestarting"
-- Aviso entre servidores de que o estado (lista, manutenção, whitelist) mudou.
Cities.STATE_TOPIC = "VoxelCidadesEstado"
-- /season reset: tempo para repetir com confirm, e o aviso do restart que leva à temporada nova.
Cities.CONFIRM_SECONDS = 60
Cities.SEASON_RESTART_SECONDS = 60

local context: Types.Context
local registry: any
local state: any
local lobby: any
local city: any

-- Horas globais do jogador (somando todas as cidades). nil se os dados não carregaram.
function Cities.globalHours(player: any): number?
	local saved = context.data and context.data.global(player)
	return if saved then saved.playSeconds / 3600 else nil
end

-- O jogador ficou ausente (ou voltou): as horas globais dele param (ou voltam) de contar.
function Cities.pauseHours(player: any, on: boolean)
	if city then
		city.pause(player, on)
	end
end

-- Define as horas globais, também de quem está offline (valem quando ele entrar).
function Cities.setGlobalHoursAsync(userId: number, hours: number): (boolean, string?)
	return context.data.sendAsync("global", userId, { playSeconds = hours * 3600 })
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

-- Cidades que existem agora ({ id, kind, locked }): as do banco, ou as do painel até a
-- staff mudar a lista pelo jogo.
function Cities.list(): { Rules.CityDef }
	return state.cities()
end

-- Temporada de qualquer cidade (1 se ela nunca mudou). nil se a leitura falhou. Pode esperar.
function Cities.seasonAsync(cityId: string): number?
	return registry.seasonAsync(cityId)
end

-- O jogo está em manutenção? (só staff e whitelist entram)
function Cities.maintenance(): boolean
	return state.current.maintenance ~= nil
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
		access = (perms ~= nil and perms.has(player, "cities.access")) or state.whitelisted(player.UserId),
	}
end

local function currentState(): Rules.State
	return state.current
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
		state = currentState,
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
		local outcome, text = lobby.joinAsync(player, cityId)
		return { state = outcome, text = text }
	end)
	ctx.net:on("LeaveQueue", function(player: Player)
		lobby.leaveAsync(player)
		lobby.pushTo(player)
	end)
	state.onChanged(function()
		lobby.pushAll()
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
		state = currentState,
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

	-- Para o cliente mostrar o nome da cidade e a lotação (a lista de jogadores).
	local function showHere()
		local id = city.cityId
		local def = id and Rules.find(Cities.list(), id)
		workspace:SetAttribute(Rules.HERE.kind, if def then def.kind else nil)
		workspace:SetAttribute(Rules.HERE.number, if def then Rules.number(def.id) else nil)
		workspace:SetAttribute(Rules.HERE.max, ctx.config.maxPlayers)
	end
	state.onChanged(showHere)
	ctx.configChanged:Connect(showHere)
	showHere()

	local function onPlayer(player: Player)
		local joinData = player:GetJoinData()
		local data = joinData and joinData.TeleportData
		if type(data) == "table" then
			city.learnCity(data.city)
			showHere()
		end
		local restart = type(data) == "table" and data.restart == true
		task.spawn(function()
			if ctx.data and not ctx.data.waitForPlayer(player, 15) then
				return
			end
			city.count(player)
			city.arrived(player, restart)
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
		return (if def.locked then "🔒 " else "")
			.. call.text("cities.list.line", {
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

	-- Restart de uma cidade, aqui ou em outro servidor. false se não deu para avisar.
	local function restartCity(cityId: string, seconds: number): boolean
		if city and city.cityId == cityId then
			if not city.migrating and not city.stale then
				city.schedule(seconds)
			end
			return true
		end
		return (
			pcall(MessagingService.PublishAsync, MessagingService, Cities.RESTART_TOPIC, {
				city = cityId,
				seconds = seconds,
			})
		)
	end

	local function locked(call: any, on: boolean)
		local def = known(call, call.args.city)
		if def == nil then
			return
		end
		local ok, reason = state.updateAsync(function(current: Rules.State): (Rules.State?, string?)
			local target = Rules.find(current.cities, def.id)
			if target == nil then
				return nil, "cities.err.unknown"
			end
			if (target.locked == true) == on then
				return nil, if on then "cities.lock.already" else "cities.lock.notLocked"
			end
			target.locked = if on then true else nil
			current.stored = true
			return current, nil
		end)
		if not ok then
			call.fail(reason :: string, { city = def.id, name = Cities.displayName(def.id, call.player) })
			return
		end
		call.ok(if on then "cities.lock.done" else "cities.lock.undone", {
			name = Cities.displayName(def.id, call.player),
		})
	end

	commands.on("city lock", function(call)
		locked(call, true)
	end)

	commands.on("city unlock", function(call)
		locked(call, false)
	end)

	commands.on("city create", function(call)
		local cityId: string = call.args.city
		if not Rules.validId(cityId) then
			call.fail("cities.err.badId", { city = cityId })
			return
		end
		local ok, reason = state.updateAsync(function(current: Rules.State): (Rules.State?, string?)
			if Rules.find(current.cities, cityId) then
				return nil, "cities.err.exists"
			end
			table.insert(current.cities, { id = cityId, kind = call.args.kind })
			current.stored = true
			return current, nil
		end)
		if not ok then
			call.fail(reason :: string, { city = cityId })
			return
		end
		call.ok("cities.manage.created", { name = Cities.displayName(cityId, call.player), id = cityId })
	end)

	commands.on("city delete", function(call)
		local cityId: string = call.args.city
		local name = Cities.displayName(cityId, call.player)
		local ok, reason = state.updateAsync(function(current: Rules.State): (Rules.State?, string?)
			for index, def in current.cities do
				if def.id == cityId then
					table.remove(current.cities, index)
					current.stored = true
					return current, nil
				end
			end
			return nil, "cities.err.unknown"
		end)
		if not ok then
			call.fail(reason :: string, { city = cityId })
			return
		end
		call.ok("cities.manage.deleted", { name = name, id = cityId })
	end)

	commands.on("maintenance", function(call)
		local closed = state.current.maintenance
		if closed == nil then
			call.reply("cities.maintenance.statusOff")
			return
		end
		call.reply("cities.maintenance.statusOn", {
			message = if closed == Rules.MAINTENANCE_DEFAULT then call.text("cities.maintenance.default") else closed,
		})
	end)

	commands.on("maintenance on", function(call)
		local message = Rules.MAINTENANCE_DEFAULT
		local typed = call.args.message
		if type(typed) == "string" and typed ~= "" then
			-- Vai aparecer para todos no Lobby: passa pelo filtro do Roblox.
			local ok, filtered = pcall(function()
				local result =
					TextService:FilterStringAsync(typed, call.player.UserId, Enum.TextFilterContext.PublicChat)
				return result:GetNonChatStringForBroadcastAsync()
			end)
			if not ok then
				call.fail("cities.err.filter")
				return
			end
			message = filtered
		end
		local ok, reason = state.updateAsync(function(current: Rules.State): (Rules.State?, string?)
			current.maintenance = message
			return current, nil
		end)
		if not ok then
			call.fail(reason :: string)
			return
		end
		call.ok("cities.maintenance.on", { time = Cities.formatTime(ctx.config.maintenanceKickSeconds, call.player) })
	end)

	commands.on("maintenance off", function(call)
		local ok, reason = state.updateAsync(function(current: Rules.State): (Rules.State?, string?)
			if current.maintenance == nil then
				return nil, "cities.maintenance.alreadyOff"
			end
			current.maintenance = nil
			return current, nil
		end)
		if not ok then
			call.fail(reason :: string)
			return
		end
		call.ok("cities.maintenance.off")
	end)

	commands.on("whitelist", function(call)
		local names = {}
		for _, name in state.current.whitelist do
			table.insert(names, name)
		end
		if #names == 0 then
			call.reply("cities.whitelist.empty")
			return
		end
		table.sort(names, function(a: string, b: string): boolean
			return string.lower(a) < string.lower(b)
		end)
		call.reply("cities.whitelist.list", { count = #names, names = table.concat(names, ", ") })
	end)

	commands.on("whitelist add", function(call)
		local target = call.args.target
		local key = tostring(target.userId)
		local ok, reason = state.updateAsync(function(current: Rules.State): (Rules.State?, string?)
			if current.whitelist[key] then
				return nil, "cities.whitelist.already"
			end
			current.whitelist[key] = target.name
			return current, nil
		end)
		if not ok then
			call.fail(reason :: string, { name = target.name })
			return
		end
		call.ok("cities.whitelist.added", { name = target.name })
	end)

	commands.on("whitelist remove", function(call)
		local target = call.args.target
		local key = tostring(target.userId)
		local ok, reason = state.updateAsync(function(current: Rules.State): (Rules.State?, string?)
			if current.whitelist[key] == nil then
				return nil, "cities.whitelist.notIn"
			end
			current.whitelist[key] = nil
			return current, nil
		end)
		if not ok then
			call.fail(reason :: string, { name = target.name })
			return
		end
		call.ok("cities.whitelist.removed", { name = target.name })
	end)

	commands.on("season", function(call)
		local lines = {}
		for _, def in Cities.list() do
			local season = registry.seasonAsync(def.id)
			table.insert(
				lines,
				call.text("cities.season.line", {
					name = Cities.displayName(def.id, call.player),
					id = def.id,
					season = if season then season else "?",
				})
			)
		end
		if #lines == 0 then
			call.reply("cities.season.none")
			return
		end
		call.raw(table.concat(lines, "\n"))
	end)

	-- Quem pediu o reset (sem confirm) e quando: player -> { city, at }.
	local asked: { [any]: { city: string, at: number } } = {}

	commands.on("season reset", function(call)
		local def = known(call, call.args.city)
		if def == nil then
			return
		end
		local name = Cities.displayName(def.id, call.player)
		if call.args.confirm == nil then
			local season = registry.seasonAsync(def.id)
			if season == nil then
				call.fail("cities.err.registry")
				return
			end
			asked[call.player] = { city = def.id, at = now() }
			call.reply("cities.season.ask", {
				name = name,
				id = def.id,
				season = season + 1,
				seconds = Cities.CONFIRM_SECONDS,
			})
			return
		end
		if not Rules.confirmed(asked[call.player], def.id, now(), Cities.CONFIRM_SECONDS) then
			call.fail("cities.season.askFirst", { id = def.id })
			return
		end
		asked[call.player] = nil
		local season, problem = registry.nextSeasonAsync(def.id)
		if season == nil then
			ctx.log:warn("não consegui começar a temporada nova de %s: %s", def.id, tostring(problem))
			call.fail("cities.err.registry")
			return
		end
		ctx.log:info("%s começou a temporada %d de %s", tostring(call.player.Name), season, def.id)
		local entries = registry.readAllAsync() or {}
		local online = Rules.online(entries[def.id], now(), ctx.config.offlineAfterSeconds)
		if online and not restartCity(def.id, Cities.SEASON_RESTART_SECONDS) then
			call.ok("cities.season.doneNoRestart", { name = name, season = season })
			return
		end
		call.ok(if online then "cities.season.doneRestart" else "cities.season.done", {
			name = name,
			season = season,
			time = Cities.formatTime(Cities.SEASON_RESTART_SECONDS, call.player),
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
	if ctx.data then
		ctx.data.onMessage(function(_: any, section: any, body: any): any
			section.playSeconds = body.playSeconds
			return true
		end)
	end
	local _, problems = Rules.cityList(ctx.config.cities)
	for _, problem in problems do
		ctx.log:warn("configuração: %s", problem)
	end
	registry = Registry.new()
	state = State.new({
		registry = registry,
		configCities = function(): any
			return ctx.config.cities
		end,
		publish = function()
			task.spawn(pcall, MessagingService.PublishAsync, MessagingService, Cities.STATE_TOPIC, now())
		end,
		log = ctx.log,
	})
	-- Antes de montar o Lobby ou a Cidade: a lista pode ter cidades criadas pelo jogo.
	state.refreshAsync()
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
	-- Mudanças de estado vindas de outros servidores chegam na hora; a releitura periódica
	-- é a garantia se uma mensagem se perder.
	local listening = pcall(MessagingService.SubscribeAsync, MessagingService, Cities.STATE_TOPIC, function()
		state.refreshAsync()
	end)
	if not listening then
		ctx.log:warn(
			"sem MessagingService: mudanças de manutenção, whitelist e cidades levam até %d s",
			ctx.config.stateRefreshSeconds
		)
	end
	task.spawn(function()
		while true do
			task.wait(ctx.config.stateRefreshSeconds)
			state.refreshAsync()
		end
	end)
	if lobby then
		while true do
			lobby.refreshAsync()
			task.wait(ctx.config.lobbyRefreshSeconds)
		end
	end
	if city then
		-- /city restart vindo de outro servidor.
		local restarts = pcall(MessagingService.SubscribeAsync, MessagingService, Cities.RESTART_TOPIC, function(packet)
			local message = packet.Data
			if type(message) == "table" and message.city == city.cityId and type(message.seconds) == "number" then
				if not city.migrating and not city.stale then
					city.schedule(math.clamp(message.seconds, 10, 3600))
				end
			end
		end)
		if not restarts then
			ctx.log:warn("sem MessagingService: /city restart só vale de dentro desta cidade")
		end
		city.checkStaleAsync()
		local lastCount = now()
		while true do
			city.tickRestart()
			city.sweep()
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
