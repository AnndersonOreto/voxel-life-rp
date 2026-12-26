--!strict
-- Sons do inventário, do acervo gratuito do Roblox. Tocam só para este jogador.

local SoundService = game:GetService("SoundService")

local Sounds = {}

local TAP, AIR = 9113749897, 15674975792
local LIST: { [string]: { asset: number, volume: number, speed: number } } = {
	abrir = { asset = AIR, volume = 0.22, speed = 1.4 },
	fechar = { asset = AIR, volume = 0.16, speed = 1.1 },
	mover = { asset = TAP, volume = 0.2, speed = 1.5 },
	pegar = { asset = TAP, volume = 0.4, speed = 1.9 },
	largar = { asset = AIR, volume = 0.2, speed = 1.8 },
}

local players: { [string]: AudioPlayer } = {}

function Sounds.load()
	local device = Instance.new("AudioDeviceOutput")
	device.Name = "SaidaDoInventario"
	device.Parent = SoundService
	for name, sound in LIST do
		local player = Instance.new("AudioPlayer")
		player.Name = "Inventario_" .. name
		player.Asset = `rbxassetid://{sound.asset}`
		player.Volume = sound.volume
		player.PlaybackSpeed = sound.speed
		local wire = Instance.new("Wire")
		wire.SourceInstance = player
		wire.TargetInstance = device
		wire.Parent = player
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
