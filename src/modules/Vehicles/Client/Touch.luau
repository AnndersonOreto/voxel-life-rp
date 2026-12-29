--!strict
-- Dirigir pelo toque: o analógico vira o volante, os pedais e o freio de mão à direita e os botões de
-- buzina, farol, luzes da viatura e sair. A HUD dá a tela (o encaixe "veiculo") e esconde tudo quando uma
-- janela ou o celular abre.
--
-- As teclas são as mesmas da simulação: os botões entram nas ações que o servidor criou.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Icons = require(ReplicatedStorage.Shared.Icons)
local Style = require(ReplicatedStorage.Shared.Style)

local Touch = {}

local WHITE = Color3.new(1, 1, 1)
local DARK = Style.Colors.hud
local CLEAR = 0.38
local STICK, KNOB = 122, 56
local DEAD = 0.08 -- o dedo parado no meio não vira
local CURVE = 1.35 -- perto do meio, vira mais devagar
local STEP = 0.02 -- só manda quando muda isto
local LEAVE_Y, LEAVE_PORTRAIT = 162, 222 -- ao lado do botão do celular (Hud/View); em pé, embaixo do dinheiro
local WIDTH = 480 -- tela mais estreita que isto (em pé): tudo encolhe

export type Options = {
	content: Frame, -- a camada da HUD
	context: Instance, -- as ações da simulação
	texts: () -> { gas: string, brake: string },
	horn: (on: boolean) -> (),
	lights: () -> (),
	siren: () -> (),
	leave: () -> (),
}

local function make(className: string, props: { [string]: any }, parent: Instance): any
	local instance: any = Instance.new(className)
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

function Touch.new(options: Options)
	local self = {}
	local content = options.content
	local pads: Frame = make("Frame", {
		Name = "Toque",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Visible = false,
	}, content)

	-- Os da esquerda e os da direita crescem a partir do canto de baixo deles.
	local function corner(name: string, x: number): (Frame, UIScale)
		local frame = make("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(x, 1),
			BackgroundTransparency = 1,
			Position = UDim2.fromScale(x, 1),
			Size = UDim2.fromOffset(240, 240),
		}, pads)
		return frame, make("UIScale", {}, frame)
	end
	local left, leftScale = corner("Esquerda", 0)
	local right, rightScale = corner("Direita", 1)

	local function button(name: string, position: UDim2, size: Vector2, round: UDim, parent: Instance): TextButton
		local item: TextButton = make("TextButton", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			AutoButtonColor = false,
			BackgroundColor3 = DARK,
			BackgroundTransparency = CLEAR,
			BorderSizePixel = 0,
			Position = position,
			Selectable = false,
			Size = UDim2.fromOffset(size.X, size.Y),
			Text = "",
		}, parent)
		Style.corner(item, round)
		make("UIStroke", {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = WHITE,
			Thickness = 2,
			Transparency = 0.66,
		}, item)
		return item
	end
	local function lit(item: GuiObject, on: boolean)
		item.BackgroundColor3 = if on then WHITE else DARK
		item.BackgroundTransparency = if on then 0.1 else CLEAR
	end

	local function circle(name: string, icon: string, position: UDim2, size: number, parent: Instance)
		local item = button(name, position, Vector2.new(size, size), UDim.new(1, 0), parent)
		local cell = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.54, 0.54),
		}, item)
		local drawing = Icons.draw(cell, icon, WHITE)
		return item, function(on: boolean)
			lit(item, on)
			drawing.color(if on then DARK else WHITE)
		end
	end

	-- Liga um botão numa ação da simulação e mostra quando está apertado.
	local function hold(item: TextButton, action: string, show: (on: boolean) -> ())
		task.spawn(function()
			make("InputBinding", { Name = "Toque", UIButton = item }, options.context:WaitForChild(action))
		end)
		item:GetPropertyChangedSignal("GuiState"):Connect(function()
			show(item.GuiState == Enum.GuiState.Press)
		end)
	end

	-- Os pedais.
	local function pedal(name: string, action: string, x: number, size: Vector2): TextLabel
		local item = button(name, UDim2.new(1, x, 1, -23 - size.Y / 2), size, UDim.new(0, 12), right)
		local bars: { Frame } = {}
		for index = 1, math.floor((size.Y - 44) / 14) do
			local bar = make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundColor3 = WHITE,
				BorderSizePixel = 0,
				Position = UDim2.new(0.5, 0, 0, 2 + index * 13),
				Size = UDim2.new(0.62, 0, 0, 4),
			}, item)
			Style.corner(bar, UDim.new(1, 0))
			table.insert(bars, bar)
		end
		local label = make("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 1),
			AutoLocalize = false,
			BackgroundTransparency = 1,
			FontFace = Style.FontBold,
			Position = UDim2.new(0.5, 0, 1, -8),
			Size = UDim2.new(1, -6, 0, 12),
			Text = "",
			TextColor3 = WHITE,
			TextSize = 11,
		}, item)
		hold(item, action, function(on)
			lit(item, on)
			label.TextColor3 = if on then DARK else WHITE
			for _, bar in bars do
				bar.BackgroundColor3 = if on then DARK else WHITE
			end
		end)
		return label
	end
	local gas = pedal("Acelerar", "DriveGasAction", -91, Vector2.new(92, 154))
	local brake = pedal("Freio", "DriveBrakeAction", -188, Vector2.new(82, 106))
	local hand, handShow = circle("FreioDeMao", "freioDeMao", UDim2.new(1, -188, 1, -165), 54, right)
	hold(hand, "DriveHandbrakeAction", handShow)

	-- Os redondos.
	local horn, hornShow = circle("Buzina", "buzina", UDim2.new(0, 50, 1, -188), 42, left)
	horn:GetPropertyChangedSignal("GuiState"):Connect(function()
		local on = horn.GuiState == Enum.GuiState.Press
		hornShow(on)
		options.horn(on)
	end)
	local lights, lightsShow = circle("Farol", "farol", UDim2.new(0, 100, 1, -188), 42, left)
	lights.Activated:Connect(options.lights)
	local siren, sirenShow = circle("Sirene", "sirene", UDim2.new(0, 150, 1, -188), 42, left)
	siren.Activated:Connect(options.siren)
	local leave = circle("Sair", "sair", UDim2.new(1, -93, 0, LEAVE_Y), 42, pads)
	leave.Activated:Connect(options.leave)

	-- O analógico: só os lados contam.
	local pad = make("TextButton", {
		Name = "Analogico",
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutoButtonColor = false,
		BackgroundColor3 = DARK,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 100, 1, -88),
		Selectable = false,
		Size = UDim2.fromOffset(STICK, STICK),
		Text = "",
	}, left)
	pad:SetAttribute("SemToque", true)
	Style.corner(pad, UDim.new(1, 0))
	make("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = WHITE,
		Thickness = 2,
		Transparency = 0.75,
	}, pad)
	for _, side in { -1, 1 } do
		local cell = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Position = UDim2.new(0.5, side * 46, 0.5, 0),
			Rotation = side * 90,
			Size = UDim2.fromOffset(18, 18),
		}, pad)
		Icons.draw(cell, "seta", WHITE)
	end
	local knob = make("Frame", {
		Name = "Bolinha",
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.12,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(KNOB, KNOB),
		ZIndex = 2,
	}, pad)
	Style.corner(knob, UDim.new(1, 0))

	local stick: InputAction? = nil
	task.spawn(function()
		stick = options.context:WaitForChild("DriveStickAction") :: InputAction
	end)
	local finger: InputObject? = nil
	local sent = 0
	local function steer(value: number)
		if stick and (math.abs(value - sent) >= STEP or (value == 0 and sent ~= 0)) then
			sent = value
			stick:Fire(Vector2.new(value, 0))
		end
	end
	local function drag(position: Vector3)
		local radius = pad.AbsoluteSize.X / 2
		local middle = pad.AbsolutePosition + pad.AbsoluteSize / 2
		local offset = Vector2.new(position.X, position.Y) - middle
		local reach = radius * (1 - KNOB / STICK * 0.6)
		if offset.Magnitude > reach then
			offset = offset.Unit * reach
		end
		knob.Position = UDim2.fromScale(0.5 + offset.X / radius / 2, 0.5 + offset.Y / radius / 2)
		local tilt = offset.X / reach
		local size = math.max(math.abs(tilt) - DEAD, 0) / (1 - DEAD)
		steer(math.sign(tilt) * size ^ CURVE)
	end
	local function drop()
		finger = nil
		knob.Position = UDim2.fromScale(0.5, 0.5)
		steer(0)
	end
	pad.InputBegan:Connect(function(input: InputObject)
		if finger == nil and input.UserInputType == Enum.UserInputType.Touch then
			finger = input
			drag(input.Position)
		end
	end)
	UserInputService.TouchMoved:Connect(function(input: InputObject)
		if input == finger then
			drag(input.Position)
		end
	end)
	UserInputService.TouchEnded:Connect(function(input: InputObject)
		if input == finger then
			drop()
		end
	end)

	local function fit()
		local width = pads.AbsoluteSize.X
		local root: any = content:FindFirstAncestorWhichIsA("ScreenGui")
		if width > 0 and root then
			-- a camada está nas medidas da HUD: a largura dela é a da tela dividida pela escala
			local scale: any = content.Parent
				and content.Parent.Parent
				and content.Parent.Parent:FindFirstChildOfClass("UIScale")
			local real = width / (if scale then scale.Scale else 1)
			local portrait = pads.AbsoluteSize.Y > width
			leave.Position = UDim2.new(1, -93, 0, if portrait then LEAVE_PORTRAIT else LEAVE_Y)
			local value = math.min(1, real / WIDTH)
			leftScale.Scale, rightScale.Scale = value, value
		end
	end
	pads:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

	-- No começo e a cada troca de idioma.
	function self.relabel()
		local texts = options.texts()
		gas.Text, brake.Text = texts.gas, texts.brake
	end
	self.relabel()

	local shown = false
	-- driver: nil esconde; false é passageiro, que só tem o botão de sair.
	function self.show(driver: boolean?, hasSiren: boolean)
		local on = driver ~= nil
		pads.Visible = on
		left.Visible, right.Visible = driver == true, driver == true
		siren.Visible = hasSiren
		if on ~= shown then
			shown = on
			GuiService.TouchControlsEnabled = not on
		end
		if driver ~= true then
			drop()
		end
		fit()
	end

	-- A luz dos botões que ficam ligados.
	local state = ""
	function self.render(lightsOn: boolean, sirenOn: boolean)
		local now = `{lightsOn}{sirenOn}`
		if now ~= state then
			state = now
			lightsShow(lightsOn)
			sirenShow(sirenOn)
		end
		-- a janela que abriu por cima não deixa o dedo preso no volante
		if finger and not content.Visible then
			drop()
		end
	end

	-- O Roblox religa os controles dele quando o personagem renasce.
	RunService.Heartbeat:Connect(function()
		if shown and GuiService.TouchControlsEnabled then
			GuiService.TouchControlsEnabled = false
		end
	end)
	return self
end

return Touch
