--!strict
-- Runtime da queda no cliente: o som da batida, para quem está perto, e a borda vermelha na
-- tela de quem caiu.

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.Fall.Rules)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Fall = {}

-- Acervo gratuito do Roblox (Pro Sound Effects, "Body Fall Master").
local LIGHT = { asset = "rbxassetid://9113473249", volume = 0.5 }
local HEAVY = { asset = "rbxassetid://9113475004", volume = 0.9 }
local HEAR_STUDS = 90

function Fall.init(ctx: Types.Context)
	Rules.tune(ctx.config)
	ctx.configChanged:Connect(function()
		Rules.tune(ctx.config)
	end)
	ctx.net:on("Impact", function(player: Player, damage: number)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			local way = if damage >= ctx.config.limpDamage then HEAVY else LIGHT
			local sound = Instance.new("Sound")
			sound.Name = "Queda"
			sound.SoundId = way.asset
			sound.Volume = way.volume
			sound.RollOffMinDistance, sound.RollOffMaxDistance = 10, HEAR_STUDS
			sound.Parent = root
			sound.Ended:Once(function()
				sound:Destroy()
			end)
			sound:Play()
		end
		if player == Players.LocalPlayer then
			ctx.hud.hurt(damage / 100)
		end
	end)
end

function Fall.start()
	local sounds = {}
	for index, way in { LIGHT, HEAVY } do
		local sound = Instance.new("Sound")
		sound.SoundId = way.asset
		sounds[index] = sound
	end
	ContentProvider:PreloadAsync(sounds)
end

return Fall
