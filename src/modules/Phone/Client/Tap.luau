--!strict
-- O toque na tela do celular: um clique seco e curto, como o de uma tecla do teclado de um celular.
-- Do acervo gratuito do Roblox (Pro Sound Effects), só para este jogador.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Audio = require(ReplicatedStorage.Shared.Core.Audio)

local Tap = {}

local ASSET, VOLUME = 9113885761, 2.5 -- a gravação é bem baixa
local player: AudioPlayer? = nil

-- Deixa o som pronto, para o primeiro toque não atrasar.
function Tap.load(): AudioPlayer
	local ready = player
	if ready == nil then
		local made = Instance.new("AudioPlayer")
		made.Name = "ToqueNaTela"
		made.Asset = `rbxassetid://{ASSET}`
		made.Volume = VOLUME
		Audio.wire(made)
		made.Parent = SoundService
		player, ready = made, made
	end
	return ready :: AudioPlayer
end

function Tap.play()
	local sound = Tap.load()
	sound.TimePosition = 0
	sound:Play()
end

return Tap
