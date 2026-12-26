--!strict
-- Base do carro-forte (VOX-32), numa unidade só dela (pedido do dono): prédio fechado de
-- concreto atrás de um muro de 12 studs com arame e câmeras. Os carros passam por uma eclusa de
-- dois portões, com a torre de vigia ao lado; as pessoas, por uma sala de duas portas. O
-- dinheiro sai do cofre, passa pela contagem e vai direto para a garagem coberta.
--
-- Coordenadas: z = 0 na beira do lote (a Rua Industrial Sul em -Z), +z para os fundos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Banco = require(script.Parent.Banco)
local DelegaciaMoveis = require(script.Parent.DelegaciaMoveis)
local I = require(script.Parent.IndustriaPecas)
local Kit = require(script.Parent.Kit)
local MataPecas = require(script.Parent.MataPecas)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local T = require(script.Parent.CaminhoesPecas)

local World = Style.World
local Mat = Style.Material
local em = P.em

local C = {}

C.LARGURA, C.FUNDO = 92, 90
C.CALCADA = 10.7
C.MURO = 12
C.VAGAS = { 18, 29, 39.6 } -- x do meio de cada vaga da garagem
C.ECLUSA = { 14, 31, 4, 29 } -- x0, x1, z do portão de fora, z do portão de dentro

local PISO = 0.4
local X0, X1, Z0, Z1, ALTO = -43, 8, 16, 86, 15
local XC, XE = -31, -22 -- paredes do corredor
local L = 45 -- muro dos lados

local MURO = World.pedra:Lerp(World.cinzaClaro, 0.35)
local PAREDE = World.cinzaClaro:Lerp(World.cinza, 0.18)
local ESCURO = World.cinza:Lerp(World.preto, 0.45)
local OURO = World.amarelo:Lerp(World.laranja, 0.2)
local DENTRO = World.quartzo:Lerp(World.cinzaClaro, 0.25)
local CARRO = World.cinzaClaro:Lerp(World.branco, 0.2)

local H = PISO + 8.4 -- altura das portas
local EQUIPE: Kit.Portas = { Acesso = "funcionarios" }

-- Câmera de segurança numa parede (costas em z = 0).
local function camera(o: Kit.Obra)
	o:enfeite("Camera", -0.15, 0.15, -0.15, 0.15, -1, 0, ESCURO)
	local c = o:em(CFrame.new(0, -0.1, -1.2) * CFrame.Angles(math.rad(-22), 0, 0))
	c:enfeite("Camera", -0.35, 0.35, -0.35, 0.35, -1.2, 0.5, World.branco)
	c:enfeite("Lente", -0.22, 0.22, -0.22, 0.22, -1.28, -1.2, World.preto)
end

---------------------------------------------------------------------------------------------
-- Muro, eclusa e torre

-- Portão de enrolar, erguido: a caixa em cima e a ponta da folha. O vão corre em x.
local function portao(o: Kit.Obra, x0: number, x1: number, z: number)
	o:caixa("Portal", x0 - 1.6, x0, 0, 15, z - 1.2, z + 1.2, ESCURO)
	o:caixa("Portal", x1, x1 + 1.6, 0, 15, z - 1.2, z + 1.2, ESCURO)
	o:caixa("Verga", x0 - 1.6, x1 + 1.6, 12.4, 15, z - 1.4, z + 1.4, ESCURO)
	o:caixa("Folha", x0, x1, 11.2, 12.4, z - 0.25, z + 0.25, I.ACO)
	I.zebra(o, x0, x1, z - 0.5, z + 0.5, 0.03)
	for _, x in { x0 - 0.8, x1 + 0.8 } do
		for _, s in { -1, 1 } do
			local a, b = P.lados(s, 1.2, 1.4)
			o:enfeite("Zebrado", x - 0.8, x + 0.8, 1, 3.4, z + a, z + b, World.amarelo)
			o:enfeite("Zebrado", x - 0.8, x + 0.8, 1.8, 2.6, z + a * 1.02, z + b * 1.02, World.preto)
		end
	end
	o:enfeite("Sinal", (x0 + x1) / 2 - 0.5, (x0 + x1) / 2 + 0.5, 15, 15.8, z - 0.5, z + 0.5, World.laranja)
end

local function muralha(o: Kit.Obra)
	local g = o:grupo("Muro")
	local e = C.ECLUSA
	local z = e[3]
	local function trecho(x0: number, z0: number, x1: number, z1: number)
		I.muro(g, Vector3.new(x0, 0, z0), Vector3.new(x1, 0, z1), C.MURO, MURO)
	end
	trecho(-L, z, -13, z)
	trecho(-3, z, e[1] - 1.6, z)
	trecho(e[2] + 1.6, z, L, z)
	trecho(-L, C.FUNDO - 1, -L, z)
	trecho(L, z, L, C.FUNDO - 1)
	trecho(L, C.FUNDO - 1, -L, C.FUNDO - 1)
	-- entrada a pé: portão de grade aberto, com marquise
	g:caixa("Portal", -13.6, -12, 0, 13, z - 1, z + 1, ESCURO)
	g:caixa("Portal", -4, -2.4, 0, 13, z - 1, z + 1, ESCURO)
	g:caixa("Verga", -13.6, -2.4, 9.4, 13, z - 1, z + 1, ESCURO)
	g:letreiro("ESCUDO", -8, 11.2, z - 1.1, 9, 2.4, ESCURO, OURO)
	for i = 0, 7 do
		g:enfeite("Grade", -11.9, -11.7, 0.2, 9, z + 1.4 + i * 1, z + 1.6 + i * 1, World.preto)
	end
	for _, y in { 0.6, 4.6, 8.8 } do
		g:enfeite("Grade", -11.95, -11.65, y, y + 0.3, z + 1.2, z + 8.8, World.preto)
	end
	-- eclusa: paredes entre os dois portões
	portao(g, e[1], e[2], z)
	portao(g, e[1], e[2], e[4])
	for _, x in { e[1] - 1, e[2] + 1 } do
		g:caixa("Eclusa", x - 0.6, x + 0.6, -3, C.MURO, z + 1.2, e[4] - 1.2, MURO)
		g:enfeite("Pingadeira", x - 0.9, x + 0.9, C.MURO, C.MURO + 0.5, z + 1.2, e[4] - 1.2, World.cinza)
	end
	camera(em(g, e[1] - 0.4, 10.4, 10, -90))
	camera(em(g, e[2] + 0.4, 10.4, 23, 90))
	for _, x in { -40, -20, 40 } do
		camera(em(g, x, 10.6, z - 0.6))
	end
	-- frisos e nome da empresa no muro da rua
	em(g, -29, 6.6, z - 1):letreiroGrande("ESCUDO", 0, 0, 0, 22, 4, MURO, ESCURO)
	g:enfeite("Friso", -39, -19, 3.4, 3.9, z - 1.1, z - 0.6, OURO)
end

local function torre(o: Kit.Obra)
	local g = o:grupo("TorreDeVigia")
	local y = 13
	local x0, x1, z0, z1 = 33.4, 44.2, 5, 14.4
	for _, x in { x0 + 0.6, x1 - 0.6 } do
		for _, z in { z0 + 0.6, z1 - 0.6 } do
			g:caixa("Pilar", x - 0.6, x + 0.6, -2, y, z - 0.6, z + 0.6, MURO)
		end
	end
	g:caixa("Laje", x0 - 0.6, x1 + 0.6, y - 0.8, y, z0 - 0.6, z1, ESCURO)
	local function lado(eixo: string, pos: number, a: number, b: number, vao: { number }?)
		local vaos: { Kit.Vao } = if vao then { { vao[1], vao[2], y, y + 8 } } else {}
		table.insert(vaos, { a + 0.8, if vao then vao[1] - 0.6 else b - 0.8, y + 3.4, y + 7.4 })
		g:parede(eixo, pos, a, b, y, y + 8.6, 0.6, PAREDE, vaos, DENTRO)
		g:janela(eixo, pos, vaos[#vaos], ESCURO)
	end
	lado("x", z0, x0, x1)
	lado("x", z1 - 0.3, x0, x1, { 39.8, 43.6 })
	lado("z", x0, z0 + 0.3, z1 - 0.6)
	lado("z", x1, z0 + 0.3, z1 - 0.6)
	g:caixa("Telhado", x0 - 1.4, x1 + 1.4, y + 8.6, y + 9.4, z0 - 1.4, z1 + 1.2, ESCURO)
	g:lance(39.8, 43.6, 28.8, z1, 0, y, nil, I.ACO)
	g:barra("Corrimao", Vector3.new(39.6, 3.4, 28.8), Vector3.new(39.6, y + 3.4, z1), 0.25, 0.25, OURO)
	Moveis.cadeira(em(g, 37, y, 10), World.preto)
	g:caixa("Mesa", x0 + 0.6, 39, y + 2.6, y + 2.9, z0 + 0.4, z0 + 2, ESCURO)
	g:luminaria(38.6, y + 8.6, 9.6, 2, 1, 14, 0.34)
	local r = em(g, x0, y + 9.4, z0)
	r:enfeite("Holofote", -0.8, 0.8, 0, 1.6, -1.2, 0.4, ESCURO)
	local l = r:enfeite("Lampada", -0.7, 0.7, 0.1, 1.5, -1.3, -1.2, World.quartzo)
	PatioPecas.luz(l, 40, 0.7)
	PatioPecas.noite(g)
end

---------------------------------------------------------------------------------------------
-- Prédio

local PORTAS = {
	frente = { -12, -4, PISO, H + 0.6 } :: Kit.Vao,
	revista = { 22, 27.4, PISO, H } :: Kit.Vao, -- em x = XE
	corredor = { -29.6, -24, PISO, H } :: Kit.Vao, -- em z = 34
	central = { 39, 44.4, PISO, H } :: Kit.Vao, -- em x = XE
	contagem = { 49.4, 54.8, PISO, H } :: Kit.Vao, -- em x = XE
	vestiario = { 44, 49.4, PISO, H } :: Kit.Vao, -- em x = XC
	reuniao = { 66, 71.4, PISO, H } :: Kit.Vao, -- em x = XC
	carga = { 56.4, 62.4, PISO, PISO + 9 } :: Kit.Vao, -- em x = X1
}

local function predio(o: Kit.Obra)
	local g = o:grupo("Predio")
	g:caixa("Base", X0 - 1, X1 + 1, -4, PISO, Z0 - 1, Z1 + 1, World.cinza)
	g:enfeite("Piso", X0 + 0.7, X1 - 0.7, PISO - 0.02, PISO + 0.03, Z0 + 0.7, Z1 - 0.7, DENTRO, Mat.sidewalk)
	-- casco grosso, com frestas altas no lugar de janelas
	local function frestas(a: number, b: number, porta: Kit.Vao?): { Kit.Vao }
		local v: { Kit.Vao } = {}
		if porta then
			table.insert(v, porta)
		end
		local n = math.floor((b - a) / 9)
		for i = 0, n - 1 do
			local m = a + (b - a) * (i + 0.5) / n
			if not porta or m + 2 < porta[1] or m - 2 > porta[2] then
				table.insert(v, { m - 0.8, m + 0.8, PISO + 6, PISO + 11 })
			end
		end
		return v
	end
	local lados = {
		{ "x", Z0, X0 - 0.7, X1 + 0.7, frestas(X0, X1, PORTAS.frente) },
		{ "x", Z1, X0 - 0.7, X1 + 0.7, {} },
		{ "z", X0, Z0 + 0.7, Z1 - 0.7, frestas(Z0, Z1) },
		{ "z", X1, Z0 + 0.7, Z1 - 0.7, { PORTAS.carga } },
	} :: { any }
	for i, l in lados do
		local fora = if i % 2 == 1 then PAREDE else DENTRO
		local dentro = if i % 2 == 1 then DENTRO else PAREDE
		g:parede(l[1], l[2], l[3], l[4], PISO, ALTO, 1.4, fora, l[5], dentro)
		for _, v in l[5] do
			if v[3] > PISO + 1 then
				g:janela(l[1], l[2], v, ESCURO)
			end
		end
	end
	-- pilastras inclinadas na fachada e a faixa dourada
	for i = 0, 6 do
		local x = X0 + (X1 - X0) * i / 6
		if x < -14 or x > -2 then
			g:barra(
				"Contraforte",
				Vector3.new(x, -0.4, Z0 - 2.2),
				Vector3.new(x, ALTO, Z0 - 0.9),
				1.6,
				1.6,
				PAREDE:Lerp(ESCURO, 0.25)
			)
		end
	end
	g:enfeite("Faixa", X0 - 0.95, X1 + 0.95, ALTO - 2.2, ALTO - 1.5, Z0 - 0.95, Z0 - 0.7, OURO)
	g:enfeite("Faixa", X0 - 0.95, X0 - 0.7, ALTO - 2.2, ALTO - 1.5, Z0 - 0.95, Z1 + 0.95, OURO)
	g:enfeite("Faixa", X1 + 0.7, X1 + 0.95, ALTO - 2.2, ALTO - 1.5, Z0 - 0.95, 53, OURO)
	g:caixa("Cobertura", X0 - 0.7, X1 + 0.7, ALTO, ALTO + 1, Z0 - 0.7, Z1 + 0.7, World.cinza)
	for _, r in
		{
			{ X0 - 1.2, X1 + 1.2, Z0 - 1.2, Z0 },
			{ X0 - 1.2, X1 + 1.2, Z1, Z1 + 1.2 },
			{ X0 - 1.2, X0, Z0, Z1 },
			{ X1, X1 + 1.2, Z0, Z1 },
		}
	do
		g:caixa("Platibanda", r[1], r[2], ALTO + 0.4, ALTO + 3, r[3], r[4], ESCURO)
	end
	-- na cobertura: ar-condicionado e antena
	for _, q in { { -30, 40 }, { -10, 62 } } do
		g:caixa("ArCondicionado", q[1] - 3, q[1] + 3, ALTO + 1, ALTO + 4.4, q[2] - 2, q[2] + 2, I.ACO)
		g:coluna("Ventilador", q[1], q[2], ALTO + 4.4, ALTO + 4.7, 3, ESCURO, false)
	end
	g:enfeite("Antena", -36.2, -35.8, ALTO + 1, ALTO + 16, 77.8, 78.2, World.vermelho)
	for i = 1, 3 do
		g:enfeite("Antena", -37.6, -34.4, ALTO + 5 + i * 3, ALTO + 5.2 + i * 3, 77.9, 78.1, I.ACO)
	end
	-- entrada
	g:caixa("Marquise", -14, -2, 10.4, 11.2, Z0 - 4.6, Z0 - 0.7, ESCURO)
	g:portaNoVao("x", Z0, PORTAS.frente, ESCURO, OURO)
	camera(em(g, 0, 11.4, Z0 - 0.8))
	-- divisórias
	local topo = ALTO
	local function div(
		eixo: string,
		pos: number,
		a: number,
		b: number,
		vaos: { Kit.Vao },
		portas: { Kit.Vao },
		inverte: boolean?
	)
		g:parede(eixo, pos, a, b, PISO, topo, 0.8, DENTRO, vaos, DENTRO)
		for _, v in portas do
			g:comPortas(EQUIPE):portaNoVao(eixo, pos, v, ESCURO, OURO, false, inverte)
		end
	end
	local guiche: Kit.Vao = { -15, 1, PISO + 3.6, PISO + 8 }
	local visor: Kit.Vao = { 57.6, 64.4, PISO + 3.4, PISO + 8 }
	div("x", 34, X0 + 0.7, X1 - 0.7, { PORTAS.corredor, guiche }, { PORTAS.corredor }, true)
	div("z", XE, Z0 + 0.7, 33.6, { PORTAS.revista }, { PORTAS.revista })
	div("z", XE, 34.4, Z1 - 0.7, { PORTAS.central, PORTAS.contagem, visor }, { PORTAS.central, PORTAS.contagem }, true)
	div("z", XC, 34.4, Z1 - 0.7, { PORTAS.vestiario, PORTAS.reuniao }, { PORTAS.vestiario, PORTAS.reuniao })
	div("x", 48, XE + 0.4, X1 - 0.7, {}, {})
	div("x", 60, X0 + 0.7, XC - 0.4, {}, {})
	g:parede("x", 66, XE + 0.4, X1 - 0.7, PISO, topo, 1, World.cinza, { { -5, 5, PISO, PISO + 9.6 } }, World.cinza)
	g:janela("x", 34, guiche, ESCURO)
	g:janela("z", XE, visor, ESCURO)
end

local function luz(o: Kit.Obra, x: number, z: number, alcance: number)
	o:luminaria(x, ALTO, z, 4.4, 1.2, alcance, 0.38, true)
end

local function recepcao(o: Kit.Obra)
	local g = em(o, 0, PISO, 0):grupo("Recepcao")
	Moveis.tapete(em(g, -8, 0.03, 24), 12, 10, ESCURO)
	I.banco(em(g, 4.6, 0, 24, 90), 11)
	Moveis.planta(em(g, 4.6, 0, 31), 5)
	Moveis.planta(em(g, -19.4, 0, 31), 5)
	g:caixa("Balcao", -15.6, 1.6, 0, 3.3, 32, 33.6, ESCURO)
	g:caixa("Tampo", -15.8, 1.8, 3.3, 3.6, 31.6, 33.6, OURO)
	g:letreiro("Atendimento", -7, 9.4, 33.5, 11, 1.5, ESCURO, World.branco)
	g:ponto("balcao_do_carro_forte", -7, 3, 29, 180)
	luz(o, -7, 25, 26)
	-- sala de revista, entre duas portas
	local r = o:em(CFrame.new(0, PISO, 0)):grupo("Revista")
	local d = em(r, -31, 0, 26, 90)
	for _, x in { -2.2, 2.2 } do
		d:caixa("Detector", x - 0.35, x + 0.35, 0, 7.8, -1, 1, World.cinza)
		d:enfeite("LuzDoDetector", x - 0.4, x + 0.4, 5.6, 6, -1.05, -0.9, World.lima, Mat.light)
	end
	d:caixa("Detector", -2.55, 2.55, 7.8, 8.8, -1, 1, World.cinza)
	DelegaciaMoveis.mesaDeAco(em(r, -35, 0, 19.4), 7, 2.4)
	Moveis.gavetas(em(r, -41.9, 0, 26, -90), 9, 5.4)
	I.zebra(r, -29.6, -24, 32.4, 33.4, 0.03)
	camera(em(r, -26, 11, 17.2, 180))
	r:ponto("revista_do_carro_forte", -26, 3, 25, 90)
	luz(o, -32, 25, 22)
end

local function operacao(o: Kit.Obra)
	local g = em(o, 0, PISO, 0):grupo("Operacao")
	-- corredor
	g:enfeite("FaixaNoChao", -26.8, -26.2, 0.03, 0.06, 35, Z1 - 1, OURO)
	for _, z in { 42, 60, 78 } do
		luz(o, (XC + XE) / 2, z, 20)
	end
	I.extintor(em(g, -26.5, 0, Z1 - 0.8))
	-- central de câmeras, atrás do vidro do atendimento
	DelegaciaMoveis.telao(em(g, -7, 0, 47.5), 7.2)
	for _, x in { -12, -2 } do
		DelegaciaMoveis.console(em(g, x, 0, 42.4))
		Moveis.cadeira(em(g, x, 0, 40, 180), World.preto)
	end
	Moveis.cadeira(em(g, -7, 0, 36.6), ESCURO)
	g:ponto("cameras_do_carro_forte", -7, 3, 38.6, 180)
	luz(o, -7, 40, 22)
	-- vestiário e armas
	I.armarios(em(g, X0 + 0.8, 0, 45, -90), 9, ESCURO)
	DelegaciaMoveis.armeiro(em(g, -37, 0, 59.5), 10)
	I.banco(em(g, -36.4, 0, 41, 90), 8)
	g:enfeite("Arara", -41, -33, 6.2, 6.4, 35.6, 35.8, I.ACO)
	for i = 0, 3 do
		local x = -40 + i * 2
		g:enfeite("Colete", x - 0.75, x + 0.75, 3.4, 5.6, 35.3, 36.1, ESCURO)
		g:enfeite("Colete", x - 0.7, x - 0.35, 5.6, 6.2, 35.4, 36, ESCURO)
		g:enfeite("Colete", x + 0.35, x + 0.7, 5.6, 6.2, 35.4, 36, ESCURO)
		g:enfeite("Colete", x - 0.6, x + 0.6, 4.4, 4.8, 36.1, 36.14, OURO)
	end
	g:ponto("vestiario_do_carro_forte", -37, 3, 53, 180)
	luz(o, -37, 47, 22)
	-- sala de rota
	Moveis.mesaDeReuniao(em(g, -37, 0, 73, 90), 11, 4.6, World.abeto, World.preto)
	g:enfeite("Mapa", -42.2, -42, 3, 9, 67, 79, ESCURO)
	g:enfeite("Mapa", -42, -41.94, 3.4, 8.6, 67.4, 78.6, World.lima:Lerp(World.verde, 0.3))
	for _, z in { 70, 74.6 } do
		g:enfeite("Rua", -41.94, -41.9, 3.4, 8.6, z, z + 0.24, World.quartzo)
	end
	g:enfeite("Rua", -41.94, -41.9, 5.6, 5.84, 67.4, 78.6, OURO)
	luz(o, -37, 73, 22)
end

local function dinheiro(o: Kit.Obra)
	local g = em(o, 0, PISO, 0):grupo("Contagem")
	for i, z in { 58.6, 63 } do
		local m = em(g, -15.6, 0, z)
		m:caixa("Mesa", -4, 4, 2.7, 3, -1.3, 1.3, I.ACO)
		for _, x in { -3.6, 3.6 } do
			m:caixa("Pe", x - 0.2, x + 0.2, 0, 2.7, -1.1, 1.1, World.cinza)
		end
		m:caixa("Contadora", -3.2, -1.4, 3, 4.6, -0.8, 0.8, ESCURO)
		m:enfeite("Visor", -2.8, -1.8, 4, 4.4, -0.86, -0.8, World.lima, Mat.light)
		for k = 0, 3 do
			m:enfeite("Dinheiro", -0.8 + k * 1.1, 0.1 + k * 1.1, 3, 3.5 + (k + i) % 3 * 0.4, -0.7, 0.7, World.verde)
		end
	end
	g:ponto("mesa_de_contagem", -15.6, 3, 56, 180)
	-- malotes e o carrinho perto da porta da garagem
	local c = em(g, 4.6, 0, 52)
	c:caixa("Carrinho", -2.2, 2.2, 1, 1.4, -1.4, 1.4, I.ACO)
	c:enfeite("Alca", 2.1, 2.3, 1.4, 4, -1.3, 1.3, I.ACO)
	for _, q in { { -1.2, -0.4 }, { 0.2, 0.3 }, { 1.4, -0.2 } } do
		c:caixa("Malote", q[1] - 0.6, q[1] + 0.6, 1.4, 2.7, q[2] - 0.7, q[2] + 0.7, World.arenito)
		c:enfeite("Lacre", q[1] - 0.2, q[1] + 0.2, 2.7, 3, q[2] - 0.2, q[2] + 0.2, World.vermelho)
	end
	g:comPortas(EQUIPE):portaNoVao("z", X1, { PORTAS.carga[1], PORTAS.carga[2], 0, 9 }, ESCURO, OURO, false, true)
	luz(o, -12, 58, 22)
	-- cofre
	Banco.portaRedonda(em(g:comPortas({ Acesso = "cofre" }), 0, 0, 65.8))
	local v = em(o, 0, PISO, 0):grupo("Cofre")
	for _, r in { { XE + 0.4, XE + 0.8, 66.5, Z1 - 0.7 }, { X1 - 1.1, X1 - 0.7, 66.5, Z1 - 0.7 } } do
		v:caixa("Forro", r[1], r[2], 0, ALTO - PISO, r[3], r[4], World.cinza)
	end
	v:enfeite("Piso", XE + 0.8, X1 - 1.1, 0.03, 0.08, 66.5, Z1 - 0.7, World.cinza)
	Moveis.gavetas(em(v, -7, 0, Z1 - 0.8), 26, 8)
	Moveis.gavetas(em(v, XE + 0.9, 0, 75, -90), 14, 8)
	Moveis.mesaDoCofre(em(v, -12, 0, 73.6), false)
	Moveis.mesaDoCofre(em(v, 1, 0, 76.6), true)
	v:ponto("cofre_do_carro_forte", -5.6, 3, 74, 180)
	luz(o, -7, 76, 22)
end

---------------------------------------------------------------------------------------------
-- Pátio e garagem

local function garagem(o: Kit.Obra)
	local g = o:grupo("Garagem")
	local z0, z1 = 54, C.FUNDO - 1.8
	g:caixa("Cobertura", X1 + 1.2, L - 0.7, 14, 15.2, z0, z1, ESCURO)
	g:enfeite("Testeira", X1 + 1.2, L - 0.7, 12.8, 15.6, z0 - 0.4, z0, ESCURO)
	g:enfeite("Friso", X1 + 1.2, L - 0.7, 13.2, 13.7, z0 - 0.5, z0 - 0.4, OURO)
	for _, x in { 23.5, 34.3 } do
		g:caixa("Pilar", x - 0.5, x + 0.5, 0, 14, z0 + 0.2, z0 + 1.2, MURO)
		g:enfeite("Zebrado", x - 0.55, x + 0.55, 0.8, 3, z0 + 0.1, z0 + 1.25, World.amarelo)
	end
	for i, x in C.VAGAS do
		for _, s in { -5, 5 } do
			PatioPecas.linha(g, x + s - 0.2, x + s + 0.2, z0 + 1, z1 - 3, World.amarelo)
		end
		g:caixa("Batente", x - 3, x + 3, 0, 0.7, z1 - 3, z1 - 2.4, World.amarelo)
		g:ponto("vaga_de_carro_forte", x, 3, 70, 0):SetAttribute("numero", i)
		g:luminaria(x, 14, 70, 3, 1.2, 24, 0.36, true)
	end
	T.forte(em(g, C.VAGAS[1], 0.03, 73, 0), CARRO, OURO)
	T.forte(em(g, C.VAGAS[3], 0.03, 73, 0), CARRO, OURO)
	g:ponto("coleta_do_carro_forte", 11, 3, 59.4, -90)
	I.zebra(g, 9.4, 12.6, 56.4, 57, 0.04)
	I.zebra(g, 9.4, 12.6, 61.8, 62.4, 0.04)
end

local function patio(o: Kit.Obra)
	local g = o:grupo("Patio")
	g:caixa("Solo", -L - 0.6, L + 0.6, -10, -0.9, 0, C.FUNDO, World.cinza)
	PatioPecas.asfalto(g, X1 + 1, L, 0, C.FUNDO - 1)
	g:caixa("Calcada", -46, X1 + 1, -1, 0.02, 0, Z0 - 1, World.pedra:Lerp(World.branco, 0.15), Mat.sidewalk)
	g:caixa("Calcada", -L, X0 - 1, -1, 0.02, Z0 - 1, C.FUNDO - 1, World.pedra, Mat.sidewalk)
	g:caixa("Calcada", X0 - 1, X1 + 1, -1, 0.02, Z1 + 1, C.FUNDO - 1, World.pedra, Mat.sidewalk)
	local e = C.ECLUSA
	PatioPecas.entrada(em(g, (e[1] + e[2]) / 2, 0, 0), 8.5, C.CALCADA)
	local s = Random.new(8181)
	PatioPecas.gramado(g, -44, -15, 0.4, 3)
	for i = 0, 4 do
		MataPecas.arbusto(em(g, -41 + i * 6, 0.3, 1.8), 1.3, s)
	end
	-- frente do prédio: canteiros baixos, sem esconderijo
	PatioPecas.gramado(g, -43, -16, 8.4, 12)
	PatioPecas.gramado(g, -1, 8, 8.4, 12)
	DelegaciaMoveis.guarita(em(g, 5, 0.02, 7.4, 0))
	-- tambores de concreto na calçada
	for _, x in { -2, 2, 6, 10 } do
		g:coluna("Balizador", x, 0.9, 0, 2.6, 0.9, ESCURO)
		g:coluna("Balizador", x, 0.9, 2, 2.3, 0.96, OURO, false)
	end
	I.poste(em(g, 41.6, 0, 40, 90), 17, false)
	I.poste(em(g, -16, 0, 9.4), 15, false)
	-- gerador encostado no muro
	g:caixa("Gerador", 37, 44, 0, 5, 44, 48.4, World.amarelo:Lerp(World.cinza, 0.2))
	g:enfeite("Grade", 38, 43, 1, 4, 43.9, 44, World.preto)
	g:coluna("Escape", 42.6, 46, 5, 7.6, 0.6, ESCURO, false)
	for _, q in { { 22, 40, 3 }, { 30, 47, 2.4 }, { 19, 16, 2.2 } } do
		g:coluna("Mancha", q[1], q[2], 0.03, 0.05, q[3], World.cinza:Lerp(World.preto, 0.4), false)
	end
end

function C.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -C.FUNDO / 2))
	patio(o)
	muralha(o)
	torre(o)
	predio(o)
	recepcao(o)
	operacao(o)
	dinheiro(o)
	garagem(o)
end

function C.alvos(): { [string]: Vector3 }
	return {
		atendimento = Vector3.new(-7, PISO, 28.6),
		revista = Vector3.new(-26, PISO, 25),
		corredor = Vector3.new(-26.5, PISO, 80),
		cameras = Vector3.new(-7, PISO, 38.8),
		vestiario = Vector3.new(-37, PISO, 53),
		sala_de_rota = Vector3.new(-33, PISO, 68),
		contagem = Vector3.new(-15, PISO, 52.4),
		cofre = Vector3.new(-5.6, PISO, 74),
		porta_da_garagem = Vector3.new(11, 0.03, 59.4),
		vaga_livre = Vector3.new(C.VAGAS[2], 0.03, 70),
		eclusa = Vector3.new(22, 0.03, 16),
		torre = Vector3.new(38, 13, 11.4),
	}
end

return C
