--!strict
-- A tela do caixa eletrônico e do atendente do banco: a frente de uma máquina roxa, com a placa
-- dourada, o visor do saldo, as teclas de metal e o extrato impresso (à direita; embaixo, na
-- tela em pé). As cores ficam em Style.Atm.
--
-- Só desenha e avisa o que o jogador pediu (options.move); quem mexe no dinheiro é o servidor.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Backdrop = require(ReplicatedStorage.Shared.Backdrop)
local Rules = require(ReplicatedStorage.Modules.Eco.Rules)
local Style = require(ReplicatedStorage.Shared.Style)
local Topbar = require(ReplicatedStorage.Shared.Topbar)

local Window = {}

local WHITE = Color3.new(1, 1, 1)
local C = Style.Atm

local MAIN, SIDE = 432, 330 -- largura da coluna do dinheiro e do extrato
local WIDE = 873 -- as duas juntas, no máximo, no celular deitado
local GAP = 14
local PAD = 30 -- borda da máquina no PC
local HEAD = 57 -- placa do título
local BODY = 372 -- altura das colunas
local TOPBAR = 60 -- a faixa dos botões do Roblox no celular
local BUTTONS = 12 -- folga depois dos botões do jogo, ao lado deles
local BLEED = 2000 -- no celular, a máquina passa das bordas da tela
local ROW = 42 -- uma linha do extrato
local TOOTH = 16 -- dente do papel rasgado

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
		TextColor3 = C.ink,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for key, value in props do
		base[key] = value
	end
	return make("TextLabel", base, parent)
end

-- Maiúsculas também nas letras com acento (string.upper só muda de A a Z).
local function upper(text: string): string
	local accents = string.gsub(text, "\195([\160-\182\184-\190])", function(letter: string)
		return "\195" .. string.char(string.byte(letter) - 32)
	end)
	return string.upper(accents)
end

-- Uma faixa lisa, sem borda.
local function box(name: string, color: Color3, position: UDim2, size: UDim2, parent: Instance): Frame
	return make("Frame", {
		Name = name,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Position = position,
		Size = size,
	}, parent)
end

local function gradient(parent: Instance, from: Color3, to: Color3, rotation: number): UIGradient
	return make("UIGradient", { Color = ColorSequence.new(from, to), Rotation = rotation }, parent)
end

type Key = { button: TextButton, text: (text: string) -> (), look: (colors: { Color3 }) -> () }

-- Uma tecla da máquina: base, borda e tampa, que desce quando é apertada.
local function key(name: string, props: { [string]: any }, parent: Instance, run: () -> ()): Key
	local base: { [string]: any } = {
		Name = name,
		AutoButtonColor = false,
		AutoLocalize = false,
		BorderSizePixel = 0,
		Text = "",
	}
	for index, value in props do
		base[index] = value
	end
	local button: TextButton = make("TextButton", base, parent)
	local lip = box("Borda", WHITE, UDim2.new(), UDim2.new(1, 0, 1, -3), button)
	local cap = box("Tampa", WHITE, UDim2.new(), UDim2.new(1, 0, 1, -8), button)
	local shade = gradient(cap, WHITE, WHITE, 90)
	local text = label({
		Name = "Texto",
		FontFace = Style.FontBold,
		Size = UDim2.fromScale(1, 1),
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, cap)
	button:GetPropertyChangedSignal("GuiState"):Connect(function()
		local now = button.GuiState
		cap.Position = UDim2.fromOffset(0, if now == Enum.GuiState.Press then 4 else 0)
		cap.BackgroundColor3 = if now == Enum.GuiState.Hover then Color3.fromRGB(236, 232, 244) else WHITE
	end)
	button.Activated:Connect(run)
	return {
		button = button,
		text = function(value: string)
			text.Text = value
		end,
		look = function(colors: { Color3 })
			shade.Color = ColorSequence.new(colors[1], colors[2])
			lip.BackgroundColor3, button.BackgroundColor3, text.TextColor3 = colors[3], colors[4], colors[5]
		end,
	}
end

function Window.new(options: Options)
	local self = {}
	local state: Rules.Money = { bank = 0, wallet = 0, history = {} }
	local kind = "withdraw"
	local waiting = false
	local backdrop = Backdrop.new(options.parent, "VoxelCaixaFundo")

	local gui: ScreenGui = make("ScreenGui", {
		Name = "VoxelCaixa",
		ClipToDeviceSafeArea = false, -- no celular, o corpo da máquina vai até a borda
		DisplayOrder = 20,
		Enabled = false,
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, options.parent)
	-- Tudo é medido a partir do canto do visor; o corpo e a placa ficam em volta.
	local panel: Frame = make("Frame", { Name = "Janela", BackgroundTransparency = 1 }, gui)
	local scale: UIScale = make("UIScale", {}, panel)
	local body = box("Corpo", WHITE, UDim2.new(), UDim2.new(), panel)
	body.Active = true
	body.ZIndex = 0
	make("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, C.bodyEdge),
			ColorSequenceKeypoint.new(0.07, C.body),
			ColorSequenceKeypoint.new(0.93, C.body),
			ColorSequenceKeypoint.new(1, C.bodyEdge),
		}),
	}, body)

	-- Placa do título -------------------------------------------------------------------------
	local head = box("Topo", C.bodyDark, UDim2.new(), UDim2.new(), panel)
	local plate = box("Placa", WHITE, UDim2.new(), UDim2.new(1, 0, 1, -5), head)
	gradient(plate, C.gold, C.goldDark, 90)
	box("Brilho", C.goldLight, UDim2.new(), UDim2.new(1, 0, 0, 2), plate)
	box("Borda", C.goldEdge, UDim2.new(0, 0, 1, -4), UDim2.new(1, 0, 0, 4), plate)
	local title = label({
		Name = "Titulo",
		FontFace = Style.FontBlack,
		Position = UDim2.fromOffset(70, 0),
		Size = UDim2.new(1, -140, 1, -2),
		TextColor3 = C.title,
		TextScaled = true,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, plate)
	make("UITextSizeConstraint", { MaxTextSize = 30 }, title)
	local close: TextButton = make("TextButton", {
		Name = "Fechar",
		AnchorPoint = Vector2.new(1, 0),
		AutoLocalize = false,
		BackgroundColor3 = C.close,
		BorderSizePixel = 0,
		FontFace = Style.FontBlack,
		Modal = true, -- solta o mouse em primeira pessoa
		Position = UDim2.new(1, -7, 0, 6),
		Size = UDim2.new(0, 50, 1, -14),
		Text = "X",
		TextColor3 = WHITE,
		TextSize = 20,
	}, plate)
	box("Borda", C.closeEdge, UDim2.new(0, 0, 1, -4), UDim2.new(1, 0, 0, 4), close)
	close.Activated:Connect(options.onClose)

	-- Visor do saldo --------------------------------------------------------------------------
	local main: Frame = make("Frame", { Name = "Dinheiro", BackgroundTransparency = 1 }, panel)
	local bezel = box("Saldo", C.bezel, UDim2.new(), UDim2.new(1, 0, 0, 122), main)
	box("Sombra", C.bezelDark, UDim2.new(), UDim2.new(1, 0, 0, 6), bezel)
	box("Luz", C.bodyLight, UDim2.fromScale(0, 1), UDim2.new(1, 0, 0, 4), bezel)
	local glass = box("Vidro", WHITE, UDim2.fromOffset(8, 8), UDim2.new(1, -16, 1, -16), bezel)
	gradient(glass, C.screen, C.screenDark, 20)
	local shine = box("Reflexo", WHITE, UDim2.new(), UDim2.fromScale(1, 1), glass)
	make("UIGradient", {
		Rotation = 25,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.91),
			NumberSequenceKeypoint.new(0.25, 0.91),
			NumberSequenceKeypoint.new(0.252, 1),
			NumberSequenceKeypoint.new(0.32, 1),
			NumberSequenceKeypoint.new(0.322, 0.95),
			NumberSequenceKeypoint.new(0.39, 0.95),
			NumberSequenceKeypoint.new(0.392, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, shine)
	local bankName = label({
		Name = "NomeDoBanco",
		Position = UDim2.fromOffset(14, 9),
		Size = UDim2.new(0.5, -14, 0, 18),
		TextColor3 = C.screenText,
	}, glass)
	local bank = label({
		Name = "Banco",
		FontFace = Style.FontBlack,
		Position = UDim2.fromOffset(14, 27),
		TextColor3 = WHITE,
		TextScaled = true,
	}, glass)
	make("UITextSizeConstraint", { MaxTextSize = 42 }, bank)
	-- A resposta da máquina aparece no próprio visor, ao lado do saldo.
	local message = label({
		Name = "Aviso",
		AnchorPoint = Vector2.new(1, 0),
		FontFace = Style.FontBold,
		Position = UDim2.new(1, -14, 0, 9),
		Size = UDim2.new(0.5, -14, 0, 57),
		TextScaled = true,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Bottom,
	}, glass)
	make("UITextSizeConstraint", { MaxTextSize = 16 }, message)
	local function say(text: string, ok: boolean)
		message.Text = text
		message.TextColor3 = if ok then C.screenGood else C.screenBad
		bank.Size = if text == "" then UDim2.new(1, -28, 0, 42) else UDim2.new(0.5, -20, 0, 42)
	end
	box("Linha", WHITE, UDim2.fromOffset(14, 73), UDim2.new(1, -28, 0, 1), glass).BackgroundTransparency = 0.75
	local walletName = label({
		Name = "NomeDaCarteira",
		Position = UDim2.fromOffset(14, 79),
		Size = UDim2.new(0.5, -14, 0, 20),
		TextColor3 = C.screenText,
	}, glass)
	local wallet = label({
		Name = "Carteira",
		FontFace = Style.FontBold,
		Position = UDim2.new(0.5, 0, 0, 79),
		Size = UDim2.new(0.5, -14, 0, 20),
		TextColor3 = WHITE,
		TextSize = 17,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, glass)

	-- Teclas ----------------------------------------------------------------------------------
	local steel = box("Teclas", WHITE, UDim2.fromOffset(0, 130), UDim2.new(1, 0, 0, 242), main)
	gradient(steel, C.steel, C.steelDark, 90)
	box("Brilho", C.steelLight, UDim2.new(), UDim2.new(1, 0, 0, 4), steel)
	box("Sombra", C.bodyDark, UDim2.fromScale(0, 1), UDim2.new(1, 0, 0, 5), steel)
	-- Posição e tamanho numa grade de duas colunas.
	local function half(column: number, y: number): { [string]: any }
		return {
			Position = UDim2.new(column * 0.5, if column == 0 then 10 else 5, 0, y),
			Size = UDim2.new(0.5, -15, 0, 49),
		}
	end

	local tabs: { [string]: Key } = {}
	local refresh: () -> ()
	for index, name in { "withdraw", "deposit" } do
		tabs[name] = key(name, half(index - 1, 10), steel, function()
			kind = name
			say("", true)
			refresh()
		end)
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
	local quick: { { key: Key, amount: number } } = {}
	for index = 1, #Rules.QUICK + 1 do
		local amount = Rules.QUICK[index] or 0
		local made = key(`Valor{amount}`, half((index - 1) % 2, 67 + (index - 1) // 2 * 57), steel, function()
			ask(amount)
		end)
		quick[index] = { key = made, amount = amount }
	end

	local slot = box("Campo", C.input, UDim2.fromOffset(10, 184), UDim2.new(1, -170, 0, 46), steel)
	box("Sombra", C.inputDark, UDim2.new(), UDim2.new(1, 0, 0, 4), slot)
	box("Luz", C.steelLight, UDim2.fromScale(0, 1), UDim2.new(1, 0, 0, 2), slot)
	local field: TextBox = make("TextBox", {
		Name = "Valor",
		AutoLocalize = false,
		BackgroundTransparency = 1,
		ClearTextOnFocus = false,
		FontFace = Style.FontBold,
		PlaceholderColor3 = C.inputText,
		Position = UDim2.fromOffset(16, 2),
		Size = UDim2.new(1, -28, 1, -2),
		Text = "",
		TextSize = 19,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, slot)
	local confirm = key(
		"Confirmar",
		{
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 184),
			Size = UDim2.fromOffset(140, 49),
		},
		steel,
		function()
			local amount = Rules.typed(field.Text)
			if amount > 0 then
				ask(amount)
			end
		end
	)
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

	-- Extrato impresso ------------------------------------------------------------------------
	local side: Frame = make("Frame", { Name = "Extrato", BackgroundTransparency = 1 }, panel)
	local mouth = box("Fenda", C.slot, UDim2.new(), UDim2.new(1, 0, 0, 17), side)
	box("Sombra", Color3.new(), UDim2.new(), UDim2.new(1, 0, 0, 4), mouth)
	box("Luz", C.bodyLight, UDim2.fromScale(0, 1), UDim2.new(1, 0, 0, 3), mouth)
	local paper = box("Papel", C.paper, UDim2.fromOffset(10, 9), UDim2.new(1, -20, 1, -17), side)
	local fold = box("Sombra", WHITE, UDim2.new(), UDim2.new(1, 0, 0, 24), paper)
	gradient(fold, C.paperShade, C.paper, 90)
	local teeth: Frame = make("Frame", {
		Name = "Dentes",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0),
		ZIndex = 0,
	}, paper)
	local sideTitle = label({
		Name = "Titulo",
		FontFace = Style.FontBlack,
		Position = UDim2.fromOffset(18, 16),
		Size = UDim2.new(1, -36, 0, 22),
		TextSize = 17,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, paper)
	local dashes: Frame = make("Frame", {
		Name = "Tracejado",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Position = UDim2.fromOffset(18, 45),
		Size = UDim2.new(1, -36, 0, 2),
	}, paper)
	-- O papel rasgado embaixo e o tracejado do título, conforme a largura.
	local printed = 0
	local function cut(width: number)
		if width == printed then
			return
		end
		printed = width
		teeth:ClearAllChildren()
		dashes:ClearAllChildren()
		local count = math.round(width / TOOTH)
		local size = width / count / math.sqrt(2)
		for index = 1, count do
			local tooth =
				box("Dente", C.paper, UDim2.fromScale((index - 0.5) / count, 0), UDim2.fromOffset(size, size), teeth)
			tooth.AnchorPoint = Vector2.new(0.5, 0.5)
			tooth.Rotation = 45
		end
		for x = 0, width, 10 do
			box("Traco", C.paperLine, UDim2.fromOffset(x, 0), UDim2.fromOffset(6, 2), dashes)
		end
	end
	local list: ScrollingFrame = make("ScrollingFrame", {
		Name = "Linhas",
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		Position = UDim2.fromOffset(18, 50),
		ScrollBarImageColor3 = C.inkSoft,
		ScrollBarThickness = 3,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Selectable = false,
	}, paper)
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
				Size = UDim2.new(1, -10, 0, ROW),
			}, list)
			-- O motivo usa o espaço que o valor deixa: cabe o nome de quem pagou ou recebeu.
			local amount = (if entry.n > 0 and not entry.move then "+" else "") .. options.money(entry.n)
			label({
				Name = "Motivo",
				Position = UDim2.fromOffset(0, 4),
				Size = UDim2.new(1, -12 - 10 * #amount, 0, 18),
				Text = options.text(entry.key, entry.args),
				TextTruncate = Enum.TextTruncate.AtEnd,
			}, row)
			label({
				Name = "Quando",
				Position = UDim2.fromOffset(0, 22),
				Size = UDim2.new(1, -104, 0, 15),
				Text = options.date(entry.at),
				TextColor3 = C.inkSoft,
				TextSize = 12,
			}, row)
			label({
				Name = "Valor",
				AnchorPoint = Vector2.new(1, 0),
				FontFace = Style.FontBold,
				Position = UDim2.fromScale(1, 0),
				Size = UDim2.new(0, 100, 1, 0),
				Text = amount,
				TextColor3 = if entry.move then C.ink elseif entry.n > 0 then C.inkGood else C.inkBad,
				TextSize = 16,
				TextXAlignment = Enum.TextXAlignment.Right,
			}, row)
		end
	end

	refresh = function()
		bankName.Text, walletName.Text = options.text("eco.atm.bank"), options.text("eco.atm.wallet")
		bank.Text, wallet.Text = options.money(state.bank), options.money(state.wallet)
		sideTitle.Text = options.text("eco.atm.history")
		field.PlaceholderText = options.text("eco.atm.other")
		for name, tab in tabs do
			tab.text(options.text(`eco.atm.{name}`))
			tab.look(if name == kind then C.keyOn else C.key)
		end
		local have = available()
		local function enable(target: TextButton, on: boolean)
			target.Active, target.Interactable = on, on
		end
		for _, one in quick do
			local on = have > 0 and one.amount <= have
			one.key.text(if one.amount == 0 then options.text("eco.atm.all") else options.money(one.amount))
			one.key.look(if on then C.key else C.keyOff)
			enable(one.key.button, on and not waiting)
		end
		local typed = Rules.typed(field.Text)
		local on = typed > 0 and typed <= have
		confirm.text(options.text(`eco.atm.{kind}`))
		confirm.look(if on then C.keyOk else C.keyOkOff)
		enable(confirm.button, on and not waiting)
		field.TextColor3 = if typed > have then C.screenBad else WHITE
	end

	-- Três formatos: no PC, a máquina inteira no meio da tela; no celular deitado, a placa
	-- divide a linha com os botões do Roblox; na tela em pé, o extrato fica embaixo.
	local function layout()
		local screen = gui.AbsoluteSize
		if screen.X < 1 or screen.Y < 1 then
			return
		end
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		local tall = screen.Y > screen.X
		local beside = touch and not tall and screen.Y < 600
		local size: number, x: number, y: number
		local column, strip, sideY, sideHeight = MAIN, SIDE, 0, BODY
		if tall then
			size = math.min((screen.X - 20) / MAIN, (screen.Y - TOPBAR) / (HEAD + GAP + BODY + GAP + 230), 1.35)
			strip = MAIN
			sideY = BODY + GAP + 6
			sideHeight = math.min((screen.Y - TOPBAR - 8) / size - HEAD - GAP - sideY, BODY)
			x, y = (screen.X - MAIN * size) / 2, TOPBAR + (HEAD + GAP) * size
			head.Position, head.Size = UDim2.fromOffset(0, -HEAD - GAP), UDim2.new(1, 0, 0, HEAD)
		elseif beside then
			size = math.min((screen.Y - TOPBAR - 14) / BODY, (screen.X - 48) / (MAIN + GAP + SIDE))
			local width = math.min((screen.X - 48) / size, WIDE)
			column = math.round((width - GAP) * MAIN / (MAIN + SIDE))
			strip = math.round(width - GAP - column)
			x, y = (screen.X - width * size) / 2, TOPBAR + 4
			-- A placa começa depois dos botões do Roblox e dos do jogo.
			local free = GuiService.TopbarInset.Min.X - gui.AbsolutePosition.X + Topbar.width() + BUTTONS
			local left = math.max((free - x) / size, 0)
			head.Position = UDim2.fromOffset(left, -(TOPBAR - 6) / size)
			head.Size = UDim2.new(1, -left, 0, 46 / size)
		else
			local width, height = MAIN + GAP + SIDE + PAD * 2, HEAD + 27 + BODY + PAD * 2 - 6
			size = math.min(screen.X * 0.85 / width, (screen.Y - 120) / height, 1.35)
			x = (screen.X - width * size) / 2 + PAD * size
			y = (screen.Y - height * size) / 2 + (HEAD + 51) * size
			head.Position, head.Size = UDim2.fromOffset(0, -HEAD - 27), UDim2.new(1, 0, 0, HEAD)
		end
		local width = if tall then MAIN else column + GAP + strip
		scale.Scale = size
		panel.Position, panel.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(width, BODY)
		main.Size = UDim2.fromOffset(column, BODY)
		side.Position = UDim2.fromOffset(if tall then 0 else column + GAP, sideY)
		side.Size = UDim2.fromOffset(strip, sideHeight)
		cut(strip - 20)
		-- Só linhas inteiras: o papel não corta uma movimentação no meio.
		local rows = math.max((sideHeight - 17 - 50) // ROW, 1)
		list.Size = UDim2.new(1, -26, 0, rows * ROW)
		if tall then
			side.Size = UDim2.fromOffset(strip, rows * ROW + 50 + 17 + 8)
		end
		if tall or beside then
			local edge = if tall then x / size + 60 else PAD
			body.Position = UDim2.fromOffset(-edge, -BLEED / 2)
			body.Size = UDim2.new(1, edge * 2, 0, BLEED)
		else
			body.Position = UDim2.fromOffset(-PAD, -HEAD - 51)
			body.Size = UDim2.new(1, PAD * 2, 0, HEAD + 51 + BODY + PAD)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(layout)
	Topbar.changed:Connect(layout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)

	function self.render(nextState: Rules.Money)
		state = nextState
		refresh()
		drawHistory()
	end

	-- A resposta do servidor.
	function self.answer(ok: boolean, text: string)
		waiting = false
		say(text, ok)
		if ok then
			field.Text = ""
		end
		refresh()
	end

	function self.open(heading: string)
		title.Text = upper(heading)
		kind, waiting = "withdraw", false
		field.Text = ""
		say("", true)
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
