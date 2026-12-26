--!strict
-- Mudar a pose do personagem por cima da animação (quem corre se inclina, quem se machucou
-- manca). Só funciona DENTRO da simulação (Core/Simulation): ela roda depois da animação do
-- passo e antes de a física pôr as peças no lugar. Fora dali a mudança nas juntas não aparece.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Pose = {}

local FAR_STUDS = 150 -- da câmera

-- Uma camada de pose: cada mecânica cria a sua e chama com o personagem, a peça, a junta dela
-- e o que fazer com a rotação que a animação pôs.
export type Layer = (character: Instance, part: string, joint: string, change: (base: CFrame) -> CFrame) -> ()

function Pose.layer(): Layer
	-- O que a animação pôs e o que ficou. Só para não mudar duas vezes quando o Roblox pula a
	-- animação de quem está longe.
	local last: { [Instance]: { base: CFrame, written: CFrame } } = setmetatable({}, { __mode = "k" }) :: any
	return function(character, partName, jointName, change)
		local part = character:FindFirstChild(partName)
		local joint: any = part and part:FindFirstChild(jointName)
		if joint == nil or not (joint:IsA("AnimationConstraint") or joint:IsA("Motor6D")) then
			return
		end
		local base = joint.Transform
		local known = last[joint]
		if known and known.written == base then
			base = known.base
		end
		joint.Transform = change(base)
		last[joint] = { base = base, written = joint.Transform }
	end
end

-- O cliente não prevê os outros jogadores, então SimulatePlayer não roda para eles: aqui eles
-- ganham a pose, se estão perto. Chame em Simulate.
function Pose.others(apply: (character: Instance, root: BasePart, now: number) -> ())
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
			and (camera.CFrame.Position - root.Position).Magnitude < FAR_STUDS
		then
			apply(character, root, time())
		end
	end
end

return Pose
