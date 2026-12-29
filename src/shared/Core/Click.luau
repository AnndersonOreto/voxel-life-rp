--!strict
-- O toque de todo botão do jogo: a tecla de um teclado de celular, som escolhido pelo dono. Toca
-- sozinho em qualquer botão que apareça na tela; só para este jogador.
--
--   button:SetAttribute(Click.MUTE, true) -- no botão, ou em algo que o contém: ele tem outro som
--   Click.play()                          -- botão que se apaga ao ser apertado (antes de apagar)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Audio = require(ReplicatedStorage.Shared.Core.Audio)

local Click = {}

Click.MUTE = "SemToque"

local ASSET, VOLUME = 94859356677805, 1
local START = 0.025 -- a gravação começa com um silêncio; daqui o clique sai na hora
local GAP = 0.05 -- o mesmo toque não soa duas vezes
local OTHERS = { "TouchGui" } -- os controles do próprio Roblox

local player: AudioPlayer? = nil
local last = 0

-- Deixa o som pronto, para o primeiro toque não atrasar.
local function load(): AudioPlayer
	local ready = player
	if ready == nil then
		local made = Instance.new("AudioPlayer")
		made.Name = "ToqueNoBotao"
		made.Asset = `rbxassetid://{ASSET}`
		made.Volume = VOLUME
		Audio.wire(made)
		made.Parent = SoundService
		player, ready = made, made
	end
	return ready :: AudioPlayer
end

function Click.play()
	local now = os.clock()
	if now - last < GAP then
		return
	end
	last = now
	local sound = load()
	sound.TimePosition = START
	sound:Play()
end

-- O botão tem o toque? root: onde a tela do jogador começa.
function Click.sounds(button: Instance, root: Instance): boolean
	local item: Instance? = button
	while item and item ~= root do
		if item:GetAttribute(Click.MUTE) or table.find(OTHERS, item.Name) then
			return false
		end
		item = item.Parent
	end
	return true
end

function Click.start()
	local root = Players.LocalPlayer:WaitForChild("PlayerGui")
	local seen: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any
	local function watch(item: Instance)
		if item:IsA("GuiButton") and not seen[item] then
			seen[item] = true
			item.Activated:Connect(function()
				if Click.sounds(item, root) then
					Click.play()
				end
			end)
		end
	end
	root.DescendantAdded:Connect(watch)
	for _, item in root:GetDescendants() do
		watch(item)
	end
	load()
end

return Click
