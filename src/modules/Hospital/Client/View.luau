--!strict
-- A câmera de quem está na maca: dos pés da cama, de cima, olhando para o rosto.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local View = {}

local STEP = "VoxelHospitalCamera"
local FOV = 60
local BACK, UP = 8, 8.4
local MARGIN = 0.6

-- body: o corpo deitado (Rules.lying). Devolve a função que desfaz.
function View.open(body: CFrame): () -> ()
	local camera = workspace.CurrentCamera
	local head = body.UpVector
	local to = body.Position + head * 0.4
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	local before = camera.FieldOfView
	local seen: Model? = nil
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, function()
		camera.CameraType = Enum.CameraType.Scriptable -- o personagem novo a põe de volta em Custom
		local character = Players.LocalPlayer.Character
		if character ~= seen then
			seen = character -- morreu na maca: o corpo agora é outro
			params.FilterDescendantsInstances = if character then { character } else {}
		end
		local screen = camera.ViewportSize
		local upright = screen.Y > screen.X
		local small = not upright and screen.Y < 600
		local away = (-head * BACK + Vector3.yAxis * UP) * (if upright then 1.25 else 1)
		-- Do começo (perto do teto da cama) para trás: uma parede ou o teto encurta a distância.
		local start = to + Vector3.yAxis * 2
		local path = to + away - start
		local hit = workspace:Raycast(start, path, params)
		local at = start + path * (if hit then math.max(0.4, (hit.Distance - MARGIN) / path.Magnitude) else 1)
		-- O prontuário tapa um lado da tela: o corpo vai para o outro.
		camera.CFrame = CFrame.lookAt(at, to)
			* CFrame.Angles(if upright then -0.19 else 0, if small then -0.32 elseif upright then 0 else -0.12, 0)
		camera.FieldOfView = FOV
	end)
	return function()
		RunService:UnbindFromRenderStep(STEP)
		camera.FieldOfView = before
		camera.CameraType = Enum.CameraType.Custom
		-- Quem morre na maca nasce com a câmera presa aqui, e ela continuaria seguindo o corpo antigo.
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			camera.CameraSubject = humanoid
		end
	end
end

return View
