--!strict
-- Os estilos no mundo (VOX-113): o atendente, o círculo no chão e a placa. Só no cliente e
-- só perto do jogador; o servidor não carrega peça nenhuma por ponto. Blocos lisos, como os
-- manequins e o resto do que é construído na cidade.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Interaction = require(ReplicatedStorage.Shared.Core.Interaction)
local Style = require(ReplicatedStorage.Shared.Style)

local Visuals = {}

local World = Style.World
local NAME_DISTANCE = 60
local HEAD_LIMIT = math.rad(65)
-- A luz do círculo: some de baixo para cima. São tubos um dentro do outro, todos saindo do
-- chão e cada um um pouco mais alto, somados: assim não há emenda entre as faixas.
local GLOW_LAYERS = 24
local GLOW_STRENGTH = 0.6 -- opacidade no chão

export type Texts = { title: string, text: string, price: string }

export type Visual = {
	model: Model,
	-- Onde o botão de interagir aparece.
	anchor: BasePart,
	-- Mexe o que se mexe (só chamado perto do jogador).
	step: ((clock: number, delta: number, watcher: Vector3?) -> ())?,
}

local SKINS = {
	Color3.fromRGB(224, 172, 128),
	Color3.fromRGB(141, 91, 60),
	Color3.fromRGB(198, 140, 98),
	Color3.fromRGB(96, 62, 42),
}
local HAIRS = {
	Color3.fromRGB(38, 28, 22),
	Color3.fromRGB(78, 50, 28),
	Color3.fromRGB(20, 20, 24),
	Color3.fromRGB(150, 104, 52),
	Color3.fromRGB(120, 116, 112),
}

-- O mesmo ponto tem sempre a mesma pele e o mesmo cabelo, em todo jogador.
local function seedOf(id: string): number
	local seed = 7
	for index = 1, #id do
		seed = (seed * 31 + string.byte(id, index)) % 1000003
	end
	return seed
end

local function block(parent: Instance, size: Vector3, frame: CFrame, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = material or Style.Material.built
	part.Color = color
	part.Size = size
	part.CFrame = frame
	part.Parent = parent
	return part
end

local function anchorAt(model: Model, frame: CFrame): Part
	local part = block(model, Vector3.one * 0.2, frame, Color3.new())
	part.Name = "Ancora"
	part.Transparency = 1
	part.CanQuery = false
	return part
end

-- O chão embaixo do ponto (a peça do ponto flutua um pouco acima dele).
local function ground(position: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	local hit = workspace:Raycast(position + Vector3.yAxis * 0.5, -Vector3.yAxis * 14, params)
	return if hit then hit.Position else position - Vector3.yAxis
end

-- Em pé no chão, virado para onde a peça do ponto olha.
local function standing(frame: CFrame): CFrame
	local base = ground(frame.Position)
	local look = frame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.01 then
		look = -Vector3.zAxis
	end
	return CFrame.lookAt(base, base + look)
end

local function label(parent: Instance, props: { [string]: any }): TextLabel
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.FontFace = Style.FontBold
	text.TextColor3 = Style.Colors.text
	for key, value in props do
		(text :: any)[key] = value
	end
	text.Parent = parent
	return text
end

-- O nome em cima do ponto.
local function nameTag(anchor: BasePart, title: string, color: Color3)
	if title == "" then
		return
	end
	local tag = Instance.new("BillboardGui")
	tag.Name = "Nome"
	tag.Size = UDim2.fromOffset(220, 28)
	tag.MaxDistance = NAME_DISTANCE
	tag.LightInfluence = 0
	tag.Parent = anchor
	local text = label(tag, { Text = title, TextSize = 20, Size = UDim2.fromScale(1, 1), TextColor3 = color })
	local stroke = Instance.new("UIStroke")
	stroke.Color = Style.Colors.outline
	stroke.Thickness = 2
	stroke.Parent = text
end

local function worldColor(name: string?, fallback: Color3): Color3
	return (name and World[name]) or fallback
end

function Visuals.npc(model: Model, point: Interaction.Point, frame: CFrame, texts: Texts): Visual
	local base = standing(frame)
	local accent = Style.Point[point.color]
	local look: any = point.look or {}
	local seed = seedOf(point.id)
	local skin = SKINS[seed % #SKINS + 1]
	local hair = HAIRS[(seed // 7) % #HAIRS + 1]
	local longHair = (seed // 53) % 2 == 1
	local shirt = worldColor(look.camisa, World.quartzo)
	local pants = worldColor(look.calca, World.cinza)
	local vest = look.colete and World[look.colete]
	-- Sem roupa escolhida: camisa clara e gravata na cor do tipo do ponto.
	local tie = if look.gravata then World[look.gravata] elseif look.camisa then nil else accent

	local function add(x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, color: Color3): Part
		return block(
			model,
			Vector3.new(x1 - x0, y1 - y0, z1 - z0),
			base * CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2),
			color
		)
	end

	for _, side in { -1, 1 } do
		local x0, x1 = math.min(side * 0.04, side * 0.96), math.max(side * 0.04, side * 0.96)
		add(x0, x1, 0, 0.45, -0.7, 0.45, World.preto)
		add(x0, x1, 0.45, 2.1, -0.45, 0.45, pants)
	end
	add(-1, 1, 2.1, 4.05, -0.5, 0.5, shirt)
	add(-1.03, 1.03, 2.05, 2.3, -0.53, 0.53, World.preto)
	if vest then
		add(-1.06, 1.06, 2.35, 3.95, -0.6, 0.6, vest)
	end
	if tie then
		add(-0.13, 0.13, 2.6, 3.95, -0.66, -0.5, tie)
	end
	add(-0.3, 0.3, 4.05, 4.2, -0.3, 0.3, skin)

	-- Peças que se mexem: guardadas em relação ao ombro e ao pescoço.
	local moving: { { part: Part, offset: CFrame, joint: string } } = {}
	local shoulders = {
		left = base * CFrame.new(-1.45, 3.9, 0),
		right = base * CFrame.new(1.45, 3.9, 0),
	}
	for name, shoulder in shoulders do
		for _, piece in
			{
				{ 0.84, -0.9, 0.15, 0.88, shirt },
				{ 0.8, -1.5, -0.9, 0.84, if look.camisa then skin else shirt },
				{ 0.76, -1.95, -1.5, 0.8, skin },
			} :: { { any } }
		do
			local width, y0, y1, depth, color = table.unpack(piece)
			local offset = CFrame.new(0, (y0 + y1) / 2, 0)
			local part = block(model, Vector3.new(width, y1 - y0, depth), shoulder * offset, color)
			table.insert(moving, { part = part, offset = offset, joint = name })
		end
	end

	local neck = base * CFrame.new(0, 4.2, 0)
	local function head(x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, color: Color3)
		local offset = CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)
		local part = block(model, Vector3.new(x1 - x0, y1 - y0, z1 - z0), neck * offset, color)
		table.insert(moving, { part = part, offset = offset, joint = "neck" })
	end
	head(-0.6, 0.6, 0, 1.15, -0.6, 0.6, skin)
	for _, x in { -0.26, 0.26 } do
		head(x - 0.08, x + 0.08, 0.52, 0.72, -0.64, -0.6, World.preto)
	end
	head(-0.18, 0.18, 0.24, 0.31, -0.63, -0.6, skin:Lerp(World.preto, 0.45))
	head(-0.66, 0.66, if longHair then -0.35 else 0.4, 1.15, 0.1, 0.68, hair)
	local hat = look.chapeu
	if hat == nil then
		head(-0.67, 0.67, 0.98, 1.28, -0.67, 0.68, hair)
	else
		local color = worldColor(look.corDoChapeu, accent)
		if hat == "capacete" then
			head(-0.72, 0.72, 0.95, 1.55, -0.72, 0.72, color)
			head(-0.7, 0.7, 0.95, 1.07, -1.1, -0.72, color)
		elseif hat == "quepe" then
			head(-0.66, 0.66, 0.95, 1.25, -0.66, 0.69, color)
			head(-0.82, 0.82, 1.25, 1.5, -0.82, 0.82, color)
			head(-0.6, 0.6, 0.92, 1.02, -1.05, -0.66, World.preto)
		else
			head(-0.68, 0.68, 0.9, 1.4, -0.68, 0.69, color)
			head(-0.55, 0.55, 0.9, 1.02, -1.2, -0.68, color)
		end
	end

	local anchor = anchorAt(model, base * CFrame.new(0, 6.3, 0))
	nameTag(anchor, texts.title, Style.Colors.text)

	-- Respira, balança de leve os braços e olha para quem chega perto.
	local yaw = 0
	local parts, frames = {}, {}
	for index, item in moving do
		parts[index] = item.part
	end
	local phase = (seed % 100) / 100 * math.pi * 2
	local function step(clock: number, delta: number, watcher: Vector3?)
		local target = 0
		if watcher then
			local seen = base:PointToObjectSpace(watcher)
			local angle = math.atan2(-seen.X, -seen.Z)
			if math.abs(angle) < math.rad(110) and Vector2.new(seen.X, seen.Z).Magnitude < 25 then
				target = math.clamp(angle, -HEAD_LIMIT, HEAD_LIMIT)
			end
		end
		yaw += (target - yaw) * math.min(1, delta * 6)
		local swing = math.rad(4 + 2.5 * math.sin(clock * 1.6 + phase))
		local joints = {
			neck = neck * CFrame.new(0, 0.02 * math.sin(clock * 1.6 + phase), 0) * CFrame.Angles(0, yaw, 0),
			left = shoulders.left * CFrame.Angles(swing, 0, math.rad(-2)),
			right = shoulders.right * CFrame.Angles(-swing * 0.4, 0, math.rad(2)),
		}
		for index, item in moving do
			frames[index] = (joints :: any)[item.joint] * item.offset
		end
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	step(0, 0, nil)
	return { model = model, anchor = anchor, step = step }
end

function Visuals.circulo(model: Model, point: Interaction.Point, frame: CFrame, texts: Texts): Visual
	local base = CFrame.new(ground(frame.Position))
	local color = Style.Point[point.color]
	local radius = point.reach
	local height = math.clamp(radius * 1.6, 3, 8)
	local center = anchorAt(model, base)
	center.Name = "Centro"
	local function tube(top: number, thickness: number, tint: Color3, opacity: number): CylinderHandleAdornment
		local wall = Instance.new("CylinderHandleAdornment")
		wall.Adornee = center
		wall.Radius = radius
		wall.InnerRadius = radius - thickness
		wall.Height = top - 0.04
		wall.CFrame = CFrame.new(0, (top + 0.04) / 2, 0) * CFrame.Angles(math.pi / 2, 0, 0)
		wall.Color3 = tint
		wall.Transparency = 1 - opacity
		wall.Parent = center
		return wall
	end
	local below = 0
	for layer = GLOW_LAYERS, 1, -1 do
		-- Quanto a luz tem de cobrir nesta altura, descontado o que os tubos mais altos já cobrem.
		local wanted = GLOW_STRENGTH * (1 - (layer - 1) / GLOW_LAYERS) ^ 1.5
		tube(height * layer / GLOW_LAYERS, 0.002, color, 1 - (1 - wanted) / (1 - below))
		below = wanted
	end
	-- O destaque na base: uma linha clara no chão e um brilho curto logo acima dela.
	local bright = color:Lerp(Color3.new(1, 1, 1), 0.4)
	local halo = { tube(0.7, 0.002, bright, 0.1), tube(0.45, 0.002, bright, 0.15), tube(0.28, 0.002, bright, 0.2) }
	local line = tube(0.16, 0.12, bright, 0.95)
	line.Name = "Destaque"
	-- O nome e o botão ficam logo acima da luz, para ela não tingir o texto.
	local anchor = anchorAt(model, base * CFrame.new(0, height + 0.3, 0))
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = radius * 2.5
	light.Brightness = 0.8
	light.Shadows = false
	light.Parent = center
	nameTag(anchor, texts.title, color:Lerp(Color3.new(1, 1, 1), 0.35))

	local function step(clock: number)
		local pulse = 0.5 + 0.5 * math.sin(clock * 2.4)
		line.Transparency = 0.05 + 0.2 * pulse
		for index, wall in halo do
			wall.Transparency = 1 - (0.05 + 0.05 * index) * (1 - 0.6 * pulse)
		end
	end
	return { model = model, anchor = anchor, step = step }
end

function Visuals.placa(model: Model, point: Interaction.Point, frame: CFrame, texts: Texts): Visual
	local base = standing(frame)
	local color = if point.active then Style.Point[point.color] else Style.Point.desligado
	local function add(x: number, y: number, z: number, size: Vector3, tint: Color3): Part
		return block(model, size, base * CFrame.new(x, y, z), tint)
	end
	add(0, 0.12, 0, Vector3.new(3, 0.24, 1.2), World.cinza)
	for _, x in { -1.55, 1.55 } do
		add(x, 2.4, 0.05, Vector3.new(0.22, 4.4, 0.22), World.cinza)
	end
	local board = add(0, 3.35, 0, Vector3.new(4.4, 2.7, 0.24), Style.Colors.window)
	add(0, 4.8, 0, Vector3.new(4.4, 0.2, 0.28), color)

	local face = Instance.new("SurfaceGui")
	face.Name = "Placa"
	face.Face = Enum.NormalId.Front
	face.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	face.PixelsPerStud = 60
	face.LightInfluence = 0.25
	face.MaxDistance = 140
	face.Parent = board
	local pad = Instance.new("UIPadding")
	for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
		(pad :: any)[side] = UDim.new(0, 14)
	end
	pad.Parent = face
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 6)
	list.Parent = face
	local title = if point.icon
			and point.icon ~= ""
			and texts.title ~= ""
		then `{point.icon} {texts.title}`
		else texts.title
	for index, row in
		{
			{ title, 40, if point.active then Style.Colors.text else Style.Colors.muted },
			{ texts.text, 22, Style.Colors.muted },
			{ texts.price, 34, if point.active then Style.Colors.money else Style.Colors.muted },
		} :: { { any } }
	do
		if row[1] ~= "" then
			label(face, {
				LayoutOrder = index,
				Text = row[1],
				TextSize = row[2],
				TextColor3 = row[3],
				TextWrapped = true,
				AutomaticSize = Enum.AutomaticSize.Y,
				Size = UDim2.fromScale(1, 0),
			})
		end
	end
	return { model = model, anchor = anchorAt(model, base * CFrame.new(0, 5.6, 0)) }
end

-- Só o botão: uma bolinha discreta mostra que ali tem alguma coisa.
function Visuals.botao(model: Model, _point: Interaction.Point, frame: CFrame, _texts: Texts): Visual
	local anchor = anchorAt(model, frame)
	local dot = Instance.new("BillboardGui")
	dot.Name = "Bolinha"
	dot.Size = UDim2.fromOffset(12, 12)
	dot.MaxDistance = 30
	dot.LightInfluence = 0
	dot.Parent = anchor
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0.7, 0.7)
	fill.Position = UDim2.fromScale(0.15, 0.15)
	fill.BackgroundColor3 = Style.Colors.text
	fill.Parent = dot
	Style.corner(fill, UDim.new(1, 0))
	Style.stroke(fill, Style.Colors.outline, 1)
	return { model = model, anchor = anchor }
end

-- Monta o estilo do ponto. Desligado: a placa fica cinza e os outros somem (nil).
function Visuals.build(point: Interaction.Point, frame: CFrame, texts: Texts, parent: Instance): Visual?
	if not point.active and point.style ~= "placa" then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = point.id
	local visual = (Visuals :: any)[point.style](model, point, frame, texts) :: Visual
	model.Parent = parent
	return visual
end

return Visuals
