--!strict
-- Troca a malha provisória de um carro (que só existe na sessão do Studio) pela malha enviada ao
-- Roblox, e guarda o carro pronto em ReplicatedStorage.Veiculos, de onde o jogo o copia.
--
-- Antes: Import 3D do .glb da pasta "modelos". Depois, no Studio parado:
--   Preparar.carro(workspace.VordPatroller, Malhas.Patroller.montar(CFrame.identity), "Patroller")
--
-- Tamanho e lugar vêm da malha provisória: a escala escolhida ao importar não importa.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Preparar = {}

local PASTA = "Veiculos" -- a mesma de Modules.Vehicles.Rules.ASSETS
local FOLGA = 0.03
-- No glTF a frente é +Z e no Roblox é -Z: o Import 3D guarda cada malha virada de costas.
local VIRADA = CFrame.Angles(0, math.pi, 0)

local function proporcao(v: Vector3): Vector3
	return v / math.max(v.X, v.Y, v.Z)
end

function Preparar.carro(importado: Instance, montado: Model, nome: string): Model
	local moldes: { [string]: MeshPart } = {}
	for _, peca in importado:GetDescendants() do
		if peca:IsA("MeshPart") then
			assert(moldes[peca.Name] == nil, `peça repetida no arquivo importado: {peca.Name}`)
			assert(peca.MeshId ~= "", `a peça {peca.Name} não foi enviada ao Roblox`)
			moldes[peca.Name] = peca
		end
	end
	for _, peca in montado:GetDescendants() do
		if not peca:IsA("MeshPart") then
			continue
		end
		local molde = moldes[peca.Name]
		assert(molde, `falta a peça {peca.Name} no arquivo importado`)
		local torta = (proporcao(molde.MeshSize) - proporcao(peca.Size)).Magnitude
		assert(torta < FOLGA, `a peça {peca.Name} veio girada ou com outra forma ({molde.MeshSize})`)
		local nova = molde:Clone()
		nova:ClearAllChildren()
		nova.TextureID = ""
		nova.Size, nova.CFrame = peca.Size, peca.CFrame * VIRADA
		nova.Color, nova.Material = peca.Color, peca.Material
		nova.Reflectance, nova.Transparency = peca.Reflectance, peca.Transparency
		nova.CastShadow, nova.DoubleSided = peca.CastShadow, peca.DoubleSided
		nova.Anchored, nova.CanCollide, nova.CanQuery, nova.CanTouch = true, false, false, false
		nova.Parent = peca.Parent
		peca:Destroy()
	end
	montado.Name = nome
	montado.PrimaryPart = nil
	montado.WorldPivot = CFrame.identity

	local pasta = ReplicatedStorage:FindFirstChild(PASTA) or Instance.new("Folder")
	pasta.Name = PASTA
	pasta.Parent = ReplicatedStorage
	local antigo = pasta:FindFirstChild(nome)
	if antigo then
		antigo:Destroy()
	end
	montado.Parent = pasta
	return montado
end

return Preparar
