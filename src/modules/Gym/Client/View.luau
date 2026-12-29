--!strict
-- A câmera do treino: de lado e um pouco à frente, para ver o corpo inteiro e o aparelho. Se uma
-- parede tapa esse lado, vai para o outro.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Machines = require(ReplicatedStorage.Modules.Gym.Machines)

local View = {}

local STEP = "VoxelAcademiaCamera"
local SECONDS = 0.6
local FOV = 60
local MARGIN = 0.8

local function clear(base: CFrame, from: Vector3, to: Vector3, ignore: { Instance }): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	local a, b = base:PointToWorldSpace(to), base:PointToWorldSpace(from)
	local hit = workspace:Raycast(a, b - a, params)
	return if hit then math.max(0.4, (hit.Distance - MARGIN) / (b - a).Magnitude) else 1
end

-- base: o meio do aparelho no chão. back: quanto a câmera se afasta (telas estreitas pedem mais).
-- Devolve a função que desfaz.
function View.open(kind: string, base: CFrame, ignore: { Instance }, back: number): () -> ()
	local camera = workspace.CurrentCamera
	local spec = Machines.LIST[kind].camera
	local to = spec.to
	local from = to + (spec.from - to) * back
	local mirrored = Vector3.new(-from.X, from.Y, from.Z)
	local share, other = clear(base, from, to, ignore), clear(base, mirrored, to, ignore)
	if share < 1 and other > share then
		from, share = mirrored, other
	end
	local goal = CFrame.lookAt(base:PointToWorldSpace(to:Lerp(from, share)), base:PointToWorldSpace(to))

	local fov = FOV * math.min(back, 1.2)
	local startCFrame, startFov = camera.CFrame, camera.FieldOfView
	local began = os.clock()
	camera.CameraType = Enum.CameraType.Scriptable
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, function()
		local passed = math.min((os.clock() - began) / SECONDS, 1)
		local alpha = TweenService:GetValue(passed, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		camera.CFrame = startCFrame:Lerp(goal, alpha)
		camera.FieldOfView = startFov + (fov - startFov) * alpha
	end)
	return function()
		RunService:UnbindFromRenderStep(STEP)
		camera.FieldOfView = startFov
		camera.CameraType = Enum.CameraType.Custom
	end
end

return View
