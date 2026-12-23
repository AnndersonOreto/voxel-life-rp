--!strict
-- Jornal (VOX-29): redação moderna de concreto claro e vidro, na esquina da Avenida Central
-- com a Rua Leste da Praça.
--
--   Térreo    recepção e, atrás do vidro que dá para a avenida, a gráfica com a rotativa;
--             expedição nos fundos, com porta para o pátio das vans.
--   2º andar  redação aberta, sala de pauta e arquivo.
--   3º andar  editor-chefe, diagramação, estúdio de fotos e vídeo e copa.
--
-- Coordenadas: o meio do lote "jornal" (60 x 78) em (0, 0); z negativo = Rua Leste da Praça;
-- x negativo = Avenida Central. A banca principal fica na praça da frente; atrás do prédio
-- (z de 39 a 65) fica o pátio de carga.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Elevador = require(script.Parent.Elevador)
local Estacionamento = require(script.Parent.Estacionamento)
local H = require(script.Parent.HospitalMoveis)
local J = require(script.Parent.JornalMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local MARMORE = Enum.Material.Marble
local TABUA = Enum.Material.WoodPlanks
local TECIDO = Enum.Material.Fabric

local Jornal = {}

Jornal.LARGURA = 60
Jornal.FUNDO = 78
Jornal.ALEM = { { -36, 32, -42, 67 } }

local PISO, A2, A3, COB = 1, 15, 29, 43
local LAJE = 1
Jornal.NIVEIS = { terreo = PISO, a2 = A2, a3 = A3 }

-- paredes de fora; o núcleo (elevador, escada e banheiro) fica em x > NX, z de NZ a NF
local X, ZF, ZT = 27, -26, 36
local NX, NZ, NF = 8, -1, 16
local ESCADA = { 16.7, 26.5, NZ + 0.3, NF }

local em = P.em
local vao, porta, vidraca = M.vao, M.porta, M.vidraca
local CONCRETO, GRAFITE, PAREDE, VERMELHO = J.CONCRETO, J.GRAFITE, J.PAREDE, J.VERMELHO

---------------------------------------------------------------------------------------------
-- Casca

local function casca(o: Kit.Obra)
	o:laje("Base", -X - 0.5, X + 0.5, ZF - 0.5, ZT + 0.5, -1, PISO, World.cinzaClaro)
	for _, y in { A2, A3 } do
		o:laje("Laje", -X + 0.5, X - 0.5, ZF + 0.5, ZT - 0.5, y - LAJE, y, World.branco, { ESCADA })
	end
	o:laje("Laje", -X - 1.4, X + 1.4, ZF - 2.4, ZT + 1.4, COB - LAJE, COB, CONCRETO)
	for i, y in { PISO, A2, A3 } do
		local y1 = if y == A3 then COB - LAJE else y + 14
		local h = if i == 1 then 11 else 9.4
		local p = if i == 1 then y + 0.8 else y + 1.6
		-- frente (oeste)
		local f = if i == 1
			then { vao(-24.6, -6.4, p, h), vao(-4, 4, y, 9.4), vao(6.4, 24.6, p, h) }
			else { vao(-24.6, 24.6, p, h) }
		o:parede("x", ZF, -X - 0.5, X + 0.5, y, y1, 1, CONCRETO, f, PAREDE)
		-- avenida (sul): vidro de ponta a ponta; a gráfica aparece da rua
		local a = { vao(-23.6, -6, p, h), vao(-2.6, 33.4, p, h) }
		o:parede("z", -X, ZF + 0.5, ZT - 0.5, y, y1, 1, CONCRETO, a, PAREDE)
		-- norte (faculdade) e fundos
		local n = { vao(-23.6, -9, p, h), vao(20, 33, y + 4, 7) }
		o:parede("z", X, ZF + 0.5, ZT - 0.5, y, y1, 1, PAREDE, n, CONCRETO)
		local t = { vao(-24, -10, y + 4, 7), vao(-7, 5.6, y + 4, 7) }
		local fundos = table.clone(t)
		local doca = vao(12, 22, y, 9.4)
		if i == 1 then
			table.insert(fundos, doca)
		else
			local v = vao(10, 24.6, y + 4, 7)
			table.insert(fundos, v)
			table.insert(t, v)
		end
		o:parede("x", ZT, -X - 0.5, X + 0.5, y, y1, 1, PAREDE, fundos, CONCRETO)
		for k, v in f do
			if i == 1 and k == 2 then
				M.portaDeVidro(o, "x", ZF, v)
			else
				vidraca(o, "x", ZF, v, 4.8)
			end
		end
		for _, v in a do
			vidraca(o, "z", -X, v, 4.8)
		end
		for _, v in n do
			vidraca(o, "z", X, v, 4.8)
		end
		for _, v in t do
			vidraca(o, "x", ZT, v, 4.8)
		end
		if i == 1 then
			-- porta de enrolar da expedição, recolhida no alto
			o:enfeite("Enrolar", 11.6, 22.4, y + 8.6, y + 10.6, ZT + 0.5, ZT + 1.6, World.pedra)
			for _, x in { 11.7, 22.3 } do
				o:enfeite("Trilho", x - 0.2, x + 0.2, y, y + 9, ZT + 0.5, ZT + 0.9, GRAFITE)
			end
		else
			-- brises horizontais na frente e na avenida
			for _, d in { 0.6, 9.8 } do
				o:enfeite("Brise", -X - 1.2, X + 0.5, y + d + 0.4, y + d + 0.8, ZF - 1.8, ZF - 0.5, GRAFITE)
				o:enfeite("Brise", -X - 1.8, -X - 0.5, y + d + 0.4, y + d + 0.8, ZF - 1.8, ZT + 0.5, GRAFITE)
			end
		end
	end
	-- letreiro de notícias que dá a volta na esquina, entre o térreo e o 2º andar
	local texto = "ÚLTIMAS NOTÍCIAS   •   PREFEITURA ANUNCIA OBRAS   •   FACULDADE ABRE MATRÍCULAS"
	for _, p in { { 0, ZF - 0.5, 0, 53 }, { -X - 0.5, 5, 90, 60 } } do
		local l = em(o, p[1], 13.6, p[2], p[3])
		l:enfeite("Painel", -p[4] / 2 - 0.4, p[4] / 2 + 0.4, -1.2, 1.2, -0.6, 0, GRAFITE)
		local t = l:letreiro(texto, 0, 0, -0.35, p[4], 1.8, World.preto, World.laranja)
		t.Name = "LetreiroDeNoticias"
		for _, g in t:GetChildren() do
			if g:IsA("SurfaceGui") then
				g.LightInfluence = 0
			end
		end
	end
	-- lâmina vermelha com o nome na esquina
	o:caixa("Lamina", -X - 2.6, -X + 1.4, 15.4, 54, ZF - 2.6, ZF - 0.5, VERMELHO)
	for i, c in { "J", "O", "R", "N", "A", "L" } do
		local y = 51.4 - (i - 1) * 5.4
		em(o, -X - 0.6, y, ZF - 2.6):letreiro(c, 0, 0, 0.1, 3.6, 4.6, VERMELHO, World.quartzo)
		em(o, -X - 2.6, y, ZF - 1.5, 90):letreiro(c, 0, 0, 0.1, 2, 4.6, VERMELHO, World.quartzo)
	end
	M.jardimVertical(em(o, X + 0.5, 0, 5.5, -90), 22, 1.4, 40)
	-- cobertura da porta
	o:caixa("Marquise", -7, 7, 11.4, 12.2, ZF - 6, ZF - 0.5, GRAFITE)
	em(o, 0, 11.8, ZF - 6):letreiro("JORNAL VOXEL", 0, 0, 0.1, 12, 1.4, GRAFITE, World.quartzo)
	local g = o:grupo("LuzDaEntrada")
	for _, x in { -4, 4 } do
		PatioPecas.luz(g:enfeite("Lampada", x - 1.4, x + 1.4, 11.2, 11.4, ZF - 3.6, ZF - 3, World.betula), 18, 0.35)
	end
	PatioPecas.noite(g)
end

local function cobertura(o: Kit.Obra)
	local y = COB
	for _, r in
		{
			{ -X - 1.4, X + 1.4, ZF - 2.4, ZF - 1.6 },
			{ -X - 1.4, X + 1.4, ZT + 0.6, ZT + 1.4 },
			{ -X - 1.4, -X - 0.6, ZF - 1.6, ZT + 0.6 },
			{ X + 0.6, X + 1.4, ZF - 1.6, ZT + 0.6 },
		}
	do
		o:caixa("Platibanda", r[1], r[2], y, y + 2.4, r[3], r[4], CONCRETO)
	end
	o:caixa("CasaDeMaquinas", NX, X - 1, y, y + 8, NZ, NF, GRAFITE)
	for i = 0, 2 do
		o:caixa("Ar", -20 + i * 8, -15 + i * 8, y, y + 3.4, 24, 29, World.pedra)
		o:coluna("Helice", -17.5 + i * 8, 26.5, y + 3.4, y + 3.6, 3.6, World.preto, false)
	end
	-- antena de transmissão e parabólicas
	local a = em(o, -12, y, 6)
	a:caixa("BaseDaAntena", -3, 3, 0, 0.8, -3, 3, CONCRETO)
	for i = 0, 5 do
		local r0, r1 = 2.4 - i * 0.36, 2.4 - (i + 1) * 0.36
		local y0, y1 = 0.8 + i * 5, 0.8 + (i + 1) * 5
		for k = 0, 3 do
			local t0 = k * math.pi / 2 + math.pi / 4
			local t1 = t0 + math.pi / 2
			local de = Vector3.new(math.cos(t0) * r0, y0, math.sin(t0) * r0)
			local cor = if i % 2 == 0 then VERMELHO else World.branco
			a:barra("Antena", de, Vector3.new(math.cos(t0) * r1, y1, math.sin(t0) * r1), 0.35, 0.35, cor)
			a:barra("Antena", de, Vector3.new(math.cos(t1) * r1, y1, math.sin(t1) * r1), 0.18, 0.18, cor)
		end
	end
	a:enfeite("Antena", -0.12, 0.12, 30.8, 38, -0.12, 0.12, World.branco)
	local g = a:grupo("LuzDaAntena")
	PatioPecas.luz(g:enfeite("Lampada", -0.4, 0.4, 37.6, 38.4, -0.4, 0.4, World.vermelho), 12, 0.6)
	PatioPecas.noite(g)
	for i, p in { { -20, -10 }, { 2, -14 } } do
		local d = em(o, p[1], y, p[2], 30 + i * 40)
		d:caixa("Pe", -0.5, 0.5, 0, 3.4, -0.5, 0.5, GRAFITE)
		local prato = d:em(CFrame.new(0, 4.6, 0) * CFrame.Angles(math.rad(35), 0, 0))
		prato:disco("Parabolica", 0, 0, -0.4, 5.4, 0.3, World.branco)
		prato:disco("Parabolica", 0, 0, -0.7, 4.6, 0.3, World.cinzaClaro)
		prato:enfeite("Receptor", -0.15, 0.15, -0.15, 0.15, -2.6, -0.8, GRAFITE)
	end
end

---------------------------------------------------------------------------------------------
-- Núcleo

local function nucleo(o: Kit.Obra)
	local g = o:grupo("Nucleo")
	for i, y in { PISO, A2, A3 } do
		local teto = if y == A3 then COB - LAJE else y + 13
		if y ~= A3 then
			local e = g:grupo("Escada")
			local ym = y + 7
			local fundo = if i == 1 then y else nil
			local z0, z1 = NZ + 0.3, 11
			e:lance(16.7, 21.3, z0, z1, y, ym, fundo, World.branco, GRAFITE)
			e:lance(21.9, 26.5, z1, z0, ym, y + 14, fundo, World.branco, GRAFITE)
			e:caixa("Patamar", 16.7, 26.5, if i == 1 then y else ym - 0.8, ym, z1, NF, World.branco)
			e:caixa("Divisa", 21.3, 21.9, y, y + 17.4, z0 + 0.7, z1, PAREDE)
			e:luminaria(21.6, ym + 5.8, 14, 5, 0.9, 16, 0.25)
		else
			g:guarda("x", ESCADA[3], 16.7, 21.3, y, GRAFITE)
		end
		local wc = vao(9.6, 13.2, y)
		g:parede("z", NX, NZ, NF + 0.6, y, teto, 0.6, PAREDE, { wc })
		porta(g, "z", NX, wc)
		g:parede("z", 16.4, NZ, NF, y, teto, 0.6, PAREDE)
		g:parede("x", NF + 0.3, NX + 0.3, X - 0.5, y, teto, 0.6, PAREDE)
		g:caixa("Verga", 16.7, X - 0.5, y + 9.4, teto, NZ, NZ + 0.6, PAREDE)
		J.placa(g, "Escada", 21.6, y + 10.8, NZ - 0.05, 0, 6)
		J.placa(g, "Banheiro", NX - 0.35, y + 9.8, 11.4, 90, 5)
		-- banheiro atrás do elevador
		P.piso(g, NX + 0.3, 16.1, NZ + Elevador.FUNDO, NF, y, World.cinzaClaro, MARMORE)
		M.vaso(em(g, 14.4, y, 14.4))
		H.pia(em(g, 14.8, y, 9, 90))
		g:luminaria(12, teto, 11, 3, 1, 14, 0.25, true)
	end
	Elevador.construir(em(g, 12.2, 0, NZ + Elevador.FUNDO / 2), "Jornal", {
		{ nome = "Recepção", sigla = "T", y = PISO, teto = A2 - LAJE },
		{ nome = "Redação", sigla = "2", y = A2, teto = A3 - LAJE },
		{ nome = "Estúdio e chefia", sigla = "3", y = A3, teto = COB - LAJE },
	}, PAREDE)
end

---------------------------------------------------------------------------------------------
-- Térreo

local DIV = -4.4 -- vidro entre a recepção e a gráfica

local function terreo(o: Kit.Obra)
	local y, teto = PISO, A2 - LAJE
	P.piso(o, -26.5, 26.5, -25.5, DIV, y, World.quartzo, MARMORE)
	P.piso(o, NX, 26.5, DIV, NZ, y, World.quartzo, MARMORE)
	-- recepção de frente para a porta, com a primeira página gigante atrás
	local r = em(o, 0, y, -11)
	r:caixa("Balcao", -5, 5, 0, 3.2, -1, 1, GRAFITE)
	r:caixa("Tampo", -5.3, 5.3, 3.2, 3.6, -1.3, 1.3, World.quartzo, MARMORE)
	r:enfeite("Friso", -5.02, 5.02, 0.4, 0.8, -1.05, -1, VERMELHO)
	r:letreiro("RECEPÇÃO", 0, 2, -1, 6, 1.2, GRAFITE, World.quartzo)
	r:enfeite("Tela", -3.4, -1.4, 4.1, 5.4, 0, 0.2, World.preto)
	Moveis.cadeira(em(r, -2, 0, 2.8), World.preto)
	r:ponto("recepcao", 0, 3, -4, 180)
	J.capa(em(o, -1.8, y, DIV - 0.35), 7.2, 7, 9.4, "EDIÇÃO ESPECIAL", 1)
	-- espera com jornais, e história do jornal na parede do norte
	Moveis.tapete(em(o, -17.4, y, -16), 13, 12, VERMELHO)
	Moveis.sofa(em(o, -17.4, y, -20.4, 180), 9, GRAFITE)
	Moveis.sofa(em(o, -17.4, y, -11), 9, GRAFITE)
	Moveis.mesaDeCentro(em(o, -17.4, y, -15.8), 5, 2.6)
	J.expositor(em(o, -24.6, y, -7.2, -90))
	Moveis.planta(em(o, -24.6, y, -23.6), 7)
	Moveis.planta(em(o, 24.6, y, -23.6), 7)
	H.longarina(em(o, 24.8, y, -14, 90), 3, VERMELHO)
	Moveis.caixaEletronico(em(o, 12.4, y, -23.9, 180))
	for _, p in { { -17, -16 }, { 0, -17 }, { 17, -16 }, { 14, -4 } } do
		o:luminaria(p[1], teto, p[2], 6, 1, 21, 0.2, true)
	end
	J.placa(o, "Expedição e escada", 17, y + 11.6, DIV - 1, 0, 9)

	-- gráfica: rotativa com a esteira de jornais, atrás do vidro
	P.piso(o, -26.5, NX - 0.3, DIV, ZT - 0.5, y, World.cinza, Mat.sidewalk)
	local entra = vao(3.4, 7, y)
	o:parede("x", DIV, -26.5, NX + 0.3, y, teto, 0.5, PAREDE, { vao(-25, -5.6, y + 1.4, 9), entra })
	vidraca(o, "x", DIV, vao(-25, -5.6, y + 1.4, 9), 4.8)
	porta(o, "x", DIV, entra)
	J.rotativa(em(o, -12, y, 9, 90))
	o:ponto("grafica", -3, y + 3, 6, 90)
	for i = 0, 2 do
		J.bobina(em(o, -22 + i * 4.6, y, 32))
	end
	for i = 0, 1 do
		J.pilha(em(o, -4 + i * 4, y, 32.6), 3 + i)
	end
	J.placa(o, "Gráfica", 5.2, y + 9.8, DIV - 0.3, 0, 6)
	for _, z in { 3, 15, 28 } do
		for _, x in { -19, -4 } do
			o:luminaria(x, teto, z, 6, 0.9, 20, 0.2, true)
		end
	end

	-- expedição
	P.piso(o, NX - 0.3, 26.5, NF + 0.6, ZT - 0.5, y, World.cinza, Mat.sidewalk)
	local passa = vao(24, 31, y, 9)
	o:parede("z", NX, NF + 0.6, ZT - 0.5, y, teto, 0.6, PAREDE, { passa })
	J.prateleira(em(o, 25.2, y, 24, 90), 10)
	for i = 0, 2 do
		J.pilha(em(o, 11.6 + i * 3.6, y, 19), 2 + i % 2 * 2)
	end
	J.carrinho(em(o, 11, y, 33, 90))
	o:ponto("expedicao", 16.4, y + 3, 25.4, 0)
	o:luminaria(17, teto, 26, 6, 0.9, 20, 0.22, true)
end

---------------------------------------------------------------------------------------------
-- 2º andar: redação

local function redacao(o: Kit.Obra)
	local y, teto = A2, A3 - LAJE
	P.piso(o, -26.5, NX - 0.3, -25.5, ZT - 0.5, y, World.cinzaClaro:Lerp(World.azul, 0.12), TECIDO)
	P.piso(o, NX - 0.3, 26.5, -7, NZ, y, World.cinzaClaro:Lerp(World.azul, 0.12), TECIDO)
	-- ilhas de quatro mesas
	for i = 0, 3 do
		for k = 0, 1 do
			local c = em(o, -19 + k * 14.4, y, -17 + i * 12.7)
			J.ilha(c, (i + k) % 2 == 0)
			c:ponto("redacao", 0, 3, -5.4, 180)
		end
	end
	-- parede das telas, com os relógios do mundo
	local t = em(o, NX - 0.3, y, 28.4, 90)
	for k = 0, 1 do
		Moveis.tv(em(t, -3.1 + k * 6.2, 0, 0), 7, 5.6)
	end
	t:letreiro("ÚLTIMA HORA", 0, 10.2, 0, 11, 1.4, VERMELHO, World.quartzo)
	-- pauta
	local pauta = vao(9.4, 13, y)
	P.piso(o, NX + 0.3, 26.5, -25.5, -7.3, y, World.carvalho, TABUA)
	o:parede("z", NX, -25.5, -7, y, teto, 0.6, PAREDE, { vao(-24, -9, y + 1.4, 9) })
	vidraca(o, "z", NX, vao(-24, -9, y + 1.4, 9), 5)
	o:parede("x", -7.3, NX + 0.3, 26.5, y, teto, 0.6, PAREDE, { pauta })
	porta(o, "x", -7.3, pauta, true)
	Moveis.mesaDeReuniao(em(o, 17, y, -18.6), 11, 4.6, World.betula, GRAFITE)
	J.quadroDePauta(em(o, 20.4, y, -7.6), 9)
	J.placa(o, "Reunião de pauta", 11.2, y + 10.4, -6.95, 180, 8)
	o:ponto("pauta", 20.4, y + 3, -11, 0)
	o:luminaria(17, teto, -17, 7, 2, 22, 0.24, true)
	-- arquivo
	P.piso(o, NX + 0.3, 26.5, NF + 0.6, ZT - 0.5, y, World.abeto, TABUA)
	local arq = vao(16.9, 20.4, y) -- ao lado da parede das telas
	o:parede("z", NX, NF + 0.6, ZT - 0.5, y, teto, 0.6, PAREDE, { arq })
	porta(o, "z", NX, arq)
	J.placa(o, "Arquivo", NX - 0.35, y + 9.8, 18.4, 90, 4)
	for i = 0, 1 do
		Moveis.estante(em(o, 25.6, y, 23.6 + i * 7, 90), 6.6, 9, GRAFITE)
	end
	Moveis.arquivo(em(o, 14.4, y, 34), 3)
	Moveis.arquivo(em(o, 22.6, y, 34), 2)
	Moveis.escrivaninha(em(o, 16.6, y, 26, 180), 6, World.betula)
	Moveis.cadeira(em(o, 16.6, y, 23.2, 180), World.preto)
	o:ponto("arquivo", 12, y + 3, 28.8, 0)
	o:luminaria(17, teto, 26, 6, 1, 21, 0.24, true)
	for _, z in { -18, -5, 8, 21, 32 } do
		for _, x in { -19, -5 } do
			o:luminaria(x, teto, z, 7, 0.8, 20, 0.18, true)
		end
	end
	o:luminaria(17, teto, -4, 6, 0.8, 16, 0.18, true)
	Moveis.planta(em(o, 5.6, y, -23.6), 7)
	Moveis.planta(em(o, -24.6, y, 33.8), 7)
end

---------------------------------------------------------------------------------------------
-- 3º andar

local function chefia(o: Kit.Obra)
	local y, teto = A3, COB - LAJE
	local tapete = World.cinzaClaro:Lerp(World.azul, 0.12)
	P.piso(o, -26.5, 26.5, -7, NZ, y, tapete, TECIDO)
	P.piso(o, -26.5, NX - 0.3, NZ, 1.7, y, tapete, TECIDO)
	P.piso(o, 2.6, NX - 0.3, 1.7, ZT - 0.5, y, tapete, TECIDO)
	-- editor-chefe, na esquina
	P.piso(o, -26.5, -6.3, -25.5, -7.3, y, World.abeto, TABUA)
	local ed = vao(-11, -7.4, y)
	o:parede("z", -6, -25.5, -7, y, teto, 0.6, PAREDE)
	o:parede("x", -7.3, -26.5, -6.3, y, teto, 0.6, PAREDE, { vao(-25, -13, y + 1.4, 9), ed })
	vidraca(o, "x", -7.3, vao(-25, -13, y + 1.4, 9), 4)
	porta(o, "x", -7.3, ed, true)
	Moveis.tapete(em(o, -17, y, -16.6), 13, 10, VERMELHO)
	Moveis.escrivaninha(em(o, -18, y, -18.6, 180), 8.4, World.abeto)
	Moveis.cadeira(em(o, -18, y, -21.6, 180), World.preto)
	for _, x in { -20, -16 } do
		Moveis.cadeira(em(o, x, y, -14), World.cinza)
	end
	for i = 0, 1 do
		J.capa(em(o, -6.3, y, -22 + i * 5.4, 90), 6.6, 3.6, 5, ({ "ELEIÇÕES", "ILHA CRESCE" })[i + 1], i)
	end
	o:ponto("editor_chefe", -16.6, y + 3, -10.6, 0)
	J.placa(o, "Editor-chefe", -9.2, y + 10.4, -6.95, 180, 8)
	o:luminaria(-17, teto, -17, 6, 3, 22, 0.24)
	-- diagramação
	P.piso(o, -5.7, 26.5, -25.5, -7, y, tapete, TECIDO)
	for i = 0, 1 do
		local c = em(o, 3 + i * 14.4, y, -17)
		J.ilha(c, i == 0)
		c:ponto("diagramacao", 0, 3, 5.4, 0)
	end
	J.mesaDeLuz(em(o, 24, y, -11, 90))
	em(o, 9, teto - 1.4, -7):letreiro("DIAGRAMAÇÃO E ARTE", 0, 0, 0, 15, 1.4, GRAFITE, World.quartzo)
	for _, x in { 3, 17 } do
		o:luminaria(x, teto, -17, 7, 0.8, 21, 0.2, true)
	end
	-- estúdio
	local est = vao(-3.4, 1.4, y, 9)
	P.piso(o, -26.5, 2, 2, ZT - 0.5, y, World.cinza, TABUA)
	o:parede("x", 1.7, -26.5, 2.6, y, teto, 0.6, PAREDE, { est })
	o:parede("z", 2.3, 2, ZT - 0.5, y, teto, 0.6, GRAFITE, nil, PAREDE)
	porta(o, "x", 1.7, est)
	J.placa(o, "Estúdio", -1, y + 10.8, 1.35, 0, 6)
	J.estudio(em(o, -12.4, y, 19), teto - y)
	-- copa, no fim do corredor
	local copa = vao(24, 30, y, 9)
	o:parede("z", NX, NF + 0.6, ZT - 0.5, y, teto, 0.6, PAREDE, { copa })
	P.piso(o, NX - 0.3, 26.5, NF + 0.6, ZT - 0.5, y, World.quartzo, MARMORE)
	H.maquina(em(o, 25, y, 22, 90), VERMELHO)
	H.bancada(em(o, 16, y, NF + 1.8, 180), 9)
	o:caixa("Cafeteira", 13, 14.8, y + 3.3, y + 5.2, NF + 1.2, NF + 2.4, World.vermelho)
	for _, x in { 15.8, 22.6 } do
		H.mesaRedonda(em(o, x, y, 31, 180), VERMELHO)
	end
	J.placa(o, "Copa", NX - 0.35, y + 10.4, 27, 90, 4)
	o:ponto("copa", 15.4, y + 3, 22.6, 180)
	o:luminaria(17, teto, 27, 6, 1, 20, 0.22, true)
	for _, p in { { -16, -3 }, { 0, -3 }, { 17, -4 }, { 5, 14 }, { 5, 27 } } do
		o:luminaria(p[1], teto, p[2], 4, 0.8, 16, 0.18, true)
	end
	for i = 0, 2 do
		J.capa(
			em(o, -22 + i * 6, y, 1.35),
			6.4,
			3.6,
			5,
			({ "NOVA PONTE", "FINAL DE TÊNIS", "TREM BATE RECORDE" })[i + 1],
			i
		)
	end
	Moveis.planta(em(o, 5.2, y, 33.4), 6.6)
end

---------------------------------------------------------------------------------------------
-- Lado de fora

local function fora(o: Kit.Obra)
	o:laje("Chao", -34, 30, -43, 65.5, -1, -0.04, World.cinzaClaro, { { -27, 27, -26, 36 } }, Mat.sidewalk)
	-- praça da frente, com a banca na esquina
	o:caixa("Piso", -33, 29.4, -0.9, 0.08, -42, -26.5, World.cinzaClaro, Mat.plaza)
	o:caixa("Patamar", -7, 7, -1, PISO, -31.4, -26.5, World.quartzo, MARMORE)
	o:lance(-7, 7, -33.4, -31.4, 0, PISO, -1, World.quartzo, nil)
	J.banca(em(o, -20.4, 0.08, -34))
	for _, x in { 13, 23.6 } do
		M.jardineira(em(o, x, 0.08, -33), 4, 11, 6)
	end
	Moveis.bancoDePraca(em(o, 18.3, 0.08, -33, 0))
	Moveis.poste(em(o, 9.4, 0.08, -40), 10)
	Moveis.poste(em(o, -10.4, 0.08, -40), 10)
	-- calçada da avenida: canteiros baixos rente ao vidro
	for _, r in { { -24, -8 }, { -3, 14 }, { 18, 34 } } do
		o:caixa("Floreira", -31, -28.4, 0, 1.3, r[1], r[2], GRAFITE)
		local n = math.floor((r[2] - r[1]) / 2.6)
		for i = 0, n - 1 do
			local z = r[1] + 0.3 + i * (r[2] - r[1] - 0.6) / n
			o:enfeite(
				"Folhagem",
				-30.7,
				-28.7,
				1.3,
				2.1 + i % 3 * 0.3,
				z,
				z + 2.3,
				M.VERDES[i % 3 + 1],
				Enum.Material.Grass
			)
		end
	end

	-- pátio de carga: entrada pela avenida, van da reportagem e vagas
	local p = o:grupo("Patio")
	PatioPecas.asfalto(p, -33, 24, 37, 65)
	PatioPecas.entrada(em(p, -33, 0, 45, 90), 6.6, 11)
	p:caixa("Doca", 11, 24, -1, PISO, 36.5, 41, World.cinzaClaro)
	p:lance(12, 22, 43.4, 41, 0, PISO, -1, World.cinzaClaro, nil)
	for i, x in { -14, -2, 10 } do
		local v = em(p, x, 0, 55.4)
		PatioPecas.linha(v, -5.9, -5.7, -9, 9)
		PatioPecas.linha(v, 5.7, 5.9, -9, 9)
		if i == 3 then
			J.van(em(v, 0, 0.03, 0))
			v:ponto("van_de_reportagem", 0, 2, 0, 0)
		else
			Estacionamento.vaga(v, 0, 0, 1)
		end
	end
	PatioPecas.gramado(p, 24.4, 30, 37, 65)
	for _, z in { 43, 58 } do
		Moveis.arvore(em(p, 27.2, 0.3, z, z), 13, 6)
	end
	Moveis.poste(em(p, -22.6, 0, 62), 11)
	Moveis.poste(em(p, 18.6, 0, 62), 11)
end

function Jornal.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	casca(o:grupo("Casca"))
	cobertura(o:grupo("Cobertura"))
	nucleo(o)
	terreo(o:grupo("Terreo"))
	redacao(o:grupo("Redacao"))
	chefia(o:grupo("Chefia"))
	fora(o:grupo("Fora"))
end

return Jornal
