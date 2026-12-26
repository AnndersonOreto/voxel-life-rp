--!strict
-- Gerador da ilha (VOX-22): desenha o terreno do Roblox a partir da Planta.
--
-- No Studio, no lugar Cidade, SEM dar Play, na barra de comandos:
--   require(game.ServerStorage.Ferramentas.Ilha).gerar()
-- Leva uns minutos; o progresso aparece no Output. Depois salve o lugar (Ctrl+S).
--
-- ATENÇÃO: apaga TODO o terreno do lugar antes de desenhar. Retoques feitos à mão no
-- terreno se perdem; peças (construções, pontos) não são tocadas. Depois que o mapa é
-- marcado como retocado à mão (Ferramentas.Mapa, VOX-115), gerar() recusa, a não ser com
-- gerar({ forcar = true }).
--
-- Opções: gerar({ limpar = false }) desenha por cima sem apagar; gerar({ cores = false })
-- não mexe nas cores dos materiais; gerar({ terracos = false }) faz a montanha com encosta
-- natural, sem degraus (o padrão vem de Planta.TERRACOS).

local Altura = require(script.Altura)
local Mapa = require(script.Parent.Mapa)
local Planta = require(script.Planta)

local Ilha = {}

Ilha.Planta = Planta
Ilha.Altura = Altura

Ilha.VOXEL = 4 -- resolução do terreno do Roblox (studs)
Ilha.PEDACO = 64 -- colunas por lado em cada escrita (64 x 4 = 256 studs)

-- Materiais do terreno e a cor de cada um, nos tons do Minecraft (grama das planícies,
-- pedra, areia). A natureza tem textura; o que é construído (prédios, carros, objetos)
-- é que tem cores lisas (decisão de 21/12, README › Visual).
Ilha.MATERIAIS = {
	grama = { material = Enum.Material.Grass, cor = Color3.fromRGB(121, 192, 90) },
	montanha = { material = Enum.Material.LeafyGrass, cor = Color3.fromRGB(89, 160, 60) },
	pedra = { material = Enum.Material.Rock, cor = Color3.fromRGB(125, 125, 125) },
	areia = { material = Enum.Material.Sand, cor = Color3.fromRGB(219, 207, 163) },
	fundo = { material = Enum.Material.Sandstone, cor = Color3.fromRGB(216, 203, 155) },
	-- barranco de terra vermelha da Favela (a planta da ilha não usa)
	barranco = { material = Enum.Material.Limestone, cor = Color3.fromRGB(156, 96, 68) },
	-- terra batida das trilhas dos parques; na planta da ilha, a beira dos lagos
	trilha = { material = Enum.Material.Mud, cor = Color3.fromRGB(134, 96, 67) },
	-- chão queimado ao lado da Favela (a planta da ilha não usa)
	queimado = { material = Enum.Material.Basalt, cor = Color3.fromRGB(92, 78, 68) },
	-- falhas na grama da montanha, na cor que o Roblox já dá para a terra
	terra = { material = Enum.Material.Ground, cor = nil :: Color3? },
}

Ilha.AGUA = {
	cor = Color3.fromRGB(63, 118, 228), -- azul da água do Minecraft
	transparencia = 0.6,
	reflexo = 0.4,
	ondas = 0.15,
	velocidade = 8,
}

local grade: Altura.Grade? = nil
local terracosDaGrade: boolean? = nil
local bairros: { { Altura.Ponto } }? = nil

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

-- Aplica as cores da natureza e da água no terreno, sem desenhar de novo:
--   require(game.ServerStorage.Ferramentas.Ilha).aplicarCores()
function Ilha.aplicarCores(alvo: Terrain?)
	local terrain: Terrain = alvo or workspace.Terrain
	for _, info in Ilha.MATERIAIS do
		if info.cor then
			terrain:SetMaterialColor(info.material, info.cor)
		end
	end
	terrain.Decoration = true -- tufos de grama: a natureza fica viva
	terrain.WaterColor = Ilha.AGUA.cor
	terrain.WaterTransparency = Ilha.AGUA.transparencia
	terrain.WaterReflectance = Ilha.AGUA.reflexo
	terrain.WaterWaveSize = Ilha.AGUA.ondas
	terrain.WaterWaveSpeed = Ilha.AGUA.velocidade
end

-- Escreve um pedaço do terreno: colunas [ci0, ci0 + n) x [ck0, ck0 + n) de 4 studs. `so`:
-- escreve só as colunas em que ela diz sim (as outras ficam como estão).
local function escreverPedaco(
	terrain: Terrain,
	g: Altura.Grade,
	x0: number,
	z0: number,
	n: number,
	so: ((number, number) -> boolean)?
)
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
	if so then
		local mats2, occ2 = terrain:ReadVoxels(regiao, v)
		for a = 1, n do
			for b = 1, n do
				local x, z = x0 + (a - 0.5) * v, z0 + (b - 0.5) * v
				if so(x, z) then
					-- tira o que estava acima do chão novo
					local alto = 260
					terrain:FillBlock(CFrame.new(x, fundo + alto / 2, z), Vector3.new(v, alto, v), Enum.Material.Air)
				else
					for j = 1, ny do
						materiais[a][j][b], ocupacao[a][j][b] = mats2[a][j][b], occ2[a][j][b]
					end
				end
			end
		end
	end
	terrain:WriteVoxels(regiao, v, materiais, ocupacao)
end

local function escreverRegiao(
	terrain: Terrain,
	g: Altura.Grade,
	area: { number },
	so: (number, number) -> boolean
): number
	local n, feitos = 32, 0
	local lado = n * Ilha.VOXEL
	for x = math.floor(area[1] / lado) * lado, area[2], lado do
		for z = math.floor(area[3] / lado) * lado, area[4], lado do
			escreverPedaco(terrain, g, x, z, n, so)
			feitos += 1
			task.wait()
		end
	end
	return feitos
end

-- (x, z) fica num bairro da planta (Planta.BAIRROS)? `qual`: só o bairro desse número.
function Ilha.noBairro(x: number, z: number, qual: number?): boolean
	bairros = bairros or Altura.bairros(Planta)
	for i, b in bairros :: any do
		if qual and i ~= qual then
			continue
		end
		local _, vale = Altura.ladeira(b, x, z)
		if vale > 0 then
			return true
		end
	end
	return false
end

-- Desenha de novo só o chão dos bairros da planta (Rua das Mansões, Estrada da Montanha), sem
-- tocar no resto da ilha. `qual`: só o bairro desse número. Depois: Ruas.gerar({ so = ... })
-- com o mesmo recorte de Ilha.noBairro e os prédios dali com refazer = true.
function Ilha.gerarBairros(terreno: Terrain?, qual: number?): number
	local terrain = terreno or workspace.Terrain
	if Mapa.retocado(terrain.Parent) then
		error("[Ilha] o mapa foi retocado à mão: faça uma cópia antes (Mapa.exportar)", 0)
	end
	grade, bairros = nil, nil
	local g = Ilha.grade()
	local feitos = 0
	local function so(x: number, z: number): boolean
		return Ilha.noBairro(x, z, qual)
	end
	for i, pontos in Altura.bairros(Planta) do
		if qual and i ~= qual then
			continue
		end
		local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
		for _, p in pontos do
			local r = p[4] + p[5]
			x0, x1 = math.min(x0, p[1] - r), math.max(x1, p[1] + r)
			z0, z1 = math.min(z0, p[2] - r), math.max(z1, p[2] + r)
		end
		feitos += escreverRegiao(terrain, g, { x0, x1, z0, z1 }, so)
	end
	return feitos
end

-- Desenha de novo só o chão em que `so` diz sim, dentro da caixa { x0, x1, z0, z1 }: apaga o
-- rastro de uma rua que mudou de lugar. Depois: Ruas.gerar com o mesmo `so`.
function Ilha.gerarRegiao(so: (number, number) -> boolean, area: { number }, terreno: Terrain?): number
	local terrain = terreno or workspace.Terrain
	if Mapa.retocado(terrain.Parent) then
		error("[Ilha] o mapa foi retocado à mão: faça uma cópia antes (Mapa.exportar)", 0)
	end
	return escreverRegiao(terrain, Ilha.grade(), area, so)
end

export type Opcoes = { limpar: boolean?, cores: boolean?, terrain: Terrain?, terracos: boolean?, forcar: boolean? }

-- Desenha a ilha inteira. Devolve quantos pedaços escreveu.
function Ilha.gerar(opcoes: Opcoes?): number
	local opts = opcoes or {}
	local terrain = opts.terrain or workspace.Terrain
	if Mapa.retocado(terrain.Parent) and not opts.forcar then
		error(
			"[Ilha] o mapa foi retocado à mão (Workspace."
				.. Mapa.ATRIBUTO
				.. "): gerar de novo apaga os retoques. Faça uma cópia antes (Mapa.exportar) e, se tiver certeza, use gerar({ forcar = true }).",
			0
		)
	end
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
		Ilha.aplicarCores(terrain)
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
