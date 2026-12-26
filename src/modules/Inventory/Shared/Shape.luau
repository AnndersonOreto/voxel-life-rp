--!strict
-- Monta o desenho de um item com blocos. Usado no chão e na mão (servidor) e nos ícones
-- (cliente).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(script.Parent.Items)
local Style = require(ReplicatedStorage.Shared.Style)

local Shape = {}

Shape.TAG = "ItemNoChao" -- CollectionService: o cliente gira os que estão perto
Shape.DROP_SECONDS = 0.5 -- do corpo de quem largou até o chão; antes disso ninguém pega
Shape.USING = "Usando" -- atributo do personagem que está usando um item: "comer" ou "beber"
Shape.GROUND_SCALE = 1.15 -- tamanho do item no chão

-- O modelo gira em torno do PrimaryPart, um bloco invisível na base do item.
function Shape.build(item: Items.Item, scale: number?): Model
	local size = scale or 1
	local model = Instance.new("Model")
	local base = Instance.new("Part")
	base.Name = "Base"
	base.Size = Vector3.one * 0.05
	base.Transparency = 1
	base.CFrame = CFrame.identity
	base.Parent = model
	model.PrimaryPart = base
	for index, piece in item.pieces do
		local part = Instance.new("Part")
		part.Name = `Peca{index}`
		part.Color = Items.color(piece.color) or Style.World.pedra
		part.Material = Style.Material.built
		part.Transparency = piece.clear or 0
		part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		local turn = piece.turn or { 0, 0, 0 }
		local at = CFrame.new(piece.at[1] * size, piece.at[2] * size, piece.at[3] * size)
			* CFrame.Angles(math.rad(turn[1]), math.rad(turn[2]), math.rad(turn[3]))
		if piece.shape == "cilindro" then
			-- O cilindro do Roblox deita no eixo X.
			part.Shape = Enum.PartType.Cylinder
			part.Size = Vector3.new(piece.size[2], piece.size[1], piece.size[3]) * size
			at *= CFrame.Angles(0, 0, math.rad(90))
		else
			part.Shape = if piece.shape == "bola" then Enum.PartType.Ball else Enum.PartType.Block
			part.Size = Vector3.new(piece.size[1], piece.size[2], piece.size[3]) * size
		end
		part.CFrame = at
		part.Parent = model
	end
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
			part.Massless = true
			part.Anchored = true
		end
	end
	return model
end

-- Põe o item num Tool: a base vira o Handle, que o Roblox prende na mão.
function Shape.fill(tool: Tool, item: Items.Item, scale: number?)
	local model = Shape.build(item, scale)
	local base = model.PrimaryPart :: BasePart
	base.Name = "Handle"
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") then
			if part ~= base then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = base
				weld.Part1 = part
				weld.Parent = part
			end
			part.Anchored = false
			part.Parent = tool
		end
	end
	model:Destroy()
end

return Shape
