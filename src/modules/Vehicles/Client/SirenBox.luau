--!strict
-- A caixa de luzes e sirene da viatura, embaixo do velocímetro (escolha do dono em 29/12): os três
-- toques, as luzes, o padrão das piscadas, o farol, o pisca-alerta e as lâmpadas, que piscam junto com
-- as do carro. A HUD dá o espaço e diz se a tela é de toque. As cores ficam em Style.SirenBox.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Icons = require(ReplicatedStorage.Shared.Icons)
local Pieces = require(ReplicatedStorage.Shared.Pieces)
local Siren = require(ReplicatedStorage.Modules.Vehicles.Siren)
local Style = require(ReplicatedStorage.Shared.Style)

local SirenBox = {}

local make, label = Pieces.make, Pieces.label
local C = Style.SirenBox

type Size = {
	width: number,
	tab: Vector2,
	rise: number, -- quanto a aba passa do topo da caixa
	header: number,
	margin: number,
	gap: number,
	row: number,
	big: number, -- a linha das luzes
	text: number,
	lamp: number,
	lampGap: number,
}
local PC: Size = {
	width = 300,
	tab = Vector2.new(66, 28),
	rise = 8,
	header = 26,
	margin = 10,
	gap = 6,
	row = 29,
	big = 32,
	text = 12,
	lamp = 11,
	lampGap = 4,
}
local TOUCH: Size = {
	width = 222,
	tab = Vector2.new(48, 22),
	rise = 6,
	header = 19,
	margin = 8,
	gap = 5,
	row = 29,
	big = 29,
	text = 11,
	lamp = 8,
	lampGap = 3,
}
local KEYS = { "B", "N", "M" } -- as teclas dos toques

export type State = {
	beacon: boolean,
	tone: number?,
	pattern: any,
	lights: boolean,
	hazard: boolean,
}
export type Options = {
	parent: Frame, -- o espaço da HUD
	text: (key: string) -> string,
	keyboard: () -> boolean, -- mostra a letra de cada tecla
	tone: (index: number) -> (),
	beacon: () -> (),
	pattern: (direction: number) -> (),
	lights: () -> (),
	hazard: () -> (),
}

function SirenBox.new(options: Options)
	local self = {}
	local parent = options.parent
	local paint: { [string]: (on: boolean) -> () } = {}
	local lamps: { { Frame } } = { {}, {} }
	local pattern: TextLabel? = nil
	local shown: { [string]: any } = {}

	local function shade(item: GuiObject, colors: { Color3 }): UIGradient
		item.BackgroundColor3 = Color3.new(1, 1, 1)
		return make("UIGradient", { Color = ColorSequence.new(colors[1], colors[2]), Rotation = 90 }, item)
	end
	local function edge(item: GuiObject): UIStroke
		return make("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = C.edge,
			Thickness = 1,
		}, item)
	end

	local function button(
		name: string,
		text: string,
		rect: { number },
		size: Size,
		board: Frame,
		use: () -> ()
	): TextButton
		local item: TextButton = make("TextButton", {
			Name = name,
			AutoButtonColor = true,
			AutoLocalize = false,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(rect[1], rect[2]),
			Selectable = false,
			Size = UDim2.fromOffset(rect[3], rect[4]),
			Text = "",
		}, board)
		-- separado do botão: o degradê dele pintaria a letra
		local title = label({
			Name = "Nome",
			FontFace = Style.FontBold,
			RichText = true,
			Size = UDim2.fromScale(1, 1),
			Text = text,
			TextSize = size.text,
			TextXAlignment = Enum.TextXAlignment.Center,
		}, item)
		Style.corner(item, UDim.new(0, 3))
		local gradient, stroke = shade(item, C.button), edge(item)
		item.Activated:Connect(use)
		paint[name] = function(on: boolean)
			gradient.Enabled = not on
			item.BackgroundColor3 = if on then C.on else Color3.new(1, 1, 1)
			title.TextColor3 = if on then C.ink else C.text
			stroke.Color = if on then C.onEdge else C.edge
			local cell = item:FindFirstChild("Desenho")
			if cell then
				cell:ClearAllChildren()
				Icons.draw(cell, item:GetAttribute("Icone") :: string, if on then C.ink else C.text)
			end
		end
		return item
	end
	local function picture(item: TextButton, icon: string, side: number)
		item:SetAttribute("Icone", icon)
		make("Frame", {
			Name = "Desenho",
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(side, side),
		}, item)
	end

	local function build()
		parent:ClearAllChildren()
		table.clear(paint)
		table.clear(shown)
		lamps = { {}, {} }
		local size = if parent:GetAttribute("Toque") then TOUCH else PC
		local keyboard = options.keyboard()
		local function hint(text: string, key: string): string
			return if keyboard then `{text} <font size="9" transparency="0.4">{key}</font>` else text
		end
		local inner = size.width - size.margin * 2
		local first = size.header + (if size == PC then 10 else 6)
		local second = first + size.row + size.gap
		local third = second + size.big + size.gap
		local tall = third + size.row + size.margin
		local whole = make("Frame", {
			Name = "Viatura",
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(size.width, tall + size.rise),
		}, parent)
		local board: Frame = make("Frame", {
			Name = "Caixa",
			Active = true, -- o clique não passa para o jogo
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(0, size.rise),
			Size = UDim2.fromOffset(size.width, tall),
		}, whole)
		Style.corner(board, UDim.new(0, 7))
		local cut = size.header / tall
		make("UIGradient", {
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, C.header),
				ColorSequenceKeypoint.new(cut, C.header),
				ColorSequenceKeypoint.new(cut + 0.004, C.body[1]),
				ColorSequenceKeypoint.new(1, C.body[2]),
			}),
			Rotation = 90,
		}, board)
		label({
			Name = "Titulo",
			FontFace = Style.FontBold,
			Position = UDim2.fromOffset(size.margin, 0),
			Size = UDim2.fromOffset(inner, size.header),
			Text = options.text("vehicles.siren.title"),
			TextSize = if size == PC then 11 else 9,
			TextXAlignment = Enum.TextXAlignment.Right,
		}, board)
		local tab = make("Frame", {
			Name = "Aba",
			BackgroundColor3 = C.tab,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(12, 0),
			Size = UDim2.fromOffset(size.tab.X, size.tab.Y),
		}, whole)
		Style.corner(tab, UDim.new(1, 0))
		edge(tab)
		local side = size.tab.Y * 0.64
		local cell = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(side, side),
		}, tab)
		Icons.draw(cell, "sirene", C.text)

		local third1 = (inner - size.gap * 2) / 3
		for index, name in Siren.TONES do
			local x = size.margin + (index - 1) * (third1 + size.gap)
			button(`Toque{index}`, hint(name, KEYS[index]), { x, first, third1, size.row }, size, board, function()
				options.tone(index)
			end)
		end

		local half = (inner - size.gap) / 2
		button(
			"Luzes",
			hint(options.text("vehicles.siren.lights"), "J"),
			{ size.margin, second, half, size.big },
			size,
			board,
			options.beacon
		)
		local right = size.margin + half + size.gap
		local picker = make("Frame", {
			Name = "Padrao",
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(right, second),
			Size = UDim2.fromOffset(half, size.big),
		}, board)
		Style.corner(picker, UDim.new(0, 3))
		shade(picker, C.button)
		edge(picker)
		pattern = label({
			Name = "Nome",
			FontFace = Style.FontBold,
			Size = UDim2.fromScale(1, 1),
			TextSize = size.text,
			TextXAlignment = Enum.TextXAlignment.Center,
		}, picker)
		for _, direction in { -1, 1 } do
			local arrow = make("TextButton", {
				Name = if direction < 0 then "Anterior" else "Proximo",
				AutoLocalize = false,
				BackgroundTransparency = 1,
				FontFace = Style.FontBold,
				Position = UDim2.fromScale(if direction < 0 then 0 else 0.68, 0),
				Selectable = false,
				Size = UDim2.fromScale(0.32, 1),
				Text = if direction < 0 then "<" else ">",
				TextColor3 = C.text,
				TextSize = size.text + 3,
			}, picker)
			arrow.Activated:Connect(function()
				options.pattern(direction)
			end)
		end

		local small = if size == PC then 44 else 38
		local lights = button("Farol", "", { size.margin, third, small, size.row }, size, board, options.lights)
		picture(lights, "farol", 16)
		local hazard =
			button("Pisca", "", { size.margin + small + size.gap, third, small, size.row }, size, board, options.hazard)
		picture(hazard, "alerta", 16)

		-- As lâmpadas, 4 em cima e 10 embaixo.
		local step = size.lamp + size.lampGap
		local wide = 10 * step - size.lampGap
		local from = Vector2.new(size.width - size.margin - wide, third + (size.row - step - size.lamp) / 2)
		for line, count in { 4, 10 } do
			local shift = (wide - (count * step - size.lampGap)) / 2
			for index = 1, count do
				local lamp = make("Frame", {
					Name = "Lampada",
					BackgroundColor3 = C.off,
					BorderSizePixel = 0,
					Position = UDim2.fromOffset(from.X + shift + (index - 1) * step, from.Y + (line - 1) * step),
					Size = UDim2.fromOffset(size.lamp, size.lamp),
				}, board)
				Style.corner(lamp, UDim.new(0, 1))
				lamps[line][index] = lamp
			end
		end
	end

	local function show(name: string, value: any): boolean
		if shown[name] == value then
			return false
		end
		shown[name] = value
		return true
	end

	-- A cada quadro. nil esconde.
	function self.render(state: State?, now: number)
		parent.Visible = state ~= nil
		if state == nil then
			return
		end
		if pattern == nil then
			build()
		end
		for index in Siren.TONES do
			local on = state.tone == index
			if show(`Toque{index}`, on) then
				paint[`Toque{index}`](on)
			end
		end
		for name, on in { Luzes = state.beacon, Farol = state.lights, Pisca = state.hazard } do
			if show(name, on) then
				paint[name](on)
			end
		end
		local number = Siren.pattern(state.pattern)
		if show("padrao", number) and pattern then
			pattern.Text = `P-{number}`
		end
		local step, top, low = Siren.step(number, now)
		if show("passo", if state.beacon then number * 100 + step else 0) then
			for line, text in { top, low } do
				for index, lamp in lamps[line] do
					local on = state.beacon and text:sub(index, index) == "1"
					lamp.BackgroundColor3 = if on then C.on else C.off
				end
			end
		end
	end

	-- Outra tela, outro teclado ou outro idioma.
	function self.rebuild()
		if pattern then
			build()
		end
	end
	parent:GetAttributeChangedSignal("Toque"):Connect(self.rebuild)
	return self
end

return SirenBox
