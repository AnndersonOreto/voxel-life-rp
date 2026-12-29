--!strict
-- Põe o personagem na pose do aparelho: calcula o ângulo de cada junta para as mãos e os pés
-- chegarem onde Machines manda. Chamado pela simulação, sem animação enviada ao Roblox.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Machines = require(script.Parent.Machines)
local Pose = require(ReplicatedStorage.Shared.Core.Pose)
local Rules = require(script.Parent.Rules)

local Body = {}

-- O personagem padrão, de lado: as distâncias entre as juntas.
local ROOT_TO_HIP = 1 -- do meio do HumanoidRootPart para baixo
local WAIST = 0.4 -- do quadril para cima
local SHOULDER = 1.363 -- da cintura para cima
local UPPER_ARM, FOREARM = 0.7285, 0.95 -- o segundo vai até o meio da mão
local THIGH, SHIN = 0.822, 0.926
local ANKLE = 0.252 -- da sola ao tornozelo

local FOLLOW = 14 -- por segundo: quanto a pose corre atrás da barra
local BLEND_SECONDS = 0.35 -- entrar na pose

local bend = Pose.layer()

-- Para onde aponta quem, em pé, aponta para baixo. (altura, fundo) -> ângulo.
local function angleOf(way: Vector2): number
	return math.atan2(-way.Y, -way.X)
end

local function along(from: Vector2, angle: number, length: number): Vector2
	return from + Vector2.new(-math.cos(angle), -math.sin(angle)) * length
end

-- Os dois ossos de um braço ou de uma perna. forward: 1 dobra para a frente (joelho), -1 para trás
-- (cotovelo).
function Body.reach(from: Vector2, to: Vector2, first: number, second: number, forward: number): (number, number)
	local way = to - from
	local distance = math.clamp(way.Magnitude, math.abs(first - second) + 0.01, first + second - 0.001)
	local base = angleOf(way)
	local a = math.acos(math.clamp((first ^ 2 + distance ^ 2 - second ^ 2) / (2 * first * distance), -1, 1))
	local b = math.acos(math.clamp((second ^ 2 + distance ^ 2 - first ^ 2) / (2 * second * distance), -1, 1))
	return base + forward * a, base - forward * b
end

export type Joints = {
	root: CFrame,
	waist: number,
	neck: number,
	shoulder: { number },
	elbow: { number },
	hip: { number },
	knee: { number },
	ankle: { number },
}

-- As juntas para uma pose. spot: onde está o HumanoidRootPart. [1] é o lado esquerdo.
function Body.solve(pose: Machines.Pose, spot: CFrame): Joints
	-- O ângulo do próprio HumanoidRootPart (no supino ele está deitado).
	local tilt = math.atan2(spot.UpVector.Z, spot.UpVector.Y)
	local hip = pose.hip
	local moved = spot:PointToObjectSpace(Vector3.new(0, hip.X, hip.Y)) + Vector3.new(0, ROOT_TO_HIP, 0)
	local torso = pose.torso
	local chest = torso + pose.chest
	local waist = along(hip, torso, -WAIST)
	local shoulder = along(waist, chest, -SHOULDER)
	local joints: Joints = {
		root = CFrame.new(0, moved.Y, moved.Z) * CFrame.Angles(torso - tilt, 0, 0),
		waist = pose.chest,
		neck = pose.neck,
		shoulder = {},
		elbow = {},
		hip = {},
		knee = {},
		ankle = {},
	}
	for index, side in { pose.left, pose.right } do
		local upper, lower = Body.reach(shoulder, side.hand, UPPER_ARM, FOREARM, -1)
		joints.shoulder[index], joints.elbow[index] = upper - chest, lower - upper
		local ankle = along(side.foot, side.sole, -ANKLE)
		local thigh, shin = Body.reach(hip, ankle, THIGH, SHIN, 1)
		joints.hip[index], joints.knee[index] = thigh - torso, shin - thigh
		joints.ankle[index] = side.sole - shin
	end
	return joints
end

-- O movimento que se vê: corre atrás da barra, sem pular a cada toque. Só o desenho usa isto, por
-- isso pode ficar fora dos atributos.
type Seen = { start: number, now: number, amount: number, phase: number }
local seen: { [Instance]: Seen } = setmetatable({}, { __mode = "k" }) :: any

function Body.motion(root: Instance, state: Rules.State, now: number): Machines.Motion
	local known = seen[root]
	if known == nil or known.start ~= state.start then
		known = { start = state.start, now = now, amount = 0, phase = 0 }
		seen[root] = known
	end
	local memory = known :: Seen
	local dt = math.min(now - memory.now, 0.25)
	if dt > 0 then -- a previsão às vezes refaz passos antigos
		memory.now = now
		local wanted = Rules.bar(state, now)
		if state.ended == "falha" then
			wanted = 0
		end
		-- O corpo só dispara na corrida aos poucos.
		local speed = if Rules.isStrength(state.machine) then FOLLOW else FOLLOW / 4
		memory.amount += (wanted - memory.amount) * (1 - math.exp(-speed * dt))
		memory.phase += Machines.pace(state.machine, memory.amount) * dt
	end
	return { amount = memory.amount, phase = memory.phase }
end

-- O mesmo movimento, sem andar com ele (para as peças do aparelho).
function Body.last(root: Instance, state: Rules.State): Machines.Motion
	local known = seen[root]
	if known and known.start == state.start then
		return { amount = known.amount, phase = known.phase }
	end
	return { amount = 0, phase = 0 }
end

local function turn(character: Instance, part: string, joint: string, to: CFrame, share: number)
	bend(character, part, joint, function(base)
		return if share >= 1 then to else base:Lerp(to, share)
	end)
end

function Body.apply(character: Instance, root: BasePart, now: number)
	if RunService:IsServer() then
		return -- é só desenho
	end
	local state = Rules.read(root)
	local machine = state and Machines.LIST[state.machine]
	if state == nil or machine == nil then
		return
	end
	local joints = Body.solve(machine.pose(Body.motion(root, state, now)), machine.spot)
	local share = math.clamp((now - (state.start - Rules.PREPARE_SECONDS)) / BLEND_SECONDS, 0, 1)
	turn(character, "LowerTorso", "Root", joints.root, share)
	turn(character, "UpperTorso", "Waist", CFrame.Angles(joints.waist, 0, 0), share)
	turn(character, "Head", "Neck", CFrame.Angles(joints.neck, 0, 0), share)
	for index, name in { "Left", "Right" } do
		turn(character, name .. "UpperArm", name .. "Shoulder", CFrame.Angles(joints.shoulder[index], 0, 0), share)
		turn(character, name .. "LowerArm", name .. "Elbow", CFrame.Angles(joints.elbow[index], 0, 0), share)
		turn(character, name .. "Hand", name .. "Wrist", CFrame.identity, share)
		turn(character, name .. "UpperLeg", name .. "Hip", CFrame.Angles(joints.hip[index], 0, 0), share)
		turn(character, name .. "LowerLeg", name .. "Knee", CFrame.Angles(joints.knee[index], 0, 0), share)
		turn(character, name .. "Foot", name .. "Ankle", CFrame.Angles(joints.ankle[index], 0, 0), share)
	end
end

return Body
