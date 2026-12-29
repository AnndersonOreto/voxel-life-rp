--!strict
-- O lado de fora da Academia (VOX-29): calçada da Rua do Comércio e um jardim com bancos, caminhos e
-- uma fonte, até a Rua do Sul.
--
-- Por dentro, usa as coordenadas da quadra (as do lote "mercado", como em MercadoPatio): x
-- positivo = Rua do Comércio, z positivo = sul. O prédio da Academia fica em x de 30 a 84 e z
-- de 67 a 131.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local A = require(script.Parent.AcademiaMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Quadra = require(script.Parent.MercadoPatio)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local GRAMA = Enum.Material.Grass

local Praca = {}

local em = P.em
local LARANJA, GRAFITE = A.LARANJA, A.GRAFITE
local PISO_CLARO = World.arenito:Lerp(World.cinzaClaro, 0.5)

local MEIO_X, MEIO_Z = 59, 99 -- meio do lote da Academia nas coordenadas da quadra
local NORTE, PASSEIO, SUL = 131, 137.6, 199 -- passeio ao longo do prédio e fim da praça
local ALTO = 0.48 -- topo da pista e dos pisos, rente à grama

-- partes fora do lote (perdem a grama do terreno), em coordenadas do lote: x da obra = z da
-- quadra - 99; z da obra = 59 - x da quadra.
Praca.ALEM = { { -33, 33, -36, 31 }, { 31, 101, -16, 109 }, { 31, 74, -38, -16 }, { 31, 62, -48, -38 } }

-- Beira da calçada da Rua do Comércio, que faz curva; no sul, a divisa em diagonal.
local CURVA = {
	{ 67, 93 },
	{ 121, 93 },
	{ 131, 94 },
	{ 141, 95.5 },
	{ 151, 98 },
	{ 161, 102 },
	{ 171, 107.5 },
	{ 181, 115 },
}
local function leste(z: number): number
	local x = CURVA[#CURVA][2]
	for i = 1, #CURVA - 1 do
		local a, b = CURVA[i], CURVA[i + 1]
		if z <= b[1] then
			x = a[2] + (b[2] - a[2]) * math.clamp((z - a[1]) / (b[1] - a[1]), 0, 1)
			break
		end
	end
	return math.min(x, 95 - (z - 175) * 0.808)
end

local function chao(o: Kit.Obra)
	local cor = World.cinzaClaro
	-- em volta do prédio
	o:laje("Chao", 29, 93, 67, NORTE, -1, -0.04, cor, { { 30.5, 83.5, 67.5, 130.5 } }, Mat.sidewalk)
	o:caixa("Piso", 83.5, 92.6, -0.9, 0.06, 67.4, NORTE, cor, Mat.plaza)
	-- passeio e gramado, em faixas que seguem as duas ruas
	local z = NORTE
	while z < SUL - 0.01 do
		local fim = if z < PASSEIO then PASSEIO else math.min(z + (if z > 158 then 1 else 3), SUL)
		local x0 = math.max(Quadra.oeste(z), Quadra.oeste(fim))
		local x1 = math.min(leste(z), leste(fim))
		if z < PASSEIO then
			o:caixa("Piso", x0 - 0.4, x1 + 0.4, -0.9, 0.08, z, fim, PISO_CLARO, Mat.plaza)
		else
			o:caixa("Meio-fio", x0 + 0.1, x1 - 0.1, -0.6, 0.3, z, fim, World.cinzaClaro)
			o:enfeite("Gramado", x0 + 0.5, x1 - 0.5, 0, 0.42, z, fim, World.lima, GRAMA)
		end
		z = fim
	end
end

-- Trecho reto de mureta grafite com cerca-viva, em qualquer ângulo.
local function cerca(o: Kit.Obra, ax: number, az: number, bx: number, bz: number)
	local a, b = Vector3.new(ax, 0, az), Vector3.new(bx, 0, bz)
	local m = (b - a).Magnitude / 2
	local c = o:em(CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0))
	c:caixa("Mureta", -m, m, -0.6, 1.1, -0.7, 0.7, GRAFITE)
	local n = math.max(1, math.floor(m / 3 + 0.5))
	for i = 1, n do
		local x0, x1 = -m + (i - 1) * m * 2 / n, -m + i * m * 2 / n
		local h = 2.8 + i * 5 % 3 * 0.18
		c:caixa("CercaViva", x0 + 0.08, x1 - 0.08, 1.1, h, -0.6, 0.6, M.VERDES[i % 3 + 1], GRAMA)
	end
end

local function cercas(o: Kit.Obra)
	local function oeste(z: number): number
		return Quadra.oeste(z) + 1.6
	end
	local function este(z: number): number
		return leste(z) - 1.6
	end
	local fim = SUL - 1.2
	for _, t in { { 139, 157 }, { 157, 178 }, { 178, fim } } do
		cerca(o, oeste(t[1]), t[1], oeste(t[2]), t[2])
	end
	cerca(o, oeste(fim), fim, este(fim), fim)
	cerca(o, este(fim), fim, este(170), 170)
	cerca(o, este(170), 170, este(155), 155)
	cerca(o, este(155), 155, este(139), 139)
	-- pilares com luz nos dois portões do passeio
	local g = o:grupo("LuzDosPortoes")
	for _, p in { { oeste(138.4), 138.4 }, { este(138.4), 138.4 }, { este(132.4) - 1, 132.4 } } do
		o:caixa("Pilar", p[1] - 0.9, p[1] + 0.9, -0.6, 5, p[2] - 0.9, p[2] + 0.9, GRAFITE)
		o:enfeite("Pilar", p[1] - 1, p[1] + 1, 4, 4.5, p[2] - 1, p[2] + 1, LARANJA)
		PatioPecas.luz(
			g:enfeite("Lampada", p[1] - 0.6, p[1] + 0.6, 5, 6.2, p[2] - 0.6, p[2] + 0.6, World.betula),
			16,
			0.5
		)
	end
	PatioPecas.noite(g)
end

-- Jardim: um largo redondo com a fonte e três caminhos até o passeio, com canteiros e bancos.
local LARGO = { x = 20, z = 167, raio = 15 }

local function jardim(o: Kit.Obra)
	local cx, cz, r = LARGO.x, LARGO.z, LARGO.raio
	local function caminho(x0: number, x1: number, z0: number, z1: number)
		o:caixa("Piso", x0, x1, -0.4, ALTO, z0, z1, PISO_CLARO, Mat.plaza)
	end
	o:coluna("Largo", cx, cz, -0.4, ALTO + 0.02, r * 2, PISO_CLARO)
	o:coluna("Largo", cx, cz, -0.4, ALTO + 0.04, 13, World.cinzaClaro)
	Moveis.fonte(em(o, cx, ALTO, cz), 9)
	caminho(cx - 3, cx + 3, PASSEIO, cz - r + 1)
	caminho(cx + r - 1, 71, cz - 3, cz + 3)
	caminho(65, 71, PASSEIO, cz - 3)
	caminho(-24, cx - r + 1, cz - 3, cz + 3)
	caminho(-24, -18, PASSEIO, cz - 3)
	-- bancos em volta da fonte, virados para ela, e ao longo dos caminhos
	for _, g in { 45, 135, 225, 315 } do
		local b = o:em(CFrame.new(cx, ALTO, cz) * CFrame.Angles(0, math.rad(g), 0) * CFrame.new(0, 0, 11.4))
		Moveis.bancoDePraca(b)
	end
	for _, x in { -8, 46, 56 } do
		Moveis.bancoDePraca(em(o, x, 0.3, cz + 4.8, 0))
	end
	-- canteiros de flores
	local flores = { LARANJA, World.amarelo, World.branco }
	for _, c in { { 10, 146, 8, 5 }, { 30, 146, 8, 5 }, { -8, 159, 12, 4 }, { 51, 159, 14, 4 }, { 80, 158, 6, 12 } } do
		Moveis.canteiro(em(o, c[1], 0.4, c[2]), c[3], c[4], flores)
	end
	-- árvores dos dois lados dos caminhos
	for i, p in { { 0, 148 }, { 40, 148 }, { -10, 182 }, { 6, 188 }, { 34, 188 }, { 78, 146 } } do
		Moveis.arvore(em(o, p[1], 0.3, p[2], i * 47), 14 + i % 3 * 1.6, 7.4 + i % 2)
	end
	for _, p in { { 8, 154 }, { 32, 154 }, { 63, 172 }, { -16, 172 } } do
		Moveis.poste(em(o, p[1], 0.3, p[2]), 11)
	end
end

local function verdes(o: Kit.Obra)
	-- frente do prédio, na Rua do Comércio
	for _, r in { { 70, 90 }, { 108, 128 } } do
		o:caixa("Floreira", 84.6, 86.8, 0, 1.2, r[1], r[2], GRAFITE)
		local n = math.floor((r[2] - r[1]) / 2.5)
		for i = 0, n - 1 do
			local z = r[1] + 0.3 + i * (r[2] - r[1] - 0.6) / n
			local h = 1.9 + i * 3 % 4 * 0.26
			o:enfeite("Folhagem", 84.9, 86.5, 1.2, h, z, z + 2.2, M.VERDES[i % 3 + 1], GRAMA)
		end
	end
	Moveis.bancoDePraca(em(o, 90.4, 0.06, 80, -90))
	Moveis.bancoDePraca(em(o, 90.4, 0.06, 118, -90))
	for _, z in { 90, 108 } do
		Moveis.poste(em(o, 91, 0.06, z), 10)
	end
	-- passeio: árvores em jardineiras, postes e o totem da praça
	for _, x in { -24, 4, 42, 78 } do
		M.jardineira(em(o, x, 0.08, 135.4), 3.4, 11, 5.6)
	end
	for _, x in { -32, -10, 18, 49, 70, 88 } do
		Moveis.poste(em(o, x, 0.08, 132.4), 11)
	end
	local t = em(o, 86.6, 0.3, 139.4, 180)
	for _, g in { 0, 180 } do
		local l = em(t, 0, 0, 0, g)
		l:caixa("Totem", -3.6, 3.6, 0, 8.4, -0.3, 0, GRAFITE)
		A.halter(em(l, 0, 6.4, -0.3), 5.4, 2.2, LARANJA, World.quartzo)
		l:letreiro("JARDIM", 0, 3.6, -0.3, 6.4, 1.3, LARANJA, World.preto)
	end
	-- árvores altas na divisa do sul e nas duas ruas
	local fila = {
		{ -36, 145 },
		{ -42, 170 },
		{ -24, 195 },
		{ 10, 195.4 },
		{ 44, 193 },
		{ 66, 180 },
		{ 95, 163 },
		{ 52, 146 },
	}
	for i, p in fila do
		Moveis.arvore(em(o, p[1], 0.3, p[2], i * 29), 16 + i % 3 * 1.8, 8 + i % 2 * 1.2)
	end
	for _, p in { { 56.6, 166 }, { -38, 158 }, { 48, 187 } } do
		Moveis.poste(em(o, p[1], 0.3, p[2]), 11)
	end
end

-- `lote`: a obra no meio do lote da Academia.
function Praca.construir(lote: Kit.Obra)
	local o = lote:em(CFrame.Angles(0, math.pi / 2, 0) * CFrame.new(-MEIO_X, 0, -MEIO_Z))
	chao(o:grupo("Chao"))
	cercas(o:grupo("Cercas"))
	jardim(o:grupo("Jardim"))
	verdes(o:grupo("Verdes"))
end

return Praca
