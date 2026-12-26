--!strict
-- Grupo da simulação (Server Authority) da corrida: muda a velocidade e gasta a stamina, no
-- servidor e na previsão do cliente. O cliente só manda as teclas.
--
-- Quem quiser impedir a corrida (algemas, ferimento, /speed) muda o Humanoid.WalkSpeed: a
-- corrida só começa na velocidade normal e, se outro muda a velocidade no meio, ela para sem
-- mexer no valor dele.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Lean = require(script.Parent.Lean)
local Rules = require(script.Parent.Rules)
local Stamina = require(ReplicatedStorage.Modules.Vitals.Stamina)

local Simulation = {}

local LEAN_STUDS = 150 -- da câmera

Simulation.Actions = {
	-- Segurar.
	{ Name = "SprintAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.LeftShift } },
	-- Ligar e desligar: controle e o botão do celular (Client).
	{ Name = "SprintToggleAction", Type = Enum.InputActionType.Bool, Keys = { Enum.KeyCode.ButtonL3 } },
}

local function pressed(context: Instance, name: string): boolean
	local action = context:FindFirstChild(name) :: InputAction?
	return action ~= nil and action:GetState() == true
end

local function isAt(speed: number, target: any): boolean
	return type(target) == "number" and math.abs(speed - target) < 0.01
end

function Simulation.SimulatePlayer(_player: Player, humanoid: Humanoid, root: BasePart, context: Instance, _dt: number)
	local now = time()
	local stamina = Stamina.read(root, now)
	if stamina == nil then
		return -- o servidor ainda não pôs a stamina
	end
	local tuning = Rules.tuning
	local was = root:GetAttribute(Rules.RUNNING) == true
	local mine = isAt(humanoid.WalkSpeed, if was then root:GetAttribute(Rules.SPEED) else Rules.WALK_SPEED)

	local tap = pressed(context, "SprintToggleAction")
	local state = Rules.step({
		running = was,
		tired = root:GetAttribute(Rules.TIRED) == true,
		toggled = root:GetAttribute(Rules.TOGGLED) == true,
	}, {
		stamina = stamina,
		limit = root:GetAttribute(Stamina.LIMIT) :: number,
		held = pressed(context, "SprintAction"),
		tapped = tap and root:GetAttribute(Rules.TAPPED) ~= true,
		moving = humanoid.MoveDirection.Magnitude > 0.1,
		free = mine and not root.Anchored and not humanoid.Sit and humanoid.Health > 0,
	}, tuning.minimum)

	if state.running ~= was then
		root:SetAttribute(Rules.SINCE, now)
		Stamina.set(root, now, stamina, if state.running then -tuning.spend else nil)
		if state.running then
			humanoid.WalkSpeed = tuning.speed
			root:SetAttribute(Rules.SPEED, tuning.speed)
		elseif mine then
			humanoid.WalkSpeed = Rules.WALK_SPEED
		end
	end
	for name, value in
		{
			[Rules.RUNNING] = state.running,
			[Rules.TIRED] = state.tired,
			[Rules.TOGGLED] = state.toggled,
			[Rules.TAPPED] = tap,
		}
	do
		if root:GetAttribute(name) ~= value then
			root:SetAttribute(name, value)
		end
	end
	Lean.apply(root.Parent :: Instance, root, now)
end

-- O cliente não prevê os outros jogadores: aqui só a pose deles, para quem está perto.
function Simulation.Simulate(_dt: number)
	local camera = workspace.CurrentCamera
	if RunService:IsServer() or camera == nil then
		return
	end
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if
			character
			and root
			and root:IsA("BasePart")
			and RunService:GetPredictionStatus(root) == Enum.PredictionStatus.None
			and (camera.CFrame.Position - root.Position).Magnitude < LEAN_STUDS
		then
			Lean.apply(character, root, time())
		end
	end
end

return Simulation
