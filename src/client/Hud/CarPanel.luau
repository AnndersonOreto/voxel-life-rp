--!strict
-- O canto do carro na HUD (desenho do dono em 29/12), tudo alinhado à direita: os botões redondos, a
-- velocidade com a marcha, as barras de estado e gasolina com o ícone depois e, embaixo, o espaço em
-- que o módulo desenha a caixa dele (a da viatura). No toque a tela é baixa: os botões ficam deitados,
-- e a caixa, ao lado das barras.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Icons = require(ReplicatedStorage.Shared.Icons)
local Rules = require(ReplicatedStorage.Shared.Core.Hud)
local Style = require(ReplicatedStorage.Shared.Style)

local capsule = require(script.Parent.Capsule)

local CarPanel = {}

local WHITE = Color3.new(1, 1, 1)
local DARK = Style.Colors.hud
local INK = Color3.fromRGB(58, 62, 74) -- o desenho dentro dos botões brancos
local HEALTH = Color3.fromRGB(222, 82, 82)
local FUEL = Color3.fromRGB(245, 186, 70)
local LIGHT = Color3.fromRGB(96, 200, 236)
local ROUND = UDim.new(1, 0)

export type Button = {
	icon: string,
	on: boolean?, -- false: apagado
	use: (() -> ())?, -- nil: só mostra
}

export type View = {
	speed: number?,
	gear: string?,
	lights: boolean?,
	fuel: number?, -- de 0 a 100
	condition: number?, -- de 0 a 100
	buttons: { Button }?,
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

local function list(parent: Instance, gap: number, sideways: boolean?)
	make("UIListLayout", {
		FillDirection = if sideways then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = if sideways then Enum.VerticalAlignment.Bottom else Enum.VerticalAlignment.Top,
		Padding = UDim.new(0, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, parent)
end

local function group(name: string, order: number, parent: Instance): Frame
	return frame({ Name = name, LayoutOrder = order, AutomaticSize = Enum.AutomaticSize.XY }, parent)
end

-- Um texto da velocidade. up: quanto ele sobe da linha de baixo.
local function text(props: { [string]: any }, up: number, parent: Instance): TextLabel
	local base: { [string]: any } = {
		AutoLocalize = false,
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		FontFace = Style.FontBold,
		Text = "",
		TextColor3 = WHITE,
		TextYAlignment = Enum.TextYAlignment.Bottom,
	}
	for key, value in props do
		base[key] = value
	end
	base.Size = UDim2.new(0, base.Width or 0, 1, 0)
	base.Width = nil
	local label = make("TextLabel", base, parent)
	make("UIPadding", { PaddingBottom = UDim.new(0, up) }, label)
	make("UIStroke", { Color = Style.Colors.outline, Thickness = 2, Transparency = 0.1 }, label)
	return label
end

-- box: o espaço do módulo. Devolve a peça e a função que mostra os valores.
function CarPanel.new(parent: Instance, layout: Rules.Layout, touch: boolean, box: GuiObject): (Frame, (View?) -> ())
	local holder = group("veiculo", 1, parent)
	holder.Visible = false
	list(holder, 9)
	local top = group("Botoes", 1, holder)
	list(top, 7, touch)
	local body = group("Corpo", 2, holder)
	list(body, if touch then 12 else 10, touch)
	local meter = group("Medidor", 1, body)
	list(meter, if touch then 5 else 7)
	box.Parent = body

	-- A velocidade.
	local size = if touch then 0.58 else 1
	local row = frame({
		Name = "Velocidade",
		LayoutOrder = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 46 * size),
	}, meter)
	list(row, 8 * size, true)
	local lampSpot = frame({ LayoutOrder = 1, Size = UDim2.fromOffset(22 * size, 36 * size) }, row)
	local lamp = frame({ Name = "Farol", Size = UDim2.fromOffset(22 * size, 22 * size) }, lampSpot)
	Icons.draw(lamp, "farol", LIGHT)
	local speed = text({ Name = "Numero", LayoutOrder = 2, TextSize = 54 * size }, -7 * size, row)
	text({
		Name = "Unidade",
		FontFace = Style.Font,
		LayoutOrder = 3,
		Text = "km/h",
		TextSize = 16 * size,
	}, 3 * size, row)
	local line = frame({
		Name = "Linha",
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0,
		LayoutOrder = 4,
		Size = UDim2.fromOffset(3 * size, 40 * size),
	}, row)
	local gear = text({
		Name = "Marcha",
		AutomaticSize = Enum.AutomaticSize.None,
		LayoutOrder = 5,
		TextSize = 30 * size,
		Width = 24 * size,
	}, 3 * size, row)

	-- As barras, com o ícone depois.
	local bars = group("Barras", 2, meter)
	list(bars, 4)
	local function bar(order: number, icon: string, color: Color3): (value: number?) -> ()
		local line2 = frame({
			Name = icon,
			LayoutOrder = order,
			Size = UDim2.fromOffset(layout.barWidth, layout.circle),
		}, bars)
		local set = capsule(line2, color, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.new(1, -layout.circle - 5, 0, layout.bar),
		}, true)
		local disc = frame({
			AnchorPoint = Vector2.new(1, 0),
			BackgroundColor3 = DARK,
			BackgroundTransparency = 0.18,
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromOffset(layout.circle, layout.circle),
		}, line2)
		Style.corner(disc, ROUND)
		local cell = frame({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.66, 0.66),
		}, disc)
		Icons.draw(cell, icon, color, DARK)
		return function(value: number?)
			set(math.clamp((value or 0) / 100, 0, 1))
		end
	end
	local condition = bar(1, "carro", HEALTH)
	local fuel = bar(2, "gasolina", FUEL)

	-- Os botões redondos, na ordem em que aparecem.
	local drawn = ""
	local current: { Button } = {}
	local spots: { any } = {}
	local round = if touch then 32 else 37
	local function buttons(wanted: { Button })
		current = wanted
		local signature = ""
		for _, one in wanted do
			signature ..= `{one.icon}{one.on == false}{one.use ~= nil} `
		end
		if signature == drawn then
			return
		end
		drawn = signature
		for index = 1, math.max(#wanted, #spots) do
			local one = wanted[index]
			local spot = spots[index]
			if one == nil then
				spot.Visible = false
				continue
			end
			if spot == nil then
				spot = make("TextButton", {
					Name = `Botao{index}`,
					AutoButtonColor = true,
					AutoLocalize = false,
					BackgroundColor3 = WHITE,
					BorderSizePixel = 0,
					LayoutOrder = index,
					Selectable = false,
					Size = UDim2.fromOffset(round, round),
					Text = "",
				}, top)
				Style.corner(spot, ROUND)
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
		function(view: View?)
			holder.Visible = view ~= nil
			if view == nil then
				return
			end
			speed.Text = tostring(math.floor(math.abs(view.speed or 0) + 0.5))
			local shift = view.gear
			gear.Text = shift or ""
			gear.Visible, line.Visible = shift ~= nil, shift ~= nil
			lamp.Visible = view.lights == true
			condition(view.condition)
			fuel(view.fuel)
			buttons(view.buttons or {})
		end
end

return CarPanel
