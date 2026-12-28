--!strict
-- A janela da lista de jogadores (desenho escolhido pelo dono em 27/12), na linha do inventário:
-- uma linha de contorno fino por jogador, com a foto dele, sobre o jogo escurecido.
--
-- Só desenha; quem está na lista e em que ordem é com o init.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Backdrop = require(ReplicatedStorage.Shared.Backdrop)
local Rules = require(ReplicatedStorage.Modules.PlayerList.Rules)
local Style = require(ReplicatedStorage.Shared.Style)

local Window = {}

local WHITE = Style.Colors.text
local CLOSE = Color3.fromRGB(255, 97, 97)
local TOPBAR = 60 -- a faixa dos botões do Roblox
local BAR = 4 -- a barra de rolar, fora das linhas
local HIDDEN = 0.5 -- transparência de quem está no /vanish

-- Medidas de cada formato de tela; tudo cresce junto para caber.
type Sizes = {
	width: number,
	head: number,
	title: number,
	info: number,
	gap: number, -- entre o topo e as linhas, e entre as colunas
	columns: number,
	down: boolean, -- enche uma coluna antes da outra
	row: number,
	between: number,
	text: number,
	rows: number?, -- linhas à vista; sem isto, quantas couberem
	foot: number,
	most: number, -- quanto a janela pode crescer
}
local WIDE: Sizes = {
	width = 1100,
	head = 64,
	title = 25,
	info = 21,
	gap = 14,
	columns = 2,
	down = true,
	row = 38,
	between = 5,
	text = 17.5,
	rows = 16,
	foot = 40,
	most = 1.9,
}
local SMALL: Sizes = {
	width = 640,
	head = 38,
	title = 16,
	info = 13,
	gap = 7,
	columns = 2,
	down = false,
	row = 36,
	between = 5,
	text = 13,
	foot = 0,
	most = 1.5,
}
local TALL: Sizes = {
	width = 360,
	head = 42,
	title = 17,
	info = 14,
	gap = 8,
	columns = 1,
	down = false,
	row = 42,
	between = 6,
	text = 14,
	foot = 0,
	most = 1.5,
}

export type Row = { userId: number, text: string, mine: boolean, hidden: boolean }
export type View = { title: string, city: string, count: string, close: string, rows: { Row } }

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
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for key, value in props do
		base[key] = value
	end
	return make("TextLabel", base, parent)
end

type Line = { frame: Frame, stroke: UIStroke, face: ImageLabel, text: TextLabel, userId: number }

function Window.new(options: Options)
	local self = {}
	local last: View? = nil
	local sizes: Sizes = WIDE
	local built: Sizes? = nil
	local lines: { Line } = {}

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

	local title: TextLabel
	local city: TextLabel
	local count: TextLabel
	local foot: TextLabel
	local scroller: ScrollingFrame

	local function build(s: Sizes)
		for _, child in panel:GetChildren() do
			if child ~= scale then
				child:Destroy()
			end
		end
		table.clear(lines)
		local head: Frame = make("Frame", {
			Name = "Topo",
			BackgroundColor3 = Style.Colors.outline,
			BackgroundTransparency = 0.14,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, s.head),
		}, panel)
		Style.corner(head, UDim.new(0, 8))
		local texts: Frame = make("Frame", {
			Name = "Textos",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(s.head * 0.4, 0),
			Size = UDim2.new(1, -s.head * 1.6, 1, 0),
		}, head)
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, s.info * 0.8),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, texts)
		local function part(order: number, name: string, size: number, color: Color3, font: Font): TextLabel
			return label({
				Name = name,
				AutomaticSize = Enum.AutomaticSize.X,
				FontFace = font,
				LayoutOrder = order,
				Size = UDim2.fromScale(0, 1),
				TextColor3 = color,
				TextSize = size,
			}, texts)
		end
		title = part(1, "Titulo", s.title, WHITE, Style.FontBold)
		city = part(2, "Cidade", s.info, Style.Colors.muted, Style.Font)
		count = part(3, "Lotacao", s.info, Style.Colors.muted, Style.Font)
		local close: TextButton = make("TextButton", {
			Name = "Fechar",
			AnchorPoint = Vector2.new(1, 0),
			AutoLocalize = false,
			BackgroundTransparency = 1,
			FontFace = Style.FontBold,
			Modal = true, -- solta o mouse em primeira pessoa
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromOffset(math.max(s.head, 44), s.head),
			Text = "X",
			TextColor3 = CLOSE,
			TextSize = s.title,
		}, head)
		close.Activated:Connect(options.onClose)
		scroller = make("ScrollingFrame", {
			Name = "Jogadores",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			CanvasSize = UDim2.new(),
			ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
			Position = UDim2.fromOffset(0, s.head + s.gap),
			ScrollBarImageColor3 = WHITE,
			ScrollBarImageTransparency = 0.4,
			ScrollBarThickness = BAR,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			-- No controle, o direcional rola a lista.
			Selectable = true,
			SelectionImageObject = make("Frame", { BackgroundTransparency = 1 }),
		}, panel)
		foot = label({
			Name = "Rodape",
			FontFace = Style.Font,
			RichText = true,
			TextColor3 = Style.Colors.info,
			TextSize = s.info * 0.8,
			TextXAlignment = Enum.TextXAlignment.Center,
			Visible = s.foot > 0,
		}, panel)
	end

	local function newLine(s: Sizes): Line
		local frame: Frame = make("Frame", {
			Name = "Jogador",
			BackgroundColor3 = Style.Colors.hud,
			BorderSizePixel = 0,
		}, scroller)
		Style.corner(frame, UDim.new(0, 6))
		local stroke = Style.stroke(frame, WHITE, 1)
		stroke.BorderStrokePosition = Enum.BorderStrokePosition.Inner
		local face: ImageLabel = make("ImageLabel", {
			Name = "Foto",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(1, 1),
			Size = UDim2.new(0, s.row - 2, 1, -2),
		}, frame)
		Style.corner(face, UDim.new(0, 5))
		local text = label({
			Name = "Texto",
			Position = UDim2.fromOffset(s.row + s.text * 0.7, 0),
			RichText = true,
			Size = UDim2.new(1, -s.row - s.text * 1.2, 1, 0),
			TextSize = s.text,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, frame)
		return { frame = frame, stroke = stroke, face = face, text = text, userId = 0 }
	end

	-- Reaproveita as linhas: atualizar não pisca nem perde o lugar de quem está rolando.
	local function draw(view: View)
		local s = sizes
		title.Text, city.Text, count.Text = view.title, view.city, view.count
		foot.Text = view.close
		local total = #view.rows
		local width = (s.width - s.gap * (s.columns - 1)) / s.columns
		for index, row in view.rows do
			local line = lines[index]
			if line == nil then
				line = newLine(s)
				lines[index] = line
			end
			local column, place = Rules.place(index, total, s.columns, s.down)
			line.frame.Position = UDim2.fromOffset(column * (width + s.gap), place * (s.row + s.between))
			line.frame.Size = UDim2.fromOffset(width, s.row)
			line.frame.BackgroundColor3 = if row.mine then WHITE else Style.Colors.hud
			line.frame.BackgroundTransparency = if row.mine then 0.85 else 0.5
			line.stroke.Transparency = if row.mine then 0 else 0.74
			line.text.Text = row.text
			line.text.TextTransparency = if row.hidden then HIDDEN else 0
			line.face.ImageTransparency = if row.hidden then HIDDEN else 0
			if line.userId ~= row.userId then
				line.userId = row.userId
				line.face.Image = `rbxthumb://type=AvatarHeadShot&id={math.max(1, row.userId)}&w=100&h=100`
			end
		end
		for index = #lines, total + 1, -1 do
			lines[index].frame:Destroy()
			lines[index] = nil
		end
	end

	local function layout()
		local screen = gui.AbsoluteSize
		if screen.X < 1 or screen.Y < 1 then
			return
		end
		sizes = if screen.Y > screen.X then TALL elseif screen.Y < 600 then SMALL else WIDE
		local s = sizes
		if built ~= s then
			built = s
			build(s)
		end
		local view = last
		if view == nil then
			return
		end
		draw(view)
		local free = screen.Y - TOPBAR - 8
		local step = s.row + s.between
		local top = s.head + s.gap
		local factor = math.min(screen.X * (if s == WIDE then 0.86 else 0.95) / s.width, s.most)
		if s.rows then
			factor = math.min(factor, free / (top + s.rows * step + s.foot))
		end
		local content = Rules.rows(#view.rows, s.columns) * step - s.between
		local room = if s.rows then s.rows * step - s.between else free / factor - top
		local shown = math.min(content, room)
		scale.Scale = factor
		scroller.Size = UDim2.fromOffset(s.width + BAR * 2, shown)
		scroller.CanvasSize = UDim2.fromOffset(0, content)
		scroller.ScrollingEnabled = content > shown
		foot.Position = UDim2.fromOffset(0, top + shown)
		foot.Size = UDim2.new(1, 0, 0, s.foot)
		panel.Position = UDim2.new(0.5, 0, 0, TOPBAR)
		panel.Size = UDim2.fromOffset(s.width, top + shown + s.foot)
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
		if scroller then
			scroller.CanvasPosition = Vector2.zero
		end
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			task.defer(function()
				if gui.Enabled then
					GuiService.SelectedObject = scroller
				end
			end)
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
