--!strict
-- Runtime do Jobs no cliente: o nome da profissão na HUD, os painéis dos expositores da Agência e
-- a janela da vaga. Quem decide de verdade é o servidor: aqui as mesmas regras (Rules.refusal) só
-- dizem o que mostrar no botão.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Board = require(script.Board)
local Catalog = require(ReplicatedStorage.Modules.Jobs.Catalog)
local JobColors = require(ReplicatedStorage.Shared.Jobs)
local Keys = require(ReplicatedStorage.Shared.Core.Keys)
local LevelRules = require(ReplicatedStorage.Modules.Level.Rules)
local Rules = require(ReplicatedStorage.Modules.Jobs.Rules)
local Scene = require(script.Scene)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)
local Window = require(script.Window)

local Jobs = {}

local LEAVE_STUDS = 5 -- andou isto desde que abriu: a janela fecha
local CHECK_SECONDS = 0.25
local READY_SECONDS = 0.6 -- a tecla que abriu a janela não pega a vaga junto
local NOTICE_SECONDS = 6

type State = {
	job: string,
	takenAt: number,
	bans: { [string]: number },
	open: { [string]: boolean },
	xp: number,
	rank: string?,
}

local state: State? = nil
local changed: () -> () = function() end
local openWindow: (id: string) -> () = function() end

function Jobs.init(ctx: Types.Context)
	ctx.net:on("State", function(sent: any)
		state = sent
		changed()
	end)
	ctx.net:on("Open", function(id: string)
		openWindow(id)
	end)
end

function Jobs.start(ctx: Types.Context)
	local me = Players.LocalPlayer
	local slot = ctx.hud.slot("profissao")
	local vip = ctx.getModule("Vip")
	local keys = Keys.context("VoxelVaga", { Enabled = false, Priority = 3000, Sink = true })
	local window: any

	-- A vaga aberta na janela.
	local shown: string? = nil
	local at: Vector3? = nil
	local openedAt = 0
	local sending, sure = false, false -- esperando o servidor; já apertou uma vez para sair
	local problem: string? = nil -- a última recusa do servidor
	local action: string? = nil -- a profissão que o botão pede agora
	local reframe: ((any) -> ())? = nil
	local leaveScene: (() -> ())? = nil

	local function config(kind: string, id: string): number
		return ctx.config[Catalog.configKey(kind, id)]
	end
	local function salary(id: string): string
		local job = Catalog.get(id) :: Catalog.Job
		local language = ctx.language()
		local least = config("salary", id)
		if job.salaryMax and job.salaryMax > least then
			return ctx.text("jobs.window.range", {
				min = Text.money(language, least),
				max = Text.money(language, job.salaryMax),
			})
		end
		return Text.money(language, least)
	end
	-- "9 min 40 s", "1 h 5 min": as duas maiores partes.
	local function time(seconds: number): string
		local left = math.ceil(seconds)
		local parts = {}
		for _, unit in { { "d", 86400 }, { "h", 3600 }, { "min", 60 }, { "s", 1 } } do
			local size = unit[2] :: number
			if left >= size and #parts < 2 then
				table.insert(parts, `{left // size} {unit[1]}`)
				left %= size
			end
		end
		return table.concat(parts, " ")
	end

	-- O botão e o aviso, conforme o que o jogador pode fazer agora.
	local function offer(id: string, now: State, level: number): (string, string, boolean)
		local cooldown = ctx.config.cooldownMinutes * 60
		local why, number = Rules.refusal(id, {
			job = now.job,
			takenAt = now.takenAt,
			bans = now.bans,
			open = now.open,
			level = level,
			needed = config("level", id),
			vip = vip.is(),
			now = workspace:GetServerTimeNow(),
			cooldown = cooldown,
		})
		action = nil
		if why == "mine" then
			local note = if id == Rules.NONE then "jobs.window.note.none" else "jobs.window.note.mine"
			return ctx.text("jobs.window.mine"), ctx.text(note), false
		elseif id == Rules.NONE then
			-- No expositor do Desempregado, quem tem profissão sai dela.
			action = Rules.NONE
			local button = ctx.text(if sure then "jobs.window.quit.sure" else "jobs.window.quit")
			return button, ctx.text("jobs.window.note.quit", { job = ctx.text(`core.job.{now.job}`) }), true
		elseif why == nil then
			action = id
			local note = if cooldown > 0
				then ctx.text("jobs.window.note.take", { time = time(cooldown) })
				else ctx.text("jobs.window.note.take.now")
			return ctx.text("jobs.window.take"), note, false
		end
		local args = { job = ctx.text(`core.job.{id}`), level = number, time = if number then time(number) else nil }
		if why == "level" then
			return ctx.text("jobs.window.level.short", args), ctx.text("jobs.window.note.level", args), false
		elseif why == "vip" then
			return ctx.text("jobs.window.vip"), ctx.text("jobs.window.note.vip"), false
		elseif why == "banned" then
			return ctx.text("jobs.window.banned"), ctx.text("jobs.err.banned", args), false
		elseif why == "wait" then
			return ctx.text("jobs.window.wait", args), ctx.text("jobs.window.note.wait"), false
		end
		return ctx.text("jobs.soon"), ctx.text("jobs.window.note.soon"), false
	end

	local function render()
		local id, now = shown, state
		local job = id and Catalog.get(id)
		if id == nil or now == nil or job == nil then
			return
		end
		local level = me:GetAttribute(LevelRules.LEVEL) or 0
		local button, note, danger = offer(id, now, level)
		local group = string.upper(ctx.text(`jobs.group.{job.group}`))
		if job.study then
			group ..= ` · {string.upper(ctx.text("jobs.study"))}`
		end
		window.render({
			group = group,
			name = ctx.text(`core.job.{id}`),
			about = ctx.text(`jobs.about.{id}`),
			color = JobColors.Colors[id],
			level = tostring(config("level", id)),
			you = ctx.text("jobs.window.you", { level = level }),
			short = level < config("level", id),
			salary = salary(id),
			extra = if job.extra then ctx.text(`jobs.extra.{id}`) else nil,
			button = if sending then ctx.text("jobs.window.sending") else button,
			enabled = action ~= nil and not sending,
			danger = danger,
			note = problem or note,
			bad = problem ~= nil,
		})
	end

	local function closeWindow()
		if shown == nil then
			return
		end
		shown, at, action, problem = nil, nil, nil, nil
		if leaveScene then
			leaveScene()
		end
		reframe, leaveScene = nil, nil
		window.close()
		keys.Enabled = false
		ctx.hud.cover(nil)
		ctx.interact.window(nil)
	end

	local function press()
		local wanted, id = action, shown
		if wanted == nil or sending or os.clock() - openedAt < READY_SECONDS then
			return
		elseif wanted == Rules.NONE and not sure then
			sure = true
			render()
			return
		end
		sending, problem = true, nil
		render()
		local ok, reply = pcall(function()
			return ctx.net:invoke("Take", wanted)
		end)
		sending, sure = false, false
		local done = ok and type(reply) == "table" and reply.ok
		local message = if ok and type(reply) == "table" then reply.message else ctx.text("core.interact.error")
		ctx.hud.sound(if done then "concluido" else "erro")
		if done then
			if shown == id then
				closeWindow()
			end
			-- A profissão nova já aparece grande no centro (servidor).
			if wanted == Rules.NONE then
				ctx.hud.label("esquerda", message, { seconds = NOTICE_SECONDS })
			end
		elseif shown == id then
			problem = message
			render()
		end
	end

	window = Window.new({
		parent = me:WaitForChild("PlayerGui"),
		text = ctx.text,
		onPress = press,
		onClose = closeWindow,
		onFrame = function(frame: any)
			if reframe then
				reframe(frame)
			end
		end,
	})

	-- Onde o jogador está, ou nil se ele está morto ou sem personagem.
	local function standing(): Vector3?
		local character = me.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		return if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then root.Position else nil
	end

	openWindow = function(id: string)
		local here = standing()
		if state == nil or here == nil or Catalog.get(id) == nil then
			return
		end
		closeWindow()
		ctx.hud.cover(closeWindow)
		ctx.interact.window(closeWindow)
		shown, at, openedAt = id, here, os.clock()
		sending, sure, problem = false, false, nil
		keys.Enabled = true
		render()
		reframe, leaveScene = Scene.open(id, window.frame())
		window.open()
	end

	local writeBoards = Board.start({
		text = ctx.text,
		level = function(id: string): number
			return config("level", id)
		end,
		salary = salary,
		isOpen = function(id: string): boolean?
			return if state then state.open[id] == true else nil
		end,
	})

	changed = function()
		slot.set({ text = ctx.text(`core.job.{if state then state.job else Rules.NONE}`) })
		writeBoards()
		render()
	end
	Keys.bind(keys, "PegarVaga", { Enum.KeyCode.E }, function()
		-- Sem nada para pegar, a mesma tecla fecha.
		if action or sending then
			press()
		elseif os.clock() - openedAt >= READY_SECONDS then
			closeWindow()
		end
	end)
	Keys.bind(keys, "FecharVaga", { Enum.KeyCode.ButtonB }, closeWindow)
	Keys.mount(keys)
	ctx.languageChanged:Connect(function()
		changed()
	end)
	ctx.configChanged:Connect(function()
		changed()
	end)
	me:GetAttributeChangedSignal(LevelRules.LEVEL):Connect(render)
	changed()

	-- Saiu de perto ou morreu: a janela fecha. A espera anda na tela.
	local tick = 0
	while true do
		task.wait(CHECK_SECONDS)
		local from = at
		if from then
			local here = standing()
			if here == nil or (here - from).Magnitude > LEAVE_STUDS then
				closeWindow()
			else
				tick += 1
				if tick % 4 == 0 then
					render()
				end
			end
		end
	end
end

return Jobs
