--!strict
-- A janela do inventário (desenho escolhido pelo dono em 26/12): o jogo escurece e desfoca, e
-- os quadrados ficam soltos na tela. De cima para baixo: VIP, mochila, bolsos e, um pouco
-- separada, a barra de 1 a 9. Linha que o jogador não tem aparece mais escura.
--
--   Mouse em cima (ou o item escolhido no controle) mostra os detalhes do item.
--   Arrastar move a pilha (botão direito: metade). Para fora dos quadrados, larga no chão.
--   Botão direito usa. Shift + clique ou dois toques mandam para a barra, ou da barra para cima.
--   Controle: A pega o item e A de novo põe.
--   Toque: o item escolhido aparece embaixo, com os botões.
--
-- Só desenha e avisa o que o jogador pediu (options.act); quem muda os itens é o init.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Icon = require(script.Parent.Icon)
local Items = require(ReplicatedStorage.Modules.Inventory.Items)
local Rules = require(ReplicatedStorage.Modules.Inventory.Rules)
local Slot = require(ReplicatedStorage.Shared.Slot)
local Style = require(ReplicatedStorage.Shared.Style)

local Window = {}

local WHITE = Style.Colors.text
local SOFT = Style.Colors.muted
local DARK = Style.Colors.outline
local CLOSE = Color3.fromRGB(255, 97, 97)
local BACKDROP = Color3.fromRGB(13, 22, 31)
local BACKDROP_CLEAR = 0.2 -- transparência do fundo escuro
local BLUR = 16
local FADE = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- Medidas de cada formato de tela; tudo cresce junto para caber.
type Sizes = {
	cell: number,
	gap: number,
	split: number, -- espaço a mais antes da barra
	head: number,
	side: number, -- coluna dos nomes (0: os nomes ficam em cima das linhas)
	name: number, -- altura do nome em cima da linha
	foot: number,
	title: number,
	amount: number,
	key: number,
	label: number,
}
local WIDE: Sizes = {
	cell = 78,
	gap = 8,
	split = 14,
	head = 44,
	side = 38,
	name = 0,
	foot = 40,
	title = 20,
	amount = 14,
	key = 12,
	label = 11,
}
local TALL: Sizes = {
	cell = 37,
	gap = 5,
	split = 10,
	head = 40,
	side = 0,
	name = 18,
	foot = 76,
	title = 18,
	amount = 10,
	key = 9,
	label = 11,
}
local ORDER = { Rules.VIP, Rules.BACKPACK, Rules.EXTRA, Rules.BAR }
local DRAG_PIXELS = 7
local DOUBLE_SECONDS = 0.35

export type Options = {
	parent: Instance,
	text: (key: string, args: { [string]: any }?) -> string,
	item: (id: string) -> Items.Item,
	act: (kind: string, from: number, to: number, amount: number) -> (),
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
		TextColor3 = WHITE,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for key, value in props do
		base[key] = value
	end
	return make("TextLabel", base, parent)
end

type Cell = {
	button: TextButton,
	border: (color: Color3, transparency: number) -> (),
	canvas: Frame,
	amount: TextLabel,
	key: TextLabel?, -- a tecla, na barra
	shown: string, -- item desenhado
}

function Window.new(options: Options)
	local self = {}
	local bag: Rules.Bag = { slots = {}, backpack = false, vip = false }
	local readOnly = false
	local picked: number? = nil -- espaço escolhido no toque ou no controle
	local hovered: number? = nil
	local carried: number? = nil -- controle: o que está sendo levado
	local held = 0 -- espaço da barra na mão
	local cells: { [number]: Cell } = {}
	local sizes = WIDE
	local refreshTip: () -> () = function() end

	local function touching(): boolean
		return UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end

	-- O fundo escuro fica embaixo da HUD, para os avisos continuarem legíveis.
	local backGui: ScreenGui = make("ScreenGui", {
		Name = "VoxelInventarioFundo",
		DisplayOrder = 4,
		Enabled = false,
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.None,
	}, options.parent)
	local backdrop: Frame = make("Frame", {
		Name = "Fundo",
		Active = true, -- o clique não passa para o jogo
		BackgroundColor3 = BACKDROP,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, backGui)
	local blur: BlurEffect = make("BlurEffect", { Name = "DesfoqueDoInventario", Enabled = false, Size = 0 }, Lighting)

	local gui: ScreenGui = make("ScreenGui", {
		Name = "VoxelInventario",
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

	local head: Frame = make("Frame", {
		Name = "Topo",
		BackgroundColor3 = DARK,
		BorderSizePixel = 0,
	}, panel)
	Style.corner(head, UDim.new(0, 6))
	make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.45, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, head)
	local title = label({
		Name = "Titulo",
		Position = UDim2.fromOffset(44, 0),
		Size = UDim2.new(1, -88, 1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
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
		TextColor3 = CLOSE,
	}, head)
	close.Activated:Connect(options.onClose)

	local grid: Frame = make("Frame", {
		Name = "Espacos",
		BackgroundTransparency = 1,
	}, panel)

	-- O que está sendo arrastado, em cima de tudo.
	local ghost: Frame = make("Frame", {
		Name = "Arrastando",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 50,
	}, gui)
	local ghostScale: UIScale = make("UIScale", {}, ghost)

	local function drawAmount(parent: Instance): TextLabel
		local amount = label({
			Name = "Quantidade",
			AnchorPoint = Vector2.new(0, 0.5),
			AutomaticSize = Enum.AutomaticSize.XY,
			FontFace = Style.Font,
			Position = Slot.AMOUNT,
			TextSize = sizes.amount,
			ZIndex = 4,
		}, parent)
		return amount
	end

	-- Os detalhes do item, ao lado do quadrado ------------------------------------------------
	local tip: Frame = make("Frame", {
		Name = "Detalhes",
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = Color3.fromRGB(12, 18, 25),
		Visible = false,
		ZIndex = 40,
	}, gui)
	Style.corner(tip, UDim.new(0, 6))
	make("UIStroke", { Color = WHITE, Transparency = 0.75 }, tip)
	make("UIPadding", {
		PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
		PaddingTop = UDim.new(0, 10),
	}, tip)
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, tip)
	local tipScale: UIScale = make("UIScale", {}, tip)
	local function tipLine(order: number, props: { [string]: any }): TextLabel
		local line = label(props, tip)
		line.AutomaticSize = Enum.AutomaticSize.XY
		line.LayoutOrder = order
		line.TextWrapped = true
		make("UISizeConstraint", { MaxSize = Vector2.new(210, 200) }, line)
		return line
	end
	local tipName = tipLine(1, { Name = "Nome", TextSize = 15 })
	local tipInfo =
		tipLine(2, { Name = "Detalhe", FontFace = Style.Font, TextColor3 = Style.Colors.info, TextSize = 12 })
	local tipAmount = tipLine(3, { Name = "Pilha", FontFace = Style.Font, TextColor3 = SOFT, TextSize = 12 })
	local tipIllegal = tipLine(4, { Name = "Ilegal", TextColor3 = CLOSE, TextSize = 12 })

	-- Embaixo: as teclas ou, no toque, o item escolhido com os botões --------------------------
	local foot: Frame = make("Frame", { Name = "Rodape", BackgroundTransparency = 1 }, panel)
	local hints = label({
		Name = "Teclas",
		FontFace = Style.Font,
		RichText = true,
		Size = UDim2.fromScale(1, 1),
		TextColor3 = SOFT,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, foot)
	local chosen: Frame = make("Frame", {
		Name = "Escolhido",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
	}, foot)
	local texts: Frame = make("Frame", { Name = "Textos", BackgroundTransparency = 1 }, chosen)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	}, texts)
	local name = label({ Name = "Nome", AutomaticSize = Enum.AutomaticSize.XY, TextSize = 16 }, texts)
	local info = label({
		Name = "Detalhe",
		AutomaticSize = Enum.AutomaticSize.XY,
		FontFace = Style.Font,
		LayoutOrder = 2,
		TextColor3 = SOFT,
		TextSize = 13,
	}, texts)
	local actions: Frame = make("Frame", { Name = "Acoes", BackgroundTransparency = 1 }, chosen)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, actions)

	local function freeSlot(): number?
		for _, row in { Rules.EXTRA, Rules.BACKPACK, Rules.VIP, Rules.BAR } do
			for slot = (row - 1) * Rules.COLUMNS + 1, row * Rules.COLUMNS do
				if Rules.open(bag, row) and Rules.get(bag, slot) == nil then
					return slot
				end
			end
		end
		return nil
	end

	local buttons: { [string]: TextButton } = {}
	local function action(key: string, order: number, run: (slot: number) -> ())
		local main = order == 1
		local button: TextButton = make("TextButton", {
			Name = key,
			AutoLocalize = false,
			BackgroundColor3 = WHITE,
			BackgroundTransparency = if main then 0 else 1,
			FontFace = Style.FontBold,
			LayoutOrder = order,
			TextColor3 = if main then DARK else WHITE,
			TextSize = 14,
		}, actions)
		Style.corner(button, UDim.new(0, 6))
		if not main then
			local stroke = Style.stroke(button, WHITE, 1)
			stroke.BorderStrokePosition = Enum.BorderStrokePosition.Inner
			stroke.Transparency = 0.5
		end
		button.Activated:Connect(function()
			if picked then
				run(picked)
			end
		end)
		buttons[key] = button
	end
	action("use", 1, function(slot)
		options.act("use", slot, 0, 1)
	end)
	action("split", 2, function(slot)
		local stack, to = Rules.get(bag, slot), freeSlot()
		if stack and to then
			options.act("move", slot, to, stack.n // 2)
		end
	end)
	action("drop", 3, function(slot)
		options.act("drop", slot, 0, 1)
	end)

	local function drawFoot()
		local touch = touching()
		hints.Visible = not touch and not readOnly
		hints.Text = string.gsub(
			options.text(
				if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
					then "inventory.hint.pad"
					else "inventory.hint.mouse"
			),
			"%*(.-)%*",
			'<font color="#ffffff" weight="700">%1</font>'
		)
		local stack = if picked then Rules.get(bag, picked) else nil
		local item = if stack then options.item(stack.id) else nil
		chosen.Visible = touch and item ~= nil
		if item then
			name.Text = options.text(item.name)
			info.Text = if item.illegal
				then options.text("inventory.illegal")
				elseif item.info then options.text(item.info)
				else ""
			info.TextColor3 = if item.illegal then CLOSE else SOFT
		end
		local mine = stack ~= nil and not readOnly
		buttons.use.Visible = mine and item ~= nil and item.usable == true
		buttons.split.Visible = mine and stack ~= nil and stack.n > 1 and freeSlot() ~= nil
		buttons.drop.Visible = mine
		for key, button in buttons do
			button.Text = options.text("inventory.action." .. key)
		end
	end

	-- Os espaços ----------------------------------------------------------------------------
	local function paint(slot: number)
		local cell = cells[slot]
		local stack = Rules.get(bag, slot)
		local row = Rules.row(slot)
		local open = Rules.open(bag, row)
		local over = hovered == slot and open and not touching()
		-- Na mão ou, no toque e no controle, o escolhido.
		local marked = if picked then picked == slot and stack ~= nil else held == slot and not readOnly
		cell.button.BackgroundColor3 = if open then WHITE else DARK
		cell.button.BackgroundTransparency = if not open then 0.45 elseif marked then 0.84 elseif over then 0.9 else 1
		if carried == slot then
			cell.border(Style.Colors.primary, 0)
		elseif marked then
			cell.border(WHITE, 0)
		else
			cell.border(
				if row == Rules.VIP and open then Style.Colors.vip else WHITE,
				if not open then 0.9 elseif over then 0.35 elseif row == Rules.VIP then 0.5 else 0.68
			)
		end
		local lifted = ghost.Visible and ghost:GetAttribute("De") == slot
		cell.canvas.Visible, cell.amount.Visible = not lifted, not lifted
	end

	refreshTip = function()
		local slot = if touching()
			then nil
			elseif UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then picked
			else hovered
		local stack = if slot and not ghost.Visible then Rules.get(bag, slot) else nil
		if not gui.Enabled or slot == nil or stack == nil then
			tip.Visible = false
			return
		end
		local item = options.item(stack.id)
		tipName.Text = options.text(item.name)
		tipInfo.Text = if item.info then options.text(item.info) else ""
		tipInfo.Visible = item.info ~= nil
		tipAmount.Text = options.text("inventory.amount", { count = stack.n, max = item.stack })
		tipIllegal.Text = options.text("inventory.illegal")
		tipIllegal.Visible = item.illegal == true
		-- À direita do quadrado; sem espaço, à esquerda.
		local button = cells[slot].button
		local corner, size = button.AbsolutePosition - gui.AbsolutePosition, button.AbsoluteSize
		local space = 8 * scale.Scale
		local right = corner.X + size.X + space + 240 * tipScale.Scale < gui.AbsoluteSize.X
		tip.AnchorPoint = Vector2.new(if right then 0 else 1, 0)
		tip.Position = UDim2.fromOffset(if right then corner.X + size.X + space else corner.X - space, corner.Y)
		tip.Visible = true
	end

	local function hover(slot: number?)
		local old = hovered
		hovered = slot
		if old and old ~= slot then
			paint(old)
		end
		if slot then
			paint(slot)
		end
		refreshTip()
	end

	local function pick(slot: number?)
		picked = slot
		for index in cells do
			paint(index)
		end
		drawFoot()
		refreshTip()
	end

	local function cellAt(position: Vector3): number?
		for slot, cell in cells do
			local corner, size = cell.button.AbsolutePosition, cell.button.AbsoluteSize
			if
				position.X >= corner.X
				and position.Y >= corner.Y
				and position.X <= corner.X + size.X
				and position.Y <= corner.Y + size.Y
			then
				return slot
			end
		end
		return nil
	end
	-- Do topo até a última linha; o resto da tela larga o item.
	local function inside(position: Vector3): boolean
		local corner, finish = panel.AbsolutePosition, grid.AbsolutePosition + grid.AbsoluteSize
		return position.X >= corner.X and position.Y >= corner.Y and position.X <= finish.X and position.Y <= finish.Y
	end

	type Press = { slot: number, start: Vector3, input: InputObject, half: boolean, dragging: boolean }
	local press: Press? = nil
	local lastTap = { slot = 0, at = 0 }

	local function endGhost()
		local from = ghost:GetAttribute("De") :: number?
		ghost.Visible = false
		ghost:SetAttribute("De", nil)
		for _, child in ghost:GetChildren() do
			if not child:IsA("UIScale") then
				child:Destroy()
			end
		end
		if from then
			paint(from)
		end
		refreshTip()
	end
	local function startGhost(slot: number, amount: number, whole: boolean)
		endGhost()
		local stack = Rules.get(bag, slot)
		if stack then
			Icon.draw(ghost, options.item(stack.id)).ZIndex = 50
			drawAmount(ghost).Text = if amount > 1 then tostring(amount) else ""
			ghost:SetAttribute("De", if whole then slot else nil)
			ghost.Size = UDim2.fromOffset(sizes.cell * 0.8, sizes.cell * 0.8)
			ghostScale.Scale = scale.Scale
			ghost.Visible = true
			paint(slot)
			refreshTip()
		end
	end

	local function tap(slot: number)
		local stack = Rules.get(bag, slot)
		local twice = lastTap.slot == slot and os.clock() - lastTap.at < DOUBLE_SECONDS
		lastTap = { slot = slot, at = os.clock() }
		if stack == nil then
			return
		end
		local shift = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
			or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
		if not readOnly and (shift or twice) then
			lastTap.slot = 0
			options.act("quick", slot, 0, 0)
		elseif touching() then
			pick(slot)
		end
	end

	-- Botão direito, sem arrastar.
	local function useSlot(slot: number)
		local stack = Rules.get(bag, slot)
		if stack and not readOnly and options.item(stack.id).usable then
			options.act("use", slot, 0, 1)
		end
	end

	local function finish(position: Vector3)
		local current = press
		press = nil
		if current == nil then
			return
		end
		if not current.dragging then
			if current.half then
				useSlot(current.slot)
			else
				tap(current.slot)
			end
			return
		end
		endGhost()
		local stack = Rules.get(bag, current.slot)
		if stack == nil then
			return
		end
		local amount = if current.half then math.ceil(stack.n / 2) else 0
		local to = cellAt(position)
		if to and to ~= current.slot then
			options.act("move", current.slot, to, amount)
			if touching() and Rules.get(bag, to) then
				pick(to)
			end
		elseif to == nil and not inside(position) then
			options.act("drop", current.slot, 0, amount)
		end
	end

	UserInputService.InputChanged:Connect(function(input: InputObject)
		local current = press
		if current == nil then
			return
		end
		local isTouch = current.input.UserInputType == Enum.UserInputType.Touch
		if isTouch and input ~= current.input then
			return
		elseif not isTouch and input.UserInputType ~= Enum.UserInputType.MouseMovement then
			return
		end
		if not current.dragging and (input.Position - current.start).Magnitude >= DRAG_PIXELS then
			local stack = Rules.get(bag, current.slot)
			if stack == nil or readOnly then
				press = nil
				return
			end
			current.dragging = true
			startGhost(
				current.slot,
				if current.half then math.ceil(stack.n / 2) else stack.n,
				not current.half or stack.n == 1
			)
		end
		if current.dragging then
			local at = input.Position
			ghost.Position = UDim2.fromOffset(at.X - gui.AbsolutePosition.X, at.Y - gui.AbsolutePosition.Y)
			local over = cellAt(at)
			if over ~= hovered then
				hover(over)
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		local current = press
		if current and (input == current.input or input.UserInputType == current.input.UserInputType) then
			finish(input.Position)
		end
	end)

	-- Os nomes das partes. BOLSOS vale para as duas linhas de baixo.
	local names: { [number]: { box: Frame, text: TextLabel, stroke: UIStroke } } = {}
	for _, row in { Rules.VIP, Rules.BACKPACK, Rules.EXTRA } do
		local frame: Frame = make("Frame", { Name = `Nome{row}`, BackgroundColor3 = DARK }, grid)
		Style.corner(frame, UDim.new(0, 6))
		local stroke = Style.stroke(frame, WHITE, 1)
		stroke.BorderStrokePosition = Enum.BorderStrokePosition.Inner
		local text = label({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }, frame)
		names[row] = { box = frame, text = text, stroke = stroke }
	end
	local notice = label({
		Name = "SemMochila",
		FontFace = Style.Font,
		TextColor3 = SOFT,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 5,
	}, grid)

	for _, row in ORDER do
		for column = 1, Rules.COLUMNS do
			local slot = (row - 1) * Rules.COLUMNS + column
			local button: TextButton = make("TextButton", {
				Name = tostring(slot),
				AutoButtonColor = false,
				BackgroundTransparency = 1,
				Text = "",
			}, grid)
			Style.corner(button, UDim.new(0, 6))
			local key: TextLabel? = nil
			if row == Rules.BAR then
				key = label({
					Name = "Tecla",
					AnchorPoint = Vector2.new(0, 1),
					AutomaticSize = Enum.AutomaticSize.XY,
					FontFace = Style.Font,
					Position = UDim2.fromScale(0.09, 0.95),
					Text = tostring(column),
					TextTransparency = 0.2,
					ZIndex = 4,
				}, button)
			end
			local canvas: Frame = make("Frame", {
				Name = "Desenho",
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.94, 0.94),
			}, button)
			cells[slot] = {
				button = button,
				border = Slot.border(button, 6),
				canvas = canvas,
				amount = drawAmount(button),
				key = key,
				shown = "",
			}

			button.InputBegan:Connect(function(input: InputObject)
				local kind = input.UserInputType
				local right = kind == Enum.UserInputType.MouseButton2
				if
					press == nil
					and (right or kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch)
				then
					press = { slot = slot, start = input.Position, input = input, half = right, dragging = false }
				end
			end)
			button.MouseEnter:Connect(function()
				hover(slot)
			end)
			button.MouseLeave:Connect(function()
				if hovered == slot then
					hover(nil)
				end
			end)
			button.SelectionGained:Connect(function()
				pick(slot)
			end)
			-- Controle: A pega e A de novo põe.
			button.Activated:Connect(function(input: InputObject)
				if input.KeyCode ~= Enum.KeyCode.ButtonA or readOnly then
					return
				end
				local from = carried
				carried = nil
				if from == nil then
					if Rules.get(bag, slot) then
						carried = slot
					end
				elseif from ~= slot then
					options.act("move", from, slot, 0)
				end
				pick(slot)
			end)
		end
	end

	local function paintNames()
		for row, key in
			{
				[Rules.VIP] = "inventory.row.vip",
				[Rules.BACKPACK] = "inventory.row.backpack",
				[Rules.EXTRA] = "inventory.row.pockets",
			}
		do
			local one = names[row]
			local open = Rules.open(bag, row)
			local color = if row == Rules.VIP and open then Style.Colors.vip else WHITE
			one.text.Text = options.text(key)
			one.text.TextColor3 = color
			one.text.TextTransparency = if not open then 0.75 elseif row == Rules.VIP then 0 else 0.45
			one.box.BackgroundTransparency = if open or sizes.side == 0 then 1 else 0.45
			one.stroke.Color = color
			one.stroke.Transparency = if not open then 0.9 elseif row == Rules.VIP then 0.5 else 0.68
		end
	end

	local function layout()
		local screen = gui.AbsoluteSize
		if screen.X < 1 or screen.Y < 1 then
			return
		end
		local touch = touching()
		sizes = if screen.Y > screen.X then TALL else WIDE
		local cell, gap = sizes.cell, sizes.gap
		local columns = cell * Rules.COLUMNS + gap * (Rules.COLUMNS - 1)
		local width = columns + (if sizes.side > 0 then gap + sizes.side else 0)
		local y = 0
		local tops: { [number]: number } = {}
		for _, row in ORDER do
			if row == Rules.BAR then
				y += sizes.split
			elseif sizes.name > 0 then
				names[row].box.Position = UDim2.fromOffset(0, y)
				names[row].box.Size = UDim2.fromOffset(columns, sizes.name)
				y += sizes.name
			end
			tops[row] = y
			for column = 1, Rules.COLUMNS do
				local one = cells[(row - 1) * Rules.COLUMNS + column]
				one.button.Position = UDim2.fromOffset((column - 1) * (cell + gap), y)
				one.button.Size = UDim2.fromOffset(cell, cell)
				one.amount.TextSize = sizes.amount
				if one.key then
					one.key.TextSize = sizes.key
				end
			end
			y += cell + gap
		end
		y -= gap
		for row, one in names do
			local beside = sizes.side > 0
			one.stroke.Enabled = beside
			one.text.Rotation = if beside then 90 else 0
			one.text.TextSize = sizes.label
			one.text.TextXAlignment = if beside then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
			if beside then
				local tall = if row == Rules.EXTRA then y - tops[row] else cell
				one.box.Position = UDim2.fromOffset(columns + gap, tops[row])
				one.box.Size = UDim2.fromOffset(sizes.side, tall)
				one.text.Size = UDim2.fromOffset(tall, sizes.side)
			else
				one.text.Size = UDim2.fromScale(1, 1)
			end
		end
		notice.Position = UDim2.fromOffset(0, tops[Rules.BACKPACK])
		notice.Size = UDim2.fromOffset(columns, cell)
		notice.TextSize = sizes.label + 1
		paintNames()

		-- No celular deitado o título divide a linha com os botões do Roblox, que são mais altos.
		local tall = if touch and sizes == WIDE then sizes.head + 10 else sizes.head
		head.Size = UDim2.fromOffset(width, tall)
		head.BackgroundTransparency = if touch and sizes == WIDE then 1 else 0
		title.TextSize, close.TextSize = sizes.title, sizes.title
		local start = tall + gap
		grid.Position = UDim2.fromOffset(0, start)
		grid.Size = UDim2.fromOffset(width, y)
		foot.Position = UDim2.fromOffset(0, start + y + gap)
		foot.Size = UDim2.fromOffset(width, sizes.foot)
		if sizes == WIDE then
			texts.Size, texts.Position = UDim2.fromScale(0.55, 1), UDim2.fromScale(0, 0)
			actions.Size, actions.Position = UDim2.fromScale(0.45, 1), UDim2.fromScale(0.55, 0)
		else
			texts.Size, texts.Position = UDim2.new(1, 0, 0, 30), UDim2.fromScale(0, 0)
			actions.Size, actions.Position = UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 34)
		end
		for _, button in buttons do
			button.Size = if sizes == WIDE then UDim2.new(0, 96, 1, 0) else UDim2.new(1 / 3, -16 / 3, 1, 0)
		end
		local height = start + y + gap + sizes.foot
		panel.Size = UDim2.fromOffset(width, height)
		-- No PC sobra uma margem para os botões do Roblox em cima e os avisos embaixo.
		scale.Scale = if touch
			then math.min((screen.X - 16) / width, (screen.Y - 14) / height)
			else math.min(screen.X * 0.85 / width, (screen.Y - 120) / height)
		tipScale.Scale = math.max(1, scale.Scale)
		drawFoot()
		refreshTip()
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
			pick(nil) -- no mouse vale o que está embaixo dele
		end
		layout()
	end)

	-- Mostra um inventário. held: espaço da barra que está na mão.
	function self.render(nextBag: Rules.Bag, heldSlot: number)
		bag, held = nextBag, heldSlot
		for slot, cell in cells do
			local stack = Rules.get(bag, slot)
			local id = if stack then stack.id else ""
			if id ~= cell.shown then
				cell.shown = id
				cell.canvas:ClearAllChildren()
				if stack then
					Icon.draw(cell.canvas, options.item(stack.id))
				end
			end
			cell.amount.Text = if stack and stack.n > 1 then tostring(stack.n) else ""
			cell.button.Selectable = Rules.open(bag, Rules.row(slot)) or stack ~= nil
		end
		if picked and Rules.get(bag, picked) == nil then
			picked = nil
		end
		for slot in cells do
			paint(slot)
		end
		paintNames()
		local empty = not bag.backpack and not readOnly
		for slot = (Rules.BACKPACK - 1) * Rules.COLUMNS + 1, Rules.BACKPACK * Rules.COLUMNS do
			empty = empty and Rules.get(bag, slot) == nil
		end
		notice.Visible = empty
		notice.Text = options.text("inventory.row.backpack.locked")
		drawFoot()
		refreshTip()
	end

	function self.open(heading: string, onlyLook: boolean)
		title.Text = heading
		readOnly = onlyLook
		picked, hovered, carried = nil, nil, nil
		-- No toque já começa com um item escolhido, para os botões aparecerem.
		for _, slot in { held, 1, 2, 3, 4, 5, 6, 7, 8, 9 } do
			if touching() and picked == nil and Rules.get(bag, slot) then
				picked = slot
			end
		end
		gui.Enabled, backGui.Enabled, blur.Enabled = true, true, true
		backdrop.BackgroundTransparency, blur.Size = 1, 0
		TweenService:Create(backdrop, FADE, { BackgroundTransparency = BACKDROP_CLEAR }):Play()
		TweenService:Create(blur, FADE, { Size = BLUR }):Play()
		layout()
		for slot in cells do
			paint(slot)
		end
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = cells[1].button
		end
	end

	function self.close()
		press, carried, hovered = nil, nil, nil
		endGhost()
		gui.Enabled, backGui.Enabled, blur.Enabled = false, false, false
		tip.Visible = false
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
			GuiService.SelectedObject = nil
		end
	end

	function self.isOpen(): boolean
		return gui.Enabled
	end

	function self.readOnly(): boolean
		return readOnly
	end

	-- O espaço em que as teclas agem: embaixo do mouse ou o escolhido.
	function self.target(): number?
		return hovered or picked
	end

	return self
end

return Window
