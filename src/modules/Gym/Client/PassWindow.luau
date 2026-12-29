--!strict
-- A janela da mensalidade, na recepção (escolha do dono em 28/12): a carteirinha da academia com a
-- foto do jogador, os dias que faltam e a validade; ao lado, como funciona e o botão de assinar; e,
-- num quadro pequeno, o Energético. As cores ficam em Style.GymPass.
--
-- Só desenha: quem pede é o init (Client/Pass), e quem cobra é o servidor.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Backdrop = require(ReplicatedStorage.Shared.Backdrop)
local Goods = require(ReplicatedStorage.Modules.Cash.Goods)
local Icon = require(ReplicatedStorage.Modules.Inventory.Icon)
local Style = require(ReplicatedStorage.Shared.Style)

local PassWindow = {}

local C = Style.GymPass
local WHITE = Color3.new(1, 1, 1)
local CENTER = Enum.TextXAlignment.Center

local CARD = Vector2.new(760, 450)
local HEADER = 96
local EDGE = 14 -- a grossura da carteirinha, embaixo
local TILT = -2
local SIDE = 480
local OFFER = 132
local BUTTON, NOTE = 84, 30
local TOPBAR = 60 -- a faixa dos botões do Roblox
local SEGMENTS = 7

export type View = {
	name: string,
	role: string, -- "Mensalista"
	days: string, -- "4 dias", "Inativa"
	share: number, -- quanto da mensalidade falta, de 0 a 1
	till: { name: string, value: string }?,
	hint: string?, -- no lugar da validade, para quem não assina
	rows: { { name: string, info: string } }, -- na ordem de ROWS
	buy: string,
	canBuy: boolean,
	note: string,
	noteLook: string?, -- "bom" ou "ruim"
	offer: { name: string, info: string, look: string?, buy: string, have: string, lit: boolean, active: boolean },
}

export type Options = {
	parent: Instance,
	userId: number,
	title: string, -- o nome da academia
	onBuy: () -> (),
	onOffer: () -> (),
	onClose: () -> (),
}

-- Desenhos em blocos, numa grade de 24 x 24: x, y, largura, altura e, no fim, true para um furo.
type Block = { any }
local DUMBBELL: { Block } = {
	{ 1, 10.4, 22, 3.2 },
	{ 3, 6.8, 3.6, 10.4 },
	{ 7, 4, 3.8, 16 },
	{ 13.2, 4, 3.8, 16 },
	{ 17.4, 6.8, 3.6, 10.4 },
}
local ROWS: { { Block } } = {
	DUMBBELL,
	{ -- os níveis subindo
		{ 2, 15, 5, 7 },
		{ 9.5, 10, 5, 12 },
		{ 17, 4, 5, 18 },
		{ 2, 9, 5, 2 },
		{ 3.5, 7.5, 2, 5 },
	},
	{ -- calendário
		{ 2, 4, 20, 18 },
		{ 6, 1.5, 3, 5 },
		{ 15, 1.5, 3, 5 },
		{ 4.5, 9, 15, 10.5, true },
		{ 6, 10.5, 3, 3 },
		{ 10.5, 10.5, 3, 3 },
		{ 15, 10.5, 3, 3 },
		{ 6, 15, 3, 3 },
		{ 10.5, 15, 3, 3 },
	},
	{ -- cartão do banco
		{ 1.5, 4.5, 21, 15 },
		{ 1.5, 8, 21, 3, true },
		{ 4, 14, 6, 2, true },
	},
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
		FontFace = Style.Font,
		TextColor3 = WHITE,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for key, value in props do
		base[key] = value
	end
	return make("TextLabel", base, parent)
end

local function plate(name: string, color: Color3, position: UDim2, size: UDim2, corner: number, parent: Instance): Frame
	local frame: Frame = make("Frame", {
		Name = name,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Position = position,
		Size = size,
	}, parent)
	if corner > 0 then
		Style.corner(frame, UDim.new(0, corner))
	end
	return frame
end

local function blocks(list: { Block }, color: Color3, position: UDim2, size: number, parent: Instance): Frame
	local holder: Frame = make("Frame", {
		Name = "Icone",
		BackgroundTransparency = 1,
		Position = position,
		Size = UDim2.fromOffset(size, size),
	}, parent)
	for _, one in list do
		plate(
			"Bloco",
			if one[5] then C.hole else color,
			UDim2.fromScale(one[1] / 24, one[2] / 24),
			UDim2.fromScale(one[3] / 24, one[4] / 24),
			0,
			holder
		)
	end
	return holder
end

-- Botão com a base escura, que afunda ao apertar.
local function pushButton(name: string, corner: number, base: number, size: number, parent: Instance)
	local button: TextButton = make("TextButton", {
		Name = name,
		AutoButtonColor = false,
		AutoLocalize = false,
		BorderSizePixel = 0,
		Text = "",
	}, parent)
	Style.corner(button, UDim.new(0, corner))
	local cap = plate("Tampa", WHITE, UDim2.new(), UDim2.new(1, 0, 1, -base), corner, button)
	local shade: UIGradient = make("UIGradient", { Rotation = 90 }, cap)
	local text = label({
		Name = "Texto",
		FontFace = Style.FontBold,
		Position = UDim2.fromOffset(6, 0),
		RichText = true,
		Size = UDim2.new(1, -12, 1, 0),
		TextSize = size,
		TextXAlignment = CENTER,
	}, cap)
	button:GetPropertyChangedSignal("GuiState"):Connect(function()
		local now = button.GuiState
		cap.Position = UDim2.fromOffset(0, if now == Enum.GuiState.Press then base - 2 else 0)
		cap.BackgroundColor3 = if now == Enum.GuiState.Hover then C.hover else WHITE
	end)
	return button,
		function(value: string, look: { Color3 }, active: boolean)
			text.Text, text.TextColor3 = value, look[4]
			shade.Color = ColorSequence.new(look[1], look[2])
			button.BackgroundColor3 = look[3]
			button.Active, button.Interactable = active, active
		end
end

local function tone(look: string?): Color3
	return if look == "bom" then C.good elseif look == "ruim" then C.bad else C.muted
end

function PassWindow.new(options: Options)
	local self = {}
	local backdrop = Backdrop.new(options.parent, "VoxelMensalidadeFundo")
	local gui: ScreenGui = make("ScreenGui", {
		Name = "VoxelMensalidade",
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

	-- Carteirinha --------------------------------------------------------------------------------
	local card: Frame = make("Frame", {
		Name = "Carteirinha",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Rotation = TILT,
		Size = UDim2.fromOffset(CARD.X, CARD.Y),
	}, gui)
	local cardScale: UIScale = make("UIScale", {}, card)
	local full = UDim2.fromScale(1, 1)
	plate("Sombra", Color3.new(), UDim2.fromOffset(6, 40), full, 34, card).BackgroundTransparency = 0.72
	plate("Espessura", C.edge, UDim2.fromOffset(0, EDGE), full, 26, card)
	-- A faixa laranja e o corpo são a mesma placa: assim os quatro cantos ficam redondos.
	local body = plate("Corpo", WHITE, UDim2.new(), full, 26, card)
	local line = HEADER / CARD.Y
	make("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, C.accent),
			ColorSequenceKeypoint.new(line, C.accent),
			ColorSequenceKeypoint.new(line + 0.001, C.body[1]),
			ColorSequenceKeypoint.new(1, C.body[2]),
		}),
		Rotation = 90,
	}, body)
	for _, mark in blocks(DUMBBELL, WHITE, UDim2.fromOffset(452, 108), 290, card):GetChildren() do
		(mark :: Frame).BackgroundTransparency = 0.95
	end
	blocks(DUMBBELL, C.ink, UDim2.fromOffset(42, 16), 64, card)
	label({
		Name = "Titulo",
		FontFace = Style.FontBlack,
		Position = UDim2.fromOffset(126, 0),
		Size = UDim2.fromOffset(590, HEADER),
		Text = options.title,
		TextColor3 = C.ink,
		TextSize = 38,
	}, card)

	local photo: ImageLabel = make("ImageLabel", {
		Name = "Foto",
		BackgroundColor3 = C.photo,
		BorderSizePixel = 0,
		Image = `rbxthumb://type=AvatarHeadShot&id={math.max(1, options.userId)}&w=150&h=150`,
		Position = UDim2.fromOffset(47, 137),
		Size = UDim2.fromOffset(150, 150),
	}, card)
	Style.corner(photo, UDim.new(0, 10))
	Style.stroke(photo, WHITE, 5)
	local owner = label({
		Name = "Nome",
		FontFace = Style.FontBold,
		Position = UDim2.fromOffset(42, 312),
		Size = UDim2.fromOffset(200, 36),
		TextScaled = true,
	}, card)
	make("UITextSizeConstraint", { MaxTextSize = 28, MinTextSize = 14 }, owner)
	local role = label({
		Name = "Situacao",
		Position = UDim2.fromOffset(42, 350),
		Size = UDim2.fromOffset(200, 26),
		TextColor3 = C.muted,
		TextSize = 20,
	}, card)
	local planName = label({
		Name = "Plano",
		Position = UDim2.fromOffset(256, 128),
		Size = UDim2.fromOffset(300, 28),
		TextColor3 = C.muted,
		TextSize = 21,
	}, card)
	local days = label({
		Name = "Dias",
		FontFace = Style.FontBlack,
		Position = UDim2.fromOffset(252, 158),
		Size = UDim2.fromOffset(464, 96),
		TextScaled = true,
	}, card)
	make("UITextSizeConstraint", { MaxTextSize = 88, MinTextSize = 20 }, days)
	local segments: { Frame } = {}
	for index = 1, SEGMENTS do
		segments[index] =
			plate("Dia", C.off, UDim2.fromOffset(256 + (index - 1) * 52, 274), UDim2.fromOffset(44, 18), 0, card)
	end
	local tillName = label({
		Name = "ValeAte",
		Position = UDim2.fromOffset(256, 316),
		Size = UDim2.fromOffset(460, 26),
		TextColor3 = C.muted,
		TextSize = 20,
	}, card)
	local till = label({
		Name = "Data",
		FontFace = Style.FontBold,
		Position = UDim2.fromOffset(256, 344),
		Size = UDim2.fromOffset(460, 36),
		TextSize = 28,
	}, card)

	-- Como funciona e o botão ----------------------------------------------------------------------
	local side: Frame = make("Frame", { Name = "Lista", BackgroundTransparency = 1 }, gui)
	local sideScale: UIScale = make("UIScale", {}, side)
	local rows: { { frame: Frame, name: TextLabel, info: TextLabel } } = {}
	for index, drawing in ROWS do
		local row: Frame = make("Frame", { Name = `Linha{index}`, BackgroundTransparency = 1 }, side)
		blocks(drawing, C.accent, UDim2.new(0, 0, 0.5, -25), 50, row)
		rows[index] = {
			frame = row,
			name = label({
				Name = "Nome",
				AnchorPoint = Vector2.new(0, 1),
				FontFace = Style.FontBold,
				Position = UDim2.new(0, 74, 0.5, 4),
				Size = UDim2.new(1, -74, 0, 30),
				TextSize = 25,
			}, row),
			info = label({
				Name = "Detalhe",
				Position = UDim2.new(0, 74, 0.5, 5),
				Size = UDim2.new(1, -74, 0, 24),
				TextColor3 = C.muted,
				TextSize = 19,
			}, row),
		}
		plate("Risco", WHITE, UDim2.new(0, 0, 1, -1), UDim2.new(1, 0, 0, 1), 0, row).BackgroundTransparency = 0.85
	end
	local buy, setBuy = pushButton("Assinar", 10, 6, 27, side)
	buy.Activated:Connect(options.onBuy)
	local note = label({
		Name = "Aviso",
		TextSize = 19,
		TextWrapped = true,
		TextXAlignment = CENTER,
	}, side)

	-- Energético -----------------------------------------------------------------------------------
	local offer: Frame = make("Frame", {
		Name = "Energetico",
		BackgroundColor3 = C.box,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(SIDE, OFFER),
	}, gui)
	Style.corner(offer, UDim.new(0, 12))
	Style.stroke(offer, C.cash, 2).Transparency = 0.45
	local offerScale: UIScale = make("UIScale", {}, offer)
	local picture: Frame = make("Frame", {
		Name = "Desenho",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(4, 14),
		Size = UDim2.fromOffset(104, 104),
	}, offer)
	Icon.draw(picture, Goods.items.energetico)
	local offerName = label({
		Name = "Nome",
		FontFace = Style.FontBold,
		Position = UDim2.fromOffset(108, 18),
		Size = UDim2.fromOffset(210, 28),
		TextSize = 23,
	}, offer)
	local offerInfo = label({
		Name = "Detalhe",
		Position = UDim2.fromOffset(108, 48),
		Size = UDim2.fromOffset(208, 70),
		TextSize = 17,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	}, offer)
	local offerBuy, setOffer = pushButton("ComprarEnergetico", 8, 4, 20, offer)
	offerBuy.Position, offerBuy.Size = UDim2.fromOffset(326, 26), UDim2.fromOffset(136, 52)
	offerBuy.Activated:Connect(options.onOffer)
	local have = label({
		Name = "Saldo",
		FontFace = Style.FontBold,
		Position = UDim2.fromOffset(320, 86),
		Size = UDim2.fromOffset(148, 24),
		TextColor3 = C.cash,
		TextScaled = true,
		TextXAlignment = CENTER,
	}, offer)
	make("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 10 }, have)

	-- No PC e no celular deitado, lado a lado; na tela em pé, um embaixo do outro. No celular deitado o
	-- Energético desce para baixo da carteirinha, para a lista caber num tamanho que se lê.
	local function layout()
		local screen = gui.AbsoluteSize
		if screen.X < 1 or screen.Y < 1 then
			return
		end
		local tall = screen.Y > screen.X
		local small = not tall and screen.Y < 600
		local row = if small then 64 else 86
		local gap = if small then 14 else 32
		for index, one in rows do
			one.frame.Position = UDim2.fromOffset(0, (index - 1) * row)
			one.frame.Size = UDim2.new(1, 0, 0, row)
		end
		local top = row * #ROWS + gap
		buy.Position, buy.Size = UDim2.fromOffset(0, top), UDim2.new(1, 0, 0, BUTTON)
		note.Position, note.Size = UDim2.fromOffset(0, top + BUTTON + 10), UDim2.new(1, 0, 0, NOTE)
		local height = top + BUTTON + 10 + NOTE
		side.Size = UDim2.fromOffset(SIDE, height)

		local free = screen.Y - TOPBAR - 12
		local cardHeight = CARD.Y + EDGE + 30
		local one, two, three
		if tall then
			one = math.min((screen.X - 44) / CARD.X, free * 0.36 / cardHeight, 1)
			local rest = free - cardHeight * one - 16
			two = math.min((screen.X - 40) / SIDE, rest / (height + 24 + OFFER), 1.2)
			three = two
			local used = cardHeight * one + 16 + (height + 24 + OFFER) * two
			local start = TOPBAR + math.max((free - used) / 2, 0)
			local x = (screen.X - SIDE * two) / 2
			card.Position = UDim2.fromOffset(screen.X / 2, start + cardHeight * one / 2)
			local y = start + cardHeight * one + 16
			side.Position = UDim2.fromOffset(x, y)
			offer.Position = UDim2.fromOffset(x, y + (height + 24) * two)
			close.Position = UDim2.new(1, -4, 0, 4)
		elseif small then
			two = math.min(free / height, screen.X * 0.46 / SIDE)
			local width = screen.X - 72 - SIDE * two -- o que sobra para a esquerda
			three = math.min(free * 0.27 / OFFER, width / SIDE)
			one = math.min((free - OFFER * three - 14) / cardHeight, width / CARD.X)
			local left = width / 2 + 16
			local used = cardHeight * one + 14 + OFFER * three
			local start = TOPBAR + (free - used) / 2
			card.Position = UDim2.fromOffset(left, start + cardHeight * one / 2)
			offer.Position = UDim2.fromOffset(left - SIDE * three / 2, start + cardHeight * one + 14)
			side.Position = UDim2.fromOffset(16 + width + 24, TOPBAR + (free - height * two) / 2)
			close.Position = UDim2.new(1, -4, 0, 4)
		else
			local total = height + 40 + OFFER
			two = math.min(free / total, screen.X * 0.84 / (CARD.X + 95 + SIDE), 1.35)
			one, three = two, two
			local left = (screen.X - (CARD.X + 95 + SIDE) * two) / 2
			local start = math.max(TOPBAR, (screen.Y - total * two) / 2)
			card.Position = UDim2.fromOffset(left + CARD.X * one / 2, start + (cardHeight / 2 + 30) * one)
			side.Position = UDim2.fromOffset(left + (CARD.X + 95) * two, start)
			offer.Position = UDim2.fromOffset(left + (CARD.X + 95) * two, start + (height + 40) * two)
			close.Position = UDim2.new(1, -28, 0, 20)
		end
		cardScale.Scale, sideScale.Scale, offerScale.Scale = one, two, three
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	function self.render(view: View, plan: string)
		owner.Text, role.Text, planName.Text, days.Text = view.name, view.role, plan, view.days
		days.TextColor3 = if view.share > 0 then C.accent else C.muted
		for index, one in segments do
			one.BackgroundColor3 = if view.share > (index - 1) / SEGMENTS + 1e-6 then C.accent else C.off
		end
		tillName.Text = if view.till then view.till.name else view.hint or ""
		till.Text = if view.till then view.till.value else ""
		for index, row in view.rows do
			rows[index].name.Text, rows[index].info.Text = row.name, row.info
		end
		setBuy(view.buy, if view.canBuy then C.button else C.buttonOff, view.canBuy)
		note.Text, note.TextColor3 = view.note, tone(view.noteLook)
		offerName.Text, offerInfo.Text = view.offer.name, view.offer.info
		offerInfo.TextColor3 = tone(view.offer.look)
		setOffer(view.offer.buy, if view.offer.lit then C.cashButton else C.buttonOff, view.offer.active)
		have.Text = view.offer.have
	end

	function self.open()
		gui.Enabled = true
		backdrop.show()
		layout()
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = if buy.Interactable then buy else offerBuy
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

return PassWindow
