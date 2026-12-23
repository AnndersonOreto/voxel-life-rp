--!strict
-- Hotel (VOX-29): hotel moderno de cidade, na Rua do Hotel. Ocupa a quadra inteira.
--
--   Subsolo   garagem com 27 vagas (20 dos quartos e 7 de visitantes); rampa para a Rua Leste.
--   Térreo    saguão aberto de 2 andares, com a recepção de frente para a porta; restaurante e
--             cozinha a oeste; bar, gerência e banheiros a leste.
--   Mezanino  galerias em volta do saguão: academia, spa, coworking e salas de reunião.
--   3º andar  12 quartos econômicos (301 a 312) e o jardim suspenso.
--   4º andar  4 quartos executivos (401 a 404) e 2 suítes (405 e 406).
--   5º andar  suíte presidencial (501), 1 suíte (502) e o lounge executivo.
--   Terraço   Salão de Jogos e deck (HotelTerraco).
--
-- Coordenadas: o meio do lote "hotel" em (0, 0); z negativo = Rua do Hotel; x positivo =
-- leste. A quadra vai de x = -120,5 a 118 e de z = -75 a 131, com os dois cantos de trás
-- redondos. Fora do prédio: HotelPatio, HotelEventos. Peças e paleta: HotelMoveis.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Elevador = require(script.Parent.Elevador)
local Eventos = require(script.Parent.HotelEventos)
local Garagem = require(script.Parent.HotelGaragem)
local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Mezanino = require(script.Parent.HotelMezanino)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Patio = require(script.Parent.HotelPatio)
local Quartos = require(script.Parent.HotelQuartos)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local Terraco = require(script.Parent.HotelTerraco)
local Terreo = require(script.Parent.HotelTerreo)

local World = Style.World
local MARMORE = Enum.Material.Marble
local TABUA = Enum.Material.WoodPlanks
local TECIDO = Enum.Material.Fabric

local Hotel = {}

Hotel.NOME = M.NOME
Hotel.LARGURA = 230
Hotel.FUNDO = 142

local SUB = Garagem.Y
local PISO = 1
local MEZ = 15
local A3 = 29
local A4 = 42
local A5 = 55
local COB = 69
local LAJE = 1

Hotel.NIVEIS = { garagem = SUB, terreo = PISO, mezanino = MEZ, a3 = A3, a4 = A4, a5 = A5, terraco = COB }
Hotel.SUBSOLO = { Garagem.BURACO, Patio.BURACO_DA_RAMPA, Patio.BURACO }
Hotel.AGUA = { Patio.AGUA }
-- partes da quadra fora do lote de 230 x 142
Hotel.ALEM = { { -122, 119, 70, 131 }, { -122, -114, -76, 71 }, { 114, 119, -76, 71 } }

-- Paredes de fora: a torre vai de x = -64 a 64; a base, de -100 a 64. z = -31 (frente) e 21
-- (fundos). O núcleo (escada e elevadores) fica entre x = ±17, atrás do corredor (z de -9 a -1).
local X, XO, ZF, ZT, C = 64, -100, -31, 21, 17
local NORTE, SUL = -9, -1
local ESCADA = { 3.5, 16.7, 3.5, 20.5 }
local VAZIO = { -32, 32, ZF + 0.5, NORTE } -- o saguão, aberto até o teto do mezanino
local ELEVADORES = { -8.9, -1.1 }

local PAREDE, DESTAQUE, METAL = M.PAREDE, M.DESTAQUE, M.METAL
local BRANCO, GRAFITE = M.BRANCO, M.GRAFITE
local em, lados, placa = P.em, P.lados, M.placa
local vao, porta, vidraca = M.vao, M.porta, M.vidraca

---------------------------------------------------------------------------------------------
-- Casca

local function base(o: Kit.Obra)
	o:laje("Base", XO - 0.5, X + 0.5, ZF - 0.5, ZT + 0.5, -1, PISO, World.cinzaClaro, { ESCADA })
	o:laje("Laje", XO + 0.5, X - 0.5, ZF + 0.5, ZT - 0.5, MEZ - LAJE, MEZ, BRANCO, { ESCADA, VAZIO })
	local y1 = A3 - LAJE

	-- frente: restaurante e academia a oeste, saguão no meio, gerência e reuniões a leste
	local frente = {
		vao(-98, -66, PISO + 1, 11),
		vao(-62, -34, PISO + 1, 11),
		vao(-98, -66, MEZ + 2, 9),
		vao(-62, -34, MEZ + 2, 9),
		vao(-30, 30, PISO, 25.6),
		vao(33.4, 44.6, PISO + 7.4, 3.4),
		vao(47.5, 61.5, PISO + 1, 11),
		vao(40, 61.5, MEZ + 2, 9),
	}
	o:parede("x", ZF, XO - 0.5, X + 0.5, PISO, y1, 1, GRAFITE, frente, PAREDE)
	local entrada = vao(-5, 5, PISO, 9.4)
	for i, v in frente do
		if i ~= 5 then
			vidraca(o, "x", ZF, v)
		end
	end
	vidraca(o, "x", ZF, frente[5], 5, { entrada })
	o:enfeite("Montante", -30, 30, MEZ - 0.6, MEZ - 0.2, ZF - 0.35, ZF + 0.35, METAL)
	M.portaDeVidro(o, "x", ZF, entrada)

	-- lados
	local terraco = vao(-8, -2, PISO, 9)
	local oeste = { vao(-29, -10, PISO + 1, 11), vao(1, 19, PISO + 1, 11), vao(-28, 18, MEZ + 2, 9) }
	local w = table.clone(oeste)
	table.insert(w, terraco)
	o:parede("z", XO, ZF + 0.5, ZT - 0.5, PISO, y1, 1, GRAFITE, w, PAREDE)
	for _, v in oeste do
		vidraca(o, "z", XO, v)
	end
	M.portaDeVidro(o, "z", XO, terraco)
	local leste = {
		vao(-28, -12, PISO + 1, 11),
		vao(-8, -2, PISO + 1, 11),
		vao(1, 19, PISO + 1, 11),
		vao(-28, -12, MEZ + 2, 9),
		vao(-8, -2, MEZ + 2, 9),
		vao(2, 19, MEZ + 2, 9),
	}
	o:parede("z", X, ZF + 0.5, ZT - 0.5, PISO, y1, 1, PAREDE, leste, GRAFITE)
	for _, v in leste do
		vidraca(o, "z", X, v)
	end

	-- fundos: passagem para o centro de eventos, serviço, piscina e bar
	local eventos, servico = vao(-84, -76, PISO, 9.4), vao(-26, -22, PISO)
	local piscina, doBar = vao(18.4, 24.6, PISO, 9.4), vao(43, 49.4, PISO, 9.4)
	local tras = {
		vao(-98, -87, PISO + 1, 11),
		vao(-73, -35, PISO + 1, 11),
		vao(28.4, 41.4, PISO + 1, 11),
		vao(51, 61.5, PISO + 1, 11),
		vao(-98, -66, MEZ + 2, 9),
		vao(29, 61.5, MEZ + 2, 9),
	}
	local t = table.clone(tras)
	for _, v in { eventos, servico, piscina, doBar } do
		table.insert(t, v)
	end
	o:parede("x", ZT, XO - 0.5, X + 0.5, PISO, y1, 1, PAREDE, t, GRAFITE)
	for _, v in tras do
		vidraca(o, "x", ZT, v)
	end
	porta(o, "x", ZT, servico, true)
	for _, v in { eventos, piscina, doBar } do
		M.portaDeVidro(o, "x", ZT, v, true)
	end

	-- ripas de madeira na parte fechada da frente e faixa branca em cima da base
	for i = 0, 11 do
		local x = 33.2 + i * 1.1
		o:enfeite("Ripa", x - 0.2, x + 0.2, MEZ - 0.6, A3 - 1.4, ZF - 0.9, ZF - 0.5, M.MADEIRA, Enum.Material.Wood)
	end
	for _, y in { PISO, MEZ - 1 } do
		o:enfeite("Faixa", XO - 0.8, -30.4, y - 0.2, y + 0.5, ZF - 0.8, ZF - 0.5, BRANCO)
		o:enfeite("Faixa", 30.4, X + 0.8, y - 0.2, y + 0.5, ZF - 0.8, ZF - 0.5, BRANCO)
	end
	-- jardim vertical nas pontas da frente
	M.jardimVertical(em(o, 63, 0, ZF - 0.5), 2.6, PISO + 0.6, MEZ - 1.4)
	M.jardimVertical(em(o, -64, 0, ZF - 0.5), 3.4, PISO + 0.6, A3 - 2)
end

-- Sacada de vidro, encaixada na moldura branca da torre. `s` -1: frente; 1: fundos.
local function sacada(o: Kit.Obra, x0: number, x1: number, y: number, s: number)
	local parede = if s < 0 then ZF - 0.5 else ZT + 0.5
	local z0, z1 = lados(1, parede, parede + s * 5.6)
	o:caixa("Sacada", x0, x1, y - LAJE, y, z0, z1, BRANCO)
	o:enfeite("Deck", x0 + 0.2, x1 - 0.2, y, y + 0.06, z0 + 0.1, z1 - 0.1, M.MADEIRA, TABUA)
	o:guarda("x", parede + s * 5.4, x0, x1, y, METAL)
	for _, x in { x0 + 0.1, x1 - 0.1 } do
		o:guarda("z", x, math.min(z0, z1) + 0.2, math.max(z0, z1) - 0.3, y, METAL)
	end
	for _, x in { x0 + 3, x1 - 3 } do
		o:caixa("Floreira", x - 2, x + 2, y, y + 1.4, parede + s * 4.4 - 0.7, parede + s * 4.4 + 0.7, GRAFITE)
		o:enfeite(
			"Folhagem",
			x - 1.8,
			x + 1.8,
			y + 1.4,
			y + 2.6,
			parede + s * 4.4 - 0.55,
			parede + s * 4.4 + 0.55,
			M.VERDES[1],
			Enum.Material.Grass
		)
	end
end

-- Portas da sacada, no vidro: { andar = { frente = {...}, tras = {...} } }.
local PORTAS = {
	[A4] = { frente = { { 50.8, 55 } }, tras = { { 50.8, 55 } } },
	[A5] = { frente = { { -36, -31 }, { 50.8, 55 } }, tras = { { -36, -31 }, { 37, 42 } } },
}

local function torre(o: Kit.Obra)
	-- telhado da base (oeste) e piso do 3º andar
	o:laje("Laje", XO - 0.5, X + 1.6, ZF - 0.5, ZT + 0.5, A3 - LAJE, A3, BRANCO, { ESCADA })
	for _, y in { A4, A5 } do
		o:laje("Laje", -X + 0.5, X - 0.5, ZF + 0.5, ZT - 0.5, y - LAJE, y, BRANCO, { ESCADA })
	end
	o:laje("Laje", -X - 1.6, X + 1.6, ZF - 6.8, ZT + 6.8, COB - LAJE, COB, BRANCO, { ESCADA })

	-- moldura branca: embaixo, dos lados e em cima, com a torre de vidro recuada dentro dela
	for _, z in { { ZF - 6.8, ZF - 0.5 }, { ZT + 0.5, ZT + 6.8 } } do
		o:caixa("Moldura", -X - 1.6, X + 1.6, A3 - 1.8, A3, z[1], z[2], BRANCO)
		o:caixa("Moldura", -X - 1.6, X + 1.6, COB - 2.4, COB - LAJE, z[1], z[2], BRANCO)
		for _, s in { -1, 1 } do
			local a, b = lados(s, X, X + 1.6)
			o:caixa("Moldura", a, b, A3, COB - 2.4, z[1], z[2], BRANCO)
		end
		o:enfeite("Forro", -X, X, COB - 2.6, COB - 2.4, z[1] + 0.3, z[2] - 0.1, M.MADEIRA, TABUA)
		o:enfeite("Forro", -X, X, A3 - 2, A3 - 1.8, z[1] + 0.3, z[2] - 0.1, M.MADEIRA, TABUA)
	end

	for i, y in { A3, A4, A5 } do
		local y1 = if y == A5 then COB - LAJE else y + 13
		local topo = y1 - 1.2
		local p = PORTAS[y]
		for lado, z in { frente = ZF, tras = ZT } do
			for _, s in { -1, 1 } do
				local a, b = lados(s, 17.3, 63.4)
				local portas = {}
				for _, d in if p then p[lado] else {} do
					if d[1] > a and d[2] < b then
						table.insert(portas, vao(d[1], d[2], y, 8.6))
					end
				end
				-- vidro do piso ao teto
				vidraca(o, "x", z, vao(a, b, y, topo - y), 3.84, portas)
				for _, d in portas do
					-- folha de correr, aberta para o lado
					local f = z + (if z < 0 then -0.35 else 0.35)
					o:vidro(d[2] + 0.2, d[2] + 4, y + 0.2, y + 8.4, f - 0.08, f + 0.08).Name = "PortaDeCorrer"
				end
			end
		end
		for _, z in { ZF, ZT } do
			o:caixa("Verga", -X - 0.5, X + 0.5, topo, y1, z - 0.5, z + 0.5, GRAFITE)
			local f0, f1 = lados(if z < 0 then -1 else 1, math.abs(z) + 0.5, math.abs(z) + 0.8)
			o:enfeite("Faixa", -X, X, topo, y1 + 0.2, f0, f1, BRANCO)
			for _, s in { -1, 1 } do
				local a, b = lados(s, 63.4, X + 0.5)
				o:caixa("Parede", a, b, y, topo, z - 0.5, z + 0.5, GRAFITE)
				a, b = lados(s, 16.7, 17.3)
				o:caixa("Parede", a, b, y, topo, z - 0.5, z + 0.5, GRAFITE)
			end
			-- brises verticais desencontrados de um andar para o outro
			for k = 0, 11 do
				for _, s in { -1, 1 } do
					local x = s * (19.2 + k * 3.84)
					local livre = (k * 5 + i * 3) % 4 ~= 0
					for _, q in if p then p[if z < 0 then "frente" else "tras"] else {} do
						if x > q[1] - 1 and x < q[2] + 5 then
							livre = false
						end
					end
					if livre then
						local b0, b1 = lados(if z < 0 then -1 else 1, math.abs(z) + 0.4, math.abs(z) + 1.7)
						o:enfeite("Brise", x - 0.14, x + 0.14, y, topo, b0, b1, M.MADEIRA, Enum.Material.Wood)
					end
				end
			end
		end
		-- meio da frente: vidro do hall; meio dos fundos: jardim vertical na parede da escada
		vidraca(o, "x", ZF, vao(-16.7, 16.7, y, topo - y), 4.2)
		local janelinha = vao(7.6, 12.6, y + 6.4, 4.6)
		o:parede("x", ZT, -16.7, 16.7, y, topo, 1, PAREDE, { janelinha }, GRAFITE)
		vidraca(o, "x", ZT, janelinha, 2.5)
		-- pontas do corredor; no 3º andar, a oeste, a porta do jardim suspenso
		for _, s in { -1, 1 } do
			local cor, outra = GRAFITE, PAREDE
			if s == 1 then
				cor, outra = PAREDE, GRAFITE
			end
			local ponta = vao(NORTE + 1, SUL - 1, y + 1.6, 8.4)
			local jardim = s == -1 and y == A3
			if jardim then
				ponta = vao(NORTE + 1, SUL - 1, y, 8.8)
			end
			local vaos = { ponta }
			if s == -1 and y == A5 then
				-- a suíte presidencial tem janelas para o oeste
				vaos = { vao(-28, -13, y + 1.6, 8.4), vao(7, 18, y + 1.6, 8.4) }
			end
			o:parede("z", s * X, ZF + 0.5, ZT - 0.5, y, y1, 1, cor, vaos, outra)
			if jardim then
				M.portaDeVidro(o, "z", -X, ponta, true)
			else
				for _, v in vaos do
					vidraca(o, "z", s * X, v, 3.6)
				end
			end
		end
	end
	M.jardimVertical(em(o, -5.6, 0, ZT + 0.5, 180), 21, A3 + 0.2, COB - 3)
	M.jardimVertical(em(o, X + 0.5, 0, 9, -90), 17, A3 + 0.2, COB - 2)
	M.jardimVertical(em(o, -X - 0.5, 0, 9.4, 90), 14, A3 + 0.2, A5 - 2)

	-- sacadas das suítes e da presidencial
	for _, s in { -1, 1 } do
		sacada(o, 17.6, 63.4, A4, s)
		sacada(o, -63.4, -17.6, A5, s)
		sacada(o, 17.6, 63.4, A5, s)
	end
end

-- Jardim suspenso em cima da base, a oeste: sai do corredor do 3º andar.
local function jardimSuspenso(o: Kit.Obra)
	local y = A3
	o:enfeite("Deck", -99.9, -64.5, y, y + 0.07, ZF, ZT, World.cinzaClaro, Enum.Material.Pavement)
	o:enfeite("Deck", -82, -64.5, y + 0.02, y + 0.12, -9, -1, M.MADEIRA, TABUA)
	o:guarda("x", ZF + 0.1, -100, -65.8, y, METAL)
	o:guarda("x", ZT - 0.1, -100, -65.8, y, METAL)
	o:guarda("z", -100, ZF + 0.2, ZT - 0.2, y, METAL)
	for _, z in { { ZF + 1, ZF + 5 }, { ZT - 5, ZT - 1 } } do
		o:caixa("Floreira", -98.6, -67, y, y + 1.6, z[1], z[2], BRANCO)
		for i = 0, 7 do
			local x = -98.2 + i * 3.9
			local h = 2.6 + (i * 5) % 4 * 0.5
			o:enfeite(
				"Folhagem",
				x,
				x + 3.4,
				y + 1.6,
				y + h,
				z[1] + 0.3,
				z[2] - 0.3,
				M.VERDES[i % 3 + 1],
				Enum.Material.Grass
			)
		end
	end
	for _, p in { { -92, -18 }, { -92, 8 }, { -73, -19 }, { -73, 9 } } do
		M.jardineira(em(o, p[1], y, p[2]), 6, 13, 8)
	end
	Moveis.sofa(em(o, -82.4, y, -13.4, 180), 8, M.CLARO)
	Moveis.sofa(em(o, -82.4, y, 3.4), 8, M.CLARO)
	Moveis.mesaDeCentro(em(o, -88.6, y, -5, 90), 5, 2.6)
	M.poltrona(em(o, -93, y, -5, -90), DESTAQUE)
	o:ponto("jardim_suspenso", -78, y + 3, -5, 90)
	for _, z in { -12, 2 } do
		Moveis.poste(em(o, -67, y, z), 8)
	end
end

---------------------------------------------------------------------------------------------
-- Escada, elevadores e sala de serviço de cada andar

local function escada(o: Kit.Obra, y0: number, y1: number, cheia: boolean)
	local ym = (y0 + y1) / 2
	local fundo = if cheia then y0 else nil
	o:lance(3.5, 9.8, 3.5, 15.3, y0, ym, fundo, BRANCO, GRAFITE)
	o:lance(10.4, 16.7, 15.3, 3.5, ym, y1, fundo, BRANCO, GRAFITE)
	o:caixa("Patamar", 3.5, 16.7, if cheia then y0 else ym - 0.8, ym, 15.3, 20.5, BRANCO)
	o:caixa("Divisa", 9.8, 10.4, y0, y1 + 3.4, 4.4, 15.3, PAREDE)
	o:enfeite("Corrimao", 9.6, 10.6, y1 + 3.4, y1 + 3.7, 4.3, 15.4, METAL)
	o:luminaria(10.1, ym + 6.4, 19.6, 5, 0.9, 17, 0.25)
end

local function nucleo(o: Kit.Obra)
	local g = o:grupo("Nucleo")
	local andares = { SUB, PISO, MEZ, A3, A4, A5, COB }
	local servicos = { "Máquinas", "Malas", "Rouparia", "Rouparia", "Rouparia", "Rouparia", "Depósito" }
	for i, y in andares do
		local teto = if y == COB then COB + 13 else andares[i + 1] - (if y == SUB then 2 else LAJE)
		if y ~= COB then
			escada(g:grupo("Escada"), y, andares[i + 1], i == 1)
		else
			-- no terraço não há lance subindo: guarda-corpo no vão
			g:guarda("x", 3.7, 3.5, 9.8, y, METAL)
		end
		g:parede("z", -C, SUL, ZT - 0.5, y, teto, 0.6, PAREDE)
		g:parede("z", C, SUL, ZT - 0.5, y, teto, 0.6, PAREDE)
		g:parede("z", 3.1, SUL, ZT - 0.5, y, teto, 0.6, PAREDE)
		-- frente: passagem de serviço, dois elevadores e a escada
		local servico = vao(-16.6, -13.2, y)
		g:parede("x", SUL + 0.3, -C + 0.3, -12.7, y, teto, 0.6, PAREDE, { servico })
		porta(g, "x", SUL + 0.3, servico)
		g:caixa("Parede", -5.1, -4.9, y, teto, SUL, SUL + 0.6, PAREDE)
		g:caixa("Verga", 3.4, 16.7, y + 9.4, teto, SUL, SUL + 0.6, PAREDE)
		placa(g, "Escada", 10, y + 10.4, SUL - 0.05, 0, 6)
		-- sala de serviço atrás dos elevadores
		P.piso(g, -16.7, -12.7, SUL + 0.6, 6, y, World.cinzaClaro, MARMORE)
		P.piso(g, -16.7, 2.8, 6, ZT - 0.5, y, World.cinzaClaro, MARMORE)
		placa(g, servicos[i], -14.9, y + 9.6, SUL - 0.05, 0, 3.6)
		g:luminaria(-7, teto, 13, 6, 0.9, 20, 0.25)
		if y == SUB then
			for k = 0, 2 do
				g:caixa("Boiler", -14 + k * 5, -10.4 + k * 5, y, y + 6, 15.6, 19.6, World.pedra)
				g:enfeite("Cano", -12.4 + k * 5, -12 + k * 5, y + 6, teto, 17.4, 17.8, World.terracota)
			end
		else
			H.armario(em(g, -12.6, y, ZT - 1.4), 6.6, 8)
			H.armario(em(g, -5.6, y, ZT - 1.4), 6.6, 8)
			if y == PISO or y == COB then
				for k = 0, 2 do
					local cor = ({ World.azul, World.cinza, World.marrom })[k + 1]
					g:caixa("Mala", 0.4, 2.4, y, y + 2.4 + k * 0.5, 8 + k * 3.2, 10.4 + k * 3.2, cor)
				end
			else
				for k = 0, 2 do
					g:caixa("Lavadora", -0.2, 2.7, y, y + 3.6, 7.4 + k * 3.4, 10.4 + k * 3.4, World.branco)
					em(g, -0.2, y, 8.9 + k * 3.4, 90):disco("Tampa", 0, 2, -0.05, 2, 0.12, World.vidroEscuro)
				end
			end
		end
	end
	local lista = {
		{ nome = "Garagem", sigla = "G", y = SUB, teto = -1 },
		{ nome = "Recepção", sigla = "T", y = PISO, teto = MEZ - LAJE },
		{ nome = "Academia e spa", sigla = "2", y = MEZ, teto = A3 - LAJE },
		{ nome = "Quartos 301 a 312", sigla = "3", y = A3, teto = A4 - LAJE },
		{ nome = "Quartos 401 a 406", sigla = "4", y = A4, teto = A5 - LAJE },
		{ nome = "Presidencial", sigla = "5", y = A5, teto = COB - LAJE },
		{ nome = "Salão de Jogos", sigla = "S", y = COB, teto = COB + 13 },
	}
	for i, x in ELEVADORES do
		Elevador.construir(em(g, x, 0, SUL + Elevador.FUNDO / 2), `Hotel {i}`, lista, PAREDE)
	end
end

---------------------------------------------------------------------------------------------
-- Andares dos quartos

type Tipo = "economico" | "executivo" | "suite"
type Quarto = { numero: number, tipo: Tipo, x: number, s: number, frente: boolean }

local TIPOS = {
	economico = { m = 7.5, porta = Quartos.PORTA_ECONOMICO },
	executivo = { m = 11.35, porta = Quartos.PORTA },
	suite = { m = 23.1, porta = Quartos.PORTA_SUITE },
}
local MEIOS = { economico = { 24.8, 40.4, 56 }, executivo = { 28.65, 52.15 }, suite = { 40.4 } }

-- Quartos de uma ala (s = -1 oeste, 1 leste) e de um lado do corredor, de oeste para leste.
local function ala(lista: { Quarto }, tipo: Tipo, s: number, frente: boolean, primeiro: number)
	local xs = {}
	for _, x in MEIOS[tipo] do
		table.insert(xs, s * x)
	end
	table.sort(xs)
	for i, x in xs do
		-- a porta da suíte fica perto do elevador; as outras, para o lado de fora
		local lado = if tipo == "suite" then -s else s
		table.insert(lista, {
			numero = primeiro + i - 1,
			tipo = tipo,
			x = x,
			s = lado * (if frente then 1 else -1),
			frente = frente,
		})
	end
end

local function hall(o: Kit.Obra, y: number, teto: number, titulo: string, variante: number)
	P.piso(o, -16.7, 16.7, -30.5, NORTE, y, World.quartzo, MARMORE)
	Moveis.tapete(em(o, 0, y, -20), 16, 11, DESTAQUE)
	Moveis.mesaDeCentro(em(o, 0, y, -20.4), 5, 2.6)
	Moveis.sofa(em(o, 0, y, -15.8), 8, M.CLARO)
	M.poltrona(em(o, -6, y, -20.4, -90), DESTAQUE)
	M.poltrona(em(o, 6, y, -20.4, 90), DESTAQUE)
	for _, x in { -14.4, 14.4 } do
		Moveis.planta(em(o, x, y, -28.4), 7)
	end
	M.jardimVertical(em(o, -16.7, y, -19.6, -90), 12, 1.4, teto - y - 1.4)
	Moveis.quadro(em(o, 16.7, y, -22.6, 90), 6.4, 6, 3.4, variante)
	H.maquina(em(o, 15.2, y, -13.4, 90), World.cinza)
	em(o, 0, y + 10.6, NORTE, 180):letreiro(titulo, 0, 0, 0, 15, 1.5, M.GRAFITE, World.quartzo)
	for _, x in { -6, 6 } do
		o:enfeite("Tirante", x - 0.08, x + 0.08, y + 11.3, teto, NORTE + 0.1, NORTE + 0.3, METAL)
	end
	o:luminaria(0, teto, -20, 6, 3, 22, 0.2)
	o:luminaria(0, teto, -5, 8, 1, 18, 0.18)
end

-- `alas`: quais lados do corredor existem neste andar (o 5º não tem o corredor do oeste).
local function andar(o: Kit.Obra, y: number, teto: number, lista: { Quarto }, alas: { number })
	local h = teto - y
	local x0 = if alas[1] == -1 then -63.5 else -16.7
	P.piso(o, x0, 63.5, NORTE, SUL, y, World.quartzo, MARMORE)
	o:enfeite("Passadeira", x0 + 0.5, 63, y + 0.06, y + 0.12, -7.6, -2.4, World.cinzaClaro, TECIDO)
	for _, z in { -7.6, -2.6 } do
		o:enfeite("Passadeira", x0 + 0.5, 63, y + 0.08, y + 0.14, z, z + 0.2, DESTAQUE, TECIDO)
	end

	local norte: { Kit.Vao }, sul: { Kit.Vao } = {}, {}
	for _, q in lista do
		local tipo = TIPOS[q.tipo]
		local sinal = q.s * (if q.frente then 1 else -1) -- no quarto dos fundos, x é ao contrário
		local v = vao(q.x + sinal * tipo.porta[1], q.x + sinal * tipo.porta[2], y)
		table.insert(if q.frente then norte else sul, v)
		local quarto = o:grupo(`Quarto{q.numero}`)
		quarto.pai:SetAttribute("TipoDeQuarto", q.tipo)
		local c = if q.frente then em(quarto, q.x, y, NORTE - 0.3) else em(quarto, q.x, y, SUL + 0.3, 180)
		if q.tipo == "suite" then
			Quartos.suite(c, tipo.m, q.s, q.numero, h)
		elseif q.tipo == "executivo" then
			Quartos.executivo(c, tipo.m, q.s, q.numero, h)
		else
			Quartos.economico(c, tipo.m, q.s, q.numero, h)
		end
		porta(quarto, "x", if q.frente then NORTE else SUL, v, q.frente)
		local px, pz = v[2] + 1.7, if q.frente then NORTE + 0.3 else SUL - 0.3
		em(o, px, y + 5.6, pz, if q.frente then 180 else 0):letreiro(
			tostring(q.numero),
			0,
			0,
			0,
			2.2,
			1.2,
			M.GRAFITE,
			World.quartzo
		)
		-- divisória com o quarto do lado (a leste dele)
		local borda = q.x + tipo.m + 0.3
		if math.abs(borda) > C + 1 and math.abs(borda) < 62 then
			if q.frente then
				o:parede("z", borda, -30.5, NORTE - 0.3, y, teto, 0.6, PAREDE)
			else
				o:parede("z", borda, SUL + 0.3, 20.5, y, teto, 0.6, PAREDE)
			end
		end
	end
	return norte, sul
end

local function corredor(o: Kit.Obra, y: number, teto: number, norte: { Kit.Vao }, sul: { Kit.Vao }, alas: { number })
	for _, s in alas do
		local a, b = lados(s, C, X - 0.5)
		o:parede("x", NORTE, a, b, y, teto, 0.6, PAREDE, norte)
		o:parede("x", SUL, a, b, y, teto, 0.6, PAREDE, sul)
		for _, x in { 24, 40.5, 57 } do
			o:luminaria(s * x, teto, -5, 5, 0.6, 17, 0.17)
		end
	end
	for _, s in { -1, 1 } do
		o:parede("z", s * C, -30.5, NORTE - 0.3, y, teto, 0.6, PAREDE)
	end
end

local function quartos(o: Kit.Obra)
	local ambos = { -1, 1 }
	-- 3º: econômicos
	local a = o:grupo("Andar3")
	local lista: { Quarto } = {}
	ala(lista, "economico", -1, true, 301)
	ala(lista, "economico", 1, true, 304)
	ala(lista, "economico", -1, false, 307)
	ala(lista, "economico", 1, false, 310)
	local norte, sul = andar(a, A3, A4 - LAJE, lista, ambos)
	corredor(a, A3, A4 - LAJE, norte, sul, ambos)
	hall(a, A3, A4 - LAJE, "Quartos 301 a 312", 1)

	-- 4º: executivos a oeste, suítes a leste
	a = o:grupo("Andar4")
	lista = {}
	ala(lista, "executivo", -1, true, 401)
	ala(lista, "executivo", -1, false, 403)
	ala(lista, "suite", 1, true, 405)
	ala(lista, "suite", 1, false, 406)
	norte, sul = andar(a, A4, A5 - LAJE, lista, ambos)
	corredor(a, A4, A5 - LAJE, norte, sul, ambos)
	hall(a, A4, A5 - LAJE, "Quartos 401 a 406", 2)

	-- 5º: presidencial (toda a ala oeste), uma suíte e o lounge
	a = o:grupo("Andar5")
	lista = {}
	ala(lista, "suite", 1, true, 502)
	local teto = COB - LAJE
	norte, sul = andar(a, A5, teto, lista, { 1 })
	local lounge = vao(19, 25.4, A5, 9)
	table.insert(sul, lounge)
	corredor(a, A5, teto, norte, sul, { 1 })
	M.portaDeVidro(a, "x", SUL, lounge)
	Quartos.lounge(em(a:grupo("LoungeExecutivo"), 0, A5, 0), teto - A5)
	hall(a, A5, teto, "Suíte Presidencial e 502", 3)
	local dupla = vao(-8.2, -1.8, A5, 9)
	a:parede("z", -C, NORTE - 0.3, SUL, A5, teto, 0.6, PAREDE, { dupla })
	local g = a:grupo("Quarto501")
	g.pai:SetAttribute("TipoDeQuarto", "presidencial")
	porta(g, "z", -C, dupla, true)
	em(a, -16.7, A5 + 10.6, -5, -90):letreiro("PRESIDENCIAL  501", 0, 0, 0, 7.6, 1.3, M.GRAFITE, World.quartzo)
	Quartos.presidencial(em(g, 0, A5, 0), 501, teto - A5)
end

function Hotel.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	Garagem.construir(o:grupo("Garagem"))
	local f = o:grupo("Fachada")
	base(f)
	torre(f)
	jardimSuspenso(o:grupo("JardimSuspenso"))
	nucleo(o)
	Terreo.construir(o:grupo("Terreo"), PISO, MEZ - LAJE, A3 - LAJE)
	Mezanino.construir(o:grupo("Mezanino"), MEZ, A3 - LAJE)
	quartos(o)
	Terraco.construir(o:grupo("Terraco"), COB, Hotel.NOME)
	Eventos.construir(o:grupo("Eventos"))
	Patio.construir(o:grupo("Patio"), Hotel.NOME)
end

return Hotel
