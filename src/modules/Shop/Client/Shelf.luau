--!strict
-- O desenho de uma prateleira ou de um freezer, cheio do produto, com o nome e o preço na placa.
-- Blocos lisos, como o resto do que é construído na cidade. Quem segura o jogador é o bloco invisível
-- do servidor; as peças de SOLID seguram a câmera, que atravessa o que é invisível.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Modules.Shop.Catalog)
local Items = require(ReplicatedStorage.Modules.Inventory.Items)
local Layout = require(ReplicatedStorage.Modules.Shop.Layout)
local Shape = require(ReplicatedStorage.Modules.Inventory.Shape)
local Style = require(ReplicatedStorage.Shared.Style)

local Shelf = {}

local World = Style.World
local GLASS = 0.8
local SOLID = { Fundo = true, Lado = true, Placa = true }
local PIXELS = 60 -- por stud, na placa

export type Texts = { name: string, price: string, empty: boolean }

local function block(
	model: Model,
	name: string,
	x0: number,
	x1: number,
	y0: number,
	y1: number,
	z0: number,
	z1: number,
	color: Color3,
	material: Enum.Material?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	local solid = SOLID[name] == true
	part.CanCollide, part.CanQuery, part.CanTouch = solid, solid, false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Material = material or Style.Material.built
	part.Color = color
	part.Size = Vector3.new(x1 - x0, y1 - y0, z1 - z0)
	part.CFrame = CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
	part.Parent = model
	return part
end

local function label(parent: Instance, props: { [string]: any }): TextLabel
	local text = Instance.new("TextLabel")
	text.FontFace = Style.FontBold
	text.TextScaled = true
	text.BorderSizePixel = 0
	for key, value in props do
		(text :: any)[key] = value
	end
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 44
	limit.Parent = text
	text.Parent = parent
	return text
end

-- O nome à esquerda e o preço numa etiqueta clara à direita.
local function sign(board: Part, texts: Texts)
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Front
	face.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	face.PixelsPerStud = PIXELS
	face.LightInfluence = 0.3
	face.MaxDistance = 90
	face.Parent = board
	label(face, {
		Name = "Nome",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.04, 0.16),
		Size = UDim2.fromScale(0.55, 0.68),
		Text = texts.name,
		TextColor3 = Style.Colors.text,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local tag = Instance.new("Frame")
	tag.Name = "Etiqueta"
	tag.BorderSizePixel = 0
	tag.BackgroundColor3 = if texts.empty then World.branco else World.amarelo
	tag.Position = UDim2.fromScale(0.62, 0.16)
	tag.Size = UDim2.fromScale(0.34, 0.68)
	tag.Parent = face
	label(tag, {
		Name = "Preco",
		BackgroundTransparency = 1,
		Position = UDim2.fromScale(0.06, 0.08),
		Size = UDim2.fromScale(0.88, 0.84),
		Text = texts.price,
		TextColor3 = World.preto,
	})
end

local W, D = Layout.SIZE.X / 2, Layout.SIZE.Z / 2
local SIDE = 0.2

local function freezer(model: Model, boards: { number })
	local dark = World.preto:Lerp(World.cinza, 0.6)
	block(model, "Fundo", -W + SIDE, W - SIDE, 0, Layout.TOP, D - 0.15, D, World.quartzo)
	block(model, "Base", -W + SIDE, W - SIDE, 0, Layout.FLOOR - 0.1, -D, D - 0.15, dark)
	for _, s in { -1, 1 } do
		local x = s * (W - SIDE / 2)
		block(model, "Lado", x - SIDE / 2, x + SIDE / 2, 0, Layout.TOP, -D, D, dark)
		block(
			model,
			"Luz",
			x - s * 0.14 - 0.04,
			x - s * 0.14 + 0.04,
			Layout.FLOOR,
			Layout.TOP,
			-D + 0.2,
			-D + 0.32,
			World.branco,
			Style.Material.light
		)
	end
	for _, y in boards do
		block(model, "Grade", -W + SIDE, W - SIDE, y - Layout.BOARD, y, -D + 0.35, D - 0.15, World.branco)
	end
	local glass = block(
		model,
		"Vidro",
		-W + SIDE,
		W - SIDE,
		Layout.FLOOR,
		Layout.TOP,
		-D,
		-D + 0.08,
		World.vidro,
		Style.Material.glass
	)
	glass.Transparency = GLASS
	glass.CastShadow = false
	block(model, "Montante", -0.07, 0.07, Layout.FLOOR, Layout.TOP, -D - 0.02, -D + 0.1, dark)
	for _, x in { -0.28, 0.28 } do
		block(model, "Puxador", x - 0.06, x + 0.06, 2.4, 4, -D - 0.18, -D - 0.02, World.pedra)
	end
end

local function shelf(model: Model, boards: { number })
	local wood = World.betula:Lerp(World.carvalho, 0.35)
	block(model, "Fundo", -W + SIDE, W - SIDE, 0, Layout.TOP, D - 0.15, D, World.quartzo)
	block(model, "Base", -W + SIDE, W - SIDE, 0, Layout.FLOOR - Layout.BOARD, -D + 0.1, D - 0.15, World.cinza)
	for _, s in { -1, 1 } do
		local x = s * (W - SIDE / 2)
		block(model, "Lado", x - SIDE / 2, x + SIDE / 2, 0, Layout.TOP, -D, D, wood)
	end
	for _, y in boards do
		block(model, "Prateleira", -W + SIDE, W - SIDE, y - Layout.BOARD, y, -D, D - 0.15, wood)
	end
end

-- base: o chão, no meio do móvel, com a frente em -Z.
function Shelf.build(id: string, base: CFrame, texts: Texts, parent: Instance): Model
	local product, item = Catalog.LIST[id], Items.BASE[id]
	local plan = Layout.plan(item)
	local model = Instance.new("Model")
	model.Name = id
	local origin = Instance.new("Part")
	origin.Name = "Origem"
	origin.Anchored = true
	origin.CanCollide, origin.CanQuery, origin.CanTouch = false, false, false
	origin.Transparency = 1
	origin.Size = Vector3.one * 0.05
	origin.CFrame = CFrame.identity
	origin.Parent = model
	model.PrimaryPart = origin
	if product.shelf == "freezer" then
		freezer(model, plan.boards)
	else
		shelf(model, plan.boards)
	end
	local color = (World :: { [string]: Color3 })[product.color]
	sign(block(model, "Placa", -W, W, Layout.TOP, Layout.SIZE.Y, -D, D, color), texts)
	if not texts.empty then
		local sample = Shape.build(item, plan.scale)
		sample.Name = "Produto"
		for _, spot in plan.spots do
			local copy = sample:Clone()
			copy:PivotTo(CFrame.new(spot))
			copy.Parent = model
		end
		sample:Destroy()
	end
	model:PivotTo(base)
	model.Parent = parent
	return model
end

return Shelf
