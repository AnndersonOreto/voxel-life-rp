--!strict
-- O velocímetro do veículo: o giro do motor no arco grande, a velocidade e a marcha no meio, o
-- estado do carro no arco da esquerda, a gasolina no da direita e, em volta, os botões redondos.
--
-- As medidas são as da HUD, com o zero no centro do arco.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Icons = require(ReplicatedStorage.Shared.Icons)
local Style = require(ReplicatedStorage.Shared.Style)

local Dial = {}

local WHITE = Color3.new(1, 1, 1)
local DARK = Style.Colors.hud
local INK = Color3.fromRGB(58, 62, 74) -- o desenho dentro dos botões brancos
local OUTLINE = Color3.fromRGB(10, 12, 20)
local HEALTH = Color3.fromRGB(222, 82, 82)
local FUEL = Color3.fromRGB(245, 186, 70)
local LIGHT = Color3.fromRGB(96, 200, 236)

local RADIUS, WIDTH = 100, 9 -- o arco do giro
local OUTER, OUTER_WIDTH = 114, 8 -- os dois de fora
local FROM, TO = 155, 385 -- graus, com 270 para cima
local SIDE = 52 -- graus de cada arco de fora
local NUMBERS = 7
local CANVAS = 260
local FLOOR = 47 -- onde o fundo é cortado, abaixo do centro

export type Button = {
	icon: string,
	on: boolean?, -- false: apagado
	use: (() -> ())?, -- nil: só mostra
}

export type View = {
	speed: number?,
	gear: string?,
	revs: number?, -- de 0 a 1
	lights: boolean?,
	fuel: number?, -- de 0 a 100
	condition: number?, -- de 0 a 100
	buttons: { Button }?,
}

export type Options = {
	pixels: number, -- quantos pixels tem uma medida da HUD
	scale: number, -- o tamanho do velocímetro
	button: number, -- o tamanho e a distância dos botões, em medidas da HUD
	reach: number,
	order: number?,
}

local function make(className: string, props: { [string]: any }, parent: Instance): any
	local instance: any = Instance.new(className)
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function frame(props: { [string]: any }, parent: Instance): Frame
	local base: { [string]: any } = { BackgroundTransparency = 1, BorderSizePixel = 0 }
	for key, value in props do
		base[key] = value
	end
	return make("Frame", base, parent)
end

local function text(props: { [string]: any }, parent: Instance, outline: number?): TextLabel
	local base: { [string]: any } = {
		AutoLocalize = false,
		BackgroundTransparency = 1,
		FontFace = Style.FontBold,
		TextColor3 = WHITE,
		Text = "",
		ZIndex = 3,
	}
	for key, value in props do
		base[key] = value
	end
	local label = make("TextLabel", base, parent)
	if outline then
		make("UIStroke", { Color = OUTLINE, Thickness = outline, Transparency = 0.35 }, label)
	end
	return label
end

-- Um pedaço de volta, do ângulo a ao b, em curvas. O quadro tem CANVAS de lado.
local function arc(radius: number, a: number, b: number): { Path2DControlPoint }
	local steps = math.max(1, math.ceil(math.abs(b - a) / 45))
	local arm = 4 / 3 * math.tan(math.rad((b - a) / steps) / 4) * radius / CANVAS
	local list = {}
	for index = 0, steps do
		local angle = math.rad(a + (b - a) * index / steps)
		local c, s = math.cos(angle), math.sin(angle)
		table.insert(
			list,
			Path2DControlPoint.new(
				UDim2.fromScale(0.5 + c * radius / CANVAS, 0.5 + s * radius / CANVAS),
				UDim2.fromScale(s * arm, -c * arm),
				UDim2.fromScale(-s * arm, c * arm)
			)
		)
	end
	return list
end

-- Monta o velocímetro e devolve a peça, onde fica o centro do arco nela (x) e a função que mostra os
-- valores.
function Dial.new(parent: Instance, options: Options): (Frame, number, (View?) -> ())
	local scale = options.scale
	local left = (OUTER + 14) * scale
	local right = math.max(left, options.reach + options.button / 2 + 2)
	local up = (RADIUS + WIDTH) * scale
	local down = 74 * scale
	local holder = frame({
		Name = "veiculo",
		LayoutOrder = options.order or 1,
		Size = UDim2.fromOffset(left + right, up + down),
		Visible = false,
	}, parent)
	local center = UDim2.fromOffset(left, up)
	local canvas = frame({
		Name = "Mostrador",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = center,
		Size = UDim2.fromOffset(CANVAS, CANVAS),
	}, holder)
	make("UIScale", { Scale = scale }, canvas)
	local function at(x: number, y: number): UDim2
		return UDim2.new(0.5, x, 0.5, y)
	end

	-- O fundo escuro, cortado embaixo, entre as pontas do arco.
	local clip = frame({
		Name = "Fundo",
		ClipsDescendants = true,
		Position = at(-RADIUS, -RADIUS),
		Size = UDim2.fromOffset(RADIUS * 2, RADIUS + FLOOR),
	}, canvas)
	local back = frame({
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.45,
		Size = UDim2.fromOffset(RADIUS * 2, RADIUS * 2),
	}, clip)
	Style.corner(back, UDim.new(1, 0))

	local function path(radius: number, a: number, b: number, width: number, color: Color3, order: number)
		local line: any = make("Path2D", {
			Closed = false,
			Color3 = color,
			Thickness = width * scale * options.pixels,
			ZIndex = order,
		}, canvas)
		line:SetControlPoints(arc(radius, a, b))
		return line
	end

	-- Um arco que enche: do ângulo a ao b. share: de 0 a 1.
	local function gauge(
		radius: number,
		a: number,
		b: number,
		width: number,
		color: Color3,
		track: Color3
	): (number) -> ()
		path(radius, a, b, width, track, 1)
		local fill = path(radius, a, b, width, color, 2)
		local shown = -1
		return function(share: number)
			share = math.clamp(share, 0, 1)
			if math.abs(share - shown) < 0.002 then
				return
			end
			shown = share
			fill.Visible = share > 0.004
			if fill.Visible then
				fill:SetControlPoints(arc(radius, a, a + (b - a) * share))
			end
		end
	end

	local revs = gauge(RADIUS, FROM, TO, WIDTH, WHITE, Color3.fromRGB(92, 96, 110))
	for index = 0, NUMBERS do
		local angle = math.rad(FROM + (TO - FROM) * index / NUMBERS)
		text({
			AnchorPoint = Vector2.new(0.5, 0.5),
			FontFace = Style.Font,
			Position = at(math.cos(angle) * 80, math.sin(angle) * 80),
			Size = UDim2.fromOffset(20, 16),
			Text = tostring(index),
			TextColor3 = Color3.fromRGB(214, 219, 230),
			TextSize = 13,
		}, canvas)
	end

	-- Os dois de fora: enchem de baixo para cima.
	local function side(icon: string, color: Color3, a: number, b: number): (value: number?) -> ()
		local set = gauge(OUTER, a, b, OUTER_WIDTH, color, color:Lerp(DARK, 0.78))
		local angle = math.rad(a + (if b > a then -8 else 8))
		local spot = frame({
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = DARK,
			BackgroundTransparency = 0.2,
			Position = at(math.cos(angle) * OUTER, math.sin(angle) * OUTER + 4),
			Size = UDim2.fromOffset(21, 21),
			ZIndex = 3,
		}, canvas)
		Style.corner(spot, UDim.new(1, 0))
		local cell = frame({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.58, 0.58),
		}, spot)
		Icons.draw(cell, icon, WHITE)
		return function(value: number?)
			set((value or 0) / 100)
		end
	end
	local condition = side("vida", HEALTH, FROM, FROM + SIDE)
	local fuel = side("gasolina", FUEL, TO, TO - SIDE)

	local speed = text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = at(-13, -18),
		Size = UDim2.fromOffset(90, 44),
		TextSize = 42,
	}, canvas, 1.5)
	text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		FontFace = Style.Font,
		Position = at(-13, 11),
		Size = UDim2.fromOffset(60, 18),
		Text = "km/h",
		TextSize = 15,
	}, canvas, 1)
	local divider = frame({
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0,
		Position = at(35, -9),
		Size = UDim2.fromOffset(3, 62),
		ZIndex = 3,
	}, canvas)
	local gear = text({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = at(54, -9),
		Size = UDim2.fromOffset(30, 32),
		TextSize = 27,
	}, canvas, 1.5)
	local lamp = frame({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = at(0, 35),
		Size = UDim2.fromOffset(20, 20),
		ZIndex = 3,
	}, canvas)
	Icons.draw(lamp, "farol", LIGHT)

	-- Os botões, do mais baixo para o mais alto.
	local drawn = ""
	local current: { Button } = {}
	local spots: { GuiButton } = {}
	local function buttons(list: { Button })
		current = list
		local signature = ""
		for _, one in list do
			signature ..= `{one.icon}{one.on == false}{one.use ~= nil} `
		end
		if signature == drawn then
			return
		end
		drawn = signature
		local step = math.deg((options.button + 7) / options.reach)
		for index = 1, math.max(#list, #spots) do
			local one = list[index]
			local spot: any = spots[index]
			if one == nil then
				spot.Visible = false
				continue
			end
			if spot == nil then
				local angle = math.rad(17 - (index - 1) * step)
				spot = make("TextButton", {
					Name = `Botao{index}`,
					AnchorPoint = Vector2.new(0.5, 0.5),
					AutoButtonColor = true,
					AutoLocalize = false,
					BackgroundColor3 = WHITE,
					BorderSizePixel = 0,
					Position = center
						+ UDim2.fromOffset(math.cos(angle) * options.reach, math.sin(angle) * options.reach),
					Selectable = false,
					Size = UDim2.fromOffset(options.button, options.button),
					Text = "",
					ZIndex = 4,
				}, holder)
				Style.corner(spot, UDim.new(1, 0))
				frame({
					Name = "Desenho",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(0.6, 0.6),
				}, spot)
				spot.Activated:Connect(function()
					local now = current[index]
					if now and now.use then
						now.use()
					end
				end)
				spots[index] = spot
			end
			spot.Visible = true
			spot.Active, spot.Interactable = one.use ~= nil, one.use ~= nil
			spot.BackgroundTransparency = if one.on == false then 0.45 else 0
			spot.Desenho:ClearAllChildren()
			Icons.draw(spot.Desenho, one.icon, INK, WHITE)
		end
	end

	return holder,
		left,
		function(view: View?)
			holder.Visible = view ~= nil
			if view == nil then
				return
			end
			speed.Text = tostring(math.floor(math.abs(view.speed or 0) + 0.5))
			local shift = view.gear
			gear.Text = shift or ""
			gear.Visible, divider.Visible = shift ~= nil, shift ~= nil
			revs(view.revs or 0)
			condition(view.condition)
			fuel(view.fuel)
			lamp.Visible = view.lights == true
			buttons(view.buttons or {})
		end
end

return Dial
