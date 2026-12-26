--!strict
-- O ícone de um item: o próprio desenho dele, visto de frente e um pouco de cima.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage.Modules.Inventory.Items)
local Shape = require(ReplicatedStorage.Modules.Inventory.Shape)

local Icon = {}

local VIEW = 18 -- ângulo da câmera: fechado, para não entortar o desenho
local FROM = Vector3.new(-0.55, 0.5, -1).Unit

function Icon.draw(parent: Instance, item: Items.Item): ViewportFrame
	local frame = Instance.new("ViewportFrame")
	frame.Name = "Item"
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1, 1)
	frame.Ambient = Color3.fromRGB(170, 174, 186)
	frame.LightColor = Color3.fromRGB(255, 252, 244)
	frame.LightDirection = Vector3.new(0.5, -1, 0.7)
	local model = Shape.build(item)
	model.Parent = frame
	local middle, size = model:GetBoundingBox()
	local camera = Instance.new("Camera")
	camera.FieldOfView = VIEW
	local distance = size.Magnitude * 0.5 / math.sin(math.rad(VIEW / 2))
	camera.CFrame = CFrame.lookAt(middle.Position + FROM * distance, middle.Position)
	camera.Parent = frame
	frame.CurrentCamera = camera
	frame.Parent = parent
	return frame
end

return Icon
