--!strict
-- O volume geral do jogo (VOX-39), no cliente. Todo som passa por aqui, para o "Som geral" do
-- celular valer para tudo:
--
--   Audio.wire(player)              -- AudioPlayer que toca só para este jogador
--   sound.SoundGroup = Audio.group() -- Sound comum, no mapa ou na tela
--   player.Volume = 0.5 * Audio.level -- AudioPlayer com AudioEmitter, curto, no lugar dele

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")

local Audio = {}

Audio.level = 1

local fader: AudioFader? = nil
local shared: SoundGroup? = nil

local function link(from: Instance, to: Instance)
	local wire = Instance.new("Wire")
	wire.SourceInstance = from
	wire.TargetInstance = to
	wire.Parent = from
end

function Audio.group(): SoundGroup
	local group = shared
	if group == nil then
		group = Instance.new("SoundGroup")
		group.Name = "SomGeral"
		group.Volume = Audio.level
		group.Parent = SoundService
		shared = group
	end
	return group :: SoundGroup
end

function Audio.wire(player: AudioPlayer)
	local out = fader
	if out == nil then
		out = Instance.new("AudioFader")
		out.Name = "SaidaGeral"
		out.Volume = Audio.level
		out.Parent = SoundService
		local device = Instance.new("AudioDeviceOutput")
		device.Parent = out
		link(out, device)
		fader = out
	end
	link(player, out :: AudioFader)
end

-- level: de 0 (mudo) a 1.
function Audio.set(level: number)
	Audio.level = level
	Audio.group().Volume = level
	if fader then
		fader.Volume = level
	end
end

-- Os sons que o próprio Roblox põe nos personagens (pulo, queda, nado).
function Audio.start()
	local function take(item: Instance)
		if item:IsA("Sound") and item.SoundGroup == nil then
			item.SoundGroup = Audio.group()
		end
	end
	local function character(model: Model)
		model.DescendantAdded:Connect(take)
		for _, item in model:GetDescendants() do
			take(item)
		end
	end
	local function follow(player: Player)
		player.CharacterAdded:Connect(character)
		if player.Character then
			character(player.Character)
		end
	end
	Players.PlayerAdded:Connect(follow)
	for _, player in Players:GetPlayers() do
		follow(player)
	end
end

return Audio
