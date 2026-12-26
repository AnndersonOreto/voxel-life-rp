--!strict
-- Quem corre se inclina para a frente. A animação de andar do Roblox já é a de correr, só que
-- mais devagar; sem isto não dá para ver de longe quem está correndo.
--
-- Roda dentro da simulação: é depois da animação do passo e antes de a física pôr as peças no
-- lugar. Fora dali a mudança nas juntas não aparece.

local Rules = require(script.Parent.Rules)

local Lean = {}

local BLEND_SECONDS = 0.25
-- Graus para a frente em cada junta. O pescoço volta, para ele olhar adiante.
local JOINTS = {
	{ part = "LowerTorso", name = "Root", degrees = -9 },
	{ part = "UpperTorso", name = "Waist", degrees = -14 },
	{ part = "Head", name = "Neck", degrees = 16 },
}

-- 0 (reto) a 1 (inclinado), pelo tempo desde que começou ou parou de correr.
function Lean.amount(running: boolean, seconds: number): number
	local done = math.clamp(seconds / BLEND_SECONDS, 0, 1)
	local smooth = done * done * (3 - 2 * done)
	return if running then smooth else 1 - smooth
end

-- O que a animação pôs na junta e o que ficou depois de inclinar. Só para não inclinar duas
-- vezes quando o Roblox pula a animação de quem está longe.
local last: { [Instance]: { base: CFrame, written: CFrame } } = setmetatable({}, { __mode = "k" }) :: any

function Lean.apply(character: Instance, root: BasePart, now: number)
	local at = root:GetAttribute(Rules.SINCE)
	if type(at) ~= "number" then
		return -- nunca correu
	end
	local amount = Lean.amount(root:GetAttribute(Rules.RUNNING) == true, now - at)
	if amount <= 0 then
		return
	end
	for _, item in JOINTS do
		local part = character:FindFirstChild(item.part)
		local joint: any = part and part:FindFirstChild(item.name)
		if joint and (joint:IsA("AnimationConstraint") or joint:IsA("Motor6D")) then
			local known = last[joint]
			local base = joint.Transform
			if known and known.written == base then
				base = known.base
			end
			joint.Transform = CFrame.Angles(math.rad(item.degrees) * amount, 0, 0) * base
			last[joint] = { base = base, written = joint.Transform }
		end
	end
end

return Lean
