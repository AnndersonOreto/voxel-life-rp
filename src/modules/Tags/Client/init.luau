--!strict
-- Runtime do Tags no cliente: desenha o nome dos outros em cima da cabeça, no lugar do nome do
-- Roblox. De baixo para cima: profissão, nome com as etiquetas e "Ausente". Tudo vem dos
-- atributos que o servidor escreve no Player. O balão de fala fica logo acima da tag.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local CommandsClient = require(ReplicatedStorage.Shared.Core.Commands.Client)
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
	ChatJobColor = true,
	ChatTag = true,
	ChatNick = true,
	[AFK_ATTRIBUTE] = true,
}
local REFRESH_SECONDS = 0.2
local ABOVE_HEAD = 1.4 -- studs do meio da cabeça até a base da tag (o cabelo passa do topo)
local NAME_SIZE, SMALL_SIZE = 16, 13
-- O balão de fala nasce num Attachment com este nome. O Roblox soma 1 stud, e a ponta dele
-- precisa de uns pixels.
local BUBBLE_NAME = "BubbleBase"
local BUBBLE_STUDS, BUBBLE_PIXELS = 1, 10

type Tag = { gui: BillboardGui, afk: TextLabel, name: TextLabel, job: TextLabel, bubble: Attachment? }

local function line(parent: Instance, order: number, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.AutoLocalize = false
	label.BackgroundTransparency = 1
	label.FontFace = Style.FontBold
	label.LayoutOrder = order
	label.RichText = true
	label.Size = UDim2.new(1, 0, 0, size + 3)
	label.TextColor3 = Style.Colors.text
	label.TextSize = size
	label.Parent = parent
	local stroke = Instance.new("UIStroke")
	stroke.Color = Style.Colors.outline
	stroke.Thickness = 1.5
	stroke.Transparency = 0.1
	stroke.Parent = label
	return label
end

local function newTag(parent: Instance): Tag
	local gui = Instance.new("BillboardGui")
	gui.Name = "Tag"
	gui.AlwaysOnTop = false -- parede e porta escondem a tag
	gui.Enabled = false
	gui.LightInfluence = 0
	gui.ResetOnSpawn = false
	gui.Size = UDim2.fromOffset(420, 64)
	gui.SizeOffset = Vector2.new(0, 0.5) -- cresce para cima, a partir da cabeça
	gui.StudsOffsetWorldSpace = Vector3.new(0, ABOVE_HEAD, 0)
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.VerticalAlignment = Enum.VerticalAlignment.Bottom
	list.Parent = gui
	local tag = {
		gui = gui,
		afk = line(gui, 1, SMALL_SIZE),
		name = line(gui, 2, NAME_SIZE),
		job = line(gui, 3, SMALL_SIZE),
		bubble = nil,
	}
	tag.afk.TextColor3 = Style.Colors.warn
	gui.Parent = parent
	return tag
end

-- Põe a base do balão de fala no alto da tag. A tag tem tamanho fixo em pixels, então a altura
-- em studs muda com a distância.
local function placeBubble(tag: Tag, camera: Camera)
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
	local pixels = 0
	if tag.gui.Enabled then
		pixels = BUBBLE_PIXELS
		for _, label in { tag.afk, tag.name, tag.job } do
			pixels += if label.Visible then label.Size.Y.Offset else 0
		end
	end
	local depth = math.max(0, -camera.CFrame:PointToObjectSpace(head.Position).Z)
	local studs = pixels * depth * 2 * math.tan(math.rad(camera.FieldOfView / 2)) / camera.ViewportSize.Y
	bubble.WorldPosition = head.Position + Vector3.new(0, ABOVE_HEAD - BUBBLE_STUDS + studs, 0)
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
		tag.job.Visible = false
		for _, mark in chat.marksOf(player) do
			local text = mark.text or ctx.text(mark.key)
			if mark.kind == "job" then
				tag.job.Visible = true
				tag.job.Text = CommandsClient.escape(text)
				tag.job.TextColor3 = mark.color
			else
				table.insert(parts, `<font color="{Style.hex(mark.color)}">[{CommandsClient.escape(text)}]</font>`)
			end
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
			if not on then
				placeBubble(tag, camera)
			end
		end
	end
	RunService.PreRender:Connect(function()
		local camera = workspace.CurrentCamera
		for _, tag in tags do
			if tag.gui.Enabled and camera then
				placeBubble(tag, camera)
			end
		end
	end)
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
