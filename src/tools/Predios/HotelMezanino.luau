--!strict
-- Mezanino do Hotel (VOX-29): galerias de vidro em volta do saguão. A oeste, academia, spa e
-- coworking; a leste, duas salas de reunião. Coordenadas do Hotel.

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
local TECIDO = Enum.Material.Fabric

local Mezanino = {}

local NORTE, SUL = -9, -1
local PAREDE, DESTAQUE, METAL = M.PAREDE, M.DESTAQUE, M.METAL
local GRAFITE = M.GRAFITE
local em, placa = P.em, M.placa
local vao = M.vao

local function galerias(o: Kit.Obra, y: number, teto: number)
	P.piso(o, -38, 63.5, NORTE, SUL, y, World.quartzo, MARMORE)
	P.piso(o, -38, -32, -30.5, NORTE, y, World.quartzo, MARMORE)
	P.piso(o, 32, 38, -30.5, NORTE, y, World.quartzo, MARMORE)
	-- guarda-corpo em volta do vazio; a escada do saguão chega em x de -31,4 a -25,4
	o:guarda("x", NORTE + 0.15, -25.2, 32, y, METAL)
	o:guarda("z", -32.1, -30.4, NORTE, y, METAL)
	o:guarda("z", 32.1, -30.4, NORTE, y, METAL)
	for _, x in { -28, 0, 28 } do
		o:luminaria(x, teto, -5, 8, 0.6, 20, 0.2)
	end
	for _, x in { -35, 35 } do
		o:luminaria(x, teto, -20, 0.6, 8, 20, 0.2)
	end
	for _, x in { -19.4, 21, 28 } do
		M.poltrona(em(o, x, y, -2.8), DESTAQUE)
	end
	Moveis.planta(em(o, 24.6, y, -2.8), 5.6)
	Moveis.planta(em(o, 35, y, -28.8), 6.5)
	Moveis.planta(em(o, -35, y, -28.8), 6.5)
	placa(o, "Salas de reunião", 22, y + 9.4, SUL - 0.4, 0, 8)
end

local function haltere(o: Kit.Obra)
	o:caixa("Suporte", -4, 4, 0, 1, -0.8, 0.8, GRAFITE)
	o:caixa("Suporte", -4, 4, 2.2, 2.6, -0.4, 0.8, GRAFITE)
	for i = 0, 5 do
		local x = -3.3 + i * 1.32
		for k, y in { 1, 2.6 } do
			local r = 0.3 + (i + k) % 3 * 0.08
			o:enfeite("Haltere", x - 0.45, x - 0.2, y, y + r * 2, -0.3, 0.3, World.preto)
			o:enfeite("Haltere", x + 0.2, x + 0.45, y, y + r * 2, -0.3, 0.3, World.preto)
			o:enfeite("Haltere", x - 0.2, x + 0.2, y + r - 0.1, y + r + 0.1, -0.1, 0.1, World.pedra)
		end
	end
end

local function supino(o: Kit.Obra)
	o:caixa("Banco", -0.8, 0.8, 1.2, 1.7, -3, 2.4, World.preto)
	o:enfeite("Pe", -0.6, 0.6, 0, 1.2, -2.6, 2, World.pedra)
	for _, s in { -1, 1 } do
		o:caixa("Suporte", s * 2 - 0.15, s * 2 + 0.15, 0, 4.4, 1.6, 1.9, World.pedra)
		o:disco("Anilha", s * 3.1, 4.4, 1.7, 2.2, 0.4, World.preto)
	end
	o:barra("Barra", Vector3.new(-3.9, 4.4, 1.75), Vector3.new(3.9, 4.4, 1.75), 0.2, 0.2, World.branco)
end

local function academia(o: Kit.Obra, y: number, teto: number)
	P.piso(o, -99.5, -64.3, -30.5, 20.5, y, World.cinza, Enum.Material.Rubber)
	local v = vao(-8, -2, y, 9)
	o:parede("z", -64, -30.5, 20.5, y, teto, 0.6, PAREDE, { v }, GRAFITE)
	M.portaDeVidro(o, "z", -64, v, true)
	placa(o, "Academia", -63.7, y + 10, -5, -90, 6)
	-- esteiras de frente para a rua
	for i = 0, 5 do
		H.esteira(em(o, -95 + i * 5, y, -25.6, 180))
	end
	o:ponto("academia_do_hotel", -82.5, y + 3, -19.6, 0)
	for i = 0, 2 do
		supino(em(o, -92 + i * 9, y, 13, 180))
	end
	haltere(em(o, -65.4, y, 9, 90))
	haltere(em(o, -65.4, y, 17.4 - 0.6, 90))
	-- colchonetes e bolas
	for i = 0, 3 do
		local cor = if i % 2 == 0 then DESTAQUE else World.pedra
		o:enfeite("Colchonete", -96 + i * 5, -93 + i * 5, y + 0.06, y + 0.2, -8, -1, cor, TECIDO)
	end
	H.bola(em(o, -75, y, -3), 2.6, World.ciano)
	H.bola(em(o, -72, y, -11), 2.2, World.pedra)
	-- espelho na parede de dentro
	local e = o:enfeite("Espelho", -64.45, -64.3, y + 1, y + 9, -28, -11, World.vidro, Style.Material.glass)
	e.Reflectance = 0.35
	for _, x in { -92, -80, -69 } do
		for _, z in { -20, -4, 12 } do
			o:luminaria(x, teto, z, 6, 0.6, 21, 0.22, true)
		end
	end
end

local function massagem(o: Kit.Obra)
	o:caixa("Maca", -1.6, 1.6, 0.4, 2.3, -3.2, 3.2, M.MADEIRA, Enum.Material.Wood)
	o:caixa("Colchao", -1.8, 1.8, 2.3, 2.9, -3.4, 3.4, World.branco)
	o:enfeite("Toalha", -1.85, 1.85, 2.9, 3, -3.4, -0.6, DESTAQUE, TECIDO)
	o:enfeite("Travesseiro", -0.9, 0.9, 2.9, 3.4, 2.1, 3.2, World.quartzo)
end

local function spa(o: Kit.Obra, y: number, teto: number)
	P.piso(o, -63.7, -17.3, SUL + 0.6, 20.5, y, M.MADEIRA, TABUA)
	local salas = { { -63.7, -48.2, "Massagem 1" }, { -47.6, -32.6, "Massagem 2" }, { -32, -17.3, "Sauna" } }
	local vaos = {}
	for _, s in salas do
		local meio = (s[1] :: number + s[2] :: number) / 2
		table.insert(vaos, vao(meio - 2, meio + 2, y))
	end
	o:parede("x", SUL + 0.3, -63.7, -17.3, y, teto, 0.6, PAREDE, vaos)
	for _, x in { -47.9, -32.3 } do
		o:parede("z", x, SUL + 0.6, 20.5, y, teto, 0.6, PAREDE)
	end
	for i, s in salas do
		local x0, x1 = s[1] :: number, s[2] :: number
		local meio = (x0 + x1) / 2
		M.porta(o, "x", SUL + 0.3, vaos[i])
		if i < 3 then
			placa(o, s[3] :: string, meio, y + 9.6, SUL - 0.05, 0, 6)
			massagem(em(o, meio, y, 11.4))
			o:ponto("massagem", meio + 3.6, y + 3, 11.4, 90)
			M.jardimVertical(em(o, meio, y, 20.5), 9, 1, 11)
			Moveis.planta(em(o, x0 + 1.8, y, 18), 5.6)
			o:caixa("Bancada", x1 - 1.6, x1 - 0.2, y, y + 2.8, 4, 9, M.MADEIRA, Enum.Material.Wood)
			for k = 0, 2 do
				o:enfeite(
					"Vela",
					x1 - 1.1,
					x1 - 0.7,
					y + 2.8,
					y + 3.3,
					5 + k * 1.3,
					5.4 + k * 1.3,
					World.betula,
					Style.Material.light
				)
			end
			o:luminaria(meio, teto, 9, 4, 0.6, 18, 0.14)
		else
			placa(o, "Sauna", meio, y + 9.6, SUL - 0.05, 0, 4)
			-- bancos de madeira em dois níveis e o forno com pedras
			for k = 0, 1 do
				o:caixa(
					"Banco",
					x0 + 0.6,
					x1 - 0.2,
					y,
					y + 1.6 + k * 1.6,
					14 + k * 3.2,
					17.2 + k * 3.2,
					M.MADEIRA,
					TABUA
				)
			end
			o:caixa("Forno", x0 + 0.8, x0 + 3.8, y, y + 2.8, 4, 7, World.preto)
			for k = 0, 3 do
				local x, z = x0 + 1.5 + k % 2 * 1.5, 4.8 + math.floor(k / 2) * 1.4
				o:enfeite("Pedra", x - 0.6, x + 0.6, y + 2.8, y + 3.5, z - 0.6, z + 0.6, World.pedra)
			end
			o:enfeite("Lambri", x0, x1, y, teto - 1, 20.3, 20.5, M.MADEIRA, TABUA)
			o:ponto("sauna", meio, y + 3, 10.4, 180)
			o:luminaria(meio, teto, 9, 3, 0.6, 16, 0.14)
		end
	end
end

local function coworking(o: Kit.Obra, y: number, teto: number)
	P.piso(o, -63.7, -38.3, -30.5, NORTE, y, World.cinzaClaro, TECIDO)
	P.piso(o, -63.7, -38, NORTE, SUL, y, World.quartzo, MARMORE)
	-- vidro para a galeria e para o corredor, com duas portas
	local a, b = vao(-22, -17, y, 9), vao(-54, -49, y, 9)
	M.vidraca(o, "z", -38, vao(-30.5, NORTE, y, teto - y), 4.4, { a })
	M.vidraca(o, "x", NORTE, vao(-63.7, -38, y, teto - y), 4.4, { b })
	Moveis.mesaDeReuniao(em(o, -51, y, -20.6), 12, 4.4, M.MADEIRA, M.CLARO)
	for _, x in { -58, -48 } do
		Moveis.escrivaninha(em(o, x, y, -28.2, 0), 6.4, M.MADEIRA)
	end
	Moveis.estante(em(o, -62.8, y, -20, -90), 8, 8, M.MADEIRA)
	Moveis.planta(em(o, -40.4, y, -28.6), 6.5)
	Moveis.planta(em(o, -61.6, y, -11.4), 6)
	placa(o, "Coworking", -46, y + 10, NORTE + 0.6, 180, 6)
	o:ponto("coworking", -43, y + 3, -15.4, 90)
	for _, x in { -57, -45 } do
		o:luminaria(x, teto, -20, 6, 0.6, 21, 0.22)
	end
	o:luminaria(-52, teto, -5, 8, 0.6, 18, 0.2)
end

-- Painel de pé com a TV, na frente da janela.
local function painelDeTv(o: Kit.Obra)
	o:caixa("Painel", -4.4, 4.4, 0, 9.4, -0.2, 0.2, GRAFITE)
	Moveis.tv(em(o, 0, 0, -0.2), 6.2, 7)
end

local function reunioes(o: Kit.Obra, y: number, teto: number)
	-- sala da frente: vidro para a galeria e para o corredor
	P.piso(o, 38.3, 63.5, -30.5, NORTE, y, World.cinzaClaro, TECIDO)
	local a = vao(-20, -15, y, 9)
	M.vidraca(o, "z", 38, vao(-30.5, NORTE, y, teto - y), 4.4, { a })
	M.vidraca(o, "x", NORTE, vao(38, 63.5, y, teto - y), 4.4)
	Moveis.mesaDeReuniao(em(o, 52, y, -21), 14, 5, M.MADEIRA, World.cinza)
	painelDeTv(em(o, 62.2, y, -21, 90))
	o:luminaria(52, teto, -21, 10, 0.6, 23, 0.24)
	placa(o, "Reunião 1", 38 - 0.4, y + 10, -17.5, 90, 5.6)
	o:ponto("sala_de_reuniao", 45, y + 3, -12.4, 0)
	-- sala dos fundos
	P.piso(o, 27.3, 63.5, SUL + 0.6, 20.5, y, World.cinzaClaro, TECIDO)
	P.piso(o, 17.3, 27, SUL, 20.5, y, World.quartzo, MARMORE)
	local b, c = vao(4, 9, y, 9), vao(44, 49, y, 9)
	M.vidraca(o, "z", 27, vao(SUL, 20.5, y, teto - y), 4.4, { b })
	M.vidraca(o, "x", SUL + 0.3, vao(27, 63.5, y, teto - y), 4.4, { c })
	Moveis.mesaDeReuniao(em(o, 47, y, 11.4), 18, 5, M.MADEIRA, World.cinza)
	painelDeTv(em(o, 62.2, y, 11.4, 90))
	placa(o, "Reunião 2", 40, y + 10, SUL - 0.2, 0, 5.6)
	o:ponto("sala_de_reuniao", 33, y + 3, 6.4, 180)
	for _, x in { 38, 54 } do
		o:luminaria(x, teto, 11, 6, 0.6, 21, 0.22)
	end
	Moveis.sofa(em(o, 22, y, 18.6), 7, M.CLARO)
	Moveis.mesaDeCentro(em(o, 22, y, 14.4), 4, 2.4)
	Moveis.quadro(em(o, 17.3, y, 8, -90), 6.4, 6, 3.4, 3)
	o:luminaria(22, teto, 10, 4, 0.6, 18, 0.2)
	o:luminaria(50, teto, -5, 8, 0.6, 18, 0.2)
end

function Mezanino.construir(o: Kit.Obra, y: number, teto: number)
	galerias(o:grupo("Galerias"), y, teto)
	academia(o:grupo("Academia"), y, teto)
	spa(o:grupo("Spa"), y, teto)
	coworking(o:grupo("Coworking"), y, teto)
	reunioes(o:grupo("Reunioes"), y, teto)
end

return Mezanino
