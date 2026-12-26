--!strict
-- Runtime do Tags no cliente: desenha o nome dos outros em cima da cabeça, no lugar do nome do
-- Roblox. De cima para baixo: "Ausente", [Profissão] e as etiquetas com [nível] e nome. O tamanho
-- é em studs: a tag encolhe com a distância, junto com o corpo. O balão de fala fica logo acima.
-- Tudo vem dos atributos que o servidor escreve no Player.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local CommandsClient = require(ReplicatedStorage.Shared.Core.Commands.Client)
local Jobs = require(ReplicatedStorage.Shared.Jobs)
local LevelRules = require(ReplicatedStorage.Modules.Level.Rules)
local Marks = require(ReplicatedStorage.Modules.Chat.Marks)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Tags = {}

local VANISH_ATTRIBUTE = "VoxelVanish"
local AFK_ATTRIBUTE = "Afk"
-- Mudou um destes, a tag é escrita de novo.
local WATCHED = {
	ChatStaff = true,
	ChatVip = true,
	ChatJob = true,
	ChatTag = true,
	ChatNick = true,
	[LevelRules.LEVEL] = true,
	[AFK_ATTRIBUTE] = true,
}
local REFRESH_SECONDS = 0.2
local ABOVE_HEAD = 1.4 -- studs do meio da cabeça até a base da tag (o cabelo passa do topo)
local NAME_STUDS, SMALL_STUDS = 0.78, 0.64 -- altura de cada linha
local WIDTH_STUDS = 30 -- folga para o nome mais comprido não encolher
local STROKE = 0.09 -- contorno, em relação ao tamanho da letra
-- O balão de fala nasce num Attachment com este nome, no alto da tag. O Roblox soma 1 stud.
local BUBBLE_NAME = "BubbleBase"
local BUBBLE_STUDS, BUBBLE_GAP = 1, 0.25

type Tag = { gui: BillboardGui, afk: TextLabel, name: TextLabel, job: TextLabel, bubble: Attachment? }

local function colored(text: string, color: Color3): string
	return `<font color="{Style.hex(color)}">[{CommandsClient.escape(text)}]</font>`
end

local function line(parent: Instance, order: number, studs: number, total: number): TextLabel
	local label = Instance.new("TextLabel")
	label.AutoLocalize = false
	label.BackgroundTransparency = 1
	label.FontFace = Style.FontBold
	label.LayoutOrder = order
	label.RichText = true
	label.Size = UDim2.fromScale(1, studs / total)
	label.TextColor3 = Style.Colors.text
	label.TextScaled = true
	label.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Color = Style.Colors.outline
	stroke.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
	stroke.Thickness = STROKE
	stroke.Transparency = 0.1
	stroke.Parent = label
	return label
end

local function newTag(parent: Instance): Tag
	local total = NAME_STUDS + SMALL_STUDS * 2
	local gui = Instance.new("BillboardGui")
	gui.Name = "Tag"
	gui.AlwaysOnTop = false -- parede e porta escondem a tag
	gui.Enabled = false
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Size = UDim2.fromScale(WIDTH_STUDS, total)
	gui.SizeOffset = Vector2.new(0, 0.5) -- cresce para cima, a partir da cabeça
	gui.StudsOffsetWorldSpace = Vector3.new(0, ABOVE_HEAD, 0)
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.VerticalAlignment = Enum.VerticalAlignment.Bottom
	list.Parent = gui
	local tag = {
		gui = gui,
		afk = line(gui, 1, SMALL_STUDS, total),
		job = line(gui, 2, SMALL_STUDS, total),
		name = line(gui, 3, NAME_STUDS, total),
		bubble = nil,
	}
	tag.afk.TextColor3 = Style.Colors.warn
	gui.Parent = parent
	return tag
end

-- Põe a base do balão de fala no alto da tag (ou da cabeça, quando a tag não aparece).
local function placeBubble(tag: Tag)
	local head = tag.gui.Adornee :: BasePart?
	local root = head and head.Parent and head.Parent:FindFirstChild("HumanoidRootPart")
	if head == nil or root == nil then
		return
	end
	local bubble = tag.bubble
	if bubble == nil or bubble.Parent ~= root then
		bubble = Instance.new("Attachment")
		bubble.Name = BUBBLE_NAME
		bubble.Parent = root
		tag.bubble = bubble
	end
	local studs = ABOVE_HEAD - BUBBLE_STUDS
	if tag.gui.Enabled then
		studs += NAME_STUDS + SMALL_STUDS + BUBBLE_GAP + (if tag.afk.Visible then SMALL_STUDS else 0)
	end
	bubble.WorldPosition = head.Position + Vector3.new(0, studs, 0)
end

function Tags.start(ctx: Types.Context)
	local me = Players.LocalPlayer
	local chat = ctx.getModule("Chat")
	local playerGui = me:WaitForChild("PlayerGui")
	local tags: { [Player]: Tag } = {}

	local function write(player: Player)
		local tag = tags[player]
		if tag == nil then
			return
		end
		local parts = {}
		local job = Marks.job(Jobs.NONE)
		for _, mark in chat.marksOf(player) do
			if mark.kind == "job" then
				job = mark
			else
				table.insert(parts, colored(mark.text or ctx.text(mark.key), mark.color))
			end
		end
		tag.job.Text = colored(ctx.text(job.key :: string), job.color)
		local level = player:GetAttribute(LevelRules.LEVEL)
		if level then
			table.insert(parts, colored(tostring(level), Style.Colors.tagLevel))
		end
		table.insert(parts, CommandsClient.escape(chat.nameOf(player)))
		tag.name.Text = table.concat(parts, " ")
		tag.afk.Visible = player:GetAttribute(AFK_ATTRIBUTE) == true
		tag.afk.Text = ctx.text("level.afk.tag")
	end

	local function writeAll()
		for player in tags do
			write(player)
		end
	end

	local function watch(player: Player)
		if player == me then
			return
		end
		tags[player] = newTag(playerGui)
		write(player)
		player.AttributeChanged:Connect(function(name: string)
			if WATCHED[name] then
				write(player)
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		local tag = tags[player]
		if tag then
			tags[player] = nil
			tag.gui:Destroy()
		end
	end)
	-- A staff vê também o nome de verdade de quem tem apelido.
	me:GetAttributeChangedSignal("ChatStaff"):Connect(writeAll)
	ctx.languageChanged:Connect(writeAll)
	chat.orderChanged:Connect(writeAll)

	-- Quem aparece agora. A cabeça é procurada sempre: ela sai da memória de longe e é trocada
	-- quando o corpo muda.
	local function place()
		local humanoid = me.Character and me.Character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.NameDisplayDistance ~= 0 then
			-- Esconde o nome e a vida que o Roblox põe em cima da cabeça dos outros.
			humanoid.NameDisplayDistance = 0
			humanoid.HealthDisplayDistance = 0
		end
		local camera = workspace.CurrentCamera
		if camera == nil then
			return
		end
		-- O foco é quem a câmera segue: vale também para a staff no /spectate.
		local from = camera.Focus.Position
		for player, tag in tags do
			local head = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
			local on = head ~= nil
				and player:GetAttribute(VANISH_ATTRIBUTE) ~= true
				and (head.Position - from).Magnitude <= ctx.config.distance
			tag.gui.Adornee = head
			tag.gui.Enabled = on
			placeBubble(tag)
		end
	end
	local bubbles = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
	if bubbles then
		bubbles.AdorneeName = BUBBLE_NAME
	end
	task.spawn(function()
		while true do
			place()
			task.wait(REFRESH_SECONDS)
		end
	end)
end

return Tags
