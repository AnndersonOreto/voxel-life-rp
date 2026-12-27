--!strict
-- A janela do /vip: um cartão de metal preto com borda dourada (nome, dias e validade) e, ao lado
-- (embaixo, na tela em pé), o que o VIP dá e o botão de comprar. As cores ficam em Style.Vip.
--
-- Só desenha: quem abre a compra é o init, e quem entrega é o servidor.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Backdrop = require(ReplicatedStorage.Shared.Backdrop)
local Style = require(ReplicatedStorage.Shared.Style)

local Window = {}

local C = Style.Vip
local WHITE = Color3.new(1, 1, 1)

local CARD = Vector2.new(720, 440)
local EDGE = 14 -- a grossura do cartão, embaixo
local TILT = -3
local SIDE = 470 -- largura da lista
local BUTTON, NOTE = 88, 44
local GAP = 115 -- entre o cartão e a lista
local TOPBAR = 60 -- a faixa dos botões do Roblox

export type View = {
	name: string,
	days: string, -- "23 dias", "Sem VIP"...
	till: string?, -- a data do fim
	buy: string,
	price: number?,
	canBuy: boolean,
	note: string,
	salary: string, -- o salário extra por hora
}

export type Options = {
	parent: Instance,
	text: (key: string, args: { [string]: any }?) -> string,
	onBuy: () -> (),
	onClose: () -> (),
}

-- Ícones em blocos, numa grade de 64 x 64: x, y, largura, altura, "furo" (cor escura) ou "fraco".
type Block = { x: number, y: number, w: number, h: number, look: string? }
local function block(x: number, y: number, w: number, h: number, look: string?): Block
	return { x = x, y = y, w = w, h = h, look = look }
end
local function building(x: number, y: number, w: number, columns: { number }, rows: { number }): { Block }
	local list = { block(x, y, w, 60 - y) }
	for _, column in columns do
		for _, row in rows do
			table.insert(list, block(column, row, 5, 6, "furo"))
		end
	end
	return list
end
local ICONS: { [string]: { Block } } = {
	queue = {
		block(18, 6, 38, 5),
		block(14, 0, 4, 17),
		block(11, 2, 3, 13),
		block(8, 4, 3, 9),
		block(5, 6, 3, 5),
		block(6, 20, 12, 12),
		block(3, 35, 18, 24),
		block(26, 20, 12, 12, "fraco"),
		block(23, 35, 18, 24, "fraco"),
		block(46, 20, 12, 12, "fraco"),
		block(43, 35, 18, 24, "fraco"),
	},
	city = {},
	salary = {
		block(4, 16, 56, 32),
		block(24, 22, 16, 20, "furo"),
		block(28, 26, 8, 12),
		block(9, 21, 7, 5, "furo"),
		block(48, 21, 7, 5, "furo"),
		block(9, 38, 7, 5, "furo"),
		block(48, 38, 7, 5, "furo"),
	},
	slots = {
		block(22, 5, 20, 5),
		block(22, 5, 5, 9),
		block(37, 5, 5, 9),
		block(16, 13, 32, 6),
		block(12, 19, 40, 41),
		block(4, 34, 6, 22),
		block(54, 34, 6, 22),
		block(19, 24, 26, 5, "furo"),
		block(18, 36, 28, 18, "furo"),
		block(22, 40, 20, 10),
	},
	tag = {
		block(4, 12, 35, 40),
		block(39, 16, 6, 32),
		block(45, 21, 6, 22),
		block(51, 26, 6, 12),
		block(42, 28, 8, 8, "furo"),
		block(11, 23, 20, 5, "furo"),
		block(11, 35, 14, 5, "furo"),
	},
}
for _, list in
	{
		building(4, 30, 14, { 8.5 }, { 35, 45 }),
		building(22, 8, 20, { 26, 33 }, { 14, 25, 36 }),
		building(46, 22, 14, { 50.5 }, { 28, 38, 48 }),
		{ block(29, 49, 6, 11, "furo") },
	}
do
	table.move(list, 1, #list, #ICONS.city + 1, ICONS.city)
end
local PERKS = { "queue", "city", "salary", "slots", "tag" }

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
		FontFace = Style.Font,
		TextColor3 = WHITE,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for key, value in props do
		base[key] = value
	end
	return make("TextLabel", base, parent)
end

-- Um retângulo de cantos redondos.
local function plate(name: string, color: Color3, position: UDim2, size: UDim2, corner: number, parent: Instance): Frame
	local frame: Frame = make("Frame", {
		Name = name,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Position = position,
		Size = size,
	}, parent)
	if corner > 0 then
		make("UICorner", { CornerRadius = UDim.new(0, corner) }, frame)
	end
	return frame
end

-- Letra de ouro: clara em cima, uma linha escura no meio.
local function gild(text: TextLabel)
	make("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, C.gold[1]),
			ColorSequenceKeypoint.new(0.47, C.gold[2]),
			ColorSequenceKeypoint.new(0.54, C.gold[3]),
			ColorSequenceKeypoint.new(1, C.gold[4]),
		}),
		Rotation = 90,
	}, text)
end

function Window.new(options: Options)
	local self = {}
	local backdrop = Backdrop.new(options.parent, "VoxelVipFundo")
	local gui: ScreenGui = make("ScreenGui", {
		Name = "VoxelVip",
		DisplayOrder = 20,
		Enabled = false,
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, options.parent)

	local close: TextButton = make("TextButton", {
		Name = "Fechar",
		AnchorPoint = Vector2.new(1, 0),
		AutoLocalize = false,
		BackgroundTransparency = 1,
		FontFace = Style.FontBold,
		Modal = true, -- solta o mouse em primeira pessoa
		Size = UDim2.fromOffset(52, 52),
		Text = "X",
		TextColor3 = C.close,
		TextSize = 28,
	}, gui)
	close.Activated:Connect(options.onClose)

	-- Cartão ------------------------------------------------------------------------------------
	local card: Frame = make("Frame", {
		Name = "Cartao",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Rotation = TILT,
		Size = UDim2.fromOffset(CARD.X, CARD.Y),
	}, gui)
	local cardScale: UIScale = make("UIScale", {}, card)
	local full = UDim2.fromScale(1, 1)
	plate("Sombra", Color3.new(), UDim2.fromOffset(6, 40), full, 34, card).BackgroundTransparency = 0.72
	plate("Espessura", C.edge, UDim2.fromOffset(0, EDGE), full, 26, card)
	plate("Borda", C.rim, UDim2.new(), full, 26, card)
	plate("Friso", C.rimDark, UDim2.fromOffset(4, 4), UDim2.new(1, -8, 1, -8), 22, card)
	local metal = plate("Metal", WHITE, UDim2.fromOffset(6, 6), UDim2.new(1, -12, 1, -12), 20, card)
	make("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, C.metal[1]),
			ColorSequenceKeypoint.new(0.44, C.metal[2]),
			ColorSequenceKeypoint.new(0.52, C.metal[3]),
			ColorSequenceKeypoint.new(0.6, C.metal[2]),
			ColorSequenceKeypoint.new(1, C.metal[4]),
		}),
		Rotation = 25,
	}, metal)

	gild(label({
		Name = "Titulo",
		FontFace = Style.FontBlack,
		Position = UDim2.fromOffset(44, 34),
		Size = UDim2.fromOffset(300, 78),
		Text = "VIP",
		TextSize = 84,
	}, card))
	label({
		Name = "Jogo",
		AnchorPoint = Vector2.new(1, 0),
		FontFace = Style.FontBold,
		Position = UDim2.new(1, -46, 0, 46),
		Size = UDim2.fromOffset(300, 30),
		Text = "Voxel Life RP",
		TextColor3 = C.brand,
		TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, card)

	local chip = plate("Chip", WHITE, UDim2.fromOffset(46, 146), UDim2.fromOffset(86, 66), 10, card)
	make("UIGradient", { Color = ColorSequence.new(C.gold[1], C.gold[3]), Rotation = 40 }, chip)
	make("UIStroke", { Color = C.chipLine, Thickness = 2 }, chip)
	for _, line in
		{
			{ 28, 0, 2, 66 },
			{ 56, 0, 2, 66 },
			{ 0, 21, 28, 2 },
			{ 0, 43, 28, 2 },
			{ 58, 21, 28, 2 },
			{ 58, 43, 28, 2 },
		}
	do
		plate("Linha", C.chipLine, UDim2.fromOffset(line[1], line[2]), UDim2.fromOffset(line[3], line[4]), 0, chip)
	end

	local days = label({
		Name = "Dias",
		FontFace = Style.FontBlack,
		Position = UDim2.fromOffset(46, 236),
		Size = UDim2.new(1, -92, 0, 66),
		TextSize = 64,
	}, card)
	gild(days)
	local owner = label({
		Name = "Nome",
		FontFace = Style.FontBold,
		Position = UDim2.fromOffset(46, 354),
		Size = UDim2.fromOffset(380, 38),
		TextColor3 = C.name,
		TextSize = 30,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, card)
	local tillName = label({
		Name = "ValeAte",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -46, 0, 326),
		Size = UDim2.fromOffset(240, 26),
		TextColor3 = C.soft,
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, card)
	local till = label({
		Name = "Data",
		AnchorPoint = Vector2.new(1, 0),
		FontFace = Style.FontBold,
		Position = UDim2.new(1, -46, 0, 354),
		Size = UDim2.fromOffset(240, 38),
		TextColor3 = C.name,
		TextSize = 30,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, card)

	-- Benefícios e compra ------------------------------------------------------------------------
	local side: Frame = make("Frame", { Name = "Lista", BackgroundTransparency = 1 }, gui)
	local sideScale: UIScale = make("UIScale", {}, side)
	local rows: { { frame: Frame, name: TextLabel, detail: TextLabel } } = {}
	for index, perk in PERKS do
		local row: Frame = make("Frame", { Name = perk, BackgroundTransparency = 1 }, side)
		local icon: Frame = make("Frame", {
			Name = "Icone",
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundTransparency = 1,
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromOffset(54, 54),
		}, row)
		for _, one in ICONS[perk] do
			local color = if one.look == "furo" then C.hole else C.icon
			plate(
				"Bloco",
				color,
				UDim2.fromScale(one.x / 64, one.y / 64),
				UDim2.fromScale(one.w / 64, one.h / 64),
				0,
				icon
			).BackgroundTransparency = if one.look
					== "fraco"
				then 0.55
				else 0
		end
		rows[index] = {
			frame = row,
			name = label({
				Name = "Nome",
				AnchorPoint = Vector2.new(0, 1),
				FontFace = Style.FontBold,
				Position = UDim2.new(0, 80, 0.5, 4),
				Size = UDim2.new(1, -80, 0, 32),
				TextSize = 27,
			}, row),
			detail = label({
				Name = "Detalhe",
				Position = UDim2.new(0, 80, 0.5, 5),
				Size = UDim2.new(1, -80, 0, 24),
				TextColor3 = C.muted,
				TextSize = 19,
			}, row),
		}
		plate("Risco", WHITE, UDim2.new(0, 0, 1, -1), UDim2.new(1, 0, 0, 1), 0, row).BackgroundTransparency = 0.85
	end

	local buy: TextButton = make("TextButton", {
		Name = "Comprar",
		AutoButtonColor = false,
		AutoLocalize = false,
		BorderSizePixel = 0,
		Text = "",
	}, side)
	make("UICorner", { CornerRadius = UDim.new(0, 10) }, buy)
	local cap = plate("Tampa", WHITE, UDim2.new(), UDim2.new(1, 0, 1, -6), 10, buy)
	local shade: UIGradient = make("UIGradient", { Rotation = 90 }, cap)
	local buyText = label({
		Name = "Texto",
		FontFace = Style.FontBold,
		Position = UDim2.fromOffset(8, 0),
		Size = UDim2.new(1, -16, 1, 0),
		TextSize = 27,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, cap)
	buy:GetPropertyChangedSignal("GuiState"):Connect(function()
		local now = buy.GuiState
		cap.Position = UDim2.fromOffset(0, if now == Enum.GuiState.Press then 4 else 0)
		cap.BackgroundColor3 = if now == Enum.GuiState.Hover then C.hover else WHITE
	end)
	buy.Activated:Connect(options.onBuy)
	local note = label({
		Name = "Aviso",
		TextColor3 = C.muted,
		TextSize = 19,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, side)

	-- No PC e no celular deitado, lado a lado; na tela em pé, o cartão em cima.
	local function layout()
		local screen = gui.AbsoluteSize
		if screen.X < 1 or screen.Y < 1 then
			return
		end
		local tall = screen.Y > screen.X
		local small = not tall and screen.Y < 600
		local row = if small then 62 elseif tall then 76 else 92
		local gap = if small then 14 else 40 -- entre a lista e o botão
		local height = row * #PERKS + gap + BUTTON + NOTE
		for index, one in rows do
			one.frame.Position = UDim2.fromOffset(0, (index - 1) * row)
			one.frame.Size = UDim2.new(1, 0, 0, row)
		end
		buy.Position, buy.Size = UDim2.fromOffset(0, row * #PERKS + gap), UDim2.new(1, 0, 0, BUTTON)
		note.Position, note.Size = UDim2.fromOffset(0, height - NOTE + 6), UDim2.new(1, 0, 0, NOTE - 6)
		side.Size = UDim2.fromOffset(SIDE, height)

		-- O espaço livre, sem a faixa de cima. O cartão girado ocupa um pouco mais que ele.
		local top = TOPBAR
		local free = screen.Y - top - 12
		local cardHeight = CARD.Y + EDGE + 40
		if tall then
			local one = math.min((screen.X - 44) / CARD.X, free * 0.4 / cardHeight, 1)
			local two = math.min((screen.X - 40) / SIDE, (free - cardHeight * one - 16) / height, 1.2)
			local start = top + math.max((free - cardHeight * one - 24 - height * two) / 2, 0)
			cardScale.Scale, sideScale.Scale = one, two
			card.Position = UDim2.fromOffset(screen.X / 2, start + cardHeight * one / 2)
			side.Position = UDim2.fromOffset((screen.X - SIDE * two) / 2, start + cardHeight * one + 24)
			close.Position = UDim2.new(1, -4, 0, 4)
		else
			-- No celular a lista manda (é ela que se lê), e o cartão fica com o resto.
			local two = if small
				then math.min(free / height, screen.X * 0.46 / SIDE)
				else math.min(free / height, screen.X * 0.82 / (CARD.X + GAP + SIDE), 1.35)
			local between = if small then 40 else GAP * two
			local one = math.min(two, (screen.X - 56 - between - SIDE * two) / CARD.X)
			local left = (screen.X - CARD.X * one - between - SIDE * two) / 2
			local middle = if small then top + free / 2 else screen.Y / 2
			cardScale.Scale, sideScale.Scale = one, two
			card.Position = UDim2.fromOffset(left + CARD.X * one / 2, middle)
			side.Position = UDim2.fromOffset(left + CARD.X * one + between, middle - height * two / 2)
			close.Position = UDim2.new(1, if small then -4 else -28, 0, if small then 4 else 20)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	function self.render(view: View)
		owner.Text, days.Text = view.name, view.days
		tillName.Visible, till.Visible = view.till ~= nil, view.till ~= nil
		tillName.Text, till.Text = options.text("vip.card.till"), view.till or ""
		local args = { amount = view.salary }
		for index, perk in PERKS do
			rows[index].name.Text = options.text(`vip.perk.{perk}`, args)
			rows[index].detail.Text = options.text(`vip.perk.{perk}.sub`, args)
		end
		-- U+E002 é o símbolo do Robux nas fontes do Roblox.
		buyText.Text = view.buy .. (if view.price then `  {utf8.char(0xE002)} {view.price}` else "")
		note.Text = view.note
		local look = if view.canBuy then C.button else C.buttonOff
		shade.Color = ColorSequence.new(look[1], look[2])
		buy.BackgroundColor3, buyText.TextColor3 = look[3], look[4]
		buy.Active, buy.Interactable = view.canBuy, view.canBuy
	end

	function self.open()
		gui.Enabled = true
		backdrop.show()
		layout()
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = buy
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
