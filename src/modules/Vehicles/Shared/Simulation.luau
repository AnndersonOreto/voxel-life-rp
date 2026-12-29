--!strict
-- Grupo da simulação (Server Authority) dos veículos: lê as teclas do motorista e empurra o carro,
-- no servidor e na previsão do cliente. O cliente só manda as teclas.
--
-- As teclas viram atributos do chassi. Assim quem está perto também simula o carro dos outros, sem
-- receber as teclas deles.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Models = require(script.Parent.Models)
local Physics = require(script.Parent.Physics)
local Rules = require(script.Parent.Rules)

local Simulation = {}

local BOOL, K = Enum.InputActionType.Bool, Enum.KeyCode

Simulation.Actions = {
	{ Name = "DriveGasAction", Type = BOOL, Keys = { K.W, K.Up, K.ButtonR2 } },
	{ Name = "DriveBrakeAction", Type = BOOL, Keys = { K.S, K.Down, K.ButtonL2 } },
	{ Name = "DriveLeftAction", Type = BOOL, Keys = { K.A, K.Left } },
	{ Name = "DriveRightAction", Type = BOOL, Keys = { K.D, K.Right } },
	{ Name = "DriveHandbrakeAction", Type = BOOL, Keys = { K.Space, K.ButtonA } },
	{ Name = "DriveStickAction", Type = Enum.InputActionType.Direction2D, Keys = { K.Thumbstick1 } },
}

local function pressed(context: Instance, name: string): boolean
	local action = context:FindFirstChild(name) :: InputAction?
	return action ~= nil and action:GetState() == true
end

local function put(chassis: BasePart, name: string, value: any)
	if chassis:GetAttribute(name) ~= value then
		chassis:SetAttribute(name, value)
	end
end

-- O chassi do banco em que ele está sentado, se for o do motorista.
local function driven(humanoid: Humanoid): (BasePart?, VehicleSeat?)
	local seat = humanoid.SeatPart
	if seat and seat:IsA("VehicleSeat") and seat.Parent then
		local chassis = seat.Parent:FindFirstChild("Chassi")
		if chassis and chassis:IsA("BasePart") then
			return chassis, seat
		end
	end
	return nil, nil
end

function Simulation.SimulatePlayer(_player: Player, humanoid: Humanoid, _root: BasePart, context: Instance, _dt: number)
	local chassis, seat = driven(humanoid)
	if chassis == nil or seat == nil or RunService:GetPredictionStatus(chassis) == Enum.PredictionStatus.None then
		return
	end
	local gas = (if pressed(context, "DriveGasAction") then 1 else 0)
		- (if pressed(context, "DriveBrakeAction") then 1 else 0)
	local wish = (if pressed(context, "DriveRightAction") then 1 else 0)
		- (if pressed(context, "DriveLeftAction") then 1 else 0)
	local stick = context:FindFirstChild("DriveStickAction") :: InputAction?
	local tilt: any = stick and stick:GetState()
	if wish == 0 and typeof(tilt) == "Vector2" and math.abs(tilt.X) > 0.12 then
		wish = math.clamp(tilt.X, -1, 1)
	end
	put(chassis, Rules.GAS, gas)
	put(chassis, Rules.WISH, wish)
	put(chassis, Rules.HAND, pressed(context, "DriveHandbrakeAction"))
end

local REST_SPEED = 0.6 -- studs/s

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
params.IgnoreWater = true

local function number(value: any): number
	return if type(value) == "number" then value else 0
end

local function step(chassis: BasePart, dt: number)
	local car = chassis.Parent
	local model = Models.get(chassis:GetAttribute(Rules.MODEL))
	local push = chassis:FindFirstChild("Empurra") :: VectorForce?
	local turn = chassis:FindFirstChild("Gira") :: Torque?
	if car == nil or model == nil or push == nil or turn == nil then
		return
	end
	local ignore: { Instance } = { car }
	local driver = false
	for _, seat in car:GetChildren() do
		if seat:IsA("Seat") or seat:IsA("VehicleSeat") then
			local occupant = seat.Occupant
			if occupant and occupant.Parent then
				table.insert(ignore, occupant.Parent)
				driver = driver or seat:IsA("VehicleSeat")
			end
		end
	end
	params.FilterDescendantsInstances = ignore

	-- Sem motorista: freio de mão puxado.
	local gas = if driver then number(chassis:GetAttribute(Rules.GAS)) else 0
	local wish = if driver then number(chassis:GetAttribute(Rules.WISH)) else 0
	local hand = not driver or chassis:GetAttribute(Rules.HAND) == true

	local velocity = chassis.AssemblyLinearVelocity
	local base = Rules.base(chassis, model)
	local angle =
		Physics.steer(model, number(chassis:GetAttribute(Rules.ANGLE)), wish, velocity:Dot(base.LookVector), dt)
	put(chassis, Rules.ANGLE, angle)

	-- Parado, guarda o lugar: sem isto ele anda um tantinho por segundo.
	local rest = chassis:GetAttribute(Rules.REST)
	if gas ~= 0 or velocity.Magnitude > REST_SPEED then
		rest = nil
	elseif typeof(rest) ~= "Vector3" or (rest - base.Position).Magnitude > 1 then
		rest = base.Position
	end
	put(chassis, Rules.REST, rest)

	local force, torque = Physics.step(
		model,
		{
			base = base,
			center = chassis.AssemblyCenterOfMass,
			velocity = velocity,
			angular = chassis.AssemblyAngularVelocity,
			mass = chassis.AssemblyMass,
			gravity = workspace.Gravity,
		},
		{ gas = gas, hand = hand, angle = angle, rest = rest and rest - base.Position },
		dt,
		function(from: Vector3, direction: Vector3)
			local hit = workspace:Raycast(from, direction, params)
			-- gente não é chão
			if hit == nil or (hit.Instance.Parent and hit.Instance.Parent:FindFirstChildOfClass("Humanoid")) then
				return nil, nil
			end
			return hit.Distance, hit.Normal
		end
	)
	push.Force = force
	turn.Torque = torque
end

function Simulation.Simulate(dt: number)
	for _, chassis in CollectionService:GetTagged(Rules.TAG) do
		if
			chassis:IsA("BasePart")
			and not chassis.Anchored
			and chassis:IsDescendantOf(workspace)
			and RunService:GetPredictionStatus(chassis) ~= Enum.PredictionStatus.None
		then
			step(chassis, dt)
		end
	end
end

return Simulation
