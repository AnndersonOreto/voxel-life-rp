--!strict
-- Fazendas (VOX-32), só de plantação (pedido do dono): canteiros prontos em três lavouras
-- cercadas, onde qualquer jogador planta e colhe. Na entrada ficam o balcão de sementes, o
-- celeiro, os silos, o moinho e a estufa; no fundo, perto do mar, o trigal e o pomar.
--
-- Coordenadas: z = 0 na beira do lote (a Rua Industrial 1 em -Z), +z para o mar; -x é o lado
-- da Avenida Industrial. y = 0 é o chão natural, na altura fixa ALTURA.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local B = require(script.Parent.PraiaPecas)
local F = require(script.Parent.FazendaPecas)
local I = require(script.Parent.IndustriaPecas)
local Ilha = require(script.Parent.Parent.Ilha)
local Kit = require(script.Parent.Kit)
local MataPecas = require(script.Parent.MataPecas)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Q = require(script.Parent.EmpresaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local U = require(script.Parent.UrbanoPecas)

local World = Style.World
local Mat = Style.Material
local TABUA = Mat.boardwalk
local em = P.em

local T = {}

T.ALTURA = 12 -- no mundo
T.LARGURA = 200
T.FUNDO = 326

-- Lavouras: x0, x1, z0, z1. Cada uma tem duas fileiras de canteiros e a porteira na estrada.
T.LAVOURAS = {
	{ -95, -13, 108, 194 },
	{ 13, 95, 108, 194 },
	{ -54, -13, 212, 298 },
}
local TRIGAL = { -95, -60, 212, 298 }
local POMAR = { 13, 42, 212, 262 }
local ESTRADA = { -7, 7, -12, 306 } -- começa antes do lote, para encostar na calçada
local TRAVESSA = { -96, 96, 96, 106 }
local OUTRA = { -96, 60, 198, 208 }
local TERREIRO = { -60, 62, 12, 96 }

local TRILHA = Ilha.MATERIAIS.trilha.material
local LOJA = { -52, -18, 26, 50 } -- balcão de sementes

local function dentro(r: { number }, x: number, z: number, m: number): boolean
	return x >= r[1] - m and x <= r[2] + m and z >= r[3] - m and z <= r[4] + m
end

-- Só pinta o chão (a altura fica em 0): estrada e terreiro de terra batida, lavouras de terra.
local function terreno(x: number, z: number): (number?, Enum.Material)
	local borda = math.noise(x / 13, z / 13, 4.2) * 5
	if dentro(ESTRADA, x, z, 0.5) or dentro(TRAVESSA, x, z, 0) or dentro(OUTRA, x, z, 0) then
		return 0, TRILHA
	end
	if dentro(TERREIRO, x, z, borda - 3) then
		return 0, TRILHA
	end
	for _, l in T.LAVOURAS do
		if dentro(l, x, z, -2) then
			return 0, TRILHA
		end
	end
	if dentro(TRIGAL, x, z, -2) then
		return 0, TRILHA
	end
	return nil, TRILHA
end

function T.planta(): any
	local m = T.FUNDO / 2
	return {
		construir = T.construir,
		semChao = true,
		natural = true,
		altura = T.ALTURA,
		alem = { { -100, 100, -m - 12, -m + 310 } },
		terreno = function(x: number, z: number)
			return terreno(x, z + m)
		end,
	}
end

---------------------------------------------------------------------------------------------
-- Balcão de sementes

local LEGUMES = {
	{ World.laranja, true }, -- cenoura
	{ World.vermelho, true }, -- tomate
	{ World.amarelo, false }, -- milho
	{ World.roxo, true }, -- beterraba
	{ World.lima, false }, -- alface
	{ World.betula:Lerp(World.marrom, 0.35), false }, -- batata
} :: { { any } }

local function loja(o: Kit.Obra)
	local g = o:grupo("BalcaoDeSementes")
	local x0, x1, z0, z1, y1 = LOJA[1], LOJA[2], LOJA[3], LOJA[4], 12
	local y = 0.5
	local porta: Kit.Vao = { -39, -31, y, y + 9 }
	local vitrines: { Kit.Vao } = { porta, { -50, -42, y + 3, y + 8.4 }, { -28, -20, y + 3, y + 8.4 } }
	g:caixa("Base", x0 - 0.6, x1 + 0.6, -2, y, z0 - 7, z1 + 0.6, F.PEDRA)
	g:enfeite("Piso", x0 + 0.5, x1 - 0.5, y, y + 0.04, z0 + 0.5, z1 - 0.5, World.abeto, TABUA)
	local cor, claro = World.lima:Lerp(World.verde, 0.62), World.quartzo
	g:parede("x", z0, x0 - 0.5, x1 + 0.5, y, y1, 1, cor, vitrines, claro)
	g:parede("x", z1, x0 - 0.5, x1 + 0.5, y, y1, 1, claro, { { -30, -20, y + 3.4, y + 8 } }, cor)
	g:parede("z", x0, z0 + 0.5, z1 - 0.5, y, y1, 1, cor, { { 32, 42, y + 3.4, y + 8 } }, claro)
	g:parede("z", x1, z0 + 0.5, z1 - 0.5, y, y1, 1, claro, {}, cor)
	for i = 2, 3 do
		g:janela("x", z0, vitrines[i], World.quartzo, World.quartzo)
	end
	g:janela("x", z1, { -30, -20, y + 3.4, y + 8 }, World.quartzo, World.quartzo)
	g:janela("z", x0, { 32, 42, y + 3.4, y + 8 }, World.quartzo, World.quartzo)
	g:portaNoVao("x", z0, porta, F.VIGA, World.quartzo, true)
	B.duasAguas(g, { x0 - 0.5, x1 + 0.5, z0 - 0.5, z1 + 0.5 }, y1, 7, 1.6, F.TELHA, cor)
	-- varanda com a feira
	for i = 0, 4 do
		local x = x0 + 0.4 + (x1 - x0 - 0.8) * i / 4
		if i ~= 2 then
			g:caixa("Esteio", x - 0.35, x + 0.35, y, 9.4, z0 - 6.4, z0 - 5.7, F.VIGA)
		end
	end
	I.viga(g, "Varanda", Vector3.new(-35, 11.6, z0 - 0.4), Vector3.new(-35, 9.6, z0 - 8), x1 - x0 + 2, 0.4, F.TELHA)
	local s = Random.new(1955)
	for k, xs in { { -50, -47, -44 }, { -26, -23, -20 } } do
		for i, x in xs do
			local l = LEGUMES[(k - 1) * 3 + i]
			for h = 0, 1 do
				F.caixote(em(g, x, y + 0.9 - h * 0.9, z0 - 1.7 - h * 1.9), l[1], l[2], s)
			end
		end
		g:caixa("Degrau", xs[1] - 1.4, xs[3] + 1.4, y, y + 0.9, z0 - 2.7, z0 - 0.6, F.VIGA, TABUA)
	end
	g:letreiro("SEMENTES", -35, 10.9, z0 - 8.3, 15, 2.6, F.VIGA, World.quartzo)
	-- balcões: sementes à esquerda, compra da colheita à direita
	for i, x in { -43, -27 } do
		g:caixa("Balcao", x - 5, x + 5, y, y + 3.2, 39, 41, F.VIGA, TABUA)
		g:caixa("Tampo", x - 5.3, x + 5.3, y + 3.2, y + 3.5, 38.6, 41.3, World.betula)
		g:ponto(if i == 1 then "venda_de_sementes" else "venda_de_colheita", x, y + 3, 36, 180)
		g:letreiro(if i == 1 then "Sementes" else "Colheita", x, y + 9.2, 40, 8, 1.5, cor, World.branco)
		for _, l in { -3.4, 3.4 } do
			g:enfeite("Corrente", x + l - 0.06, x + l + 0.06, y + 10, y1, 39.9, 40.1, World.cinza)
		end
	end
	-- balança na compra e envelopes de sementes atrás do balcão
	g:caixa("Balanca", -26, -23.4, y + 3.5, y + 3.9, 39.2, 40.8, World.cinzaClaro)
	g:disco("Balanca", -24.7, y + 5, 40.4, 1.8, 0.4, World.quartzo)
	g:caixa("Caixa", -46, -44, y + 3.5, y + 4.8, 39.4, 40.8, World.cinza)
	for h = 0, 2 do
		local yp = y + 2 + h * 2.2
		g:caixa("Prateleira", x0 + 1, -36, yp, yp + 0.2, z1 - 2, z1 - 0.5, F.VIGA)
		for i = 0, 9 do
			local x = x0 + 2.2 + i * 1.5
			local l = LEGUMES[(i + h * 2) % 6 + 1]
			g:enfeite("Envelope", x - 0.5, x + 0.5, yp + 0.2, yp + 1.6, z1 - 1.6, z1 - 1.4, World.quartzo)
			g:enfeite("Envelope", x - 0.34, x + 0.34, yp + 0.5, yp + 1.1, z1 - 1.66, z1 - 1.6, l[1])
		end
	end
	-- ferramentas e regadores
	for i = 0, 3 do
		local x = -33.4 + i * 0.9
		g:enfeite("Cabo", x - 0.1, x + 0.1, y + 1, y + 7, z1 - 0.9, z1 - 0.7, World.carvalho)
		g:enfeite("Lamina", x - 0.35, x + 0.35, y + 0.2, y + 1.1, z1 - 1, z1 - 0.6, World.cinza)
	end
	for i = 0, 2 do
		local r = em(g, -20.4, y, 30 + i * 2.6, 90)
		r:coluna("Regador", 0, 0, 0, 1.5, 1.5, if i == 1 then World.azul else World.verde)
		r:barra("Bico", Vector3.new(0, 0.5, -0.6), Vector3.new(0, 1.7, -1.8), 0.25, 0.25, World.cinza)
	end
	for i, z in { 45, 48 } do
		Q.carga(em(g, -21, y, z - 0.4), "saco", 1.8 + i * 0.6, i)
	end
	g:luminaria(-43, y1, 33, 1.6, 1.6, 22, 0.4)
	g:luminaria(-27, y1, 33, 1.6, 1.6, 22, 0.4)
	g:luminaria(-35, y1, 45, 1.6, 1.6, 18, 0.36)
end

---------------------------------------------------------------------------------------------
-- Terreiro

local function portico(o: Kit.Obra)
	local g = o:grupo("Portico")
	for _, x in { -9.6, 9.6 } do
		g:caixa("Pilar", x - 1.3, x + 1.3, -1.5, 5, 2.7, 5.3, F.PEDRA)
		g:caixa("Pilar", x - 0.7, x + 0.7, 5, 15, 3.3, 4.7, F.VIGA)
		local lado = if x < 0 then 1 else -1
		g:barra("MaoFrancesa", Vector3.new(x, 10.6, 4), Vector3.new(x + lado * 3.4, 14, 4), 0.7, 0.7, F.VIGA)
	end
	g:caixa("Travessa", -12, 12, 14, 15.4, 3.2, 4.8, F.VIGA)
	g:letreiroGrande("FAZENDAS", 0, 12.4, 3.6, 13, 2.6, F.VIGA, World.quartzo)
	em(g, 0, 12.4, 4.4, 180):letreiroGrande("FAZENDAS", 0, 0, 0, 13, 2.6, F.VIGA, World.quartzo)
	-- porteiras abertas para dentro
	for _, s in { -1, 1 } do
		F.cerca(g, Vector3.new(s * 8.4, 0, 5.4), Vector3.new(s * 8.4, 0, 14))
	end
end

local function terreiro(o: Kit.Obra)
	local g = o:grupo("Terreiro")
	local s = Random.new(451)
	F.celeiro(em(o, 38, 0, 30))
	F.silo(em(o, 72, 0, 44), 13, 26)
	F.silo(em(o, 72, 0, 60), 13, 22)
	F.silo(em(o, 84, 0, 52), 9, 17)
	F.moinho(em(o, -76, 0, 36))
	F.estufa(em(o, -84, 0, 56))
	F.caixaDagua(em(o, 86, 0, 26))
	F.trator(em(g, 14, 0, 62, 20), World.vermelho)
	F.arado(em(g, 16.6, 0, 70.4, 20))
	F.trator(em(g, 38, 0.44, 46, 180), World.verde)
	for i, q in { { -46, 80 }, { -40, 84 }, { -41, 76 }, { 64, 84 }, { 70, 88 } } do
		F.feno(em(g, q[1], 0, q[2], i * 37), true)
	end
	-- mesas à sombra ao lado da loja
	for i, q in { { -30, 62 }, { -42, 64 } } do
		U.mesa(em(g, q[1], 0, q[2], i * 20), false)
	end
	for _, q in { { -36, 70, 17 }, { -14, 56, 13 }, { 62, 14, 15 }, { -58, 16, 14 }, { 90, 84, 16 } } do
		MataPecas.arvore(em(g, q[1], 0, q[2]), q[3], q[3] * 0.7, s)
	end
	-- carroça de feno
	local c = em(g, -14, 0, 80, 60)
	c:caixa("Carroca", -3, 3, 2, 2.5, -5, 5, F.VIGA, TABUA)
	for _, x in { -3, 3 } do
		c:caixa("Carroca", x - 0.2, x + 0.2, 2.5, 4.4, -5, 5, F.MADEIRA, TABUA)
		Q.deitado(c, "Roda", "x", 3.4, 0.5, x * 1.15, 1.7, 1.4, F.VIGA, true)
	end
	for _, z in { -3, 0, 3 } do
		F.feno(em(c, 0, 2.5, z), false)
	end
	c:barra("Varal", Vector3.new(0, 2.2, -5), Vector3.new(0, 0.3, -9), 0.3, 0.3, F.VIGA)
	-- postes de madeira com luz à noite
	for _, q in { { -10.6, 24 }, { 11, 90 }, { -11, 150 }, { 11, 200 }, { -11, 250 } } do
		local l = em(g, q[1], 0, q[2])
		l:caixa("Poste", -0.35, 0.35, -1.5, 12, -0.35, 0.35, F.VIGA)
		local b = if q[1] < 0 then 1 else -1
		local a1, b1 = P.lados(b, 0.3, 3)
		l:enfeite("Braco", a1, b1, 11.2, 11.6, -0.2, 0.2, F.VIGA)
		l:enfeite("Tampa", b * 2.7 - 0.7, b * 2.7 + 0.7, 10.9, 11.2, -0.7, 0.7, I.ESCURO)
		local v = l:enfeite("Lampada", b * 2.7 - 0.45, b * 2.7 + 0.45, 10, 10.9, -0.45, 0.45, World.betula)
		PatioPecas.luz(v, 34, 0.5)
		PatioPecas.noite(l:grupo("Luz"))
	end
end

---------------------------------------------------------------------------------------------
-- Lavouras

-- Os canteiros de uma lavoura: { x do meio, z do meio }.
function T.canteiros(l: { number }): { { number } }
	local lista = {}
	local n = math.floor((l[2] - l[1] - 2) / 13)
	for i = 0, n - 1 do
		for k = 0, 1 do
			table.insert(lista, {
				l[1] + (l[2] - l[1]) * (i + 0.5) / n,
				l[3] + 22 + k * 42,
			})
		end
	end
	return lista
end

local function cercar(g: Kit.Obra, l: { number })
	local x0, x1, z0, z1 = l[1], l[2], l[3], l[4]
	-- a porteira fica no meio do lado da estrada
	local pe, longe = if x1 < 0 then x1 else x0, if x1 < 0 then x0 else x1
	local m = (z0 + z1) / 2
	F.cerca(g, Vector3.new(pe, 0, z0), Vector3.new(pe, 0, m - 5))
	F.cerca(g, Vector3.new(pe, 0, m + 5), Vector3.new(pe, 0, z1))
	F.cerca(g, Vector3.new(pe, 0, z0), Vector3.new(longe, 0, z0))
	F.cerca(g, Vector3.new(pe, 0, z1), Vector3.new(longe, 0, z1))
	F.cerca(g, Vector3.new(longe, 0, z0), Vector3.new(longe, 0, z1))
end

local function lavouras(o: Kit.Obra)
	local camisas = { World.vermelho, World.azul, World.laranja }
	for i, l in T.LAVOURAS do
		local g = o:grupo("Lavoura")
		cercar(g, l)
		for _, c in T.canteiros(l) do
			F.canteiro(em(g, c[1], 0, c[2]))
		end
		local xm, zm = (l[1] + l[2]) / 2, (l[3] + l[4]) / 2
		F.espantalho(em(g, xm + 5, 0, zm + 0.6, if i == 2 then 90 else -90), camisas[i])
		if i < 3 then
			F.irrigador(em(g, xm, 0, l[4] - 2.6), l[2] - l[1] - 8)
		end
		-- caixotes e regador perto da porteira
		local s = Random.new(700 + i)
		local px = if l[2] < 0 then l[2] - 2.4 else l[1] + 2.4
		F.caixote(em(g, px, 0, zm - 7.4, 90), LEGUMES[i][1], LEGUMES[i][2], s)
		F.caixote(em(g, px, 1.1, zm - 7.4, 80), LEGUMES[i + 3][1], LEGUMES[i + 3][2], s)
	end
end

local function trigal(o: Kit.Obra)
	local g = o:grupo("Trigal")
	cercar(g, TRIGAL)
	local s = Random.new(33)
	local x = TRIGAL[1] + 3
	while x < TRIGAL[2] - 3 do
		local z = TRIGAL[3] + 3
		while z < TRIGAL[4] - 4 do
			local l = s:NextNumber(7, 12)
			local fim = math.min(z + l, TRIGAL[4] - 3)
			local h = s:NextNumber(2.6, 3.5)
			local perto = math.abs((z + fim) / 2 - (TRIGAL[3] + TRIGAL[4]) / 2) < 7 and x > -72
			if not perto then
				g:enfeite("Trigo", x - 0.55, x + 0.55, 0, h - 0.7, z, fim, F.PALHA:Lerp(World.folha, 0.12))
				g:enfeite("Espiga", x - 0.7, x + 0.7, h - 0.9, h, z + 0.2, fim - 0.2, F.PALHA:Lerp(World.amarelo, 0.4))
			end
			z = fim + 0.3
		end
		x += 2.1
	end
end

local function pomar(o: Kit.Obra)
	local g = o:grupo("Pomar")
	cercar(g, POMAR)
	local s = Random.new(91)
	for i = 0, 1 do
		for k = 0, 3 do
			local x, z = POMAR[1] + 8 + i * 13, POMAR[3] + 6.6 + k * 12.4
			local alto = s:NextNumber(8.6, 10.6)
			local a = em(g, x, 0, z, s:NextInteger(0, 360))
			MataPecas.arvore(a, alto, 8.6, s)
			for _ = 1, 9 do
				local ang, r = s:NextNumber(0, 6.28), s:NextNumber(2.6, 3.9)
				local y = alto * s:NextNumber(0.56, 0.82)
				a:enfeite(
					"Fruta",
					math.cos(ang) * r - 0.3,
					math.cos(ang) * r + 0.3,
					y - 0.3,
					y + 0.3,
					math.sin(ang) * r - 0.3,
					math.sin(ang) * r + 0.3,
					if i == 0 then World.vermelho else World.laranja
				)
			end
		end
	end
end

-- Cerca da frente, quebra-vento do lado da avenida e mato nas beiras.
local function beiras(o: Kit.Obra)
	local g = o:grupo("Beiras")
	F.cerca(g, Vector3.new(-98, 0, 4), Vector3.new(-11, 0, 4))
	F.cerca(g, Vector3.new(11, 0, 4), Vector3.new(98, 0, 4))
	F.cerca(g, Vector3.new(-98, 0, 4), Vector3.new(-98, 0, 306))
	F.cerca(g, Vector3.new(98, 0, 4), Vector3.new(98, 0, 160))
	local s = Random.new(2027)
	local function livre(x: number, z: number): boolean
		if dentro(ESTRADA, x, z, 4) or dentro(TRAVESSA, x, z, 1) or dentro(OUTRA, x, z, 1) then
			return false
		end
		if dentro(TERREIRO, x, z, 0) or dentro(TRIGAL, x, z, 1.5) or dentro(POMAR, x, z, 1.5) then
			return false
		end
		if dentro({ -96, -56, 16, 94 }, x, z, 0) or dentro({ 60, 96, 16, 70 }, x, z, 0) then
			return false
		end
		for _, l in T.LAVOURAS do
			if dentro(l, x, z, 1.5) then
				return false
			end
		end
		-- a costa corta o canto do sul (a areia fica livre)
		return z < 300 - math.max(0, x) * 1.35
	end
	for _ = 1, 230 do
		local x, z = s:NextNumber(-96, 96), s:NextNumber(7, 300)
		if livre(x, z) then
			local k = s:NextNumber()
			local p = em(g, x, 0, z, s:NextInteger(0, 360))
			if k < 0.12 and z > 210 then
				MataPecas.arvore(p, s:NextNumber(12, 18), s:NextNumber(8, 11), s)
			elseif k < 0.4 then
				MataPecas.capim(p, s:NextNumber(1.6, 3), s)
			elseif k < 0.62 then
				MataPecas.flores(p, s)
			elseif k < 0.8 then
				MataPecas.arbusto(p, s:NextNumber(1.2, 2.2), s)
			else
				MataPecas.pedrinha(p, s:NextNumber(0.5, 1.2), s)
			end
		end
	end
	Moveis.bancoDePraca(em(g, 0, 0, 304, 180))
end

function T.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -T.FUNDO / 2))
	portico(o)
	loja(o)
	terreiro(o)
	lavouras(o)
	trigal(o)
	pomar(o)
	beiras(o)
end

function T.alvos(): { [string]: Vector3 }
	return {
		sementes = Vector3.new(-43, 0.5, 36),
		colheita = Vector3.new(-27, 0.5, 36),
		celeiro = Vector3.new(30, 0.4, 60),
		atras_do_celeiro = Vector3.new(38, 0, 92),
		moinho = Vector3.new(-76, 0.4, 32),
		estufa = Vector3.new(-84, 0.3, 80),
		lavoura_1 = Vector3.new(-82, 0.4, 150),
		lavoura_2 = Vector3.new(82, 0.4, 150),
		lavoura_3 = Vector3.new(-40, 0.4, 254),
		pomar = Vector3.new(27, 0, 237),
		fim_da_estrada = Vector3.new(0, 0, 300),
	}
end

return T
