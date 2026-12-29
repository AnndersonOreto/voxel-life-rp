--!strict
-- Academia (VOX-29, interior refeito na VOX-50): grafite, vidro e laranja, na Rua do Comércio, com
-- um jardim do lado de fora.
--
--   Térreo     recepção com catracas (mensalidade); força: 3 levantamentos terra à esquerda e 3
--              supinos à direita; descanso, vestiários e a escada larga no fundo.
--   2º andar   stamina: 3 esteiras e 3 bicicletas de frente para o vidro da rua; descanso e gerência.
--
-- Os aparelhos não são peças do prédio: o módulo Gym os põe nos pontos "aparelho_da_academia".
--
-- Coordenadas: o meio do lote "academia" (64 x 60) em (0, 0); z negativo = Rua do Comércio;
-- x positivo = jardim (AcademiaPraca); x negativo = estacionamento do Mercado.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local A = require(script.Parent.AcademiaMoveis)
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

local X, ZF, ZT = 31, -24, 28
-- escada no canto do fundo, do lado do jardim
local NX, NZ, NF = 12, 11, 27.5
local ESCADA = { NX, X - 0.5, NZ + 0.3, NF } -- o vão na laje
local SAIDA = 8.3 -- onde o primeiro degrau começa, já dentro do salão
-- onde se pisa ao começar a subir, no patamar e ao chegar
Academia.ESCADA = {
	comeco = Vector3.new(16.6, PISO, SAIDA - 3.6),
	patamar = Vector3.new(21.2, PISO + 7, 25),
	chegada = Vector3.new(26, A2, NZ - 2),
}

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
		-- lado da praça: vidro e, embaixo, a porta para o jardim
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
	o:caixa("CaixaDaEscada", NX, X - 1, COB, COB + 6, NZ, NF - 0.4, GRAFITE)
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
-- Escada

-- Uma seta em V pintada no chão, apontando para o fundo (+z).
local function seta(o: Kit.Obra, x: number, y: number, z: number)
	for _, s in { -1, 1 } do
		em(o, x + s * 1.5, y, z, s * 45):enfeite("Seta", -2.3, 2.3, 0.06, 0.1, -0.45, 0.45, LARANJA)
	end
end

-- A escada ocupa todo o canto do fundo e sobe em U: o primeiro lance, largo e aberto, sai de dentro
-- do salão; o segundo volta por cima do painel com o nome do andar.
local function escada(o: Kit.Obra)
	local g = o:grupo("Escada")
	local x0, xm0, xm1, x1 = NX + 0.3, 20.9, 21.5, X - 0.5
	local y, meio, topo = PISO, PISO + 7, A2
	local z0, z1 = ESCADA[3], 22.5
	local corrimao = 3.4
	g:lance(x0, xm0, SAIDA, z1, y, meio, y, World.cinzaClaro, LARANJA)
	g:lance(xm1, x1, z1, z0, meio, topo, y, World.cinzaClaro, LARANJA)
	g:caixa("Patamar", x0, x1, y, meio, z1, NF, World.cinzaClaro)
	g:enfeite("Tapete", x0 + 1.7, x1 - 1.8, meio, meio + 0.06, z1 + 1, NF - 1, LARANJA)

	-- entre os lances, vidro de baixo até o corrimão de cima
	g:vidro(xm0 + 0.2, xm1 - 0.2, y, topo + 3.2, z0, z1)
	g:enfeite("Corrimao", xm0, xm1, topo + 3.2, topo + 3.6, z0, z1, GRAFITE)
	for _, z in { z0 + 0.3, z1 - 0.3 } do
		g:caixa("Poste", xm0, xm1, y, topo + 3.6, z - 0.3, z + 0.3, GRAFITE)
	end
	-- do lado do descanso, vidro até o teto: ninguém cai do patamar
	g:vidro(NX, NX + 0.3, y, A2 - LAJE, z0, NF)
	for _, z in { z0 + 0.25, 17, z1, NF - 0.25 } do
		g:caixa("Poste", NX - 0.1, NX + 0.4, y, A2 - LAJE, z - 0.25, z + 0.25, GRAFITE)
	end
	local sobe, fim = SAIDA + 0.6, z1
	for _, x in { x0 + 0.35, xm0 - 0.25 } do
		g:barra("Corrimao", Vector3.new(x, y + corrimao, sobe), Vector3.new(x, meio + corrimao, fim), 0.3, 0.4, LARANJA)
		g:enfeite("Poste", x - 0.2, x + 0.2, y, y + corrimao + 0.2, sobe - 0.2, sobe + 0.2, GRAFITE)
	end
	for _, x in { xm1 + 0.25, x1 - 0.35 } do
		g:barra(
			"Corrimao",
			Vector3.new(x, meio + corrimao, fim),
			Vector3.new(x, topo + corrimao, z0),
			0.3,
			0.4,
			LARANJA
		)
	end

	-- painel debaixo do segundo lance: diz o que tem em cima e aponta para os degraus
	local frente = z0 - 0.4
	g:caixa("Painel", xm0, x1, y, A2 - LAJE, frente, z0, GRAFITE)
	local c = (xm0 + x1) / 2
	g:letreiro("2º ANDAR", c, y + 10.6, frente, 8.6, 2.4, LARANJA, World.preto)
	g:letreiro("ESTEIRAS E BICICLETAS", c, y + 8.2, frente, 8.6, 1.2, GRAFITE, World.quartzo)
	local f = em(g, c, y + 4.2, frente)
	f:enfeite("Seta", -2, 3.4, -0.55, 0.55, -0.25, 0, LARANJA)
	for i = 0, 2 do -- a ponta, em blocos, para o lado dos degraus
		f:enfeite("Seta", -3.8 + i * 0.9, -2.9 + i * 0.9, -0.55 - i * 0.7, 0.55 + i * 0.7, -0.25, 0, LARANJA)
	end
	-- e uma faixa sobre a subida
	g:caixa("Verga", NX - 0.1, xm0, y + 10.8, A2 - LAJE, frente, z0, GRAFITE)
	g:letreiro("ESCADA", (NX + xm0) / 2, y + 11.9, frente, 7, 1.7, LARANJA, World.preto)
	for i = 0, 1 do
		seta(g, (x0 + xm0) / 2, y, 3.6 + i * 2)
	end

	-- 2º andar: guarda-corpo em volta do vão e a volta marcada
	g:guarda("z", NX - 0.2, z0 - 0.2, NF, A2, GRAFITE)
	g:guarda("x", z0 - 0.2, NX - 0.2, xm0, A2, GRAFITE)
	g:enfeite("Borda", xm1, x1, A2 + 0.06, A2 + 0.1, NZ - 0.9, z0, LARANJA)
	g:letreiro("TÉRREO: FORÇA", c, A2 + 10.2, NZ, 8.6, 1.5, LARANJA, World.preto)
	for _, x in { c - 3.4, c + 3.4 } do
		g:enfeite("Cabo", x - 0.05, x + 0.05, A2 + 10.95, COB - LAJE, NZ - 0.25, NZ - 0.15, GRAFITE)
	end
	for _, x in { (x0 + xm0) / 2, c } do
		g:luminaria(x, COB - LAJE, 19, 4, 1, 24, 0.4, true)
	end
	-- debaixo da laje o vão é aberto: uma luz na parede do patamar
	g:luminaria((x0 + x1) / 2, meio + 9, NF - 0.6, 8, 0.6, 18, 0.35, true)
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
	b:ponto("mensalidade_da_academia", -2.4, 3, -3.6, 180)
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

-- Onde o módulo Gym põe um aparelho. x e z: o meio dele; a frente é a do ponto.
local function aparelho(o: Kit.Obra, qual: string, x: number, y: number, z: number, graus: number)
	o:ponto("aparelho_da_academia", x, y + 3, z, graus):SetAttribute("aparelho", qual)
end

-- Área de cor no chão debaixo de um aparelho, com o nome dele pintado.
local function area(o: Kit.Obra, x0: number, x1: number, y: number, z0: number, z1: number, cor: Color3)
	o:enfeite("Area", x0, x1, y + 0.06, y + 0.08, z0, z1, cor)
end

local function banco(o: Kit.Obra, comprimento: number)
	local m = comprimento / 2
	o:caixa("Banco", -m, m, 1.4, 1.8, -0.7, 0.7, MADEIRA, LENHO)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, m - 1, m - 0.6)
		o:caixa("Pe", a, b, 0, 1.4, -0.5, 0.5, GRAFITE)
	end
end

local function bebedouro(o: Kit.Obra)
	o:caixa("Bebedouro", -0.9, 0.9, 0, 3, -0.7, 0.7, World.pedra)
	o:enfeite("Bebedouro", -0.7, 0.7, 3, 3.06, -0.5, 0.5, World.azulClaro)
	o:enfeite("Torneira", -0.1, 0.1, 3, 3.5, 0.3, 0.5, World.quartzo)
end

local function terreo(o: Kit.Obra)
	local y, teto = PISO, A2 - LAJE
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, REC, X - 0.5)
		P.piso(o, a, b, ZF + 0.5, CAT, y, A.BORRACHA, BORRACHA)
	end
	P.piso(o, -X + 0.5, X - 0.5, CAT, NZ, y, A.BORRACHA, BORRACHA)
	-- força: uma coluna de aparelhos em cada lado, virados para o meio do salão
	for i, z in { -18.2, -8.2, 1.8 } do
		area(o, -29, -21.6, y, z - 4.9, z + 4.9, if i == 2 then GRAFITE else LARANJA:Lerp(GRAFITE, 0.55))
		aparelho(o, "terra", -25.6, y, z, -90)
	end
	for i, z in { -19, -10.2, -1.4 } do
		area(o, 21.2, 28.6, y, z - 4.3, z + 4.3, if i == 2 then GRAFITE else LARANJA:Lerp(GRAFITE, 0.55))
		aparelho(o, "supino", 25, y, z, 90)
	end
	-- os nomes das áreas, nos vidros da recepção e no chão
	for _, s in { -1, 1 } do
		local g = if s == -1 then 90 else -90
		em(o, s * (REC + 0.25), y + 9.7, -15.8, g):letreiro("FORÇA", 0, 0, 0, 8, 1.8, LARANJA, World.preto)
		local a, b = P.lados(s, 18.4, 18.8)
		o:enfeite("Faixa", a, b, y + 0.06, y + 0.09, ZF + 0.5, 5.4, LARANJA)
		banco(em(o, s * 11, y, -15.6, 90), 7)
	end
	-- o meio do salão: o halter da marca no chão
	o:enfeite("Marca", -7, 7, y + 0.06, y + 0.08, -4.4, 4.4, GRAFITE)
	for _, s in { -1, 1 } do
		for _, t in { { 3.2, 4.2, 3 }, { 4.4, 5.2, 2.2 }, { 5.4, 5.9, 1.2 } } do
			local a, b = P.lados(s, t[1], t[2])
			o:enfeite("Marca", a, b, y + 0.08, y + 0.11, -t[3], t[3], LARANJA)
		end
	end
	o:enfeite("Marca", -3.2, 3.2, y + 0.08, y + 0.11, -0.35, 0.35, World.quartzo)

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
	A.espelho(em(o, -21, y, NZ - 0.35), 8.4, 1, 10.6)
	o:parede("z", -21, NZ + 0.3, ZT - 0.5, y, teto, 0.6, PAREDE)
	o:parede("z", -11.7, NZ + 0.3, ZT - 0.5, y, teto, 0.6, PAREDE)
	sala(-30.5, -21.3, fem, "Vestiário F", LARANJA)
	sala(-20.7, -12, masc, "Vestiário M", World.azul)

	-- descanso, com a janela dos fundos
	P.piso(o, -11.4, NX - 0.3, NZ, ZT - 0.5, y, MADEIRA, TABUA)
	Moveis.sofa(em(o, 0, y, 25.6), 10, LARANJA)
	Moveis.mesaDeCentro(em(o, 0, y, 20.8), 5, 2.4)
	M.poltrona(em(o, -6.4, y, 20.8, -90), GRAFITE)
	M.poltrona(em(o, 6.4, y, 20.8, 90), GRAFITE)
	bebedouro(em(o, -10.2, y, 15.4, -90))
	Moveis.planta(em(o, -9.8, y, 26), 6)
	Moveis.planta(em(o, 10, y, 26), 6)
	o:letreiro("DESCANSO", 0, y + 10.8, NZ + 0.3, 11, 1.6, LARANJA, World.preto)
	for _, x in { -4, 4 } do
		o:enfeite("Cabo", x - 0.05, x + 0.05, y + 11.6, teto, NZ + 0.05, NZ + 0.15, GRAFITE)
	end
	placa(o, "Jardim", X - 0.6, y + 10, 3.5, 90, 5)
	for _, x in { -25, -13.4, 13.4, 25 } do
		o:luminaria(x, teto, -15, 6, 0.7, 19, 0.36, true)
	end
	for _, x in { -25, -12.4, 0, 12.4, 25 } do
		o:luminaria(x, teto, 1, 6, 0.7, 20, 0.36, true)
	end
	o:luminaria(0, teto, 18, 7, 0.8, 19, 0.32)
end

---------------------------------------------------------------------------------------------
-- 2º andar

local FUNDO = -4 -- parede da gerência

local function segundo(o: Kit.Obra)
	local y, teto = A2, COB - LAJE
	P.piso(o, -X + 0.5, X - 0.5, ZF + 0.5, NZ, y, A.BORRACHA, BORRACHA)
	-- stamina: esteiras à esquerda e bicicletas à direita, de frente para a rua
	for i = 0, 2 do
		for s, qual in { [-1] = "esteira", [1] = "bicicleta" } do
			local x = s * (8.4 + i * 8)
			area(o, x - 2.6, x + 2.6, y, -18, -9.4, if i == 1 then GRAFITE else LARANJA:Lerp(GRAFITE, 0.55))
			aparelho(o, qual, x, y, -13.6, 0)
		end
	end
	-- raias de corrida pintadas atrás dos aparelhos
	o:enfeite("Raia", -X + 0.5, X - 0.5, y + 0.06, y + 0.08, -4.6, 3.4, World.terracota)
	for i = 0, 4 do
		local z = -4.6 + i * 2
		o:enfeite("Linha", -X + 0.5, X - 0.5, y + 0.08, y + 0.1, z - 0.08, z + 0.08, World.branco)
	end
	for i = 1, 4 do
		local z = -5.6 + i * 2
		M.pintar(o, tostring(i), -26, y + 0.07, z, 1.4, 1.4, -90, World.terracota, World.branco)
	end
	local n = o:enfeite("Neon", -26, 26, teto - 0.3, teto - 0.1, -9, -8.7, LARANJA, Mat.light)
	n.CastShadow = false

	-- fundos: gerência à esquerda; descanso ao lado da escada
	local ger = vao(FUNDO - 5, FUNDO - 1.4, y)
	o:parede("x", NZ, -X + 0.5, FUNDO, y, teto, 0.6, PAREDE, { ger })
	porta(o, "x", NZ, ger)
	placa(o, "Gerência", (ger[1] + ger[2]) / 2, y + 9.8, NZ - 0.35, 0, 5)
	em(o, -20, y + 6.6, NZ - 0.35):letreiro("STAMINA", 0, 0, 0, 15, 3.4, LARANJA, World.preto)
	for _, x in { -25, -15 } do
		banco(em(o, x, y, NZ - 1.8), 7)
	end
	o:parede("z", FUNDO + 0.3, NZ - 0.3, ZT - 0.5, y, teto, 0.6, PAREDE)
	P.piso(o, -X + 0.5, FUNDO, NZ + 0.3, ZT - 0.5, y, World.abeto, TABUA)
	Moveis.escrivaninha(em(o, -14.6, y, 23), 6, World.abeto)
	Moveis.cadeira(em(o, -14.6, y, 25.8), World.preto)
	Moveis.arquivo(em(o, -29, y, 15, -90), 2)
	Moveis.sofa(em(o, -25, y, 25.6), 8, GRAFITE)
	Moveis.planta(em(o, -18.6, y, 26), 5.4)
	Moveis.planta(em(o, -5.8, y, 26), 5.4)
	o:ponto("gerencia", -14.6, y + 3, 18.8, 180)
	o:luminaria(-22, teto, 20, 4, 1, 17, 0.22)
	o:luminaria(-10, teto, 20, 4, 1, 17, 0.22)
	P.piso(o, FUNDO + 0.6, NX - 0.3, NZ, ZT - 0.5, y, MADEIRA, TABUA)
	Moveis.sofa(em(o, 4, y, 25.6), 9, LARANJA)
	Moveis.mesaDeCentro(em(o, 4, y, 20.8), 5, 2.4)
	M.poltrona(em(o, 9.4, y, 18, 90), GRAFITE)
	bebedouro(em(o, -2.4, y, 15, -90))
	Moveis.planta(em(o, 10.4, y, 26), 6)
	o:luminaria(4, teto, 20, 6, 0.8, 19, 0.2)
	for _, x in { -22, -8, 8, 22 } do
		o:luminaria(x, teto, -15, 6, 0.7, 20, 0.26, true)
		o:luminaria(x, teto, 2, 6, 0.7, 19, 0.22, true)
	end
end

function Academia.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	casca(o:grupo("Casca"))
	escada(o)
	recepcao(o:grupo("Recepcao"))
	terreo(o:grupo("Terreo"))
	segundo(o:grupo("SegundoAndar"))
	Praca.construir(o:grupo("Fora"))
end

return Academia
