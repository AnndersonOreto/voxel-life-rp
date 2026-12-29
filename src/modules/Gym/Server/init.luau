--!strict
-- Runtime do Gym no servidor: põe os aparelhos nos pontos, diz quem pode treinar, põe e tira o jogador
-- do aparelho e guarda os treinos, a perda e a mensalidade. O treino em si roda na simulação.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Equipment = require(script.Equipment)
local Machines = require(ReplicatedStorage.Modules.Gym.Machines)
local Rules = require(ReplicatedStorage.Modules.Gym.Rules)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Tuning = require(script.Tuning)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Gym = {}

local MACHINE, PASS = "aparelho", "mensalidade"
local DAY = 86400
local DESK_STUDS = 16 -- até onde a recepção atende
local REFRESH_SECONDS = 60 -- de quanto em quanto tempo olha o /gym loss de outra cidade
local WATCH_SECONDS = 0.1
local NOTICE_SECONDS = 4
local DONE_SECONDS = 5
local AWAY_STUDS = 4 -- tirado do aparelho por outro motivo (a staff o levou para outro lugar)

type Session = {
	id: string, -- o ponto
	machine: string,
	kind: string,
	root: any,
	spot: CFrame,
	back: CFrame, -- onde ele estava
}

local context: Types.Context
local eco: any
local vitals: any
local tuning: any
local folder: Folder? = nil
local models: { [string]: Model } = {} -- id do ponto -> aparelho
local taken: { [string]: any } = {} -- id do ponto -> jogador
local sessions: { [any]: Session } = {}

-- O que mexe no Roblox de verdade (os testes trocam).
Gym.services = {
	store = nil :: any,
	now = os.time,
	time = time, -- o relógio da simulação
	find = function(userId: number): any
		return Players:GetPlayerByUserId(userId)
	end,
	-- O HumanoidRootPart de quem pode treinar agora, ou nil (morto, sentado, sem personagem).
	root = function(player: any): any
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if humanoid == nil or root == nil or humanoid.Health <= 0 or humanoid.Sit or root.Anchored then
			return nil
		end
		return root
	end,
	-- Pular com a tecla do treino não pode: prende e solta também o pulo.
	hold = function(player: any, root: any, at: CFrame, held: boolean)
		local humanoid = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, not held)
			if held then
				humanoid:UnequipTools()
			end
		end
		context.guard.allowTeleport(player)
		root.AssemblyLinearVelocity = Vector3.zero
		root.Anchored = held
		root.CFrame = at
	end,
	publish = function(player: any, name: string, value: any)
		player:SetAttribute(name, value)
	end,
	floor = function(position: Vector3): number
		local ignore: { Instance } = { folder :: any }
		for _, player in Players:GetPlayers() do
			if player.Character then
				table.insert(ignore, player.Character)
			end
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = ignore
		params.RespectCanCollide = true
		local hit = workspace:Raycast(position, Vector3.new(0, -14, 0), params)
		return if hit then hit.Position.Y else position.Y - 3
	end,
}

local function money(player: any, amount: number): string
	return Text.money(context.language(player), amount)
end

local function kindName(player: any, kind: string): string
	return context.text(`gym.kind.{kind}`, nil, player)
end

-- O jogador pediu algo que não dá agora: o motivo, com o som de erro. O tempo sai na cor de espera.
local function refuse(player: any, key: string, args: { [string]: any }?)
	context.hud.label(player, "baixo", key, args, {
		seconds = NOTICE_SECONDS,
		sound = "erro",
		accent = if args and args.time then "espera" else nil,
	})
end

-- Treinos e níveis -------------------------------------------------------------------------

local function publish(player: any, section: any)
	for _, kind in Rules.KINDS do
		Gym.services.publish(player, Rules.TRAININGS[kind], section[kind])
		Gym.services.publish(player, Rules.LEVEL[kind], section[kind .. "Level"])
	end
	Gym.services.publish(player, Rules.PASS, section.passUntil)
end

-- Muda os treinos e, com eles, o nível e o bônus. Devolve o nível de antes e o de agora.
local function setTrainings(
	player: any,
	section: any,
	kind: string,
	trainings: number,
	level: number?
): (number, number)
	local before = section[kind .. "Level"]
	local now = level or Rules.level(trainings, before)
	section[kind] = trainings
	section[kind .. "Level"] = now
	section[kind .. "Idle"] = 0
	vitals.setBonus(player, kind, now * Rules.BONUS)
	publish(player, section)
	return before, now
end

function Gym.loseMinutes(): number
	return tuning.loseMinutes() or context.config.loseMinutes
end

-- O tempo de jogo sem treinar vai tirando treinos, um de cada vez.
function Gym.pass(player: any, seconds: number)
	local section = context.data.player(player)
	local limit = Gym.loseMinutes() * 60
	if section == nil or limit <= 0 then
		return
	end
	for _, kind in Rules.KINDS do
		if section[kind] > 0 then
			section[kind .. "Idle"] += seconds
			if section[kind .. "Idle"] >= limit then
				local before, now = setTrainings(player, section, kind, section[kind] - 1)
				context.hud.label(
					player,
					"esquerda",
					if now < before then "gym.lost.level" else "gym.lost.training",
					{ kind = kindName(player, kind), level = now },
					{ seconds = 7 }
				)
			end
		end
	end
end

-- O treino ---------------------------------------------------------------------------------

-- Por que este jogador não pode treinar neste aparelho agora (chave e valores), ou nil.
function Gym.refusal(player: any, id: string, kind: string): (string?, { [string]: any }?)
	local section = context.data.player(player)
	local body = vitals.get(player)
	if section == nil or body == nil then
		return "gym.err.loading", nil
	elseif sessions[player] then
		return "gym.err.training", nil
	elseif taken[id] then
		return "gym.err.taken", nil
	elseif section.passUntil <= Gym.services.now() then
		return "gym.err.pass", nil
	end
	local rest = vitals.rest(player, kind)
	if rest and rest > 0 then
		return `gym.err.rest.{kind}`, { time = Text.clock(rest) }
	elseif kind == "vida" and body.hungry then
		return "gym.err.hungry", nil
	elseif kind == "stamina" and body.thirsty then
		return "gym.err.thirsty", nil
	end
	return nil, nil
end

local function free(player: any): Session?
	local session = sessions[player]
	if session then
		sessions[player] = nil
		taken[session.id] = nil
		context.interact.refresh(MACHINE)
	end
	return session
end

-- Tira do aparelho. Quem foi levado para longe fica onde está.
function Gym.stop(player: any)
	local session = free(player)
	if session == nil then
		return
	end
	local root = session.root
	Rules.write(root, nil)
	root:SetAttribute(Rules.POINT, nil)
	local away = (root.Position - session.spot.Position).Magnitude > AWAY_STUDS
	Gym.services.hold(player, root, if away then root.CFrame else session.back, false)
end

function Gym.begin(player: any, id: string, machine: string, base: CFrame): (string?, { [string]: any }?)
	local kind = Rules.KIND_OF[machine]
	local reason, args = Gym.refusal(player, id, kind)
	if reason then
		return reason, args
	end
	local root = Gym.services.root(player)
	if root == nil then
		return "gym.err.body", nil
	end
	local spot = base * Machines.LIST[machine].spot
	local flat = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	sessions[player] = {
		id = id,
		machine = machine,
		kind = kind,
		root = root,
		spot = spot,
		back = if flat.Magnitude > 0.01 then CFrame.lookAlong(root.Position, flat) else CFrame.new(root.Position),
	}
	taken[id] = player
	Gym.services.hold(player, root, spot, true)
	root:SetAttribute(Rules.POINT, id)
	Rules.write(root, Rules.begin(machine, Gym.services.time()))
	context.interact.refresh(MACHINE)
	return nil, nil
end

local function complete(player: any, kind: string)
	local section = context.data.player(player)
	if section == nil then
		return
	end
	local most = Rules.LEVELS * Rules.PER_LEVEL
	local before, now = setTrainings(player, section, kind, math.min(most, section[kind] + 1))
	vitals.startRest(player, kind, context.config.restMinutes * 60)
	local done, missing = Rules.progress(section[kind], now)
	local atMost = now == Rules.LEVELS
	context.hud.label(player, "centro", "gym.done", {
		kind = string.lower(kindName(player, kind)),
		level = now,
		levels = Rules.LEVELS,
		bonus = Rules.BONUS,
		-- No nível máximo conta os treinos dele: 3/3 é tudo em dia.
		done = if atMost then Rules.PER_LEVEL - missing else done,
		need = Rules.PER_LEVEL,
	}, {
		sub = if now > before
			then `gym.done.up.{kind}`
			elseif atMost then "gym.done.max"
			elseif done == 0 then "gym.done.back"
			else "gym.done.next",
		seconds = DONE_SECONDS,
		sound = "concluido",
	})
end

-- Olha quem terminou, falhou ou não está mais no aparelho.
function Gym.watch()
	for player, session in table.clone(sessions) do
		local root = session.root
		if root.Parent == nil then
			free(player) -- o personagem saiu
		elseif (root.Position - session.spot.Position).Magnitude > AWAY_STUDS then
			Gym.stop(player)
		else
			local ended = root:GetAttribute(Rules.NAMES.ended)
			if ended then
				Gym.stop(player)
				if ended == "ok" then
					complete(player, session.kind)
				else
					context.hud.label(
						player,
						"baixo",
						`gym.failed.{session.kind}`,
						{ share = context.config.cardioShare, floor = context.config.cardioFloor },
						{ seconds = NOTICE_SECONDS, sound = "erro" }
					)
				end
			end
		end
	end
end

-- A mensalidade ----------------------------------------------------------------------------

local function atDesk(player: any): boolean
	local root = Gym.services.root(player)
	if root == nil then
		return false
	end
	for _, desk in context.markers.get(PASS) do
		if (desk.part.Position - root.Position).Magnitude <= DESK_STUDS then
			return true
		end
	end
	return false
end

-- Assina a mensalidade, só com o saldo do banco e só quando a de antes acabou (pedido do dono em
-- 28/12). price: o que o jogador viu na tela. Devolve (deu certo, chave de texto, valores).
function Gym.subscribe(player: any, price: number): (boolean, string, { [string]: any }?)
	local section = context.data.player(player)
	local account = eco.get(player)
	if section == nil or account == nil then
		return false, "gym.err.loading"
	end
	local now = Gym.services.now()
	if not atDesk(player) then
		return false, "gym.err.desk"
	elseif section.passUntil > now then
		return false, "gym.pass.note.on"
	elseif price ~= context.config.price then
		return false, "gym.err.price"
	elseif eco.frozen(player) then
		return false, "gym.err.frozen"
	elseif account.bank < price then
		return false, "gym.err.poor", { price = money(player, price) }
	elseif price > 0 and not eco.take(player, "bank", price, "gym.entry.pass", {}) then
		return false, "gym.err.loading"
	end
	section.passUntil = now + context.config.passDays * DAY
	publish(player, section)
	return true, "gym.pass.paid", { days = context.config.passDays }
end

-- Os aparelhos -----------------------------------------------------------------------------

local function baseOf(marker: any): CFrame
	local model = models[marker.id]
	if model then
		return model:GetPivot()
	end
	local flat = marker.part.CFrame.LookVector * Vector3.new(1, 0, 1)
	local at = marker.part.Position
	local position = Vector3.new(at.X, Gym.services.floor(at), at.Z)
	return if flat.Magnitude > 0.01 then CFrame.lookAlong(position, flat) else CFrame.new(position)
end

local function remove(marker: any)
	local player = taken[marker.id]
	if player then
		Gym.stop(player)
	end
	local model = models[marker.id]
	if model then
		models[marker.id] = nil
		model:Destroy()
	end
end

local function place(marker: any)
	remove(marker)
	local model = Equipment.build(marker.fields.aparelho, marker.id, baseOf(marker))
	models[marker.id] = model
	model.Parent = folder
end

-- Staff ------------------------------------------------------------------------------------

-- Também para quem está offline (vale quando ele entrar).
local function apply(player: any, section: any, body: any): any
	if body.kind then
		setTrainings(player, section, body.kind, body.level * Rules.PER_LEVEL, body.level)
	elseif body.days then
		section.passUntil = if body.days > 0 then Gym.services.now() + body.days * DAY else 0
		publish(player, section)
	end
	return true
end

local function lineArgs(section: any): { [string]: any }
	return {
		strength = section.vidaLevel,
		strengthDone = section.vida,
		stamina = section.staminaLevel,
		staminaDone = section.stamina,
		levels = Rules.LEVELS,
		trainings = Rules.LEVELS * Rules.PER_LEVEL,
		days = math.max(0, math.ceil((section.passUntil - Gym.services.now()) / DAY)),
	}
end

local function registerCommands(commands: any)
	commands.on("gym", function(call)
		local section = context.data.player(call.player)
		if section then
			call.reply("gym.mine", lineArgs(section))
		else
			call.fail("gym.err.loading")
		end
	end)
	commands.on("gym check", function(call)
		local target = call.args.target
		local player = Gym.services.find(target.userId)
		local section = player and context.data.player(player)
		if section == nil then
			call.fail("gym.err.notHere", { name = target.name })
			return
		end
		local args = lineArgs(section)
		args.name = target.name
		call.reply("gym.of", args)
	end)
	local function change(call: any, body: any, key: string, args: { [string]: any })
		local target = call.args.target
		args.name = target.name
		local ok, problem = context.data.sendAsync("player", target.userId, body)
		if not ok then
			context.log:warn("mudança em %s: %s", target.name, tostring(problem))
			call.fail("gym.err.save", args)
		else
			call.ok(if Gym.services.find(target.userId) then key else "gym.later", args)
		end
	end
	commands.on("gym set", function(call)
		local kind = if call.args.kind == "forca" then "vida" else "stamina"
		change(call, { kind = kind, level = call.args.level }, "gym.set", {
			kind = kindName(call.player, kind),
			level = call.args.level,
		})
	end)
	commands.on("gym pass", function(call)
		change(call, { days = call.args.days }, "gym.pass.set", { days = call.args.days })
	end)
	commands.on("gym loss", function(call)
		local minutes = call.args.minutes
		if minutes == nil then
			call.reply("gym.loss.now", { minutes = Gym.loseMinutes() })
			return
		end
		local problem = tuning.setAsync(minutes)
		if problem then
			context.log:warn("o tempo de perder treino não mudou: %s", problem)
			call.fail("gym.err.loss")
		else
			call.ok(if minutes == 0 then "gym.loss.off" else "gym.loss.set", { minutes = minutes })
		end
	end)
end

-- Início -----------------------------------------------------------------------------------

function Gym.init(ctx: Types.Context)
	context = ctx
	eco = ctx.getModule("Eco")
	vitals = ctx.getModule("Vitals")
	tuning = Tuning.new(Gym.services.store)
	Rules.tune(ctx.config)
	ctx.configChanged:Connect(function()
		Rules.tune(ctx.config)
	end)
	ctx.data.onMessage(apply)
	ctx.data.onPlayerReady(function(player: any)
		local section = ctx.data.player(player)
		if section then
			for _, kind in Rules.KINDS do
				vitals.setBonus(player, kind, section[kind .. "Level"] * Rules.BONUS)
			end
			publish(player, section)
		end
	end)
	ctx.net:on("Leave", function(player: any)
		Gym.stop(player)
	end)
	ctx.net:handle("Subscribe", function(player: any, price: number)
		local ok, key, args = Gym.subscribe(player, price)
		return { ok = ok, message = ctx.text(key, args, player) }
	end)
	ctx.interact.on(MACHINE, {
		style = "botao",
		color = "comercio",
		action = "gym.action",
		reach = 8,
		offset = CFrame.new(0, -0.2, 0),
		-- Ocupado: o botão some para todo mundo, até o jogador sair.
		view = function(fields, id)
			local machine = fields.aparelho or "supino"
			return {
				args = { machine = `@gym.machine.{machine}`, id = machine },
				active = id == nil or taken[id] == nil,
			}
		end,
		use = function(player, marker)
			local reason, args = Gym.begin(player, marker.id, marker.fields.aparelho, baseOf(marker))
			if reason then
				refuse(player, reason, args)
			end
			return nil
		end,
	})
	ctx.interact.on(PASS, {
		style = "npc",
		color = "comercio",
		title = "gym.desk",
		action = "gym.pass.action",
		icon = "🎫",
		reach = 8,
		offset = CFrame.new(0, 0, -5) * CFrame.Angles(0, math.pi, 0), -- do outro lado do balcão
		look = { camisa = "laranja", calca = "preto" },
		use = function(player)
			ctx.net:fire("Desk", player)
			return nil
		end,
	})
	registerCommands(ctx.commands)
end

function Gym.start(ctx: Types.Context)
	local home = Instance.new("Folder")
	home.Name = Rules.FOLDER
	home.Parent = workspace
	folder = home
	for _, marker in ctx.markers.get(MACHINE) do
		place(marker)
	end
	local function on(run: (marker: any) -> ()): (marker: any) -> ()
		return function(marker: any)
			if marker.kind == MACHINE then
				run(marker)
			end
		end
	end
	ctx.markers.onAdded(on(place))
	ctx.markers.onRemoved(on(remove))
	ctx.markers.onChanged(on(place))
	Players.PlayerRemoving:Connect(free)

	task.spawn(function()
		while true do
			local problem = tuning.loadAsync()
			if problem then
				ctx.log:warn("não deu para ler os ajustes da academia: %s", problem)
			end
			task.wait(REFRESH_SECONDS)
		end
	end)
	local waited = 0
	while true do
		waited += task.wait(WATCH_SECONDS)
		Gym.watch()
		if waited >= 1 then
			for _, player in Players:GetPlayers() do
				Gym.pass(player, waited)
			end
			waited = 0
		end
	end
end

return Gym
