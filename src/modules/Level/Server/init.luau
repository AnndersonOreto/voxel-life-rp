--!strict
-- Runtime do Level no servidor: conta o tempo ativo, dá XP e nível e decide quem está ausente.
--
-- Para os outros módulos:
--   Level.LevelUp:Connect(fn(player, nível novo, quantos subiu, "time" ou "staff"))
--   Level.AfkChanged:Connect(fn(player, ausente))
--   Level.get(player)     -- { level, xp }, ou nil se os dados ainda não carregaram
--   Level.isAfk(player)   -- ausente? (salário e outros contadores param junto; a fome não)
--   Level.active(player)  -- o jogador fez algo de propósito (usou o inventário, o telefone...)
--
-- Conta como ativo: andar, dirigir, usar um ponto de interação, falar no chat e o que os
-- módulos avisarem com Level.active. Ser levado (passageiro, trem, puxado pela staff) e pular
-- no mesmo lugar não contam.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.Level.Rules)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Level = {}

Level.LevelUp = Signal.new()
Level.AfkChanged = Signal.new()

local TICK_SECONDS = 1
local VANISH_ATTRIBUTE = "VoxelVanish"

-- O que mexe no Roblox de verdade (os testes trocam).
Level.services = {
	now = os.clock,
	-- Onde o personagem está e se o próprio jogador está mandando ele andar (ou o veículo).
	sample = function(player: any): (Vector3?, boolean)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = humanoid and humanoid.RootPart
		if root == nil then
			return nil, false
		end
		local seat = humanoid.SeatPart
		if seat then
			local driving = seat:IsA("VehicleSeat") and (seat.ThrottleFloat ~= 0 or seat.SteerFloat ~= 0)
			return root.Position, driving
		end
		return root.Position, humanoid.MoveDirection.Magnitude > 0.1
	end,
	publish = function(player: any, name: string, value: any)
		player:SetAttribute(name, value)
	end,
	find = function(userId: number): any
		return Players:GetPlayerByUserId(userId)
	end,
}

type State = {
	lastAt: number, -- última ação de propósito
	anchor: Vector3?, -- de onde se mede quanto andou
	pushed: boolean, -- mandou andar desde a âncora
	afk: boolean,
}

local context: Types.Context
local cities: any -- o módulo Cities, dono das horas globais
local states: { [any]: State } = {}

local function stateOf(player: any): State
	local state = states[player]
	if state == nil then
		state = { lastAt = Level.services.now(), pushed = false, afk = false }
		states[player] = state
	end
	return state
end

local function publish(player: any, section: any)
	Level.services.publish(player, Rules.LEVEL, section.level)
	Level.services.publish(player, Rules.XP, section.xp)
end

local function setAfk(player: any, state: State, afk: boolean)
	if state.afk == afk then
		return
	end
	state.afk = afk
	Level.services.publish(player, Rules.AFK, if afk then true else nil)
	if afk then
		context.hud.label(player, "esquerda", "level.afk.label")
	else
		context.hud.clear(player, "esquerda")
	end
	cities.pauseHours(player, afk)
	Level.AfkChanged:Fire(player, afk)
end

-- Aviso grande para quem subiu e brilho para todos (menos se a staff está invisível).
local function celebrate(player: any, level: number, gained: number, source: string)
	context.hud.label(player, "centro", "level.up", { level = level }, { sub = "level.up.sub" })
	if player:GetAttribute(VANISH_ATTRIBUTE) == true then
		context.net:fire("LeveledUp", player, player.UserId)
	else
		context.net:fireAll("LeveledUp", player.UserId)
	end
	Level.LevelUp:Fire(player, level, gained, source)
end

function Level.get(player: any): { level: number, xp: number }?
	local section = context.data.player(player)
	return if section then { level = section.level, xp = section.xp } else nil
end

function Level.isAfk(player: any): boolean
	local state = states[player]
	return state ~= nil and state.afk
end

function Level.active(player: any)
	local state = stateOf(player)
	state.lastAt = Level.services.now()
	setAfk(player, state, false)
end

-- Um passo do contador: seconds desde o anterior.
function Level.tick(player: any, seconds: number)
	local section = context.data.player(player)
	if section == nil then
		return
	end
	local config = context.config
	local state = stateOf(player)

	local position, pushing = Level.services.sample(player)
	if position then
		state.pushed = state.pushed or pushing
		local from = state.anchor or position
		state.anchor = from
		if Vector3.new(position.X - from.X, 0, position.Z - from.Z).Magnitude >= config.moveStuds then
			if state.pushed then
				Level.active(player)
			end
			state.anchor = position
			state.pushed = false
		end
	end

	setAfk(player, state, Level.services.now() - state.lastAt >= config.afkMinutes * 60)
	if state.afk then
		return
	end

	section.playtime += seconds
	local xp = section.xp
	local gained = Rules.advance(section, seconds, config.minutesPerXp, config.xpPerLevel)
	if gained > 0 or section.xp ~= xp then
		publish(player, section)
	end
	if gained > 0 then
		celebrate(player, section.level, gained, "time")
	elseif section.xp > xp then
		-- O XP que fecha um nível fica só com o som do nível.
		context.net:fire("GainedXp", player)
	end
end

function Level.forget(player: any)
	states[player] = nil
end

-- Mudanças da staff, também para quem está offline (valem quando ele entrar).
local function apply(player: any, section: any, body: any): any
	local before = section.level
	section.level = Rules.clampLevel(if body.add then before + body.add else body.set)
	publish(player, section)
	if section.level > before then
		celebrate(player, section.level, section.level - before, "staff")
	end
	return true
end

-- Responde a quem mandou, conforme a mudança foi feita, ficou esperando ou falhou.
local function answer(call: any, key: string, args: { [string]: any }, ok: boolean, problem: string?)
	local target = call.args.target
	args.name = target.name
	if not ok then
		context.log:warn("mudança em %s: %s", target.name, tostring(problem))
		call.fail("level.err.save", args)
	elseif Level.services.find(target.userId) then
		call.ok(key, args)
	else
		call.ok("level.later", args)
	end
end

local function registerCommands(commands: any)
	commands.on("level", function(call)
		local section = context.data.player(call.player)
		if section == nil then
			call.fail("level.err.loading")
			return
		end
		local config = context.config
		call.reply("level.mine", {
			level = section.level,
			xp = section.xp,
			needed = config.xpPerLevel,
			minutes = Rules.minutesLeft(section, config.minutesPerXp, config.xpPerLevel),
		})
	end)
	commands.on("level set", function(call)
		local ok, problem = context.data.sendAsync("player", call.args.target.userId, { set = call.args.value })
		answer(call, "level.set", { level = call.args.value }, ok, problem)
	end)
	commands.on("level add", function(call)
		local ok, problem = context.data.sendAsync("player", call.args.target.userId, { add = call.args.value })
		answer(call, "level.added", { count = call.args.value }, ok, problem)
	end)
	commands.on("playtime", function(call)
		local section, hours = context.data.player(call.player), cities.globalHours(call.player)
		if section == nil or hours == nil then
			call.fail("level.err.loading")
			return
		end
		call.reply("level.playtime", { city = Rules.hours(section.playtime), all = Rules.hours(hours * 3600) })
	end)
	commands.on("playtime global set", function(call)
		local hours = call.args.hours
		local ok, problem = cities.setGlobalHoursAsync(call.args.target.userId, hours)
		answer(call, "level.playtime.set", { hours = hours }, ok, problem)
	end)
	commands.on("afk check", function(call)
		local target = call.args.target
		local player = Level.services.find(target.userId)
		if player == nil then
			call.fail("level.err.notHere", { name = target.name })
			return
		end
		local idle = Rules.hours(Level.services.now() - stateOf(player).lastAt)
		call.reply(if Level.isAfk(player) then "level.afk.yes" else "level.afk.no", { name = target.name, idle = idle })
	end)
end

-- Linhas da ficha do jogador (painel e /whois): só de quem está nesta cidade agora.
local function profileLines(target: any, viewer: any): { any }?
	local player = Level.services.find(target.userId)
	local section = player and context.data.player(player)
	if section == nil then
		return nil
	end
	local lines = {
		{
			label = context.text("level.profile.level", nil, viewer),
			value = `{section.level} ({section.xp}/{context.config.xpPerLevel} XP)`,
		},
		{ label = context.text("level.profile.playtime", nil, viewer), value = Rules.hours(section.playtime) },
	}
	if Level.isAfk(player) then
		local idle = Rules.hours(Level.services.now() - stateOf(player).lastAt)
		table.insert(lines, { label = context.text("level.afk.tag", nil, viewer), value = idle })
	end
	return lines
end

function Level.init(ctx: Types.Context)
	context = ctx
	cities = ctx.getModule("Cities")
	ctx.data.onMessage(apply)
	ctx.data.onPlayerReady(function(player: any)
		local section = ctx.data.player(player)
		if section then
			publish(player, section)
			-- O tempo de carregar não conta como parado.
			stateOf(player).lastAt = Level.services.now()
		end
	end)
	registerCommands(ctx.commands)
	if ctx.panel then
		ctx.panel.profile(profileLines)
	end
	ctx.interact.used:Connect(Level.active)
	ctx.chat.onMessage(function(player: any)
		if player then
			Level.active(player)
		end
	end)
end

function Level.start()
	Players.PlayerRemoving:Connect(Level.forget)
	local last = os.clock()
	while true do
		task.wait(TICK_SECONDS)
		local now = os.clock()
		local passed = now - last
		last = now
		for _, player in Players:GetPlayers() do
			Level.tick(player, passed)
		end
	end
end

return Level
