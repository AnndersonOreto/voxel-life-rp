--!strict
-- Runtime do Level no cliente: XP e nível na HUD, o brilho de quem sobe de nível e o
-- "Ausente" em cima da cabeça dos outros. Tudo vem dos atributos que o servidor escreve.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Effects = require(script.Effects)
local Rules = require(ReplicatedStorage.Modules.Level.Rules)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Level = {}

local VANISH_ATTRIBUTE = "VoxelVanish"
local TAG_DISTANCE = 60
local NAME_PIXELS = 14

function Level.init(ctx: Types.Context)
	ctx.net:on("LeveledUp", function(userId: number)
		local player = Players:GetPlayerByUserId(userId)
		if player == nil then
			return
		end
		if player == Players.LocalPlayer then
			Effects.sound()
		end
		if player.Character then
			Effects.glow(player.Character)
		end
	end)
end

local function makeTag(parent: Instance): (BillboardGui, TextLabel)
	local tag = Instance.new("BillboardGui")
	tag.Name = "Ausente"
	tag.AlwaysOnTop = false
	tag.LightInfluence = 0
	tag.MaxDistance = TAG_DISTANCE
	tag.ResetOnSpawn = false
	-- O nome do Roblox tem tamanho fixo na tela. A etiqueta fica centrada nele e o texto usa a
	-- metade de cima, menos a altura do nome: assim não encosta nem de perto nem de longe.
	tag.Size = UDim2.new(4, 0, 1.5, NAME_PIXELS * 2)
	tag.StudsOffsetWorldSpace = Vector3.new(0, 2.1, 0)
	local label = Instance.new("TextLabel")
	label.AutoLocalize = false
	label.BackgroundTransparency = 1
	label.FontFace = Style.FontBold
	label.Size = UDim2.new(1, 0, 0.5, -NAME_PIXELS)
	label.TextColor3 = Style.Colors.warn
	label.TextScaled = true
	label.Parent = tag
	local stroke = Instance.new("UIStroke")
	stroke.Color = Style.Colors.outline
	stroke.Thickness = 1.5
	stroke.Transparency = 0.1
	stroke.Parent = label
	tag.Parent = parent
	return tag, label
end

function Level.start(ctx: Types.Context)
	local me = Players.LocalPlayer
	local slot = ctx.hud.slot("nivel")
	local function show()
		local level = me:GetAttribute(Rules.LEVEL)
		if level then
			slot.set({ xp = `{me:GetAttribute(Rules.XP) or 0}/{ctx.config.xpPerLevel}`, level = tostring(level) })
		end
	end
	me:GetAttributeChangedSignal(Rules.LEVEL):Connect(show)
	me:GetAttributeChangedSignal(Rules.XP):Connect(show)
	ctx.configChanged:Connect(show)
	show()
	task.spawn(Effects.load)

	local playerGui = me:WaitForChild("PlayerGui")
	local tags: { [Player]: { gui: BillboardGui, label: TextLabel } } = {}
	local function update(player: Player)
		-- A staff invisível não pode ser entregue pela etiqueta.
		local on = player:GetAttribute(Rules.AFK) == true and player:GetAttribute(VANISH_ATTRIBUTE) ~= true
		local head = player.Character and player.Character:FindFirstChild("Head")
		local tag = tags[player]
		if not (on and head) then
			if tag then
				tag.gui:Destroy()
				tags[player] = nil
			end
			return
		end
		if tag == nil then
			local gui, label = makeTag(playerGui)
			tag = { gui = gui, label = label }
			tags[player] = tag
		end
		tag.gui.Adornee = head :: any
		tag.label.Text = ctx.text("level.afk.tag")
	end
	local function watch(player: Player)
		if player == me then
			return
		end
		local function follow(character: Model)
			-- De longe o personagem sai da memória; quando volta, a cabeça é outra.
			character.ChildAdded:Connect(function(child)
				if child.Name == "Head" then
					update(player)
				end
			end)
			update(player)
		end
		player:GetAttributeChangedSignal(Rules.AFK):Connect(function()
			update(player)
		end)
		player:GetAttributeChangedSignal(VANISH_ATTRIBUTE):Connect(function()
			update(player)
		end)
		player.CharacterAdded:Connect(follow)
		if player.Character then
			follow(player.Character)
		end
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		local tag = tags[player]
		if tag then
			tag.gui:Destroy()
			tags[player] = nil
		end
	end)
	ctx.languageChanged:Connect(function()
		for player in table.clone(tags) do
			update(player)
		end
	end)
end

return Level
