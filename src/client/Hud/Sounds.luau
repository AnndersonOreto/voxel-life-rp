--!strict
-- Os sons da HUD, do acervo gratuito do Roblox. Tocam só para este jogador.

local SoundService = game:GetService("SoundService")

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

local output: AudioDeviceOutput? = nil
local players: { [string]: { AudioPlayer } } = {}

local function build(name: string): { AudioPlayer }
	local device = output
	if device == nil then
		device = Instance.new("AudioDeviceOutput")
		device.Name = "SaidaDaHud"
		device.Parent = SoundService
		output = device
	end
	local list = {}
	for _, sound in ASSETS[name] do
		local player = Instance.new("AudioPlayer")
		player.Name = "Hud_" .. name
		player.Asset = `rbxassetid://{sound.asset}`
		player.Volume = sound.volume
		player.PlaybackSpeed = sound.speed
		local wire = Instance.new("Wire")
		wire.SourceInstance = player
		wire.TargetInstance = device
		wire.Parent = player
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
