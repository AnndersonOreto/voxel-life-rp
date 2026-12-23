--!strict
-- Térreo do Hotel (VOX-29): saguão aberto de 2 andares com a recepção de frente para a porta,
-- restaurante e cozinha a oeste; bar, gerência e banheiros a leste. Coordenadas do Hotel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local MARMORE = Enum.Material.Marble
local TABUA = Enum.Material.WoodPlanks
local LENHO = Enum.Material.Wood
local GRAMA = Enum.Material.Grass

local Terreo = {}

local NORTE, SUL = -9, -1
local PAREDE, DESTAQUE, METAL = M.PAREDE, M.DESTAQUE, M.METAL
local MADEIRA, BRANCO, GRAFITE = M.MADEIRA, M.BRANCO, M.GRAFITE
local em, placa = P.em, M.placa
local vao, porta = M.vao, M.porta

-- Escada de mármore do saguão até a galeria do mezanino.
local function escadaria(o: Kit.Obra, y: number, y1: number)
	local x0, x1, z0, z1 = -31.4, -25.4, -27, NORTE
	o:lance(x0, x1, z0, z1, y, y1, nil, BRANCO)
	local n = 6
	for i = 1, n do
		local a, b = z0 + (z1 - z0) * (i - 1) / n, z0 + (z1 - z0) * i / n
		local base = y + (y1 - y) * i / n
		o:vidro(x1 - 0.1, x1 + 0.1, base - 1.6, base + 2.8, a, b)
	end
	o:barra("Corrimao", Vector3.new(x1, y + 4, z0), Vector3.new(x1, y1 + 3.4, z1), 0.3, 0.3, METAL)
	-- canteiro embaixo da escada
	o:caixa("Canteiro", x0, x1, y, y + 1.3, -15, -9.8, BRANCO, MARMORE)
	for i = 0, 5 do
		local x, z = x0 + 1 + i % 3 * 2, -13.6 + math.floor(i / 3) * 2.4
		local h = 2.8 + i % 4 * 0.6
		o:enfeite("Folhagem", x - 0.85, x + 0.85, y + 1.3, y + h, z - 0.9, z + 0.9, M.VERDES[i % 3 + 1], GRAMA)
	end
end

local function recepcao(o: Kit.Obra, y: number)
	-- balcão no eixo da porta, de frente para quem entra
	local b = em(o, 0, y, -14.4)
	b:caixa("Balcao", -8, 8, 0, 3.2, -0.9, 0.9, BRANCO, MARMORE)
	b:caixa("Tampo", -8.4, 8.4, 3.2, 3.55, -1.4, 1.2, GRAFITE)
	for i = 0, 15 do
		b:enfeite("Ripa", -7.8 + i * 1.04 - 0.2, -7.8 + i * 1.04 + 0.2, 0.5, 2.9, -1.05, -0.9, MADEIRA, LENHO)
	end
	b:enfeite("FitaDeLuz", -8, 8, 0.12, 0.3, -1, -0.9, World.betula, Style.Material.light)
	for _, x in { -5, 0, 5 } do
		b:enfeite("Tela", x - 1, x + 1, 4, 5.3, 0.3, 0.5, World.preto)
		b:enfeite("Tela", x - 0.15, x + 0.15, 3.55, 4.1, 0.3, 0.5, World.cinza)
	end
	b:enfeite("Folhagem", 6.4, 7.6, 3.55, 5, -0.6, 0.6, World.folha, GRAMA)
	b:ponto("recepcao_do_hotel", 0, 3, -3.6, 180)
	-- parede de trás: jardim vertical com o nome do hotel
	local f = em(o, 0, y, NORTE - 0.1)
	f:caixa("Painel", -12, 12, 0, 13, -0.5, 0, GRAFITE)
	M.jardimVertical(em(f, 0, 0, -0.5), 23.4, 0.3, 12.7)
	f:letreiro(M.NOME, 0, 8.6, -1.4, 14, 2.4, GRAFITE, World.quartzo)
	f:enfeite("Suporte", -6.6, 6.6, 7.7, 9.5, -1.4, -0.6, GRAFITE)
	-- atrás do painel, de frente para os elevadores
	Moveis.quadro(em(o, 0, y, NORTE - 0.1, 180), 6.4, 10, 4, 2)
	placa(o, "Elevadores", -17.4, y + 11, NORTE - 0.2, 0, 7)
	placa(o, "Elevadores, piscina e bar", 19.6, y + 11, NORTE - 0.2, 0, 12)
end

local function saguao(o: Kit.Obra, y: number, teto: number, alto: number)
	-- piso de mármore claro com linhas finas de grafite
	P.piso(o, -31.7, 32, -30.5, SUL, y, World.quartzo, MARMORE)
	P.piso(o, 17.3, 27, SUL, 20.5, y, World.quartzo, MARMORE)
	for _, x in { -24, -8, 8, 24 } do
		o:enfeite("Junta", x - 0.1, x + 0.1, y + 0.05, y + 0.08, -30.4, SUL, GRAFITE)
	end
	for _, z in { -26, -18, -9.6 } do
		o:enfeite("Junta", -31.6, 31.6, y + 0.05, y + 0.08, z - 0.1, z + 0.1, GRAFITE)
	end
	o:enfeite("Capacho", -4.6, 4.6, y + 0.06, y + 0.14, -30.2, -26.6, GRAFITE, Enum.Material.Fabric)

	recepcao(o, y)
	escadaria(o, y, teto + 1)

	-- árvores do saguão, em jardineiras de mármore
	for _, s in { -1, 1 } do
		M.jardineira(em(o, s * 13, y, -24.2, s * 20), 6, 16, 6.8)
	end

	-- estar a leste
	Moveis.tapete(em(o, 23.6, y, -17), 12, 10.4, World.cinzaClaro)
	Moveis.mesaDeCentro(em(o, 23.6, y, -17), 5, 2.8)
	Moveis.sofa(em(o, 23.6, y, -12.8), 8, M.CLARO)
	M.poltrona(em(o, 18.8, y, -17, -90), DESTAQUE)
	M.poltrona(em(o, 28.4, y, -17, 90), DESTAQUE)
	Moveis.caixaEletronico(em(o, 30.4, y, -27, 90))
	-- piano e malas a oeste
	M.piano(em(o, -19.4, y, -16.2))
	o:ponto("piano", -19.4, y + 3, -23.2, 180)
	M.carrinhoDeMalas(em(o, 9.4, y, -28.6, 90))

	-- paredes dos lados, até o piso do mezanino
	local restaurante = vao(-8.6, -1.6, y, 10)
	o:parede("z", -32, -30.5, SUL, y, teto, 0.6, PAREDE, { restaurante })
	M.portaDeVidro(o, "z", -32, restaurante, true)
	local corredor = vao(-8.6, -1.4, y, 10.6)
	o:parede("z", 32, -30.5, SUL, y, teto, 0.6, PAREDE, { corredor })
	placa(o, "Restaurante e eventos", -31.7, y + 11.4, -5, -90, 9)
	placa(o, "Banheiros e gerência", 31.7, y + 11.8, -5, 90, 9)
	o:caixa("Verga", 17.3, 27, y + 10.4, teto, SUL, SUL + 0.6, PAREDE)
	-- ripado de madeira na parede leste, até o alto
	for i = 0, 9 do
		local z = -23.4 + i * 1.3
		o:enfeite("Ripa", 31.4, 31.7, y, teto, z - 0.25, z + 0.25, MADEIRA, LENHO)
	end

	-- colunas finas da galeria
	for _, x in { -15.4, 15.4 } do
		o:coluna("Coluna", x, NORTE + 0.9, y, teto, 1.3, BRANCO)
	end
	-- forro de madeira no alto e luminárias tubulares em alturas diferentes
	for i = 0, 15 do
		local x = -30 + i * 4
		o:enfeite("Ripa", x - 0.3, x + 0.3, alto - 0.9, alto, -30.4, NORTE, MADEIRA, LENHO)
	end
	for i, p in
		{
			{ -20, -21, 9 },
			{ -15, -14, 5.6 },
			{ -7, -20, 7.4 },
			{ 0, -22.4, 4.6 },
			{ 7, -20, 8.2 },
			{ 15, -14, 5 },
			{ 21, -22, 7.8 },
		}
	do
		local h = alto - p[3]
		o:enfeite("Fio", p[1] - 0.05, p[1] + 0.05, h, alto, p[2] - 0.05, p[2] + 0.05, METAL)
		o:enfeite("Tubo", p[1] - 0.35, p[1] + 0.35, h - 0.4, h, p[2] - 0.35, p[2] + 0.35, METAL)
		if i % 2 == 1 then
			o:luminaria(p[1], h - 0.4, p[2], 0.55, 0.55, 26, 0.24)
		else
			o:enfeite(
				"Lampada",
				p[1] - 0.28,
				p[1] + 0.28,
				h - 3.4,
				h - 0.4,
				p[2] - 0.28,
				p[2] + 0.28,
				World.betula,
				Style.Material.light
			)
		end
	end
	for _, x in { -24, 24 } do
		o:luminaria(x, teto, -5, 6, 0.6, 18, 0.2)
	end
	o:luminaria(0, teto, -5, 12, 0.6, 18, 0.2)
	o:luminaria(22, teto, 10, 4, 0.8, 20, 0.22)

	-- folhagem que cai da beira do mezanino, em cima do jardim da recepção
	for i = 0, 11 do
		local x = -10.8 + i * 1.96
		local desce = 1.4 + (i * 7) % 5 * 0.45
		local cor = M.VERDES[i % 3 + 1]
		o:enfeite("Folhagem", x - 0.8, x + 0.8, teto + 0.9 - desce, teto + 1.1, NORTE - 0.8, NORTE - 0.1, cor, GRAMA)
	end
	-- passagem da piscina
	Moveis.quadro(em(o, 17.3, y, 10, -90), 6.6, 6, 3.4, 0)
	Moveis.planta(em(o, 19, y, 18.6), 6)
end

local function restaurante(o: Kit.Obra, y: number, teto: number)
	P.piso(o, -99.5, -32.3, -30.5, 20.5, y, M.MADEIRA, TABUA)
	for _, c in
		{
			{ -57, -24 },
			{ -47.6, -22.8 },
			{ -37.6, -17 },
			{ -57, -13 },
			{ -46, -12 },
			{ -57, 5 },
			{ -46.6, 7.4 },
			{ -57, 15.4 },
			{ -94, -24 },
			{ -83, -24.6 },
			{ -72, -23 },
			{ -94, -13.4 },
			{ -78, -13.6 },
			{ -94, 5.6 },
			{ -94, 16 },
			{ -69.6, 7 },
			{ -69.6, 16.4 },
		}
	do
		M.mesaPosta(em(o, c[1], y, c[2], 45), M.CLARO)
	end
	-- bufê e o balcão que dá para a cozinha
	local b = em(o, -38, y, -27.6)
	b:caixa("Bufe", -4, 4, 0, 3, -1.4, 1.4, MADEIRA, LENHO)
	b:caixa("Tampo", -4.3, 4.3, 3, 3.3, -1.7, 1.7, World.quartzo, MARMORE)
	for i, cor in { World.laranja, World.lima, World.vermelho, World.amarelo } do
		local x = -5 + i * 2
		b:enfeite("Bandeja", x - 0.8, x + 0.8, 3.3, 3.5, -1, 1, World.pedra)
		b:enfeite("Comida", x - 0.65, x + 0.65, 3.5, 3.85, -0.8, 0.8, cor)
	end
	local serve = vao(9.4, 18, y + 3.4, 5)
	local cozinha = vao(1.6, 5.6, y)
	o:parede("z", -32, SUL, 20.5, y, teto, 0.6, PAREDE, { serve, cozinha })
	porta(o, "z", -32, cozinha, true)
	o:caixa("Balcao", -33.4, -31.4, y + 3.1, y + 3.4, 9.2, 18.2, World.quartzo, MARMORE)
	o:enfeite("Lambri", -32.6, -32.3, y, y + 3.1, 9.2, 18.2, MADEIRA, LENHO)
	o:ponto("restaurante", -36.4, y + 3, 13.7, -90)
	em(o, -32.3, y + 10.4, 13.7, 90):letreiro("PEDIDOS", 0, 0, 0, 8, 1.6, DESTAQUE, World.quartzo)
	for i, cor in { World.amarelo, World.laranja, World.lima } do
		o:coluna("Prato", -32.5, 9 + i * 2.3, y + 3.4, y + 3.5, 1.4, World.branco, false)
		o:coluna("Comida", -32.5, 9 + i * 2.3, y + 3.5, y + 3.9, 0.9, cor, false)
	end
	-- lustres pequenos
	for _, x in { -92, -80, -68, -56, -44 } do
		for _, z in { -22, -5, 12 } do
			o:enfeite("Fio", x - 0.06, x + 0.06, y + 11, teto, z - 0.06, z + 0.06, METAL)
			o:coluna("Pendente", x, z, y + 10.2, y + 11, 2.4, METAL, false)
			o:luminaria(x, y + 10.3, z, 1.5, 1.5, 21, 0.24)
		end
	end
	Moveis.quadro(em(o, -32.3, y, -22.6, 90), 7, 6, 3.6, 1)
	-- pilares da torre, com jardim vertical
	for _, z in { -17, 1.4 } do
		o:caixa("Pilar", -65, -63, y, teto, z - 1, z + 1, GRAFITE)
		for i = 0, 3 do
			M.jardimVertical(
				em(o, -64, y, z):em(CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0, -1)),
				1.9,
				1,
				7
			)
		end
	end
	placa(o, "Centro de Eventos", -80, y + 10.8, 20.4, 0, 9)
	for _, p in { { -98, -28.8 }, { -64, -28.8 }, { -34.4, 18.8 }, { -98, 0.4 } } do
		Moveis.planta(em(o, p[1], y, p[2]), 7)
	end
end

local function cozinha(o: Kit.Obra, y: number, teto: number)
	local aco = World.pedra
	P.piso(o, -31.7, -17.3, -0.4, 20.5, y, World.cinzaClaro, MARMORE)
	o:parede("x", SUL + 0.3, -31.7, -17.3, y, teto, 0.6, PAREDE)
	-- fogões com coifa, encostados no núcleo
	local f = em(o, -18.6, y, 9, 90)
	f:caixa("Fogao", -5, 5, 0, 3.2, -1.2, 1.2, World.cinza)
	for i = 0, 3 do
		f:coluna("Boca", -3.6 + i * 2.4, -0.1, 3.2, 3.3, 1.4, World.preto, false)
		f:enfeite("Forno", -4.6 + i * 2.4, -2.8 + i * 2.4, 0.6, 2.4, -1.3, -1.2, World.preto)
	end
	f:coluna("Panela", -3.6, -0.1, 3.3, 4.6, 1.5, aco, false)
	f:coluna("Panela", 1.2, -0.1, 3.3, 4.2, 1.6, World.terracota, false)
	f:caixa("Coifa", -5.2, 5.2, 8, 9.4, -1.6, 1.2, aco)
	f:enfeite("Coifa", -1.6, 1.6, 9.4, teto - y, -0.6, 1.2, aco)
	-- bancada do meio, pia e geladeiras
	o:caixa("Bancada", -27, -24, y, y + 3, 6.6, 15.4, aco)
	o:enfeite("Tabua", -26.4, -24.8, y + 3, y + 3.15, 8, 10, World.carvalho)
	o:enfeite("Verdura", -26, -25.2, y + 3.15, y + 3.6, 8.4, 9.4, World.lima)
	H.pia(em(o, -20.4, y, 0.9, 180))
	o:caixa("Geladeira", -27.6, -24.2, y, y + 8, 0, 2.6, aco)
	o:ponto("cozinha", -22.2, y + 3, 9, -90)
	placa(o, "Cozinha", -32.4, y + 9.6, 3.6, 90, 5)
	o:luminaria(-25, teto, 5, 6, 1, 20, 0.28, true)
	o:luminaria(-25, teto, 15, 6, 1, 20, 0.28, true)
end

local function bar(o: Kit.Obra, y: number, teto: number)
	P.piso(o, 27, 63.5, SUL, 20.5, y, M.MADEIRA, TABUA)
	-- aberto para o corredor e para a passagem da piscina
	local passa = vao(4, 16, y, 10.4)
	o:parede("z", 27, SUL, 20.5, y, teto, 0.6, PAREDE, { passa })
	-- balcão comprido no fundo, encostado no corredor
	M.garrafas(em(o, 47, y, SUL + 1.3, 180), 22, 10.6)
	local c = em(o, 47, y, 5, 180)
	M.balcaoDeBar(c, 22, 6, MADEIRA, World.preto)
	o:ponto("bar", 47, y + 3, 9.8, 0)
	for _, x in { 32.6, 40 } do
		H.mesaRedonda(em(o, x, y, 15.6, x * 9), DESTAQUE)
	end
	Moveis.sofa(em(o, 61.6, y, 14, 90), 8, M.CLARO)
	Moveis.mesaDeCentro(em(o, 57.6, y, 14, 90), 4.6, 2.4)
	Moveis.tv(em(o, 63.5, y, 14, 90), 11.8, 5)
	Moveis.planta(em(o, 29, y, 18.6), 7)
	em(o, 47, y + 12.6, SUL + 0.3, 180):letreiro("BAR", 0, 0, 0, 16, 2, DESTAQUE, World.betula)
	for _, x in { 33, 46, 58 } do
		o:luminaria(x, teto, 12, 3, 3, 21, 0.2)
	end
	o:luminaria(47, teto, 2.4, 18, 0.7, 16, 0.2)
end

local function alaLeste(o: Kit.Obra, y: number, teto: number)
	P.piso(o, 32.3, 63.5, NORTE, SUL, y, World.quartzo, MARMORE)
	Moveis.tapete(em(o, 48, y, -5), 28, 4, DESTAQUE)
	local fem, masc, ger = vao(34, 37.4, y), vao(40.8, 44.2, y), vao(52, 56, y)
	o:parede("x", NORTE, 32.3, 63.5, y, teto, 0.6, PAREDE, { fem, masc, ger })
	o:parede("x", SUL, 27, 63.5, y, teto, 0.6, PAREDE)
	for _, v in { fem, masc, ger } do
		porta(o, "x", NORTE, v, true)
	end
	o:parede("z", 39.1, -30.5, NORTE, y, teto, 0.6, PAREDE)
	o:parede("z", 46, -30.5, NORTE, y, teto, 0.6, PAREDE)
	for i, x in { 35.6, 42.5 } do
		local x0, x1 = x - 3.2, x + 3.1
		P.piso(o, x0, x1, -30.5, NORTE, y, World.cinzaClaro, MARMORE)
		em(o, if i == 1 then 35.7 else 42.5, y + 9.4, NORTE + 0.3, 180):letreiro(
			if i == 1 then "Feminino" else "Masculino",
			0,
			0,
			0,
			5.4,
			1.3,
			DESTAQUE,
			World.quartzo
		)
		for _, z in { -28.6, -24.4 } do
			M.vaso(em(o, x + 1.7, y, z, 90))
			o:caixa("Divisoria", x - 0.6, x1, y + 0.6, y + 6.6, z + 1.9, z + 2.1, MADEIRA)
		end
		H.pia(em(o, x + 2, y, -18, 90))
		H.pia(em(o, x + 2, y, -13.8, 90))
		o:luminaria(x, teto, -26, 2.4, 1, 14, 0.25)
		o:luminaria(x, teto, -15, 2.4, 1, 14, 0.25)
	end
	-- gerência
	P.piso(o, 46.3, 63.5, -30.5, NORTE, y, World.carvalho, TABUA)
	Moveis.tapete(em(o, 55, y, -20.6), 11, 9, DESTAQUE)
	Moveis.escrivaninha(em(o, 55, y, -23, 180), 8, MADEIRA)
	Moveis.cadeira(em(o, 55, y, -26), World.preto)
	for _, x in { 53, 57 } do
		Moveis.cadeira(em(o, x, y, -18.6), DESTAQUE)
	end
	Moveis.estante(em(o, 47.4, y, -24, -90), 9, 9, MADEIRA)
	Moveis.arquivo(em(o, 60.6, y, -10.6), 2)
	Moveis.planta(em(o, 61.8, y, -28.8), 6.5)
	o:ponto("gerencia", 55, y + 3, -15.4, 0)
	em(o, 54, y + 9.6, NORTE + 0.3, 180):letreiro("Gerência", 0, 0, 0, 6, 1.4, DESTAQUE, World.quartzo)
	o:luminaria(55, teto, -20, 5, 3, 21, 0.24)
	for _, x in { 38, 48, 58 } do
		o:luminaria(x, teto, -5, 3, 1, 16, 0.2)
	end
end

-- y: piso; teto: forro do térreo; alto: forro do saguão (em cima do mezanino).
function Terreo.construir(o: Kit.Obra, y: number, teto: number, alto: number)
	saguao(o:grupo("Saguao"), y, teto, alto)
	restaurante(o:grupo("Restaurante"), y, teto)
	cozinha(o:grupo("Cozinha"), y, teto)
	bar(o:grupo("Bar"), y, teto)
	alaLeste(o:grupo("AlaLeste"), y, teto)
end

return Terreo
