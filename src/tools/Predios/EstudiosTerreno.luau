--!strict
-- Terreno dos Estúdios Voxel (VOX-29): onde fica cada prédio, os caminhos, os morros e a
-- mata, em funções puras de (x, z). As coordenadas são as do mundo (x para leste, z para o
-- sul); y = 0 é a calçada da Rua do Comércio. O gerador grava isto no terreno, e as peças e
-- as árvores usam as mesmas funções para ficar no lugar certo.

local T = {}

-- lote "estudios": meio em (353, 2.5), de frente para o norte (a obra só soma a posição)
T.LOTE = { x = 353, z = 2.5, largura = 234, fundo = 195 }

-- Áreas planas dos prédios e pátios: { x0, x1, z0, z1 }.
T.ESTUDIO1 = { 246, 346, -86, -12 }
T.ESTUDIO2 = { 246, 346, 16, 90 }
T.CASA = { 525, 655, -15.5, 99.5 }
T.ADRO = { 506, 525, 12, 72 } -- pátio na frente da casa
T.ARENA = { 584, 652, 116, 204 }
T.CIDADE = { 278, 382, 126, 174 }
T.PATIO = { 346, 361, -92, 94 } -- serviço, no lado leste dos estúdios
T.VAGAS = { 353, 451, -157, -55 } -- estacionamento da quadra do Fórum
T.PLANOS = { T.ESTUDIO1, T.ESTUDIO2, T.CASA, T.ADRO, T.ARENA, T.CIDADE, T.PATIO, T.VAGAS }

T.AVENIDA = { 236, 2, 362, 2, 12 } -- do portão à praça, com as calçadas
T.LARGO = { x = 384, z = 2, raio = 24 }

-- Caminhos calçados: pontos { x, z } em sequência; `meia` = meia largura.
T.CAMINHOS = {
	{ meia = 4, pontos = { { 396, -18 }, { 406, -40 }, { 436, -49 }, { 492, -52 }, { 512, -26 }, { 515, 14 } } },
	{ meia = 4, pontos = { { 406, -40 }, { 406, -57 } } },
	{ meia = 4, pontos = { { 394, 22 }, { 400, 48 }, { 422, 66 }, { 470, 70 }, { 498, 60 }, { 508, 46 } } },
	{ meia = 4, pontos = { { 382, 24 }, { 374, 60 }, { 372, 100 }, { 362, 128 } } },
	{ meia = 4, pontos = { { 514, 68 }, { 518, 101 }, { 548, 106.5 }, { 592, 108 }, { 618, 117 } } },
	{ meia = 3, pontos = { { 466, 70 }, { 476, 84 } } },
} :: { any }

-- Trilhas de terra na mata.
T.TRILHAS = {
	{ 372, 100, 392, 132, 2.6 },
	{ 392, 132, 388, 178, 2.6 },
	{ 388, 178, 356, 204, 2.6 },
	{ 356, 204, 306, 206, 2.6 },
	{ 306, 206, 290, 172, 2.6 },
	{ 492, -52, 520, -84, 2.6 },
	{ 520, -84, 566, -50, 2.6 },
}

-- O morro do letreiro, no fim da avenida, e os outros: x, z, altura, raios em x e em z.
T.MORRO = { x = 460, z = 2, altura = 17, rx = 38, rz = 48 }
T.MORROS = {
	{ T.MORRO.x, T.MORRO.z, T.MORRO.altura, T.MORRO.rx, T.MORRO.rz },
	{ 494, -96, 7, 26, 24 },
	{ 548, -84, 8, 26, 24 },
	{ 598, -40, 6, 24, 18 },
	{ 430, 92, 4, 22, 14 },
	{ 278, 214, 7, 26, 24 },
	{ 340, 222, 5, 34, 18 },
	{ 382, 206, 4, 18, 20 },
	{ 330, 112, 4, 34, 11 },
	{ 622, 222, 5, 30, 16 },
	{ 566, 108, 3, 12, 8 },
}

-- A piscina da casa (mundo): o buraco tem folga em volta, escondida pelo deque.
T.PISCINA = { 622, 642, 22, 50 }
T.AGUA = -1.2

-- Faixas do campus ({ x0, x1, z0, z1 }) entre as ruas, os fundos dos lotes e a enseada.
T.FAIXAS = { { 236, 354, -95, 100 }, { 354, 452, -55, 100 }, { 262, 404, 100, 236 } }
for x = 452, 650, 14 do
	-- a Avenida do Residencial corre na diagonal: o campus começa atrás das fachadas dela
	local norte = math.max(-98 - 1.151 * (x - 452), -154 + 0.869 * (x + 14 - 495.6))
	local sul = if x < 516 then 84 elseif x < 536 then 104 elseif x < 578 then 116 else 236
	table.insert(T.FAIXAS, { x, math.min(x + 14, 664), norte, sul })
end

local function segmento(x: number, z: number, ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	local t = math.clamp(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
	return math.sqrt((x - ax - dx * t) ^ 2 + (z - az - dz * t) ^ 2)
end

function T.dentro(x: number, z: number): boolean
	for _, f in T.FAIXAS do
		if x >= f[1] and x <= f[2] and z >= f[3] and z <= f[4] then
			return true
		end
	end
	return false
end

-- Distância até uma área { x0, x1, z0, z1 } (negativa dentro dela).
function T.retangulo(x: number, z: number, r: { number }): number
	local dx = math.max(r[1] - x, x - r[2])
	local dz = math.max(r[3] - z, z - r[4])
	if dx > 0 and dz > 0 then
		return math.sqrt(dx * dx + dz * dz)
	end
	return math.max(dx, dz)
end

-- Distância até o calçamento (avenida, largo e caminhos); negativa em cima dele.
function T.calcado(x: number, z: number): number
	local a = T.AVENIDA
	local d = segmento(x, z, a[1], a[2], a[3], a[4]) - a[5]
	d = math.min(d, math.sqrt((x - T.LARGO.x) ^ 2 + (z - T.LARGO.z) ^ 2) - T.LARGO.raio)
	for _, c in T.CAMINHOS do
		local p = c.pontos
		for i = 1, #p - 1 do
			d = math.min(d, segmento(x, z, p[i][1], p[i][2], p[i + 1][1], p[i + 1][2]) - c.meia)
		end
	end
	return d
end

function T.plano(x: number, z: number): number
	local d = math.huge
	for _, r in T.PLANOS do
		d = math.min(d, T.retangulo(x, z, r))
	end
	return d
end

function T.trilha(x: number, z: number): number
	local d = math.huge
	for _, s in T.TRILHAS do
		d = math.min(d, segmento(x, z, s[1], s[2], s[3], s[4]) - s[5])
	end
	return d
end

-- Perto da beira do campus (onde o terreno volta ao nível de fora)?
local function naBeira(x: number, z: number): boolean
	for _, d in { { 6, 0 }, { -6, 0 }, { 0, 6 }, { 0, -6 } } do
		if not T.dentro(x + d[1], z + d[2]) then
			return true
		end
	end
	return false
end

local function mistura(a: number, b: number, t: number): number
	return a + (b - a) * math.clamp(t, 0, 1)
end

-- O chão em (x, z): altura (0 = calçada), material e o nível da água, onde há piscina.
function T.chao(x: number, z: number): (number, Enum.Material, number?)
	if T.retangulo(x, z, T.PISCINA) < 3 then
		return -12, Enum.Material.Concrete, T.AGUA
	end
	local plano, calcado = T.plano(x, z), T.calcado(x, z)
	if plano < 0.5 or calcado < 0 then
		return -1.1, Enum.Material.Concrete, nil
	end
	local h = 0
	for _, m in T.MORROS do
		local d = ((x - m[1]) / m[4]) ^ 2 + ((z - m[2]) / m[5]) ^ 2
		if d < 1 then
			h = math.max(h, m[3] * (1 - d) ^ 1.5)
		end
	end
	local trilha = T.trilha(x, z)
	h = h * math.clamp(math.min(plano, calcado) / 12, 0, 1) * mistura(0.35, 1, trilha / 10) - 0.4
	if naBeira(x, z) then
		h = math.min(h, -1.2)
	end
	h = mistura(-0.25, h, math.min(plano, calcado) / 6)
	return h, if trilha < 0 then Enum.Material.Mud else Enum.Material.LeafyGrass, nil
end

function T.altura(x: number, z: number): number
	local h = T.chao(x, z)
	return h
end

-- Lugar de árvore: na mata, longe do calçamento, dos prédios e da vista do letreiro.
function T.mata(x: number, z: number, folga: number): boolean
	if not T.dentro(x, z) or T.plano(x, z) < folga + 1 or T.calcado(x, z) < folga or T.trilha(x, z) < folga - 1 then
		return false
	end
	-- do largo até as letras, o morro fica só com grama e flores
	if x > 404 and x < T.MORRO.x + 22 and math.abs(z - T.MORRO.z) < 42 then
		return false
	end
	-- entre a rua e os estúdios só palmeiras, para os cartazes aparecerem
	if x < T.ESTUDIO1[1] + 2 and z > -98 and z < 100 then
		return false
	end
	-- mirante da enseada
	return not (x > 462 and x < 500 and z > 74)
end

return T
