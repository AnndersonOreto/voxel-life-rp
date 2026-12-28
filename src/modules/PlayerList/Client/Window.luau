--!strict
-- A janela da lista de jogadores (desenho pedido pelo dono em 28/12): uma placa azul com sombra no
-- meio da tela e uma célula escura por jogador, com a foto, o nome e o ícone do aparelho.
--
-- A placa cresce com a quantidade de gente. Com muitos, abre a segunda coluna e as células
-- encolhem para caber sem rolar. Só desenha; quem aparece e em que ordem é com o init.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Backdrop = require(ReplicatedStorage.Shared.Backdrop)
local Icons = require(ReplicatedStorage.Shared.Icons)
local Rules = require(ReplicatedStorage.Modules.PlayerList.Rules)
local Style = require(ReplicatedStorage.Shared.Style)

local Window = {}

local C = Style.PlayerList
local WHITE = Style.Colors.text
local TOPBAR = 60 -- a faixa dos botões do Roblox
local BOTTOM = 12
local BAR = 4 -- a barra de rolar
local HIDDEN = 0.5 -- transparência de quem está no /vanish
local ICONS = { pc = "pc", phone = "telefone" } :: { [string]: string }

-- Medidas de cada formato de tela; tudo cresce junto para caber.
type Sizes = {
	cell: number, -- largura da célula
	side: number, -- borda da placa à esquerda e à direita das células
	pad: number, -- em cima e embaixo delas
	between: number, -- entre as colunas
	head: number,
	title: number,
	info: number,
	row: number,
	gap: number, -- entre as células
	text: number,
	limit: number, -- com mais jogadores que isto, duas colunas
	down: boolean, -- enche uma coluna antes da outra
	rows: number, -- células de tamanho normal que a tela mostra
	least: number, -- quanto a célula pode encolher para caber mais gente
	most: number, -- quanto a janela pode crescer
}
local WIDE: Sizes = {
	cell = 462,
	side = 80,
	pad = 20,
	between = 12,
	head = 62,
	title = 25,
	info = 18,
	row = 38,
	gap = 5,
	text = 17.5,
	limit = 25,
	down = true,
	rows = 16,
	least = 0.62,
	most = 1.9,
}
local SMALL: Sizes = {
	cell = 282,
	side = 26,
	pad = 9,
	between = 8,
	head = 36,
	title = 17,
	info = 12.5,
	row = 34,
	gap = 4,
	text = 12.5,
	limit = 6,
	down = false,
	rows = 6,
	least = 1,
	most = 1.5,
}
local TALL: Sizes = {
	cell = 324,
	side = 18,
	pad = 14,
	between = 0,
	head = 44,
	title = 17,
	info = 12.5,
	row = 40,
	gap = 5,
	text = 14,
	limit = math.huge,
	down = false,
	rows = 12,
	least = 1,
	most = 1.5,
}

export type Row = { userId: number, text: string, mine: boolean, hidden: boolean, device: string? }
export type View = { title: string, city: string, count: string, close: boolean, rows: { Row } }

export type Options = { parent: Instance, onClose: () -> () }

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local instance: any = Instance.new(className)
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function label(props: { [string]: any }, parent: Instance): TextLabel
	local base: { [string]: any } = {
		AutoLocalize = false,
		BackgroundTransparency = 1,
		FontFace = Style.FontBold,
		Text = "",
		TextColor3 = WHITE,
	}
	for key, value in props do
		base[key] = value
	end
	return make("TextLabel", base, parent)
end

type Cell = {
	frame: Frame,
	face: ImageLabel,
	text: TextLabel,
	icon: Frame,
	device: string?,
	userId: number,
}

local function newCell(parent: Instance): Cell
	local frame: Frame = make("Frame", { Name = "Jogador", BorderSizePixel = 0 }, parent)
	Style.corner(frame, UDim.new(0, 5))
	local face: ImageLabel = make("ImageLabel", { Name = "Foto", BackgroundTransparency = 1 }, frame)
	Style.corner(face, UDim.new(0, 5))
	local text = label({
		Name = "Texto",
		RichText = true,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, frame)
	local icon: Frame = make("Frame", {
		Name = "Aparelho",
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundTransparency = 1,
	}, frame)
	return { frame = frame, face = face, text = text, icon = icon, device = nil, userId = 0 }
end

function Window.new(options: Options)
	local self = {}
	local last: View? = nil
	local cells: { Cell } = {}

	local backdrop = Backdrop.new(options.parent, "VoxelListaFundo")
	local gui: ScreenGui = make("ScreenGui", {
		Name = "VoxelLista",
		DisplayOrder = 20,
		Enabled = false,
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, options.parent)
	local panel: Frame = make("Frame", {
		Name = "Janela",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
	}, gui)
	local scale: UIScale = make("UIScale", {}, panel)

	local plate: Frame = make("Frame", {
		Name = "Placa",
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, panel)
	Style.corner(plate, UDim.new(0, 12))
	make("UIShadow", {
		BlurRadius = UDim.new(0, 34),
		Color = Style.Colors.outline,
		Offset = UDim2.fromOffset(0, 14),
		Transparency = 0.35,
	}, plate)
	make("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, C.top),
			ColorSequenceKeypoint.new(0.5, C.middle),
			ColorSequenceKeypoint.new(1, C.bottom),
		}),
		Rotation = 90,
	}, plate)

	local head: Frame = make("Frame", { Name = "Topo", BackgroundTransparency = 1, ZIndex = 2 }, panel)
	local title = label({
		Name = "Titulo",
		AnchorPoint = Vector2.new(0.5, 0),
		AutomaticSize = Enum.AutomaticSize.X,
		FontFace = Style.FontBlack,
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromScale(0, 1),
	}, head)
	-- O nome da cidade à esquerda do título e a lotação à direita, encostados nele.
	local city = label({
		Name = "Cidade",
		AnchorPoint = Vector2.new(1, 0),
		FontFace = Style.Font,
		TextColor3 = C.info,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, head)
	local count = label({
		Name = "Lotacao",
		FontFace = Style.Font,
		TextColor3 = C.info,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, head)
	local close: TextButton = make("TextButton", {
		Name = "Fechar",
		AnchorPoint = Vector2.new(1, 0),
		AutoLocalize = false,
		BackgroundTransparency = 1,
		FontFace = Style.FontBold,
		Position = UDim2.fromScale(1, 0),
		Text = "X",
		TextColor3 = C.close,
		ZIndex = 2,
	}, head)
	close.Activated:Connect(options.onClose)
	-- Solta o mouse em primeira pessoa, para rolar a lista.
	make("TextButton", {
		Name = "Mouse",
		BackgroundTransparency = 1,
		Modal = true,
		Selectable = false,
		Size = UDim2.new(),
		Text = "",
	}, panel)

	local scroller: ScrollingFrame = make("ScrollingFrame", {
		Name = "Jogadores",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		ScrollBarImageColor3 = WHITE,
		ScrollBarImageTransparency = 0.4,
		ScrollBarThickness = BAR,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Selectable = true, -- no controle, o direcional rola a lista
		SelectionImageObject = make("Frame", { BackgroundTransparency = 1 }),
		ZIndex = 2,
	}, panel)

	local function drawIcon(cell: Cell, device: string?)
		if cell.device == device then
			return
		end
		cell.device = device
		cell.icon:ClearAllChildren()
		local name = device and ICONS[device]
		if name then
			Icons.draw(cell.icon, name, C.device)
		end
	end

	-- Reaproveita as células: atualizar não pisca nem perde o lugar de quem está rolando.
	-- shrink: 1 no tamanho normal, menos quando há muita gente.
	local function drawCells(view: View, s: Sizes, columns: number, shrink: number)
		local total = #view.rows
		local row, gap = s.row * shrink, s.gap * shrink
		local size = math.min(s.text, row * 0.6)
		for index, one in view.rows do
			local cell = cells[index]
			if cell == nil then
				cell = newCell(scroller)
				cells[index] = cell
			end
			local column, place = Rules.place(index, total, columns, s.down)
			cell.frame.Position = UDim2.fromOffset(column * (s.cell + s.between), place * (row + gap))
			cell.frame.Size = UDim2.fromOffset(s.cell, row)
			cell.frame.BackgroundColor3 = if one.mine then C.mine else C.cell
			cell.frame.BackgroundTransparency = if one.mine then 0.15 else 0.38
			cell.face.Size = UDim2.fromOffset(row, row)
			cell.icon.Position = UDim2.new(1, -row * 0.3, 0.5, 0)
			cell.icon.Size = UDim2.fromOffset(row * 0.46, row * 0.46)
			cell.text.Position = UDim2.fromOffset(row + size * 0.7, 0)
			cell.text.Size = UDim2.new(1, -row * 1.9 - size * 1.2, 1, 0)
			cell.text.TextSize = size
			cell.text.Text = one.text
			cell.text.TextTransparency = if one.hidden then HIDDEN else 0
			cell.face.ImageTransparency = if one.hidden then HIDDEN else 0
			drawIcon(cell, one.device)
			if cell.userId ~= one.userId then
				cell.userId = one.userId
				cell.face.Image = `rbxthumb://type=AvatarHeadShot&id={math.max(1, one.userId)}&w=100&h=100`
			end
		end
		for index = #cells, total + 1, -1 do
			cells[index].frame:Destroy()
			cells[index] = nil
		end
	end

	-- O que fica ao lado do título depende da largura dele, que só se sabe depois do desenho.
	local function placeSides()
		local half = title.AbsoluteSize.X / 2 / scale.Scale
		local away = half + title.TextSize * 0.8
		local room = head.AbsoluteSize.X / 2 / scale.Scale - away - 8
		if room > 0 then
			city.Position = UDim2.new(0.5, -away, 0, 0)
			city.Size = UDim2.new(0, room, 1, 0)
			count.Position = UDim2.new(0.5, away, 0, 0)
			count.Size = UDim2.new(0, room, 1, 0)
		end
	end
	title:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeSides)

	local function layout()
		local screen, view = gui.AbsoluteSize, last
		if screen.X < 1 or screen.Y < 1 or view == nil then
			return
		end
		local s = if screen.Y > screen.X then TALL elseif screen.Y < 600 then SMALL else WIDE
		local columns = Rules.columns(#view.rows, s.limit)
		local rows = Rules.rows(#view.rows, columns)
		local step = s.row + s.gap
		local around = s.head + s.pad -- o topo já faz a borda de cima das células
		local free = screen.Y - TOPBAR - BOTTOM
		-- Pela tela, e não pela quantidade de gente: a letra não muda quando alguém entra.
		local widest = (if s.limit == math.huge then s.cell else s.cell * 2 + s.between) + s.side * 2
		local factor = math.min(screen.X * 0.95 / widest, free / (around + s.rows * step - s.gap), s.most)
		local room = free / factor - around
		local whole = rows * step - s.gap
		local shrink = math.clamp(room / whole, s.least, 1)
		local content = whole * shrink
		local shown = math.min(content, room)
		local inside = s.cell * columns + s.between * (columns - 1)
		local width, height = inside + s.side * 2, around + shown

		scale.Scale = factor
		title.Text, city.Text, count.Text = view.title, view.city, view.count
		title.TextSize, city.TextSize, count.TextSize = s.title, s.info, s.info
		close.Visible = view.close
		close.TextSize = s.title
		close.Size = UDim2.fromOffset(math.max(s.head, 40), s.head)
		head.Size = UDim2.new(1, 0, 0, s.head)
		drawCells(view, s, columns, shrink)
		scroller.Position = UDim2.fromOffset(s.side, s.head)
		scroller.Size = UDim2.fromOffset(inside + BAR * 2, shown)
		scroller.CanvasSize = UDim2.fromOffset(0, content)
		scroller.ScrollingEnabled = content > shown + 1
		scroller.ScrollBarThickness = if content > shown + 1 then BAR else 0
		-- No meio da tela, sem entrar na faixa dos botões do topo.
		panel.Position = UDim2.new(0.5, 0, 0, math.max(TOPBAR, (screen.Y - height * factor) / 2))
		panel.Size = UDim2.fromOffset(width, height)
		placeSides()
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if gui.Enabled then
			layout()
		end
	end)

	function self.render(view: View)
		last = view
		layout()
	end

	function self.open()
		gui.Enabled = true
		backdrop.show()
		scroller.CanvasPosition = Vector2.zero
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = scroller
		end
	end

	function self.close()
		gui.Enabled = false
		backdrop.hide()
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(gui) then
			GuiService.SelectedObject = nil
		end
	end

	function self.isOpen(): boolean
		return gui.Enabled
	end

	return self
end

return Window
