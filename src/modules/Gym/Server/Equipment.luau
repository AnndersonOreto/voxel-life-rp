--!strict
-- O desenho dos aparelhos (blocos lisos, como o resto do que é construído na cidade). As peças que se
-- mexem ficam em Models com o nome que Machines.parts usa: quem as mexe é cada cliente.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Machines = require(ReplicatedStorage.Modules.Gym.Machines)
local Rules = require(ReplicatedStorage.Modules.Gym.Rules)
local Style = require(ReplicatedStorage.Shared.Style)

local Equipment = {}

local World = Style.World
local ORANGE = World.laranja
local DARK = World.preto:Lerp(World.cinza, 0.4)
local BLACK = World.preto
local STEEL = World.pedra
local WHITE = World.branco
local WOOD = World.betula:Lerp(World.carvalho, 0.45)
local RUBBER = World.cinza:Lerp(World.pedra, 0.2)

type Props = { material: Enum.Material?, solid: boolean?, round: boolean? }

-- Um bloco pelos intervalos em cada eixo, a partir de `at`.
local function block(
	parent: Instance,
	at: CFrame,
	x: { number },
	y: { number },
	z: { number },
	color: Color3,
	props: Props?
): Part
	local options: Props = props or {}
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = options.solid == true
	part.CanQuery = options.solid == true
	part.CanTouch = false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Material = options.material or Style.Material.built
	part.Color = color
	part.Size = Vector3.new(x[2] - x[1], y[2] - y[1], z[2] - z[1])
	part.CFrame = at * CFrame.new((x[1] + x[2]) / 2, (y[1] + y[2]) / 2, (z[1] + z[2]) / 2)
	if options.round then
		part.Shape = Enum.PartType.Cylinder -- deitado em x
	end
	part.Parent = parent
	return part
end

-- Um cilindro deitado em x, com o meio em (y, z).
local function disc(
	parent: Instance,
	at: CFrame,
	x0: number,
	x1: number,
	y: number,
	z: number,
	d: number,
	color: Color3
)
	local r = d / 2
	return block(parent, at, { x0, x1 }, { y - r, y + r }, { z - r, z + r }, color, { round = true })
end

local SOLID: Props = { solid = true }
local LIGHT: Props = { material = Style.Material.light }

-- A barra com as anilhas, com o meio em `at`.
local function barbell(parent: Instance, at: CFrame, big: number)
	disc(parent, at, -4.1, 4.1, 0, 0, 0.2, WHITE)
	for _, s in { -1, 1 } do
		local function plate(from: number, thick: number, d: number, color: Color3)
			local a, b = s * from, s * (from + thick)
			disc(parent, at, math.min(a, b), math.max(a, b), 0, 0, d, color)
		end
		plate(2.72, 0.14, 0.5, STEEL)
		plate(2.86, 0.38, big, BLACK)
		plate(3.24, 0.3, big * 0.8, ORANGE)
		plate(3.54, 0.18, 0.42, STEEL)
	end
end

local function bench(o: Instance, at: CFrame)
	local b = Machines.BENCH
	block(o, at, { -4.2, 4.2 }, { 0, 0.12 }, { -2.8, 3.2 }, RUBBER, { material = Enum.Material.Rubber })
	block(o, at, { -0.8, 0.8 }, { b.top - 0.4, b.top }, { -0.9, 2.7 }, BLACK, SOLID)
	block(o, at, { -0.55, 0.55 }, { b.top - 0.55, b.top - 0.4 }, { -0.7, 2.5 }, ORANGE)
	for _, z in { -0.4, 2.2 } do
		block(o, at, { -0.2, 0.2 }, { 0.08, b.top - 0.4 }, { z - 0.15, z + 0.15 }, STEEL)
		block(o, at, { -0.9, 0.9 }, { 0.08, 0.24 }, { z - 0.2, z + 0.2 }, DARK)
	end
	for _, s in { -1, 1 } do
		local x = s * 2.3
		local z = b.rackZ
		block(o, at, { x - 0.16, x + 0.16 }, { 0.08, b.rackY + 0.35 }, { z + 0.12, z + 0.44 }, DARK, SOLID)
		block(o, at, { x - 0.16, x + 0.16 }, { b.rackY - 0.34, b.rackY - 0.1 }, { z - 0.3, z + 0.12 }, ORANGE)
		block(o, at, { x - 0.16, x + 0.16 }, { b.rackY - 0.1, b.rackY + 0.12 }, { z - 0.3, z - 0.18 }, ORANGE)
		block(o, at, { x - 0.22, x + 0.22 }, { 0.08, 0.3 }, { z - 1, z + 1.1 }, DARK)
	end
	block(o, at, { -2.14, 2.14 }, { 0.5, 0.75 }, { b.rackZ + 0.16, b.rackZ + 0.4 }, DARK)
end

local function deadlift(o: Instance, at: CFrame)
	local top = Machines.PLATFORM
	block(o, at, { -2.2, 2.2 }, { 0, top }, { -2.6, 2.6 }, WOOD, { solid = true, material = Enum.Material.WoodPlanks })
	for _, s in { -1, 1 } do
		local a, b = s * 2.2, s * 4.7
		local x = { math.min(a, b), math.max(a, b) }
		block(o, at, x, { 0, top }, { -2.6, 2.6 }, RUBBER, { solid = true, material = Enum.Material.Rubber })
		-- as marcas de onde o peso encosta
		block(o, at, { s * 3.27 - 0.6, s * 3.27 + 0.6 }, { top, top + 0.04 }, { -1.3, 0.4 }, DARK)
	end
	for _, z in { -2.6, 2.4 } do
		block(o, at, { -4.7, 4.7 }, { 0, top + 0.03 }, { z, z + 0.2 }, ORANGE)
	end
end

local function treadmill(o: Instance, at: CFrame)
	local deck, belt = Machines.DECK, Machines.BELT
	block(o, at, { -1.8, 1.8 }, { 0, deck - 0.05 }, { -3.2, 3 }, DARK, SOLID)
	block(o, at, { -1.3, 1.3 }, { deck - 0.05, deck }, { belt.front - 0.25, belt.back + 0.2 }, BLACK)
	for _, s in { -1, 1 } do
		block(o, at, { s * 1.55 - 0.22, s * 1.55 + 0.22 }, { deck - 0.05, deck + 0.08 }, { -2.7, 2.9 }, ORANGE)
		block(o, at, { s * 1.62 - 0.14, s * 1.62 + 0.14 }, { deck, 4.4 }, { -2.95, -2.6 }, STEEL, SOLID)
		block(o, at, { s * 1.62 - 0.14, s * 1.62 + 0.14 }, { 3.5, 3.75 }, { -2.6, -0.9 }, STEEL)
	end
	block(o, at, { -1.8, 1.8 }, { deck - 0.05, 1.15 }, { -3.2, -2.75 }, DARK)
	block(o, at, { -1.76, 1.76 }, { 4.1, 5.2 }, { -3, -2.6 }, BLACK)
	block(o, at, { -1.2, 1.2 }, { 4.35, 4.95 }, { -2.6, -2.55 }, World.lima, LIGHT)
	block(o, at, { -1.76, 1.76 }, { 3.95, 4.1 }, { -3, -2.4 }, ORANGE)
end

local function bike(o: Instance, at: CFrame)
	local crank, wheel, grip = Machines.CRANK, Machines.WHEEL, Machines.GRIP
	for _, z in { -2.4, 1.6 } do
		block(o, at, { -1.1, 1.1 }, { 0, 0.3 }, { z - 0.2, z + 0.2 }, BLACK, SOLID)
	end
	block(o, at, { -0.18, 0.18 }, { 0.2, 0.5 }, { -2.4, 1.6 }, DARK, SOLID)
	-- o quadro: do selim ao pedal e do pedal ao guidão
	block(o, at, { -0.16, 0.16 }, { 0.5, 1.95 }, { 0.75, 1.1 }, DARK, SOLID)
	block(o, at, { -0.2, 0.2 }, { crank.y - 0.35, crank.y + 0.35 }, { crank.z - 0.35, 0.8 }, ORANGE)
	block(o, at, { -0.34, 0.34 }, { 1.95, 2.12 }, { 0.3, 1.5 }, BLACK)
	block(o, at, { -0.14, 0.14 }, { 0.5, grip.X + 0.05 }, { -1.5, -1.2 }, DARK, SOLID)
	-- o guidão largo, com as pontas laranja onde ficam as mãos
	disc(o, at, -2, 2, grip.X, grip.Y, 0.2, STEEL)
	for _, s in { -1, 1 } do
		disc(o, at, s * 1.5 - 0.55, s * 1.5 + 0.55, grip.X, grip.Y, 0.27, ORANGE)
	end
	block(o, at, { -0.62, 0.62 }, { grip.X + 0.15, grip.X + 1.05 }, { -1.6, -1.4 }, BLACK)
	block(o, at, { -0.46, 0.46 }, { grip.X + 0.3, grip.X + 0.9 }, { -1.4, -1.36 }, World.lima, LIGHT)
	disc(o, at, -0.42, -0.3, wheel.y, wheel.z, 0.5, STEEL)
	disc(o, at, 0.3, 0.42, wheel.y, wheel.z, 0.5, STEEL)
end

-- As peças que se mexem, cada uma num Model com a origem em `at`.
local MOVING: { [string]: (parent: Instance, at: CFrame, name: string) -> () } = {
	supino = function(o, at)
		barbell(o, at, 1.7)
	end,
	terra = function(o, at)
		barbell(o, at, Machines.PLATE)
	end,
	esteira = function(o, at)
		block(o, at, { -1.3, 1.3 }, { 0, 0.02 }, { -0.07, 0.07 }, STEEL)
	end,
	bicicleta = function(o, at, name)
		local r = Machines.CRANK.radius
		if name == "Pedivela" then
			-- O lado esquerdo começa embaixo.
			for _, s in { -1, 1 } do
				local y = if s == -1 then { -r, 0 } else { 0, r }
				block(o, at, { s * 0.27 - 0.06, s * 0.27 + 0.06 }, y, { -0.09, 0.09 }, STEEL)
			end
			disc(o, at, -0.3, 0.3, 0, 0, 0.3, STEEL)
		elseif name == "Volante" then
			disc(o, at, -0.26, 0.26, 0, 0, 1.9, BLACK)
			for _, turn in { 0, math.pi / 2 } do
				local spoke = at * CFrame.Angles(turn, 0, 0)
				block(o, spoke, { -0.29, 0.29 }, { -0.8, 0.8 }, { -0.1, 0.1 }, ORANGE)
			end
		else
			block(o, at, { -0.34, 0.34 }, { -0.06, 0.06 }, { -0.4, 0.3 }, BLACK)
		end
	end,
}

local STILL = { supino = bench, terra = deadlift, esteira = treadmill, bicicleta = bike }

-- O aparelho inteiro. base: o meio dele, no chão, com a frente em -Z.
function Equipment.build(kind: string, id: string, base: CFrame): Model
	local model = Instance.new("Model")
	model.Name = id
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Aparelho", kind)
	STILL[kind](model, base)
	for name, at in Machines.LIST[kind].parts(nil) do
		local piece = Instance.new("Model")
		piece.Name = name
		MOVING[kind](piece, base * at, name)
		piece.WorldPivot = base * at
		piece.Parent = model
	end
	model.WorldPivot = base
	CollectionService:AddTag(model, Rules.TAG)
	return model
end

return Equipment
