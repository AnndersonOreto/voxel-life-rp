--!strict
-- Os sons de um carro: motor, buzina, sirene, pneu e porta.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Audio = require(ReplicatedStorage.Shared.Core.Audio)

local Sounds = {}
Sounds.__index = Sounds

local ASSETS = {
	engine = { id = 80317022777602, volume = 0.45, near = 12, far = 160 },
	horn = { id = 105097103100514, volume = 0.8, near = 20, far = 260 },
	-- os toques da viatura, na ordem de Shared/Siren (sons escolhidos pelo dono)
	siren1 = { id = 123701789907032, volume = 0.55, near = 25, far = 420 },
	siren2 = { id = 125829393686992, volume = 0.55, near = 25, far = 420 },
	siren3 = { id = 4832478256, volume = 0.55, near = 25, far = 420 },
	skid = { id = 9113661517, volume = 0.4, near = 12, far = 160 },
	door = { id = 9113204879, volume = 0.7, near = 8, far = 80 },
	click = { id = 94859356677805, volume = 0.5, near = 8, far = 30 },
}

export type Sounds = typeof(setmetatable({} :: { list: { [string]: Sound } }, Sounds))

function Sounds.new(parent: Instance): Sounds
	local list = {}
	for name, asset in ASSETS do
		local sound = Instance.new("Sound")
		sound.Name = `Som_{name}`
		sound.SoundId = `rbxassetid://{asset.id}`
		sound.Volume = asset.volume
		sound.Looped = name ~= "door" and name ~= "click"
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance, sound.RollOffMaxDistance = asset.near, asset.far
		sound.SoundGroup = Audio.group()
		sound.Parent = parent
		list[name] = sound
	end
	return setmetatable({ list = list }, Sounds)
end

function Sounds.loop(self: Sounds, name: string, on: boolean)
	local sound = self.list[name]
	if sound.Playing ~= on then
		sound.Playing = on
	end
end

-- revs: o giro, de 0 a 1 (Shared/Gears). gas: o pé no acelerador engrossa o som.
function Sounds.engine(self: Sounds, on: boolean, revs: number, gas: number, pitch: { number })
	self:loop("engine", on)
	if on then
		local sound = self.list.engine
		sound.PlaybackSpeed = pitch[1] + (pitch[2] - pitch[1]) * revs
		sound.Volume = ASSETS.engine.volume * (0.55 + 0.45 * gas)
	end
end

-- "door" ou "click".
function Sounds.once(self: Sounds, name: string)
	self.list[name]:Play()
end

function Sounds.destroy(self: Sounds)
	for _, sound in self.list do
		sound:Destroy()
	end
end

return Sounds
