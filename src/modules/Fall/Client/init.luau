--!strict
-- Runtime da queda no cliente: o som da batida, para quem está perto, e a borda vermelha na
-- tela de quem caiu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Audio = require(ReplicatedStorage.Shared.Core.Audio)
local Rules = require(ReplicatedStorage.Modules.Fall.Rules)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Fall = {}

-- Pancada seca e curta. Na queda forte, com um estalo junto. Tudo do acervo gratuito do Roblox
-- (Pro Sound Effects): "Body Hits Bone Impact" 1 e 2 e "Bone Cracks 4".
type Layer = { asset: string, volume: number }
local LIGHT: { Layer } = { { asset = "rbxassetid://9113509723", volume = 0.9 } }
local HEAVY: { Layer } = {
	{ asset = "rbxassetid://9113510005", volume = 1.4 },
	{ asset = "rbxassetid://9113542109", volume = 0.6 },
}
local PITCH = 0.1 -- quanto o tom varia, para cada batida soar diferente
local HEAR_STUDS = 90

local function playImpact(root: Instance, layers: { Layer })
	local pitch = 1 + (math.random() * 2 - 1) * PITCH
	for _, layer in layers do
		local sound = Instance.new("Sound")
		sound.Name = "Queda"
		sound.SoundId = layer.asset
		sound.Volume = layer.volume
		sound.SoundGroup = Audio.group()
		sound.PlaybackSpeed = pitch
		sound.RollOffMinDistance, sound.RollOffMaxDistance = 10, HEAR_STUDS
		sound.Parent = root
		sound.Ended:Once(function()
			sound:Destroy()
		end)
		sound:Play()
	end
end

function Fall.init(ctx: Types.Context)
	Rules.tune(ctx.config)
	ctx.configChanged:Connect(function()
		Rules.tune(ctx.config)
	end)
	ctx.net:on("Impact", function(player: Player, damage: number)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			playImpact(root, if damage >= ctx.config.limpDamage then HEAVY else LIGHT)
		end
		if player == Players.LocalPlayer then
			ctx.hud.hurt(damage / 100)
		end
	end)
end

-- Uma cópia de cada som fica guardada e carregada. Sem ela, a primeira batida sai com atraso.
function Fall.start()
	for _, layers in { LIGHT, HEAVY } do
		for _, layer in layers do
			local sound = Instance.new("Sound")
			sound.Name = "QuedaPronta"
			sound.SoundId = layer.asset
			sound.Parent = SoundService
		end
	end
end

return Fall
