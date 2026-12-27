--!strict
-- O ícone de um item: o próprio desenho dele, visto de frente e um pouco de cima. Só no cliente;
-- outros módulos também usam (a loja de Cash).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage.Modules.Inventory.Items)
local Shape = require(ReplicatedStorage.Modules.Inventory.Shape)

local Icon = {}

local VIEW = 18 -- ângulo da câmera: fechado, para não entortar o desenho
local FROM = Vector3.new(-0.55, 0.5, -1).Unit
local ROUND = 0.82 -- cilindro e bola não chegam aos cantos da caixa deles
local MARGIN = 1.35 -- folga em volta

-- from: de onde a câmera olha, para um desenho que pede outro ângulo.
function Icon.draw(parent: Instance, item: Items.Item, from: Vector3?): ViewportFrame
	local frame = Instance.new("ViewportFrame")
	frame.Name = "Item"
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1, 1)
	frame.Ambient = Color3.fromRGB(170, 174, 186)
	frame.LightColor = Color3.fromRGB(255, 252, 244)
	frame.LightDirection = Vector3.new(0.5, -1, 0.7)
	local model = Shape.build(item)
	model.Parent = frame
	-- A câmera chega perto até o desenho ocupar o quadro, meça ele quanto medir.
	local view = CFrame.lookAt(if from then from.Unit else FROM, Vector3.zero)
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local round = if part:IsA("Part") and part.Shape ~= Enum.PartType.Block then ROUND else 1
			for corner = 0, 7 do
				local half = part.Size / 2 * round
				local point = view:PointToObjectSpace(
					part.CFrame
						* Vector3.new(
							if corner % 2 == 0 then half.X else -half.X,
							if corner // 2 % 2 == 0 then half.Y else -half.Y,
							if corner // 4 == 0 then half.Z else -half.Z
						)
				)
				low, high = low:Min(point), high:Max(point)
			end
		end
	end
	local size = high - low
	local distance = math.max(size.X, size.Y) * MARGIN / 2 / math.tan(math.rad(VIEW / 2)) + size.Z / 2
	local camera = Instance.new("Camera")
	camera.FieldOfView = VIEW
	camera.CFrame = view.Rotation + view * ((low + high) / 2 + Vector3.zAxis * distance)
	camera.Parent = frame
	frame.CurrentCamera = camera
	frame.Parent = parent
	return frame
end

return Icon
