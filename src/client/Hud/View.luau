--!strict
-- O desenho da HUD (VOX-121). Monta todas as peças para a tela atual (PC ou toque) e só
-- mostra as que têm valor. Quem manda nos valores é o init; aqui não há regra de jogo.
--
-- As medidas são as da tela de referência (Hud.PC e Hud.TOUCH); a raiz inteira cresce ou
-- diminui com um UIScale.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Icons = require(ReplicatedStorage.Shared.Icons)
local Rules = require(ReplicatedStorage.Shared.Core.Hud)
local Slot = require(ReplicatedStorage.Shared.Slot)
local Style = require(ReplicatedStorage.Shared.Style)

local Dial = require(script.Parent.Dial)

local View = {}

local DARK = Style.Colors.hud
local WHITE = Color3.new(1, 1, 1)
local SOFT = Color3.fromRGB(195, 202, 219)
local PANEL = 0.38 -- transparência dos fundos
local HELD = Color3.fromRGB(120, 134, 148) -- item na mão
local DISC = 0.18 -- e das bolinhas dos ícones
local PHONE = Vector2.new(286, 560) -- o aparelho
local PHONE_LOW = 430 -- a altura dele no celular deitado: menos conteúdo, letras maiores
-- Toque, dentro do carro: onde fica o botão do celular, a partir do canto de cima à direita.
local CAR_PHONE = Vector2.new(-41, 162)
local CAR_PHONE_PORTRAIT = 222 -- em pé, embaixo do dinheiro
local PHONE_SHARE = 0.605 -- PC: quanto da altura da tela ele ocupa
local FILL_TIME = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PHONE_TIME = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local BLINK = TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)

export type Screen = {
	touch: boolean,
	size: Vector2, -- a tela sem o recorte da câmera
	scale: number,
	left: number, -- toque: onde acabam os botões do Roblox (pixels)
	top: number, -- altura da barra de cima (pixels)
	sideTop: number, -- PC: onde acaba o chat (pixels)
	jump: { center: Vector2, radius: number }?, -- toque: o botão de pular
}

export type Options = {
	parent: Instance,
	-- conteúdo do mapa, do celular e, no toque, dos controles do carro (sobrevive às trocas de tela)
	frames: { [string]: GuiObject },
	buttons: { [string]: TextButton }, -- toque nos botões redondos (idem)
	onItem: (index: number) -> (),
	onCash: () -> (),
}

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local instance: any = Instance.new(className)
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function box(props: { [string]: any }, parent: Instance?): Frame
	local base: { [string]: any } = { BackgroundTransparency = 1, BorderSizePixel = 0 }
	for key, value in props do
		base[key] = value
	end
	return make("Frame", base, parent)
end

local function list(parent: Instance, gap: number, props: { [string]: any }?)
	local base: { [string]: any } = { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, gap) }
	for key, value in props or {} do
		base[key] = value
	end
	make("UIListLayout", base, parent)
end

local function pad(parent: Instance, x: number, y: number)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, x),
		PaddingRight = UDim.new(0, x),
		PaddingTop = UDim.new(0, y),
		PaddingBottom = UDim.new(0, y),
	}, parent)
end

local ROUND = UDim.new(1, 0)

-- Texto que cresce com o conteúdo. outline: contorno escuro, para ler em cima do jogo.
local function text(props: { [string]: any }, parent: Instance, outline: number?): TextLabel
	local base: { [string]: any } = {
		BackgroundTransparency = 1,
		FontFace = Style.FontBold,
		TextColor3 = WHITE,
		TextSize = 14,
		AutomaticSize = Enum.AutomaticSize.XY,
		AutoLocalize = false,
		Text = "",
	}
	for key, value in props do
		base[key] = value
	end
	local label: TextLabel = make("TextLabel", base, parent)
	if outline then
		make("UIStroke", { Color = Color3.fromRGB(10, 12, 20), Thickness = outline, Transparency = 0.1 }, label)
	end
	return label
end

local function disc(size: number, props: { [string]: any }, parent: Instance): Frame
	local base: { [string]: any } = {
		BackgroundColor3 = DARK,
		BackgroundTransparency = DISC,
		Size = UDim2.fromOffset(size, size),
	}
	for key, value in props do
		base[key] = value
	end
	local frame = box(base, parent)
	Style.corner(frame, ROUND)
	return frame
end

local function iconIn(parent: Instance, name: string, color: Color3, part: number)
	local holder = box({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(part, part),
	}, parent)
	return Icons.draw(holder, name, color)
end

-- A barra em cápsula. Devolve a função que muda o valor.
local function capsule(
	parent: Instance,
	color: Color3,
	props: { [string]: any }
): (fraction: number, mark: number?, tone: Color3?) -> ()
	local base: { [string]: any } = {
		BackgroundColor3 = color:Lerp(DARK, 0.74),
		BackgroundTransparency = 0.2,
	}
	for key, value in props do
		base[key] = value
	end
	local track = box(base, parent)
	Style.corner(track, ROUND)
	make("UIStroke", { Color = Color3.fromRGB(10, 12, 20), Thickness = 1.5, Transparency = 0.25 }, track)
	local fill = box({ Name = "Cheio", BackgroundColor3 = color, BackgroundTransparency = 0 }, track)
	Style.corner(fill, ROUND)
	local line = box({
		Name = "Risco",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Color3.fromRGB(10, 12, 20),
		BackgroundTransparency = 0.25,
		Size = UDim2.new(0, 2, 1, 0),
		ZIndex = 2,
		Visible = false,
	}, track)
	local shown: number? = nil
	return function(fraction: number, mark: number?, tone: Color3?)
		fill.BackgroundColor3 = tone or color
		track.BackgroundColor3 = (tone or color):Lerp(DARK, 0.74)
		if fraction ~= shown then
			local size = UDim2.fromScale(fraction, 1)
			if shown == nil then
				fill.Size = size
			else
				TweenService:Create(fill, FILL_TIME, { Size = size }):Play()
			end
			fill.Visible = fraction > 0
			shown = fraction
		end
		line.Visible = mark ~= nil
		if mark then
			line.Position = UDim2.fromScale(mark, 0)
		end
	end
end

function View.new(options: Options)
	local gui: ScreenGui = make("ScreenGui", {
		Name = "VoxelHud",
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		DisplayOrder = 5,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, options.parent)
	local self = { gui = gui }

	local root: Frame? = nil
	-- O que cada encaixe faz com o valor (nil = some).
	local updates: { [string]: (view: any) -> () } = {}
	local labels: { [string]: (label: Rules.Label?) -> () } = {}
	local setPhone: (open: boolean, animate: boolean) -> () = function() end
	local setCrowded: (crowded: boolean) -> () = function() end
	local setCovered: () -> () = function() end
	local covered = false -- a janela de um módulo está na frente
	local setCar: (on: boolean) -> () = function() end
	local inCar = false -- o velocímetro está na tela
	local phoneUp = false -- no toque, o telefone aberto esconde a barra de itens

	-- Os efeitos com tempo, em cima das barras: ícone e relógio, lado a lado.
	local function effects(parent: Instance, layout: Rules.Layout)
		local row = box({
			Name = "efeitos",
			LayoutOrder = 0,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, layout.circle),
			Visible = false,
		}, parent)
		list(row, 10, { FillDirection = Enum.FillDirection.Horizontal })
		local drawn = ""
		local clocks: { TextLabel } = {}
		updates.efeitos = function(view: any)
			local wanted = if view then view.list else {}
			row.Visible = #wanted > 0
			local names = {}
			for index, one in wanted do
				names[index] = one.icon
			end
			local signature = table.concat(names, " ")
			if signature ~= drawn then
				drawn = signature
				table.clear(clocks)
				for _, child in row:GetChildren() do
					if child:IsA("Frame") then
						child:Destroy()
					end
				end
				for index, one in wanted do
					local chip = box({
						Name = one.icon,
						LayoutOrder = index,
						AutomaticSize = Enum.AutomaticSize.X,
						Size = UDim2.fromScale(0, 1),
					}, row)
					list(chip, 5, {
						FillDirection = Enum.FillDirection.Horizontal,
						VerticalAlignment = Enum.VerticalAlignment.Center,
					})
					local holder = box({
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromScale(0.72, 0.72),
					}, disc(layout.circle, { LayoutOrder = 1 }, chip))
					Icons.show(holder, one.icon, Style.Colors.cash)
					clocks[index] = text({ LayoutOrder = 2, TextSize = layout.job }, chip, 1.5)
				end
			end
			for index, one in wanted do
				clocks[index].Text = one.text
			end
		end
	end

	local function bars(parent: Instance, layout: Rules.Layout)
		effects(parent, layout)
		for order, name in Rules.BARS do
			local color = Rules.BAR_COLORS[name]
			local row = box({
				Name = name,
				LayoutOrder = order,
				Size = UDim2.fromOffset(layout.barWidth, layout.circle),
				Visible = false,
			}, parent)
			local circle = disc(layout.circle, {}, row)
			local icon = iconIn(circle, name, color, 0.66)
			local glow = make("UIStroke", { Color = color, Thickness = 2.5, Enabled = false }, circle)
			local set = capsule(row, color, {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, layout.circle + 5, 0.5, 0),
				Size = UDim2.new(1, -layout.circle - 5, 0, layout.bar),
			})
			local blink: Tween? = nil
			updates[name] = function(view: Rules.Bar?)
				row.Visible = view ~= nil
				local alert = view ~= nil and view.alert == true
				if alert and blink == nil then
					glow.Enabled = true
					glow.Transparency = 0
					local tween = TweenService:Create(glow, BLINK, { Transparency = 0.85 })
					tween:Play()
					blink = tween
				elseif not alert and blink then
					blink:Cancel()
					blink = nil
					glow.Enabled = false
				end
				local tone = if alert then Style.Colors.critico else color
				icon.color(tone)
				glow.Color = tone
				if view then
					local fraction, mark = Rules.bar(view)
					set(fraction, mark, tone)
				end
			end
		end
	end

	local function map(parent: Instance, layout: Rules.Layout, order: number, gap: number)
		local holder = box({
			Name = "mapa",
			LayoutOrder = order,
			Size = UDim2.fromOffset(layout.map.X, layout.map.Y + gap),
			Visible = false,
		}, parent)
		local edge = box({
			Name = "Borda",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.fromOffset(layout.map.X, layout.map.Y),
			BackgroundColor3 = DARK,
			BackgroundTransparency = 0.3,
		}, holder)
		Style.corner(edge)
		local canvas = options.frames.mapa
		canvas.Parent = edge
		-- A borda fica por cima do desenho do mapa.
		local rim = box({ Size = UDim2.fromScale(1, 1), ZIndex = 2 }, edge)
		Style.corner(rim)
		make("UIStroke", { Color = DARK, Thickness = 2, Transparency = 0.1 }, rim)
		local arrow = disc(22, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.72),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0,
			ZIndex = 3,
		}, edge)
		make("UIStroke", { Color = DARK, Thickness = 1.5 }, arrow)
		iconIn(arrow, "seta", DARK, 0.8)
		local north = disc(16, {
			Name = "Norte",
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 0,
			ZIndex = 4,
		}, edge)
		text({
			AutomaticSize = Enum.AutomaticSize.None,
			Size = UDim2.fromScale(1, 1),
			TextSize = 10,
			Text = "N",
		}, north)
		local distance = text({
			Name = "Distancia",
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -7, 1, -7),
			BackgroundColor3 = DARK,
			BackgroundTransparency = DISC,
			TextSize = if layout == Rules.PC then 12 else 10,
			ZIndex = 4,
		}, edge)
		pad(distance, 8, 3)
		Style.corner(distance, ROUND)
		updates.mapa = function(view: any)
			holder.Visible = view ~= nil
			if view then
				local spot = Rules.edge(-(view.heading or 0), layout.map)
				north.Position = UDim2.new(0.5, spot.X, 0.5, spot.Y)
				distance.Text = view.distance or ""
				distance.Visible = view.distance ~= nil and view.distance ~= ""
			end
		end
	end

	-- Número e bolinha com o arco colorido (dinheiro, XP e nível).
	local function counter(
		parent: Instance,
		layout: Rules.Layout,
		name: string,
		color: Color3,
		order: number
	): (Frame, TextLabel)
		local row = box({
			Name = name,
			LayoutOrder = order,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, layout.ring),
		}, parent)
		list(row, 8, {
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
		})
		local amount = text({ LayoutOrder = 1, TextSize = layout.money }, row, 2)
		local ring = disc(layout.ring, { LayoutOrder = 2 }, row)
		iconIn(ring, name, color, 0.62)
		iconIn(ring, "arco", color, 1)
		return row, amount
	end

	-- onClick: a linha toda aceita o toque.
	local function money(
		parent: Instance,
		layout: Rules.Layout,
		name: string,
		color: Color3,
		order: number,
		onClick: (() -> ())?
	)
		local shown: Frame, amount: TextLabel
		if onClick then
			shown = box({
				Name = name,
				LayoutOrder = order,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, layout.ring),
			}, parent)
			_, amount = counter(shown, layout, name, color, 1)
			local area: TextButton = make("TextButton", {
				Name = "Toque",
				AnchorPoint = Vector2.new(0, 0.5),
				BackgroundTransparency = 1,
				Position = UDim2.fromScale(0, 0.5),
				Selectable = false,
				Size = UDim2.new(1, 0, 1, 8), -- mais alta que a linha, para o dedo
				Text = "",
				ZIndex = 5,
			}, shown)
			area.Activated:Connect(onClick)
		else
			shown, amount = counter(parent, layout, name, color, order)
		end
		shown.Visible = false
		updates[name] = function(view: any)
			shown.Visible = view ~= nil
			if view then
				amount.Text = tostring(view.text or view.amount or 0)
			end
		end
	end

	-- O que some do canto de cima quando um menu abre no celular (sobra só o dinheiro).
	local extras: { [GuiObject]: boolean } = {}
	local quiet = false
	local function extra(item: GuiObject, on: boolean)
		extras[item] = on
		item.Visible = on and not quiet
	end

	local function corner(parent: Instance, layout: Rules.Layout, touch: boolean, top: number)
		local column = box({
			Name = "CantoDeCima",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -layout.margin, 0, top),
			AutomaticSize = Enum.AutomaticSize.XY,
		}, parent)
		list(column, 5, { HorizontalAlignment = Enum.HorizontalAlignment.Right })
		local stars = box({
			Name = "procurado",
			LayoutOrder = 1,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, layout.star),
			Visible = false,
		}, column)
		list(stars, 4, { FillDirection = Enum.FillDirection.Horizontal })
		local drawn = {}
		for index = 1, Rules.STARS do
			local cell = box({ LayoutOrder = index, Size = UDim2.fromOffset(layout.star, layout.star) }, stars)
			-- A sombra é a mesma estrela, escura e um pouco maior, atrás.
			iconIn(cell, "estrela", Color3.fromRGB(10, 12, 20), 1.22)
			drawn[index] = iconIn(cell, "estrela", WHITE, 1)
		end
		updates.procurado = function(view: any)
			local count = if view then Rules.stars(view.stars) else 0
			extra(stars, count > 0)
			for index, star in drawn do
				star.color(if index > Rules.STARS - count then WHITE else Color3.fromRGB(62, 68, 84))
			end
		end
		money(column, layout, "cash", Style.Colors.cash, 2, options.onCash)
		money(column, layout, "banco", Style.Colors.bank, 3)
		money(column, layout, "dinheiro", Style.Colors.money, 4)

		-- XP e nível lado a lado, embaixo do dinheiro.
		local progress = box({
			Name = "nivel",
			LayoutOrder = 5,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, layout.ring),
			Visible = false,
		}, column)
		list(progress, if touch then 10 else 14, { FillDirection = Enum.FillDirection.Horizontal })
		local _, xp = counter(progress, layout, "xp", Style.Colors.xp, 1)
		local _, level = counter(progress, layout, "nivel", Style.Colors.level, 2)
		updates.nivel = function(view: any)
			extra(progress, view ~= nil)
			if view then
				xp.Text = view.xp
				level.Text = view.level
			end
		end

		local job = text({
			Name = "profissao",
			LayoutOrder = 6,
			TextSize = layout.job,
			Visible = false,
		}, column, 2)
		local staff = text({
			Name = "staff",
			LayoutOrder = 7,
			FontFace = Style.Font,
			TextSize = layout.job,
			TextColor3 = Style.Colors.warn,
			BackgroundColor3 = DARK,
			BackgroundTransparency = PANEL,
			Visible = false,
		}, column)
		pad(staff, if touch then 9 else 11, if touch then 3 else 5)
		Style.corner(staff, ROUND)
		for name, label in { profissao = job, staff = staff } do
			updates[name] = function(view: any)
				extra(label, view ~= nil)
				if view then
					label.Text = view.text
				end
			end
		end
	end

	local function items(parent: Instance, layout: Rules.Layout, touch: boolean, shift: number, bottom: number): Frame
		local row = box({
			Name = "itens",
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, shift, 1, -bottom),
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, layout.item),
			Visible = false,
		}, parent)
		list(row, 5, { FillDirection = Enum.FillDirection.Horizontal })
		local hasItems = false
		local cells = {}
		for index = 1, Rules.ITEMS do
			local cell: TextButton = make("TextButton", {
				Name = tostring(index),
				LayoutOrder = index,
				AutoButtonColor = false,
				BackgroundColor3 = DARK,
				BackgroundTransparency = PANEL,
				Selectable = false,
				Size = UDim2.fromOffset(layout.item, layout.item),
				Text = "",
			}, row)
			Style.corner(cell, UDim.new(0, if touch then 5 else 6))
			local border = Slot.border(cell, if touch then 5 else 6)
			if not touch then
				text({
					AnchorPoint = Vector2.new(0, 1),
					FontFace = Style.Font,
					Position = UDim2.fromScale(0.09, 0.95),
					TextSize = 10,
					Text = tostring(index),
					ZIndex = 3,
				}, cell, 1)
			end
			local holder = box({
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.52, 0.52),
			}, cell)
			-- Desenho do próprio módulo: ocupa quase o espaço todo.
			local canvas = box({
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.94, 0.94),
			}, cell)
			local amount = text({
				AnchorPoint = Vector2.new(0, 0.5),
				Position = Slot.AMOUNT,
				TextSize = if touch then 10 else 12,
				ZIndex = 3,
			}, cell, 1)
			cell.Activated:Connect(function()
				options.onItem(index)
			end)
			cells[index] =
				{ cell = cell, border = border, holder = holder, canvas = canvas, amount = amount, icon = "" }
		end
		updates.itens = function(view: any)
			hasItems = view ~= nil
			row.Visible = hasItems and not covered and not (touch and (phoneUp or inCar))
			if view == nil then
				return
			end
			for index, cell in cells do
				local item = view.items and view.items[index]
				local icon = if item then item.icon or "" else ""
				if icon ~= cell.icon then
					cell.icon = icon
					cell.holder:ClearAllChildren()
					cell.canvas:ClearAllChildren()
					if item and item.draw then
						item.draw(cell.canvas)
					elseif icon ~= "" then
						Icons.show(cell.holder, icon, WHITE)
					end
				end
				cell.amount.Text = if item and item.amount and item.amount > 1 then tostring(item.amount) else ""
				local on = view.selected == index
				cell.border(WHITE, if on then 0 else 0.4)
				cell.cell.BackgroundColor3 = if on then HELD else DARK
				cell.cell.BackgroundTransparency = if on then 0.4 else PANEL
			end
		end
		setCovered = function()
			row.Visible = hasItems and not covered and not (touch and (phoneUp or inCar))
		end
		return row
	end

	local function info(parent: Instance, touch: boolean, pixels: number)
		local size = if touch then 0.72 else 1
		local function panel(name: string): Frame
			local frame = box({
				Name = name,
				AutomaticSize = Enum.AutomaticSize.XY,
				BackgroundColor3 = DARK,
				BackgroundTransparency = PANEL,
				LayoutOrder = 1,
				Visible = false,
			}, parent)
			make("UIScale", { Scale = size }, frame)
			Style.corner(frame, UDim.new(0, 14))
			pad(frame, 16, 9)
			list(frame, 12, {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
			})
			return frame
		end

		local gun = panel("arma")
		local picture = box({ LayoutOrder = 1, Size = UDim2.fromOffset(34, 34) }, gun)
		local column = box({ LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.XY }, gun)
		list(column, 1)
		local ammo = text({ LayoutOrder = 1, RichText = true, TextSize = 25 }, column)
		local gunName = text({ LayoutOrder = 2, FontFace = Style.Font, TextSize = 13, TextColor3 = SOFT }, column)
		local gunIcon = ""
		updates.arma = function(view: any)
			gun.Visible = view ~= nil
			if view == nil then
				return
			end
			local icon = view.icon or "pistola"
			if icon ~= gunIcon then
				gunIcon = icon
				picture:ClearAllChildren()
				Icons.show(picture, icon, WHITE)
			end
			ammo.Visible = view.ammo ~= nil
			ammo.Text = `{view.ammo or 0}`
				.. (if view.reserve then `<font size="17" color="#A5ADC0"> / {view.reserve}</font>` else "")
			gunName.Text = view.name or ""
		end

		if not touch then
			local _, _, show = Dial.new(parent, { pixels = pixels, scale = 1, button = 37, reach = 147 })
			updates.veiculo = function(view: any)
				show(view)
				setCar(view ~= nil)
			end
		end
	end

	-- O aparelho. O conteúdo é do módulo do celular.
	local function phone(parent: Instance, layout: Rules.Layout, touch: boolean, area: Vector2)
		local tall = if touch and area.X > area.Y then PHONE_LOW else PHONE.Y
		local size = if touch
			then math.min(1, (area.Y - 16) / tall, (area.X - 16) / PHONE.X)
			else area.Y * PHONE_SHARE / tall
		local shut = UDim2.new(1, -layout.margin, 1, tall * size + 40)
		local open = UDim2.new(1, -layout.margin, 1, if touch then -8 else -layout.margin)
		local body = box({
			Name = "celular",
			AnchorPoint = Vector2.new(1, 1),
			Position = shut,
			Size = UDim2.fromOffset(PHONE.X, tall),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0,
			Active = true, -- o toque não passa para o jogo
			Visible = false,
			ZIndex = 10,
		}, parent)
		make("UIScale", { Scale = size }, body)
		Style.corner(body, UDim.new(0, 44))
		local metal = Style.Phone.metal
		make("UIGradient", {
			Rotation = 30,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, metal[1]),
				ColorSequenceKeypoint.new(0.18, metal[2]),
				ColorSequenceKeypoint.new(0.8, metal[3]),
				ColorSequenceKeypoint.new(1, metal[4]),
			}),
		}, body)
		local canvas = options.frames.celular
		canvas.Parent = body
		local token = 0
		return function(show: boolean, animate: boolean)
			token += 1
			local mine = token
			if not animate then
				body.Position = if show then open else shut
				body.Visible = show
				return
			end
			body.Visible = true
			TweenService:Create(body, PHONE_TIME, { Position = if show then open else shut }):Play()
			if not show then
				task.delay(PHONE_TIME.Time, function()
					if token == mine then
						body.Visible = false
					end
				end)
			end
		end,
			tall * size
	end

	-- Botões redondos do toque, em volta do pulo do Roblox.
	local function touchButtons(parent: Instance, screen: Screen)
		local jump = screen.jump or { center = Vector2.new(screen.size.X - 60, screen.size.Y - 55), radius = 35 }
		local unit = jump.radius / 37 / screen.scale
		local center = jump.center / screen.scale
		local holders: { [string]: Frame } = {}
		local function button(name: string, icon: string, dx: number, dy: number, size: number)
			local holder = disc(size * unit, {
				Name = name,
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = PANEL,
				Position = UDim2.fromOffset(center.X + dx * unit, center.Y + dy * unit),
				Visible = false,
			}, parent)
			make("UIStroke", { Color = WHITE, Thickness = 2, Transparency = 0.7 }, holder)
			iconIn(holder, icon, WHITE, 0.52)
			options.buttons[name].Parent = holder
			holders[name] = holder
		end
		button("correr", "sprint", -72, 16, 50)
		button("celular", "celular", 4, -74, 46)
		button("inventario", "bolsa", -56, -46, 46)
		return holders
	end

	-- Monta tudo para esta tela. O init aplica os valores de novo em seguida.
	function self.build(screen: Screen)
		for _, item in options.frames do
			item.Parent = nil
		end
		for _, item in options.buttons do
			item.Parent = nil
		end
		if root then
			root:Destroy()
		end
		table.clear(updates)
		table.clear(extras)
		quiet, inCar = false, false
		table.clear(labels)
		local touch = screen.touch
		local layout: Rules.Layout = if touch then Rules.TOUCH else Rules.PC
		local scale = screen.scale
		local size = screen.size / scale -- a tela, nas medidas de referência
		local portrait = size.Y > size.X
		local frame = box({ Name = "Raiz", Size = UDim2.fromScale(1 / scale, 1 / scale) }, gui)
		make("UIScale", { Scale = scale }, frame)
		root = frame
		-- Tudo menos os avisos: some quando a janela de um módulo abre.
		local main = box({ Name = "Fixos", Size = UDim2.fromScale(1, 1) }, frame)

		-- Canto do mini-mapa e das barras.
		local side: Frame
		if touch then
			local beside = not portrait
			side = box({
				Name = "CantoDoMapa",
				Position = if beside
					then UDim2.fromOffset(screen.left / scale + 8, 12) -- o "N" passa um pouco da borda
					else UDim2.fromOffset(layout.margin, screen.top / scale + 6),
				AutomaticSize = Enum.AutomaticSize.XY,
			}, main)
			list(side, if beside then 10 else 6, {
				FillDirection = if beside then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
			})
			map(side, layout, 1, 0)
			local stack = box({ LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.XY }, side)
			list(stack, 4)
			if beside then
				make("UIPadding", { PaddingTop = UDim.new(0, 4) }, stack)
			end
			bars(stack, layout)
		else
			side = box({
				Name = "CantoDoMapa",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, layout.margin, 1, -layout.margin),
				AutomaticSize = Enum.AutomaticSize.XY,
			}, main)
			list(side, 4)
			bars(side, layout)
			map(side, layout, 10, 2)
		end

		-- Em pé, a tela é estreita: o dinheiro desce para baixo dos botões do topo.
		local topAt = if not touch then 22 elseif portrait then screen.top / scale + 6 else 10
		corner(main, layout, touch, topAt)

		-- Itens e o aviso de baixo, logo acima deles (sem itens, ele desce).
		local shift = if touch and not portrait then -14 else 0
		local bottom = if touch then (if portrait then 150 else 14) else layout.margin
		-- Itens e avisos ficam numa camada só, que some quando um menu abre no celular.
		local layer = box({ Name = "Avisos", Size = UDim2.fromScale(1, 1) }, frame)
		local bag = items(layer, layout, touch, shift, bottom)
		local below = text({
			Name = "AvisoDeBaixo",
			AnchorPoint = Vector2.new(0.5, 1),
			RichText = true,
			TextSize = layout.label,
			TextWrapped = true,
			Visible = false,
		}, layer, 2)
		make("UISizeConstraint", { MaxSize = Vector2.new(math.min(560, size.X * 0.6), 200) }, below)
		local function placeBelow()
			local up = if bag.Visible then layout.item + (if touch then 10 else 16) else 4
			below.Position = UDim2.new(0.5, shift, 1, -bottom - up)
		end
		bag:GetPropertyChangedSignal("Visible"):Connect(placeBelow)
		placeBelow()
		labels.baixo = function(label)
			below.Visible = label ~= nil
			if label then
				below.Text = Rules.rich(label.text, label.accent)
			end
		end

		-- Aviso da esquerda: no PC, abaixo do chat; no toque, abaixo do mapa.
		local note = box({
			Name = "AvisoDaEsquerda",
			AutomaticSize = Enum.AutomaticSize.XY,
			BackgroundColor3 = DARK,
			BackgroundTransparency = 0,
			Visible = false,
		}, layer)
		Style.corner(note, Style.CornerSmall)
		make("UIGradient", {
			Transparency = NumberSequence.new(0.12, 0.5),
		}, note)
		make("UIStroke", { Color = WHITE, Thickness = 1, Transparency = 0.84 }, note)
		pad(note, if touch then 10 else 14, if touch then 6 else 10)
		local noteText = text({
			FontFace = Style.Font,
			RichText = true,
			TextSize = layout.side,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, note)
		make("UISizeConstraint", { MaxSize = Vector2.new(layout.sideWidth - 28, 200) }, noteText)
		local function placeNote()
			if touch then
				local spot = (side.AbsolutePosition - gui.AbsolutePosition) / scale
				local tall = math.max(side.AbsoluteSize.Y / scale, 20)
				note.Position = UDim2.fromOffset(spot.X, spot.Y + tall + 8)
			else
				note.Position = UDim2.fromOffset(layout.margin, screen.sideTop / scale)
			end
		end
		side:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeNote)
		placeNote()
		labels.esquerda = function(label)
			note.Visible = label ~= nil
			if label then
				noteText.Text = Rules.rich(label.text, label.accent)
			end
		end

		-- Aviso grande.
		local middle = box({
			Name = "AvisoDoCentro",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, if touch and not portrait then 0.32 else 0.24),
			Size = UDim2.fromScale(if portrait then 0.92 else 0.7, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Visible = false,
			ZIndex = 6,
		}, layer)
		list(middle, 6, { HorizontalAlignment = Enum.HorizontalAlignment.Center })
		local big = text({
			LayoutOrder = 1,
			FontFace = Style.FontBlack,
			RichText = true,
			TextSize = layout.big,
			TextWrapped = true,
		}, middle, 2.5)
		local small = text({ LayoutOrder = 2, RichText = true, TextSize = layout.sub, TextWrapped = true }, middle, 2)
		local grow = make("UIScale", {}, big)
		local shown: number? = nil
		labels.centro = function(label)
			middle.Visible = label ~= nil
			if label then
				big.Text = Rules.rich(label.text, label.accent)
				small.Text = if label.sub then Rules.rich(label.sub, label.accent) else ""
				small.Visible = label.sub ~= nil and label.sub ~= ""
				if shown ~= label.id then
					grow.Scale = 1.25
					TweenService:Create(grow, PHONE_TIME, { Scale = 1 }):Play()
				end
			end
			shown = if label then label.id else nil
		end

		-- Canto de baixo à direita: arma, veículo e o telefone.
		local phoneSet, phoneHeight = phone(main, layout, touch, size)
		local stack = box({
			Name = "CantoDeBaixo",
			AnchorPoint = Vector2.new(1, 1),
			AutomaticSize = Enum.AutomaticSize.XY,
		}, main)
		list(stack, 8, { HorizontalAlignment = Enum.HorizontalAlignment.Right })
		info(stack, touch, scale)
		local hint: Frame? = nil
		local holders: { [string]: Frame } = {}
		local asked: { [string]: boolean } = {}
		local stackHome = UDim2.new(1, -layout.margin, 1, -layout.margin)
		if touch then
			holders = touchButtons(main, screen)
			-- Acima dos botões do pulo.
			local jump = screen.jump
			local above = if jump then size.Y - (jump.center.Y - jump.radius * 3) / scale else 170
			if portrait then
				above = math.max(above, bottom + layout.item + 46) -- acima dos itens e do aviso de baixo
			end
			stackHome = UDim2.new(1, -layout.margin, 1, -above)
		else
			local pill = box({
				Name = "TeclaDoCelular",
				LayoutOrder = 2,
				AutomaticSize = Enum.AutomaticSize.XY,
				BackgroundColor3 = DARK,
				BackgroundTransparency = PANEL,
				Visible = false,
			}, stack)
			Style.corner(pill, ROUND)
			pad(pill, 9, 6)
			list(pill, 8, {
				FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center,
			})
			local cell = box({ LayoutOrder = 1, Size = UDim2.fromOffset(20, 20) }, pill)
			Icons.draw(cell, "celular", WHITE)
			local key = text({
				LayoutOrder = 2,
				AutomaticSize = Enum.AutomaticSize.None,
				Size = UDim2.fromOffset(24, 24),
				BackgroundColor3 = Style.Colors.text,
				BackgroundTransparency = 0,
				TextColor3 = DARK,
				Text = "X",
			}, pill)
			Style.corner(key, UDim.new(0, 6))
			hint = pill
		end
		stack.Position = stackHome

		-- No toque, o velocímetro fica embaixo, no meio, entre a direção e os pedais.
		local pads = options.frames.veiculo
		local dial: Frame? = nil
		local phoneHome = if holders.celular then holders.celular.Position else UDim2.new()
		if touch then
			local place = box({ Name = "Velocimetro", Size = UDim2.fromScale(1, 1) }, main)
			local made, middleX, show = Dial.new(place, { pixels = scale, scale = 0.62, button = 36, reach = 105 })
			made.AnchorPoint = Vector2.new(0, 1)
			made.Position = UDim2.new(0.5, -middleX, 1, if portrait then -206 else -6)
			dial = place
			pads.Parent = main
			updates.veiculo = function(view: any)
				show(view)
				setCar(view ~= nil)
			end
		end

		local hasPhone, phoneOpen, crowded = false, false, false
		local function arrange()
			if hint then
				hint.Visible = hasPhone and not phoneOpen
			end
			if holders.celular then
				holders.celular.Visible = hasPhone and not crowded
				holders.celular.Position = if inCar
					then UDim2.new(1, CAR_PHONE.X, 0, if portrait then CAR_PHONE_PORTRAIT else CAR_PHONE.Y)
					else phoneHome
			end
			-- No toque, o telefone aberto (e o menu) ocupam o canto todo.
			for _, name in { "correr", "inventario" } do
				if holders[name] then
					holders[name].Visible = asked[name] == true and not phoneOpen and not crowded and not inCar
				end
			end
			main.Visible = not covered
			pads.Visible = inCar and not phoneOpen and not crowded
			if dial then
				dial.Visible = pads.Visible
			end
			stack.Visible = not crowded and not (touch and phoneOpen)
			layer.Visible = not (touch and (crowded or covered))
			quiet = touch and crowded
			for item, on in extras do
				item.Visible = on and not quiet
			end
			-- No PC, a arma sobe para cima do telefone; o velocímetro, maior, vai para o lado dele.
			if not phoneOpen then
				stack.Position = stackHome
			elseif inCar then
				local beside = phoneHeight * PHONE.X / PHONE.Y + 14
				stack.Position = stackHome - UDim2.fromOffset(beside, layout.item + 12)
			else
				stack.Position = stackHome - UDim2.fromOffset(0, phoneHeight + 12)
			end
		end
		if touch then
			for _, name in { "correr", "inventario" } do
				updates[name] = function(view: any)
					asked[name] = view ~= nil
					if holders[name] then
						-- Ligado (ex.: correr): o botão fica claro.
						local on = view ~= nil and view.on == true
						holders[name].BackgroundColor3 = if on then Rules.BAR_COLORS.sprint else DARK
						holders[name].BackgroundTransparency = if on then 0.25 else PANEL
					end
					arrange()
				end
			end
		end
		setCar = function(on: boolean)
			if on ~= inCar then
				inCar = on
				setCovered()
			end
		end
		updates.celular = function(view: any)
			hasPhone = view ~= nil
			arrange()
		end
		setPhone = function(open: boolean, animate: boolean)
			phoneOpen, phoneUp = open, open
			phoneSet(open, animate)
			setCovered()
		end
		setCrowded = function(value: boolean)
			crowded = value
			arrange()
		end
		local coverItems = setCovered
		setCovered = function()
			coverItems()
			arrange()
		end
	end

	function self.render(name: string, view: any)
		local update = updates[name]
		if update then
			update(view)
		end
	end

	function self.label(place: string, label: Rules.Label?)
		local update = labels[place]
		if update then
			update(label)
		end
	end

	function self.phone(open: boolean, animate: boolean)
		setPhone(open, animate)
	end

	-- Um menu de atendimento está aberto no lado direito.
	function self.crowded(value: boolean)
		setCrowded(value)
	end

	-- A janela de um módulo (ex.: o inventário) está na frente da HUD.
	function self.covered(value: boolean)
		covered = value
		setCovered()
	end

	return self
end

return View
