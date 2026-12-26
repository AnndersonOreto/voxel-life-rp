--!strict
-- Grupo da simulação (Server Authority) da queda: anda mais devagar enquanto manca. A altura e
-- o dano são contados só no servidor (Server/init), que marca até quando mancar.
--
-- Só mexe na velocidade normal e na da corrida; /speed e algemas ficam como estão. Mancando,
-- o Sprint não corre, porque a velocidade não é a normal.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Limp = require(script.Parent.Limp)
local Pose = require(ReplicatedStorage.Shared.Core.Pose)
local Rules = require(script.Parent.Rules)
local SprintRules = require(ReplicatedStorage.Modules.Sprint.Rules)

local Simulation = {}

local function isAt(speed: number, target: number): boolean
	return math.abs(speed - target) < 0.01
end

function Simulation.SimulatePlayer(_player: Player, humanoid: Humanoid, root: BasePart, _context: Instance, _dt: number)
	local ends = root:GetAttribute(Rules.LIMP_UNTIL)
	if type(ends) ~= "number" then
		return -- nunca caiu forte
	end
	local now = time()
	local slow = Rules.tuning.limpSpeed
	local was = root:GetAttribute(Rules.LIMPING) == true
	if now < ends then
		local running = root:GetAttribute(SprintRules.RUNNING) == true
		if running or isAt(humanoid.WalkSpeed, Rules.WALK_SPEED) then
			humanoid.WalkSpeed = slow
			if not was then
				root:SetAttribute(Rules.LIMPING, true)
			end
		end
	elseif was then
		if isAt(humanoid.WalkSpeed, slow) then
			humanoid.WalkSpeed = Rules.WALK_SPEED
		end
		root:SetAttribute(Rules.LIMPING, false)
	end
	Limp.apply(root.Parent :: Instance, root, now)
end

function Simulation.Simulate(_dt: number)
	Pose.others(Limp.apply)
end

return Simulation
