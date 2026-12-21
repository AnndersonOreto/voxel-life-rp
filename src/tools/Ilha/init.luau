--!strict
-- Gerador da ilha (VOX-22): desenha o terreno do Roblox a partir da Planta.
--
-- No Studio, no lugar Cidade, SEM dar Play, na barra de comandos:
--   require(game.ServerStorage.Ferramentas.Ilha).gerar()
-- Leva uns minutos; o progresso aparece no Output. Depois salve o lugar (Ctrl+S).
--
-- ATENÇÃO: apaga TODO o terreno do lugar antes de desenhar. Retoques feitos à mão no
-- terreno se perdem; peças (construções, pontos) não são tocadas.
--
-- Opções: gerar({ limpar = false }) desenha por cima sem apagar; gerar({ cores = false })
-- não mexe nas cores nem nos materiais lisos (Ilha.materiaisLisos); gerar({ terracos = false }) faz a montanha com encosta
-- natural, sem degraus (o padrão vem de Planta.TERRACOS).

local Altura = require(script.Altura)
local Planta = require(script.Planta)

local Ilha = {}

Ilha.Planta = Planta
Ilha.Altura = Altura

Ilha.VOXEL = 4 -- resolução do terreno do Roblox (studs)
Ilha.PEDACO = 64 -- colunas por lado em cada escrita (64 x 4 = 256 studs)

-- Materiais do terreno e as cores lisas de cada um (estilo low poly, cores vivas).
Ilha.MATERIAIS = {
	grama = { material = Enum.Material.Grass, cor = Color3.fromRGB(106, 190, 70) },
	montanha = { material = Enum.Material.LeafyGrass, cor = Color3.fromRGB(78, 150, 60) },
	pedra = { material = Enum.Material.Rock, cor = Color3.fromRGB(140, 140, 150) },
	areia = { material = Enum.Material.Sand, cor = Color3.fromRGB(240, 215, 140) },
	fundo = { material = Enum.Material.Sandstone, cor = Color3.fromRGB(200, 180, 120) },
}

Ilha.AGUA = {
	cor = Color3.fromRGB(40, 150, 200),
	transparencia = 0.6,
	reflexo = 0.4,
	ondas = 0.15,
	velocidade = 8,
}

local grade: Altura.Grade? = nil
local terracosDaGrade: boolean? = nil

-- A grade calculada (guardada para não calcular de novo). terracos: sobrepõe
-- Planta.TERRACOS (false = encosta natural).
function Ilha.grade(terracos: boolean?): Altura.Grade
	if grade == nil or terracos ~= terracosDaGrade then
		grade = Altura.grade(Planta, 8, { terracos = terracos })
		terracosDaGrade = terracos
	end
	return grade :: Altura.Grade
end

-- px do esboço → posição no chão (Vector3), para colocar coisas no lugar certo.
function Ilha.posicao(px: number, py: number): Vector3
	local x, z = Altura.mundo(Planta, px, py)
	return Vector3.new(x, Altura.em(Ilha.grade(), x, z), z)
end

-- Materiais lisos (VOX-23): troca a textura dos materiais do terreno por cor chapada,
-- com uma MaterialVariant sem imagem em MaterialService. Vale no lugar todo (também
-- em peças com esses materiais). Para voltar às texturas: Ilha.materiaisLisos(false).
function Ilha.materiaisLisos(ligar: boolean?, materialService: any?)
	local service = materialService or game:GetService("MaterialService")
	for _, info in Ilha.MATERIAIS do
		local material = info.material
		local nome = "Liso" .. material.Name
		if ligar == false then
			if service:GetBaseMaterialOverride(material) == nome then
				service:SetBaseMaterialOverride(material, "")
			end
			local antiga = service:FindFirstChild(nome)
			if antiga then
				antiga:Destroy()
			end
		else
			local variante = service:FindFirstChild(nome) or Instance.new("MaterialVariant")
			variante.Name = nome
			variante.BaseMaterial = material
			variante.Parent = service
			service:SetBaseMaterialOverride(material, nome)
		end
	end
end

local function aplicarCores(terrain: Terrain)
	for _, info in Ilha.MATERIAIS do
		terrain:SetMaterialColor(info.material, info.cor)
	end
	terrain.Decoration = false -- sem tufos de grama: cores lisas
	terrain.WaterColor = Ilha.AGUA.cor
	terrain.WaterTransparency = Ilha.AGUA.transparencia
	terrain.WaterReflectance = Ilha.AGUA.reflexo
	terrain.WaterWaveSize = Ilha.AGUA.ondas
	terrain.WaterWaveSpeed = Ilha.AGUA.velocidade
end

-- Escreve um pedaço do terreno: colunas [ci0, ci0 + n) x [ck0, ck0 + n) de 4 studs.
local function escreverPedaco(terrain: Terrain, g: Altura.Grade, x0: number, z0: number, n: number)
	local v = Ilha.VOXEL
	local fundo = math.floor(Planta.ALTURA.fundo / v) * v - v
	local alturas = table.create(n * n, 0)
	local niveis = table.create(n * n, Altura.SEM_AGUA)
	local mats = table.create(n * n, Enum.Material.Air)
	local topo = 0
	for a = 1, n do
		for b = 1, n do
			local x = x0 + (a - 0.5) * v
			local z = z0 + (b - 0.5) * v
			local h = Altura.em(g, x, z)
			local nivel = Altura.aguaEm(g, x, z)
			alturas[a + (b - 1) * n] = h
			niveis[a + (b - 1) * n] = nivel or Altura.SEM_AGUA
			mats[a + (b - 1) * n] = Ilha.MATERIAIS[Altura.materialEm(g, x, z)].material
			topo = math.max(topo, h, nivel or 0)
		end
	end
	local ny = math.ceil((topo - fundo) / v) + 1
	local materiais, ocupacao = {}, {}
	for a = 1, n do
		local mA, oA = table.create(ny), table.create(ny)
		materiais[a], ocupacao[a] = mA, oA
		for j = 1, ny do
			mA[j], oA[j] = table.create(n, Enum.Material.Air), table.create(n, 0)
		end
		for b = 1, n do
			local h = alturas[a + (b - 1) * n]
			local nivel = niveis[a + (b - 1) * n]
			local mat = mats[a + (b - 1) * n]
			for j = 1, ny do
				local base = fundo + (j - 1) * v
				if base + v <= h then
					mA[j][b], oA[j][b] = mat, 1
				elseif base < h and ((h - base) / v >= 0.5 or nivel < base + v) then
					mA[j][b], oA[j][b] = mat, math.max((h - base) / v, 0.05)
				elseif base < h then
					-- Chão ocupando pouco do voxel, debaixo d'água: o voxel fica de água (senão
					-- um fiapo de areia tomaria o lugar da água).
					mA[j][b], oA[j][b] = Enum.Material.Water, 1
				elseif base < nivel then
					mA[j][b], oA[j][b] = Enum.Material.Water, math.clamp((nivel - base) / v, 0.05, 1)
				end
			end
		end
	end
	local regiao = Region3.new(Vector3.new(x0, fundo, z0), Vector3.new(x0 + n * v, fundo + ny * v, z0 + n * v))
	terrain:WriteVoxels(regiao, v, materiais, ocupacao)
end

export type Opcoes = { limpar: boolean?, cores: boolean?, terrain: Terrain?, terracos: boolean? }

-- Desenha a ilha inteira. Devolve quantos pedaços escreveu.
function Ilha.gerar(opcoes: Opcoes?): number
	local opts = opcoes or {}
	local terrain = opts.terrain or workspace.Terrain
	local inicio = os.clock()
	grade = nil
	local g = Ilha.grade(opts.terracos)
	print(
		string.format(
			"[Ilha] grade %d x %d células de %d studs (%.0f x %.0f studs), topo em %.0f; calculado em %.1fs",
			g.nx,
			g.nz,
			g.celula,
			g.nx * g.celula,
			g.nz * g.celula,
			g.maxima,
			os.clock() - inicio
		)
	)
	if opts.limpar ~= false then
		terrain:Clear()
	end
	if opts.cores ~= false then
		aplicarCores(terrain)
		Ilha.materiaisLisos(true)
	end
	local lado = Ilha.PEDACO * Ilha.VOXEL
	local x0 = math.floor(g.x0 / lado) * lado
	local z0 = math.floor(g.z0 / lado) * lado
	local x1, z1 = g.x0 + g.nx * g.celula, g.z0 + g.nz * g.celula
	local pedacos, total = 0, math.ceil((x1 - x0) / lado) * math.ceil((z1 - z0) / lado)
	for z = z0, z1 - 1, lado do
		for x = x0, x1 - 1, lado do
			escreverPedaco(terrain, g, x, z, Ilha.PEDACO)
			pedacos += 1
			if pedacos % 25 == 0 then
				print(string.format("[Ilha] %d de %d pedaços (%.0fs)", pedacos, total, os.clock() - inicio))
			end
			task.wait()
		end
	end
	print(string.format("[Ilha] pronto: %d pedaços em %.0fs. Salve o lugar.", pedacos, os.clock() - inicio))
	return pedacos
end

return Ilha
