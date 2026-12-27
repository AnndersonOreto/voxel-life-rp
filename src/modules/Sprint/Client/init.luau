--!strict
-- Runtime do Sprint no cliente: a barra da stamina, o botão do celular e a câmera mais aberta.
-- A corrida em si está em Shared/Simulation.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CoreSimulation = require(ReplicatedStorage.Shared.Core.Simulation)
local Rules = require(ReplicatedStorage.Modules.Sprint.Rules)
local Stamina = require(ReplicatedStorage.Modules.Vitals.Stamina)
local Types = require(ReplicatedStorage.Shared.Core.Types)
local VitalsRules = require(ReplicatedStorage.Modules.Vitals.Rules)

local Sprint = {}

local BAR_SECONDS = 0.1
local WIDER = 9 -- graus que a câmera abre
local WIDER_SPEED = 7 -- por segundo: quanto maior, mais rápido abre e fecha

local wide = true -- a preferência do jogador (/sprint camera)

function Sprint.init(ctx: Types.Context)
	Rules.tune(ctx.config)
	ctx.configChanged:Connect(function()
		Rules.tune(ctx.config)
	end)
	ctx.net:on("Camera", function(on: boolean)
		wide = on
	end)
end

function Sprint.start(ctx: Types.Context)
	local me = Players.LocalPlayer
	local bar, button = ctx.hud.slot("sprint"), ctx.hud.slot("correr")

	local function myRoot(): BasePart?
		local character = me.Character
		return if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	end

	-- Aparece ao correr e fica até a stamina parar de subir.
	local function showBar()
		local root = myRoot()
		local value = if root then Stamina.read(root, time()) else nil
		if root == nil or value == nil then
			bar.clear()
			button.set({ on = false })
			return
		end
		local limit = root:GetAttribute(Stamina.LIMIT) :: number
		local running = root:GetAttribute(Rules.RUNNING) == true
		if running or value < limit then
			local max = root:GetAttribute(Stamina.MAX) or VitalsRules.BASE
			bar.set({
				value = value,
				max = max,
				mark = VitalsRules.mark(max, limit < VitalsRules.BASE, limit),
				alert = root:GetAttribute(Rules.TIRED) == true,
			})
		else
			bar.clear()
		end
		button.set({ on = root:GetAttribute(Rules.TOGGLED) == true })
	end

	local sinceBar = 0
	local added = 0 -- graus que a corrida pôs na câmera
	RunService.RenderStepped:Connect(function(dt: number)
		sinceBar += dt
		if sinceBar >= BAR_SECONDS then
			sinceBar = 0
			showBar()
		end

		local root = myRoot()
		local running = root ~= nil and root:GetAttribute(Rules.RUNNING) == true
		local target = if running and wide and not GuiService.ReducedMotionEnabled then WIDER else 0
		local camera = workspace.CurrentCamera
		if camera and added ~= target then
			local after = added + (target - added) * (1 - math.exp(-WIDER_SPEED * dt))
			if math.abs(after - target) < 0.02 then
				after = target
			end
			-- Soma só a diferença: não atropela outro zoom.
			camera.FieldOfView += after - added
			added = after
		end
	end)

	-- Com o celular do jogo aberto, só se anda.
	task.spawn(function()
		local busy = me:WaitForChild(CoreSimulation.CONTEXT_NAME):WaitForChild("SprintBusyAction") :: InputAction
		ctx.phone.toggled:Connect(function(open: boolean)
			busy:Fire(open)
		end)
	end)

	-- O botão do celular entra na ação que o servidor criou para este jogador.
	task.spawn(function()
		local context = me:WaitForChild(CoreSimulation.CONTEXT_NAME)
		local action = context:WaitForChild("SprintToggleAction")
		local binding = Instance.new("InputBinding")
		binding.Name = "Toque"
		binding.UIButton = button.button
		binding.Parent = action
	end)
end

return Sprint
