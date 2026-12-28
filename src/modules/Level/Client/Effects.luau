--!strict
-- Os sons do XP e do nível (só para quem ganhou) e o brilho de quem sobe de nível (todos veem).

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Audio = require(ReplicatedStorage.Shared.Core.Audio)
local Style = require(ReplicatedStorage.Shared.Style)

local Effects = {}

-- Sons escolhidos pelo dono.
local SOUNDS: { [string]: { asset: number, volume: number } } = {
	nivel = { asset = 17669542369, volume = 0.6 }, -- subiu de nível
	xp = { asset = 106506164911023, volume = 3 }, -- ganhou 1 XP (a gravação é bem baixa)
}
local GLOW = TweenInfo.new(1.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local LIFE = 3.5

local players: { [string]: AudioPlayer } = {}

-- Deixa os sons prontos, para o primeiro não atrasar.
function Effects.load()
	for name, sound in SOUNDS do
		if players[name] == nil then
			local player = Instance.new("AudioPlayer")
			player.Name = `Nivel_{name}`
			player.Asset = `rbxassetid://{sound.asset}`
			player.Volume = sound.volume
			Audio.wire(player)
			player.Parent = SoundService
			players[name] = player
		end
	end
end

function Effects.sound(name: string)
	Effects.load()
	local player = players[name]
	player.TimePosition = 0
	player:Play()
end

function Effects.glow(character: Model)
	local root = character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return
	end
	local color = Style.Colors.level

	local highlight = Instance.new("Highlight")
	highlight.Adornee = character
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.FillColor = color
	highlight.FillTransparency = 0.35
	highlight.OutlineColor = Color3.new(1, 1, 1)
	highlight.OutlineTransparency = 0.1
	highlight.Parent = character
	TweenService:Create(highlight, GLOW, { FillTransparency = 1, OutlineTransparency = 1 }):Play()

	local feet = Instance.new("Attachment")
	feet.Name = "BrilhoDoNivel"
	feet.Position = Vector3.new(0, -2.4, 0)
	feet.Parent = root
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = 4
	light.Range = 14
	light.Parent = feet
	TweenService:Create(light, GLOW, { Brightness = 0 }):Play()

	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
	sparks.LightEmission = 0.8
	sparks.Lifetime = NumberRange.new(0.9, 1.5)
	sparks.Speed = NumberRange.new(4, 8)
	sparks.SpreadAngle = Vector2.new(28, 28)
	sparks.EmissionDirection = Enum.NormalId.Top
	sparks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparks.Rate = 0
	sparks.Parent = feet
	sparks:Emit(36)

	Debris:AddItem(highlight, LIFE)
	Debris:AddItem(feet, LIFE)
end

return Effects
