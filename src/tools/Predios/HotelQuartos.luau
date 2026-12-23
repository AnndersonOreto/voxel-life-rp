--!strict
-- Quartos do Hotel (VOX-29), em quatro tipos: econômico (15 x 21), executivo (23 x 21), suíte
-- (46 x 21) e a presidencial, que ocupa uma ala inteira. Coordenadas do quarto: z = 0 na parede
-- do corredor, a janela em z = -FUNDO, x de -m a m. `s` = 1: a porta fica do lado de +x; -1:
-- espelhado. A presidencial e o lounge usam as coordenadas do Hotel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local TECIDO = Enum.Material.Fabric
local MARMORE = Enum.Material.Marble
local TABUA = Enum.Material.WoodPlanks

local Quartos = {}

Quartos.FUNDO = 21.2
Quartos.PORTA = { 4, 8 } -- vão da porta do quarto (x, para s = 1)
Quartos.PORTA_ECONOMICO = { 1.8, 5.8 }
Quartos.PORTA_SUITE = { 15, 19 }

local em, lados = P.em, P.lados
local FUNDO = Quartos.FUNDO
local PAREDE, MADEIRA, METAL = M.PAREDE, M.MADEIRA, M.METAL
local MANTAS = {
	M.DESTAQUE,
	World.cinza:Lerp(World.pedra, 0.6),
	World.verde:Lerp(World.cinza, 0.4),
	World.terracota:Lerp(World.cinza, 0.3),
}
local GRAFITE, BRANCO = M.GRAFITE, M.BRANCO
local TAPETE = World.pedra:Lerp(World.quartzo, 0.4)

local function ponto(o: Kit.Obra, tipo: string, numero: number, x: number, z: number, graus: number)
	o:ponto(tipo, x, 3, z, graus):SetAttribute("quarto", numero)
end

-- Econômico (cerca de 15 x 21): banheiro com chuveiro, cama, TV e baú. Compacto e simples.
function Quartos.economico(o: Kit.Obra, m: number, s: number, numero: number, h: number)
	local manta = MANTAS[numero % #MANTAS + 1]
	P.piso(o, -m, m, -FUNDO, 0, 0, World.pedra:Lerp(World.arenito, 0.3), TECIDO)
	-- banheiro
	local a, b = lados(s, -m, 0)
	o:enfeite("Piso", a, b, 0.06, 0.12, -8.8, 0, World.cinzaClaro, MARMORE)
	o:parede("x", -9, a, b, 0, h, 0.5, PAREDE)
	local banho = { -7.4, -3.8, 0, 8 }
	o:parede("z", 0, -8.75, 0, 0, h, 0.5, PAREDE, { banho })
	o:portaNoVao("z", 0, banho, World.quartzo, METAL, false, s == 1)
	H.pia(em(o, -s * 2.2, 0, -1.1))
	M.vaso(em(o, -s * 5.7, 0, -1.3))
	M.box(em(o, -s * (m - 2.1), 0, -6.6, -s * 90))
	o:luminaria(-s * 3.6, h, -4.6, 2.4, 0.8, 12, 0.18)
	-- entrada
	M.guardaRoupa(em(o, s * (m - 1.1), 0, -7, s * 90), 4)
	o:luminaria(s * 3.4, h, -4.6, 1.4, 1.4, 12, 0.13)
	-- cama, criado e quadro
	local zc = -15.2
	M.cama(em(o, -s * (m - 4.05), 0, zc, -s * 90), 5, manta)
	M.criado(em(o, -s * (m - 1.2), 0, zc + 4.2, -s * 90))
	Moveis.quadro(em(o, -s * m, 0, zc, -s * 90), 7.2, 3.6, 1.8, numero)
	-- bancada com TV, baú na janela
	M.comodaComTv(em(o, s * (m - 0.8), 0, -14, s * 90), 4.8)
	M.bau(em(o, s * (m - 2), 0, -19.8, 180))
	M.cortinas(em(o, 0, 0, -FUNDO), 6.2, 10.4, World.pedra:Lerp(World.quartzo, 0.4))
	o:luminaria(s * 2, h, -15, 3, 0.6, 16, 0.16)

	local p0, p1 = Quartos.PORTA_ECONOMICO[1], Quartos.PORTA_ECONOMICO[2]
	ponto(o, "porta_do_quarto", numero, s * (p0 + p1) / 2, 2.6, 0)
	ponto(o, "cama_do_quarto", numero, -s * 2.4, -10.7, 0)
	ponto(o, "bau_do_quarto", numero, s * 3.3, -17.2, -s * 45)
end

-- Executivo (cerca de 23 x 21): entrada com guarda-roupa, banheiro, cama grande e estar.
function Quartos.executivo(o: Kit.Obra, m: number, s: number, numero: number, h: number)
	local manta = MANTAS[numero % #MANTAS + 1]
	P.piso(o, -m, m, -FUNDO, 0, 0, World.pedra:Lerp(World.arenito, 0.3), TECIDO)
	local a, b = lados(s, 1.5, m)
	o:enfeite("Piso", a, b, 0.06, 0.1, -9, 0, M.MADEIRA, TABUA)

	-- banheiro
	a, b = lados(s, -m, 1.5)
	o:enfeite("Piso", a, b, 0.06, 0.12, -8.8, 0, World.cinzaClaro, MARMORE)
	o:parede("x", -9, a, b, 0, h, 0.5, PAREDE)
	local banho = { -7.4, -3.6, 0, 8 }
	o:parede("z", s * 1.5, -8.75, 0, 0, h, 0.5, PAREDE, { banho })
	o:portaNoVao("z", s * 1.5, banho, World.quartzo, MADEIRA, false, s == 1)
	H.pia(em(o, -s * 3.6, 0, -1.1))
	M.vaso(em(o, -s * 7, 0, -1.3))
	M.box(em(o, -s * (m - 2.1), 0, -6.6, -s * 90))
	o:luminaria(-s * 4.4, h, -4.6, 3, 1, 12, 0.18)

	-- entrada
	M.guardaRoupa(em(o, s * (m - 1.1), 0, -5.6, s * 90), 5.6)
	o:luminaria(s * 5.6, h, -4.6, 1.8, 1.8, 13, 0.14)

	-- cama, criados e quadro na parede de -s; cômoda com TV na de s
	local zc = -15.2
	M.cama(em(o, -s * (m - 4.05), 0, zc, -s * 90), 6, manta)
	for _, z in { zc + 4.5, zc - 4.5 } do
		M.criado(em(o, -s * (m - 1.2), 0, z, -s * 90))
	end
	Moveis.quadro(em(o, -s * m, 0, zc, -s * 90), 7.4, 4.6, 2.2, numero)
	Moveis.tapete(em(o, -s * (m - 9.2), 0, zc), 5, 8, TAPETE)
	M.bau(em(o, -s * (m - 9.1), 0, zc, -s * 90))
	M.comodaComTv(em(o, s * (m - 0.8), 0, zc + 0.6, s * 90), 6.4)
	M.poltrona(em(o, s * 6.6, 0, -18.9, s * 150), manta:Lerp(World.quartzo, 0.3))
	M.cortinas(em(o, 0, 0, -FUNDO), 9, 10.4, manta:Lerp(World.quartzo, 0.45))
	o:luminaria(0, h, -15, 5, 1, 17, 0.16)

	local p0, p1 = Quartos.PORTA[1], Quartos.PORTA[2]
	ponto(o, "porta_do_quarto", numero, s * (p0 + p1) / 2, 2.6, 0)
	ponto(o, "cama_do_quarto", numero, -s * (m - 5.6), -10.7, 0)
	ponto(o, "bau_do_quarto", numero, s * 1.8, zc, s * 90)
end

-- Suíte (cerca de 46 x 21): sala com bar, quarto com cama grande, closet e banheiro com banheira.
function Quartos.suite(o: Kit.Obra, m: number, s: number, numero: number, h: number)
	local manta = MANTAS[numero % #MANTAS + 1]
	local claro = manta:Lerp(World.quartzo, 0.3)
	local a, b = lados(s, -1, m)
	o:enfeite("Piso", a, b, 0, 0.08, -FUNDO, 0, M.MADEIRA, TABUA)
	a, b = lados(s, -m, -1)
	P.piso(o, a, b, -FUNDO, -9, 0, World.pedra:Lerp(World.arenito, 0.3), TECIDO)

	-- sala
	Moveis.tapete(em(o, s * 14.6, 0.04, -13.9), 13, 9, TAPETE)
	Moveis.sofa(em(o, s * 10, 0, -13.9, -s * 90), 7, claro)
	Moveis.mesaDeCentro(em(o, s * 14.6, 0, -13.9, 90), 5, 2.6)
	M.comodaComTv(em(o, s * (m - 0.8), 0, -13.9, s * 90), 7.6)
	H.mesaRedonda(em(o, s * 4.4, 0, -16.6, 20), claro)
	local bar = em(o, s * 6.4, 0, -3.9)
	M.balcaoDeBar(bar, 7, 3, MADEIRA, World.quartzo)
	M.garrafas(em(o, s * 6.4, 0, -0.7), 9, 8)
	Moveis.planta(em(o, s * (m - 1.6), 0, -1.8), 6.5)
	Moveis.planta(em(o, s * (m - 1.6), 0, -FUNDO + 1.8), 6.5)
	Moveis.quadro(em(o, s * m, 0, -4.6, s * 90), 6.6, 3.6, 2.4, numero + 1)
	M.cortinas(em(o, s * 11.7, 0, -FUNDO), 9, 11, claro)

	-- divisória do quarto
	local passa = { -13.6, -9.8, 0, 8.4 }
	o:parede("z", -s, -FUNDO, 0, 0, h, 0.5, PAREDE, { passa })
	o:portaNoVao("z", -s, passa, MADEIRA, METAL, false, s == 1)

	-- quarto
	local zc = -15.2
	M.cama(em(o, -s * (m - 4.05), 0, zc, -s * 90), 7.2, manta)
	for _, z in { zc + 5, zc - 4.9 } do
		M.criado(em(o, -s * (m - 1.2), 0, z, -s * 90))
	end
	Moveis.quadro(em(o, -s * m, 0, zc, -s * 90), 7.6, 6, 2.6, numero)
	Moveis.tapete(em(o, -s * (m - 9.6), 0, zc), 6, 10, TAPETE)
	M.bau(em(o, -s * (m - 9.1), 0, zc, -s * 90))
	M.comodaComTv(em(o, -s * 2.1, 0, -17.6, s * 90), 5.6)
	M.poltrona(em(o, -s * 6.6, 0, -18.8, -s * 150), claro)
	M.cortinas(em(o, -s * 11.7, 0, -FUNDO), 9, 11, claro)

	-- closet e banheiro
	local xb = -s * 8
	local va, vb = lados(s, -6.4, -2.8)
	local ba, bb = lados(s, -12.8, -9)
	a, b = lados(s, -m, -1)
	local closet, banho = { va, vb, 0, 8.4 }, { ba, bb, 0, 8 }
	o:parede("x", -9, a, b, 0, h, 0.5, PAREDE, { closet, banho })
	o:portaNoVao("x", -9, banho, World.quartzo, MADEIRA)
	o:parede("z", xb, -8.75, 0, 0, h, 0.5, PAREDE)
	a, b = lados(s, -7.7, -1.3)
	o:enfeite("Piso", a, b, 0, 0.08, -9, 0, M.MADEIRA, TABUA)
	M.guardaRoupa(em(o, -s * 4.5, 0, -1.2), 6)
	a, b = lados(s, -m, -8.3)
	o:enfeite("Piso", a, b, 0, 0.1, -8.8, 0, World.quartzo, MARMORE)
	H.pia(em(o, -s * 10.6, 0, -1.1))
	M.vaso(em(o, -s * 14.6, 0, -1.3))
	M.banheira(em(o, -s * (m - 3), 0, -4.4), 5.4, 8)

	o:luminaria(s * 12, h, -12, 4, 4, 22, 0.17)
	o:luminaria(s * 6, h, -4, 4, 1, 14, 0.12)
	o:luminaria(-s * 12, h, -15, 4, 4, 19, 0.16)
	o:luminaria(-s * 13, h, -4.4, 4, 1, 14, 0.16)
	o:luminaria(-s * 4.4, h, -5.4, 2, 1, 11, 0.12)

	local p0, p1 = Quartos.PORTA_SUITE[1], Quartos.PORTA_SUITE[2]
	ponto(o, "porta_do_quarto", numero, s * (p0 + p1) / 2, 2.6, 0)
	ponto(o, "cama_do_quarto", numero, -s * (m - 10), -10.6, 0)
	ponto(o, "bau_do_quarto", numero, -s * (m - 11.8), zc, s * 90)
end

---------------------------------------------------------------------------------------------
-- 5º andar

local function placaDoLounge(o: Kit.Obra)
	em(o, 30, 9.8, -1.35):letreiro("Lounge Executivo", 0, 0, 0, 8.6, 1.3, GRAFITE, World.quartzo)
end

-- Suíte presidencial: a ala oeste inteira (x de -63,5 a -17,3; z de -30,5 a 20,5).
--   Leste: sala de estar com lareira e piano, jantar para 8 e bar.
--   Oeste: quarto principal, banheiro com closet e escritório.
function Quartos.presidencial(o: Kit.Obra, numero: number, h: number)
	local x0, x1, xm = -63.5, -17.3, -45.3
	local z0, z1 = -30.5, 20.5
	P.piso(o, xm, x1, z0, z1, 0, BRANCO, MARMORE)
	o:enfeite("Piso", x0, xm, 0, 0.08, z0, -9.7, M.MADEIRA, TABUA)
	o:enfeite("Piso", x0, xm, 0, 0.08, 4.3, z1, M.MADEIRA, TABUA)
	P.piso(o, x0, xm, -9.7, 4.3, 0, World.quartzo, MARMORE)
	for _, x in { -38, -28 } do
		o:enfeite("Junta", x - 0.08, x + 0.08, 0.05, 0.08, z0, z1, GRAFITE)
	end

	-- paredes de dentro
	local doQuarto, doEscritorio = { -15, -10.6, 0, 8.8 }, { 7, 11.4, 0, 8.8 }
	o:parede("z", xm, z0, z1, 0, h, 0.6, PAREDE, { doQuarto, doEscritorio })
	o:portaNoVao("z", xm, doQuarto, MADEIRA, METAL, false, true)
	o:portaNoVao("z", xm, doEscritorio, MADEIRA, METAL, false, true)
	local doBanho = { -52, -48, 0, 8.4 }
	o:parede("x", -9.7, x0, xm - 0.3, 0, h, 0.6, PAREDE, { doBanho })
	o:portaNoVao("x", -9.7, doBanho, MADEIRA, METAL)
	o:parede("x", 4.3, x0, xm - 0.3, 0, h, 0.6, PAREDE)

	-- estar: lareira de mármore escuro na parede oeste, com TV em cima
	local lar = em(o, xm + 0.3, 0, -22.6, -90)
	lar:caixa("Lareira", -5.4, 5.4, 0, h, -1, 0, GRAFITE, MARMORE)
	lar:enfeite("Fornalha", -3.6, 3.6, 0.9, 2.7, -1.05, -0.9, World.preto)
	for i = 0, 5 do
		local x = -3 + i * 1.2
		lar:enfeite(
			"Chama",
			x - 0.25,
			x + 0.25,
			0.95,
			1.6 + i % 3 * 0.3,
			-1.12,
			-1.02,
			World.laranja,
			Style.Material.light
		)
	end
	Moveis.tv(em(lar, 0, 0, -1), 6.6, 8)
	for _, s in { -1, 1 } do
		for i = 0, 3 do
			local x = s * (5.8 + i * 0.7)
			lar:enfeite("Ripa", x - 0.2, x + 0.2, 0, h, -0.4, 0, MADEIRA, Enum.Material.Wood)
		end
	end
	Moveis.tapete(em(o, -34, 0, -21), 15, 13, World.pedra:Lerp(World.quartzo, 0.45))
	Moveis.mesaDeCentro(em(o, -34.4, 0, -21, 90), 6, 3.4)
	Moveis.sofa(em(o, -34, 0, -15.2), 10, M.CLARO)
	Moveis.sofa(em(o, -28.8, 0, -21.6, 90), 8, M.CLARO)
	M.poltrona(em(o, -37, 0, -27, 200), M.DESTAQUE)
	M.piano(em(o, -21.2, 0, -14.4, 180))
	M.jardineira(em(o, -20.8, 0, -27.2), 5, 11, 6.4)

	-- jantar e bar
	Moveis.mesaDeReuniao(em(o, -32.6, 0, 2.6), 11, 4.6, MADEIRA, M.CLARO)
	for i = -1, 1 do
		local x = -32.6 + i * 3.4
		o:enfeite("Fio", x - 0.05, x + 0.05, 8.6, h, 2.55, 2.65, METAL)
		o:coluna("Pendente", x, 2.6, 7.4, 8.6, 1.5, GRAFITE, false)
		o:enfeite("Lampada", x - 0.4, x + 0.4, 7.2, 7.4, 2.2, 3, World.betula, Style.Material.light)
	end
	M.garrafas(em(o, -18.4, 0, 11.6, 90), 9, 9)
	M.balcaoDeBar(em(o, -23.4, 0, 11.6, 90), 9, 3, GRAFITE, BRANCO)
	Moveis.quadro(em(o, xm + 0.3, 0, 0.4, -90), 7, 8, 4.4, 2)
	Moveis.planta(em(o, -43.4, 0, 18.4), 7)
	Moveis.planta(em(o, -19.4, 0, 18.4), 7)

	-- quarto principal: cama de frente para a janela do oeste
	local zc = -20.6
	M.cama(em(o, xm - 0.3 - 4.05, 0, zc, 90), 8, M.DESTAQUE)
	o:enfeite("Painel", xm - 0.45, xm - 0.3, 0, h, zc - 5.4, zc + 5.4, MADEIRA, Enum.Material.Wood)
	Moveis.tapete(em(o, -53.6, 0, zc), 9, 12, World.pedra:Lerp(World.quartzo, 0.45))
	for _, z in { zc + 5.4, zc - 5.4 } do
		M.criado(em(o, xm - 1.5, 0, z, 90))
	end
	M.bau(em(o, -55.6, 0, zc, 90))
	M.poltrona(em(o, -60.6, 0, -27.6, 225), M.CLARO)
	M.cortinas(em(o, -54.4, 0, z0), 8, 11.4, World.quartzo)
	Moveis.planta(em(o, -61.6, 0, -11.8), 6.4)

	-- banheiro com banheira solta, box e duas pias; closet na ponta leste
	M.banheira(em(o, -59.4, 0, -2.6), 5, 9)
	M.box(em(o, -61.2, 0, 1.9))
	for _, x in { -57, -53.4 } do
		H.pia(em(o, x, 0, 3))
	end
	M.vaso(em(o, -50, 0, 2.6))
	local e = o:enfeite("Espelho", -58.6, -51.6, 4.4, 8.6, 3.85, 4, World.vidro, Style.Material.glass)
	e.Reflectance = 0.4
	M.guardaRoupa(em(o, xm - 1.4, 0, -4.4, 90), 6.4)

	-- escritório
	Moveis.escrivaninha(em(o, -55, 0, 12.6, 180), 9, MADEIRA)
	Moveis.cadeira(em(o, -55, 0, 9.4, 180), World.preto)
	for _, x in { -57, -53 } do
		Moveis.cadeira(em(o, x, 0, 16.6), M.DESTAQUE)
	end
	Moveis.estante(em(o, -55.6, 0, 5.5, 180), 13, 9.2, MADEIRA)
	M.jardimVertical(em(o, xm - 0.3, 0, 16, 90), 7, 1, h - 1.6)

	o:luminaria(-34, h, -21, 9, 0.6, 26, 0.2)
	o:luminaria(-22, h, -8, 0.6, 7, 20, 0.16)
	o:luminaria(-34, h, 2.6, 10, 0.6, 22, 0.16)
	o:luminaria(-30, h, 14, 8, 0.6, 20, 0.16)
	o:luminaria(-55, h, -20, 6, 0.6, 21, 0.17)
	o:luminaria(-55, h, -3, 5, 0.6, 18, 0.18)
	o:luminaria(-55, h, 12.6, 6, 0.6, 20, 0.18)

	ponto(o, "porta_do_quarto", numero, -14, -5, 90)
	ponto(o, "cama_do_quarto", numero, -50.4, -12.6, 0)
	ponto(o, "bau_do_quarto", numero, -58.6, zc, -90)
end

-- Lounge executivo (ala leste, fundos): bar, sofás e mesas para os hóspedes do 4º e do 5º.
function Quartos.lounge(o: Kit.Obra, h: number)
	P.piso(o, 17.3, 63.5, -0.7, 20.5, 0, M.MADEIRA, TABUA)
	M.garrafas(em(o, 53, 0, 0.5, 180), 16, 9)
	M.balcaoDeBar(em(o, 53, 0, 4.6, 180), 16, 5, GRAFITE, BRANCO)
	o:ponto("lounge_executivo", 41.4, 3, 6, -90)
	for _, x in { 27, 58 } do
		Moveis.tapete(em(o, x, 0, 14.4), 10, 8, World.pedra:Lerp(World.quartzo, 0.4))
		Moveis.mesaDeCentro(em(o, x, 0, 14.4, 90), 5, 2.4)
		Moveis.sofa(em(o, x - 3.8, 0, 14.4, -90), 7, M.CLARO)
		M.poltrona(em(o, x + 4, 0, 14.4, 90), M.DESTAQUE)
	end
	H.mesaRedonda(em(o, 37, 0, 11.6, 30), M.CLARO)
	H.mesaRedonda(em(o, 47, 0, 14, 80), M.CLARO)
	M.jardimVertical(em(o, 17.3, 0, 11, -90), 13, 1, h - 1.6)
	Moveis.planta(em(o, 34, 0, 1.4), 6.4)
	placaDoLounge(o)
	for _, x in { 26, 41, 56 } do
		o:luminaria(x, h, 11, 7, 0.6, 21, 0.17)
	end
end

return Quartos
