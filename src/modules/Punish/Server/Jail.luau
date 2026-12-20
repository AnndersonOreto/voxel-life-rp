--!strict
-- A prisão federal: onde fica a cela e como manter o preso dentro dela.
--
-- Enquanto o mapa não tem a delegacia, o módulo monta uma cela provisória bem acima do
-- mapa. Quando o mapa tiver a cela, marque uma peça (o chão da cela) com a tag
-- "VoxelJailCell": o preso nasce em cima dela, e o tamanho dela diz onde é "dentro".

local CollectionService = game:GetService("CollectionService")

local Jail = {}

Jail.TAG = "VoxelJailCell"
Jail.ATTRIBUTE = "VoxelJailLeft"

local PROVISIONAL_CENTER = Vector3.new(0, 1500, 0)
local PROVISIONAL_SIZE = Vector3.new(28, 14, 28)
local WALL = 2

local provisional: Model? = nil

local function part(name: string, size: Vector3, position: Vector3, parent: Instance): Part
	local piece = Instance.new("Part")
	piece.Name = name
	piece.Anchored = true
	piece.Size = size
	piece.Position = position
	piece.Material = Enum.Material.Concrete
	piece.Color = Color3.fromRGB(120, 124, 130)
	piece.TopSurface = Enum.SurfaceType.Smooth
	piece.BottomSurface = Enum.SurfaceType.Smooth
	piece.Parent = parent
	return piece
end

-- Monta a cela provisória (chão, teto e quatro paredes) uma vez.
local function buildProvisional(): Model
	if provisional and provisional.Parent then
		return provisional
	end
	local model = Instance.new("Model")
	model.Name = "PrisaoFederalProvisoria"
	-- Sempre presente no cliente: o preso não cai antes de a cela carregar.
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local c, s = PROVISIONAL_CENTER, PROVISIONAL_SIZE
	local floor = part("Floor", Vector3.new(s.X, WALL, s.Z), c - Vector3.new(0, s.Y / 2, 0), model)
	part("Ceiling", Vector3.new(s.X, WALL, s.Z), c + Vector3.new(0, s.Y / 2, 0), model)
	part("WallN", Vector3.new(s.X, s.Y, WALL), c + Vector3.new(0, 0, s.Z / 2), model)
	part("WallS", Vector3.new(s.X, s.Y, WALL), c - Vector3.new(0, 0, s.Z / 2), model)
	part("WallE", Vector3.new(WALL, s.Y, s.Z), c + Vector3.new(s.X / 2, 0, 0), model)
	part("WallW", Vector3.new(WALL, s.Y, s.Z), c - Vector3.new(s.X / 2, 0, 0), model)
	local light = Instance.new("PointLight")
	light.Range = 30
	light.Brightness = 1.5
	light.Parent = floor
	model.PrimaryPart = floor
	model.Parent = workspace
	provisional = model
	return model
end

-- O chão da cela: a peça do mapa com a tag ou a cela provisória.
function Jail.floor(): BasePart
	for _, tagged in CollectionService:GetTagged(Jail.TAG) do
		if tagged:IsA("BasePart") and tagged:IsDescendantOf(workspace) then
			return tagged
		end
	end
	return buildProvisional().PrimaryPart :: BasePart
end

-- A posição está dentro da cela? (caixa acima do chão, com folga de 2 studs)
function Jail.inside(floor: BasePart, position: Vector3): boolean
	local height = if provisional and floor == provisional.PrimaryPart then PROVISIONAL_SIZE.Y else 14
	local localPos = floor.CFrame:PointToObjectSpace(position)
	local half = floor.Size / 2
	return math.abs(localPos.X) <= half.X + 2
		and math.abs(localPos.Z) <= half.Z + 2
		and localPos.Y >= -2
		and localPos.Y <= height + 2
end

-- Põe o personagem dentro da cela. guard.allowTeleport avisa o anti-trapaça.
function Jail.place(player: Player, guard: any)
	local character = player.Character
	if character == nil then
		return
	end
	local floor = Jail.floor()
	if guard then
		guard.allowTeleport(player)
	end
	character:PivotTo(floor.CFrame + Vector3.new(0, floor.Size.Y / 2 + 3, 0))
end

-- Mantém o preso dentro. Devolve se o tempo deve correr (ele está jogando, com personagem).
function Jail.hold(player: Player, guard: any): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root == nil or not root:IsA("BasePart") or humanoid == nil or humanoid.Health <= 0 then
		return false
	end
	if not Jail.inside(Jail.floor(), root.Position) then
		Jail.place(player, guard)
	end
	return true
end

-- Solta: o personagem nasce de novo no ponto de nascimento normal.
function Jail.release(player: Player)
	player:SetAttribute(Jail.ATTRIBUTE, nil)
	if player.Parent then
		task.spawn(function()
			pcall(player.LoadCharacter, player)
		end)
	end
end

return Jail
