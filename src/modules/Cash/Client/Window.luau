--!strict
-- A janela da loja de Cash (desenho escolhido pelo dono em 27/12), na linha do inventário: quadros
-- com contorno fino sobre o jogo escurecido. Em cima os itens, embaixo os pacotes de moedas.
--
-- Só desenha e avisa o que foi tocado; quem compra é o init.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Backdrop = require(ReplicatedStorage.Shared.Backdrop)
local Goods = require(ReplicatedStorage.Modules.Cash.Goods)
local Icon = require(ReplicatedStorage.Modules.Inventory.Icon)
local Rules = require(ReplicatedStorage.Modules.Cash.Rules)
local Style = require(ReplicatedStorage.Shared.Style)

local Window = {}

local WHITE = Style.Colors.text
local DARK = Style.Colors.outline
local GOLD = Style.Colors.cash
local INK = Color3.fromRGB(29, 21, 3) -- a letra em cima do amarelo
local CLOSE = Color3.fromRGB(255, 97, 97)
local COINS_FROM = Vector3.new(-0.5, 0.75, -1) -- as moedas são vistas mais de cima
local TOPBAR = 60 -- a faixa dos botões do Roblox

-- Medidas de cada formato de tela; tudo cresce junto para caber.
type Sizes = {
	width: number,
	head: number,
	title: number,
	gap: number,
	columns: number, -- itens por linha
	item: number, -- altura do quadro de um item
	picture: number,
	name: number,
	info: number,
	button: number,
	buy: number,
	packs: number, -- pacotes por linha
	pack: number,
	coins: number,
	amount: number,
	price: number,
	foot: number,
}
local WIDE: Sizes = {
	width = 1000,
	head = 54,
	title = 21,
	gap = 12,
	columns = 2,
	item = 232,
	picture = 214,
	name = 23,
	info = 15,
	button = 45,
	buy = 18,
	packs = 4,
	pack = 190,
	coins = 122,
	amount = 21,
	price = 18,
	foot = 34,
}
local SMALL: Sizes = {
	width = 640,
	head = 36,
	title = 15,
	gap = 7,
	columns = 2,
	item = 118,
	picture = 110,
	name = 15,
	info = 12,
	button = 30,
	buy = 13,
	packs = 4,
	pack = 100,
	coins = 62,
	amount = 14,
	price = 13,
	foot = 20,
}
local TALL: Sizes = {
	width = 360,
	head = 42,
	title = 17,
	gap = 8,
	columns = 1,
	item = 134,
	picture = 126,
	name = 17,
	info = 12,
	button = 34,
	buy = 14,
	packs = 2,
	pack = 122,
	coins = 76,
	amount = 16,
	price = 14,
	foot = 34,
}

export type Item = { name: string, info: string, buy: string, price: string, lit: boolean, active: boolean }
export type Pack = { name: string, price: string, active: boolean }
export type View = { title: string, cash: string, items: { Item }, packs: { Pack } }

export type Options = {
	parent: Instance,
	onItem: (index: number) -> (),
	onPack: (index: number) -> (),
	onClose: () -> (),
}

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

-- O quadro de contorno fino. Devolve a função que acende (dourado) ou apaga.
local function outline(frame: GuiObject): (on: boolean) -> ()
	Style.corner(frame, UDim.new(0, 6))
	local stroke = Style.stroke(frame, WHITE, 1)
	stroke.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	local function paint(on: boolean)
		stroke.Color = if on then GOLD else WHITE
		stroke.Thickness = if on then 2 else 1
		stroke.Transparency = if on then 0 else 0.6
		frame.BackgroundColor3 = if on then GOLD else WHITE
		frame.BackgroundTransparency = if on then 0.91 else 0.96
	end
	paint(false)
	return paint
end

type ItemParts = { name: TextLabel, info: TextLabel, button: TextButton, buy: TextLabel, price: TextLabel }
type PackParts = { button: TextButton, name: TextLabel, price: TextLabel }

function Window.new(options: Options)
	local self = {}
	local last: View? = nil
	local sizes: Sizes? = nil
	local height = 0
	local noteId = 0

	local backdrop = Backdrop.new(options.parent, "VoxelCashFundo")
	local gui: ScreenGui = make("ScreenGui", {
		Name = "VoxelCash",
		DisplayOrder = 20,
		Enabled = false,
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, options.parent)
	local panel: Frame = make("Frame", {
		Name = "Janela",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
	}, gui)
	local scale: UIScale = make("UIScale", {}, panel)

	local title: TextLabel
	local cash: TextLabel
	local note: TextLabel
	local items: { ItemParts } = {}
	local packs: { PackParts } = {}

	local function buildHead(s: Sizes)
		local head: Frame = make("Frame", {
			Name = "Topo",
			BackgroundColor3 = DARK,
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, s.head),
		}, panel)
		Style.corner(head, UDim.new(0, 6))
		make("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.1),
				NumberSequenceKeypoint.new(0.45, 0.3),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}, head)
		-- O saldo: a moeda com o C e o número.
		local size = math.floor(s.title * 1.25)
		local coin: Frame = make("Frame", {
			Name = "Moeda",
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = GOLD,
			Position = UDim2.new(0, s.head * 0.35, 0.5, 0),
			Size = UDim2.fromOffset(size, size),
		}, head)
		Style.corner(coin, UDim.new(1, 0))
		label({
			FontFace = Style.FontBlack,
			Size = UDim2.fromScale(1, 1),
			Text = "C",
			TextColor3 = INK,
			TextSize = math.floor(s.title * 0.9),
		}, coin)
		cash = label({
			Name = "Saldo",
			Position = UDim2.fromOffset(s.head * 0.35 + size + 8, 0),
			Size = UDim2.fromScale(0.3, 1),
			TextColor3 = GOLD,
			TextSize = s.title + 1,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, head)
		title = label({ Name = "Titulo", Size = UDim2.fromScale(1, 1), TextSize = s.title }, head)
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
	end

	-- position e size em pixels do desenho.
	local function buildItem(s: Sizes, index: number, position: Vector2, width: number)
		local id = Rules.ITEMS[index].id
		local cell: Frame = make("Frame", {
			Name = id,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(position.X, position.Y),
			Size = UDim2.fromOffset(width, s.item),
		}, panel)
		local light = outline(cell)
		local side = s.picture * 1.02
		local picture: Frame = make("Frame", {
			Name = "Desenho",
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Position = UDim2.new(0, side / 2, 0.5, 0),
			Size = UDim2.fromOffset(s.picture, s.picture),
		}, cell)
		Icon.draw(picture, Goods.items[id])
		local column: Frame = make("Frame", {
			Name = "Textos",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(side, 0),
			Size = UDim2.new(1, -side - s.gap * 1.4, 1, 0),
		}, cell)
		make("UIListLayout", {
			Padding = UDim.new(0, math.floor(s.info * 0.75)),
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}, column)
		local function line(order: number, name: string, props: { [string]: any }): TextLabel
			local one = label(props, column)
			one.Name, one.LayoutOrder = name, order
			one.AutomaticSize = Enum.AutomaticSize.Y
			one.Size = UDim2.fromScale(1, 0)
			one.TextWrapped = true
			one.TextXAlignment = Enum.TextXAlignment.Left
			return one
		end
		local name = line(1, "Nome", { TextSize = s.name })
		local info = line(2, "Detalhe", {
			FontFace = Style.Font,
			LineHeight = 1.15,
			TextColor3 = Style.Colors.info,
			TextSize = s.info,
		})
		local button: TextButton = make("TextButton", {
			Name = "Comprar",
			AutoLocalize = false,
			AutomaticSize = Enum.AutomaticSize.X,
			BorderSizePixel = 0,
			LayoutOrder = 3,
			Size = UDim2.fromOffset(0, s.button),
			Text = "",
		}, column)
		Style.corner(button, UDim.new(0, 6))
		make("UIPadding", {
			PaddingLeft = UDim.new(0, s.buy),
			PaddingRight = UDim.new(0, s.buy),
		}, button)
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, math.floor(s.buy * 0.6)),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, button)
		local function word(order: number, font: Font): TextLabel
			return label({
				AutomaticSize = Enum.AutomaticSize.X,
				FontFace = font,
				LayoutOrder = order,
				Size = UDim2.fromScale(0, 1),
				TextSize = s.buy,
			}, button)
		end
		local buy, price = word(1, Style.FontBold), word(2, Style.FontBlack)
		button.Activated:Connect(function()
			options.onItem(index)
		end)
		cell.MouseEnter:Connect(function()
			light(true)
		end)
		cell.MouseLeave:Connect(function()
			light(false)
		end)
		button.SelectionGained:Connect(function()
			light(true)
		end)
		button.SelectionLost:Connect(function()
			light(false)
		end)
		items[index] = { name = name, info = info, button = button, buy = buy, price = price }
	end

	local function buildPack(s: Sizes, index: number, position: Vector2, width: number)
		local key = Rules.PACKS[index].key
		local button: TextButton = make("TextButton", {
			Name = key,
			AutoButtonColor = false,
			AutoLocalize = false,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(position.X, position.Y),
			Size = UDim2.fromOffset(width, s.pack),
			Text = "",
		}, panel)
		local light = outline(button)
		-- As moedas, o nome e o preço, centrados na altura do quadro. O desenho já tem folga em
		-- volta, então o nome sobe um pouco sobre ele.
		local tall = { s.coins * 0.93, s.amount * 1.3, s.price * 1.4 }
		local top = (s.pack - tall[1] - tall[2] - tall[3]) / 2 - s.coins * 0.03
		local picture: Frame = make("Frame", {
			Name = "Moedas",
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
			Position = UDim2.new(0.5, 0, 0, top),
			Size = UDim2.fromOffset(width * 0.8, s.coins),
		}, button)
		Icon.draw(picture, Goods.packs[key], COINS_FROM)
		local name = label({
			Name = "Nome",
			Position = UDim2.fromOffset(0, top + tall[1]),
			Size = UDim2.new(1, 0, 0, tall[2]),
			TextColor3 = GOLD,
			TextSize = s.amount,
		}, button)
		local price = label({
			Name = "Preco",
			Position = UDim2.fromOffset(0, top + tall[1] + tall[2]),
			Size = UDim2.new(1, 0, 0, tall[3]),
			TextSize = s.price,
		}, button)
		button.Activated:Connect(function()
			options.onPack(index)
		end)
		button:GetPropertyChangedSignal("GuiState"):Connect(function()
			local now = button.GuiState
			light(now == Enum.GuiState.Hover or now == Enum.GuiState.Press)
		end)
		button.SelectionGained:Connect(function()
			light(true)
		end)
		button.SelectionLost:Connect(function()
			light(false)
		end)
		packs[index] = { button = button, name = name, price = price }
	end

	local function build(s: Sizes)
		for _, child in panel:GetChildren() do
			if child ~= scale then
				child:Destroy()
			end
		end
		table.clear(items)
		table.clear(packs)
		buildHead(s)
		local y = s.head + s.gap
		local function grid(count: number, columns: number, tall: number, one: (number, Vector2, number) -> ())
			local width = (s.width - s.gap * (columns - 1)) / columns
			for index = 1, count do
				local column, row = (index - 1) % columns, (index - 1) // columns
				one(index, Vector2.new(column * (width + s.gap), y + row * (tall + s.gap)), width)
			end
			y += math.ceil(count / columns) * (tall + s.gap)
		end
		grid(#Rules.ITEMS, s.columns, s.item, function(index, position, width)
			buildItem(s, index, position, width)
		end)
		grid(#Rules.PACKS, s.packs, s.pack, function(index, position, width)
			buildPack(s, index, position, width)
		end)
		note = label({
			Name = "Aviso",
			Position = UDim2.fromOffset(0, y),
			Size = UDim2.new(1, 0, 0, s.foot),
			TextSize = s.info + 1,
			TextWrapped = true,
		}, panel)
		height = y + s.foot
		panel.Size = UDim2.fromOffset(s.width, height)
	end

	function self.render(view: View)
		last = view
		title.Text, cash.Text = view.title, view.cash
		for index, one in view.items do
			local parts = items[index]
			parts.name.Text, parts.info.Text = one.name, one.info
			parts.buy.Text, parts.price.Text = one.buy, one.price
			parts.price.Visible = one.price ~= ""
			parts.button.BackgroundColor3 = if one.lit then GOLD else WHITE
			parts.button.BackgroundTransparency = if one.lit then 0 else 0.82
			local color = if one.lit then INK else Style.Colors.muted
			parts.buy.TextColor3, parts.price.TextColor3 = color, color
			parts.button.Interactable = one.active
		end
		for index, one in view.packs do
			local parts = packs[index]
			parts.name.Text, parts.price.Text = one.name, one.price
			parts.button.Interactable = one.active
		end
	end

	local function layout()
		local screen = gui.AbsoluteSize
		if screen.X < 1 or screen.Y < 1 then
			return
		end
		local wanted = if screen.Y > screen.X then TALL elseif screen.Y < 600 then SMALL else WIDE
		if wanted ~= sizes then
			sizes = wanted
			build(wanted)
			if last then
				self.render(last)
			end
		end
		local free = screen.Y - TOPBAR - 8
		scale.Scale = math.min(
			screen.X * (if wanted == WIDE then 0.86 else 0.95) / wanted.width,
			free / height,
			if wanted == WIDE then 1.9 else 1.5
		)
		panel.Position = UDim2.new(0.5, 0, 0, TOPBAR + free / 2)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	-- O resultado de uma compra, embaixo dos quadros.
	function self.note(message: string, good: boolean, seconds: number)
		noteId += 1
		local mine = noteId
		note.Text = message
		note.TextColor3 = if good then Style.Colors.ok else CLOSE
		task.delay(seconds, function()
			if noteId == mine then
				note.Text = ""
			end
		end)
	end

	function self.open()
		gui.Enabled = true
		backdrop.show()
		layout()
		note.Text = ""
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = items[1].button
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
