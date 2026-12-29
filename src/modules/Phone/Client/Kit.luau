--!strict
-- As peças dos apps do celular, no mesmo estilo em todos: título, cartões, linhas, controles e
-- anéis. Um módulo recebe a página pronta no draw(page) do app ou do pedaço dele (Core.Phone).
--
--   page.title("Banco")
--   local card = page.card()                    -- cartão branco; page.card({ colors = {...} }) em degradê
--   local set = page.row(card, "Cargo", "Dono") -- set("Prefeito") troca o valor
--   page.slider(card, { name = "Som", value = 50, changed = fn, done = fn })
--   page.every(1, function() ... end)           -- roda agora e a cada segundo, até a página fechar
--
-- As medidas são as do aparelho (272 de largura); ele inteiro cresce com um UIScale.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Click = require(ReplicatedStorage.Shared.Core.Click)
local Icons = require(ReplicatedStorage.Shared.Icons)
local Style = require(ReplicatedStorage.Shared.Style)
local Thread = require(script.Parent.Thread)

local Kit = {}

Kit.WIDTH = 272
Kit.STATUS = 40 -- altura da barra do relógio

local C = Style.Phone
local WHITE = Color3.new(1, 1, 1)
local ROUND = UDim.new(1, 0)
local SIDE, TOP, BOTTOM = 16, 50, 30
local QUICK = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local RING_BOX = 140

function Kit.make(className: string, props: { [string]: any }, parent: Instance?): any
	local instance: any = Instance.new(className)
	if instance:IsA("GuiObject") then
		instance.BorderSizePixel = 0
	end
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end
local make = Kit.make

function Kit.box(props: { [string]: any }, parent: Instance?): Frame
	local base: { [string]: any } = { BackgroundTransparency = 1 }
	for key, value in props do
		base[key] = value
	end
	return make("Frame", base, parent)
end
local box = Kit.box

-- Texto de uma linha, com a altura da letra. O resto vem em props.
function Kit.text(parent: Instance?, value: string, size: number, props: { [string]: any }?): TextLabel
	local base: { [string]: any } = {
		AutoLocalize = false,
		BackgroundTransparency = 1,
		FontFace = Style.FontBold,
		Size = UDim2.new(1, 0, 0, math.ceil(size * 1.3)),
		Text = value,
		TextColor3 = C.ink,
		TextSize = size,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for key, one in props or {} do
		base[key] = one
	end
	return make("TextLabel", base, parent)
end
local text = Kit.text

-- Mantém a altura de um texto que quebra em linhas. O AutomaticSize erra a conta dentro de uma
-- tela com UIScale (o fim do texto some), então a medida é feita aqui. width: a largura do texto
-- nas medidas do aparelho; below: a folga embaixo.
function Kit.grow(label: TextLabel, width: number, below: number?)
	local function fit()
		local wanted = label.Text
		local lines = 0
		if wanted ~= "" then
			local params = Instance.new("GetTextBoundsParams")
			params.Font = label.FontFace
			params.RichText = label.RichText
			params.Size = label.TextSize
			params.Text = wanted
			params.Width = width * 0.95 -- a letra arredondada pela escala pode sair um pouco mais larga
			local ok, bounds = pcall(TextService.GetTextBoundsAsync, TextService, params)
			if label.Text ~= wanted then
				return -- mudou enquanto media: a medida nova já está a caminho
			end
			lines = if ok then bounds.Y else label.TextSize * 1.3
		end
		label.Size = UDim2.new(label.Size.X, UDim.new(0, math.ceil(lines) + 2 + (below or 0)))
	end
	label.TextWrapped = true
	label.TextYAlignment = Enum.TextYAlignment.Top
	label:GetPropertyChangedSignal("Text"):Connect(function()
		task.spawn(fit)
	end)
	task.spawn(fit)
end

function Kit.gradient(parent: Instance, colors: { Color3 }, rotation: number?)
	make("UIGradient", { Color = ColorSequence.new(colors[1], colors[2]), Rotation = rotation or 90 }, parent)
end

-- Um botão do celular: o clique e o que ele faz.
function Kit.press(button: GuiButton, run: () -> ())
	button.Activated:Connect(function()
		Click.play() -- antes: o botão pode se apagar no run
		run()
	end)
end

-- O ícone de um app: quadrado em degradê com o desenho branco.
function Kit.tile(parent: Instance, icon: string, colors: { Color3 }, size: number): Frame
	local tile = box({
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0,
		Name = "Icone",
		Size = UDim2.fromOffset(size, size),
	}, parent)
	Style.corner(tile, UDim.new(0, size * 0.25))
	Kit.gradient(tile, colors)
	local glyph = box({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.6, 0.6),
	}, tile)
	Icons.draw(glyph, icon, WHITE, colors[1]:Lerp(colors[2], 0.5))
	return tile
end

-- Um anel de progresso. radius e width nas medidas de uma caixa de 140.
local function ring(parent: Instance, color: Color3, radius: number, width: number): (share: number) -> ()
	local outer = radius * 2 + width
	local track = box({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(outer, outer),
	}, parent)
	Style.corner(track, ROUND)
	make("UIStroke", {
		BorderStrokePosition = Enum.BorderStrokePosition.Inner,
		Color = color,
		Thickness = width,
		Transparency = 0.8,
	}, track)
	local layer = box({ Size = UDim2.fromScale(1, 1) }, parent)
	local path: Path2D = make("Path2D", { Color3 = color, ZIndex = 2 }, layer)
	local function cap(): Frame
		local dot = box({
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = color,
			BackgroundTransparency = 0,
			Size = UDim2.fromOffset(width, width),
			ZIndex = 2,
		}, layer)
		Style.corner(dot, ROUND)
		return dot
	end
	local first, last = cap(), cap()

	-- A grossura do traço é em pixels da tela.
	local function fit()
		path.Thickness = math.max(1, layer.AbsoluteSize.X * width / RING_BOX)
	end
	layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	local function spot(angle: number): UDim2
		local x, y = math.cos(angle) * radius, math.sin(angle) * radius
		return UDim2.fromScale(0.5 + x / RING_BOX, 0.5 + y / RING_BOX)
	end
	return function(share: number)
		share = math.clamp(share, 0, 1)
		layer.Visible = share > 0
		if share <= 0 then
			return
		end
		local from, total = -math.pi / 2, share * math.pi * 2
		local steps = math.max(1, math.ceil(total / (math.pi / 4)))
		local arm = 4 / 3 * math.tan(total / steps / 4) * radius / RING_BOX
		local points = {}
		for index = 0, steps do
			local angle = from + total * index / steps
			local c, s = math.cos(angle) * arm, math.sin(angle) * arm
			table.insert(points, Path2DControlPoint.new(spot(angle), UDim2.fromScale(s, -c), UDim2.fromScale(-s, c)))
		end
		path:SetControlPoints(points)
		first.Position, last.Position = spot(from), spot(from + total)
	end
end

-- O tamanho de um texto que quebra em linhas, nas medidas do aparelho. Espera pelo Roblox.
function Kit.measureAsync(value: string, size: number, width: number, font: Font?): Vector2
	local params = Instance.new("GetTextBoundsParams")
	params.Font = font or Style.Font
	params.Size = size
	params.Text = value
	params.Width = width * 0.95
	local ok, bounds = pcall(TextService.GetTextBoundsAsync, TextService, params)
	if not ok then
		return Vector2.new(width, size * 1.3)
	end
	return Vector2.new(math.min(width, math.ceil(bounds.X * 1.05) + 1), math.ceil(bounds.Y) + 1)
end

-- Botão invisível por cima da peça toda.
function Kit.hit(parent: Instance, run: () -> ()): TextButton
	local button: TextButton = make("TextButton", {
		BackgroundTransparency = 1,
		Name = "Apertar",
		Size = UDim2.fromScale(1, 1),
		Text = "",
		ZIndex = 3,
	}, parent)
	Kit.press(button, run)
	return button
end

-- A foto redonda de um jogador. online: a bolinha verde.
function Kit.face(parent: Instance, userId: number, size: number, online: boolean?): ImageLabel
	local pixels = if size > 60 then 150 else 100
	local photo: ImageLabel = make("ImageLabel", {
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = C.track,
		Image = `rbxthumb://type=AvatarHeadShot&id={math.max(1, userId)}&w={pixels}&h={pixels}`,
		Name = "Foto",
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(size, size),
	}, parent)
	Style.corner(photo, ROUND)
	if online then
		local dot = box({
			AnchorPoint = Vector2.new(1, 1),
			BackgroundColor3 = C.online,
			BackgroundTransparency = 0,
			Position = UDim2.new(1, 1, 1, 1),
			Size = UDim2.fromOffset(11, 11),
		}, photo)
		Style.corner(dot, ROUND)
		make("UIStroke", { Color = C.card, Thickness = 2 }, dot)
	end
	return photo
end

-- Botão redondo só com um desenho. colors: o degradê, ou uma cor só, do fundo.
function Kit.round(
	parent: Instance,
	icon: string,
	size: number,
	colors: { Color3 },
	ink: Color3,
	run: () -> ()
): TextButton
	local button: TextButton = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = if colors[2] then WHITE else colors[1],
		Name = icon,
		Size = UDim2.fromOffset(size, size),
		Text = "",
	}, parent)
	Style.corner(button, ROUND)
	if colors[2] then
		Kit.gradient(button, colors, 45)
	end
	local holder = box({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.5, 0.5),
	}, button)
	Icons.draw(holder, icon, ink, colors[1])
	Kit.press(button, run)
	return button
end

-- Botão em pílula, da largura do texto. action: text, colors, color? (da letra) e run.
function Kit.pill(parent: Instance, action: any): { button: TextButton, width: number }
	local width = math.ceil(utf8.len(action.text) :: number * 7) + 22
	local button: TextButton = make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = if action.colors[2] then WHITE else action.colors[1],
		Name = action.name or "Pilula",
		Size = UDim2.fromOffset(width, 28),
		Text = "",
	}, parent)
	Style.corner(button, ROUND)
	if action.colors[2] then
		Kit.gradient(button, action.colors, 40)
	end
	text(button, action.text, 11.5, {
		Size = UDim2.fromScale(1, 1),
		TextColor3 = action.color or WHITE,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Kit.press(button, action.run)
	return { button = button, width = width }
end

-- A bolinha com um número (mensagens por ler).
function Kit.count(parent: Instance, value: number, color: Color3, size: number): TextLabel
	local shown = if value > 99 then "99+" else tostring(value)
	local label = text(parent, shown, size * 0.62, {
		BackgroundColor3 = color,
		BackgroundTransparency = 0,
		Name = "Contador",
		Size = UDim2.fromOffset(math.max(size, #shown * size * 0.42 + size * 0.5), size),
		TextColor3 = WHITE,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Style.corner(label, ROUND)
	return label
end

-- Uma página vazia dentro da tela do aparelho. last: a mesma página antes de ser redesenhada, para
-- continuar rolada onde estava.
function Kit.page(
	canvas: Instance,
	pageName: string,
	refresh: () -> (),
	last: { at: number, step: string?, home: number? }?
): any
	local connections: { any } = {}
	local open = true
	local count = 0
	local function order(): number
		count += 1
		return count
	end

	local root = box({
		BackgroundColor3 = C.page,
		BackgroundTransparency = 0,
		Name = pageName,
		Size = UDim2.fromScale(1, 1),
	}, canvas)
	local scroll: ScrollingFrame = make("ScrollingFrame", {
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		Name = "Rolagem",
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Selectable = false,
		Size = UDim2.fromScale(1, 1),
	}, root)
	local band = box({
		BackgroundColor3 = C.page,
		BackgroundTransparency = 0,
		Name = "Faixa",
		Size = UDim2.new(1, 0, 0, Kit.STATUS),
		ZIndex = 3,
	}, root)
	local list = box({
		Name = "Conteudo",
		Position = UDim2.fromOffset(SIDE, TOP),
		Size = UDim2.new(1, -SIDE * 2, 0, 0),
		ZIndex = 2,
	}, scroll)
	local layout: UIListLayout = make("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, list)
	local wanted = if last then last.at else nil
	local covered = 0 -- quanto o teclado do celular de verdade cobre da página
	local function fit()
		local scale = root.AbsoluteSize.X / Kit.WIDTH
		if scale > 0 then
			local height = layout.AbsoluteContentSize.Y / scale
			-- Com altura 0, um cartão que nasce fora da tela às vezes não era desenhado ao aparecer.
			list.Size = UDim2.new(1, -SIDE * 2, 0, height)
			scroll.CanvasSize = UDim2.fromOffset(0, TOP + BOTTOM + height + covered)
			if wanted then
				scroll.CanvasPosition = Vector2.new(0, wanted)
			end
		end
	end
	table.insert(connections, layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(fit))
	table.insert(connections, root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
	fit()
	-- O campo em que se escreve rola para cima do teclado.
	local function lift()
		local field = UserInputService:GetFocusedTextBox()
		local scale = root.AbsoluteSize.X / Kit.WIDTH
		covered = 0
		if scale > 0 and field and field:IsDescendantOf(scroll) and UserInputService.OnScreenKeyboardVisible then
			local top = UserInputService.OnScreenKeyboardPosition.Y
			covered = math.max(0, (root.AbsolutePosition.Y + root.AbsoluteSize.Y - top) / scale)
			fit()
			local under = field.AbsolutePosition.Y + field.AbsoluteSize.Y + 12 * scale - top
			if covered > 0 and under > 0 then
				scroll.CanvasPosition += Vector2.new(0, under)
			end
		else
			fit()
		end
	end
	for _, property in { "OnScreenKeyboardVisible", "OnScreenKeyboardPosition" } do
		table.insert(connections, UserInputService:GetPropertyChangedSignal(property):Connect(lift))
	end
	table.insert(connections, UserInputService.TextBoxFocused:Connect(lift))
	table.insert(connections, UserInputService.TextBoxFocusReleased:Connect(lift))
	task.delay(0.2, function()
		wanted = nil -- daqui em diante quem rola é o jogador
	end)

	-- kit: para o app desenhar algo que não está entre as peças daqui.
	local page: any = { root = root, list = list, colors = C, kit = Kit }

	function page.close()
		open = false
		for _, connection in connections do
			connection:Disconnect()
		end
		root:Destroy()
	end
	function page.scrolled(): number
		return scroll.CanvasPosition.Y
	end
	page.refresh = refresh

	-- O app com várias telas diz em qual está (nil é a principal). Uma tela nova começa do alto, e a
	-- principal volta para onde estava.
	page.homeAt = if last == nil then nil elseif last.step == nil then last.at else last.home
	function page.at(step: string?)
		page.step = step
		if last and last.step ~= step then
			wanted = if step == nil then last.home else nil
		end
	end

	function page.connect(signal: any, run: (...any) -> ())
		table.insert(connections, signal:Connect(run))
	end
	function page.every(seconds: number, run: () -> ())
		run()
		task.spawn(function()
			while true do
				task.wait(seconds)
				if not open then
					return
				end
				run()
			end
		end)
	end

	page.text = text

	-- actions: botões redondos à direita, { icon, colors, run } ou { face = userId, run }.
	function page.title(value: string, actions: any)
		local label = text(list, value, 27, { FontFace = Style.FontBlack, LayoutOrder = order() })
		for index, action in actions or {} do
			local x = -(index - 1) * 38
			if action.face then
				local photo = Kit.face(label, action.face, 30)
				photo.AnchorPoint = Vector2.new(1, 0.5)
				photo.Position = UDim2.new(1, x, 0.5, 0)
				Kit.hit(photo, action.run)
			else
				local button = Kit.round(label, action.icon, 30, action.colors, WHITE, action.run)
				button.AnchorPoint = Vector2.new(1, 0.5)
				button.Position = UDim2.new(1, x, 0.5, 0)
			end
		end
	end

	-- Devolve a função que apaga tudo o que a página ganhou depois daqui, para escrever de novo só
	-- essa parte (uma busca, sem perder o que foi digitado).
	function page.mark(): () -> ()
		local at = count
		return function()
			for _, item in list:GetChildren() do
				if item:IsA("GuiObject") and item.LayoutOrder > at then
					item:Destroy()
				end
			end
		end
	end

	-- O nome de uma parte da página, em letra pequena.
	function page.label(value: string)
		text(list, value, 11.5, {
			LayoutOrder = order(),
			Size = UDim2.new(1, -8, 0, 15),
			TextColor3 = C.muted,
		})
	end

	-- Troca o fundo da página toda.
	function page.paint(color: Color3)
		root.BackgroundColor3, band.BackgroundColor3 = color, color
	end

	-- Uma faixa de ponta a ponta da tela.
	function page.wide(height: number): Frame
		return box({ LayoutOrder = order(), Size = UDim2.new(1, SIDE * 2, 0, height) }, list)
	end

	-- Uma lista de escolhas que sobe de baixo. items: { text, color?, run }.
	function page.sheet(items: { any }, cancel: string)
		local cover: TextButton = make("TextButton", {
			AutoButtonColor = false,
			BackgroundColor3 = C.shadow,
			BackgroundTransparency = 1,
			Name = "Escolhas",
			Size = UDim2.fromScale(1, 1),
			Text = "",
			ZIndex = 8,
		}, root)
		local up = page.up
		local function close()
			page.up = up
			cover:Destroy()
		end
		page.up = close
		Kit.press(cover, close)
		local rows = #items
		local height = rows * 44 + 52
		local panel = box({ Position = UDim2.new(0, 10, 1, 0), Size = UDim2.new(1, -20, 0, height) }, cover)
		local function group(y: number, lines: number): Frame
			local card = box({
				BackgroundColor3 = C.card,
				BackgroundTransparency = 0,
				Position = UDim2.fromOffset(0, y),
				Size = UDim2.new(1, 0, 0, lines * 44),
			}, panel)
			Style.corner(card, UDim.new(0, 16))
			return card
		end
		local function entry(card: Frame, index: number, value: string, color: Color3, run: () -> ())
			local slot = box({
				Position = UDim2.fromOffset(0, (index - 1) * 44),
				Size = UDim2.new(1, 0, 0, 44),
			}, card)
			if index > 1 then
				box({ BackgroundColor3 = C.line, BackgroundTransparency = 0, Size = UDim2.new(1, 0, 0, 1) }, slot)
			end
			text(slot, value, 14, {
				Size = UDim2.fromScale(1, 1),
				TextColor3 = color,
				TextXAlignment = Enum.TextXAlignment.Center,
			})
			Kit.hit(slot, function()
				close()
				run()
			end).Name = `Escolha{index}`
		end
		local top = group(0, rows)
		for index, item in items do
			entry(top, index, item.text, item.color or C.ink, item.run)
		end
		entry(group(rows * 44 + 8, 1), 1, cancel, C.muted, function() end)
		TweenService:Create(cover, QUICK, { BackgroundTransparency = 0.6 }):Play()
		TweenService:Create(panel, QUICK, { Position = UDim2.new(0, 10, 1, -height - 24) }):Play()
	end

	-- Uma conversa: cabeçalho fixo, balões e o campo de escrever (veja Thread.luau).
	function page.thread(options: any): any
		scroll.Visible = false
		return Thread.build(Kit, page, connections, options)
	end

	-- Faixa colorida no alto, por trás do conteúdo.
	function page.hero(height: number, colors: { Color3 })
		local back = box({
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0,
			Name = "Topo",
			Size = UDim2.new(1, 0, 0, height),
		}, scroll)
		make("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, colors[1]),
				ColorSequenceKeypoint.new(Kit.STATUS / height, colors[1]),
				ColorSequenceKeypoint.new(1, colors[2]),
			}),
		}, back)
		band.BackgroundColor3 = colors[1]
	end

	-- Um espaço sem fundo, com as peças uma embaixo da outra, no meio.
	function page.block(gap: number?): Frame
		local frame = box({
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = order(),
			Size = UDim2.fromScale(1, 0),
		}, list)
		make("UIListLayout", {
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, gap or 0),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}, frame)
		return frame
	end

	-- options: color (outro fundo) ou colors (degradê), pad (embaixo e em cima).
	function page.card(options: any): Frame
		local pad = (options and options.pad) or 4
		local frame = box({
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = if options and options.colors then WHITE else (options and options.color) or C.card,
			BackgroundTransparency = 0,
			LayoutOrder = order(),
			Name = "Cartao",
			Size = UDim2.fromScale(1, 0),
		}, list)
		Style.corner(frame, UDim.new(0, 18))
		if options and options.colors then
			Kit.gradient(frame, options.colors, 40)
		end
		make("UIPadding", {
			PaddingBottom = UDim.new(0, pad),
			PaddingLeft = UDim.new(0, 14),
			PaddingRight = UDim.new(0, 14),
			PaddingTop = UDim.new(0, pad),
		}, frame)
		make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, frame)
		return frame
	end

	-- Uma faixa do cartão, com um risco separando da anterior. below: sem o risco.
	function page.slot(card: Instance, height: number, below: boolean?): Frame
		local first = true
		for _, item in card:GetChildren() do
			if item:IsA("GuiObject") then
				first = false
			end
		end
		local frame = box({ LayoutOrder = order(), Size = UDim2.new(1, 0, 0, height) }, card)
		if not first and not below then
			box({ BackgroundColor3 = C.line, BackgroundTransparency = 0, Size = UDim2.new(1, 0, 0, 1) }, frame)
		end
		return frame
	end

	-- options: color (do valor), strong (as duas partes em negrito), dark (cartão escuro ou
	-- colorido), below (sem risco) e height. Devolve a função que troca o valor (e a cor e o nome).
	function page.row(
		card: Instance,
		name: string,
		value: string,
		options: any
	): (value: string, color: Color3?, name: string?) -> ()
		local o = options or {}
		local size = if o.strong then 14 else 13
		local inside = box({ Size = UDim2.fromScale(1, 1) }, page.slot(card, o.height or 38, o.below or o.dark ~= nil))
		make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 8),
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		}, inside)
		local label = text(inside, name, size, {
			FontFace = if o.strong or o.dark then Style.FontBold else Style.Font,
			LayoutOrder = 1,
			Size = UDim2.fromOffset(0, 20),
			TextColor3 = o.nameColor or (if o.dark then WHITE elseif o.strong or o.plain then C.ink else C.muted),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		make("UIFlexItem", { FlexMode = Enum.UIFlexMode.Fill }, label)
		local shown = text(inside, value, size, {
			AutomaticSize = Enum.AutomaticSize.X,
			LayoutOrder = 2,
			Size = UDim2.fromOffset(0, 20),
			TextColor3 = o.color or (if o.dark then WHITE else C.ink),
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		return function(now: string, color: Color3?, newName: string?)
			shown.Text = now
			label.Text = newName or label.Text
			if color then
				shown.TextColor3 = color
			end
		end
	end

	-- Uma linha com ícone, título e um texto menor embaixo. Devolve a função que troca os dois.
	function page.item(card: Instance, icon: string, color: Color3, name: string, note: string): (string, string) -> ()
		local slot = page.slot(card, 52)
		local holder = box({
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromOffset(24, 24),
		}, slot)
		Icons.draw(holder, icon, color, C.card)
		local title = text(slot, name, 12.5, {
			Position = UDim2.fromOffset(35, 9),
			Size = UDim2.new(1, -35, 0, 17),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		local sub = text(slot, note, 12, {
			FontFace = Style.Font,
			Position = UDim2.fromOffset(35, 27),
			Size = UDim2.new(1, -35, 0, 16),
			TextColor3 = C.muted,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		return function(newName: string, newNote: string)
			title.Text, sub.Text = newName, newNote
		end
	end

	-- Texto corrido, que quebra em linhas. options: color, size, center, order, rich (com marcas de
	-- RichText) e wide (fora de um cartão).
	-- Devolve a função que troca o texto (e a cor).
	function page.note(card: Instance, value: string, options: any): (string, Color3?) -> ()
		local o = options or {}
		local label = text(card, value, o.size or 12, {
			FontFace = Style.Font,
			LayoutOrder = o.order or order(),
			RichText = o.rich == true,
			TextColor3 = o.color or C.muted,
			TextXAlignment = if o.center then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
		})
		Kit.grow(label, Kit.WIDTH - SIDE * 2 - (if o.wide then 0 else 28), 10)
		return function(now: string, color: Color3?)
			label.Text = now
			label.TextColor3 = color or label.TextColor3
		end
	end

	-- Barra de progresso. Devolve a função que muda a parte cheia (0 a 1).
	function page.bar(card: Instance, color: Color3?): (share: number) -> ()
		local slot = page.slot(card, 19, true)
		local back = box({
			BackgroundColor3 = C.line,
			BackgroundTransparency = 0,
			Size = UDim2.new(1, 0, 0, 9),
		}, slot)
		Style.corner(back, ROUND)
		local fill = box({ BackgroundColor3 = color or C.blue, BackgroundTransparency = 0 }, back)
		Style.corner(fill, ROUND)
		return function(share: number)
			fill.Size = UDim2.fromScale(math.clamp(share, 0, 1), 1)
			fill.Visible = share > 0
		end
	end

	-- Anéis de progresso, do maior para o menor. Devolve set(qual, parte de 0 a 1).
	function page.rings(card: Instance, colors: { Color3 }): (index: number, share: number) -> ()
		local slot = page.slot(card, RING_BOX + 10, true)
		local holder = box({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 6),
			Size = UDim2.fromOffset(RING_BOX, RING_BOX),
		}, slot)
		local setters = {}
		for index, color in colors do
			setters[index] = ring(holder, color, 62 - (index - 1) * 14.5, 12)
		end
		return function(index: number, share: number)
			setters[index](share)
		end
	end

	-- Botão só de texto, no meio de uma linha.
	function page.link(card: Instance, name: string, color: Color3, run: () -> ())
		local button: TextButton = make("TextButton", {
			AutoLocalize = false,
			BackgroundTransparency = 1,
			FontFace = Style.FontBold,
			Size = UDim2.fromScale(1, 1),
			Text = name,
			TextColor3 = color,
			TextSize = 13,
		}, page.slot(card, 38))
		Kit.press(button, run)
	end

	-- Volta à tela anterior do mesmo app. O B do controle faz o mesmo (page.up).
	function page.back(name: string, color: Color3, run: () -> ())
		page.up = run
		local slot = box({ LayoutOrder = order(), Size = UDim2.new(1, 0, 0, 20) }, list)
		local button: TextButton = make("TextButton", {
			AutoLocalize = false,
			BackgroundTransparency = 1,
			FontFace = Style.FontBold,
			Name = "Voltar",
			Position = UDim2.fromOffset(0, -6),
			Size = UDim2.new(0, 120, 1, 12),
			Text = `‹ {name}`,
			TextColor3 = color,
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, slot)
		Kit.press(button, run)
	end

	-- Botão cheio, da largura da página. Devolve a função que troca o texto e se dá para apertar.
	function page.button(name: string, colors: { Color3 }, run: () -> ()): (name: string, on: boolean) -> ()
		local back = box({
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0,
			LayoutOrder = order(),
			Name = "Botao",
			Size = UDim2.new(1, 0, 0, 44),
		}, list)
		Style.corner(back, UDim.new(0, 14))
		Kit.gradient(back, colors, 40)
		local label = text(back, name, 14.5, {
			Position = UDim2.fromOffset(10, 0),
			Size = UDim2.new(1, -20, 1, 0),
			TextColor3 = WHITE,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		local button: TextButton = make(
			"TextButton",
			{ BackgroundTransparency = 1, Name = "Apertar", Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 3 },
			back
		)
		Kit.press(button, run)
		return function(now: string, on: boolean)
			label.Text = now
			button.Interactable = on
			back.BackgroundTransparency = if on then 0 else 0.55
		end
	end

	-- Campo de texto num cartão. options: hint, value, icon e changed(texto).
	function page.field(card: Instance, options: any): TextBox
		local slot = page.slot(card, 38)
		local left = 0
		if options.icon then
			left = 26
			local holder = box({ Position = UDim2.new(0, 0, 0.5, -8), Size = UDim2.fromOffset(16, 16) }, slot)
			Icons.draw(holder, options.icon, C.muted, C.card)
		end
		local field: TextBox = make("TextBox", {
			AutoLocalize = false,
			BackgroundTransparency = 1,
			ClearTextOnFocus = false,
			FontFace = Style.Font,
			PlaceholderColor3 = C.muted,
			PlaceholderText = options.hint,
			Position = UDim2.fromOffset(left, 0),
			Size = UDim2.new(1, -left, 1, 0),
			Text = options.value,
			TextColor3 = C.ink,
			TextSize = 14,
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, slot)
		field:GetPropertyChangedSignal("Text"):Connect(function()
			options.changed(field.Text)
		end)
		return field
	end

	-- Uma pessoa: { userId, name, note, online?, second? (outra foto, num grupo), strong? (o texto
	-- menor em preto), side? (texto à direita), count?, actions? }. run: a linha vira um botão.
	-- actions, da direita para a esquerda: { icon, back, color, run } (botão redondo), { text, colors,
	-- color?, run } (pílula) ou { icon, color } (só o desenho).
	function page.person(card: Instance, person: any, run: (() -> ())?)
		local slot = page.slot(card, 52)
		local x = 46
		if person.second then
			local back = Kit.face(slot, person.second, 26)
			back.Position = UDim2.new(0, 0, 0.5, -6)
			local front = Kit.face(slot, person.userId, 26)
			front.Position = UDim2.new(0, 11, 0.5, 6)
			front.ZIndex = 2
			make("UIStroke", { Color = C.card, Thickness = 2 }, front)
		else
			Kit.face(slot, person.userId, 36, person.online)
		end
		local right = 0
		local function put(item: GuiObject, width: number)
			item.AnchorPoint = Vector2.new(1, 0.5)
			item.Position = UDim2.new(1, -right, 0.5, 0)
			item.ZIndex = 4
			right += width + 6
		end
		for _, action in person.actions or {} do
			if action.text then
				local width = Kit.pill(slot, action)
				put(width.button, width.width)
			elseif action.run then
				local button = Kit.round(slot, action.icon, 30, { action.back }, action.color, action.run)
				put(button, 30)
			else
				local holder = box({ Size = UDim2.fromOffset(18, 18) }, slot)
				Icons.draw(holder, action.icon, action.color, C.card)
				put(holder, 22)
			end
		end
		if (person.count or 0) > 0 then
			local label = Kit.count(slot, person.count, C.messages[2], 20)
			put(label, label.Size.X.Offset)
		elseif person.side then
			text(slot, person.side, 11.5, {
				FontFace = Style.Font,
				Size = UDim2.fromScale(1, 1),
				TextColor3 = C.muted,
				TextXAlignment = Enum.TextXAlignment.Right,
			})
			right += 42
		elseif run and right == 0 then
			text(slot, "›", 20, {
				FontFace = Style.Font,
				Size = UDim2.fromScale(1, 1),
				TextColor3 = C.muted,
				TextXAlignment = Enum.TextXAlignment.Right,
			})
			right = 14
		end
		text(slot, person.name, 13.5, {
			Position = UDim2.fromOffset(x, 9),
			Size = UDim2.new(1, -x - right, 0, 18),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		text(slot, person.note, 11.5, {
			FontFace = Style.Font,
			Position = UDim2.fromOffset(x, 27),
			Size = UDim2.new(1, -x - right, 0, 16),
			TextColor3 = if person.strong then C.ink else C.muted,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		if run then
			Kit.hit(slot, run)
		end
	end

	-- Teclado de números. pick recebe "0" a "9", "00" ou "" (apagar). low: 3 fileiras de 4 teclas,
	-- para o aparelho deitado, em vez de 4 de 3.
	function page.keypad(height: number, pick: (key: string) -> (), low: boolean?)
		local names = if low
			then { "1", "2", "3", "", "4", "5", "6", "00", "7", "8", "9", "0" }
			else { "1", "2", "3", "4", "5", "6", "7", "8", "9", "00", "0", "" }
		local columns = if low then 4 else 3
		local lines = #names / columns
		local gap = 6
		local frame = box({
			LayoutOrder = order(),
			Name = "Teclado",
			Size = UDim2.new(1, 0, 0, height * lines + gap * (lines - 1)),
		}, list)
		for index, name in names do
			local column, line = (index - 1) % columns, (index - 1) // columns
			local button: TextButton = make("TextButton", {
				AutoLocalize = false,
				BackgroundColor3 = if name == "" then C.track else C.card,
				FontFace = Style.FontBold,
				Name = if name == "" then "Apagar" else `Tecla{name}`,
				Position = UDim2.new(column / columns, column * gap / columns, 0, line * (height + gap)),
				Size = UDim2.new(1 / columns, gap / columns - gap, 0, height),
				Text = name,
				TextColor3 = C.ink,
				TextSize = 18,
			}, frame)
			Style.corner(button, UDim.new(0, 11))
			if name == "" then
				local holder = box({
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(20, 20),
				}, button)
				Icons.draw(holder, "apagar", C.ink, C.track)
			end
			Kit.press(button, function()
				pick(name)
			end)
		end
	end

	-- options: name, value, changed(valor), a cada movimento, e done(valor), ao soltar. De 0 a 100.
	function page.slider(card: Instance, options: any)
		local value = math.clamp(options.value, 0, 100)
		local slot = page.slot(card, 66)
		text(slot, options.name, 13.5, { FontFace = Style.Font, Position = UDim2.fromOffset(0, 11) })
		local number =
			text(slot, "", 13.5, { Position = UDim2.fromOffset(0, 11), TextXAlignment = Enum.TextXAlignment.Right })
		local track = box({
			BackgroundColor3 = C.track,
			BackgroundTransparency = 0,
			Position = UDim2.fromOffset(11, 44),
			Size = UDim2.new(1, -22, 0, 5),
		}, slot)
		Style.corner(track, ROUND)
		local fill = box({ BackgroundColor3 = C.blue, BackgroundTransparency = 0 }, track)
		Style.corner(fill, ROUND)
		local knob = box({
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = C.card,
			BackgroundTransparency = 0,
			Size = UDim2.fromOffset(22, 22),
			ZIndex = 2,
		}, track)
		Style.corner(knob, ROUND)
		make("UIStroke", { Color = C.shadow, Thickness = 1, Transparency = 0.85 }, knob)
		local hit: TextButton = make("TextButton", {
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundTransparency = 1,
			Name = "Arrastar",
			Position = UDim2.new(0, -14, 0.5, 0),
			Size = UDim2.new(1, 28, 0, 40),
			Text = "",
			ZIndex = 3,
		}, track)
		local function show()
			number.Text = tostring(value)
			fill.Size = UDim2.fromScale(value / 100, 1)
			fill.Visible = value > 0
			knob.Position = UDim2.fromScale(value / 100, 0.5)
		end
		local function put(now: number)
			now = math.clamp(math.round(now), 0, 100)
			if now ~= value then
				value = now
				show()
				options.changed(value)
			end
		end
		show()
		hit.InputBegan:Connect(function(input: InputObject)
			local kind = input.UserInputType
			if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then
				return
			end
			scroll.ScrollingEnabled = false
			local function follow(at: Vector3)
				put((at.X - track.AbsolutePosition.X) / track.AbsoluteSize.X * 100)
			end
			follow(input.Position)
			local moved, ended
			moved = UserInputService.InputChanged:Connect(function(other: InputObject)
				if
					other == input
					or (kind ~= Enum.UserInputType.Touch and other.UserInputType == Enum.UserInputType.MouseMovement)
				then
					follow(other.Position)
				end
			end)
			ended = UserInputService.InputEnded:Connect(function(other: InputObject)
				if other == input or (kind ~= Enum.UserInputType.Touch and other.UserInputType == kind) then
					moved:Disconnect()
					ended:Disconnect()
					scroll.ScrollingEnabled = true
					options.done(value)
				end
			end)
			table.insert(connections, moved)
			table.insert(connections, ended)
		end)
		-- Controle: cada toque no botão sobe 10 e, depois do 100, volta ao 0.
		hit.Activated:Connect(function(input: InputObject)
			if input.UserInputType.Name:match("^Gamepad") then
				put(if value >= 100 then 0 else value + 10)
				options.done(value)
			end
		end)
	end

	-- Duas ou mais opções lado a lado. options: name, list = { { id, texto } }, value e pick(id).
	function page.choice(card: Instance, options: any)
		local slot = page.slot(card, 82)
		text(slot, options.name, 13.5, { FontFace = Style.Font, Position = UDim2.fromOffset(0, 10) })
		local back = box({
			BackgroundColor3 = C.line,
			BackgroundTransparency = 0,
			Position = UDim2.fromOffset(0, 36),
			Size = UDim2.new(1, 0, 0, 37),
		}, slot)
		Style.corner(back, UDim.new(0, 11))
		local wide = 1 / #options.list
		for index, one in options.list do
			local on = one[1] == options.value
			local button: TextButton = make("TextButton", {
				AutoButtonColor = false,
				AutoLocalize = false,
				BackgroundColor3 = C.card,
				BackgroundTransparency = if on then 0 else 1,
				FontFace = Style.FontBold,
				Position = UDim2.new(wide * (index - 1), 3, 0, 3),
				Size = UDim2.new(wide, -6, 1, -6),
				Text = one[2],
				TextColor3 = if on then C.ink else C.muted,
				TextSize = 12.5,
			}, back)
			Style.corner(button, UDim.new(0, 9))
			Kit.press(button, function()
				if not on then
					options.pick(one[1])
				end
			end)
		end
	end

	-- options: name, note (embaixo do nome), value e changed(ligado).
	function page.switch(card: Instance, options: any)
		local on = options.value == true
		local slot = page.slot(card, 46)
		text(slot, options.name, 13.5, {
			FontFace = Style.Font,
			Position = UDim2.fromOffset(0, if options.note then 5 else 0),
			Size = if options.note then UDim2.new(1, -52, 0, 18) else UDim2.new(1, -52, 1, 0),
		})
		if options.note then
			text(slot, options.note, 11, {
				FontFace = Style.Font,
				Position = UDim2.fromOffset(0, 24),
				Size = UDim2.new(1, -52, 0, 15),
				TextColor3 = C.muted,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
		end
		local back = box({
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundTransparency = 0,
			Position = UDim2.fromScale(1, 0.5),
			Size = UDim2.fromOffset(44, 26),
		}, slot)
		Style.corner(back, ROUND)
		local knob = box({
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = C.card,
			BackgroundTransparency = 0,
			Size = UDim2.fromOffset(22, 22),
		}, back)
		Style.corner(knob, ROUND)
		local function goal(): (UDim2, Color3)
			return UDim2.new(0, if on then 20 else 2, 0.5, 0), if on then C.switch else C.track
		end
		knob.Position, back.BackgroundColor3 = goal()
		local hit: TextButton = make(
			"TextButton",
			{ BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 3 },
			slot
		)
		Kit.press(hit, function()
			on = not on
			local place, color = goal()
			TweenService:Create(knob, QUICK, { Position = place }):Play()
			TweenService:Create(back, QUICK, { BackgroundColor3 = color }):Play()
			options.changed(on)
		end)
	end

	return page
end

return Kit
