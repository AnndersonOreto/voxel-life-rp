--!strict
-- Chão da mata da Rua Norte (VOX-29): o trecho entre a calçada e o trilho, depois da Estação
-- Centro. Morrotes, buracos, uma poça com valeta e a trilha que o povo abriu para cortar
-- caminho, em funções puras de (x, z). O gerador grava isto no terreno; as peças usam a mesma
-- altura para nascer no lugar certo.
--
-- Coordenadas: x ao longo da rua (para +x fica a estação), z = -21 na beira da calçada e +z
-- para o trilho; y = 0 é a calçada.

local T = {}

T.CENTRO = { 569, -507 } -- o meio do lote, no mundo
T.GIRO = -221.009 -- graus

-- Eixo do trilho (o teste confere com Ruas).
T.TRILHO = {
	{ -167.7, 33.3 },
	{ -155.8, 34.7 },
	{ -143.9, 36.0 },
	{ -131.9, 37.1 },
	{ -120.0, 38.3 },
	{ -108.1, 39.7 },
	{ -96.2, 41.3 },
	{ -84.3, 43.1 },
	{ -72.5, 44.9 },
	{ -60.6, 46.7 },
	{ -48.7, 48.4 },
	{ -36.8, 49.8 },
	{ -24.9, 50.9 },
	{ -12.9, 51.6 },
	{ -0.9, 51.7 },
	{ 11.1, 51.6 },
	{ 23.1, 51.1 },
	{ 35.1, 50.4 },
	{ 47.1, 49.5 },
	{ 59.0, 48.4 },
	{ 70.9, 47.1 },
	{ 82.8, 45.6 },
	{ 94.7, 43.9 },
	{ 106.6, 42.0 },
	{ 118.3, 39.7 },
	{ 130.0, 37.0 },
	{ 141.7, 34.1 },
}

T.RUA = { -137, 124, -21, 46 } -- a faixa entre a calçada e o trilho
T.NORTE = { 3, 110, 55, 112 } -- o outro lado do trilho, até o pé da montanha
T.LASTRO = 7.5 -- até esta distância do eixo o chão é da linha do trem: não mexe

T.CHAO = -1.2
T.AGUA = -1.6
T.POCA = { x = -58, z = 11, rx = 14, rz = 9 }
T.VALETA = { -58, -21, -58, 6 } -- traz a água da rua para a poça

-- Trilhas de terra batida: pontos { x, z } em sequência.
T.TRILHAS = {
	{ { -34, -21 }, { -27, -10 }, { -11, -4 }, { 1, 7 }, { 4, 21 }, { 15, 32 }, { 18, 44 } },
	{ { 18, 56 }, { 27, 72 }, { 45, 86 }, { 58, 104 } },
	{ { 1, 7 }, { 12, -3 }, { 25, -6 }, { 48, -5 }, { 78, -5 }, { 98, -12 }, { 104, -21 } },
}

T.CANTO = { 24, 3, 7.5 } -- o canto do sofá: chão pisado { x, z, raio }

-- Morrotes e buracos: x, z, altura, raios em x e em z.
T.RELEVO = {
	{ -124, 6, 2, 11, 11 },
	{ -97, 12, 5, 21, 15 },
	{ -80, -13, -1.4, 9, 6 },
	{ -23, 23, 4.2, 18, 13 },
	{ -5, -15, 1.4, 11, 6 },
	{ 24, 3, -1.5, 11, 7 },
	{ 41, 21, 6, 20, 14 },
	{ 62, -15, 1.3, 12, 6 },
	{ 92, 18, 1.8, 24, 14 },
	{ 26, 92, 3.5, 20, 16 },
	{ 80, 74, 4, 22, 14 },
	{ 92, 100, 5, 18, 12 },
}

local function suave(t: number): number
	local q = math.clamp(t, 0, 1)
	return q * q * (3 - 2 * q)
end

local function segmento(x: number, z: number, ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	local t = math.clamp(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
	return math.sqrt((x - ax - dx * t) ^ 2 + (z - az - dz * t) ^ 2)
end

local function caminho(x: number, z: number, pontos: { { number } }): number
	local d = math.huge
	for i = 1, #pontos - 1 do
		d = math.min(d, segmento(x, z, pontos[i][1], pontos[i][2], pontos[i + 1][1], pontos[i + 1][2]))
	end
	return d
end

function T.doTrilho(x: number, z: number): number
	return caminho(x, z, T.TRILHO)
end

function T.daTrilha(x: number, z: number): number
	local d = math.huge
	for _, pontos in T.TRILHAS do
		d = math.min(d, caminho(x, z, pontos))
	end
	return d
end

-- Distância até a poça, em raios (menor que 1: dentro dela).
function T.daPoca(x: number, z: number): number
	local p = T.POCA
	return math.sqrt(((x - p.x) / p.rx) ^ 2 + ((z - p.z) / p.rz) ^ 2)
end

-- Distância até a mata da Estação Centro, que já tem o relevo dela (negativa lá dentro).
function T.daEstacao(x: number, z: number): number
	local g = math.rad(T.GIRO)
	local mx = T.CENTRO[1] + x * math.cos(g) + z * math.sin(g)
	local mz = T.CENTRO[2] - x * math.sin(g) + z * math.cos(g)
	return math.max(mx - 517, mz + 610.5)
end

-- Altura do chão, ou nil onde a mata não mexe (leito da linha e mata da estação).
function T.altura(x: number, z: number): number?
	local d, estacao = T.doTrilho(x, z), T.daEstacao(x, z)
	if d < T.LASTRO or estacao < 0 then
		return nil
	end
	local h = math.noise(x / 21, z / 21, 5.3) * 2.4 + math.noise(x / 9, z / 9, 1.7) * 0.9
	for _, m in T.RELEVO do
		local r = math.sqrt(((x - m[1]) / m[4]) ^ 2 + ((z - m[2]) / m[5]) ^ 2)
		h += m[3] * suave(1 - r)
	end
	-- a trilha é mais lisa e um pouco funda, de tanto passar gente
	local trilha = suave(1 - (T.daTrilha(x, z) - 1.6) / 4)
	h = h * (1 - 0.35 * trilha) - 0.35 * trilha
	-- nas beiras, volta ao chão de sempre
	local beira
	if z < 50 then
		beira = math.min(z + 21, x - T.RUA[1])
	else
		local n = T.NORTE
		beira = math.min(x - n[1], n[2] - x, n[4] - z)
	end
	beira = math.min(beira, d - T.LASTRO - 0.5, estacao)
	h = T.CHAO + h * suave(beira / 8)
	-- valeta e poça (a beira da poça fica um pouco mais alta que a água)
	local daPoca = T.daPoca(x, z)
	h = math.max(h, T.CHAO + 0.3 - math.max(0, daPoca - 1.5) * 8)
	local v = T.VALETA
	local valeta = suave(1 - (segmento(x, z, v[1], v[2], v[3], v[4]) - 1) / 4)
	h = h + (-2.7 - h) * valeta
	local poca = suave((1.35 - daPoca) / 0.6)
	return h + (-7 - h) * poca
end

-- Altura para apoiar uma peça (na linha do trem, o chão de sempre).
function T.solo(x: number, z: number): number
	return T.altura(x, z) or T.CHAO
end

function T.chao(x: number, z: number): (number?, Enum.Material, number?)
	local h = T.altura(x, z)
	if not h then
		return nil, Enum.Material.Grass
	end
	local poca = T.daPoca(x, z)
	if poca < 1.5 then
		local agua = if h < T.AGUA and poca < 1.4 then T.AGUA else nil
		return h, Enum.Material.Mud, agua
	end
	local v = T.VALETA
	if segmento(x, z, v[1], v[2], v[3], v[4]) < 3 then
		return h, Enum.Material.Mud
	end
	local falha = math.noise(x / 13, z / 13, 8.2)
	local canto = math.sqrt((x - T.CANTO[1]) ^ 2 + (z - T.CANTO[2]) ^ 2)
	if T.daTrilha(x, z) < 2.6 + falha * 1.5 or canto < T.CANTO[3] + falha * 4 then
		return h, Enum.Material.Ground
	elseif h > T.CHAO + 2.6 and math.noise(x / 9, z / 9, 9.1) > 0.12 then
		return h, Enum.Material.Rock
	elseif falha > 0.3 or T.doTrilho(x, z) < 9.5 + falha * 4 then
		return h, Enum.Material.Ground -- falhas na grama
	elseif math.noise(x / 17, z / 17, 1.3) > 0.12 then
		return h, Enum.Material.LeafyGrass
	end
	return h, Enum.Material.Grass
end

return T
