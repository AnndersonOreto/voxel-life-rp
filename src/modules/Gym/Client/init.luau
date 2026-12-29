--!strict
-- Runtime do Gym no cliente: as peças dos aparelhos, a câmera e a tela do treino, e o cartão no app
-- Fitness. Quem conta os toques é a simulação (Shared/Simulation).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Card = require(script.Card)
local CoreSimulation = require(ReplicatedStorage.Shared.Core.Simulation)
local Keys = require(ReplicatedStorage.Shared.Core.Keys)
local Machinery = require(script.Machinery)
local Pass = require(script.Pass)
local Rules = require(ReplicatedStorage.Modules.Gym.Rules)
local Style = require(ReplicatedStorage.Shared.Style)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)
local View = require(script.View)
local VitalsRules = require(ReplicatedStorage.Modules.Vitals.Rules)
local Window = require(script.Window)

local Gym = {}

local C = Style.Gym
local HURRY_SECONDS = 3 -- o tempo da repetição fica vermelho no fim
local WIDE = 1.2 -- em telas mais estreitas do que isto (celular em pé), a câmera se afasta
local FAR = 1.7

function Gym.init(ctx: Types.Context)
	Rules.tune(ctx.config)
	ctx.configChanged:Connect(function()
		Rules.tune(ctx.config)
	end)
	ctx.getModule("Vitals").card(function(page: any)
		Card.draw(ctx, page)
	end)
	-- Cansado: o botão do aparelho mostra quanto falta.
	ctx.interact.caption("gym.action", function(point: any): string?
		local machine = point.args.id
		local ends = Players.LocalPlayer:GetAttribute(VitalsRules.REST[Rules.KIND_OF[machine]]) or 0
		local left = ends - workspace:GetServerTimeNow()
		if left <= 0 then
			return nil
		end
		return ctx.text("gym.action.rest", { machine = ctx.text(`gym.machine.{machine}`), time = Text.clock(left) })
	end)
end

function Gym.start(ctx: Types.Context)
	Pass.start(ctx)
	local me = Players.LocalPlayer
	local keys = Keys.context("VoxelTreino", { Enabled = false, Priority = 3000, Sink = true })
	local window: any = nil
	local leaveView: (() -> ())? = nil
	local training: string? = nil

	local function leave()
		ctx.net:fire("Leave")
	end

	local function close()
		if training == nil then
			return
		end
		training = nil
		if leaveView then
			leaveView()
			leaveView = nil
		end
		window.close()
		keys.Enabled = false
		ctx.hud.cover(nil)
		ctx.interact.window(nil)
	end

	local function open(id: string, state: Rules.State, model: Model)
		training = id
		keys.Enabled = true
		ctx.hud.cover(leave)
		ctx.interact.window(leave)
		local screen = workspace.CurrentCamera.ViewportSize
		local back = math.clamp(WIDE * screen.Y / math.max(1, screen.X), 1, FAR)
		leaveView = View.open(state.machine, model.WorldPivot, { model, me.Character :: Instance }, back)
		window.open()
	end

	-- O que a tela mostra agora.
	local function look(state: Rules.State, now: number): any
		local tuning = Rules.tuning
		local bar = Rules.bar(state, now)
		local view = {
			title = ctx.text(`gym.machine.{state.machine}`),
			bar = bar,
			push = ctx.text(`gym.hud.push.{state.machine}`),
		} :: any
		if Rules.isStrength(state.machine) then
			local left = math.ceil(tuning.repSeconds - math.max(0, now - state.since))
			view.color = if now < state.lock then C.good else C.strength
			view.lines = {
				{ name = ctx.text("gym.hud.reps"), value = `{state.reps} / {Rules.REPS}` },
				{
					name = ctx.text("gym.hud.time"),
					value = tostring(math.max(0, left)),
					color = if left <= HURRY_SECONDS then C.bad else nil,
				},
			}
			return view
		end
		local passed = math.clamp(now - state.start, 0, tuning.cardioSeconds)
		local share = if passed > 0 then math.min(1, Rules.good(state, now) / passed) else 0
		view.color = if bar < tuning.cardioFloor then C.bad else C.stamina
		view.mark = tuning.cardioFloor
		view.lines = {
			{ name = ctx.text("gym.hud.time"), value = Text.clock(math.ceil(tuning.cardioSeconds - passed)) },
			{
				name = ctx.text("gym.hud.pace"),
				value = `{math.floor(share * 100 + 0.5)}%`,
				color = if passed <= 0 then nil elseif share >= tuning.cardioShare then C.good else C.bad,
			},
		}
		return view
	end

	window = Window.new({
		parent = me:WaitForChild("PlayerGui"),
		text = ctx.text,
		onClose = leave,
	})
	-- O botão do celular entra na ação que o servidor criou para este jogador.
	task.spawn(function()
		local action = me:WaitForChild(CoreSimulation.CONTEXT_NAME):WaitForChild("GymPushAction")
		local binding = Instance.new("InputBinding")
		binding.Name = "Toque"
		binding.UIButton = window.push
		binding.Parent = action
	end)

	Keys.bind(keys, "SairDoTreino", { Enum.KeyCode.E, Enum.KeyCode.ButtonB }, leave)
	Keys.mount(keys)
	Machinery.start()

	RunService.PreRender:Connect(function(dt: number)
		local character = me.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local id = root and root:GetAttribute(Rules.POINT)
		local state = if root and id then Rules.read(root) else nil
		local model = Machinery.model(id)
		if state == nil or model == nil then
			close()
		elseif training ~= id then
			close()
			open(id, state, model)
		end
		if state and training then
			window.render(look(state, time()), dt)
		end
	end)
end

return Gym
