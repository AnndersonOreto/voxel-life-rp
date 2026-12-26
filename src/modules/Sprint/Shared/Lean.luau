--!strict
-- Quem corre se inclina para a frente. A animação de andar do Roblox já é a de correr, só que
-- mais devagar; sem isto não dá para ver de longe quem está correndo. Chamado pela simulação.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pose = require(ReplicatedStorage.Shared.Core.Pose)
local Rules = require(script.Parent.Rules)

local Lean = {}

local BLEND_SECONDS = 0.25
-- Graus para a frente em cada junta. O pescoço volta, para ele olhar adiante.
local JOINTS = {
	{ part = "LowerTorso", name = "Root", degrees = -9 },
	{ part = "UpperTorso", name = "Waist", degrees = -14 },
	{ part = "Head", name = "Neck", degrees = 16 },
}

local bend = Pose.layer()

-- 0 (reto) a 1 (inclinado), pelo tempo desde que começou ou parou de correr.
function Lean.amount(running: boolean, seconds: number): number
	local done = math.clamp(seconds / BLEND_SECONDS, 0, 1)
	local smooth = done * done * (3 - 2 * done)
	return if running then smooth else 1 - smooth
end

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
		bend(character, item.part, item.name, function(base)
			return CFrame.Angles(math.rad(item.degrees) * amount, 0, 0) * base
		end)
	end
end

return Lean
