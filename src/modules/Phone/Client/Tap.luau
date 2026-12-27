--!strict
-- O toque na tela do celular: a tecla de um teclado de celular, som escolhido pelo dono. Só para
-- este jogador.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Audio = require(ReplicatedStorage.Shared.Core.Audio)

local Tap = {}

local ASSET, VOLUME = 94859356677805, 1
local START = 0.025 -- a gravação começa com um silêncio; daqui o clique sai na hora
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
	sound.TimePosition = START
	sound:Play()
end

return Tap
