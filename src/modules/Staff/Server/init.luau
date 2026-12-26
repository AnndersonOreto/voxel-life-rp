--!strict
-- Runtime do Staff no servidor: os comandos de movimento, observação, jogador e
-- comunicação da staff.
--
-- Movimento do próprio personagem (fly, speed) e o freeze são atributos no HumanoidRootPart
-- que a simulação aplica (Shared/Simulation.luau). Teleportes, vida e aparência são feitos
-- aqui, fora da simulação, como coisas pontuais do servidor. Avisos e o chat da staff passam
-- entre os servidores pelo MessagingService.

local HttpService = game:GetService("HttpService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local ArgTypes = require(ReplicatedStorage.Shared.Core.Commands.ArgTypes)
local Places = require(script.Places)
local Rules = require(ReplicatedStorage.Modules.Staff.Rules)
local Types = require(ReplicatedStorage.Shared.Core.Types)
local Vanish = require(script.Vanish)

local Staff = {}

Staff.TOPIC = "VoxelStaff"
-- Tamanho máximo do texto que vai entre servidores (o MessagingService aceita até 1 KB).
Staff.MAX_TEXT = 300

local function rootOf(player: any): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function humanoidOf(player: any): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

-- O que mexe no Roblox. Os testes trocam por versões falsas.
Staff.services = {
	now = function(): number
		return os.time()
	end,
	players = function(): { any }
		return Players:GetPlayers()
	end,
	rootOf = rootOf,
	teleport = function(player: any, cframe: CFrame): boolean
		local character = player.Character
		if character == nil then
			return false
		end
		pcall(player.RequestStreamAroundAsync, player, cframe.Position, 5)
		character:PivotTo(cframe)
		return true
	end,
	setRoot = function(player: any, name: string, value: any)
		local root = rootOf(player)
		if root then
			root:SetAttribute(name, value)
		end
	end,
	heal = function(player: any): boolean
		local humanoid = humanoidOf(player)
		if humanoid == nil or humanoid.Health <= 0 then
			return false
		end
		humanoid.Health = humanoid.MaxHealth
		return true
	end,
	kill = function(player: any): boolean
		local humanoid = humanoidOf(player)
		if humanoid == nil then
			return false
		end
		humanoid.Health = 0
		return true
	end,
	revive = function(player: any): boolean
		local root = rootOf(player)
		local where = root and root.CFrame
		local ok = pcall(player.LoadCharacter, player)
		if ok and where and player.Character then
			player.Character:PivotTo(where)
		end
		return ok
	end,
	vanish = function(player: any, on: boolean)
		player:SetAttribute(Vanish.ATTRIBUTE, if on then true else nil)
		if player.Character then
			Vanish.apply(player.Character, on)
		end
	end,
	focus = function(player: any, target: BasePart?)
		player.ReplicationFocus = target
	end,
	-- Texto da staff que outros vão ler passa pelo filtro do Roblox. nil = o filtro falhou.
	filter = function(text: string, userId: number): string?
		local ok, result = pcall(function()
			local filtered = TextService:FilterStringAsync(text, userId, Enum.TextFilterContext.PublicChat)
			return filtered:GetNonChatStringForBroadcastAsync()
		end)
		return if ok then result else nil
	end,
	publish = function(message: any): boolean
		return (pcall(MessagingService.PublishAsync, MessagingService, Staff.TOPIC, message))
	end,
	subscribe = function(fn: (message: any) -> ()): boolean
		return (
			pcall(MessagingService.SubscribeAsync, MessagingService, Staff.TOPIC, function(packet)
				fn(packet.Data)
			end)
		)
	end,
	serverId = HttpService:GenerateGUID(false),
	-- Os locais do /goto. nil = os de verdade (Places), criados no init.
	places = nil :: any,
}

local context: Types.Context
local places: any
-- Estado deste servidor (por UserId): o que a staff ligou para si ou para outros.
local flying: { [number]: boolean } = {}
local speeds: { [number]: number } = {}
local frozen: { [number]: boolean } = {}
local watching: { [number]: number } = {} -- quem assiste -> quem é assistido

local function now(): number
	return Staff.services.now()
end

-- Onde fica este servidor: id da cidade ou "lobby".
local function hereName(): string
	return if context.city then context.city.id else "lobby"
end

local function playerHere(userId: number): any?
	for _, player in Staff.services.players() do
		if player.UserId == userId then
			return player
		end
	end
	return nil
end

-- Lê o perfil global de alguém (aqui ou não): (seção ou nil, está online em algum lugar).
-- false na seção = não deu para ler.
local function sectionOf(userId: number): (any, boolean)
	local player = playerHere(userId)
	if player then
		return context.data.global(player), true
	end
	local ok, section, _pending, online = pcall(context.data.peekAsync, "global", userId)
	if not ok then
		context.log:warn("não deu para ler onde está %d: %s", userId, tostring(section))
		return false, false
	end
	return section, online == true
end

-- O alvo precisa estar neste servidor. Se não, responde onde ele está.
local function requireHere(call: any, target: any): any?
	local player = playerHere(target.userId)
	if player then
		return player
	end
	local section, online = sectionOf(target.userId)
	if section and online and section.lastPlace ~= "" then
		call.fail("staff.err.elsewhere", { name = target.name, place = section.lastPlace })
	else
		call.fail("staff.err.notHere", { name = target.name })
	end
	return nil
end

-- Quem age precisa de cargo maior que o do alvo (a não ser em si mesmo).
local function allowedOn(call: any, target: any): boolean
	if target == call.player then
		return true
	end
	local outranks = context.perms.outranksAsync(call.player, target)
	if outranks == nil then
		call.fail("staff.err.lookup", { name = target.Name })
		return false
	end
	if not outranks then
		call.fail("staff.err.rank", { name = target.Name })
		return false
	end
	return true
end

local function teleport(player: any, cframe: CFrame): boolean
	context.guard.allowTeleport(player)
	return Staff.services.teleport(player, cframe)
end

-- Um pouco atrás de quem é o destino, olhando para ele.
local function besides(player: any): CFrame?
	local root = Staff.services.rootOf(player)
	return root and root.CFrame * CFrame.new(0, 0, 4)
end

-- Reaplica no personagem novo o que estava ligado (fly, speed, freeze, vanish).
local function applyCharacter(player: any)
	local userId = player.UserId
	Staff.services.setRoot(player, "StaffFly", if flying[userId] then true else nil)
	Staff.services.setRoot(player, "StaffSpeed", speeds[userId])
	Staff.services.setRoot(player, "StaffFrozen", if frozen[userId] then true else nil)
	local section = context.data and context.data.global(player)
	if section and section.vanished then
		Staff.services.vanish(player, true)
	end
end

-- Mensagens entre servidores -----------------------------------------------------------

local function receive(message: any)
	if type(message) ~= "table" or type(message.text) ~= "string" then
		return
	end
	if not Rules.delivers(message.to, hereName()) then
		return
	end
	for _, player in Staff.services.players() do
		if message.kind == "announce" then
			context.net:fire("Announce", player, message.text, message.by)
		elseif message.kind == "broadcast" then
			context.net:fire(
				"Chat",
				player,
				context.text("staff.broadcast.line", { text = message.text, by = message.by }, player)
			)
		elseif message.kind == "sc" and context.perms.has(player, "staff.sc") then
			context.net:fire(
				"Chat",
				player,
				context.text("staff.sc.line", { text = message.text, by = message.by, place = message.from }, player)
			)
		end
	end
end

-- Entrega aqui na hora e manda para os outros servidores (que ignoram o que é daqui).
local function deliver(message: any): boolean
	message.server = Staff.services.serverId
	message.from = hereName()
	receive(message)
	if message.to == hereName() then
		return true
	end
	return Staff.services.publish(message)
end

local function filtered(call: any, text: string): string?
	local clean = Staff.services.filter(string.sub(text, 1, Staff.MAX_TEXT), call.player.UserId)
	if clean == nil then
		call.fail("staff.err.filter")
	end
	return clean
end

-- Comandos ------------------------------------------------------------------------------

local function registerCommands(commands: any)
	commands.on("tp", function(call)
		local target = call.args.target
		local destination = call.args.destination
		if destination == nil then
			local there = requireHere(call, target)
			if there == nil then
				return
			end
			if there == call.player then
				call.fail("staff.err.self")
				return
			end
			local cframe = besides(there)
			if cframe == nil or not teleport(call.player, cframe) then
				call.fail("staff.err.noCharacter", { name = target.name })
				return
			end
			call.ok("staff.tp.done", { name = target.name })
			return
		end
		if not context.perms.has(call.player, "staff.tp.others") then
			call.fail("staff.err.tpOthers")
			return
		end
		local mover = requireHere(call, target)
		local there = mover and requireHere(call, destination)
		if mover == nil or there == nil or not allowedOn(call, mover) then
			return
		end
		if mover == there then
			call.fail("staff.err.same")
			return
		end
		local cframe = besides(there)
		if cframe == nil or not teleport(mover, cframe) then
			call.fail("staff.err.noCharacter", { name = target.name })
			return
		end
		call.ok("staff.tp.others", { name = target.name, destination = destination.name })
	end)

	commands.on("bring", function(call)
		local target = call.args.target
		local mover = requireHere(call, target)
		if mover == nil then
			return
		end
		if mover == call.player then
			call.fail("staff.err.self")
			return
		end
		if not allowedOn(call, mover) then
			return
		end
		local cframe = besides(call.player)
		if cframe == nil or not teleport(mover, cframe) then
			call.fail("staff.err.noCharacter", { name = target.name })
			return
		end
		call.ok("staff.bring.done", { name = target.name })
	end)

	local function placeArg(call: any): string?
		if context.place ~= "city" then
			call.fail("staff.goto.cityOnly")
			return nil
		end
		local name = Rules.placeName(call.args.name)
		if name == nil then
			call.fail("staff.goto.badName", { name = call.args.name })
		end
		return name
	end

	commands.on("goto", function(call)
		local name = placeArg(call)
		if name == nil then
			return
		end
		local packed = places.get(name)
		if packed == nil then
			call.fail("staff.goto.missing", { name = name })
			return
		end
		if not teleport(call.player, Rules.unpackPlace(packed)) then
			call.fail("staff.err.noCharacter", { name = call.player.Name })
			return
		end
		call.ok("staff.goto.done", { name = name })
	end)

	commands.on("locais set", function(call)
		local name = placeArg(call)
		if name == nil then
			return
		end
		local root = Staff.services.rootOf(call.player)
		if root == nil then
			call.fail("staff.err.noCharacter", { name = call.player.Name })
			return
		end
		local _, yaw = root.CFrame:ToOrientation()
		local packed = Rules.packPlace(root.Position, math.deg(yaw), call.player.Name, now())
		local ok, problem = places.setAsync(name, packed)
		if not ok then
			if problem == "full" then
				call.fail("staff.goto.full", { max = Places.MAX })
			else
				call.fail("staff.err.save", { problem = tostring(problem) })
			end
			return
		end
		call.ok("staff.goto.saved", { name = name })
	end)

	commands.on("locais del", function(call)
		local name = placeArg(call)
		if name == nil then
			return
		end
		local ok, problem = places.removeAsync(name)
		if not ok then
			if problem == "missing" then
				call.fail("staff.goto.missing", { name = name })
			else
				call.fail("staff.err.save", { problem = tostring(problem) })
			end
			return
		end
		call.ok("staff.goto.deleted", { name = name })
	end)

	commands.on("locais", function(call)
		if context.place ~= "city" then
			call.fail("staff.goto.cityOnly")
			return
		end
		local names = places.names()
		if #names == 0 then
			call.reply("staff.goto.none")
			return
		end
		call.reply("staff.goto.list", { count = #names, names = table.concat(names, ", ") })
	end)

	commands.on("spectate", function(call)
		local target = call.args.target
		local userId = call.player.UserId
		if target == nil then
			watching[userId] = nil
			Staff.services.focus(call.player, nil)
			context.net:fire("Spectate", call.player, 0)
			call.ok("staff.spectate.stopped")
			return
		end
		local there = requireHere(call, target)
		if there == nil then
			return
		end
		if there == call.player then
			call.fail("staff.err.self")
			return
		end
		watching[userId] = there.UserId
		Staff.services.focus(call.player, Staff.services.rootOf(there))
		context.net:fire("Spectate", call.player, there.UserId)
		call.ok("staff.spectate.started", { name = target.name })
	end)

	commands.on("vanish", function(call)
		local section = context.data.global(call.player)
		if section == nil then
			call.fail("staff.err.lookup", { name = call.player.Name })
			return
		end
		section.vanished = not section.vanished
		Staff.services.vanish(call.player, section.vanished)
		call.ok(if section.vanished then "staff.vanish.on" else "staff.vanish.off")
	end)

	local function setFrozen(call: any, on: boolean)
		local target = call.args.target
		local player = requireHere(call, target)
		if player == nil or not allowedOn(call, player) then
			return
		end
		frozen[player.UserId] = if on then true else nil
		Staff.services.setRoot(player, "StaffFrozen", if on then true else nil)
		if player ~= call.player then
			context.net:fire(
				"Chat",
				player,
				context.text(if on then "staff.freeze.notice" else "staff.unfreeze.notice", nil, player)
			)
		end
		call.ok(if on then "staff.freeze.done" else "staff.unfreeze.done", { name = target.name })
	end
	commands.on("freeze", function(call)
		setFrozen(call, true)
	end)
	commands.on("unfreeze", function(call)
		setFrozen(call, false)
	end)

	commands.on("fly", function(call)
		local player = call.player
		local on = not flying[player.UserId]
		flying[player.UserId] = if on then true else nil
		Staff.services.setRoot(player, "StaffFly", if on then true else nil)
		context.guard.exempt(player, "fly", on)
		call.ok(if on then "staff.fly.on" else "staff.fly.off")
	end)

	commands.on("speed", function(call)
		local player = call.player
		local value = call.args.value
		if value > context.config.maxSpeed then
			call.fail("staff.speed.max", { max = context.config.maxSpeed })
			return
		end
		local on = value > 0 and value ~= Rules.WALK_SPEED
		speeds[player.UserId] = if on then value else nil
		Staff.services.setRoot(player, "StaffSpeed", if on then value else nil)
		context.guard.exempt(player, "speed", on)
		if on then
			call.ok("staff.speed.done", { value = value })
		else
			call.ok("staff.speed.reset")
		end
	end)

	commands.on("heal", function(call)
		local target = call.args.target
		local player = requireHere(call, target)
		if player == nil then
			return
		end
		if not Staff.services.heal(player) then
			call.fail("staff.err.noCharacter", { name = target.name })
			return
		end
		call.ok("staff.heal.done", { name = target.name })
	end)

	commands.on("kill", function(call)
		local target = call.args.target
		local player = requireHere(call, target)
		if player == nil or not allowedOn(call, player) then
			return
		end
		if not Staff.services.kill(player) then
			call.fail("staff.err.noCharacter", { name = target.name })
			return
		end
		call.ok("staff.kill.done", { name = target.name })
	end)

	commands.on("revive", function(call)
		local target = call.args.target
		local player = requireHere(call, target)
		if player == nil then
			return
		end
		context.guard.allowTeleport(player)
		if not Staff.services.revive(player) then
			call.fail("staff.err.noCharacter", { name = target.name })
			return
		end
		call.ok("staff.revive.done", { name = target.name })
	end)

	commands.on("whois", function(call)
		local target = call.args.target
		local profile, problem, problemArgs = context.panel.profileAsync(call.player, tostring(target.userId))
		if profile == nil then
			call.fail(problem or "staff.err.lookup", problemArgs or { name = target.name })
			return
		end
		call.reply("staff.whois.header", { name = profile.name, userId = profile.userId })
		for _, line in profile.lines do
			call.raw(`{line.label}: {line.value}`)
		end
	end)

	commands.on("seen", function(call)
		local target = call.args.target
		if playerHere(target.userId) then
			call.reply("staff.seen.here", { name = target.name })
			return
		end
		local section, online = sectionOf(target.userId)
		if section == false then
			call.fail("staff.err.lookup", { name = target.name })
			return
		end
		if section == nil or section.seenAt == 0 then
			call.reply("staff.seen.never", { name = target.name })
			return
		end
		local state, ago = Rules.seenState(false, online, section.seenAt, now())
		call.reply(if state == "online" then "staff.seen.online" else "staff.seen.offline", {
			name = target.name,
			place = section.lastPlace,
			ago = ArgTypes.formatDuration(ago),
		})
	end)

	commands.on("announce", function(call)
		local text, global = Rules.announceScope(call.args.message)
		if global and not context.perms.has(call.player, "staff.announce.global") then
			call.fail("staff.err.announceGlobal")
			return
		end
		local clean = filtered(call, text)
		if clean == nil then
			return
		end
		local to = if global then "*" else call.city or hereName()
		if not deliver({ kind = "announce", to = to, text = clean, by = call.player.Name }) then
			call.fail("staff.err.send")
			return
		end
		if to == "*" then
			call.ok("staff.announce.everywhere")
		else
			call.ok("staff.announce.done", { place = to })
		end
	end)

	commands.on("broadcast", function(call)
		local clean = filtered(call, call.args.message)
		if clean == nil then
			return
		end
		if not deliver({ kind = "broadcast", to = "*", text = clean, by = call.player.Name }) then
			call.fail("staff.err.send")
		end
	end)

	commands.on("sc", function(call)
		local clean = filtered(call, call.args.message)
		if clean == nil then
			return
		end
		if not deliver({ kind = "sc", to = "*", text = clean, by = call.player.Name }) then
			call.fail("staff.err.send")
		end
	end)
end

-- Ficha do painel e do /whois: onde foi visto por último e o vanish.
local function profileLines(target: any, viewer: any): { any }?
	if playerHere(target.userId) then
		local section = context.data.global(playerHere(target.userId))
		if section and section.vanished then
			return {
				{
					label = context.text("staff.profile.vanished", nil, viewer),
					value = context.text("core.panel.yes", nil, viewer),
				},
			}
		end
		return nil
	end
	local section, online = sectionOf(target.userId)
	if not section or section.seenAt == 0 then
		return nil
	end
	local state, ago = Rules.seenState(false, online, section.seenAt, now())
	local value = if state == "online"
		then context.text("staff.profile.onlineIn", { place = section.lastPlace }, viewer)
		else context.text(
			"staff.profile.ago",
			{ ago = ArgTypes.formatDuration(ago), place = section.lastPlace },
			viewer
		)
	return { { label = context.text("staff.profile.seen", nil, viewer), value = value } }
end

-- Marca que o jogador está jogando aqui agora.
local function touch(player: any)
	local section = context.data.global(player)
	if section then
		section.seenAt = now()
		section.lastPlace = hereName()
	end
end

-- Quem sai: some do que estava ligado, e quem o assistia volta para si.
function Staff.forget(player: any)
	local userId = player.UserId
	flying[userId] = nil
	speeds[userId] = nil
	frozen[userId] = nil
	watching[userId] = nil
	for watcher, watched in watching do
		if watched == userId then
			watching[watcher] = nil
			local spectator = playerHere(watcher)
			if spectator then
				Staff.services.focus(spectator, nil)
				context.net:fire("Spectate", spectator, 0)
			end
		end
	end
end

-- Um passo do relógio (a cada seenTickSeconds): atualiza o "visto por último".
function Staff.tick()
	for _, player in Staff.services.players() do
		touch(player)
	end
end

Staff.applyCharacter = applyCharacter
Staff.receive = receive

function Staff.init(ctx: Types.Context)
	context = ctx
	flying, speeds, frozen, watching = {}, {}, {}, {}
	places = Staff.services.places or Places.new({ log = ctx.log })
	if ctx.data then
		ctx.data.onPlayerReady(function(player: any)
			touch(player)
			local section = ctx.data.global(player)
			if section and section.vanished then
				Staff.services.vanish(player, true)
			end
		end)
	end
	if ctx.commands then
		registerCommands(ctx.commands)
	end
	if ctx.panel then
		ctx.panel.profile(profileLines)
	end
end

function Staff.start(ctx: Types.Context)
	if ctx.place == "city" then
		places.start()
	end
	if
		not Staff.services.subscribe(function(message: any)
			if type(message) == "table" and message.server ~= Staff.services.serverId then
				receive(message)
			end
		end)
	then
		ctx.log:warn("sem MessagingService: /announce -g, /broadcast e /sc ficam só neste servidor")
	end

	local function watch(player: Player)
		player.CharacterAdded:Connect(function()
			applyCharacter(player)
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		touch(player)
		Staff.forget(player)
	end)

	while true do
		task.wait(ctx.config.seenTickSeconds)
		local ok, problem = pcall(Staff.tick)
		if not ok then
			ctx.log:error("visto por último: %s", tostring(problem))
		end
	end
end

return Staff
