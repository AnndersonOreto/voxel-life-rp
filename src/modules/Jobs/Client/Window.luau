--!strict
-- A janela da vaga (escolha do dono em 27/12): faixas em cima e embaixo, como no cinema, o boneco
-- do expositor de um lado (Scene) e, do outro, a profissão, o salário e o botão. Na tela em pé, a
-- profissão fica embaixo. As cores ficam em Style.Job, e o destaque é a cor da profissão.
--
-- Só desenha: quem decide o que o botão faz é o init.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Style = require(ReplicatedStorage.Shared.Style)

local Window = {}

local C = Style.Job
local WIDTH = 570
local ABOUT_Y, BOX_Y, BUTTON_Y, NOTE_Y, HEIGHT = 124, 230, 374, 466, 520
local BAND = 62 -- faixas de cinema
local FADE = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

export type View = {
	group: string,
	name: string,
	about: string,
	color: Color3,
	level: string,
	you: string,
	short: boolean, -- falta nível
	salary: string,
	extra: string?,
	button: string,
	enabled: boolean,
	danger: boolean, -- o botão desfaz algo (pedir demissão)
	note: string,
	bad: boolean?, -- o aviso é um erro
}

export type Options = {
	parent: Instance,
	text: (key: string, args: { [string]: any }?) -> string,
	onPress: () -> (),
	onClose: () -> (),
	-- A tela mudou de tamanho: o enquadramento novo da câmera.
	onFrame: (frame: { side: number, up: number, back: number }) -> (),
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
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for key, value in props do
		base[key] = value
	end
	return make("TextLabel", base, parent)
end

-- Letra escura nas cores claras (amarelo, bege), branca nas outras.
local function inkOn(color: Color3): Color3
	local light = color.R * 0.299 + color.G * 0.587 + color.B * 0.114
	return if light > 0.62 then C.inkDark else C.text
end

function Window.new(options: Options)
	local self = {}
	local gui: ScreenGui = make("ScreenGui", {
		Name = "VoxelVaga",
		DisplayOrder = 20,
		Enabled = false,
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.None,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, options.parent)
	-- Escurece o lado da janela. Cobre a tela toda: o clique não passa para o jogo.
	local shade: Frame = make("Frame", {
		Name = "Sombra",
		Active = true,
		BackgroundColor3 = C.shade,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
	}, gui)
	local fade: UIGradient = make("UIGradient", {}, shade)
	local function band(name: string, anchor: number): Frame
		return make("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0, anchor),
			BackgroundColor3 = C.shade,
			BorderSizePixel = 0,
			Position = UDim2.fromScale(0, anchor),
			Size = UDim2.fromScale(1, 0),
		}, gui)
	end
	local top, bottom = band("FaixaDeCima", 0), band("FaixaDeBaixo", 1)

	local close: TextButton = make("TextButton", {
		Name = "Fechar",
		AnchorPoint = Vector2.new(1, 0),
		AutoLocalize = false,
		BackgroundTransparency = 1,
		FontFace = Style.FontBold,
		Modal = true, -- solta o mouse em primeira pessoa
		Size = UDim2.fromOffset(56, 56),
		Text = "X",
		TextColor3 = C.text,
		TextSize = 28,
	}, gui)
	close.Activated:Connect(options.onClose)

	local info: Frame = make("Frame", {
		Name = "Vaga",
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(WIDTH, HEIGHT),
	}, gui)
	local scale: UIScale = make("UIScale", {}, info)
	local group = label({
		Name = "Secao",
		FontFace = Style.FontBold,
		Size = UDim2.new(1, 0, 0, 26),
		TextSize = 20,
	}, info)
	local name = label({
		Name = "Nome",
		FontFace = Style.FontBlack,
		Position = UDim2.fromOffset(0, 30),
		Size = UDim2.new(1, 0, 0, 84),
		TextScaled = true,
	}, info)
	make("UITextSizeConstraint", { MaxTextSize = 80 }, name)
	local about = label({
		Name = "Descricao",
		Position = UDim2.fromOffset(0, ABOUT_Y),
		Size = UDim2.new(1, 0, 0, 90),
		LineHeight = 1.15,
		TextColor3 = C.soft,
		TextSize = 23,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	}, info)

	-- Um quadro com contorno: título, valor e uma linha pequena.
	local function box(x: number, width: number): (TextLabel, TextLabel, TextLabel)
		local frame: Frame = make("Frame", {
			BackgroundColor3 = C.text,
			BackgroundTransparency = 0.96,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(x, BOX_Y),
			Size = UDim2.fromOffset(width, 122),
		}, info)
		Style.corner(frame, UDim.new(0, 7))
		make("UIStroke", { Color = C.text, Transparency = 0.6, Thickness = 1.5 }, frame)
		local function row(y: number, height: number, props: { [string]: any }): TextLabel
			props.Position, props.Size = UDim2.fromOffset(22, y), UDim2.new(1, -34, 0, height)
			return label(props, frame)
		end
		local title = row(14, 22, { TextColor3 = C.muted, TextSize = 18 })
		local value = row(37, 46, { FontFace = Style.FontBold, TextScaled = true })
		make("UITextSizeConstraint", { MaxTextSize = 40 }, value)
		return title, value, row(86, 22, { TextColor3 = C.muted, TextSize = 18 })
	end
	local levelTitle, level, you = box(0, 190)
	local salaryTitle, salary, extra = box(204, WIDTH - 204)

	local button: TextButton = make("TextButton", {
		Name = "Pegar",
		AutoButtonColor = false,
		AutoLocalize = false,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, BUTTON_Y),
		Size = UDim2.new(1, 0, 0, 76),
		Text = "",
	}, info)
	Style.corner(button, UDim.new(0, 7))
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 14),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, button)
	local buttonText = label({
		Name = "Texto",
		AutomaticSize = Enum.AutomaticSize.X,
		FontFace = Style.FontBold,
		LayoutOrder = 1,
		Size = UDim2.fromScale(0, 1),
		TextSize = 27,
	}, button)
	local key = label({
		Name = "Tecla",
		FontFace = Style.FontBold,
		LayoutOrder = 2,
		Size = UDim2.fromOffset(36, 34),
		Text = "E",
		TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, button)
	Style.corner(key, UDim.new(0, 6))
	local keyLine: UIStroke = make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Thickness = 2 }, key)
	button.Activated:Connect(options.onPress)
	local color, enabled = C.off, false
	local function paint()
		local now = button.GuiState
		local tint = if not enabled
			then color
			elseif now == Enum.GuiState.Hover then color:Lerp(C.text, 0.14)
			elseif now == Enum.GuiState.Press then color:Lerp(C.shade, 0.18)
			else color
		button.BackgroundColor3 = tint
	end
	button:GetPropertyChangedSignal("GuiState"):Connect(paint)
	local note = label({
		Name = "Aviso",
		Position = UDim2.fromOffset(0, NOTE_Y),
		Size = UDim2.new(1, 0, 0, HEIGHT - NOTE_Y),
		TextSize = 19,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Top,
	}, info)

	local function showKey()
		key.Visible = enabled and UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(showKey)

	local frame = { side = -0.42, up = 0, back = 1 }
	local bandHeight = BAND
	local function layout()
		local screen = gui.AbsoluteSize
		if screen.X < 1 or screen.Y < 1 then
			return
		end
		local tall = screen.Y > screen.X
		local small = math.min(screen.X, screen.Y) < 600
		bandHeight = if small then 0 else BAND
		local size
		if tall then
			local free = screen.Y * 0.56
			size = math.min((screen.X - 44) / WIDTH, (free - 40) / HEIGHT, 1.3)
			info.Position = UDim2.fromOffset((screen.X - WIDTH * size) / 2, screen.Y - HEIGHT * size - 30)
			fade.Rotation = 90
			fade.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.85),
				NumberSequenceKeypoint.new(0.3, 1),
				NumberSequenceKeypoint.new(0.47, 0.18),
				NumberSequenceKeypoint.new(0.55, 0.05),
				NumberSequenceKeypoint.new(1, 0.02),
			})
			frame = { side = 0, up = 0.42, back = 1.5 }
		else
			local free = screen.Y - bandHeight * 2 - (if small then 24 else 60)
			size = math.min(screen.X * 0.36 / WIDTH, free / HEIGHT, 1.5)
			if small then
				size = math.min(screen.X * 0.43 / WIDTH, free / HEIGHT)
			end
			-- O recorte e a barra do celular ficam nas pontas: sobra uma margem à direita.
			local right = math.max(screen.X * 0.072, 60)
			local left = screen.X - right - WIDTH * size
			info.Position = UDim2.fromOffset(left, (screen.Y - HEIGHT * size) / 2 + 6)
			local from = math.clamp(left / screen.X, 0.4, 0.65) -- o texto já começa no escuro
			fade.Rotation = 0
			fade.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.82),
				NumberSequenceKeypoint.new(0.28, 1),
				NumberSequenceKeypoint.new(from, 0.14),
				NumberSequenceKeypoint.new(0.7, 0.03),
				NumberSequenceKeypoint.new(1, 0.01),
			})
			frame = { side = -0.42, up = 0, back = 1 }
		end
		scale.Scale = size
		close.Position = if small then UDim2.new(1, -8, 0, if tall then 46 else 6) else UDim2.new(1, -20, 0, 3)
		if gui.Enabled then
			local full = UDim2.new(1, 0, 0, bandHeight)
			top.Size, bottom.Size = full, full
			options.onFrame(frame)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)

	function self.render(view: View)
		local tint = view.color:Lerp(C.text, 0.15)
		group.Text, group.TextColor3 = view.group, tint
		name.Text, about.Text = view.name, view.about
		levelTitle.Text, salaryTitle.Text = options.text("jobs.window.level"), options.text("jobs.window.salary")
		level.Text, you.Text = view.level, view.you
		you.TextColor3 = if view.short then C.bad else C.muted
		salary.Text, extra.Text = view.salary, view.extra or ""
		note.Text = view.note
		note.TextColor3 = if view.bad then C.bad else C.muted
		enabled = view.enabled
		color = if not enabled then C.off elseif view.danger then C.danger else view.color
		local ink = if enabled then inkOn(color) else C.offText
		buttonText.Text, buttonText.TextColor3 = view.button, ink
		key.TextColor3, keyLine.Color = ink, ink
		button.Active, button.Interactable = enabled, enabled
		showKey()
		paint()
	end

	-- O enquadramento desta tela, para a câmera.
	function self.frame(): { side: number, up: number, back: number }
		layout()
		return frame
	end

	function self.open()
		gui.Enabled = true
		layout()
		-- A janela chega junto com a câmera.
		top.Size, bottom.Size = UDim2.fromScale(1, 0), UDim2.fromScale(1, 0)
		local full = UDim2.new(1, 0, 0, bandHeight)
		TweenService:Create(top, FADE, { Size = full }):Play()
		TweenService:Create(bottom, FADE, { Size = full }):Play()
		shade.BackgroundTransparency = 1
		TweenService:Create(shade, FADE, { BackgroundTransparency = 0 }):Play()
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			GuiService.SelectedObject = if enabled then button else close
		end
	end

	function self.close()
		gui.Enabled = false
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
