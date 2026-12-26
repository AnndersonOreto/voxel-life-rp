--!strict
-- A pose de quem manca: a perna direita quase não dobra e o corpo pende para o lado dela a
-- cada passo. Chamado pela simulação.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Pose = require(ReplicatedStorage.Shared.Core.Pose)
local Rules = require(script.Parent.Rules)

local Limp = {}

local BLEND_SECONDS = 0.4 -- a mancada some aos poucos
local STIFF = 0.7 -- 0 = a perna anda normal, 1 = não mexe
local HUNCH = math.rad(-10) -- curvado para a frente
local TILT = math.rad(5)
local SWAY = 0.3 -- quanto do balanço da perna vai para o corpo

local bend = Pose.layer()

function Limp.apply(character: Instance, root: BasePart, now: number)
	local ends = root:GetAttribute(Rules.LIMP_UNTIL)
	if type(ends) ~= "number" or now >= ends then
		return
	end
	local amount = math.min(1, (ends - now) / BLEND_SECONDS)
	local swing = 0
	bend(character, "RightUpperLeg", "RightHip", function(base)
		swing = (base:ToEulerAnglesXYZ())
		return base:Lerp(CFrame.new(base.Position), STIFF * amount)
	end)
	bend(character, "RightLowerLeg", "RightKnee", function(base)
		return base:Lerp(CFrame.new(base.Position), STIFF * amount)
	end)
	bend(character, "UpperTorso", "Waist", function(base)
		return CFrame.Angles(HUNCH * amount, 0, -(TILT + swing * SWAY) * amount) * base
	end)
end

return Limp
