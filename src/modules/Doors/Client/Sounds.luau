--!strict
-- Os sons das portas, do acervo gratuito do Roblox (Pro Sound Effects). Tocam só neste
-- cliente, no lugar da porta, e somem com a distância.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Audio = require(ReplicatedStorage.Shared.Core.Audio)

local Sounds = {}

Sounds.RANGE = 80
local MAX_AT_ONCE = 8
local SAME_DOOR_SECONDS = 0.1

type Pair = { open: number, close: number, volume: number }
local ASSETS: { [string]: Pair } = {
	madeira = { open = 9114142431, close = 9114142417, volume = 0.7 },
	vidro = { open = 9114603534, close = 9119205341, volume = 0.35 },
	grade = { open = 9114884923, close = 9114885622, volume = 0.6 },
	cofre = { open = 9114881529, close = 9116603883, volume = 0.8 },
	cancela = { open = 9118382151, close = 9118382151, volume = 0.35 },
}
local LOCKED = 9114138313

local playing = 0
local last: { [any]: number } = {}

function Sounds.play(kind: string, moment: string, position: Vector3, door: any)
	local now = os.clock()
	if door ~= nil then
		if last[door] and now - last[door] < SAME_DOOR_SECONDS then
			return
		end
		last[door] = now
	end
	if playing >= MAX_AT_ONCE then
		return
	end
	local pair = ASSETS[kind] or ASSETS.madeira
	local id = if moment == "locked" then LOCKED elseif moment == "open" then pair.open else pair.close

	local part = Instance.new("Part")
	part.Name = "SomDaPorta"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Position = position
	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation({ [0] = 1, [12] = 0.8, [40] = 0.25, [Sounds.RANGE] = 0 })
	emitter.Parent = part
	local player = Instance.new("AudioPlayer")
	player.Asset = `rbxassetid://{id}`
	player.Volume = pair.volume * Audio.level
	player.Parent = part
	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = emitter
	wire.Parent = part
	part.Parent = workspace.CurrentCamera or SoundService

	playing += 1
	local done = false
	local function finish()
		if not done then
			done = true
			playing -= 1
			part:Destroy()
		end
	end
	player.Ended:Connect(finish)
	task.delay(5, finish)
	player:Play()
end

return Sounds
