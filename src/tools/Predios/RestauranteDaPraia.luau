--!strict
-- Restaurante da praia (VOX-27): casa branca de janelões, com varanda de madeira na rua, salão
-- alto com um aquário no meio, bar, cozinha à vista pelo passa-pratos, sanitários e um terraço
-- no telhado com vista para o palco e o mar.
--
-- Coordenadas: z = 0 na beira do lote (a rua em -Z), +z para os fundos. O chão em volta fica
-- 1,2 abaixo da calçada: a casa inteira está num embasamento.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local B = require(script.Parent.PraiaPecas)
local Kit = require(script.Parent.Kit)
local L = require(script.Parent.LazerPecas)
local M = require(script.Parent.HotelMoveis)
local Mercado = require(script.Parent.MercadoMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Q = require(script.Parent.MansaoPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local TABUA = Mat.boardwalk
local em = P.em

local R = {}

R.LARGURA = 98
R.FUNDO = 92
R.PISO = 0.12
R.TERRACO = 15
R.X, R.Z0, R.Z1 = 42, 24, 78

local X, Z0, Z1, PISO, A2 = R.X, R.Z0, R.Z1, R.PISO, R.TERRACO
local ZC = 57 -- parede da cozinha e dos sanitários
local ZT = 57 -- fim do terraço
local XC = 28 -- fim da cozinha
local TETO = A2 - 1
local ESCADA = { 35.4, 41.3, 29, 49 }
local AZUL = World.azul:Lerp(World.ciano, 0.45)
local INTERNA = World.quartzo:Lerp(World.arenito, 0.18)
local PISOS = World.carvalho:Lerp(World.betula, 0.4)

R.MESAS = {
	{ -34, 31.6 },
	{ -22, 31.6 },
	{ -34, 43 },
	{ -22, 43 },
	{ -34, 52 },
	{ -4, 48.6 },
	{ 17, 32.8 },
	{ 28.6, 32.8 },
	{ 29.4, 44 },
}

local function casca(o: Kit.Obra)
	o:caixa("Calcada", -49, 49, -3, 0, -6.5, 0.5, World.cinzaClaro, Mat.sidewalk)
	o:caixa("Embasamento", -48, 48, -4, 0, 0.5, 91, World.pedra)
	o:caixa("Varanda", -46, 46, -0.3, PISO, 2, Z0, B.DEQUE, TABUA)
	P.piso(o, -X, X, Z0, ZC, PISO - 0.06, PISOS, TABUA)
	P.piso(o, -X, X, ZC, Z1, PISO - 0.06, World.quartzo, Enum.Material.Marble)
	-- frente: tudo vidro, com a porta no meio
	local porta: Kit.Vao = { -4, 4, PISO, 9.4 }
	local frente: { Kit.Vao } = { { -39, -9, PISO, 11.6 }, { -6, 6, PISO, 11.6 }, { 9, 33, PISO, 11.6 } }
	o:parede("x", Z0, -X - 0.5, X + 0.5, 0, TETO, 1, B.BRANCO, frente, INTERNA)
	M.vidraca(o, "x", Z0, frente[1], 5)
	M.vidraca(o, "x", Z0, frente[2], 4, { porta })
	M.vidraca(o, "x", Z0, frente[3], 5)
	M.portaDeVidro(o, "x", Z0, porta)
	-- lado do mar (oeste = +x) e leste
	local mar: { Kit.Vao } = { { 50.6, 55.6, 3, 11 } }
	local leste: { Kit.Vao } = { { 27, 37, 1.6, 11.6 }, { 40, 54, 1.6, 11.6 }, { 62, 72, 6, 10 } }
	o:parede("z", X, Z0 + 0.5, Z1 - 0.5, 0, TETO, 1, INTERNA, mar, B.BRANCO)
	o:parede("z", -X, Z0 + 0.5, Z1 - 0.5, 0, TETO, 1, B.BRANCO, leste, INTERNA)
	M.vidraca(o, "z", X, mar[1], 5)
	for _, v in leste do
		M.vidraca(o, "z", -X, v, 5)
	end
	local servico: Kit.Vao = { -2, 3, PISO, 8.8 }
	local altas: { Kit.Vao } = { servico, { -36, -8, 9.8, 12 }, { 9, 24, 9.8, 12 } }
	o:parede("x", Z1, -X - 0.5, X + 0.5, 0, TETO, 1, INTERNA, altas, B.BRANCO)
	M.vidraca(o, "x", Z1, altas[2], 5)
	M.vidraca(o, "x", Z1, altas[3], 5)
	M.porta(o, "x", Z1, servico, true)
	-- base azul, ripado ao lado da porta e faixa no alto
	for _, q in { { -X - 0.5, -39 }, { 33, X + 0.5 } } do
		Q.ripado(o, q[1], q[2], 0.2, TETO, Z0 - 0.5, World.carvalho:Lerp(World.abeto, 0.4))
	end
	for _, x in { -7.5, 7.5 } do
		o:enfeite("Pilar", x - 1.5, x + 1.5, 0, TETO, Z0 - 0.9, Z0 - 0.5, AZUL)
	end
	o:laje("Laje", -X - 1.6, X + 1.6, Z0 - 1.6, Z1 + 1, TETO, A2, B.BRANCO, { ESCADA })
	o:enfeite("Friso", -X - 1.7, X + 1.7, TETO + 0.2, A2 - 0.2, Z0 - 1.75, Z0 - 1.6, AZUL)
end

-- Varanda da rua: jardineiras, mesas com guarda-sol e o letreiro.
local function varanda(o: Kit.Obra)
	for _, q in { { -46, -8 }, { 8, 46 } } do
		o:caixa("Floreira", q[1], q[2], 0, 1.7, 1.2, 3, B.BRANCO)
		o:enfeite("CercaViva", q[1] + 0.3, q[2] - 0.3, 1.6, 3, 1.5, 2.7, World.folha, Enum.Material.Grass)
	end
	for _, x in { -46, 45 } do
		o:caixa("Mureta", x, x + 1, 0, 2.6, 3, Z0 - 1, B.BRANCO)
	end
	for i, x in { -36, -22, 22, 36 } do
		M.mesaPosta(em(o, x, PISO, 12.4), if i % 2 == 0 then AZUL else World.quartzo)
		B.guardaSol(em(o, x, PISO, 12.4, 20), AZUL, B.BRANCO)
		o:ponto("mesa_do_restaurante", x, 3, 18, 0)
	end
	for _, x in { -9.6, 9.6 } do
		M.jardineira(em(o, x, PISO, 20.4), 3, 9, 4.6)
		B.lampiao(em(o, x * 1.1, 0, 5, if x > 0 then -90 else 90), 10)
	end
	-- letreiro solto em cima da porta
	o:letreiroGrande("CASA DO MAR", 0, TETO - 1.2, Z0 - 1, 17, 2.6, B.BRANCO, AZUL)
	-- menu na entrada
	local q = em(o, 6.6, PISO, 7, 20)
	q:caixa("Cavalete", -1.4, 1.4, 0, 4.4, -0.2, 0.2, B.VIGA)
	q:enfeite("Quadro", -1.15, 1.15, 0.8, 4.1, -0.26, -0.2, World.preto)
	for i = 0, 3 do
		q:enfeite("Giz", -0.9, 0.3 + i % 2 * 0.5, 1.4 + i * 0.6, 1.55 + i * 0.6, -0.3, -0.26, B.BRANCO)
	end
end

local function salao(o: Kit.Obra)
	-- recepção de frente para a porta, com o aquário atrás
	local r = em(o, 0, PISO, 32)
	r:caixa("Balcao", -2.4, 2.4, 0, 3.6, -0.8, 0.8, AZUL)
	r:caixa("Tampo", -2.7, 2.7, 3.6, 3.9, -1.1, 1, B.CLARA)
	r:enfeite("Livro", -0.9, 0.9, 3.9, 4, -0.6, 0.3, World.quartzo)
	r:ponto("recepcao_do_restaurante", 0, 3, -3.4, 180)
	L.aquario(em(o, -3, PISO, 38.6), 16, 2.4, 5.4, 3, AZUL, 41)
	for i, q in R.MESAS do
		M.mesaPosta(em(o, q[1], PISO, q[2]), if i % 3 == 0 then AZUL else World.quartzo)
		o:ponto("mesa_do_restaurante", q[1] + 3.6, 3, q[2] - 3.6, 135)
	end
	-- bar de sucos e caixa
	local b = em(o, 18.6, PISO, 51.4)
	M.balcaoDeBar(b, 14, 4, AZUL, World.quartzo)
	b:enfeite("Caixa", 4.6, 6.4, 3.95, 5.2, -0.5, 0.7, World.preto)
	b:ponto("caixa_do_restaurante", 5.4, 3, -3.8, 180)
	M.garrafas(em(o, 19.6, PISO, ZC - 1.1), 13, 9.6)
	-- passa-pratos: prateleira do lado do salão
	o:caixa("PassaPratos", -15, 9, 3.2, 3.5, ZC - 1.6, ZC + 1.2, L.ACO)
	for i = 0, 4 do
		local x = -13 + i * 4.8
		o:coluna("Prato", x, ZC - 0.7, 3.5, 3.6, 1.5, World.branco, false)
		L.peixe(em(o, x, 3.6, ZC - 0.7, 20), 1.1, i)
	end
	-- paredes: quadros de barcos e remos cruzados
	for i, x in { -37, -30 } do
		Moveis.quadro(em(o, x, PISO, ZC - 0.5), 7, 4.4, 3.2, i + 2)
	end
	B.viga(o, "Remo", Vector3.new(X - 0.8, 5, 52), Vector3.new(X - 0.8, 11, 55), 0.3, 0.3, B.CLARA)
	for _, q in { { -39.6, 26.6 }, { -39.6, 55 } } do
		Moveis.planta(em(o, q[1], PISO, q[2]), 7)
	end
	-- luminárias de corda sobre as mesas
	for _, q in R.MESAS do
		local g = em(o, q[1], 0, q[2])
		g:enfeite("Fio", -0.06, 0.06, 9.2, TETO, -0.06, 0.06, World.preto)
		g:coluna("Cupula", 0, 0, 8, 9.2, 2.2, B.PALHA, false)
		g:luminaria(0, 8, 0, 1, 1, 14, 0.32)
	end
	for _, x in { -28, -14, 0, 14, 28 } do
		o:enfeite("Viga", x - 0.5, x + 0.5, TETO - 1, TETO, Z0 + 0.5, ZC - 0.5, B.CLARA)
	end
	o:luminaria(0, TETO - 0.1, 28, 3, 3, 24, 0.35)
	o:luminaria(30, TETO - 0.1, 53, 3, 2, 20, 0.35)
end

local function fundos(o: Kit.Obra)
	local passa: Kit.Vao = { -15, 9, 3.5, 7 }
	local cozinha: Kit.Vao = { -22.4, -17.4, PISO, 8.8 }
	local wc: { Kit.Vao } = { { 29.6, 33, PISO, 8.4 }, { 36.8, 40.2, PISO, 8.4 } }
	o:parede("x", ZC, -X + 0.5, X - 0.5, 0, TETO, 1, INTERNA, { passa, cozinha, wc[1], wc[2] }, B.BRANCO)
	for i, v in wc do
		M.porta(o, "x", ZC, v)
		P.placa(o, if i == 1 then "M" else "H", (v[1] + v[2]) / 2, 9.8, ZC - 0.55, 0, 2)
	end
	o:parede("z", XC, ZC + 0.5, Z1 - 0.5, 0, TETO, 0.8, B.BRANCO)
	o:parede("z", 35, ZC + 0.5, Z1 - 0.5, 0, TETO, 0.8, B.BRANCO)
	L.sanitario(em(o, 0, PISO, 0), XC + 0.4, 34.6, ZC + 0.5, Z1 - 0.5, AZUL, -1)
	L.sanitario(em(o, 0, PISO, 0), 35.4, X - 0.5, ZC + 0.5, Z1 - 0.5, AZUL, 1)
	for _, x in { 31.6, 38.4 } do
		o:luminaria(x, TETO - 0.1, 67, 1.6, 4, 20, 0.35, true)
	end
	-- cozinha
	local c = em(o, 0, PISO, 0)
	L.fogoes(em(c, -20, 0, Z1 - 2.2), 24, TETO)
	L.fogoes(em(c, 14, 0, Z1 - 2.2), 12, TETO)
	L.bancada(em(c, -14, 0, 67), 18, 0)
	L.bancada(em(c, 8, 0, 67), 14, 1)
	L.geladeiras(em(c, -X + 2, 0, 68, -90), 3)
	L.geladeiras(em(c, XC - 2, 0, 65, 90), 2)
	L.pilhaDeCaixas(em(c, 24, 0, 73.6), 3, World.azulClaro, 2)
	for _, x in { -30, -8, 14 } do
		c:luminaria(x, TETO - 0.3, 67, 4, 1.4, 26, 0.42, true)
	end
	c:ponto("cozinha_do_restaurante", -20, 3, Z1 - 5.4, 0)
	c:ponto("cozinha_do_restaurante", 14, 3, Z1 - 5.4, 0)
	c:ponto("cozinha_do_restaurante", -14, 3, 63.6, 0)
	c:ponto("estoque_do_restaurante", -X + 6, 3, 68, 90)
	-- pátio de serviço
	Mercado.palete(em(o, 12, 0, 84, 4), 2, 1)
	L.pilhaDeCaixas(em(o, 7.6, 0, 82.4, 10), 4, World.azulClaro, 1)
	for i, x in { -12, -8.4 } do
		local cor = if i == 1 then World.verde else World.azul
		o:caixa("Cacamba", x - 1.5, x + 1.5, 0, 3.4, 81, 83.6, cor)
		o:caixa("Tampa", x - 1.6, x + 1.6, 3.4, 3.7, 80.8, 83.8, cor:Lerp(World.preto, 0.3))
	end
	o:ponto("entrega_de_mercadoria", 1, 3, 84, 0)
	Q.arandela(em(o, 5, 0, Z1 + 0.5, 180))
end

local function terraco(o: Kit.Obra)
	P.piso(o, -X, ESCADA[1] - 0.6, Z0, ZT, A2, B.DEQUE, TABUA)
	local e = ESCADA
	o:lance(e[1], e[2], e[3], e[4], PISO, A2, nil, PISOS)
	o:guarda("z", e[1] - 0.3, e[3] + 0.6, e[4], PISO + 0.001, World.quartzo)
	o:guarda("x", Z0 - 1, -X - 1, X + 1, A2, AZUL)
	o:guarda("x", ZT, -X - 1, X + 1, A2, AZUL)
	o:guarda("z", -X - 1, Z0 - 1, ZT, A2, AZUL)
	o:guarda("z", X + 1, Z0 - 1, ZT, A2, AZUL)
	o:guarda("z", e[1] - 0.4, e[3] - 0.6, e[4] - 0.4, A2, AZUL)
	o:guarda("x", e[3] - 0.6, e[1] - 0.4, X, A2, AZUL)
	-- mesas de um lado, espreguiçadeiras e sofás do outro
	for i, q in { { -34, 31 }, { -20, 31 }, { -34, 45 }, { -20, 45 } } do
		M.mesaPosta(em(o, q[1], A2, q[2]), if i % 2 == 0 then World.quartzo else AZUL)
		B.guardaSol(em(o, q[1], A2, q[2], i * 20), if i % 2 == 0 then AZUL else World.amarelo, B.BRANCO)
		o:ponto("mesa_do_restaurante", q[1] + 3.6, A2 + 3, q[2] - 3.6, 135)
	end
	local g = em(o, 14, A2, 36)
	for _, x in { -12, 12 } do
		for _, z in { -8, 8 } do
			B.poste(g, x, z, 0, 10, 0.8)
		end
	end
	for i = 0, 10 do
		local x = -13 + i * 2.6
		g:enfeite("Ripa", x - 0.25, x + 0.25, 10, 10.6, -9.4, 9.4, B.CLARA)
	end
	Moveis.sofa(em(g, -6, 0, 5.6), 9, AZUL)
	Moveis.sofa(em(g, 6, 0, 5.6), 9, AZUL)
	Moveis.mesaDeCentro(em(g, -6, 0, 0.6), 4, 2.2)
	Moveis.mesaDeCentro(em(g, 6, 0, 0.6), 4, 2.2)
	B.varal(g, Vector3.new(-12, 9.4, -8), Vector3.new(12, 9.4, 8), 1)
	B.varal(g, Vector3.new(12, 9.4, -8), Vector3.new(-12, 9.4, 8), 1)
	for _, q in { { -6, 52 }, { 6, 52 }, { 30, 53 }, { -39, 53 } } do
		M.jardineira(em(o, q[1], A2, q[2]), 3, 8, 4.4)
	end
	-- telhado dos fundos: máquinas e placas solares, fora do alcance
	for _, x in { -28, 8 } do
		o:caixa("ArCondicionado", x - 3, x + 3, A2, A2 + 3, 63, 67, L.ACO)
		o:disco("Ventilador", x, A2 + 1.6, 62.95, 2.2, 0.1, World.preto)
	end
	for i = 0, 3 do
		local p = o:enfeite("PlacaSolar", -20 + i * 6, -14.6 + i * 6, A2 + 1, A2 + 1.2, 70, 75.6, World.azul)
		p.CFrame *= CFrame.Angles(math.rad(-14), 0, 0)
	end
	o:caixa("Chamine", -22, -18, A2, A2 + 5, 72, 76, L.ACO)
end

function R.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -R.FUNDO / 2))
	casca(o:grupo("Casca"))
	varanda(o:grupo("Varanda"))
	salao(o:grupo("Salao"))
	fundos(o:grupo("Fundos"))
	terraco(o:grupo("Terraco"))
end

function R.alvos(): { [string]: Vector3 }
	return {
		recepcao = Vector3.new(0, PISO, 28.4),
		salao_oeste = Vector3.new(22.6, PISO, 37),
		salao_leste = Vector3.new(-28, PISO, 37.4),
		bar = Vector3.new(18, PISO, 46.4),
		cozinha = Vector3.new(-14, PISO, 63.4),
		fogao = Vector3.new(-20, PISO, 72.4),
		sanitario_1 = Vector3.new(31.4, PISO, 61),
		sanitario_2 = Vector3.new(38.4, PISO, 61),
		terraco = Vector3.new(0, A2, 40),
		servico = Vector3.new(1, 0, 84),
		varanda = Vector3.new(-29, PISO, 18),
	}
end

return R
