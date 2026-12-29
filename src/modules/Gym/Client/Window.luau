--!strict
-- A tela do treino (escolha do dono em 28/12, no estilo do GTA San Andreas): sem janela, só uma barra
-- em pé ao lado do personagem e os números grandes à direita. No celular, mais o botão de fazer força
-- e o de sair. As cores ficam em Style.Gym.
--
-- Só desenha: quem lê o treino e diz o que mostrar é o init.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Style = require(ReplicatedStorage.Shared.Style)

local Window = {}

local C = Style.Gym
local REFERENCE = Vector2.new(1396, 779)
local FOLLOW = 28 -- a barra chega ao valor novo quase na hora, sem dar pulos
local LINES = 2

export type View = {
	title: string,
	color: Color3,
	bar: number, -- de 0 a 1
	mark: number?, -- o risco branco (a altura mínima da barra)
	lines: { { name: string, value: string, color: Color3? } },
	push: string, -- "levantar", "correr"...
}

export type Options = {
	parent: Instance,
	text: (key: string, args: { [string]: any }?) -> string,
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

-- Letra com contorno escuro: aparece em cima da parede branca e da janela.
local function label(props: { [string]: any }, thickness: number, parent: Instance): TextLabel
	local base: { [string]: any } = {
		AutoLocalize = false,
		BackgroundTransparency = 1,
		FontFace = Style.FontBlack,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Right,
	}
	for key, value in props do
		base[key] = value
	end
	local made: TextLabel = make("TextLabel", base, parent)
	Style.stroke(made, C.outline, thickness).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	return made
end

function Window.new(options: Options)
	local self = {}
	local gui: ScreenGui = make("ScreenGui", {
		Name = "VoxelTreino",
		DisplayOrder = 20,
		Enabled = false,
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, options.parent)

	-- A barra ------------------------------------------------------------------------------
	local track: Frame = make("Frame", {
		Name = "Barra",
		BackgroundColor3 = C.outline,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
	}, gui)
	Style.stroke(track, C.outline, 5)
	local edge: Frame = make("Frame", {
		Name = "Contorno",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 10, 1, 10),
	}, track)
	Style.stroke(edge, C.text, 1.5)
	local fill: Frame = make("Frame", {
		Name = "Cheia",
		AnchorPoint = Vector2.new(0, 1),
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0),
	}, track)
	local mark: Frame = make("Frame", {
		Name = "Minimo",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = C.text,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 3,
	}, track)
	Style.stroke(mark, C.outline, 1.5)

	-- Os números ---------------------------------------------------------------------------
	local title = label({ Name = "Aparelho", AnchorPoint = Vector2.new(1, 0) }, 2.5, gui)
	local names: { TextLabel }, values: { TextLabel } = {}, {}
	for index = 1, LINES do
		names[index] = label({
			Name = `Nome{index}`,
			AnchorPoint = Vector2.new(1, 0),
			FontFace = Style.FontBold,
			TextColor3 = C.label,
		}, 2, gui)
		values[index] = label({ Name = `Valor{index}`, AnchorPoint = Vector2.new(1, 0) }, 3, gui)
	end

	-- As teclas (PC e controle) ------------------------------------------------------------
	local hints: Frame = make("Frame", {
		Name = "Teclas",
		AnchorPoint = Vector2.new(0.5, 1),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Position = UDim2.new(0.5, 0, 1, -22),
	}, gui)
	local hintScale: UIScale = make("UIScale", {}, hints)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Center,
	}, hints)
	local function hint(order: number): (TextLabel, TextLabel)
		local key: TextLabel = make("TextLabel", {
			Name = "Tecla",
			AutoLocalize = false,
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundColor3 = C.outline,
			BackgroundTransparency = 0.3,
			FontFace = Style.FontBold,
			LayoutOrder = order,
			Size = UDim2.fromOffset(0, 28),
			TextColor3 = C.text,
			TextSize = 18,
		}, hints)
		make("UIPadding", { PaddingLeft = UDim.new(0, 11), PaddingRight = UDim.new(0, 11) }, key)
		Style.corner(key, UDim.new(0, 6))
		local border = Style.stroke(key, C.text, 1.5)
		border.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		local word = label({
			Name = "Acao",
			AutomaticSize = Enum.AutomaticSize.X,
			FontFace = Style.Font,
			LayoutOrder = order + 1,
			Size = UDim2.fromOffset(0, 28),
			TextSize = 20,
		}, 1.5, hints)
		return key, word
	end
	local pushKey, pushWord = hint(1)
	make("Frame", { BackgroundTransparency = 1, LayoutOrder = 3, Size = UDim2.fromOffset(14, 1) }, hints)
	local leaveKey, leaveWord = hint(4)

	-- Os botões (celular) ------------------------------------------------------------------
	local function round(name: string, color: Color3, transparency: number): TextButton
		local button: TextButton = make("TextButton", {
			Name = name,
			AutoButtonColor = true,
			AutoLocalize = false,
			BackgroundColor3 = color,
			BackgroundTransparency = transparency,
			FontFace = Style.FontBold,
			TextColor3 = C.text,
			Visible = false,
		}, gui)
		Style.corner(button, UDim.new(0.5, 0))
		return button
	end
	local push = round("FazerForca", C.strength, 0.12)
	local pushEdge = Style.stroke(push, C.text, 3)
	pushEdge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	local close = round("Sair", C.outline, 0.3)
	close.Text = "X"
	close.TextColor3 = Style.Colors.error
	close.Activated:Connect(options.onClose)

	-- A tela -------------------------------------------------------------------------------
	local function put(item: GuiObject, x: number, y: number, w: number, h: number)
		item.Position = UDim2.fromOffset(math.round(x), math.round(y))
		item.Size = UDim2.fromOffset(math.round(w), math.round(h))
	end

	local function arrange()
		local size = gui.AbsoluteSize
		if size.X < 1 or size.Y < 1 then
			return
		end
		local input = UserInputService.PreferredInput
		local touch = input == Enum.PreferredInput.Touch
		local upright = size.Y > size.X
		hints.Visible = not touch
		push.Visible, close.Visible = touch, touch

		-- right: a borda direita dos números. k: o tamanho de tudo.
		local k, right, top, titleRight
		if not touch then
			k = math.clamp(math.min(size.X / REFERENCE.X, size.Y / REFERENCE.Y), 0.6, 1.8)
			right = size.X - 42 * k
			titleRight, top = right, size.Y * 0.5 - 251 * k
			local height = 376 * k
			put(track, size.X - 332 * k, top + 62 * k, 59 * k, height)
			hintScale.Scale = k
		else
			-- O botão fica embaixo do polegar, e os números, em cima dele.
			k = math.clamp(math.min(size.X, size.Y) / 390, 0.85, 1.5) * 0.72
			right = size.X - 22
			local closeSize = 44
			put(close, right - closeSize, if upright then 64 else 12, closeSize, closeSize)
			titleRight, top = right - closeSize - 14, if upright then 70 else 18
			local pushSize = if upright then 150 else math.min(132, size.Y * 0.34)
			if upright then
				put(push, right - pushSize, size.Y - pushSize - 60, pushSize, pushSize)
				put(track, right - 40, top + 230 * k + 20, 34, size.Y * 0.32)
			else
				put(push, right - pushSize, size.Y - pushSize - 14, pushSize, pushSize)
				put(track, right - pushSize - 74, 74, 34, size.Y - 74 - 30)
			end
			push.TextSize = math.round(pushSize * 0.15)
			close.TextSize = 20
		end
		title.TextSize = math.round(35 * k)
		put(title, titleRight, top, 0, 36 * k)
		title.AutomaticSize = Enum.AutomaticSize.X
		for index = 1, LINES do
			local y = top + (56 + (index - 1) * 92) * k
			names[index].TextSize, values[index].TextSize = math.round(22 * k), math.round(60 * k)
			put(names[index], right, y, 260 * k, 24 * k)
			put(values[index], right, y + 22 * k, 260 * k, 54 * k)
		end
		mark.Size = UDim2.new(1, math.round(28 * k), 0, math.max(3, math.round(4 * k)))

		local pad = input == Enum.PreferredInput.Gamepad
		pushKey.Text = if pad then "A" else options.text("gym.hud.space")
		leaveKey.Text = if pad then "B" else "E"
		leaveWord.Text = options.text("gym.hud.leave")
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(arrange)

	local shown = 0
	local function set(item: any, name: string, value: any)
		if item[name] ~= value then
			item[name] = value
		end
	end

	function self.open()
		shown = 0
		fill.Size = UDim2.fromScale(1, 0)
		arrange()
		gui.Enabled = true
		GuiService.TouchControlsEnabled = false -- o pulo do Roblox fica embaixo do nosso botão
	end

	function self.close()
		gui.Enabled = false
		GuiService.TouchControlsEnabled = true
	end

	function self.render(view: View, dt: number)
		shown += (view.bar - shown) * (1 - math.exp(-FOLLOW * dt))
		fill.Size = UDim2.fromScale(1, math.clamp(shown, 0, 1))
		set(fill, "BackgroundColor3", view.color)
		set(mark, "Visible", view.mark ~= nil)
		if view.mark then
			set(mark, "Position", UDim2.fromScale(0.5, 1 - view.mark))
		end
		set(title, "Text", string.upper(view.title))
		for index = 1, LINES do
			local line = view.lines[index]
			set(names[index], "Text", if line then line.name else "")
			set(values[index], "Text", if line then line.value else "")
			set(values[index], "TextColor3", line and line.color or C.text)
		end
		set(pushWord, "Text", view.push)
		set(push, "Text", string.upper(string.sub(view.push, 1, 1)) .. string.sub(view.push, 2))
	end

	-- O botão que o treino ouve no celular.
	self.push = push

	return self
end

return Window
