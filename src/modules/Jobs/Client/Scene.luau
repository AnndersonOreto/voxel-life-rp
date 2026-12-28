--!strict
-- A câmera da janela da vaga: chega perto do boneco da profissão, no expositor, e o deixa do lado
-- que a janela não cobre. O painel do expositor some enquanto isso (a janela diz o mesmo).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Scene = {}

Scene.TAG = "PainelDaProfissao"

local STEP = "VoxelVagaCamera"
local SECONDS = 0.55
local CUT_STUDS = 18 -- mais longe que isso (o outro lado do palco VIP), a câmera corta direto
local CLOSE_STUDS = 5 -- quem está a esta distância da câmera some, para não tapar a cena
local FOV = 60
-- No espaço do painel, que olha para -Z: o meio do boneco (quando ele não é achado) e a câmera, a
-- partir dele.
local BODY = Vector3.new(1.9, -5.3, -3.3)
local AWAY = Vector3.new(-1.3, 0.9, -7.4)
local HALF_WIDTH, FRONT, BELOW = 4.6, -9, -13 -- até onde vai a cena de um painel

-- Onde está o boneco deste painel, no espaço dele. nil: é o lado sem boneco do palco VIP.
local function bodyOf(panel: BasePart): Vector3?
	local parent = panel.Parent
	if parent == nil then
		return nil
	end
	local low, high = math.huge, -math.huge
	local depth, count = 0, 0
	for _, part in parent:GetDescendants() do
		if part.Name == "Manequim" and part:IsA("BasePart") then
			local at = panel.CFrame:PointToObjectSpace(part.Position)
			if math.abs(at.X) < HALF_WIDTH and at.Z < 0 and at.Z > FRONT and at.Y < 0 and at.Y > BELOW then
				low, high = math.min(low, at.X), math.max(high, at.X)
				depth += at.Z
				count += 1
			end
		end
	end
	return if count > 0 then Vector3.new((low + high) / 2, BODY.Y, depth / count) else nil
end

-- O painel desta profissão mais perto: o que tem boneco vem primeiro.
local function find(id: string, from: Vector3): (BasePart?, Vector3?)
	local best: BasePart?, body: Vector3?, distance = nil, nil, math.huge
	for _, panel in CollectionService:GetTagged(Scene.TAG) do
		if panel:GetAttribute("profissao") == id and panel:IsA("BasePart") and panel:IsDescendantOf(workspace) then
			local at = bodyOf(panel)
			local far = (panel.Position - from).Magnitude + (if at then 0 else 1000)
			if far < distance then
				best, body, distance = panel, at, far
			end
		end
	end
	return best, body
end

-- side: onde o boneco fica na tela, de -1 (esquerda) a 1; up: de -1 (embaixo) a 1.
export type Frame = { side: number, up: number, back: number }

-- Leva a câmera. Devolve a função que muda o enquadramento (a tela girou) e a que desfaz tudo;
-- sem expositor por perto, devolve nil e a câmera fica como está.
function Scene.open(id: string, frame: Frame): ((Frame) -> ()?, () -> ()?)
	local camera = workspace.CurrentCamera
	local panel, body = find(id, camera.CFrame.Position)
	if panel == nil then
		return nil, nil
	end
	local middle = body or BODY
	local target = panel.CFrame:PointToWorldSpace(middle)
	local now = frame

	-- A câmera olha para o boneco e depois gira, para ele parar no ponto pedido da tela.
	local function goal(): CFrame
		local size = camera.ViewportSize
		local tall = math.tan(math.rad(FOV) / 2)
		local wide = tall * size.X / math.max(size.Y, 1)
		local from = panel.CFrame:PointToWorldSpace(middle + AWAY * now.back)
		return CFrame.lookAt(from, target)
			* CFrame.Angles(0, math.atan(now.side * wide), 0)
			* CFrame.Angles(-math.atan(now.up * tall), 0, 0)
	end

	local startCFrame, startFov, startType = camera.CFrame, camera.FieldOfView, camera.CameraType
	local cut = (startCFrame.Position - goal().Position).Magnitude > CUT_STUDS
	local began = os.clock()
	camera.CameraType = Enum.CameraType.Scriptable
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, function()
		local passed = if cut then 1 else math.min((os.clock() - began) / SECONDS, 1)
		local alpha = TweenService:GetValue(passed, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		camera.CFrame = startCFrame:Lerp(goal(), alpha)
		camera.FieldOfView = startFov + (FOV - startFov) * alpha
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if character and root then
				local near = (root.Position - camera.CFrame.Position).Magnitude < CLOSE_STUDS
				if near or player == Players.LocalPlayer then
					for _, part in character:GetDescendants() do
						if part:IsA("BasePart") or part:IsA("Decal") then
							(part :: any).LocalTransparencyModifier = 1
						end
					end
				end
			end
		end
	end)

	local gui = panel:FindFirstChildOfClass("SurfaceGui")
	panel.LocalTransparencyModifier = 1
	if gui then
		gui.Enabled = false
	end

	return function(changed: Frame)
		now = changed
	end, function()
		RunService:UnbindFromRenderStep(STEP)
		camera.CFrame, camera.FieldOfView = startCFrame, startFov
		camera.CameraType = if startType == Enum.CameraType.Scriptable then Enum.CameraType.Custom else startType
		for _, player in Players:GetPlayers() do
			for _, part in if player.Character then player.Character:GetDescendants() else {} do
				if part:IsA("BasePart") or part:IsA("Decal") then
					(part :: any).LocalTransparencyModifier = 0
				end
			end
		end
		panel.LocalTransparencyModifier = 0
		if gui then
			gui.Enabled = true
		end
	end
end

return Scene
