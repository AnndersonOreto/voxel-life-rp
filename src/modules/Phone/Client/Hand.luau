--!strict
-- Quem está com o celular aberto o segura na mão esquerda (a direita é dos itens) e olha para ele.
-- O servidor diz quem (atributo Rules.HOLDING no Player), e cada cliente desenha os que estão perto.
-- O braço e a cabeça são movidos com IKControl, por isso não depende de animação enviada ao Roblox.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Phone = require(ReplicatedStorage.Shared.Core.Phone)
local Rules = require(ReplicatedStorage.Modules.Phone.Rules)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Hand = {}

local FAR = 80 -- studs da câmera: mais longe que isto não desenha
local SECONDS = 0.5 -- do bolso até a frente do rosto
local POCKET = 0.3 -- a parte desse tempo em que a mão vai ao bolso, ainda vazia
local LOOK = 0.85 -- quanto a cabeça se vira para a tela
local SETTLE_SECONDS = 0.25 -- abrir e fechar sem parar não enche o servidor de pedidos
local VANISH_ATTRIBUTE = "VoxelVanish"
local SIZE = Vector3.new(0.6, 1.2, 0.1)
local PIXELS = 100 -- por stud, na tela do aparelho

-- A mão esquerda, medida a partir do meio do peito (que olha para -Z). wrist: para onde fica o
-- punho; palm: para onde a palma olha.
local function handAt(position: Vector3, wrist: Vector3, palm: Vector3): CFrame
	local up = wrist.Unit
	return CFrame.fromMatrix(position, (palm - up * palm:Dot(up)).Unit, up)
end
local IN_POCKET = handAt(Vector3.new(-1.25, -1.15, -0.15), Vector3.new(-0.1, 1, 0.1), Vector3.xAxis)
local IN_VIEW = handAt(Vector3.new(-0.6, -0.15, -1.7), Vector3.new(-0.3, -0.75, 0.6), Vector3.new(0.25, 0.65, 0.7))
local ELBOW = Vector3.new(-1.8, -2.5, -0.3) -- para onde o cotovelo aponta
local EYES = Vector3.new(-0.3, 0.2, -1.8) -- para onde a cabeça olha
local FINGERS = 0.55 -- do meio da mão ao meio do aparelho

type Held = {
	progress: number, -- 0: braço solto; 1: olhando a tela
	hand: BasePart,
	target: Attachment,
	points: { Attachment },
	arm: IKControl,
	look: IKControl,
	phone: BasePart,
	screen: SurfaceGui,
}

local function smooth(share: number): number
	local x = math.clamp(share, 0, 1)
	return x * x * (3 - 2 * x)
end

local function buildPhone(): (BasePart, SurfaceGui)
	local colors = Style.Phone
	local part = Instance.new("Part")
	part.Name = "Celular"
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Color = colors.metal[2]
	part.Material = Style.Material.built
	part.Size = SIZE
	part.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Tela"
	gui.Enabled = false
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.PixelsPerStud = PIXELS
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.Parent = part
	local sky = Instance.new("Frame")
	sky.BorderSizePixel = 0
	sky.Position = UDim2.fromOffset(4, 4)
	sky.Size = UDim2.new(1, -8, 1, -8)
	sky.Parent = gui
	Style.corner(sky, UDim.new(0, 7))
	local fade = Instance.new("UIGradient")
	fade.Color = ColorSequence.new(colors.wallpaper.dia.sky[1], colors.wallpaper.dia.sky[2])
	fade.Rotation = 90
	fade.Parent = sky
	for index, app in Phone.apps() do
		if index > 4 then
			break
		end
		local tile = Instance.new("Frame")
		tile.BackgroundColor3 = app.colors[1]
		tile.BorderSizePixel = 0
		tile.Position = UDim2.new((index - 1) / 4, 2, 1, -14)
		tile.Size = UDim2.new(0.25, -4, 0, 8)
		tile.Parent = sky
	end
	return part, gui
end

local function build(character: Model): Held?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local torso, hand = character:FindFirstChild("UpperTorso"), character:FindFirstChild("LeftHand")
	local arm, head = character:FindFirstChild("LeftUpperArm"), character:FindFirstChild("Head")
	if not (humanoid and torso and hand and hand:IsA("BasePart") and arm and head) then
		return nil
	end
	local function point(name: string, at: CFrame): Attachment
		local attachment = Instance.new("Attachment")
		attachment.Name = name
		attachment.CFrame = at
		attachment.Parent = torso
		return attachment
	end
	local target = point("AlvoDoCelular", IN_POCKET)
	local elbow, eyes = point("Cotovelo", CFrame.new(ELBOW)), point("Olhar", CFrame.new(EYES))
	local function control(
		name: string,
		kind: Enum.IKControlType,
		root: Instance,
		tip: Instance,
		goal: Instance
	): IKControl
		local ik = Instance.new("IKControl")
		ik.Name = name
		ik.Type = kind
		ik.ChainRoot = root
		ik.EndEffector = tip
		ik.Target = goal
		ik.SmoothTime = 0
		ik.Weight = 0
		ik.Parent = humanoid
		return ik
	end
	local phone, screen = buildPhone()
	phone.Parent = character
	local holding = control("SegurandoCelular", Enum.IKControlType.Transform, arm, hand, target)
	holding.Pole = elbow
	return {
		progress = 0,
		hand = hand,
		target = target,
		points = { target, elbow, eyes },
		arm = holding,
		look = control("OlhandoCelular", Enum.IKControlType.LookAt, head, head, eyes),
		phone = phone,
		screen = screen,
	}
end

local function destroy(held: Held)
	held.arm:Destroy()
	held.look:Destroy()
	for _, point in held.points do
		point:Destroy()
	end
	held.phone:Destroy()
end

function Hand.start(ctx: Types.Context)
	-- O próprio jogador avisa o servidor, que conta aos outros.
	local told, waiting = false, false
	ctx.phone.toggled:Connect(function()
		if waiting then
			return
		end
		waiting = true
		task.wait(SETTLE_SECONDS / 5)
		if ctx.phone.isOpen() ~= told then
			told = ctx.phone.isOpen()
			ctx.net:fire("Hold", told)
		end
		task.wait(SETTLE_SECONDS)
		waiting = false
		if ctx.phone.isOpen() ~= told then
			told = ctx.phone.isOpen()
			ctx.net:fire("Hold", told)
		end
	end)

	local active: { [Model]: Held } = {}

	local function wants(player: Player, character: Model): boolean
		if player:GetAttribute(Rules.HOLDING) ~= true or player:GetAttribute(VANISH_ATTRIBUTE) then
			return false
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		return humanoid ~= nil and humanoid.Health > 0
	end

	RunService.PreAnimation:Connect(function(delta: number)
		local camera = workspace.CurrentCamera
		if camera == nil then
			return
		end
		for character, held in active do
			if character.Parent == nil or held.hand.Parent == nil then
				destroy(held)
				active[character] = nil
			end
		end
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local held = if character then active[character] else nil
			local on = character ~= nil and wants(player, character)
			if character == nil or (held == nil and not on) then
				continue
			end
			local near = (camera.CFrame.Position - character:GetPivot().Position).Magnitude <= FAR
			if not near then
				if held then
					destroy(held)
					active[character] = nil
				end
				continue
			elseif held == nil then
				held = build(character)
				if held == nil then
					continue
				end
				active[character] = held
			end
			local now = held :: Held
			now.progress = math.clamp(now.progress + (if on then delta else -delta) / SECONDS, 0, 1)
			if now.progress <= 0 and not on then
				destroy(now)
				active[character] = nil
				continue
			end
			local up = smooth((now.progress - POCKET) / (1 - POCKET))
			now.arm.Weight = smooth(now.progress / POCKET)
			now.look.Weight = up * LOOK
			now.target.CFrame = IN_POCKET:Lerp(IN_VIEW, up)
		end
	end)

	-- Depois da animação: o aparelho acompanha a mão, sem se prender à física do personagem.
	RunService.PreRender:Connect(function()
		for _, held in active do
			local hand, phone = held.hand, held.phone
			local shown = held.progress > POCKET
			phone.Transparency = if shown then hand.Transparency else 1
			-- Em primeira pessoa a câmera esconde o corpo, mas não a tela.
			held.screen.Enabled = shown and hand.Transparency < 1 and hand.LocalTransparencyModifier < 0.5
			phone.CFrame = hand.CFrame
				* CFrame.fromMatrix(
					Vector3.new(hand.Size.X / 2 + SIZE.Z / 2, -FINGERS, 0),
					-Vector3.zAxis,
					-Vector3.yAxis,
					-Vector3.xAxis
				)
		end
	end)
end

return Hand
