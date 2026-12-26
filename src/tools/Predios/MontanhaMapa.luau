--!strict
-- O que a floresta, a mata da serra e o base jump usam em comum (VOX-26): o chão, as estradas,
-- as trilhas e a conta de onde cabe uma árvore. Tudo em coordenadas do mundo.

local Chales = require(script.Parent.Chales)
local Geometria = require(script.Parent.Parent.Ruas.Geometria)
local Mansoes = require(script.Parent.Mansoes)
local Ruas = require(script.Parent.Parent.Ruas)
local SerraDaIlha = require(script.Parent.Parent.Ilha.Serra)

local Mapa = {}

Mapa.MINAS = "Estrada das Minas"
Mapa.PICO = "Estrada do Pico"

-- Pátios: { meio x, meio z, para onde a frente olha (x, z), meia largura, meio fundo }
Mapa.PATIOS = {
	{ 506.4, -1084.9, 0.453, -0.892, 58, 32 }, -- Minas
	{ 666.4, -1002.8, 0.392, -0.92, 66, 42 }, -- Mineradora
	{ -109.8, -1214.1, -0.026, -1, 62, 35 }, -- Madeireira
	{ 295, -1015, 0, 1, 30, 38 }, -- Base jump
	{ -300, -1362, 0, -1, 74, 24 }, -- Estação Montanha
}

-- Escadarias: os patamares, em ordem (veja MontanhaPecas.escadaria).
Mapa.ESCADAS = {
	-- da estrada da floresta até o topo
	{
		Vector3.new(258, 126.6, -1166),
		Vector3.new(290, 144.6, -1166),
		Vector3.new(290, 144.6, -1158),
		Vector3.new(258, 163.6, -1158),
		Vector3.new(258, 174.3, -1132),
		Vector3.new(290, 193.3, -1132),
		Vector3.new(290, 193.3, -1125),
		Vector3.new(258, 212.5, -1125),
		Vector3.new(258, 212.5, -1105),
	},
	-- do fim da Estrada do Pico até o topo
	{ Vector3.new(343, 197.9, -1044), Vector3.new(314, 212.6, -1044) },
	-- da Estação Montanha até o platô, por cima do corte dos trilhos
	{
		Vector3.new(-200, 16.6, -1334),
		Vector3.new(-232, 34.6, -1334),
		Vector3.new(-264, 52.6, -1334),
		Vector3.new(-264, 52.6, -1319),
	},
	-- do platô até a Madeireira
	{
		Vector3.new(-264, 52.5, -1290),
		Vector3.new(-296, 72.6, -1290),
		Vector3.new(-296, 72.6, -1282),
		Vector3.new(-264, 92.6, -1282),
		Vector3.new(-264, 92.6, -1257),
	},
} :: { { Vector3 } }

-- Caminhos de terra batida que ligam as escadas: listas de { x, z }.
Mapa.CAMINHOS = {
	{ { 258, -1186 }, { 258, -1167 } },
	{ { 258, -1106 }, { 238, -1082 }, { 238, -1048 }, { 262, -1034 }, { 268, -1030 } },
	{ { 315, -1044 }, { 296, -1043 }, { 268, -1034 } },
	{ { -236, -1363 }, { -206, -1362 }, { -202, -1340 } },
	{ { -264, -1320 }, { -264, -1290 } },
	{ { -264, -1258 }, { -232, -1249 }, { -186, -1249 } },
	SerraDaIlha.TRILHA, -- do alto até a Estrada da Montanha, passando pelos lagos
} :: { { { number } } }

-- Terreno acertado para as escadas: { x0, x1, z0, z1, altura, corta?, aterra? }
Mapa.CORTES = {
	{ -272, -204, -1339, -1329, 15.9, true, false },
	{ -204, -194, -1339, -1329, 16, true, true },
	{ -207, -194, -1347, -1339, 16.2, true, true },
	{ -269, -259, -1330, -1316, 51.6, true, false },
	{ -269, -259, -1284, -1252, 91.7, true, false },
} :: { { any } }

Mapa.POUSO = Vector3.new(300, 52.2, -794) -- o platô em frente ao salto

function Mapa.via(nome: string): Ruas.Via
	for _, v in Chales.contexto().vias do
		if v.nome == nome then
			return v
		end
	end
	error(`a via {nome} sumiu do traçado`)
end

function Mapa.vias(): { Ruas.Via }
	return Chales.contexto().vias
end

function Mapa.pertoDaVia(via: Ruas.Via, x: number, z: number, longe: number): boolean
	return Mansoes.perto(via.am, x, z, longe)
end

function Mapa.solo(x: number, z: number): number
	return Chales.solo(x, z)
end

-- O ponto da via em `s`, afastado `longe` do eixo (positivo: à direita de quem vai).
function Mapa.sobre(via: Ruas.Via, s: number, longe: number): Vector3
	local p = Ruas.pontoEm(via.am, via.ys, s)
	local a = Ruas.pontoEm(via.am, via.ys, math.max(s - 3, 0))
	local b = Ruas.pontoEm(via.am, via.ys, math.min(s + 3, via.comprimento))
	local nx, nz = Geometria.normal(b.X - a.X, b.Z - a.Z)
	return p + Vector3.new(nx, 0, nz) * longe
end

local function aoSegmento(x: number, z: number, ax: number, az: number, bx: number, bz: number): number
	local dx, dz = bx - ax, bz - az
	local t = math.clamp(((x - ax) * dx + (z - az) * dz) / math.max(dx * dx + dz * dz, 0.01), 0, 1)
	return math.sqrt((x - ax - dx * t) ^ 2 + (z - az - dz * t) ^ 2)
end

-- Distância até a trilha ou escada mais perto.
function Mapa.daTrilha(x: number, z: number): number
	local menor = math.huge
	for _, nos in Mapa.ESCADAS do
		for i = 1, #nos - 1 do
			menor = math.min(menor, aoSegmento(x, z, nos[i].X, nos[i].Z, nos[i + 1].X, nos[i + 1].Z))
		end
	end
	for _, nos in Mapa.CAMINHOS do
		for i = 1, #nos - 1 do
			menor = math.min(menor, aoSegmento(x, z, nos[i][1], nos[i][2], nos[i + 1][1], nos[i + 1][2]))
		end
	end
	return menor
end

function Mapa.noPatio(x: number, z: number, folga: number): boolean
	for _, p in Mapa.PATIOS do
		local dx, dz = x - p[1], z - p[2]
		local frente = dx * p[3] + dz * p[4]
		local lado = dx * -p[4] + dz * p[3]
		if math.abs(lado) < p[5] + folga and math.abs(frente) < p[6] + folga then
			return true
		end
	end
	return false
end

-- Cabe uma planta de raio `r`? (fora das estradas, dos trilhos, dos pátios e das trilhas)
function Mapa.livre(x: number, z: number, r: number): boolean
	if Mapa.noPatio(x, z, r) or Mapa.daTrilha(x, z) < 4 + r or SerraDaIlha.daAgua(x, z) < 1 + r then
		return false
	end
	local ctx = Chales.contexto()
	for _, v in ctx.vias do
		if Mansoes.perto(v.am, x, z, v.total / 2 + 1.5 + r) then
			return false
		end
	end
	for _, nome in { Mapa.MINAS, Mapa.PICO } do
		local v = Mapa.via(nome)
		local fim = Ruas.pontoEm(v.am, v.ys, v.comprimento)
		if (fim.X - x) ^ 2 + (fim.Z - z) ^ 2 < (30 + r) ^ 2 then
			return false
		end
	end
	return not Mansoes.perto(ctx.trilho, x, z, 15 + r)
end

-- Quanto o chão varia em volta do ponto (barranco = número grande).
function Mapa.desnivel(x: number, z: number, raio: number): number
	local a, b = math.huge, -math.huge
	for _, d in { { 0, 0 }, { raio, 0 }, { -raio, 0 }, { 0, raio }, { 0, -raio } } do
		local h = Mapa.solo(x + d[1], z + d[2])
		a, b = math.min(a, h), math.max(b, h)
	end
	return b - a
end

return Mapa
