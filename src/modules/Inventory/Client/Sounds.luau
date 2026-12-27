--!strict
-- Sons do inventário, do acervo gratuito do Roblox. Tocam só para este jogador.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Audio = require(ReplicatedStorage.Shared.Core.Audio)

local Sounds = {}

local TAP, AIR = 9113749897, 15674975792
local LIST: { [string]: { asset: number, volume: number, speed: number } } = {
	-- Abrir e fechar: só um toque baixo, de dois décimos de segundo.
	abrir = { asset = TAP, volume = 0.07, speed = 1.7 },
	fechar = { asset = TAP, volume = 0.05, speed = 1.4 },
	mover = { asset = TAP, volume = 0.2, speed = 1.5 },
	pegar = { asset = TAP, volume = 0.4, speed = 1.9 },
	largar = { asset = AIR, volume = 0.2, speed = 1.8 },
}

local players: { [string]: AudioPlayer } = {}

function Sounds.load()
	for name, sound in LIST do
		local player = Instance.new("AudioPlayer")
		player.Name = "Inventario_" .. name
		player.Asset = `rbxassetid://{sound.asset}`
		player.Volume = sound.volume
		player.PlaybackSpeed = sound.speed
		Audio.wire(player)
		player.Parent = SoundService
		players[name] = player
	end
end

function Sounds.play(name: string)
	local player = players[name]
	if player then
		player.TimePosition = 0
		player:Play()
	end
end

return Sounds
