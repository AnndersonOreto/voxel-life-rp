--!strict
-- A janela do inventário, no estilo da HUD: as linhas de cima para baixo (VIP, mochila,
-- inventário e barra) e, do lado, o item escolhido com o que dá para fazer.
--
--   Arrastar move a pilha (botão direito: metade). Fora da janela, larga no chão.
--   Shift + clique ou dois toques mandam para a barra, ou da barra para o inventário.
--   Controle: A pega o item e A de novo põe.
--
-- Só desenha e avisa o que o jogador pediu (options.act); quem muda os itens é o init.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local HudRules = require(ReplicatedStorage.Shared.Core.Hud)
local Icon = require(script.Parent.Icon)
local Items = require(ReplicatedStorage.Modules.Inventory.Items)
local Rules = require(ReplicatedStorage.Modules.Inventory.Rules)
local Style = require(ReplicatedStorage.Shared.Style)

local Window = {}

local WHITE = Style.Colors.text
local SOFT = Style.Colors.muted
local CELL, GAP, PAD, SIDE = 54, 6, 20, 206
local GRID = CELL * Rules.COLUMNS + GAP * (Rules.COLUMNS - 1)
local ORDER = { Rules.VIP, Rules.BACKPACK, Rules.EXTRA, Rules.BAR }
local DRAG_PIXELS = 7
local DOUBLE_SECONDS = 0.35
local EMPTY, FILLED, HOVER = 0.93, 0.88, 0.8 -- transparência do espaço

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
	border: UIStroke,
	canvas: Frame,
	amount: TextLabel,
	shown: string, -- item desenhado
}

function Window.new(options: Options)
	local self = {}
	local bag: Rules.Bag = { slots = {}, backpack = false, vip = false }
	local readOnly = false
	local picked: number? = nil -- espaço escolhido (o que aparece do lado)
	local hovered: number? = nil
	local carried: number? = nil -- controle: o que está sendo levado
	local held = 0 -- espaço da barra na mão
	local cells: { [number]: Cell } = {}
	local rows: { [number]: Frame } = {}

	local gui: ScreenGui = make("ScreenGui", {
		Name = "VoxelInventario",
		DisplayOrder = 20,
		Enabled = false,
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, options.parent)
	local panel: Frame = make("Frame", {
		Name = "Janela",
		Active = true, -- o clique não passa para o jogo
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Style.Colors.hud,
		BackgroundTransparency = 0.1,
		Position = UDim2.fromScale(0.5, 0.5),
	}, gui)
	Style.corner(panel, UDim.new(0, 18))
	make("UIStroke", { Color = WHITE, Thickness = 1.5, Transparency = 0.88 }, panel)
	local scale: UIScale = make("UIScale", {}, panel)

	local title = label({
		Name = "Titulo",
		Position = UDim2.fromOffset(PAD, 14),
		Size = UDim2.new(1, -PAD * 2 - 40, 0, 28),
		TextSize = 21,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, panel)
	local close: TextButton = make("TextButton", {
		Name = "Fechar",
		AnchorPoint = Vector2.new(1, 0),
		AutoLocalize = false,
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.9,
		FontFace = Style.FontBold,
		Modal = true, -- solta o mouse em primeira pessoa
		Position = UDim2.new(1, -14, 0, 12),
		Size = UDim2.fromOffset(34, 34),
		Text = "×",
		TextColor3 = WHITE,
		TextSize = 24,
	}, panel)
	Style.corner(close, UDim.new(1, 0))
	close.Activated:Connect(options.onClose)

	local grid: Frame = make("Frame", {
		Name = "Espacos",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(PAD, 54),
	}, panel)

	-- O que está sendo arrastado, em cima de tudo.
	local ghost: Frame = make("Frame", {
		Name = "Arrastando",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(CELL, CELL),
		Visible = false,
		ZIndex = 50,
	}, gui)
	local ghostScale: UIScale = make("UIScale", {}, ghost)

	local function drawAmount(parent: Instance): TextLabel
		local amount = label({
			Name = "Quantidade",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -5, 1, -3),
			Size = UDim2.fromOffset(44, 16),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 4,
		}, parent)
		make("UIStroke", { Color = Style.Colors.outline, Thickness = 1.5, Transparency = 0.1 }, amount)
		return amount
	end

	-- O lado: item escolhido ----------------------------------------------------------------
	local side: Frame = make("Frame", {
		Name = "Escolhido",
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.95,
	}, panel)
	Style.corner(side, UDim.new(0, 14))
	local picture: Frame = make("Frame", { Name = "Desenho", BackgroundTransparency = 1 }, side)
	local name = label({ Name = "Nome", TextSize = 18, TextWrapped = true }, side)
	local info = label({
		Name = "Detalhe",
		FontFace = Style.Font,
		TextColor3 = SOFT,
		TextSize = 14,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	}, side)
	local illegal = label({
		Name = "Ilegal",
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = Style.Colors.error,
		BackgroundTransparency = 0.1,
		Size = UDim2.fromOffset(0, 22),
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 3,
	}, side)
	Style.corner(illegal, UDim.new(1, 0))
	make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, illegal)
	local actions: Frame = make("Frame", { Name = "Acoes", BackgroundTransparency = 1 }, side)
	local actionList: UIGridLayout = make("UIGridLayout", {
		CellPadding = UDim2.fromOffset(6, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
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
	local function action(key: string, order: number, color: Color3, transparency: number, run: (slot: number) -> ())
		local button: TextButton = make("TextButton", {
			Name = key,
			AutoLocalize = false,
			BackgroundColor3 = color,
			BackgroundTransparency = transparency,
			FontFace = Style.FontBold,
			LayoutOrder = order,
			TextColor3 = WHITE,
			TextSize = 14,
		}, actions)
		Style.corner(button, UDim.new(0, 9))
		button.Activated:Connect(function()
			if picked then
				run(picked)
			end
		end)
		buttons[key] = button
	end
	action("use", 1, Style.Colors.primary, 0, function(slot)
		options.act("use", slot, 0, 1)
	end)
	action("split", 2, WHITE, 0.88, function(slot)
		local stack, to = Rules.get(bag, slot), freeSlot()
		if stack and to then
			options.act("move", slot, to, stack.n // 2)
		end
	end)
	action("drop", 3, WHITE, 0.88, function(slot)
		options.act("drop", slot, 0, 1)
	end)
	action("dropAll", 4, WHITE, 0.88, function(slot)
		options.act("drop", slot, 0, 0)
	end)

	local drawn = "" -- o que está na foto do lado
	local function drawSide()
		local stack = if picked then Rules.get(bag, picked) else nil
		local item = if stack then options.item(stack.id) else nil
		local id = if stack then stack.id else ""
		if id ~= drawn then
			drawn = id
			picture:ClearAllChildren()
			if item then
				Icon.draw(picture, item)
			end
		end
		name.Text = if item then options.text(item.name) else ""
		info.Text = if item == nil
			then ""
			elseif item.info then options.text(item.info)
			elseif stack and item.stack > 1 then `{stack.n}/{item.stack}`
			else ""
		illegal.Visible = item ~= nil and item.illegal == true
		illegal.Text = options.text("inventory.illegal")
		local mine = stack ~= nil and not readOnly
		buttons.use.Visible = mine and item ~= nil and item.usable == true
		buttons.split.Visible = mine and stack ~= nil and stack.n > 1 and freeSlot() ~= nil
		buttons.drop.Visible = mine
		buttons.dropAll.Visible = mine and stack ~= nil and stack.n > 1
		for key, button in buttons do
			button.Text = options.text("inventory.action." .. key)
		end
	end

	-- Os espaços ----------------------------------------------------------------------------
	local function paint(slot: number)
		local cell = cells[slot]
		local stack = Rules.get(bag, slot)
		local open = Rules.open(bag, Rules.row(slot))
		cell.button.BackgroundTransparency = if hovered == slot and open then HOVER elseif stack then FILLED else EMPTY
		local marked = picked == slot and stack ~= nil
		cell.border.Color = if carried == slot then Style.Colors.primary else WHITE
		cell.border.Transparency = if marked or carried == slot
			then 0
			elseif held == slot and not readOnly then 0.45
			else 0.92
		local lifted = ghost.Visible and ghost:GetAttribute("De") == slot
		cell.canvas.Visible, cell.amount.Visible = not lifted, not lifted
	end

	local function pick(slot: number?)
		local old = picked
		picked = slot
		if old then
			paint(old)
		end
		if slot then
			paint(slot)
		end
		drawSide()
	end

	local function cellAt(position: Vector3): number?
		for slot, cell in cells do
			local corner, size = cell.button.AbsolutePosition, cell.button.AbsoluteSize
			if
				rows[Rules.row(slot)].Visible
				and position.X >= corner.X
				and position.Y >= corner.Y
				and position.X <= corner.X + size.X
				and position.Y <= corner.Y + size.Y
			then
				return slot
			end
		end
		return nil
	end
	local function inside(position: Vector3): boolean
		local corner, size = panel.AbsolutePosition, panel.AbsoluteSize
		return position.X >= corner.X
			and position.Y >= corner.Y
			and position.X <= corner.X + size.X
			and position.Y <= corner.Y + size.Y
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
	end
	local function startGhost(slot: number, amount: number, whole: boolean)
		endGhost()
		local stack = Rules.get(bag, slot)
		if stack then
			Icon.draw(ghost, options.item(stack.id)).ZIndex = 50
			drawAmount(ghost).Text = if amount > 1 then tostring(amount) else ""
			ghost:SetAttribute("De", if whole then slot else nil)
			ghostScale.Scale = scale.Scale * 1.1
			ghost.Visible = true
			paint(slot)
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
		else
			pick(slot)
		end
	end

	local function finish(position: Vector3)
		local current = press
		press = nil
		if current == nil then
			return
		end
		if not current.dragging then
			if not current.half then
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
			if Rules.get(bag, to) then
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
				local old = hovered
				hovered = over
				if old then
					paint(old)
				end
				if over then
					paint(over)
				end
			end
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		local current = press
		if current and (input == current.input or input.UserInputType == current.input.UserInputType) then
			finish(input.Position)
		end
	end)

	local notes: { [number]: TextLabel } = {}
	for _, row in ORDER do
		local frame: Frame = make("Frame", { Name = `Linha{row}`, BackgroundTransparency = 1 }, grid)
		rows[row] = frame
		if row == Rules.VIP or row == Rules.BACKPACK then
			notes[row] = label({
				Name = "Nome",
				Size = UDim2.new(1, 0, 0, 18),
				TextColor3 = if row == Rules.VIP then Style.Colors.vip else SOFT,
				TextSize = 13,
				TextYAlignment = Enum.TextYAlignment.Top,
			}, frame)
		end
		for column = 1, Rules.COLUMNS do
			local slot = (row - 1) * Rules.COLUMNS + column
			local button: TextButton = make("TextButton", {
				Name = tostring(slot),
				AnchorPoint = Vector2.new(0, 1),
				AutoButtonColor = false,
				BackgroundColor3 = if row == Rules.VIP then Style.Colors.vip else WHITE,
				BackgroundTransparency = EMPTY,
				Position = UDim2.new(0, (column - 1) * (CELL + GAP), 1, 0),
				Size = UDim2.fromOffset(CELL, CELL),
				Text = "",
			}, frame)
			Style.corner(button, UDim.new(0, 10))
			local border: UIStroke = make("UIStroke", {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = WHITE,
				Thickness = 2,
				Transparency = 0.92,
			}, button)
			if row == Rules.BAR then
				label({
					Name = "Tecla",
					Position = UDim2.fromOffset(6, 3),
					Size = UDim2.fromOffset(12, 12),
					Text = tostring(column),
					TextColor3 = SOFT,
					TextSize = 11,
					ZIndex = 4,
				}, button)
			end
			local canvas: Frame = make("Frame", {
				Name = "Desenho",
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.88, 0.88),
			}, button)
			cells[slot] = { button = button, border = border, canvas = canvas, amount = drawAmount(button), shown = "" }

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
				local old = hovered
				hovered = slot
				if old and old ~= slot then
					paint(old)
				end
				paint(slot)
			end)
			button.MouseLeave:Connect(function()
				if hovered == slot then
					hovered = nil
					paint(slot)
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
				if from then
					paint(from)
				end
				pick(slot)
			end)
		end
	end

	-- Tamanhos: o lado fica à direita ou, com a tela em pé, embaixo.
	local function layout()
		local screen = gui.AbsoluteSize
		if screen.X < 1 or screen.Y < 1 then
			return
		end
		local portrait = screen.Y > screen.X
		local y = 0
		for _, row in ORDER do
			local frame = rows[row]
			if frame.Visible then
				local height = CELL + (if notes[row] then 20 else 0)
				if row == Rules.BAR then
					y += 8 -- a barra fica um pouco separada
				end
				frame.Position = UDim2.fromOffset(0, y)
				frame.Size = UDim2.fromOffset(GRID, height)
				y += height + (if row == Rules.BAR then 0 else GAP + 2)
			end
		end
		grid.Size = UDim2.fromOffset(GRID, y)
		local width, height
		if portrait then
			width, height = GRID + PAD * 2, 54 + y + 16 + 150 + PAD
			side.Position = UDim2.fromOffset(PAD, 54 + y + 16)
			side.Size = UDim2.fromOffset(GRID, 150)
			picture.Position = UDim2.fromOffset(12, 12)
			picture.Size = UDim2.fromOffset(126, 126)
			name.Position, name.Size = UDim2.fromOffset(150, 10), UDim2.new(1, -160, 0, 26)
			info.Position, info.Size = UDim2.fromOffset(150, 38), UDim2.new(1, -160, 0, 24)
			illegal.Position = UDim2.fromOffset(12, 12)
			actions.Position, actions.Size = UDim2.fromOffset(150, 60), UDim2.new(1, -162, 0, 78)
			actionList.CellSize = UDim2.new(0.5, -3, 0, 36)
		else
			y = math.max(y, 262) -- o lado precisa de altura para os botões
			width, height = PAD + GRID + 18 + SIDE + PAD, 54 + y + PAD
			side.Position = UDim2.fromOffset(PAD + GRID + 18, 54)
			side.Size = UDim2.fromOffset(SIDE, y)
			picture.Position = UDim2.new(0.5, -54, 0, 10)
			picture.Size = UDim2.fromOffset(108, 108)
			name.Position, name.Size = UDim2.fromOffset(14, 122), UDim2.new(1, -28, 0, 24)
			info.Position, info.Size = UDim2.fromOffset(14, 146), UDim2.new(1, -28, 0, 36)
			illegal.Position = UDim2.fromOffset(12, 12)
			actions.Position, actions.Size = UDim2.new(0, 12, 1, -88), UDim2.new(1, -24, 0, 76)
			actionList.CellSize = UDim2.new(0.5, -3, 0, 35)
		end
		panel.Size = UDim2.fromOffset(width, height)
		local wanted = HudRules.scale(HudRules.PC, screen)
		if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
			wanted = 1.2
		end
		scale.Scale = math.min(wanted, (screen.X - 16) / width, (screen.Y - 12) / height)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)

	-- Mostra um inventário. held: espaço da barra que está na mão.
	function self.render(nextBag: Rules.Bag, heldSlot: number)
		bag, held = nextBag, heldSlot
		local vip = bag.vip
		for slot, cell in cells do
			local stack = Rules.get(bag, slot)
			local id = if stack then stack.id else ""
			if Rules.row(slot) == Rules.VIP and stack then
				vip = true -- perdeu o VIP com itens guardados: ainda dá para tirar
			end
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
		notes[Rules.BACKPACK].Text =
			options.text(if bag.backpack then "inventory.row.backpack" else "inventory.row.backpack.locked")
		notes[Rules.VIP].Text = options.text("inventory.row.vip")
		for slot = (Rules.BACKPACK - 1) * Rules.COLUMNS + 1, Rules.BACKPACK * Rules.COLUMNS do
			cells[slot].button.BackgroundColor3 = if bag.backpack then WHITE else Style.Colors.off
		end
		rows[Rules.VIP].Visible = vip
		layout()
		drawSide()
	end

	function self.open(heading: string, onlyLook: boolean)
		title.Text = heading
		readOnly = onlyLook
		picked, hovered, carried = nil, nil, nil
		-- Já começa com um item escolhido, para o lado não abrir vazio.
		for _, slot in { held, 1, 2, 3, 4, 5, 6, 7, 8, 9 } do
			if picked == nil and Rules.get(bag, slot) then
				picked = slot
			end
		end
		gui.Enabled = true
		for slot in cells do
			paint(slot)
		end
		drawSide()
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = cells[1].button
		end
	end

	function self.close()
		press, carried = nil, nil
		endGhost()
		gui.Enabled = false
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
