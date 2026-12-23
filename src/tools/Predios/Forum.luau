--!strict
-- Fórum (VOX-29): colunas e frontão na Rua Leste, saguão com segurança e protocolo, cartório,
-- sala dos advogados, biblioteca jurídica, gabinete do juiz e o tribunal do júri de pé-direito
-- alto. É a casa da profissão de Advogado (VOX-85).
--
-- Coordenadas: x = largura, z negativo = Rua Leste, z positivo = estacionamento; y = 0 é a
-- calçada. O prédio fica em cima de um embasamento (PISO).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Elevador = require(script.Parent.Elevador)
local F = require(script.Parent.FaculdadeMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local MARMORE = Enum.Material.Marble
local TECIDO = Enum.Material.Fabric
local LENHO = Enum.Material.Wood

local Forum = {}

Forum.LARGURA = 60
Forum.FUNDO = 120
Forum.ORIGEM = CFrame.new(0, 0, 4)

local X = 26 -- por dentro das paredes
local PISO, A2, TETO = 2.4, 15.4, 28
Forum.PISO, Forum.A2 = PISO, A2
local LAJE = 1
local FRENTE, SALAS, JURI, FUNDOS = -42, -18, 2, 50
local ESCADA = { -26, -20, -38, -20 }
local DESCIDA = 2.4 -- altura do estrado do juiz

local PEDRA = World.arenito:Lerp(World.quartzo, 0.65)
local CLARO = World.quartzo
local MADEIRA = World.abeto:Lerp(World.marrom, 0.45)
local COURO = World.vermelho:Lerp(World.preto, 0.4)
local VERDE = World.verde:Lerp(World.preto, 0.35)

local em = P.em
local vao = M.vao

local function porta(o: Kit.Obra, eixo: string, pos: number, v: Kit.Vao, inverte: boolean?)
	o:portaNoVao(eixo, pos, v, MADEIRA, World.latao, false, inverte)
end

-- Balança da justiça, de frente para -Z; `t` é a altura.
local function balanca(o: Kit.Obra, t: number, cor: Color3)
	local u = t / 10
	o:enfeite("Balanca", -1.8 * u, 1.8 * u, 0, 0.7 * u, -0.3, 0, cor)
	o:enfeite("Balanca", -0.3 * u, 0.3 * u, 0.7 * u, 9.4 * u, -0.3, 0, cor)
	o:enfeite("Balanca", -4 * u, 4 * u, 8 * u, 8.6 * u, -0.34, 0, cor)
	for _, s in { -1, 1 } do
		for _, d in { -1, 1 } do
			o:barra(
				"Balanca",
				Vector3.new(s * 3.8 * u, 8 * u, -0.15),
				Vector3.new((s * 3.8 + d * 1.4) * u, 4 * u, -0.15),
				0.16,
				0.16,
				cor
			)
		end
		o:enfeite("Balanca", (s * 3.8 - 1.7) * u, (s * 3.8 + 1.7) * u, 3.4 * u, 4 * u, -0.4, 0, cor)
	end
end

---------------------------------------------------------------------------------------------

local function estrutura(o: Kit.Obra)
	local g = o:grupo("Estrutura")
	g:laje("Chao", -30, 33, -67.6, 56, -1, -0.04, World.cinzaClaro, { { -27, 27, -52, FUNDOS + 0.5 } }, Mat.sidewalk)
	g:caixa("Embasamento", -27, 27, -1, PISO, -52, FUNDOS + 0.5, PEDRA)
	g:lance(-20, 20, -58, -52, 0, PISO, -1, PEDRA)
	for _, s in { -1, 1 } do
		-- muretas da escadaria com jardineiras
		local a, b = P.lados(s, 20, 27)
		g:caixa("Mureta", a, b, -1, PISO, -58, -52, PEDRA)
		Moveis.canteiro(em(g, s * 23.5, PISO, -55), 6, 5, { World.vermelho, World.quartzo })
	end
	-- paredes de fora
	local v = PISO
	local entrada = { vao(-8.4, -4.4, v, 10), vao(-3, 3, v, 10), vao(4.4, 8.4, v, 10) }
	local janelas = {}
	for _, x in { -21, -14, 14, 21 } do
		table.insert(janelas, { x - 1.8, x + 1.8, 5, 12 })
	end
	for _, x in { -21, -14, -7, 0, 7, 14, 21 } do
		table.insert(janelas, { x - 1.8, x + 1.8, 18, 25 })
	end
	local vaos = table.clone(janelas)
	for _, e in entrada do
		table.insert(vaos, e)
	end
	g:parede("x", FRENTE, -27, 27, PISO, TETO, 1, PEDRA, vaos, CLARO)
	for _, j in janelas do
		g:janela("x", FRENTE, j, MADEIRA, PEDRA)
	end
	for _, e in entrada do
		g:portaNoVao("x", FRENTE, e, MADEIRA, World.latao, true)
	end
	for _, s in { -1, 1 } do
		local lado = {}
		for _, z in { -10, -4 } do
			table.insert(lado, { z - 1.6, z + 1.6, 6, 12 })
			table.insert(lado, { z - 1.6, z + 1.6, 18, 25 })
		end
		for _, z in { 18, 26, 34, 42 } do
			table.insert(lado, { z - 1.6, z + 1.6, 16, 25 })
		end
		local fora, dentro = PEDRA, CLARO
		if s < 0 then
			g:parede("z", -26.5, FRENTE, FUNDOS + 0.5, PISO, TETO, 1, fora, lado, dentro)
		else
			g:parede("z", 26.5, FRENTE, FUNDOS + 0.5, PISO, TETO, 1, dentro, lado, fora)
		end
		for _, j in lado do
			g:janela("z", s * 26.5, j, MADEIRA, PEDRA)
		end
	end
	local saida = vao(-23, -19, PISO, 9)
	g:parede("x", FUNDOS, -27, 27, PISO, TETO, 1, CLARO, { saida }, PEDRA)
	porta(g, "x", FUNDOS, saida, true)
	g:lance(-24, -18, 55.8, 50.5, 0, PISO, -1, PEDRA)
	F.placa(g, "Entrada dos réus", -21, 13, FUNDOS + 0.6, 180, 9)
	-- telhado, cornija e platibanda
	g:laje("Cobertura", -27, 27, FRENTE - 0.5, FUNDOS + 0.5, TETO, TETO + 1, CLARO)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 26, 27.8)
		g:caixa("Platibanda", a, b, TETO, TETO + 2.6, FRENTE, FUNDOS + 0.5, PEDRA)
	end
	g:caixa("Platibanda", -27.8, 27.8, TETO, TETO + 2.6, FUNDOS - 0.5, FUNDOS + 1.2, PEDRA)
	-- pórtico: seis colunas, entablamento e frontão
	for _, x in { -23, -13.8, -5, 5, 13.8, 23 } do
		g:caixa("Base", x - 1.8, x + 1.8, PISO, PISO + 0.8, -51.6, -48, PEDRA)
		g:coluna("Coluna", x, -49.8, PISO + 0.8, 23, 2.7, CLARO)
		g:caixa("Capitel", x - 1.8, x + 1.8, 23, 24, -51.6, -48, PEDRA)
	end
	g:caixa("Entablamento", -27, 27, 24, TETO, -52, FRENTE - 0.5, CLARO)
	g:caixa("Cornija", -28, 28, TETO, TETO + 0.9, -53, FRENTE - 0.5, PEDRA)
	g:frontao(-27, 27, TETO + 0.9, TETO + 8.4, -52, FRENTE - 0.5, CLARO)
	g:letreiroGrande("FÓRUM", 0, 26, -52, 20, 3.8, CLARO, World.preto)
	balanca(em(g, 0, TETO + 1.5, -52), 5.4, World.latao)
	local n = o:grupo("LuzesDoPortico")
	for _, x in { -18, -9.4, 0, 9.4, 18 } do
		PatioPecas.luz(n:enfeite("Lampada", x - 1, x + 1, 23.8, 24, -47.6, -45.6, World.quartzo), 24, 0.3)
	end
	PatioPecas.noite(n)
	-- lajes e paredes de dentro
	P.piso(g, -X, X, FRENTE + 0.5, SALAS, PISO, World.quartzo, MARMORE)
	P.piso(g, -5, 5, SALAS, JURI, PISO, World.quartzo, MARMORE)
	g:laje("Laje", -X, X, FRENTE + 0.5, JURI + 10, A2 - LAJE, A2, CLARO, { ESCADA })
	P.piso(g, -20, X, FRENTE + 0.5, SALAS, A2, World.quartzo, MARMORE)
	P.piso(g, -5, 5, SALAS, JURI, A2, World.quartzo, MARMORE)
	for _, y in { PISO, A2 } do
		local alto = if y == PISO then A2 - LAJE else TETO
		for _, s in { -1, 1 } do
			local z0 = if y == A2 and s < 0 then -14 else SALAS
			local v2 = vao(-10, -6, y)
			g:parede("z", s * 5, z0, JURI, y, alto, 0.6, CLARO, { v2 })
			porta(g, "z", s * 5, v2, s < 0)
			local a, b = P.lados(s, 5, X)
			g:parede("x", z0, a, b, y, alto, 0.6, CLARO)
		end
		local v3 = vao(-3.2, 3.2, y, 9)
		g:parede("x", JURI, -X, X, y, alto, 1, CLARO, { v3 }, MADEIRA)
		porta(g, "x", JURI, v3)
		g:luminaria(0, alto, -12, 3, 1, 18, 0.24)
		g:luminaria(0, alto, -3, 3, 1, 18, 0.24)
	end
end

local function saguao(o: Kit.Obra)
	local g = o:grupo("Saguao")
	local q = em(g, 0, PISO, 0)
	-- detector de metais e raio X, ao lado da porta do meio
	for _, x in { -2.4, 2 } do
		q:caixa("Detector", x, x + 0.4, 0, 8, -37, -35.6, World.cinza)
	end
	q:enfeite("Detector", -2.4, 2.4, 8, 8.8, -37, -35.6, World.cinza)
	q:enfeite("Luz", -0.5, 0.5, 8.2, 8.6, -37.1, -37, World.lima, Mat.light)
	q:caixa("RaioX", 5.4, 9.4, 0, 2.4, -38, -31, World.cinza)
	q:caixa("RaioX", 5.2, 9.6, 2.4, 5.6, -36, -33, World.cinzaClaro)
	q:enfeite("Bandeja", 6, 8.8, 2.4, 2.8, -38, -36.4, World.azul)
	-- protocolo
	local b = em(q, -11, 0, -23.4)
	b:caixa("Balcao", -5.4, 5.4, 0, 3.3, -0.9, 0.9, MADEIRA, LENHO)
	b:caixa("Tampo", -5.7, 5.7, 3.3, 3.6, -1.2, 1.1, World.quartzo, MARMORE)
	b:letreiro("PROTOCOLO", 0, 1.8, -0.9, 7, 1.4, MADEIRA, World.latao)
	for _, x in { -2.6, 2.6 } do
		b:enfeite("Tela", x - 0.9, x + 0.9, 4.1, 5.3, 0, 0.2, World.preto)
		b:enfeite("Tela", x - 0.15, x + 0.15, 3.6, 4.1, 0, 0.2, World.cinza)
		Moveis.cadeira(em(b, x, 0, 2.9), VERDE)
	end
	b:ponto("protocolo", 0, 3, -3.6, 180)
	-- espera, à direita
	for _, z in { -36, -29.4 } do
		Moveis.sofa(em(q, 24, 0, z, 90), 5.6, VERDE)
	end
	Moveis.planta(em(q, 24, 0, -40), 6)
	Moveis.planta(em(q, 24, 0, -26.6 + 0.4), 5)
	Moveis.lustre(em(q, 0, 0, -30), 9.4, A2 - LAJE - PISO, 6, 26)
	for _, x in { -15, 15 } do
		q:luminaria(x, A2 - LAJE - PISO, -32, 3, 1.2, 22, 0.24)
	end
	F.placa(q, "Tribunal do júri", 0, 10.4, SALAS - 0.1, 0, 9)
	-- lambris e quadros nas paredes claras
	for _, y in { PISO, A2 } do
		P.lambri(g, "x", SALAS - 0.3, -1, 5, 18, y, 4.6)
		P.lambri(g, "z", 18, -1, SALAS - 7.4, SALAS - 0.3, y, 4.6)
		P.lambri(g, "z", X, -1, FRENTE + 0.5, SALAS - 7.4, y, 4.6)
		Moveis.quadro(em(g, 11.6, y, SALAS - 0.35), 7.4, 6, 4, if y == PISO then 1 else 2)
	end
	P.lambri(g, "x", SALAS - 0.3, -1, -20, -5, PISO, 4.6)
	P.lambri(g, "x", -14.3, -1, -X, -5, A2, 4.6)
	-- escada e elevador
	g:lance(ESCADA[1], ESCADA[2], ESCADA[3], ESCADA[4], PISO, A2, PISO, CLARO, COURO)
	g:guarda("z", ESCADA[2], ESCADA[3], ESCADA[4], A2, World.latao)
	g:guarda("x", ESCADA[3], ESCADA[1], ESCADA[2], A2, World.latao)
	g:barra(
		"Corrimao",
		Vector3.new(ESCADA[2], PISO + 3.4, ESCADA[3]),
		Vector3.new(ESCADA[2], A2 + 3.4, ESCADA[4]),
		0.35,
		0.35,
		World.latao
	)
	Elevador.construir(em(g, 21.8, 0, SALAS - 3.9), "Fórum", {
		{ nome = "Júri e cartório", sigla = "1", y = PISO, teto = A2 - LAJE },
		{ nome = "Biblioteca", sigla = "2", y = A2, teto = TETO },
	}, CLARO)
end

local function salas(o: Kit.Obra)
	local g = o:grupo("Salas")
	local q = em(g, 0, PISO, 0)
	local alto = A2 - LAJE - PISO
	-- cartório (direita): fiança, registros e processos
	q:enfeite("Piso", 5.3, X, 0, 0.06, SALAS + 0.3, JURI - 0.5, World.carvalho, Enum.Material.WoodPlanks)
	local b = em(q, 15.4, 0, -8, 90)
	b:caixa("Balcao", -9.2, 6.4, 0, 3.4, -0.8, 0.8, MADEIRA, LENHO)
	b:caixa("Tampo", -9.2, 6.6, 3.4, 3.7, -1.1, 1, World.quartzo, MARMORE)
	for _, r in { { -5.4, "FIANÇA", "pagar_fianca" }, { 2.6, "CARTÓRIO", "cartorio" } } :: { any } do
		b:letreiro(r[2], r[1], 1.8, -0.8, 6, 1.4, MADEIRA, World.latao)
		b:enfeite("Tela", r[1] - 0.9, r[1] + 0.9, 4.2, 5.4, 0.2, 0.4, World.preto)
		b:enfeite("Tela", r[1] - 0.15, r[1] + 0.15, 3.7, 4.2, 0.2, 0.4, World.cinza)
		b:ponto(r[3], r[1], 3, -3.4, 180)
		Moveis.cadeira(em(b, r[1], 0, 3), VERDE)
	end
	Moveis.estante(em(q, 25, 0, -13, 90), 8, 9, MADEIRA)
	Moveis.arquivo(em(q, 24.6, 0, -1.4, 90), 1)
	F.placa(q, "Cartório e fiança", 4.6, 10.2, -8, 90, 8)
	-- sala dos advogados (esquerda)
	q:enfeite("Piso", -X, -5.3, 0, 0.06, SALAS + 0.3, JURI - 0.5, World.carvalho, Enum.Material.WoodPlanks)
	for i, z in { -14, -2.4 } do
		local e = em(q, -20.6, 0, z, 90)
		Moveis.escrivaninha(e, 6, MADEIRA)
		Moveis.cadeira(em(e, 0, 0, 3), COURO)
		Moveis.cadeira(em(e, 0, 0, -3.2, 180), World.preto)
		e:ponto("mesa_do_advogado", if i == 1 then -3.9 else 3.9, 3, -3.2, 180):SetAttribute("mesa", i)
	end
	Moveis.estante(em(q, -10, 0, JURI - 1.4), 8, 9, MADEIRA)
	F.diploma(em(q, -15.4, 0, SALAS + 0.3, 180), 7)
	F.diploma(em(q, -11.6, 0, SALAS + 0.3, 180), 7)
	F.bandeira(em(q, -7, 0, SALAS + 1.6), VERDE, World.latao)
	-- balcão onde o Advogado pega casos
	q:ponto("advogado", -13, 3, -8, 90)
	F.placa(q, "Sala dos advogados", -4.6, 10.2, -8, -90, 9)
	for _, x in { -16, 16 } do
		q:luminaria(x, alto, -8, 6, 1.6, 24, 0.3)
	end

	-- 2º andar: biblioteca jurídica, gabinete do juiz e sala de conciliação
	local c = em(g, 0, A2, 0)
	local h = TETO - A2
	for _, x in { -12, 0, 12 } do
		F.estanteDupla(em(c, x, 0, -36), 8, 7)
		F.mesaDeLeitura(em(c, x, 0, -28), 8)
		c:luminaria(x, h, -31, 5, 1.4, 26, 0.3)
	end
	c:ponto("biblioteca_juridica", 0, 3, -20.8, 0)
	M.poltrona(em(c, 22.6, 0, -36, 90), COURO)
	Moveis.planta(em(c, 24, 0, -40), 6)
	-- gabinete
	c:enfeite("Piso", 5.3, X, 0, 0.06, SALAS + 0.3, JURI - 0.5, World.abeto, Enum.Material.WoodPlanks)
	Moveis.tapete(em(c, 15, 0, -8), 12, 10, COURO)
	local e = em(c, 18, 0, -8, 90)
	Moveis.escrivaninha(e, 9, MADEIRA)
	M.poltrona(em(e, 0, 0, 3.6), COURO)
	for _, x in { -2, 2 } do
		Moveis.cadeira(em(e, x, 0, -3.6, 180), COURO)
	end
	e:ponto("gabinete_do_juiz", 6, 3, -2.4, 180)
	Moveis.estante(em(c, 15, 0, JURI - 1.4), 14, 9, MADEIRA)
	F.bandeira(em(c, 24.4, 0, -15.4), VERDE, World.latao)
	F.placa(c, "Gabinete do juiz", 4.6, 10, -8, 90, 8)
	c:luminaria(15, h, -8, 6, 1.6, 26, 0.32)
	-- conciliação
	c:enfeite("Piso", -X, -5.3, 0, 0.06, -13.7, JURI - 0.5, World.carvalho, Enum.Material.WoodPlanks)
	Moveis.mesaDeReuniao(em(c, -17, 0, -5.4), 11, 4.4, MADEIRA, VERDE)
	c:ponto("conciliacao", -8.4, 3, -3, 90)
	F.placa(c, "Conciliação", -4.6, 10, -8, -90, 7)
	c:luminaria(-16, h, -6, 6, 1.6, 24, 0.3)
end

---------------------------------------------------------------------------------------------
-- Tribunal do júri

-- Banco comprido de madeira; quem senta olha para +Z.
local function banco(o: Kit.Obra, comprimento: number)
	local m = comprimento / 2
	o:caixa("Banco", -m, m, 1.3, 1.7, -0.9, 0.9, MADEIRA, LENHO)
	o:caixa("Banco", -m, m, 1.7, 4.2, -1.2, -0.9, MADEIRA, LENHO)
	for _, x in { -m, m - 0.4 } do
		o:caixa("Banco", x, x + 0.4, 0, 2.9, -1.2, 1, MADEIRA, LENHO)
	end
end

local function tribunal(o: Kit.Obra)
	local g = o:grupo("Tribunal")
	local q = em(g, 0, PISO, 0)
	local alto = TETO - PISO
	q:enfeite("Piso", -X, X, 0, 0.06, JURI + 0.5, FUNDOS - 0.5, World.carvalho, Enum.Material.WoodPlanks)
	q:enfeite("Passadeira", -2.6, 2.6, 0.06, 0.12, JURI + 0.5, 24, COURO, TECIDO)
	-- lambris altos nas paredes
	for _, s in { -1, 1 } do
		P.lambri(g, "z", s * X, -s, JURI + 0.5, FUNDOS - 0.5, PISO, 11)
		for _, z in { 14, 22, 30, 38, 46 } do
			q:enfeite("Pilastra", s * 25.4 - 0.4, s * 25.4 + 0.4, 0, alto, z - 0.6, z + 0.6, MADEIRA, LENHO)
		end
	end
	-- público
	for i = 0, 3 do
		for _, s in { -1, 1 } do
			banco(em(q, s * 12.4, 0, 7 + i * 3.8), 16)
		end
	end
	q:ponto("publico_do_juri", 0, 3, 10, 180)
	-- balaustrada entre o público e o plenário
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 3, 22.4)
		q:caixa("Balaustrada", a, b, 2.9, 3.4, 22.4, 23, MADEIRA, LENHO)
		q:caixa("Balaustrada", a, b, 0, 0.5, 22.4, 23, MADEIRA, LENHO)
		for i = 0, 8 do
			local x = s * (3.4 + i * 2.35)
			q:caixa("Balaustre", x - 0.25, x + 0.25, 0.5, 2.9, 22.5, 22.9, MADEIRA, LENHO)
		end
		-- mesas da acusação e da defesa, de frente para o juiz
		local t = em(q, s * 10, 0, 28.6, 180)
		t:caixa("Mesa", -4.4, 4.4, 2.7, 3.1, -1.6, 1.6, MADEIRA, LENHO)
		t:caixa("Mesa", -4.2, 4.2, 0, 2.7, -1.4, -1, MADEIRA, LENHO)
		for _, x in { -2.2, 2.2 } do
			Moveis.cadeira(em(t, x, 0, 2.8), COURO)
			t:enfeite("Papel", x - 0.7, x + 0.7, 3.1, 3.16, -0.6, 0.6, World.branco)
		end
		t:enfeite("Microfone", -0.06, 0.06, 3.1, 4.4, -0.9, -0.78, World.preto)
		t:letreiro(if s < 0 then "DEFESA" else "ACUSAÇÃO", 0, 1.6, -1.4, 5, 1.2, MADEIRA, World.latao)
	end
	q:ponto("defesa", -4, 3, 28.6, 180)
	q:ponto("acusacao", 4, 3, 28.6, 180)
	q:ponto("reu", -17, 3, 28.6, 180)
	-- estrado e bancada do juiz
	q:caixa("Estrado", -13, 18, 0, DESCIDA, 40, FUNDOS - 0.5, MADEIRA, LENHO)
	q:lance(13.6, 18, 36, 40, 0, DESCIDA, 0, MADEIRA)
	local j = em(q, 0, DESCIDA, 41.6)
	j:caixa("Bancada", -11, 11, 0, 3.8, -1, 0.4, MADEIRA, LENHO)
	j:caixa("Tampo", -11.3, 11.3, 3.8, 4.1, -1.3, 1.2, World.quartzo, MARMORE)
	j:enfeite("Bancada", -4, 4, -DESCIDA, 4.9, -1.5, -1, MADEIRA, LENHO)
	balanca(em(j, 0, -1.2, -1.5), 5, World.latao)
	for _, x in { -7, 0, 7 } do
		local a = if x == 0 then 1.4 else 0
		local t = em(j, x, 0, 4)
		t:caixa("Cadeira", -1.4, 1.4, 1.5, 2.1, -1.2, 1.2, COURO)
		t:caixa("Cadeira", -1.4, 1.4, 2.1, 6 + a, 0.9, 1.4, COURO)
		t:enfeite("Cadeira", -1.6, 1.6, 6 + a, 6.5 + a, 0.8, 1.5, World.latao)
		t:enfeite("Pe", -0.3, 0.3, 0, 1.5, -0.3, 0.3, World.latao)
		j:enfeite("Papel", x - 0.7, x + 0.7, 4.1, 4.16, -0.4, 0.6, World.branco)
	end
	-- martelo
	j:enfeite("Martelo", 1.6, 2.6, 4.1, 4.3, -0.4, 0.4, World.marrom)
	j:enfeite("Martelo", 1.8, 2.4, 4.3, 4.8, -0.5, 0.5, World.marrom)
	q:ponto("juiz", 3.6, DESCIDA + 3, 45.6, 0)
	-- painel de madeira com a balança, atrás do juiz
	local p = em(q, 0, 0, FUNDOS - 0.5)
	p:enfeite("Painel", -14, 14, DESCIDA, 22, -0.5, 0, MADEIRA, LENHO)
	for i = 0, 8 do
		p:enfeite("Regua", -13.7 + i * 3.4, -13.5 + i * 3.4, DESCIDA, 22, -0.62, -0.5, World.latao)
	end
	balanca(em(p, 0, 10.4, -0.6), 6.4, World.latao)
	p:letreiro("JUSTIÇA PARA TODOS", 0, 18.8, -0.6, 20, 2, MADEIRA, World.latao)
	for _, s in { -1, 1 } do
		F.bandeira(em(q, s * 11.8, DESCIDA, 47.6), if s < 0 then VERDE else World.azul, World.latao)
	end
	-- testemunha, à esquerda do juiz; escrivão, à direita
	local t = em(q, -17.6, 0, 37)
	t:caixa("Estrado", -3, 3, 0, 0.8, -2.6, 2.6, MADEIRA, LENHO)
	t:caixa("Grade", -3, 3, 0.8, 3.8, -2.6, -2.2, MADEIRA, LENHO)
	t:caixa("Grade", -3, -2.6, 0.8, 3.8, -2.2, 2.6, MADEIRA, LENHO)
	Moveis.cadeira(em(t, -1, 0.8, 0.9), COURO)
	t:ponto("testemunha", 1.6, 3.8, 0.4, 0)
	Moveis.escrivaninha(em(q, 7, 0, 36), 5, MADEIRA)
	Moveis.cadeira(em(q, 7, 0, 38.4), VERDE)
	-- jurados: duas fileiras de cinco, viradas para o meio
	for f = 0, 1 do
		local x = 21 + f * 2.8
		q:caixa("Arquibancada", x - 1.3, x + 1.5, 0, 0.5 + f * 1.1, 24.6, 35.4, MADEIRA, LENHO)
		for i = 0, 4 do
			Moveis.cadeira(em(q, x + 0.1, 0.5 + f * 1.1, 26 + i * 2.1, 90), VERDE)
		end
	end
	q:caixa("Grade", 18.6, 19, 0, 3.2, 26.4, 35.4, MADEIRA, LENHO)
	q:ponto("jurados", 17, 3, 31, -90)
	-- galeria do 2º andar
	g:guarda("x", JURI + 9.8, -X, X, A2, World.latao)
	g:enfeite("Borda", -X, X, A2 - LAJE - 0.4, A2 + 0.2, JURI + 9.9, JURI + 10.2, MADEIRA, LENHO)
	for _, x in { -14, 14 } do
		g:coluna("Coluna", x, JURI + 9.4, PISO, A2 - LAJE, 1.2, World.latao)
	end
	for _, s in { -1, 1 } do
		banco(em(g, s * 14, A2, JURI + 5.6), 18)
	end
	g:ponto("galeria_do_juri", 0, A2 + 3, JURI + 6, 180)
	-- lustres
	for _, z in { 20, 34 } do
		for _, x in { -11, 11 } do
			Moveis.lustre(em(q, x, 0, z), 17, alto, 6, 32)
		end
	end
	for _, x in { -14, 0, 14 } do
		q:luminaria(x, A2 - LAJE - PISO, JURI + 5, 3, 1, 18, 0.24)
	end
	q:luminaria(0, alto, 44, 14, 1.4, 34, 0.34)
end

function Forum.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * Forum.ORIGEM)
	estrutura(o)
	saguao(o)
	salas(o)
	tribunal(o)
	for _, s in { -1, 1 } do
		M.jardineira(em(o, s * 24, 0, -61.6), 3.4, 11, 5)
	end
end

return Forum
