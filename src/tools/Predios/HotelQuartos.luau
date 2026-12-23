--!strict
-- Quartos do Hotel (VOX-29): 16 quartos iguais (espelhados) no 2º e no 3º andar e 4 suítes no
-- 4º. Coordenadas do quarto: z = 0 na parede do corredor, a janela em z = -FUNDO, x de -m a m.
-- `s` = 1: a porta fica do lado de +x; -1: espelhado.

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
Quartos.PORTA_SUITE = { 15, 19 }

local em, lados = P.em, P.lados
local FUNDO = Quartos.FUNDO
local PAREDE, MADEIRA, OURO = M.PAREDE, M.MADEIRA, M.OURO
local MANTAS = { M.VINHO, World.ciano:Lerp(World.preto, 0.25), World.verde, World.latao }

local function ponto(o: Kit.Obra, tipo: string, numero: number, x: number, z: number, graus: number)
	o:ponto(tipo, x, 3, z, graus):SetAttribute("quarto", numero)
end

-- Quarto padrão (cerca de 23 x 21): entrada com guarda-roupa, banheiro, cama de casal e varanda.
function Quartos.quarto(o: Kit.Obra, m: number, s: number, numero: number, h: number)
	local manta = MANTAS[numero % #MANTAS + 1]
	P.piso(o, -m, m, -FUNDO, 0, 0, World.arenito:Lerp(World.marrom, 0.25), TECIDO)
	local a, b = lados(s, 1.5, m)
	o:enfeite("Piso", a, b, 0.06, 0.1, -9, 0, World.carvalho, TABUA)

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
	Moveis.tapete(em(o, -s * (m - 9.2), 0, zc), 5, 8, manta)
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
	o:enfeite("Piso", a, b, 0, 0.08, -FUNDO, 0, World.carvalho, TABUA)
	a, b = lados(s, -m, -1)
	P.piso(o, a, b, -FUNDO, -9, 0, World.arenito:Lerp(World.marrom, 0.25), TECIDO)

	-- sala
	Moveis.tapete(em(o, s * 14.6, 0.04, -13.9), 13, 9, manta)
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
	o:portaNoVao("z", -s, passa, MADEIRA, OURO, false, s == 1)

	-- quarto
	local zc = -15.2
	M.cama(em(o, -s * (m - 4.05), 0, zc, -s * 90), 7.2, manta)
	for _, z in { zc + 5, zc - 4.9 } do
		M.criado(em(o, -s * (m - 1.2), 0, z, -s * 90))
	end
	Moveis.quadro(em(o, -s * m, 0, zc, -s * 90), 7.6, 6, 2.6, numero)
	Moveis.tapete(em(o, -s * (m - 9.6), 0, zc), 6, 10, manta)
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
	o:enfeite("Piso", a, b, 0, 0.08, -9, 0, World.carvalho, TABUA)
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

return Quartos
