--!strict
-- Runtime dos passos no cliente: acompanha os pés de quem está perto e toca o som do piso. Cala o
-- som de passos padrão do Roblox. Nada passa pela rede.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Audio = require(ReplicatedStorage.Shared.Core.Audio)
local Floors = require(ReplicatedStorage.Modules.Steps.Floors)
local Sounds = require(script.Sounds)
local Stride = require(ReplicatedStorage.Modules.Steps.Stride)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Steps = {}

local VANISH_ATTRIBUTE = "VoxelVanish"
local MAX_HEARD = 12 -- personagens com som ao mesmo tempo, os mais perto (pesa no celular)
local REFRESH_SECONDS = 0.25
local STILL = 1.5 -- studs por segundo: menos que isso está parado
local SLOW, FAST = 10, 20 -- mancando e correndo
local ABOVE = 2 -- a busca do chão começa acima do corpo, para achar a água que passa da canela
local SLACK = 1.2
local AIR_SECONDS = 0.2 -- no ar por mais que isso, a volta ao chão é um pouso
local LANDING = 1.7
local PITCH, VARY = 0.07, 0.15 -- quanto o tom e o volume variam de um passo para o outro

type Track = {
	player: Player,
	character: Model,
	root: BasePart,
	humanoid: Humanoid,
	left: BasePart,
	right: BasePart,
	stride: Stride.State,
	air: number,
	voices: { [any]: Sound },
	last: { [any]: number },
}

local me = Players.LocalPlayer
local config: any
local tracks: { [Model]: Track } = {}
local heard: { Track } = {}
local chosen = 50 -- o volume escolhido pelo jogador, de 0 a 100
local behind = 0 -- studs da câmera até o meu personagem
local ground = RaycastParams.new() -- só o que segura o pé, sem personagens
local water = RaycastParams.new() -- só a água do terreno
local group: SoundGroup, muted: SoundGroup

local function newTrack(player: Player, character: Model): Track?
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local left, right = character:FindFirstChild("LeftFoot"), character:FindFirstChild("RightFoot")
	if root and humanoid and left and right then
		return {
			player = player,
			character = character,
			root = root :: BasePart,
			humanoid = humanoid,
			left = left :: BasePart,
			right = right :: BasePart,
			stride = Stride.new(),
			air = 0,
			voices = {},
			last = {},
		}
	end
	return nil
end

local function forget(character: Model)
	local track = tracks[character]
	if track then
		for _, voice in track.voices do
			voice:Destroy()
		end
		tracks[character] = nil
	end
end

-- Cada gravação vira um Sound por personagem, reusado a cada passo.
local function voiceOf(track: Track, take: Sounds.Take): Sound
	local voice = track.voices[take]
	if voice == nil or voice.Parent == nil then
		voice = Instance.new("Sound")
		voice.Name = "Passo"
		voice.SoundId = `rbxassetid://{take.asset}`
		voice.SoundGroup = group
		voice.PlaybackRegionsEnabled = true
		voice.PlaybackRegion = NumberRange.new(take.from, take.to)
		voice.RollOffMode = Enum.RollOffMode.Linear
		voice.Parent = track.root
		track.voices[take] = voice
	end
	return voice
end

local function play(track: Track, kind: string, strength: number, reach: number)
	local layers = Sounds.LIST[kind] or Sounds.LIST[Floors.NEUTRAL]
	local pitch = 1 + (math.random() * 2 - 1) * PITCH
	for _, layer in layers do
		-- Nunca a mesma gravação duas vezes seguidas.
		local count = #layer.takes
		local index = math.random(count)
		if count > 1 and index == track.last[layer] then
			index = index % count + 1
		end
		track.last[layer] = index
		local take = layer.takes[index]
		local voice = voiceOf(track, take)
		voice.PlaybackSpeed = layer.pitch * pitch
		voice.Volume = take.volume * strength * (1 - math.random() * VARY)
		if track.player == me then
			voice.RollOffMinDistance, voice.RollOffMaxDistance = 60, 120 -- igual em qualquer zoom
		else
			-- O Roblox mede da câmera; a distância que vale é até o meu personagem.
			voice.RollOffMinDistance = math.min(6, reach / 2) + behind
			voice.RollOffMaxDistance = reach + behind
		end
		voice.TimePosition = take.from
		voice:Play()
	end
end

-- O piso embaixo do personagem, ou nil se ele está no ar.
local function floorOf(track: Track): RaycastResult?
	local depth = track.root.Size.Y / 2 + track.humanoid.HipHeight + SLACK
	return workspace:Raycast(track.root.Position, Vector3.yAxis * -depth, ground)
end

local function kindOf(track: Track, floor: RaycastResult): string
	local from = track.root.Position + Vector3.yAxis * ABOVE
	local hit = workspace:Raycast(from, floor.Position - from, water)
	if hit and hit.Material == Enum.Material.Water then
		return Floors.WATER
	end
	return Floors.kind(floor.Instance, floor.Material)
end

local function follow(track: Track, dt: number)
	local root, humanoid = track.root, track.humanoid
	if humanoid.Health <= 0 or humanoid.Sit or humanoid:GetState() == Enum.HumanoidStateType.Swimming then
		track.air = 0
		return
	end
	local floor = floorOf(track)
	if floor == nil then
		track.air += dt
		return
	end
	local velocity = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local speed = velocity.Magnitude
	local reach = if speed > FAST then config.runStuds else config.walkStuds
	if track.air > AIR_SECONDS then
		track.air = 0
		track.stride = Stride.new()
		play(track, kindOf(track, floor), LANDING, config.runStuds)
		return
	end
	track.air = 0
	if speed < STILL then
		track.stride = Stride.new()
		return
	end
	local apart = (track.left.Position - track.right.Position):Dot(velocity.Unit)
	if Stride.step(track.stride, apart, speed * dt) then
		play(track, kindOf(track, floor), if speed > FAST then 1.35 elseif speed < SLOW then 0.6 else 1, reach)
	end
end

-- Quem está perto o bastante para ser ouvido.
local function refresh()
	local mine = me.Character and me.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local camera = workspace.CurrentCamera
	behind = if mine and camera then math.min((camera.CFrame.Position - mine.Position).Magnitude, 30) else 0
	local characters: { Instance } = {}
	local near: { { track: Track, studs: number } } = {}
	local alive: { [Model]: boolean } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character and character.Parent then
			table.insert(characters, character)
			local track = tracks[character]
			-- O corpo padrão e os uniformes trocam as peças do personagem, pés inclusive.
			if track and (track.left.Parent ~= character or track.right.Parent ~= character) then
				forget(character)
				track = nil
			end
			track = track or newTrack(player, character)
			if track then
				local studs = if mine then (track.root.Position - mine.Position).Magnitude else math.huge
				local hidden = player ~= me and player:GetAttribute(VANISH_ATTRIBUTE) == true
				if player == me or (not hidden and studs <= math.max(config.walkStuds, config.runStuds)) then
					tracks[character] = track
					alive[character] = true
					table.insert(near, { track = track, studs = if player == me then -1 else studs })
				end
			end
		end
	end
	for character in tracks do
		if not alive[character] then
			forget(character)
		end
	end
	table.sort(near, function(a, b)
		return a.studs < b.studs
	end)
	table.clear(heard)
	for index = 1, math.min(#near, MAX_HEARD) do
		heard[index] = near[index].track
	end
	ground.FilterDescendantsInstances = characters
end

-- Os sons padrão que os nossos substituem: andar e pousar.
local DEFAULTS = { Running = true, Landing = true }

local function hush(player: Player)
	local function watch(character: Model)
		local root = character:WaitForChild("HumanoidRootPart", 30)
		if root == nil then
			return
		end
		local function check(item: Instance)
			if item:IsA("Sound") and DEFAULTS[item.Name] then
				item.SoundGroup = muted
			end
		end
		root.ChildAdded:Connect(check)
		for _, item in root:GetChildren() do
			check(item)
		end
	end
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end
end

local function setVolume(volume: number)
	chosen = volume
	group.Volume = volume / 50 -- 50 é o normal
end

-- Dois passos de amostra, na calçada.
local function sample()
	for index = 0, 1 do
		task.delay(index * 0.32, function()
			local layer = Sounds.LIST.calcada[1]
			local take = layer.takes[index % #layer.takes + 1]
			local sound = Instance.new("Sound")
			sound.Name = "Amostra"
			sound.SoundId = `rbxassetid://{take.asset}`
			sound.SoundGroup = group
			sound.PlaybackRegionsEnabled = true
			sound.PlaybackRegion = NumberRange.new(take.from, take.to)
			sound.PlaybackSpeed = layer.pitch
			sound.Volume = take.volume
			sound.Parent = SoundService
			sound.TimePosition = take.from
			sound:Play()
			task.delay(1.5, sound.Destroy, sound)
		end)
	end
end

function Steps.init(ctx: Types.Context)
	config = ctx.config
	group = Instance.new("SoundGroup")
	group.Name = "Passos"
	group.Volume = 1
	group.Parent = Audio.group()
	muted = Instance.new("SoundGroup")
	muted.Name = "PassosDoRoblox"
	muted.Volume = if config.enabled then 0 else 1
	muted.Parent = Audio.group()
	ctx.configChanged:Connect(function()
		muted.Volume = if config.enabled then 0 else 1
	end)
	ctx.net:on("Volume", function(volume: number)
		setVolume(volume)
		ctx.phone.refresh("ajustes")
	end)
	ctx.phone.section({
		app = "ajustes",
		group = "som",
		order = 20,
		draw = function(page: any, card: any)
			page.slider(card, {
				name = ctx.text("steps.phone"),
				value = chosen,
				changed = setVolume,
				done = function(volume: number)
					ctx.net:fire("Save", volume)
					sample()
				end,
			})
		end,
	})
end

function Steps.start(_ctx: Types.Context)
	ground.FilterType = Enum.RaycastFilterType.Exclude
	ground.RespectCanCollide = true
	ground.IgnoreWater = true
	water.FilterType = Enum.RaycastFilterType.Include
	water.FilterDescendantsInstances = { workspace.Terrain }

	for _, player in Players:GetPlayers() do
		hush(player)
	end
	Players.PlayerAdded:Connect(hush)

	local since = math.huge
	RunService.RenderStepped:Connect(function(dt: number)
		if not config.enabled then
			return
		end
		since += dt
		if since >= REFRESH_SECONDS then
			since = 0
			refresh()
		end
		for _, track in heard do
			if track.root.Parent then
				follow(track, dt)
			end
		end
	end)

	-- Uma cópia de cada som fica carregada: sem ela, o primeiro passo em cada piso atrasa.
	local ready: { [number]: boolean } = {}
	for _, layers in Sounds.LIST do
		for _, layer in layers do
			for _, take in layer.takes do
				if not ready[take.asset] then
					ready[take.asset] = true
					local sound = Instance.new("Sound")
					sound.Name = "PassoPronto"
					sound.SoundId = `rbxassetid://{take.asset}`
					sound.Parent = SoundService
				end
			end
		end
		task.wait()
	end
end

return Steps
