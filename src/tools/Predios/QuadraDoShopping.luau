--!strict
-- Os fundos da quadra do Shopping e do Fórum (VOX-29): o estacionamento, a entrada de carros
-- pela Avenida Central, a Central de Táxi e os jardins.
--
-- As coordenadas deste arquivo são as do mundo (x para leste, z para o sul), contadas da
-- posição do lote no traçado: a quadra é torta e encosta em ruas de ângulos diferentes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Central = require(script.Parent.CentralDeTaxi)
local Estacionamento = require(script.Parent.Estacionamento)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local PracaPecas = require(script.Parent.PracaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local GRAMA = Enum.Material.Grass

local Quadra = {}

-- lote "quadra-do-shopping": meio em (401, -49), de frente para a Rua Leste (oeste)
Quadra.LOTE = CFrame.new(401, 0, -49) * CFrame.Angles(0, math.pi / 2, 0)
Quadra.LARGURA, Quadra.FUNDO = 216, 94
-- beira da Avenida Central: o meio das fachadas antigas, com x correndo pela avenida
Quadra.AVENIDA = CFrame.new(495.6, 0, -244.05) * CFrame.Angles(0, -math.rad(41.009), 0)

local em = P.em
local asfalto, linha, gramado = PatioPecas.asfalto, PatioPecas.linha, PatioPecas.gramado

-- faixas ({ x0, x1, z0, z1 } do lote) que perdem a grama do terreno, entre a avenida e o fundo
Quadra.ALEM = {}
for x = 428, 540, 14 do
	local z0 = math.max(-292, -288 + (x - 452) * 0.87)
	local z1 = math.min(-97, -203.4 + (542.4 - x - 14) * 1.15)
	if z1 > z0 + 4 then
		table.insert(Quadra.ALEM, { -z1 - 49, -z0 - 49, x - 401, x + 14 - 401 })
	end
end

Quadra.FILEIRAS = { { x = 370, graus = -90 }, { x = 404, graus = 90 }, { x = 425, graus = -90 } }
local PISTAS = { { 379, 395 }, { 434, 448 } }
local NORTE, SUL = -139, 41 -- começo e fim das fileiras
local TRAVESSIA = { -29, -9 } -- passagem até a porta dos fundos do Shopping

local function base(o: Kit.Obra)
	local function p(x: number, z: number): Vector3
		return o.cf:PointToWorldSpace(Vector3.new(x, -0.03, z))
	end
	local function tri(a: Vector3, b: Vector3, c: Vector3)
		Pecas.triangulo(o.pai, "Gramado", a, b, c, 1.4, World.lima, GRAMA)
	end
	tri(p(427.2, -293), p(451.8, -288.1), p(426.3, -157.5))
	tri(p(451.8, -288.1), p(545.3, -206.8), p(426.3, -157.5))
	tri(p(545.3, -206.8), p(450.5, -97.7), p(426.3, -157.5))
	tri(p(353.4, -157.5), p(426.3, -157.5), p(450.5, -97.7))
	tri(p(353.4, -157.5), p(450.5, -97.7), p(353.4, -97.7))
	o:caixa("Gramado", 353.4, 450.5, -1.43, -0.03, -97.7, 59, World.lima, GRAMA)
end

local function estacionamento(o: Kit.Obra)
	local g = o:grupo("Estacionamento")
	-- calçada ao longo dos prédios
	g:caixa("Calcada", 353.4, 361, -1, 0.06, -156, 57, World.cinzaClaro, Mat.sidewalk)
	asfalto(g, 361, 448, -154, SUL + 14)
	for _, f in Quadra.FILEIRAS do
		local n = 0
		for z = NORTE, SUL, 10 do
			local travessa = z + 10 > TRAVESSIA[1] and z < TRAVESSIA[2]
			local ilha = n % 7 == 6
			n += 1
			if not travessa or z <= TRAVESSIA[1] then
				linha(g, f.x - 9, f.x + 9, z - 0.2, z + 0.2)
			end
			if z >= SUL or travessa then
				continue
			end
			if ilha then
				gramado(g, f.x - 8.6, f.x + 8.6, z + 0.8, z + 9.2)
				Moveis.arvore(em(g, f.x - 3, 0.3, z + 5, z), 13, 7)
				PracaPecas.hortensia(em(g, f.x + 4, 0.4, z + 5), n)
			else
				Estacionamento.vaga(em(g, f.x, 0, z + 5, f.graus), 0, 0, 1)
			end
		end
	end
	-- canteiro entre as duas fileiras do meio
	for _, z in { { NORTE, TRAVESSIA[1] }, { TRAVESSIA[2], SUL } } do
		gramado(g, 413.2, 415.8, z[1], z[2])
		for i = 0, math.floor((z[2] - z[1]) / 24) - 1 do
			Moveis.poste(em(g, 414.5, 0.3, z[1] + 12 + i * 24), 11)
		end
	end
	-- setas no chão e faixa de pedestres até o Shopping
	for _, p in PISTAS do
		local meio = (p[1] + p[2]) / 2
		for z = -130, 40, 14 do
			if z < TRAVESSIA[1] - 6 or z > TRAVESSIA[2] + 2 then
				linha(g, meio - 0.2, meio + 0.2, z, z + 5, World.amarelo)
			end
		end
		for k = 0, math.floor((p[2] - p[1]) / 2.4) - 1 do
			linha(g, p[1] + 0.8 + k * 2.4, p[1] + 2 + k * 2.4, -23, -15)
		end
	end
	for _, x in { { 361, 379 }, { 395, 434 } } do
		g:caixa("Calcada", x[1], x[2], -1, 0.1, -23.4, -14.6, World.arenito:Lerp(World.cinzaClaro, 0.5), Mat.plaza)
	end
	-- jardim ao lado da passagem do Fórum e cerca-viva em volta
	for _, c in { { 448.6, 450.4, -92, 58.6 }, { 361, 450.4, 56.6, 58.6 }, { 361, 425, -157.3, -155.3 } } do
		PatioPecas.cerca(g, c[1], c[2], c[3], c[4])
	end
	-- totem para retirar veículos e bancos, na saída do Shopping
	PracaPecas.totem(em(g, 356, 0.06, 6, -90))
	for _, z in { -36, -2 } do
		Moveis.bancoDePraca(em(g, 355.4, 0.06, z, -90))
		M.jardineira(em(g, 358, 0.06, z - 5), 3, 9, 4)
	end
end

-- Entrada da avenida (obra da avenida: x corre por ela, z entra na quadra).
local function entrada(o: Kit.Obra)
	local g = o:grupo("Entrada")
	asfalto(g, 42, 58, -0.5, 136)
	PatioPecas.entrada(em(g, 50, 0.01, -0.5), 8, 14.6)
	for z = 4, 124, 9 do
		linha(g, 49.8, 50.2, z, z + 5, World.amarelo)
	end
	-- calçada ao lado da pista
	g:caixa("Calcada", 36, 41.6, -1, 0.09, 72, 112, World.cinzaClaro, Mat.sidewalk)
	g:caixa("Meio-fio", 41.4, 42, -1, 0.4, 72, 124, World.cinzaClaro)
	PatioPecas.cerca(g, 59.4, 61.4, 2, 128)
	for _, z in { 10, 82, 108 } do
		Moveis.poste(em(g, 38.8, 0.05, z), 11)
	end
	-- placa da quadra
	local p = em(g, 38.4, 0, 2.6)
	p:caixa("Placa", -3.4, 3.4, 0, 9.6, -0.4, 0.4, World.cinza)
	for i, t in { "SHOPPING", "FÓRUM", "TÁXI" } do
		p:letreiro(
			t,
			0,
			8.4 - (i - 1) * 2.2,
			-0.4,
			6,
			1.8,
			({ World.laranja, World.abeto, World.amarelo })[i],
			if i == 3 then World.preto else World.branco
		)
	end
end

-- Árvores nos jardins, na obra da avenida: { x, z, altura, copa }
local ARVORES = {
	{ -54, 20, 15, 8 },
	{ -55, 34, 13, 7 },
	{ -40, 42, 15, 8 },
	{ -30, 50, 13, 7 },
	{ -26, 60, 14, 7 },
	{ -8, 78, 15, 8 },
	{ 8, 82, 13, 7 },
	{ 24, 80, 16, 8 },
	{ 14, 93, 14, 7 },
	{ 30, 94, 13, 7 },
	{ -66, 10, 14, 7 },
}

local function jardins(o: Kit.Obra)
	local g = o:grupo("Jardins")
	for i, a in ARVORES do
		if i % 3 == 0 then
			PracaPecas.pinheiro(em(g, a[1], -0.1, a[2], i * 30), a[3] + 6, a[4], i % 3 / 2)
		else
			PracaPecas.frondosa(em(g, a[1], -0.1, a[2], i * 30), a[3], a[4], M.VERDES[i % 3 + 1])
		end
	end
	for i = 0, 6 do
		PracaPecas.hortensia(em(g, -4 + i * 5.4, 0, 75.4), i)
	end
end

function Quadra.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * Quadra.LOTE:Inverse())
	base(o)
	estacionamento(o)
	local av = o:em(Quadra.AVENIDA)
	entrada(av)
	jardins(av)
	Central.construir(av:grupo("CentralDeTaxi"))
end

return Quadra
