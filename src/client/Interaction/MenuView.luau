--!strict
-- O menu padrão do jogo (VOX-113): painel escuro de cantos arredondados, com título e uma
-- lista de opções (ícone, nome, detalhe, preço e botão). Tela deitada: fica à direita, para
-- não tapar o atendente. Tela em pé (celular): sobe de baixo. No toque, tudo maior.
-- Também mostra os avisos curtos no alto da tela.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Interaction = require(ReplicatedStorage.Shared.Core.Interaction)
local Style = require(ReplicatedStorage.Shared.Style)

local MenuView = {}

local NOTICE_SECONDS = 3.5
local MAX_WIDTH = 440
local MONEY_SPACE = 190 -- em cima e embaixo do menu: o dinheiro da HUD continua à vista
local SHORT_SCREEN = 420 -- altura (em pixels) abaixo da qual o menu fica compacto

export type Options = {
	parent: Instance,
	text: (key: string, args: { [string]: any }?) -> string,
	money: (amount: number) -> string,
	onChoose: (optionId: string) -> (),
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

local function pad(parent: Instance, x: number, y: number)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, x),
		PaddingRight = UDim.new(0, x),
		PaddingTop = UDim.new(0, y),
		PaddingBottom = UDim.new(0, y),
	}, parent)
end

function MenuView.new(options: Options)
	local text, money = options.text, options.money
	local gui = make("ScreenGui", {
		Name = "VoxelMenu",
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		DisplayOrder = 30,
	}, options.parent)
	local panel: Frame? = nil
	local current: Interaction.Menu? = nil
	local accent = Style.Colors.primary
	local waiting = false
	local scrolled = 0 -- mantém a rolagem quando o menu é redesenhado
	local self = {}

	local function touch(): boolean
		return UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end

	local function textLabel(parent: Instance, props: { [string]: any }): TextLabel
		local base: { [string]: any } = {
			BackgroundTransparency = 1,
			FontFace = Style.Font,
			TextColor3 = Style.Colors.text,
			TextSize = Style.TextSize.body,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromScale(1, 0),
		}
		for key, value in props do
			base[key] = value
		end
		return make("TextLabel", base, parent)
	end

	-- Uma coluna de textos, um embaixo do outro, da altura que precisar.
	local function column(parent: Instance, x: number, right: number): Frame
		local frame = make("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, x, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			Size = UDim2.new(1, -x - right, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		}, parent)
		make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, frame)
		return frame
	end

	local function iconTile(parent: Instance, icon: string, size: number): Frame
		local tile = make("Frame", {
			BackgroundColor3 = Style.Colors.input,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromOffset(size, size),
		}, parent)
		Style.corner(tile, Style.CornerSmall)
		make("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Text = icon,
			TextSize = math.floor(size * 0.55),
			FontFace = Style.Font,
			TextColor3 = Style.Colors.text,
		}, tile)
		return tile
	end

	-- Celular deitado: a tela é baixinha, então tudo um pouco mais junto.
	local function short(): boolean
		return gui.AbsoluteSize.Y < SHORT_SCREEN
	end

	local function optionRow(parent: Instance, option: Interaction.Option, index: number): TextButton
		local big = touch()
		local tile = if short() then 40 elseif big then 48 else 42
		local buttonWidth = if big then 116 else 104
		local enabled = option.enabled ~= false
		local row = make("Frame", {
			Name = option.id,
			LayoutOrder = index,
			BackgroundColor3 = Style.Colors.card,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		}, parent)
		Style.corner(row, Style.CornerSmall)
		local gap = if short() then 6 else 8
		pad(row, 10, gap)
		make("UISizeConstraint", { MinSize = Vector2.new(0, tile + gap * 2) }, row)

		local x = 0
		if option.icon and option.icon ~= "" then
			iconTile(row, option.icon, tile)
			x = tile + 10
		end
		local info = column(row, x, buttonWidth + 10)
		local muted = if enabled then Style.Colors.text else Style.Colors.muted
		textLabel(info, {
			LayoutOrder = 1,
			FontFace = Style.FontBold,
			Text = option.name,
			TextSize = if big then 18 else 17,
			TextColor3 = muted,
		})
		if option.detail and option.detail ~= "" then
			textLabel(info, { LayoutOrder = 2, Text = option.detail, TextSize = 14, TextColor3 = Style.Colors.muted })
		end
		if option.price then
			textLabel(info, {
				LayoutOrder = 3,
				FontFace = Style.FontBold,
				Text = money(option.price),
				TextSize = if big then 18 else 16,
				TextColor3 = if enabled then Style.Colors.money else Style.Colors.muted,
			})
		end

		local caption = option.button
			or text(
				if not enabled
					then "core.interact.unavailable"
					elseif option.price then "core.interact.buy"
					else "core.interact.choose"
			)
		local button = make("TextButton", {
			Name = "Botao",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(1, 0.5),
			Size = UDim2.fromOffset(buttonWidth, if big then math.min(48, tile + 4) else 38),
			BackgroundColor3 = if enabled then Style.Colors.ok else Style.Colors.off,
			AutoButtonColor = enabled,
			Active = enabled,
			Selectable = enabled,
			FontFace = Style.FontBold,
			Text = caption,
			TextSize = 16,
			TextColor3 = if enabled then Style.Colors.outline else Style.Colors.muted,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, row)
		Style.corner(button, Style.CornerSmall)
		if enabled then
			button.Activated:Connect(function()
				if not waiting then
					waiting = true
					button.BackgroundTransparency = 0.5
					options.onChoose(option.id)
				end
			end)
		end
		return button
	end

	local function render(animate: boolean)
		if panel then
			panel:Destroy()
			panel = nil
		end
		local menu = current
		if menu == nil then
			return
		end
		waiting = false
		local screen = gui.AbsoluteSize
		local portrait = screen.Y > screen.X
		local width = if portrait then screen.X - 16 else math.min(MAX_WIDTH, screen.X * 0.6)
		local compact = short()
		local maxHeight = if portrait
			then screen.Y * 0.6
			else math.min(620, screen.Y - (if compact then 10 else MONEY_SPACE))
		local big = touch()

		local frame: Frame = make("Frame", {
			Name = "Painel",
			BackgroundColor3 = Style.Colors.window,
			AnchorPoint = if portrait then Vector2.new(0.5, 1) else Vector2.new(1, 0.5),
			Position = if portrait then UDim2.new(0.5, 0, 1, -8) else UDim2.new(1, -16, 0.5, 0),
			Size = UDim2.fromOffset(width, 0),
			Active = true, -- o toque não passa para a câmera
			ClipsDescendants = true,
		}, gui)
		Style.corner(frame)
		Style.stroke(frame)

		-- Cabeçalho
		local closeSize = if big then 44 else 34
		local header = make("Frame", {
			Name = "Cabecalho",
			BackgroundColor3 = Style.Colors.header,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
		}, frame)
		Style.corner(header)
		local headerGap = if compact then 6 else 12
		pad(header, 14, headerGap)
		make("UISizeConstraint", { MinSize = Vector2.new(0, closeSize + headerGap * 2) }, header)
		local x = 0
		if menu.icon and menu.icon ~= "" then
			local tile = iconTile(header, menu.icon, if compact then 38 else 44)
			Style.stroke(tile, accent)
			x = 56
		end
		local heading = column(header, x, closeSize + 8)
		textLabel(
			heading,
			{ LayoutOrder = 1, FontFace = Style.FontBold, Text = menu.title, TextSize = Style.TextSize.heading }
		)
		if menu.text and menu.text ~= "" then
			textLabel(heading, { LayoutOrder = 2, Text = menu.text, TextSize = 15, TextColor3 = Style.Colors.muted })
		end
		local close = make("TextButton", {
			Name = "Fechar",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(1, 0.5),
			Size = UDim2.fromOffset(closeSize, closeSize),
			BackgroundColor3 = Style.Colors.card,
			FontFace = Style.FontBold,
			Text = "X",
			TextSize = 18,
			TextColor3 = Style.Colors.text,
		}, header)
		Style.corner(close, Style.CornerSmall)
		close.Activated:Connect(options.onClose)

		-- Opções
		local list: ScrollingFrame = make("ScrollingFrame", {
			Name = "Opcoes",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 5,
			ScrollBarImageColor3 = Style.Colors.muted,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollingDirection = Enum.ScrollingDirection.Y,
		}, frame)
		local listGap = if compact then 8 else 12
		pad(list, 12, listGap)
		local layout: UIListLayout = make(
			"UIListLayout",
			{ SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, if compact then 6 else 8) },
			list
		)
		local first: TextButton? = nil
		for index, option in menu.options do
			local button = optionRow(list, option, index)
			if first == nil and option.enabled ~= false then
				first = button
			end
		end
		if #menu.options == 0 then
			textLabel(list, { Text = text("core.interact.empty"), TextColor3 = Style.Colors.muted })
		end

		-- A altura acompanha o conteúdo até o limite da tela; dali em diante, rola.
		local function fit()
			local top = header.AbsoluteSize.Y
			local wanted = layout.AbsoluteContentSize.Y + listGap * 2
			local height = math.min(maxHeight - top, wanted)
			list.Position = UDim2.fromOffset(0, top)
			list.Size = UDim2.new(1, 0, 0, height)
			list.ScrollBarThickness = if wanted > height + 1 then 5 else 0
			frame.Size = UDim2.fromOffset(width, top + height)
		end
		header:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit)
		fit()
		list.CanvasPosition = Vector2.new(0, scrolled)
		list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			scrolled = list.CanvasPosition.Y
		end)
		panel = frame

		if animate then
			local target = frame.Position
			frame.Position = target + (if portrait then UDim2.fromOffset(0, 40) else UDim2.fromOffset(40, 0))
			TweenService
				:Create(
					frame,
					TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Position = target }
				)
				:Play()
		end
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = first or close
		end
	end

	function self.show(menu: Interaction.Menu, color: Color3)
		local animate = current == nil
		if animate or (current :: Interaction.Menu).title ~= menu.title then
			scrolled = 0
		end
		current = menu
		accent = color
		render(animate)
	end

	function self.hide()
		if current then
			current = nil
			render(false)
			if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
				GuiService.SelectedObject = nil
			end
		end
	end

	function self.isOpen(): boolean
		return current ~= nil
	end

	-- A resposta não trocou o menu: os botões voltam a funcionar.
	function self.ready()
		if waiting then
			render(false)
		end
	end

	-- Aviso curto no alto da tela. O novo troca o anterior.
	local token = 0
	function self.notice(message: string)
		token += 1
		local mine = token
		local old = gui:FindFirstChild("Aviso")
		if old then
			old:Destroy()
		end
		local box = make("TextLabel", {
			Name = "Aviso",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 12),
			AutomaticSize = Enum.AutomaticSize.XY,
			BackgroundColor3 = Style.Colors.window,
			FontFace = Style.Font,
			Text = message,
			TextSize = 18,
			TextColor3 = Style.Colors.text,
			TextWrapped = true,
			ZIndex = 5,
		}, gui)
		make("UISizeConstraint", { MaxSize = Vector2.new(math.min(460, gui.AbsoluteSize.X * 0.8), 200) }, box)
		pad(box, 16, 10)
		Style.corner(box)
		Style.stroke(box)
		task.delay(NOTICE_SECONDS, function()
			if token == mine then
				box:Destroy()
			end
		end)
	end

	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		render(false)
	end)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		render(false)
	end)

	return self
end

return MenuView
