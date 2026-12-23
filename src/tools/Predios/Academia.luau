--!strict
-- Academia (VOX-29): grafite, vidro e laranja, na Rua do Comércio, com a praça de treino do
-- lado de fora.
--
--   Térreo     recepção com catracas; esteiras e bicicletas de frente para a rua; musculação
--              (supino, agachamento, cabos, leg press, puxada, halteres); bar de shakes e
--              vestiários.
--   2º andar   ringue e sacos de boxe, dança e yoga, spinning, avaliação física, gerência e
--              descanso.
--
-- Coordenadas: o meio do lote "academia" (64 x 60) em (0, 0); z negativo = Rua do Comércio;
-- x positivo = praça de treino (AcademiaPraca); x negativo = estacionamento do Mercado.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local A = require(script.Parent.AcademiaMoveis)
local Elevador = require(script.Parent.Elevador)
local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Praca = require(script.Parent.AcademiaPraca)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local MARMORE = Enum.Material.Marble
local TABUA = Enum.Material.WoodPlanks
local LENHO = Enum.Material.Wood
local BORRACHA = Enum.Material.Rubber

local Academia = {}

Academia.LARGURA = 64
Academia.FUNDO = 60
Academia.ALEM = Praca.ALEM

local PISO, A2, COB = 0.3, 14.3, 28.3
local LAJE = 1
Academia.NIVEIS = { terreo = PISO, a2 = A2 }

local X, ZF, ZT = 31, -24, 28
-- núcleo (elevador, escada, banheiro) no canto do fundo, do lado da praça
local NX, NZ, NF = 12, 11, 27.5
local ESCADA = { 20.7, 30.5, NZ + 0.3, NF }
Academia.ELEVADOR = { x = 16.2, z = NZ - 1.6 }
Academia.ESCADA = { x = 28.2, z = NZ - 1.6 }

local em = P.em
local vao, porta, vidraca = M.vao, M.porta, M.vidraca
local LARANJA, GRAFITE, PAREDE, MADEIRA, placa = A.LARANJA, A.GRAFITE, A.PAREDE, A.MADEIRA, A.placa

---------------------------------------------------------------------------------------------
-- Casca

local function casca(o: Kit.Obra)
	o:laje("Base", -X - 0.5, X + 0.5, ZF - 0.5, ZT + 0.5, -1, PISO, World.cinzaClaro)
	o:laje("Laje", -X + 0.5, X - 0.5, ZF + 0.5, ZT - 0.5, A2 - LAJE, A2, World.quartzo, { ESCADA })
	o:laje("Telhado", -X - 0.5, X + 0.5, ZF - 0.5, ZT + 0.5, COB - LAJE, COB, World.quartzo)
	for i, y in { PISO, A2 } do
		local y1 = if i == 1 then A2 else COB - LAJE
		local p = y + 0.8
		-- frente (rua): vidro de ponta a ponta
		local f = if i == 1
			then { vao(-29.4, -6, p, 10.4), vao(-4, 4, y, 9.2), vao(6, 29.4, p, 10.4) }
			else { vao(-29.4, 29.4, p, 10.4) }
		o:parede("x", ZF, -X - 0.5, X + 0.5, y, y1, 1, GRAFITE, f, PAREDE)
		for k, v in f do
			if i == 1 and k == 2 then
				M.portaDeVidro(o, "x", ZF, v)
			else
				vidraca(o, "x", ZF, v, 4.8)
			end
		end
		-- lado do estacionamento: janelas altas
		local n = { vao(-22.6, -8, y + 4, 7), vao(-4, 9.6, y + 4, 7) }
		o:parede("z", -X, ZF + 0.5, ZT - 0.5, y, y1, 1, GRAFITE, n, PAREDE)
		for _, v in n do
			vidraca(o, "z", -X, v, 4.8)
		end
		-- lado da praça: vidro e, embaixo, a porta para o treino ao ar livre
		local s = { vao(-22.6, -4, p, 10.4) }
		local saida = vao(0, 7, y, 9)
		if i == 1 then
			table.insert(s, saida)
		else
			table.insert(s, vao(-2.6, 9, p, 10.4))
		end
		o:parede("z", X, ZF + 0.5, ZT - 0.5, y, y1, 1, PAREDE, s, GRAFITE)
		for k, v in s do
			if i == 1 and k == 2 then
				M.portaDeVidro(o, "z", X, v, true)
			else
				vidraca(o, "z", X, v, 4.8)
			end
		end
		-- fundos
		local t = { vao(-9.4, 9.4, y + 2, 8) }
		if i == 2 then
			table.insert(t, vao(-28, -14, y + 3, 6.4))
		end
		o:parede("x", ZT, -X - 0.5, X + 0.5, y, y1, 1, PAREDE, t, GRAFITE)
		for _, v in t do
			vidraca(o, "x", ZT, v, 4.7)
		end
	end
	-- faixa grafite entre os andares e lâminas laranja que sobem a fachada
	o:enfeite("Faixa", -X - 1.2, X + 1.2, 12, 14.6, ZF - 1.4, ZF - 0.5, GRAFITE)
	for _, x in { -30.6, -18, 18, 30.6 } do
		o:caixa("Lamina", x - 0.4, x + 0.4, 0, COB + 2.6, ZF - 2, ZF - 0.5, LARANJA)
	end
	o:letreiro("ACADEMIA VOXEL", 0, 13.3, ZF - 1.4, 30, 2.2, GRAFITE, World.quartzo)
	-- painel com o halter gigante no alto
	o:caixa("Painel", -12, 12, COB - 2.4, COB + 7, ZF - 1.4, ZF - 0.5, GRAFITE)
	A.halter(em(o, 0, COB + 2.3, ZF - 1.4), 17, 6.4, LARANJA, World.quartzo)
	o:caixa("Marquise", -7, 7, 10.4, 11.2, ZF - 6, ZF - 0.5, GRAFITE)
	o:enfeite("Friso", -7, 7, 10.6, 10.9, ZF - 6.1, ZF - 6, LARANJA)
	-- mural do lado do estacionamento
	local l = em(o, -X - 0.5, 0, 19, 90)
	l:enfeite("Mural", -7, 7, 2, 25, -0.3, 0, LARANJA)
	for i, c in { "T", "R", "E", "I", "N", "E" } do
		l:letreiro(c, 0, 23 - (i - 1) * 3.7, -0.3, 3.4, 3.4, LARANJA, World.preto)
	end
	-- e uma faixa de movimento na lateral da praça
	local r = em(o, X + 0.5, 0, 19, -90)
	r:enfeite("Mural", -7.5, 7.5, 2, 25, -0.3, 0, GRAFITE)
	for i = 0, 4 do
		r:enfeite("Listra", -7.5 + i * 1.2, 7.5 - i * 1.2, 4 + i * 4.2, 5.4 + i * 4.2, -0.45, -0.3, LARANJA)
	end
	-- quinas: cobrem a ponta clara das paredes da frente e do fundo
	for _, s in { -1, 1 } do
		local x0, x1 = P.lados(s, X + 0.5, X + 0.56)
		o:enfeite("Quina", x0, x1, PISO, COB, ZF - 0.5, ZF + 0.56, GRAFITE)
		o:enfeite("Quina", x0, x1, PISO, COB, ZT - 0.56, ZT + 0.5, GRAFITE)
	end
	-- cobertura
	for _, q in
		{
			{ -X - 0.5, X + 0.5, ZF - 0.5, ZF + 0.3 },
			{ -X - 0.5, X + 0.5, ZT - 0.3, ZT + 0.5 },
			{ -X - 0.5, -X + 0.3, ZF + 0.3, ZT - 0.3 },
			{ X - 0.3, X + 0.5, ZF + 0.3, ZT - 0.3 },
		}
	do
		o:caixa("Platibanda", q[1], q[2], COB, COB + 1.8, q[3], q[4], GRAFITE)
	end
	o:caixa("CasaDeMaquinas", NX, X - 1, COB, COB + 6, NZ, NF - 0.4, GRAFITE)
	for i = 0, 2 do
		o:caixa("Ar", -26 + i * 8, -21 + i * 8, COB, COB + 3.4, 17, 22, World.pedra)
		o:coluna("Helice", -23.5 + i * 8, 19.5, COB + 3.4, COB + 3.6, 3.6, World.preto, false)
		local s = o:em(CFrame.new(-20 + i * 14, COB + 1.4, -4) * CFrame.Angles(math.rad(-18), 0, 0))
		s:enfeite("PainelSolar", -6, 6, -0.1, 0.1, -4, 4, World.azul:Lerp(World.preto, 0.45))
		for k = 0, 4 do
			s:enfeite("Celula", -6 + k * 3 - 0.05, -6 + k * 3 + 0.05, 0.1, 0.14, -4, 4, World.cinzaClaro)
		end
	end
	local g = o:grupo("LuzDaEntrada")
	for _, x in { -4, 4 } do
		PatioPecas.luz(g:enfeite("Lampada", x - 1.4, x + 1.4, 10.2, 10.4, ZF - 3.6, ZF - 3, World.betula), 18, 0.35)
	end
	for _, x in { -18, 18 } do
		PatioPecas.luz(g:enfeite("Lampada", x - 0.5, x + 0.5, 11, 11.4, ZF - 2.4, ZF - 2, World.betula), 14, 0.35)
	end
	PatioPecas.noite(g)
end

---------------------------------------------------------------------------------------------
-- Núcleo

local function nucleo(o: Kit.Obra)
	local g = o:grupo("Nucleo")
	local x0, x1, xm0, xm1 = ESCADA[1], ESCADA[2], ESCADA[1] + 4.6, ESCADA[1] + 5.2
	for i, y in { PISO, A2 } do
		local teto = if i == 1 then A2 - LAJE else COB - LAJE
		if i == 1 then
			local e = g:grupo("Escada")
			local ym = y + 7
			local z0, z1 = ESCADA[3], 22.5
			e:lance(x0, xm0, z0, z1, y, ym, y, World.cinzaClaro, LARANJA)
			e:lance(xm1, x1, z1, z0, ym, y + 14, y, World.cinzaClaro, LARANJA)
			e:caixa("Patamar", x0, x1, y, ym, z1, NF, World.cinzaClaro)
			e:caixa("Divisa", xm0, xm1, y, y + 17.4, z0 + 0.7, z1, PAREDE)
			e:luminaria((x0 + x1) / 2, ym + 5.8, 25, 5, 0.9, 16, 0.25)
		else
			g:guarda("x", ESCADA[3], x0, xm0, y, GRAFITE)
		end
		local wc = vao(21.6, 25.2, y)
		g:parede("z", NX, NZ, NF, y, teto, 0.6, PAREDE, { wc })
		porta(g, "z", NX, wc)
		g:parede("z", x0 - 0.3, NZ, NF, y, teto, 0.6, PAREDE)
		g:caixa("Verga", x0, X - 0.5, y + 9.4, teto, NZ, NZ + 0.6, PAREDE)
		placa(g, "Escada", (x0 + x1) / 2, y + 10.8, NZ - 0.05, 0, 6)
		placa(g, "Banheiro", NX - 0.35, y + 9.8, 23.4, 90, 5)
		P.piso(g, NX + 0.3, x0 - 0.6, NZ + Elevador.FUNDO, NF, y, World.cinzaClaro, MARMORE)
		M.vaso(em(g, 18.4, y, 26))
		H.pia(em(g, 18.8, y, 20.6, 90))
		g:luminaria(16, teto, 22.6, 3, 1, 14, 0.25, true)
	end
	Elevador.construir(em(g, 16.2, 0, NZ + Elevador.FUNDO / 2), "Academia", {
		{ nome = "Musculação", sigla = "T", y = PISO, teto = A2 - LAJE },
		{ nome = "Boxe e aulas", sigla = "2", y = A2, teto = COB - LAJE },
	}, PAREDE)
end

---------------------------------------------------------------------------------------------
-- Térreo

local REC = 9 -- meia largura da recepção
local CAT = -8 -- linha das catracas

local function recepcao(o: Kit.Obra)
	local y, teto = PISO, A2 - LAJE
	P.piso(o, -REC, REC, ZF + 0.5, CAT, y, World.quartzo, MARMORE)
	for _, s in { -1, 1 } do
		local v = vao(-22.6, -9, y + 0.6, 9)
		o:parede("z", s * REC, ZF + 0.5, CAT, y, y + 10, 0.4, GRAFITE, { v })
		vidraca(o, "z", s * REC, v, 4.5)
	end
	-- balcão à direita e espera à esquerda; as catracas ficam no meio
	local b = em(o, 6, y, -15.6, 90)
	b:caixa("Balcao", -4, 4, 0, 3.2, -0.8, 0.8, GRAFITE)
	b:caixa("Tampo", -4.2, 4.2, 3.2, 3.55, -1.1, 1, MADEIRA, LENHO)
	b:enfeite("Friso", -4, 4, 0.4, 0.8, -0.86, -0.8, LARANJA)
	b:letreiro("RECEPÇÃO", 0, 2, -0.8, 5, 1, GRAFITE, World.quartzo)
	b:enfeite("Tela", 1, 2.8, 4, 5.2, 0, 0.2, World.preto)
	b:enfeite("Tela", 1.8, 2, 3.5, 4, 0, 0.2, World.pedra)
	b:ponto("recepcao", 2, 3, -3.6, 180)
	b:ponto("mensalidade", -2.4, 3, -3.6, 180)
	H.longarina(em(o, -7.6, y, -16.6, -90), 3, LARANJA)
	Moveis.planta(em(o, -7.2, y, -22), 5.6)
	-- três passagens entre as catracas e grades nas pontas
	for i = 0, 3 do
		A.catraca(em(o, -6 + i * 4, y, CAT))
	end
	for _, s in { -1, 1 } do
		local a, c = P.lados(s, 6.45, REC)
		o:caixa("Grade", a, c, y, y + 3.4, CAT - 0.12, CAT + 0.12, GRAFITE)
	end
	for _, g in { 0, 180 } do
		em(o, 0, y + 9.6, CAT, g):letreiro("BOM TREINO!", 0, 0, 0, 9, 1.6, LARANJA, World.preto)
	end
	for _, x in { -3.6, 3.6 } do
		o:enfeite("Cabo", x - 0.05, x + 0.05, y + 10.4, teto, CAT - 0.05, CAT + 0.05, GRAFITE)
	end
	for _, z in { -20, -13 } do
		o:luminaria(0, teto, z, 6, 0.8, 19, 0.3, true)
	end
end

local function terreo(o: Kit.Obra)
	local y, teto = PISO, A2 - LAJE
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, REC, X - 0.5)
		P.piso(o, a, b, ZF + 0.5, CAT, y, A.BORRACHA, BORRACHA)
	end
	P.piso(o, -X + 0.5, X - 0.5, CAT, NZ, y, A.BORRACHA, BORRACHA)
	-- cardio de frente para a rua
	for i = 0, 4 do
		A.esteira(em(o, -28 + i * 4.1, y, -19, 180))
		A.bicicleta(em(o, 11.2 + i * 4, y, -19, 180), false)
	end
	-- faixas de cor no chão separam as áreas
	o:enfeite("Faixa", -X + 0.5, -REC, y + 0.06, y + 0.09, -13.4, -13, LARANJA)
	o:enfeite("Faixa", REC, X - 0.5, y + 0.06, y + 0.09, -13.4, -13, LARANJA)
	-- musculação: supinos na esquerda, aparelhos no meio e gaiolas na direita
	for i = 0, 1 do
		A.supino(em(o, -26 + i * 9.6, y, -2))
	end
	A.puxada(em(o, -7.4, y, 4))
	A.legPress(em(o, 0, y, 3.4))
	A.crossover(em(o, 15.6, y, -5.2))
	A.agachamento(em(o, 25.4, y, -5.2, 0))
	-- parede dos vestiários: halteres e espelho
	A.halteres(em(o, -21, y, NZ - 1), 8)
	A.espelho(em(o, -21, y, NZ - 0.35), 8.4, 5, 10.6)

	-- vestiários no fundo
	local masc, fem = vao(-16, -12.6, y), vao(-29.6, -26, y)
	local function sala(x0: number, x1: number, v: Kit.Vao, nome: string, cor: Color3)
		local meio = (x0 + x1) / 2
		P.piso(o, x0, x1, NZ + 0.3, ZT - 0.5, y, World.cinzaClaro, MARMORE)
		placa(o, nome, (v[1] + v[2]) / 2, y + 9.8, NZ - 0.35, 0, 5)
		H.vestiario(
			em(o, meio + (if v[1] < meio then 3.2 else -3.2), y, 18.6, if v[1] < meio then 90 else -90),
			3,
			cor,
			World.quartzo
		)
		o:caixa("Banco", meio - 0.7, meio + 0.7, y + 1.4, y + 1.8, 15.6, 20.4, MADEIRA, LENHO)
		for _, z in { 16, 20 } do
			o:caixa("Pe", meio - 0.5, meio + 0.5, y, y + 1.4, z - 0.2, z + 0.2, GRAFITE)
		end
		for i = 0, 1 do
			M.box(em(o, x0 + 2.1 + i * 4.2, y, 25.3))
		end
		o:ponto("vestiario", (v[1] + v[2]) / 2, y + 3, 14, 180)
		o:luminaria(meio, teto, 19, 4, 1, 17, 0.24, true)
	end
	o:parede("x", NZ, -X + 0.5, -11.4, y, teto, 0.6, PAREDE, { masc, fem })
	porta(o, "x", NZ, masc)
	porta(o, "x", NZ, fem)
	o:parede("z", -21, NZ + 0.3, ZT - 0.5, y, teto, 0.6, PAREDE)
	o:parede("z", -11.7, NZ + 0.3, ZT - 0.5, y, teto, 0.6, PAREDE)
	sala(-30.5, -21.3, fem, "Vestiário F", LARANJA)
	sala(-20.7, -12, masc, "Vestiário M", World.azul)

	-- bar de shakes, com a janela dos fundos
	P.piso(o, -11.4, NX - 0.3, NZ, ZT - 0.5, y, MADEIRA, TABUA)
	A.barDeShakes(em(o, -1, y, 23.6), 12)
	o:letreiro("BAR DE SHAKES", -1, y + 10.8, NZ + 0.3, 13, 1.6, LARANJA, World.preto)
	for _, x in { -6, 4 } do
		o:enfeite("Cabo", x - 0.05, x + 0.05, y + 11.6, teto, NZ + 0.05, NZ + 0.15, GRAFITE)
	end
	H.mesaRedonda(em(o, 7.4, y, 15.4), LARANJA)
	Moveis.planta(em(o, -9.8, y, 12.8), 5.6)
	H.maquina(em(o, -9.6, y, 17, -90), GRAFITE)
	-- treinos do dia, ao lado da porta da praça
	placa(o, "Praça de treino", X - 0.6, y + 10, 3.5, 90, 7)
	for _, x in { -24, -13, 14, 25 } do
		o:luminaria(x, teto, -18, 6, 0.7, 19, 0.36, true)
	end
	for _, x in { -25, -12.4, 0, 12.4, 25 } do
		o:luminaria(x, teto, 1, 6, 0.7, 20, 0.36, true)
	end
	o:luminaria(-1, teto, 18, 7, 0.8, 19, 0.32)
end

---------------------------------------------------------------------------------------------
-- 2º andar

local COR = 4 -- parede das salas da frente; dali até o núcleo é o corredor

local function segundo(o: Kit.Obra)
	local y, teto = A2, COB - LAJE
	P.piso(o, -X + 0.5, X - 0.5, COR, NZ, y, World.cinzaClaro, MARMORE)
	local salas = {
		{ -X + 0.5, -4, "Boxe" },
		{ -3.4, 13, "Dança e yoga" },
		{ 13.6, X - 0.5, "Spinning" },
	}
	local vaos, portas = {}, {}
	for i, s in salas do
		local x0, x1 = s[1] :: number, s[2] :: number
		local p = vao(x1 - 4.6, x1 - 1, y)
		local v = vao(x0 + 1.4, x1 - 6.4, y + 1, 9)
		table.insert(vaos, p)
		table.insert(vaos, v)
		portas[i] = { p, v }
	end
	o:parede("x", COR, -X + 0.5, X - 0.5, y, teto, 0.6, PAREDE, vaos)
	for i, s in salas do
		local p, v = portas[i][1], portas[i][2]
		M.portaDeVidro(o, "x", COR, p, true)
		vidraca(o, "x", COR, v, 4.4)
		placa(o, s[3] :: string, (p[1] + p[2]) / 2 - 0.4, y + 10, COR + 0.35, 180, if i == 2 then 6 else 4.8)
	end
	for _, x in { -3.7, 13.3 } do
		o:parede("z", x, ZF + 0.5, COR - 0.3, y, teto, 0.6, PAREDE)
	end
	-- boxe
	P.piso(o, -X + 0.5, -4, ZF + 0.5, COR - 0.3, y, A.BORRACHA, BORRACHA)
	A.ringue(em(o, -21.6, y, -12.4, -90), 15)
	for i = 0, 2 do
		A.saco(em(o, -6.6, y, -19.4 + i * 6.4, 90), teto - y)
	end
	o:luminaria(-21.6, teto, -12.4, 8, 3, 21, 0.24, true)
	o:luminaria(-8, teto, -12, 1, 8, 17, 0.18, true)
	-- dança e yoga: madeira, espelho, barra e colchonetes
	P.piso(o, -3.4, 13, ZF + 0.5, COR - 0.3, y, MADEIRA, TABUA)
	A.espelho(em(o, -3.4, y, -9.6, -90), 22, 1, 9.4)
	o:enfeite("Barra", -2.7, -2.5, y + 3.3, y + 3.5, -20.4, 1.2, MADEIRA)
	for i = 0, 3 do
		o:enfeite("Barra", -3.3, -2.6, y + 3.3, y + 3.5, -20 + i * 7, -19.8 + i * 7, GRAFITE)
	end
	for i = 0, 2 do
		for k = 0, 1 do
			local cx, cz = 1.4 + i * 3.6, -18.6 + k * 9
			local cor = ({ LARANJA, World.ciano, World.roxo })[(i + k) % 3 + 1]
			o:enfeite("Colchonete", cx - 1.3, cx + 1.3, y + 0.06, y + 0.2, cz - 3, cz + 3, cor, Enum.Material.Fabric)
		end
	end
	o:ponto("aula_de_danca", 4.8, y + 3, -4, 90)
	for i = 0, 2 do
		H.bola(em(o, 11.6, y, -22 + i * 2.8), 2.4, ({ LARANJA, World.ciano, World.roxo })[i + 1])
	end
	for _, z in { -18, -5 } do
		o:luminaria(4.8, teto, z, 7, 0.8, 20, 0.2, true)
	end
	-- spinning, de frente para a rua
	P.piso(o, 13.6, X - 0.5, ZF + 0.5, COR - 0.3, y, A.BORRACHA, BORRACHA)
	for i = 0, 2 do
		for k = 0, 1 do
			A.bicicleta(em(o, 17 + i * 4.6, y, -11.6 + k * 6.4, 180), true)
		end
	end
	A.bicicleta(em(o, 21.6, y, -19.2, 0), true)
	o:ponto("aula_de_spinning", 25.4, y + 3, -18.6, 0)
	local n = o:enfeite("Neon", 13.62, 13.8, y + 8.6, y + 8.9, -22, 2, LARANJA, Mat.light)
	n.CastShadow = false
	for _, z in { -17, -5 } do
		o:luminaria(22, teto, z, 7, 0.8, 19, 0.2, true)
	end

	-- fundos: avaliação física e gerência; descanso na frente do núcleo
	local ava, ger = vao(-23.4, -19.8, y), vao(-13, -9.4, y)
	o:parede("x", NZ, -X + 0.5, -5.4, y, teto, 0.6, PAREDE, { ava, ger })
	porta(o, "x", NZ, ava)
	porta(o, "x", NZ, ger)
	placa(o, "Avaliação física", -21.6, y + 9.8, NZ - 0.35, 0, 7)
	placa(o, "Gerência", -11.2, y + 9.8, NZ - 0.35, 0, 5)
	o:parede("z", -17.6, NZ + 0.3, ZT - 0.5, y, teto, 0.6, PAREDE)
	o:parede("z", -5.7, NZ + 0.3, ZT - 0.5, y, teto, 0.6, PAREDE)
	P.piso(o, -X + 0.5, -17.9, NZ + 0.3, ZT - 0.5, y, World.quartzo, MARMORE)
	H.macaDeExame(em(o, -27.6, y, 22.6))
	H.balanca(em(o, -29.4, y, 14.4, -90))
	H.cartaz(em(o, -17.9, y, 22, 90), 6)
	Moveis.escrivaninha(em(o, -21, y, 23.4), 5, MADEIRA)
	Moveis.cadeira(em(o, -21, y, 26), World.preto)
	o:ponto("avaliacao_fisica", -21, y + 3, 19.2, 180)
	o:luminaria(-24, teto, 20, 5, 1, 19, 0.24, true)
	P.piso(o, -17.3, -6, NZ + 0.3, ZT - 0.5, y, World.abeto, TABUA)
	Moveis.escrivaninha(em(o, -11.8, y, 23), 6, World.abeto)
	Moveis.cadeira(em(o, -11.8, y, 25.8), World.preto)
	Moveis.arquivo(em(o, -16, y, 14.6, -90), 1)
	Moveis.planta(em(o, -7.4, y, 26), 5.4)
	A.halter(em(o, -11.6, y + 7.6, ZT - 0.5), 6, 2.2, LARANJA, GRAFITE)
	o:ponto("gerencia", -11.8, y + 3, 18.8, 180)
	o:luminaria(-11.6, teto, 20, 4, 1, 17, 0.22)
	P.piso(o, -5.4, NX - 0.3, NZ, ZT - 0.5, y, MADEIRA, TABUA)
	Moveis.sofa(em(o, 2.6, y, 25.6), 10, LARANJA)
	Moveis.mesaDeCentro(em(o, 2.6, y, 20.8), 5, 2.4)
	M.poltrona(em(o, -3, y, 20.8, -90), GRAFITE)
	M.poltrona(em(o, 8.4, y, 18, 90), GRAFITE)
	Moveis.planta(em(o, 10, y, 26), 6)
	o:luminaria(3, teto, 20, 6, 0.8, 19, 0.2)
	for _, x in { -22, -6, 9, 24 } do
		o:luminaria(x, teto, 7.6, 5, 0.7, 16, 0.18, true)
	end
end

function Academia.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	casca(o:grupo("Casca"))
	nucleo(o)
	recepcao(o:grupo("Recepcao"))
	terreo(o:grupo("Terreo"))
	segundo(o:grupo("SegundoAndar"))
	Praca.construir(o:grupo("Fora"))
end

return Academia
