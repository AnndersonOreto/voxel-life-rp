--!strict
-- Subir de nível: o som (só para quem subiu) e o brilho no personagem (todos veem).

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Style = require(ReplicatedStorage.Shared.Style)

local Effects = {}

-- Três notas subindo, com um som que já vem no Roblox.
local NOTE = "rbxasset://sounds/electronicpingshort.wav"
local NOTES = { { at = 0, speed = 1 }, { at = 0.11, speed = 1.26 }, { at = 0.22, speed = 1.5 } }
local VOLUME = 0.45
local GLOW = TweenInfo.new(1.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
local LIFE = 3.5

local players: { AudioPlayer } = {}

function Effects.load()
	if #players > 0 then
		return
	end
	local output = Instance.new("AudioDeviceOutput")
	output.Name = "SaidaDoNivel"
	output.Parent = SoundService
	for index, note in NOTES do
		local player = Instance.new("AudioPlayer")
		player.Name = `Nivel_{index}`
		player.Asset = NOTE
		player.Volume = VOLUME
		player.PlaybackSpeed = note.speed
		local wire = Instance.new("Wire")
		wire.SourceInstance = player
		wire.TargetInstance = output
		wire.Parent = player
		player.Parent = SoundService
		players[index] = player
	end
end

function Effects.sound()
	Effects.load()
	for index, note in NOTES do
		task.delay(note.at, function()
			players[index].TimePosition = 0
			players[index]:Play()
		end)
	end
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
