--!strict
-- A tela do caixa eletrônico e do atendente do banco, no mesmo desenho do inventário: o jogo
-- escurece e as peças ficam soltas. À esquerda, o saldo, sacar ou depositar, os valores prontos
-- e o campo para digitar; à direita (embaixo, na tela em pé), as últimas movimentações.
--
-- Só desenha e avisa o que o jogador pediu (options.move); quem mexe no dinheiro é o servidor.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Backdrop = require(ReplicatedStorage.Shared.Backdrop)
local Rules = require(ReplicatedStorage.Modules.Eco.Rules)
local Style = require(ReplicatedStorage.Shared.Style)

local Window = {}

local WHITE = Style.Colors.text
local SOFT = Style.Colors.muted
local DARK = Style.Colors.outline
local MONEY = Style.Colors.money
local BAD = Color3.fromRGB(255, 97, 97)
local RADIUS = UDim.new(0, 6)

local MAIN = 400 -- largura da coluna do dinheiro
local SIDE = 330 -- e do extrato
local HEAD, GAP = 44, 12
local BODY = 396 -- altura das colunas
local TALL_SIDE = 250 -- altura do extrato na tela em pé

export type Options = {
	parent: Instance,
	text: (key: string, args: { [string]: any }?) -> string,
	money: (amount: number) -> string,
	date: (at: number) -> string,
	move: (kind: string, amount: number) -> (),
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
		FontFace = Style.Font,
		TextColor3 = WHITE,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for key, value in props do
		base[key] = value
	end
	return make("TextLabel", base, parent)
end

-- Uma peça: fundo escuro e linha fina.
local function piece(className: string, props: { [string]: any }, parent: Instance): (any, UIStroke)
	local base: { [string]: any } = {
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
	}
	for key, value in props do
		base[key] = value
	end
	local instance = make(className, base, parent)
	Style.corner(instance, RADIUS)
	local stroke = make("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		BorderStrokePosition = Enum.BorderStrokePosition.Inner,
		Color = WHITE,
		Transparency = 0.75,
	}, instance)
	return instance, stroke
end

function Window.new(options: Options)
	local self = {}
	local state: Rules.Money = { bank = 0, wallet = 0, history = {} }
	local kind = "withdraw"
	local waiting = false
	local backdrop = Backdrop.new(options.parent, "VoxelCaixaFundo")

	local gui: ScreenGui = make("ScreenGui", {
		Name = "VoxelCaixa",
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
		Position = UDim2.fromScale(0.5, 0.5),
	}, gui)
	local scale: UIScale = make("UIScale", {}, panel)

	-- Topo ----------------------------------------------------------------------------------
	local head: Frame = make(
		"Frame",
		{ Name = "Topo", BackgroundColor3 = DARK, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, HEAD) },
		panel
	)
	Style.corner(head, RADIUS)
	make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.45, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, head)
	local title = label({
		Name = "Titulo",
		FontFace = Style.FontBold,
		Position = UDim2.fromOffset(44, 0),
		Size = UDim2.new(1, -88, 1, 0),
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, head)
	local close: TextButton = make("TextButton", {
		Name = "Fechar",
		AnchorPoint = Vector2.new(1, 0),
		AutoLocalize = false,
		BackgroundTransparency = 1,
		FontFace = Style.FontBold,
		Modal = true, -- solta o mouse em primeira pessoa
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, 44, 1, 0),
		Text = "X",
		TextColor3 = BAD,
		TextSize = 20,
	}, head)
	close.Activated:Connect(options.onClose)

	-- Saldo ---------------------------------------------------------------------------------
	local main: Frame = make("Frame", {
		Name = "Dinheiro",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(MAIN, BODY),
	}, panel)
	local balance = piece("Frame", { Name = "Saldo", Size = UDim2.new(1, 0, 0, 122) }, main)
	local bankName = label({
		Name = "NomeDoBanco",
		Position = UDim2.fromOffset(18, 14),
		Size = UDim2.new(1, -36, 0, 18),
		TextColor3 = SOFT,
	}, balance)
	local bank = label({
		Name = "Banco",
		FontFace = Style.FontBold,
		Position = UDim2.fromOffset(18, 34),
		Size = UDim2.new(1, -36, 0, 40),
		TextColor3 = MONEY,
		TextScaled = true,
	}, balance)
	make("UITextSizeConstraint", { MaxTextSize = 36 }, bank)
	make("Frame", {
		Name = "Linha",
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(18, 82),
		Size = UDim2.new(1, -36, 0, 1),
	}, balance)
	local walletName = label({
		Name = "NomeDaCarteira",
		Position = UDim2.fromOffset(18, 92),
		Size = UDim2.new(0.5, -18, 0, 20),
		TextColor3 = SOFT,
	}, balance)
	local wallet = label({
		Name = "Carteira",
		FontFace = Style.FontBold,
		Position = UDim2.new(0.5, 0, 0, 92),
		Size = UDim2.new(0.5, -18, 0, 20),
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, balance)

	-- Sacar ou depositar ----------------------------------------------------------------------
	local tabs: { [string]: { button: TextButton, stroke: UIStroke } } = {}
	local field: TextBox
	local refresh: () -> ()
	local function button(name: string, props: { [string]: any }, run: () -> ()): (TextButton, UIStroke)
		local base: { [string]: any } = {
			Name = name,
			AutoLocalize = false,
			FontFace = Style.FontBold,
			Text = "",
			TextColor3 = WHITE,
			TextSize = 16,
		}
		for key, value in props do
			base[key] = value
		end
		local made, stroke = piece("TextButton", base, main)
		made.Activated:Connect(run)
		return made, stroke
	end
	for index, name in { "withdraw", "deposit" } do
		local made, stroke = button(name, {
			Position = UDim2.new((index - 1) * 0.5, (index - 1) * 5, 0, 134),
			Size = UDim2.new(0.5, -5, 0, 46),
		}, function()
			kind = name
			refresh()
		end)
		tabs[name] = { button = made, stroke = stroke }
	end

	local function ask(amount: number)
		if not waiting then
			waiting = true
			refresh()
			options.move(kind, amount)
		end
	end
	local function available(): number
		return if kind == "withdraw" then state.bank else state.wallet
	end

	-- Os valores prontos, em duas linhas de dois.
	local quick: { { button: TextButton, amount: number } } = {}
	for index = 1, #Rules.QUICK + 1 do
		local amount = Rules.QUICK[index] or 0
		local column, row = (index - 1) % 2, (index - 1) // 2
		local made = button(`Valor{amount}`, {
			Position = UDim2.new(column * 0.5, column * 5, 0, 192 + row * 58),
			Size = UDim2.new(0.5, -5, 0, 48),
			TextSize = 18,
		}, function()
			ask(amount)
		end)
		quick[index] = { button = made, amount = amount }
	end

	field = piece("TextBox", {
		Name = "Valor",
		AutoLocalize = false,
		ClearTextOnFocus = false,
		FontFace = Style.FontBold,
		PlaceholderColor3 = SOFT,
		Position = UDim2.fromOffset(0, 316),
		Size = UDim2.new(1, -150, 0, 48),
		Text = "",
		TextColor3 = WHITE,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, main)
	make("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 12) }, field)
	local confirm = button("Confirmar", {
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = WHITE,
		Position = UDim2.new(1, 0, 0, 316),
		Size = UDim2.fromOffset(140, 48),
		TextColor3 = DARK,
	}, function()
		local amount = Rules.typed(field.Text)
		if amount > 0 then
			ask(amount)
		end
	end)
	-- Só algarismos, já com $ e separador.
	field:GetPropertyChangedSignal("Text"):Connect(function()
		local amount = Rules.typed(field.Text)
		local shown = if amount > 0 then options.money(amount) else ""
		if field.Text ~= shown then
			field.Text = shown
			field.CursorPosition = #shown + 1
		end
		refresh()
	end)
	field.FocusLost:Connect(function(enter: boolean)
		if enter and gui.Enabled and Rules.typed(field.Text) > 0 and Rules.typed(field.Text) <= available() then
			ask(Rules.typed(field.Text))
		end
	end)
	local message = label({
		Name = "Aviso",
		Position = UDim2.fromOffset(2, 372),
		Size = UDim2.new(1, -4, 0, 22),
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, main)

	-- Extrato -------------------------------------------------------------------------------
	local side: Frame = piece("Frame", { Name = "Extrato" }, panel)
	local sideTitle = label({
		Name = "Titulo",
		FontFace = Style.FontBold,
		Position = UDim2.fromOffset(16, 12),
		Size = UDim2.new(1, -32, 0, 20),
		TextSize = 15,
	}, side)
	local list: ScrollingFrame = make("ScrollingFrame", {
		Name = "Linhas",
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		Position = UDim2.fromOffset(16, 40),
		ScrollBarImageColor3 = SOFT,
		ScrollBarThickness = 3,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Selectable = false,
		Size = UDim2.new(1, -22, 1, -48),
	}, side)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, list)

	local function drawHistory()
		for _, child in list:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		for index, entry in state.history do
			local row: Frame = make("Frame", {
				Name = `Linha{index}`,
				BackgroundTransparency = 1,
				LayoutOrder = index,
				Size = UDim2.new(1, -10, 0, 44),
			}, list)
			label({
				Name = "Motivo",
				Position = UDim2.fromOffset(0, 5),
				Size = UDim2.new(1, -104, 0, 18),
				Text = options.text(entry.key, entry.args),
				TextTruncate = Enum.TextTruncate.AtEnd,
			}, row)
			label({
				Name = "Quando",
				Position = UDim2.fromOffset(0, 23),
				Size = UDim2.new(1, -104, 0, 15),
				Text = options.date(entry.at),
				TextColor3 = SOFT,
				TextSize = 12,
			}, row)
			label({
				Name = "Valor",
				AnchorPoint = Vector2.new(1, 0),
				FontFace = Style.FontBold,
				Position = UDim2.fromScale(1, 0),
				Size = UDim2.new(0, 100, 1, 0),
				Text = (if entry.n > 0 and not entry.move then "+" else "") .. options.money(entry.n),
				TextColor3 = if entry.move then WHITE elseif entry.n > 0 then MONEY else BAD,
				TextXAlignment = Enum.TextXAlignment.Right,
			}, row)
		end
	end

	refresh = function()
		bankName.Text, walletName.Text = options.text("eco.atm.bank"), options.text("eco.atm.wallet")
		bank.Text, wallet.Text = options.money(state.bank), options.money(state.wallet)
		sideTitle.Text = options.text("eco.atm.history")
		field.PlaceholderText = options.text("eco.atm.other")
		confirm.Text = options.text(`eco.atm.{kind}`)
		for name, tab in tabs do
			local on = name == kind
			tab.button.Text = options.text(`eco.atm.{name}`)
			tab.button.TextTransparency = if on then 0 else 0.45
			tab.button.BackgroundTransparency = if on then 0.2 else 0.7
			tab.stroke.Transparency = if on then 0.25 else 0.85
		end
		local have = available()
		local function enable(target: TextButton, on: boolean)
			target.Active, target.AutoButtonColor, target.Interactable = on, on, on
		end
		for _, one in quick do
			local on = not waiting and have > 0 and one.amount <= have
			one.button.Text = if one.amount == 0 then options.text("eco.atm.all") else options.money(one.amount)
			one.button.TextTransparency = if on then 0 else 0.7
			enable(one.button, on)
		end
		local typed = Rules.typed(field.Text)
		local on = not waiting and typed > 0 and typed <= have
		confirm.BackgroundTransparency = if on then 0 else 0.75
		confirm.TextTransparency = if on then 0 else 0.4
		enable(confirm, on)
		field.TextColor3 = if typed > have then BAD else WHITE
	end

	local function layout()
		local screen = gui.AbsoluteSize
		if screen.X < 1 or screen.Y < 1 then
			return
		end
		local tall = screen.Y > screen.X
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		-- No celular deitado o título divide a linha com os botões do Roblox, que são mais altos.
		local beside = touch and not tall
		local top = if beside then HEAD + 10 + GAP else HEAD + GAP
		head.Size = UDim2.new(1, 0, 0, top - GAP)
		head.BackgroundTransparency = if beside then 1 else 0
		main.Position = UDim2.fromOffset(0, top)
		local width = if tall then MAIN else MAIN + GAP + SIDE
		local height = top + BODY + (if tall then TALL_SIDE else 0)
		side.Position = if tall then UDim2.fromOffset(0, top + BODY) else UDim2.fromOffset(MAIN + GAP, top)
		side.Size = if tall then UDim2.fromOffset(MAIN, TALL_SIDE) else UDim2.fromOffset(SIDE, 364)
		panel.Size = UDim2.fromOffset(width, height)
		scale.Scale = if touch
			then math.min((screen.X - 16) / width, (screen.Y - 14) / height)
			else math.min(screen.X * 0.85 / width, (screen.Y - 120) / height, 1.35)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)

	function self.render(nextState: Rules.Money)
		state = nextState
		refresh()
		drawHistory()
	end

	-- A resposta do servidor.
	function self.answer(ok: boolean, text: string)
		waiting = false
		message.Text = text
		message.TextColor3 = if ok then MONEY else BAD
		if ok then
			field.Text = ""
		end
		refresh()
	end

	function self.open(heading: string)
		title.Text = heading
		kind, waiting = "withdraw", false
		field.Text, message.Text = "", ""
		list.CanvasPosition = Vector2.zero
		gui.Enabled = true
		backdrop.show()
		layout()
		refresh()
		drawHistory()
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = tabs.withdraw.button
		end
	end

	function self.close()
		field:ReleaseFocus()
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
