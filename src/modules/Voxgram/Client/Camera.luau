--!strict
-- A câmera do Voxgram: o visor na tela inteira, o botão de tirar e o de virar para o rosto. O
-- jogador continua andando e girando a câmera como sempre.

local CaptureService = game:GetService("CaptureService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")

local Icons = require(ReplicatedStorage.Shared.Icons)
local Keys = require(ReplicatedStorage.Shared.Core.Keys)
local Rules = require(ReplicatedStorage.Modules.Voxgram.Rules)
local Style = require(ReplicatedStorage.Shared.Style)

local Camera = {}

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local DIM = 0.42 -- fora do visor
local TOP, TALL = 0.052, 0.78 -- o visor, em partes da altura da tela
local WIDE = 0.94 -- e no máximo isto da largura (celular em pé)
local FACE_STUDS = 6 -- da câmera ao rosto, virada para o jogador
local STEP = "VoxelCameraVirada"
local SHOT_SECONDS = 6

local close: (() -> ())? = nil

function Camera.close()
	local now = close
	if now then
		now()
	end
end

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local item: any = Instance.new(className)
	if item:IsA("GuiObject") then
		item.BorderSizePixel = 0
	end
	for key, value in props do
		item[key] = value
	end
	item.Parent = parent
	return item
end

-- done(foto, view): tirou. done(nil): desistiu, ou outra janela precisou da tela.
function Camera.open(done: (capture: any, view: Rules.View?) -> ())
	Camera.close()
	local me = Players.LocalPlayer
	local connections: { RBXScriptConnection } = {}
	local gui: ScreenGui = make("ScreenGui", {
		DisplayOrder = 26,
		Name = "VoxelCamera",
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.None,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, me:WaitForChild("PlayerGui"))

	local bubbles = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
	local hadBubbles = bubbles ~= nil and bubbles.Enabled
	if bubbles then
		bubbles.Enabled = false -- os balões de fala saem na foto
	end

	-- O escuro em volta do visor e os quatro cantos.
	local shades = {}
	for index = 1, 4 do
		shades[index] = make("Frame", { BackgroundColor3 = BLACK, BackgroundTransparency = DIM }, gui)
	end
	local finder: Frame = make("Frame", { BackgroundTransparency = 1, Name = "Visor" }, gui)
	for _, corner in { Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(0, 1), Vector2.new(1, 1) } do
		for _, size in { UDim2.fromOffset(30, 4), UDim2.fromOffset(4, 30) } do
			make("Frame", {
				AnchorPoint = corner,
				BackgroundColor3 = WHITE,
				Position = UDim2.fromScale(corner.X, corner.Y),
				Size = size,
			}, finder)
		end
	end
	local bar: Frame = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1 }, gui)
	local scale: UIScale = make("UIScale", {}, bar)
	bar.Size = UDim2.fromOffset(280, 84)

	local view: Rules.View = { r = 1, y = 0, h = 1 }
	local function layout()
		local area = gui.AbsoluteSize
		if area.X <= 0 or area.Y <= 0 then
			return
		end
		local shape = Rules.WIDTH / Rules.HEIGHT
		local height = math.min(area.Y * TALL, area.X * WIDE / shape)
		local width = height * shape
		height, width = math.round(height), math.round(width) -- meio pixel deixaria um risco claro
		local x = math.round((area.X - width) / 2)
		local y = math.round(area.Y * TOP + (area.Y * TALL - height) / 2)
		finder.Position, finder.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(width, height)
		shades[1].Position, shades[1].Size = UDim2.new(), UDim2.fromOffset(area.X, y)
		shades[2].Position = UDim2.fromOffset(0, y + height)
		shades[2].Size = UDim2.fromOffset(area.X, area.Y - y - height)
		shades[3].Position, shades[3].Size = UDim2.fromOffset(0, y), UDim2.fromOffset(x, height)
		shades[4].Position, shades[4].Size = UDim2.fromOffset(x + width, y), UDim2.fromOffset(x, height)
		local under = area.Y - area.Y * (TOP + TALL)
		bar.Position = UDim2.new(0.5, 0, 0, area.Y - under / 2)
		scale.Scale = math.clamp(math.min(under / 100, area.X / 440), 0.55, 1.6)
		view = { r = area.X / area.Y, y = y / area.Y, h = height / area.Y }
	end
	layout()
	table.insert(connections, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))

	local function round(name: string, icon: string, x: number): TextButton
		local button: TextButton = make("TextButton", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			AutoButtonColor = false,
			BackgroundColor3 = BLACK,
			BackgroundTransparency = 0.35,
			Name = name,
			Position = UDim2.new(0.5, x, 0.5, 0),
			Size = UDim2.fromOffset(50, 50),
			Text = "",
		}, bar)
		Style.corner(button, UDim.new(1, 0))
		local holder = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(24, 24),
		}, button)
		Icons.draw(holder, icon, WHITE, BLACK)
		return button
	end
	local cancel = round("Fechar", "fechar", -112)
	local flip = round("Virar", "virar", 112)
	local shutter: TextButton = make("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutoButtonColor = false,
		BackgroundColor3 = WHITE,
		Modal = true, -- em primeira pessoa, solta o mouse
		Name = "Tirar",
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(64, 64),
		Text = "",
	}, bar)
	Style.corner(shutter, UDim.new(1, 0))
	local ring = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(76, 76),
	}, shutter)
	Style.corner(ring, UDim.new(1, 0))
	make("UIStroke", { Color = WHITE, Thickness = 4 }, ring)

	-- Virada: a câmera fica na frente do rosto e acompanha o jogador.
	local flipped = false
	local function face(on: boolean)
		if on == flipped then
			return
		end
		flipped = on
		local camera = workspace.CurrentCamera
		if not on then
			RunService:UnbindFromRenderStep(STEP)
			camera.CameraType = Enum.CameraType.Custom
			return
		end
		camera.CameraType = Enum.CameraType.Scriptable
		RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, function()
			local character = me.Character
			local root = character and character.PrimaryPart
			local head = character and character:FindFirstChild("Head")
			if root and head and head:IsA("BasePart") then
				local look = root.CFrame.LookVector
				local from = head.Position + look * FACE_STUDS + Vector3.new(0, 0.6, 0)
				camera.CFrame = CFrame.lookAt(from, head.Position - Vector3.new(0, 0.5, 0))
			end
		end)
	end

	local keys = Keys.context("VoxelCamera", { Priority = 3000, Sink = true })
	local open = true
	local function finish(capture: any)
		if not open then
			return
		end
		open = false
		close = nil
		face(false)
		keys:Destroy()
		for _, connection in connections do
			connection:Disconnect()
		end
		gui:Destroy()
		if bubbles then
			bubbles.Enabled = hadBubbles
		end
		done(capture, if capture then view else nil)
	end
	close = function()
		finish(nil)
	end

	local taking = false
	local function take()
		if taking then
			return
		end
		taking = true
		local answered = false
		local function answer(capture: any)
			if answered or not open then
				return
			end
			answered = true
			-- O clarão da foto.
			local flash = make("Frame", {
				BackgroundColor3 = WHITE,
				BackgroundTransparency = 0.1,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 9,
			}, gui)
			TweenService:Create(flash, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
			task.wait(0.3)
			finish(capture)
		end
		local ok = pcall(function()
			CaptureService:TakeScreenshotCaptureAsync(function(result, capture)
				answer(if result == Enum.ScreenshotCaptureResult.Success then capture else nil)
			end, { UICaptureMode = Enum.UICaptureMode.None })
		end)
		if not ok then
			answer(nil)
		end
		task.delay(SHOT_SECONDS, answer, nil)
	end
	shutter.Activated:Connect(take)
	cancel.Activated:Connect(function()
		finish(nil)
	end)
	flip.Activated:Connect(function()
		face(not flipped)
	end)
	Keys.bind(keys, "Tirar", { Enum.KeyCode.ButtonR2, Enum.KeyCode.Return }, take)
	Keys.bind(keys, "Fechar", { Enum.KeyCode.ButtonB }, function()
		finish(nil)
	end)
	Keys.bind(keys, "Virar", { Enum.KeyCode.ButtonY, Enum.KeyCode.F }, function()
		face(not flipped)
	end)
	Keys.mount(keys)
	table.insert(
		connections,
		me.CharacterRemoving:Connect(function()
			finish(nil)
		end)
	)
end

return Camera
