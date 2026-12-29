--!strict
-- Os sons da HUD. Tocam só para este jogador.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Audio = require(ReplicatedStorage.Shared.Core.Audio)

local Sounds = {}

type Sound = { asset: number, volume: number, speed: number }
local ASSETS: { [string]: { Sound } } = {
	-- Pegar e guardar o celular: sons escolhidos pelo dono.
	abrir = { { asset = 115916891254154, volume = 0.6, speed = 1 } },
	fechar = { { asset = 137957059235157, volume = 0.6, speed = 1 } },
	-- Junto com um aviso (Hud.LABEL_SOUNDS): não deu, e terminou bem.
	erro = { { asset = 124387798635805, volume = 0.5, speed = 1 } },
	concluido = { { asset = 9126073318, volume = 0.6, speed = 1 } },
	-- Contratou um plano de saúde: som escolhido pelo dono.
	plano = { { asset = 124743961969068, volume = 0.6, speed = 1 } },
	-- Um toque só, baixo: o jogador acordou na maca.
	sininho = { { asset = 9114058905, volume = 1, speed = 1 } },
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
