--!strict
-- Os sons da HUD, do acervo gratuito do Roblox. Tocam só para este jogador.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Audio = require(ReplicatedStorage.Shared.Core.Audio)

local Sounds = {}

type Sound = { asset: number, volume: number, speed: number }
local ASSETS: { [string]: { Sound } } = {
	-- O telefone sobe (e desce) do canto: um sopro curto e o toque na carcaça.
	abrir = {
		{ asset = 15674975792, volume = 0.35, speed = 1.15 },
		{ asset = 9113749897, volume = 0.3, speed = 1 },
	},
	fechar = {
		{ asset = 15674975792, volume = 0.25, speed = 0.9 },
		{ asset = 9113749897, volume = 0.2, speed = 0.85 },
	},
}

local players: { [string]: { AudioPlayer } } = {}

local function build(name: string): { AudioPlayer }
	local list = {}
	for _, sound in ASSETS[name] do
		local player = Instance.new("AudioPlayer")
		player.Name = "Hud_" .. name
		player.Asset = `rbxassetid://{sound.asset}`
		player.Volume = sound.volume
		player.PlaybackSpeed = sound.speed
		Audio.wire(player)
		player.Parent = SoundService
		table.insert(list, player)
	end
	return list
end

-- Deixa os sons prontos, para o primeiro toque não atrasar.
function Sounds.load()
	for name in ASSETS do
		players[name] = players[name] or build(name)
	end
end

function Sounds.play(name: string)
	players[name] = players[name] or build(name)
	for _, player in players[name] do
		player.TimePosition = 0
		player:Play()
	end
end

return Sounds
