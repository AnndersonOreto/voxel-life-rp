--!strict
-- Delegacia (VOX-29): prédio de concreto claro e azul-escuro, com a carceragem embaixo.
--
--   Subsolo  celas federais e refeitório atrás da grade; estande de tiro; depósito de provas.
--   Térreo   recepção; fiança, advogados e parlatório; 4 celas comuns; fichamento e
--            interrogatório; garagem das viaturas.
--   2º andar cursos, operações, investigação e comando na frente; arsenal, vestiário e
--            Grupamento Aéreo (GAM) atrás.
--   Teto     heliponto da Polícia e antena.
--
-- Lote de 150 x 120, com o meio em (0, 0). z negativo = Rua do Sul; x negativo = Avenida
-- Central. O lado de fora (praça, estacionamento, pátio das viaturas e pátio dos presos)
-- fica em DelegaciaPatio; grades, celas, armas e viatura em DelegaciaMoveis.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local D = require(script.Parent.DelegaciaMoveis)
local Elevador = require(script.Parent.Elevador)
local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Patio = require(script.Parent.DelegaciaPatio)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light
local TABUA = Enum.Material.WoodPlanks

local Delegacia = {}

Delegacia.LARGURA = 150
Delegacia.FUNDO = 120

local AZUL, AZUL_CLARO = D.AZUL, D.AZUL_CLARO
local BRANCO = World.quartzo
local PEDRA = World.cinza:Lerp(World.cinzaClaro, 0.45) -- revestimento do térreo
local PAREDE = World.quartzo
local CONCRETO = World.cinzaClaro
local em, placa = P.em, D.placa

local SUB = -14
local PISO = 1
local A2 = 15
local COB = 29
local LAJE = 1
local TOPO = COB + 2.6

Delegacia.NIVEIS = { subsolo = SUB, terreo = PISO, a2 = A2, cobertura = COB }

-- Paredes de fora: x = ±46, z = -26 (frente) e 30 (fundos); por dentro, meio stud a menos.
local X, ZF, ZT = 46, -26, 30
local NORTE, SUL = 4, 14.8 -- paredes do corredor
local ESCADA = { 4, 20, 14.5, 29.5 }
local LESTE = 20.3 -- parede entre a escada e a ala leste
local OESTE = -4.9 -- parede entre as celas e o elevador
local GRADE = -6.4 -- grade que fecha a carceragem, no corredor
local HELI = { x = -24, z = 1, m = 17 }

-- Terreno que sai para o subsolo: x0, x1, y0, y1, z0, z1.
Delegacia.SUBSOLO = { -X - 5, X + 5, SUB - 6, -0.6, ZF - 5, ZT + 5 }
-- Gramado entre o lote e a Avenida Central.
Delegacia.ALEM = Patio.ALEM

local function grande(p: Part, pontos: number?)
	for _, g in p:GetChildren() do
		if g:IsA("SurfaceGui") then
			g.PixelsPerStud = pontos or 14
		end
	end
end

local function vao(a: number, b: number, y: number): Kit.Vao
	return { a, b, y, y + 8.4 }
end

local function porta(o: Kit.Obra, eixo: string, pos: number, v: Kit.Vao, inverte: boolean?)
	o:portaNoVao(eixo, pos, v, World.cinza, AZUL, false, inverte)
end

local function luz(o: Kit.Obra, x: number, y: number, z: number, brilho: number?, lz: number?)
	o:luminaria(x, y + 13, z, 5, lz or 1, 20, brilho or 0.2, true)
end

local function piso(
	o: Kit.Obra,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	y: number,
	cor: Color3,
	mat: Enum.Material?
)
	local p = o:enfeite("Piso", x0, x1, y, y + 0.06, z0, z1, cor, mat)
	if mat then
		p.Transparency = 0.25
	end
end

-- Barrado azul na parede, do lado `lado`, com um friso em cima.
local function barrado(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	lado: number,
	a0: number,
	a1: number,
	y: number,
	vaos: { Kit.Vao }?
)
	for _, r in Kit.recortar(a0, a1, y, y + 3.4, vaos or {}) do
		local f = o:naParede(eixo, pos, (r[1] + r[2]) / 2)
		local m = (r[2] - r[1]) / 2
		local z0, z1 = P.lados(lado, 0, 0.1)
		f:enfeite("Barrado", -m, m, r[3], r[4] - 0.25, z0, z1, AZUL_CLARO)
		z0, z1 = P.lados(lado, 0, 0.18)
		f:enfeite("Friso", -m, m, r[4] - 0.25, r[4], z0, z1, AZUL)
	end
end

---------------------------------------------------------------------------------------------
-- Casca

local function vidraca(o: Kit.Obra, eixo: string, pos: number, v: Kit.Vao)
	local f = o:naParede(eixo, pos, (v[1] + v[2]) / 2)
	local m = (v[2] - v[1]) / 2
	local p = f:vidro(-m, m, v[3], v[4], -0.12, 0.12)
	p.Color = World.azulClaro:Lerp(World.azul, 0.15)
	p.Transparency = 0.6
	local n = math.max(1, math.floor(m * 2 / 4.5))
	for i = 0, n do
		local x = -m + i * m * 2 / n
		f:enfeite("Montante", x - 0.14, x + 0.14, v[3], v[4], -0.4, 0.4, AZUL)
	end
end

local function paredeDeFora(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	a0: number,
	a1: number,
	y0: number,
	y1: number,
	cor: Color3,
	janelas: { Kit.Vao },
	passagens: { Kit.Vao }?
)
	local vaos = table.clone(janelas)
	for _, p in passagens or {} do
		table.insert(vaos, p)
	end
	-- por dentro a parede é clara; a pedra fica só do lado da rua
	local dentro = if cor == PEDRA then PAREDE else cor
	if pos > 0 then
		o:parede(eixo, pos, a0, a1, y0, y1, 1, dentro, vaos, cor)
	else
		o:parede(eixo, pos, a0, a1, y0, y1, 1, cor, vaos, dentro)
	end
	for _, j in janelas do
		vidraca(o, eixo, pos, j)
	end
end

-- Vãos dos portões da garagem, na parede leste.
local PORTOES = { { -1.8, 7.2 }, { 8.9, 17.9 }, { 19.6, 28.6 } }
local PASSAGEM = { -45.3, -40.3 } -- porta dos presos para o pátio

local function casca(o: Kit.Obra)
	local furo: { Kit.Vao } = { { ESCADA[1], ESCADA[2], ESCADA[3], ESCADA[4] } }
	-- subsolo
	local s = o:grupo("CascaDoSubsolo")
	s:caixa("Fundacao", -X - 0.5, X + 0.5, SUB - 1, SUB, ZF - 0.5, ZT + 0.5, CONCRETO)
	s:parede("x", ZF, -X - 0.5, X + 0.5, SUB, 0, 1, PAREDE)
	s:parede("x", ZT, -X - 0.5, X + 0.5, SUB, 0, 1, PAREDE)
	s:parede("z", -X, ZF + 0.5, ZT - 0.5, SUB, 0, 1, PAREDE)
	s:parede("z", X, ZF + 0.5, ZT - 0.5, SUB, 0, 1, PAREDE)
	-- lajes
	o:laje("Base", -X - 0.5, X + 0.5, ZF - 0.5, ZT + 0.5, PISO - LAJE, PISO, CONCRETO, furo)
	for _, y in { A2, COB } do
		o:laje("Laje", -X + 0.5, X - 0.5, ZF + 0.5, ZT - 0.5, y - LAJE, y, World.branco, furo)
	end

	-- térreo
	local h = A2 - LAJE
	local entrada = { -5, 5, PISO, PISO + 9 }
	local frestas = { PISO + 6.8, PISO + 10.6 }
	local altas = { { -43, -22, frestas[1], frestas[2] }, { 23, 43, frestas[1], frestas[2] } }
	o:parede("x", ZF, -X - 0.5, X + 0.5, PISO, A2, 1, PEDRA, { altas[1], altas[2], { -16, 16, PISO, h } }, PAREDE)
	vidraca(o, "x", ZF, altas[1])
	vidraca(o, "x", ZF, altas[2])
	for _, r in Kit.recortar(-16, 16, PISO, h, { entrada }) do
		local p = o:vidro(r[1], r[2], r[3], r[4], ZF - 0.12, ZF + 0.12)
		p.Color = World.azulClaro
	end
	for _, x in { -16, -10.5, -5, 5, 10.5, 16 } do
		o:enfeite("Montante", x - 0.2, x + 0.2, PISO, h, ZF - 0.45, ZF + 0.45, AZUL)
	end
	o:enfeite("Montante", -16, 16, entrada[4], entrada[4] + 0.5, ZF - 0.4, ZF + 0.4, AZUL)
	o:portaNoVao("x", ZF, entrada, World.cinza, AZUL, true)

	local grades = { { -20, -11, frestas[1], frestas[2] }, { 6, 13, frestas[1] + 1, frestas[2] } }
	paredeDeFora(o, "z", -X, ZF + 0.5, ZT - 0.5, PISO, A2, PEDRA, grades)
	for _, v in grades do
		D.barrasDeJanela(o, "z", -X - 0.45, v)
	end
	local portoes: { Kit.Vao } = {}
	for _, p in PORTOES do
		table.insert(portoes, { p[1], p[2], PISO, PISO + 10 })
	end
	paredeDeFora(o, "z", X, ZF + 0.5, ZT - 0.5, PISO, A2, PEDRA, {
		{ -22, -14, frestas[1], frestas[2] },
	}, portoes)
	for i, v in portoes do
		-- porta de enrolar aberta, com o número da vaga
		local f = em(o, X, 0, (v[1] + v[2]) / 2, 90)
		local m = (v[2] - v[1]) / 2
		f:enfeite("Rolo", -m, m, PISO + 10, PISO + 11.4, -1.8, -0.5, World.cinza)
		f:enfeite("Batente", -m - 0.4, -m, PISO, PISO + 10.4, -0.7, 0.7, World.amarelo)
		f:enfeite("Batente", m, m + 0.4, PISO, PISO + 10.4, -0.7, 0.7, World.amarelo)
		f:enfeite("Batente", -m - 0.4, m + 0.4, PISO + 10, PISO + 10.5, -0.7, 0.7, World.amarelo)
		em(o, X + 0.5, PISO + 11.9, (v[1] + v[2]) / 2, -90):letreiro(tostring(i), 0, 0, 0, 3, 1.8, AZUL, World.branco)
	end
	local fundos = { PASSAGEM[1], PASSAGEM[2], PISO, PISO + 8.4 }
	local servico = { 23, 27.4, PISO, PISO + 8.4 }
	local celas: { Kit.Vao } = {}
	for i = 0, 3 do
		local x = -35.2 + i * 8.65
		table.insert(celas, { x - 2, x + 2, PISO + 8.6, PISO + 10.8 })
	end
	paredeDeFora(o, "x", ZT, -X - 0.5, X + 0.5, PISO, A2, PEDRA, celas, { fundos, servico })
	for _, v in celas do
		D.barrasDeJanela(o, "x", ZT + 0.45, v)
	end
	porta(o, "x", ZT, fundos)
	porta(o, "x", ZT, servico)

	-- 2º andar: faixas de vidro
	local y0, y1 = A2 + 2.8, A2 + 10.4
	paredeDeFora(o, "x", ZF, -X - 0.5, X + 0.5, A2, COB, BRANCO, {
		{ -44, -22, y0, y1 },
		{ -15.5, 2, y0, y1 },
		{ 6, 15.5, y0, y1 },
		{ 24, 44, y0, y1 },
	})
	paredeDeFora(o, "x", ZT, -X - 0.5, X + 0.5, A2, COB, BRANCO, {
		{ -24, -7, y0 + 5, y1 },
		{ 23, 43, y0 + 1, y1 },
	})
	paredeDeFora(o, "z", -X, ZF + 0.5, ZT - 0.5, A2, COB, BRANCO, { { 6, 13, y0, y1 } })
	paredeDeFora(o, "z", X, ZF + 0.5, ZT - 0.5, A2, COB, BRANCO, {
		{ -24, -17, y0, y1 },
		{ 6, 13, y0, y1 },
		{ 17, 28, y0, y1 },
	})
	-- faixa azul entre os andares e a platibanda
	for _, z in { { ZF - 1.1, ZF - 0.5 }, { ZT + 0.5, ZT + 1.1 } } do
		o:enfeite("Faixa", -X - 1.1, X + 1.1, A2 - 1.2, A2 + 0.6, z[1], z[2], AZUL)
	end
	for _, s2 in { -1, 1 } do
		local a, b = P.lados(s2, X + 0.5, X + 1.1)
		o:enfeite("Faixa", a, b, A2 - 1.2, A2 + 0.6, ZF - 0.5, ZT + 0.5, AZUL)
		o:parede("z", s2 * X, ZF + 0.5, ZT - 0.5, COB, TOPO, 1, BRANCO)
		o:enfeite("Friso", s2 * X - 0.8, s2 * X + 0.8, TOPO, TOPO + 0.5, ZF + 0.8, ZT - 0.8, AZUL)
	end
	for _, z in { ZF, ZT } do
		o:parede("x", z, -X - 0.5, X + 0.5, COB, TOPO, 1, BRANCO)
		o:enfeite("Friso", -X - 0.8, X + 0.8, TOPO, TOPO + 0.5, z - 0.8, z + 0.8, AZUL)
	end
	-- pilastras na frente, entre as janelas
	for _, x in { -45, -33, -21, 21, 34, 45 } do
		o:enfeite("Pilastra", x - 0.6, x + 0.6, A2 + 0.6, TOPO, ZF - 1.3, ZF - 0.5, BRANCO)
	end
	for _, x in { -45, -34, -2, 21, 45 } do
		o:enfeite("Pilastra", x - 0.6, x + 0.6, A2 + 0.6, TOPO, ZT + 0.5, ZT + 1.3, BRANCO)
	end
	-- cantos de pedra: escondem a camada clara de dentro da parede
	for _, x in { -X, X } do
		for _, z in { ZF, ZT } do
			o:enfeite("Canto", x - 0.55, x + 0.55, PISO, A2 - 1.2, z - 0.55, z + 0.55, PEDRA)
		end
	end

	-- pórtico azul da entrada, com o escudo e o nome
	local g = o:grupo("Portico")
	for _, s2 in { -1, 1 } do
		local a, b = P.lados(s2, 16.6, 19.6)
		g:caixa("Pilar", a, b, 0, COB + 7, ZF - 4.5, ZF - 0.5, AZUL)
		g:caixa("Pilar", a, b, TOPO, COB + 7, ZF - 0.5, ZF + 1, AZUL)
	end
	g:caixa("Viga", -16.6, 16.6, COB - 2.4, COB + 7, ZF - 4.5, ZF - 0.5, AZUL)
	g:caixa("Viga", -16.6, 16.6, TOPO, COB + 7, ZF - 0.5, ZF + 1, AZUL)
	g:enfeite("Friso", -19.9, 19.9, COB + 7, COB + 7.5, ZF - 4.8, ZF + 1.3, World.latao)
	grande(g:letreiro("DELEGACIA", 4.4, COB + 3.4, ZF - 4.15, 24, 6.4, AZUL, World.branco))
	g:letreiro("DE POLÍCIA", 4.4, COB - 1, ZF - 4.15, 24, 2.4, AZUL, World.latao)
	D.escudo(em(g, -12.4, 0, ZF - 4.5), COB + 2.3, 7.6)
	-- nome virado para o pátio e para a avenida
	grande(em(o, X + 0.5, COB - 7, -5.5, -90):letreiro("POLÍCIA", 0, 0, 0.35, 21, 6.4, BRANCO, AZUL))
	grande(em(o, -X - 0.5, COB - 7, -10, 90):letreiro("POLÍCIA", 0, 0, 0.35, 24, 7, BRANCO, AZUL))
	D.escudo(em(o, -X - 0.5, 0, 21, 90), COB - 7, 8)
end

---------------------------------------------------------------------------------------------
-- Escada e elevador

local function nucleo(o: Kit.Obra)
	local g = o:grupo("Nucleo")
	for i, y in { SUB, PISO, A2 } do
		local e = g:grupo("Escada")
		local cheia = i == 1
		local ym, y1 = y + 7, y + 14
		local base = if cheia then y else nil
		e:lance(4, 11.5, 14.5, 24.5, y, ym, base, CONCRETO)
		e:lance(12.5, 20, 24.5, 14.5, ym, y1, base, CONCRETO)
		e:caixa("Patamar", 4, 20, if cheia then y else ym - 0.8, ym, 24.5, 29.5, CONCRETO)
		e:caixa("Divisa", 11.5, 12.5, y, y1 + 3.4, 15.4, 24.5, PAREDE)
		e:enfeite("Corrimao", 11.3, 12.7, y1 + 3.4, y1 + 3.7, 15.3, 24.6, AZUL)
		e:luminaria(12, ym + 10, 28.6, 6, 1, 18, 0.3, true)
		local teto = y1 - LAJE
		g:parede("z", 3.7, 14.5, ZT - 0.5, y, teto, 0.6, PAREDE)
		g:parede("z", LESTE, 14.5, ZT - 0.5, y, teto, 0.6, PAREDE)
		g:parede("z", OESTE, 14.5, ZT - 0.5, y, teto, 0.6, PAREDE)
		g:caixa("Parede", 3, 3.4, y, teto, 14.5, 15.1, PAREDE)
		g:caixa("Verga", 3.4, 20.6, y + 9.4, teto, 14.5, 15.1, PAREDE)
		placa(g, "Escada", 12, y + 10.6, 14.4, 0, 6)
	end
	Elevador.construir(em(g, -0.8, 0, 18), "Delegacia", {
		{ nome = "Carceragem", sigla = "S", y = SUB, teto = PISO - LAJE },
		{ nome = "Térreo", sigla = "T", y = PISO, teto = A2 - LAJE },
		{ nome = "Comando", sigla = "2", y = A2, teto = COB - LAJE },
		{ nome = "Heliponto", sigla = "H", y = COB, teto = COB + 11 },
	}, PAREDE)
end

---------------------------------------------------------------------------------------------
-- Térreo

local function recepcao(o: Kit.Obra)
	local y = PISO
	piso(o, -17.7, 20, -25.4, NORTE - 0.3, y, World.branco)
	o:enfeite("Tapete", -4.6, 4.6, y, y + 0.1, -25, -20.4, World.cinza, Enum.Material.Fabric)
	-- escudo no chão
	o:coluna("Medalha", 0, -13.6, y, y + 0.1, 9, World.latao, false)
	o:coluna("Medalha", 0, -13.6, y, y + 0.13, 8.2, AZUL, false)
	D.estrela(o:em(CFrame.new(0, y, -13.6) * CFrame.Angles(math.pi / 2, 0, 0)), 3.6, 0.16, World.latao)

	-- balcão, de frente para a porta; quem atende entra pelo corredor
	local b = em(o, 0, y, -4)
	D.balcao(b, 17, 3, AZUL)
	b:caixa("Balcao", -8.5, -7.3, 0, 3.2, 0.8, 7.7, World.branco)
	b:caixa("Balcao", 7.3, 8.5, 0, 3.2, 0.8, 7.7, World.branco)
	for _, x in { -5.4, 0, 5.4 } do
		Moveis.cadeira(em(b, x, 0, 2.6), World.cinza)
	end
	b:ponto("recepcao", 0, 3, -3.8, 180)
	b:ponto("denuncia", 5.6, 3, -3.8, 180)
	b:caixa("Painel", -8.5, 8.5, 9.4, 11.8, 0, 0.4, AZUL)
	b:letreiro("RECEPÇÃO", -2.8, 10.6, 0, 9.4, 1.8, AZUL, World.branco)
	b:letreiro("DENÚNCIAS", 5.4, 10.6, 0, 5.6, 1.3, World.vermelho, World.branco)
	for _, x in { -8, 8 } do
		b:enfeite("Tirante", x - 0.1, x + 0.1, 11.8, 13, 0.1, 0.3, World.cinza)
	end

	-- espera, mural de procurados e avisos
	for _, z in { -20.6, -15.4 } do
		H.longarina(em(o, 14, y, z, 180), 3, AZUL)
	end
	D.mural(em(o, LESTE - 0.3, y, -19.4, 90), 6, 10, 5, "PROCURADOS", true)
	Moveis.planta(em(o, -15.8, y, -23.4), 7)
	Moveis.planta(em(o, 18, y, -23.4), 7)
	Moveis.caixaEletronico(em(o, -16.3, y, -1.6, -90))
	H.maquina(em(o, -16.2, y, -7.6, -90), AZUL)
	for _, z in { -20, -11, -1.6 } do
		luz(o, -9, y, z)
		luz(o, 10, y, z)
	end
	placa(o, "Elevador e escada", 14, y + 9.9, NORTE - 0.4, 0, 8)

	-- corredor do térreo
	local c = o:grupo("Corredor")
	piso(c, GRADE, LESTE - 0.3, NORTE + 0.3, 14.5, y, World.cinzaClaro)
	luz(c, -1, y, 9.4)
	luz(c, 13, y, 9.4)
	placa(c, "Garagem", LESTE - 0.4, y + 9.9, 9.4, 90, 6)
end

-- Paredes de dentro do térreo.
local function paredesDoTerreo(o: Kit.Obra)
	local y, t = PISO, A2 - LAJE
	-- corredor
	local passa = { 10, 18, y, y + 9 }
	local atende = vao(-2.4, 2.4, y)
	local preso = vao(-44.4, -40, y)
	o:parede("x", NORTE, -X + 0.5, LESTE + 0.3, y, t, 0.6, PAREDE, { passa, atende, preso })
	porta(o, "x", NORTE, preso, true)
	barrado(o, "x", NORTE + 0.3, 1, -X + 0.5, LESTE - 0.3, y, { passa, atende, preso })
	-- recepção: oeste e leste
	local fianca = vao(-14.4, -10, y)
	local ficha = vao(-10.4, -6, y)
	o:parede("z", -18, ZF + 0.5, NORTE - 0.3, y, t, 0.6, PAREDE, { fianca })
	porta(o, "z", -18, fianca, true)
	barrado(o, "z", -17.7, 1, ZF + 0.5, NORTE - 0.3, y, { fianca })
	placa(o, "Fiança e advogados", -17.6, y + 9.9, -12.2, -90, 9)
	local garagem = vao(7, 11.8, y)
	o:parede("z", LESTE, ZF + 0.5, 14.5, y, t, 0.6, PAREDE, { ficha, garagem })
	porta(o, "z", LESTE, ficha)
	porta(o, "z", LESTE, garagem)
	barrado(o, "z", LESTE - 0.3, -1, ZF + 0.5, NORTE - 0.3, y, { ficha })
	placa(o, "Fichamento", LESTE - 0.4, y + 9.9, -8.2, 90, 7)
	-- garagem / fichamento
	local interno = vao(26, 30.4, y)
	o:parede("x", -3, LESTE + 0.3, X - 0.5, y, t, 0.6, PAREDE, { interno })
	porta(o, "x", -3, interno, true)
end

local function fianca(o: Kit.Obra)
	local y = PISO
	-- sala dos advogados e da fiança (x -32..-18)
	piso(o, -31.7, -18.3, -25.4, NORTE - 0.3, y, World.abeto, TABUA)
	local passa = vao(-22, -17.6, y)
	o:parede("z", -32, ZF + 0.5, NORTE - 0.3, y, A2 - LAJE, 0.6, PAREDE, { passa })
	porta(o, "z", -32, passa, true)
	placa(o, "Parlatório", -31.6, y + 9.9, -19.8, -90, 6)
	local b = em(o, -25, y, -4.4)
	D.balcao(b, 12, 2, World.verde)
	for _, x in { -3, 3 } do
		Moveis.cadeira(em(b, x, 0, 2.8), World.cinza)
	end
	b:letreiro("FIANÇA", 0, 9.6, 8, 8, 1.8, World.verde, World.branco)
	b:ponto("fianca", 0, 3, -3.8, 180)
	Moveis.arquivo(em(o, -28.6, y, NORTE - 1.7), 2)
	local mesa = em(o, -25.4, y, -21.4, 180)
	Moveis.escrivaninha(mesa, 6.4, World.marrom)
	Moveis.cadeira(em(mesa, 0, 0, 2.8), World.preto)
	Moveis.cadeira(em(mesa, -1.7, 0, -3.4, 180), World.cinza)
	mesa:ponto("advogado", 1.6, 3, -4, 180)
	Moveis.quadro(em(o, -31.7, y, -10, -90), 7, 5, 3.2, 1)
	luz(o, -25, y, -19)
	luz(o, -25, y, -8)

	-- parlatório: visitante na frente, preso atrás do vidro
	piso(o, -45.4, -32.3, -25.4, NORTE - 0.3, y, World.cinzaClaro)
	local z = -10
	o:parede("x", z, -X + 0.5, -32.3, y, A2 - LAJE, 0.5, PAREDE, { { -44.6, -33.2, y + 3.4, y + 8 } })
	local vidro = o:vidro(-44.6, -33.2, y + 3.4, y + 8, z - 0.1, z + 0.1)
	vidro.Transparency = 0.7
	o:caixa("Bancada", -45.4, -32.4, y + 2.9, y + 3.2, z - 1.6, z + 1.6, World.cinza)
	for i, x in { -42.4, -38.9, -35.4 } do
		for _, s in { -1, 1 } do
			o:enfeite("Telefone", x + 1, x + 1.4, y + 4, y + 5.6, z + s * 0.4 - 0.2, z + s * 0.4 + 0.2, World.preto)
			o:caixa("Banqueta", x - 0.8, x + 0.8, y, y + 1.7, z + s * 3 - 0.8, z + s * 3 + 0.8, AZUL)
		end
		if i < 3 then
			o:enfeite("Divisoria", x + 1.7, x + 1.85, y + 3.2, y + 7.4, z - 1.6, z + 1.6, AZUL_CLARO)
		end
	end
	o:ponto("visita", -38.9, y + 3, z - 5.6, 180)
	o:ponto("preso_em_visita", -38.9, y + 3, z + 5.4, 0)
	H.longarina(em(o, -40.6, y, -24.2, 180), 3, AZUL)
	luz(o, -39, y, -18)
	luz(o, -39, y, -3)
end

-- Fechamento da carceragem no corredor: grade com porta e a parede em cima.
local function portaoDaCarceragem(o: Kit.Obra, y: number)
	D.grade(o, "z", GRADE, NORTE + 0.3, 14.5, y, y + 10, { 7, 11 })
	o:caixa("Verga", GRADE - 0.3, GRADE + 0.3, y + 10, y + 13, NORTE + 0.3, 14.5, PAREDE)
	o:caixa("Parede", GRADE - 0.3, OESTE - 0.3, y, y + 13, 14.5, 15.1, PAREDE)
end

local function celas(o: Kit.Obra)
	local y = PISO
	piso(o, -45.4, GRADE, NORTE + 0.3, SUL, y, World.cinzaClaro)
	portaoDaCarceragem(o, y)
	placa(o, "Celas", GRADE + 0.4, y + 11.4, 9.4, -90, 6)
	local L = 8.65
	local x0 = OESTE - 0.3 - 4 * L
	for i = 1, 4 do
		local x = x0 + (i - 0.5) * L
		D.cela(em(o, x, y, SUL), L, ZT - 0.5 - SUL, 10, "cela_comum", tostring(i), World.laranja)
		o:parede("z", x - L / 2, SUL, ZT - 0.5, y, y + 13, 0.5, PAREDE)
		o:luminaria(x, y + 13, 23, 2.4, 1, 13, 0.16, true)
	end
	o:caixa("Verga", x0, OESTE - 0.3, y + 10, y + 13, SUL - 0.2, SUL + 0.2, PAREDE)
	-- passagem para o pátio
	placa(o, "Pátio", (PASSAGEM[1] + PASSAGEM[2]) / 2, y + 10, ZT - 0.7, 0, 4)
	-- mesa do carcereiro
	local m = em(o, -20, y, 7.6, 180)
	Moveis.escrivaninha(m, 6, World.cinza)
	Moveis.cadeira(em(m, 0, 0, 2.6), World.preto)
	o:ponto("carcereiro", -20, y + 3, 11.2, 0)
	D.bancoLongo(em(o, -31, y, NORTE + 1.4), 9)
	for _, x in { -39, -26, -13 } do
		luz(o, x, y, 9.4)
	end
end

local function fichamento(o: Kit.Obra)
	local y = PISO
	piso(o, LESTE + 0.3, 32.7, -25.4, -3.3, y, World.cinzaClaro)
	local inter, obs = vao(-9.4, -5, y), vao(-23.6, -19.2, y)
	o:parede("z", 33, ZF + 0.5, -3.3, y, A2 - LAJE, 0.6, PAREDE, { inter, obs })
	porta(o, "z", 33, inter)
	porta(o, "z", 33, obs)
	placa(o, "Interrogatório", 32.6, y + 9.9, -7.2, 90, 6)
	placa(o, "Observação", 32.6, y + 9.9, -21.4, 90, 6)
	-- foto: régua na parede da frente e câmera
	D.regua(em(o, 26.6, y, ZF + 0.5, 180))
	D.camera(em(o, 26.6, y, -17, 0))
	o:ponto("ficha_foto", 26.6, y + 3, -22.6, 180)
	-- digitais e registro
	local m = em(o, 30.4, y, -13.6, 90)
	Moveis.escrivaninha(m, 6, World.cinza)
	m:enfeite("LeitorDeDigitais", -0.6, 0.6, 3.1, 3.5, -1.3, -0.5, World.preto)
	m:enfeite("LeitorDeDigitais", -0.4, 0.4, 3.5, 3.55, -1.2, -0.6, World.lima, LUZ)
	m:ponto("fichamento", 0, 3, -3.6, 180)
	Moveis.arquivo(em(o, 21.9, y, -13.6, -90), 2)
	luz(o, 26.6, y, -19, 0.18)
	luz(o, 26.6, y, -9, 0.18)

	-- interrogatório e a sala atrás do espelho
	piso(o, 33.3, 45.4, -25.4, -3.3, y, World.cinza)
	o:parede("x", -15, 33.3, X - 0.5, y, A2 - LAJE, 0.5, PAREDE, { { 35, 44, y + 3.4, y + 8 } })
	local espelho = o:vidro(35, 44, y + 3.4, y + 8, -15.1, -14.9)
	espelho.Color = World.vidroEscuro
	espelho.Transparency = 0.35
	espelho.Reflectance = 0.3
	local s = em(o, 41.2, y, -9)
	D.mesaDeAco(s, 5, 3)
	Moveis.cadeira(em(s, 0, 0, 2.8), World.cinza)
	Moveis.cadeira(em(s, -1.3, 0, -2.8, 180), World.preto)
	s:enfeite("Gravador", 1.4, 2.1, 3.1, 3.4, -0.4, 0.4, World.preto)
	s:enfeite("Algema", -0.3, 0.3, 3.1, 3.2, 0.7, 1.1, World.cinzaClaro)
	o:ponto("interrogatorio", 36, y + 3, -9.4, -90)
	o:enfeite("Pendente", 41, 41.4, y + 8.4, y + 13, -9.2, -8.8, World.preto)
	o:luminaria(41.2, y + 8.4, -9, 2.4, 2.4, 15, 0.45, false)
	local c = em(o, 42, y, -17.4, 180)
	D.console(c)
	o:ponto("observacao", 39.2, y + 3, -20.6, 180)
	o:luminaria(39, y + 13, -20.4, 3, 1, 14, 0.12, true)
end

local function garagem(o: Kit.Obra)
	local y = PISO
	piso(o, LESTE + 0.3, X - 0.6, -2.7, ZT - 0.6, y, World.cinza)
	for i, p in PORTOES do
		local z = (p[1] + p[2]) / 2
		for _, d in { -5.3, 5.3 } do
			o:enfeite("Linha", 27.4, 45.4, y + 0.06, y + 0.1, z + d - 0.15, z + d + 0.15, World.amarelo)
		end
		-- a do meio fica livre: é onde a viatura do jogador aparece
		if i ~= 2 then
			D.viatura(em(o, 35.8, y + 0.06, z, -90))
		end
		o:ponto("viatura", 36, y + 2, z, -90)
		luz(o, 34, y, z, 0.22)
	end
	-- pneus, ferramentas e extintor
	local f = em(o, LESTE + 0.3, y, 19.6, -90)
	f:caixa("Bancada", -3.4, 3.4, 0, 3.2, -2.2, 0, World.cinza)
	f:enfeite("Tampo", -3.6, 3.6, 3.2, 3.5, -2.4, 0, World.abeto)
	f:enfeite("Painel", -3.4, 3.4, 4.4, 8, -0.2, 0, AZUL)
	for i = 0, 5 do
		local x = -2.8 + i * 1.1
		local cor = if i % 2 == 0 then World.cinzaClaro else World.vermelho
		f:enfeite("Ferramenta", x - 0.12, x + 0.12, 5, 7.2 - i % 3 * 0.4, -0.35, -0.2, cor)
		f:enfeite("Ferramenta", x - 0.3, x + 0.3, 6.8 - i % 3 * 0.4, 7.4 - i % 3 * 0.4, -0.35, -0.2, cor)
	end
	for i = 0, 2 do
		o:coluna("PneuEmpilhado", 22.6, 0.6, y + i * 0.95, y + 0.9 + i * 0.95, 2.6, World.preto, i == 0)
	end
	placa(o, "Fichamento", 28.2, y + 9.9, -2.6, 180, 7)
	placa(o, "Delegacia", LESTE + 0.4, y + 9.9, 9.4, -90, 7)
end

---------------------------------------------------------------------------------------------
-- 2º andar

type PortaDeSala = { a: number, b: number, nome: string, larg: number? }

local function andar(o: Kit.Obra, y: number, frente: { PortaDeSala }, fundo: { PortaDeSala }, oeste: number)
	local t = y + 13
	local vaos: { Kit.Vao } = {}
	for _, p in frente do
		local v = vao(p.a, p.b, y)
		table.insert(vaos, v)
		porta(o, "x", NORTE, v, true)
		placa(o, p.nome, (p.a + p.b) / 2, y + 9.9, NORTE + 0.4, 180, p.larg or 7)
	end
	o:parede("x", NORTE, oeste, X - 0.5, y, t, 0.6, PAREDE, vaos)
	barrado(o, "x", NORTE + 0.3, 1, oeste, X - 0.5, y, vaos)
	local atras: { Kit.Vao } = {}
	for _, p in fundo do
		local v = vao(p.a, p.b, y)
		table.insert(atras, v)
		porta(o, "x", SUL, v)
		placa(o, p.nome, (p.a + p.b) / 2, y + 9.9, SUL - 0.4, 0, p.larg or 7)
	end
	for _, r in { { oeste, OESTE - 0.3 }, { LESTE + 0.3, X - 0.5 } } do
		if r[2] > r[1] then
			o:parede("x", SUL, r[1], r[2], y, t, 0.6, PAREDE, atras)
			barrado(o, "x", SUL - 0.3, -1, r[1], r[2], y, atras)
		end
	end
	piso(o, oeste, X - 0.5, NORTE + 0.3, 14.5, y, World.cinzaClaro)
	for x = -36, 36, 18 do
		if x > oeste then
			luz(o, x, y, 9.4, 0.14)
		end
	end
end

local function comando(o: Kit.Obra)
	local y = A2
	local t = y + 13
	andar(o, y, {
		{ a = -26, b = -21.6, nome = "Cursos" },
		{ a = -1.6, b = 2.8, nome = "Operações" },
		{ a = 15.6, b = 20, nome = "Investigação" },
		{ a = 24, b = 28.4, nome = "Comandante", larg = 8 },
	}, {
		{ a = -32, b = -27.6, nome = "Arsenal" },
		{ a = -12, b = -7.6, nome = "Vestiário" },
		{ a = 22, b = 26.4, nome = "Grupamento Aéreo", larg = 9 },
	}, -X + 0.5)
	for _, x in { -20, 4, 22 } do
		o:parede("z", x, ZF + 0.5, NORTE - 0.3, y, t, 0.6, PAREDE)
	end
	o:parede("z", -26, SUL + 0.3, ZT - 0.5, y, t, 0.6, PAREDE)

	-- cursos: quadro na parede oeste
	local c = o:grupo("Cursos")
	piso(c, -45.4, -20.3, -25.4, 3.7, y, World.betula, TABUA)
	local q = em(c, -45.5, y, -11, -90)
	q:enfeite("Quadro", -8.3, 8.3, 3.2, 9.8, -0.15, 0, World.cinza)
	q:enfeite("Quadro", -8, 8, 3.5, 9.5, -0.22, 0, World.branco)
	q:letreiro("CURSOS DA POLÍCIA", 0, 8.4, -0.1, 12, 1.5, World.branco, AZUL)
	for i, texto in { "1  Abordagem", "2  Tiro", "3  Direção", "4  Pilotagem (GAM)" } do
		q:letreiro(
			texto,
			if i <= 2 then 3.8 else -3.8,
			6.4 - (i - 1) % 2 * 1.7,
			-0.1,
			7,
			1.1,
			World.branco,
			World.cinza
		)
	end
	D.escudo(em(q, 0, 0, 0), 11.4, 2.4)
	q:caixa("Pulpito", 6.6, 8.8, 0, 4, -5, -3.6, World.marrom)
	q:enfeite("Pulpito", 6.4, 9, 4, 4.3, -5.3, -3.4, World.latao)
	q:ponto("curso", 0, 3, -5, 0)
	for _, x in { -36.4, -31.2, -26 } do
		D.mesaDeAco(em(c, x, y, -13, 90), 17, 2)
		for i = 0, 3 do
			Moveis.cadeira(em(c, x + 2.1, y, -19.4 + i * 4.3, 90), AZUL)
			c:enfeite("Caderno", x - 0.5, x + 0.4, y + 3.1, y + 3.2, -20 + i * 4.3, -18.8 + i * 4.3, World.branco)
		end
	end
	luz(c, -38, y, -11, 0.14)
	luz(c, -28, y, -11, 0.14)

	-- operações (190): telão na parede oeste e duas fileiras de mesas
	local p = o:grupo("Operacoes")
	piso(p, -19.7, 3.7, -25.4, 3.7, y, World.cinza)
	D.telao(em(p, -19.7, y, -12.6, -90), 7.4)
	em(p, -19.7, y + 11.4, -12.6, -90):letreiro("CENTRAL 190", 0, 0, 0, 10, 1.5, AZUL, World.branco)
	for _, x in { -11, -3.8 } do
		for _, z in { -20.4, -14, -7.6 } do
			local m = em(p, x, y, z, 90)
			D.console(m)
			Moveis.cadeira(em(m, 0, 0, 2.7), World.preto)
		end
	end
	p:ponto("central_190", -15.6, y + 3, -10.8, 90)
	luz(p, -8, y, -18, 0.1)
	luz(p, -8, y, -6, 0.1)

	-- investigação
	local n = o:grupo("Investigacao")
	piso(n, 4.3, 21.7, -25.4, 3.7, y, World.abeto, TABUA)
	local mural = em(n, 4.3, y, -11, -90)
	D.mural(mural, 6.2, 14, 5.6, "CASO ABERTO", false)
	D.fios(mural, 6.2, { { -5.6, 1.6 }, { -1.8, -1.2 }, { 2.2, 1.7 }, { 5.6, -1 }, { -1.8, -1.2 }, { -5.4, -1.4 } })
	mural:ponto("investigacao", 0, 3, -4.4, 0)
	for _, z in { -20, -10.4 } do
		local m = em(n, 17.2, y, z, 90)
		Moveis.escrivaninha(m, 6, World.marrom)
		Moveis.cadeira(em(m, 0, 0, 2.7), World.preto)
	end
	Moveis.arquivo(em(n, 9, y, 2.2), 3)
	luz(n, 12, y, -17, 0.16)
	luz(n, 12, y, -5, 0.16)

	-- comandante
	local d = em(o:grupo("Comandante"), 34, y, -11)
	d:enfeite("Piso", -11.7, 11.4, 0, 0.06, -14.4, 14.6, World.marrom, TABUA)
	Moveis.tapete(em(d, 0, 0, 0), 15, 14, AZUL)
	D.escudo(em(d, 11.5, 0, 0, 90), 8.4, 5)
	local mesa = em(d, 4.4, 0, 0, 90)
	Moveis.escrivaninha(mesa, 9, World.marrom)
	Moveis.cadeira(em(mesa, 0, 0, 3), World.preto)
	Moveis.cadeira(em(mesa, -2.4, 0, -3.6, 180), AZUL)
	Moveis.cadeira(em(mesa, 2.4, 0, -3.6, 180), AZUL)
	mesa:ponto("comandante", 0, 3, -7, 180)
	for _, s in { -1, 1 } do
		local m = em(d, 9.6, 0, s * 6.4, 90)
		m:coluna("Mastro", 0, 0, 0, 0.4, 1.6, World.latao, false)
		m:coluna("Mastro", 0, 0, 0.4, 9, 0.25, World.latao, false)
		m:enfeite("Bandeira", 0.1, 1.5, 3.4, 8.6, -0.3, 0.3, if s > 0 then AZUL else World.verde)
	end
	-- medalhas na parede oeste, estante e sofá
	local med = em(d, -11.7, 0, -4, -90)
	med:enfeite("Medalhas", -4, 4, 5, 8.4, -0.3, 0, World.marrom)
	med:enfeite("Medalhas", -3.7, 3.7, 5.3, 8.1, -0.36, 0, AZUL)
	for i = 0, 4 do
		med:enfeite(
			"Fita",
			-3.2 + i * 1.5,
			-2.8 + i * 1.5,
			6.7,
			7.8,
			-0.42,
			0,
			if i % 2 == 0 then World.vermelho else World.lima
		)
		med:disco("Medalha", -3 + i * 1.5, 6.3, -0.42, 0.9, 0.1, World.latao)
	end
	Moveis.sofa(em(d, -9.6, 0, -4, -90), 8, World.preto)
	Moveis.estante(em(d, 6, 0, 13.6), 9, 8, World.marrom)
	Moveis.planta(em(d, -9.8, 0, -12.6), 7)
	luz(d, 0, 0, -7, 0.14)
	luz(d, 0, 0, 6, 0.14)

	-- arsenal: a grade separa o balcão das armas
	local a = o:grupo("Arsenal")
	piso(a, -45.4, -26.3, SUL + 0.3, ZT - 0.6, y, World.cinza)
	D.armeiro(em(a, -36.6, y, ZT - 0.5), 15)
	D.coletes(em(a, -43.2, y, 19.6, -90), 3)
	a:caixa("Municao", -28.6, -26.5, y, y + 3, 23.4, 29.2, World.verde)
	for i = 0, 2 do
		a:enfeite(
			"Caixa",
			-28.4,
			-26.8,
			y + 3,
			y + 4.1,
			23.6 + i * 1.9,
			25.2 + i * 1.9,
			if i == 1 then World.abeto else AZUL
		)
	end
	a:ponto("arsenal", -36.6, y + 3, 24.6, 180)
	a:ponto("coletes", -39.4, y + 3, 19.4, 90)
	luz(a, -36, y, 21, 0.2)

	-- vestiário
	local v = o:grupo("Vestiario")
	piso(v, -25.7, OESTE - 0.3, SUL + 0.3, ZT - 0.6, y, World.branco)
	H.vestiario(em(v, -15.4, y, ZT - 1.6), 8, AZUL, AZUL_CLARO)
	D.bancoLongo(em(v, -16.4, y, 24), 8)
	v:ponto("uniforme_policial", -9.6, y + 3, 25, 180)
	H.pia(em(v, -24.6, y, 18.4, -90))
	H.pia(em(v, -24.6, y, 22.4, -90))
	luz(v, -20, y, 21, 0.14)
	luz(v, -10, y, 21, 0.14)

	-- Grupamento Aéreo
	local g = o:grupo("GAM")
	piso(g, LESTE + 0.3, 45.4, SUL + 0.3, ZT - 0.6, y, World.cinzaClaro)
	Moveis.mesaDeReuniao(em(g, 37, y, 22.6), 10, 4.4, World.marrom, AZUL)
	g:enfeite("Mapa", 33.4, 40.6, y + 3.1, y + 3.16, 21, 24.2, World.verde:Lerp(World.lima, 0.35))
	g:enfeite("Mapa", 34, 37, y + 3.12, y + 3.18, 21.6, 23.6, World.azulClaro)
	local asa = em(g, LESTE + 0.3, y, 25, -90)
	asa:letreiro("GAM", 0, 10, 0, 5, 1.8, AZUL, World.branco)
	asa:enfeite("Prateleira", -3, 3, 5, 5.3, -1.6, 0, World.cinza)
	for i = -1, 1 do
		local cap = em(asa, i * 1.9, 5.3, -0.8)
		cap:enfeite("Capacete", -0.6, 0.6, 0, 1.2, -0.6, 0.6, if i == 0 then World.branco else AZUL)
		cap:enfeite("Viseira", -0.5, 0.5, 0.2, 0.7, -0.68, -0.6, World.preto)
	end
	asa:caixa("Armario", -3, 3, 0, 3.2, -1.6, 0, AZUL)
	asa:ponto("gam", 0, 3, -4, 0)
	luz(g, 37, y, 21, 0.16)
	luz(g, 26, y, 21, 0.12)
end

---------------------------------------------------------------------------------------------
-- Subsolo

local function carceragem(o: Kit.Obra)
	local y = SUB
	-- corredor até o fim da ala leste
	local estande = vao(38, 42.4, y)
	local comer = { -40, -28, y, y + 9 }
	o:parede("x", NORTE, -X + 0.5, X - 0.5, y, 0, 0.6, PAREDE, { estande, comer })
	porta(o, "x", NORTE, estande, true)
	placa(o, "Estande de tiro", 40.2, y + 9.9, NORTE + 0.4, 180, 8)
	barrado(o, "x", NORTE + 0.3, 1, GRADE, X - 0.5, y, { estande })
	local provas = vao(24, 28.4, y)
	o:parede("x", SUL, LESTE + 0.3, X - 0.5, y, 0, 0.6, PAREDE, { provas })
	porta(o, "x", SUL, provas)
	placa(o, "Depósito de provas", 26.2, y + 9.9, SUL - 0.4, 0, 9)
	piso(o, GRADE, X - 0.5, NORTE + 0.3, 14.5, y, World.cinzaClaro)
	for _, x in { -1, 14, 28, 40 } do
		luz(o, x, y, 9.4, 0.22)
	end

	-- celas federais
	local f = o:grupo("Federal")
	piso(f, -45.4, GRADE, NORTE + 0.3, SUL, y, World.cinza)
	portaoDaCarceragem(f, y)
	em(f, GRADE + 0.4, y + 11.5, 9.4, -90):letreiro("PRISÃO FEDERAL", 0, 0, 0, 9.4, 1.7, World.vermelho, World.branco)
	f:enfeite("Limite", -45.4, GRADE - 0.4, y + 0.06, y + 0.1, 12.4, 12.8, World.amarelo)
	local L = (X - 0.5 + OESTE - 0.3) / 4
	for i = 1, 4 do
		local x = -X + 0.5 + (i - 0.5) * L
		D.cela(em(f, x, y, SUL), L, ZT - 0.5 - SUL, 10, "cela_federal", `F{i}`, World.vermelho)
		if i > 1 then
			f:parede("z", x - L / 2, SUL, ZT - 0.5, y, 0, 0.6, CONCRETO)
		end
		f:luminaria(x, y + 13, 23, 2.4, 1, 13, 0.18, true)
	end
	f:caixa("Verga", -X + 0.5, OESTE - 0.3, y + 10, 0, SUL - 0.2, SUL + 0.2, PAREDE)
	for _, x in { -39, -26, -13 } do
		luz(f, x, y, 9, 0.22)
	end

	-- refeitório
	local r = o:grupo("Refeitorio")
	piso(r, -45.4, -17.3, -25.4, 3.7, y, World.cinzaClaro)
	o:parede("z", -17, ZF + 0.5, NORTE - 0.3, y, 0, 0.6, PAREDE)
	for _, z in { -6.6, -14 } do
		D.refeitorio(em(r, -33, y, z), 12)
	end
	local b = em(r, -28, y, -22.6, 180)
	b:caixa("Balcao", -8, 8, 0, 3.2, -1, 1, World.cinzaClaro)
	b:enfeite("Tampo", -8.2, 8.2, 3.2, 3.45, -1.3, 1, World.cinza)
	for i = 0, 4 do
		local cor = ({ World.laranja, World.lima, World.branco, World.marrom, World.amarelo })[i + 1]
		b:enfeite("Cuba", -7.2 + i * 3, -5 + i * 3, 3.45, 3.6, -0.8, 0.6, cor)
	end
	b:enfeite("Protetor", -8, 8, 5.2, 5.4, -1.1, 0.4, World.cinza)
	for _, x in { -7.8, 7.8 } do
		b:enfeite("Protetor", x - 0.1, x + 0.1, 3.4, 5.3, -0.1, 0.1, World.cinza)
	end
	b:ponto("refeitorio", 0, 3, -3.4, 180)
	-- trabalho dos presos: dobrar roupa
	local t = em(r, -20.6, y, -4, 90)
	D.mesaDeAco(t, 9, 3)
	for i = -1, 1 do
		t:enfeite("Roupa", i * 2.8 - 0.9, i * 2.8 + 0.9, 3.1, 3.9 + i * 0.2, -0.8, 0.8, World.laranja)
	end
	t:ponto("trabalho_do_preso", 0, 3, -4, 180)
	for _, x in { -39, -26 } do
		luz(r, x, y, -14, 0.22)
		luz(r, x, y, -3, 0.18)
	end

	-- estande: atira-se de x = 34 para oeste
	local e = o:grupo("Estande")
	piso(e, -16.7, X - 0.5, -25.4, 3.7, y, World.cinza)
	e:caixa("Barreira", -16.7, -15.6, y, y + 11, -25.4, 3.7, World.preto)
	local n, passo = 5, 5.8
	for i = 0, n do
		local z = -25.4 + i * passo
		e:caixa("Divisoria", 30, 34, y, y + 8, z - 0.15, z + 0.15, AZUL)
		if i < n then
			local zm = z + passo / 2
			e:caixa("Bancada", 30, 31.6, y + 2.9, y + 3.3, z + 0.15, z + passo - 0.15, World.abeto)
			D.alvo(em(e, -12 + i % 2 * 12, y, zm, -90))
			e:enfeite("Pista", -15.4, 30, y + 0.06, y + 0.1, z - 0.1, z + 0.1, World.amarelo)
			em(e, 30, y + 9.2, zm, -90):letreiro(tostring(i + 1), 0, 0, 0, 1.8, 1.6, World.preto, World.amarelo)
			e:ponto("tiro", 33.4, y + 3, zm, 90)
			if i % 2 == 0 then
				luz(e, -8, y, zm, 0.3)
				luz(e, 12, y, zm, 0.2)
			end
		end
	end
	luz(e, 39, y, -18, 0.2)
	luz(e, 39, y, -6, 0.2)
	D.armeiro(em(e, X - 0.5, y, -16, 90), 9)
	em(e, X - 0.5, y + 10, -16, 90):letreiro("USE O PROTETOR", 0, 0, 0, 9, 1.4, World.amarelo, World.preto)

	-- depósito de provas
	local q = o:grupo("Provas")
	piso(q, LESTE + 0.3, X - 0.5, SUL + 0.3, ZT - 0.6, y, World.cinzaClaro)
	for k, z in { ZT - 1.8, 22 } do
		for i = 0, 2 do
			local x = 33 + i * 5
			q:caixa("Estante", x - 2.3, x + 2.3, y, y + 0.3, z - 1.1, z + 1.1, World.cinza)
			for _, s in { -2.2, 2.2 } do
				q:enfeite("Estante", x + s - 0.1, x + s + 0.1, y, y + 8, z - 1.1, z + 1.1, World.cinza)
			end
			for h = 1, 3 do
				q:enfeite("Estante", x - 2.3, x + 2.3, y + h * 2.5, y + h * 2.5 + 0.2, z - 1.1, z + 1.1, World.cinza)
			end
			for h = 0, 2 do
				local cor = ({ World.arenito, World.betula, World.abeto })[(h + i + k) % 3 + 1]
				q:enfeite("Prova", x - 2, x - 0.3, y + 0.3 + h * 2.5, y + 1.9 + h * 2.5, z - 0.8, z + 0.8, cor)
				if (h + i) % 2 == 0 then
					q:enfeite(
						"Prova",
						x + 0.2,
						x + 1.7,
						y + 0.3 + h * 2.5,
						y + 1.4 + h * 2.5,
						z - 0.7,
						z + 0.7,
						World.arenito
					)
				end
			end
		end
	end
	q:ponto("provas", 28, y + 3, 24, 90)
	luz(q, 27, y, 22, 0.22)
	luz(q, 38, y, 25, 0.22)
end

---------------------------------------------------------------------------------------------
-- Teto

local function heliponto(o: Kit.Obra)
	local c = em(o, HELI.x, COB, HELI.z)
	local M, y = HELI.m, 1
	c:caixa("Heliponto", -M, M, 0, y, -M, M, AZUL)
	local function pinta(x0: number, x1: number, z0: number, z1: number, cor: Color3)
		c:enfeite("Pintura", x0, x1, y, y + 0.04, z0, z1, cor)
	end
	-- borda amarela, quadrado branco e o H
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, M - 1.6, M - 0.8)
		pinta(a, b, -M + 0.8, M - 0.8, World.amarelo)
		pinta(-M + 1.6, M - 1.6, a, b, World.amarelo)
		a, b = P.lados(s, 10, 10.8)
		pinta(a, b, -10.8, 10.8, World.branco)
		pinta(-10, 10, a, b, World.branco)
		a, b = P.lados(s, 3.2, 5.2)
		pinta(a, b, -6.4, 6.4, World.branco)
	end
	pinta(-3.2, 3.2, -1, 1, World.branco)
	local nome = c:enfeite("Nome", -6, 6, y, y + 0.05, 11.6, 14.6, AZUL)
	nome.Size = Vector3.new(3, 0.05, 12)
	nome.CFrame *= CFrame.Angles(0, -math.pi / 2, 0)
	Pecas.escrever(nome, "POLÍCIA", World.branco, { Enum.NormalId.Top })
	c:ponto("heliponto", 0, y + 1, 0)
	Pecas.cunha(
		c.pai,
		"Rampa",
		Vector3.new(8, 1, 5),
		c.cf * CFrame.new(M + 2.5, 0.5, 4) * CFrame.Angles(0, -math.pi / 2, 0),
		CONCRETO,
		Mat.sidewalk,
		true
	)
	local g = c:grupo("LuzDoHeliponto")
	for lado = 0, 3 do
		local f = g:em(CFrame.Angles(0, lado * math.pi / 2, 0))
		for i, x in { -M + 0.5, -5.5, 5.5 } do
			local l = f:enfeite("Lampada", x - 0.3, x + 0.3, y, y + 0.55, -M + 0.1, -M + 0.7, World.azulClaro)
			if i == 1 then
				PatioPecas.luz(l, 18, 0.7)
			else
				l:SetAttribute("Lampada", true)
			end
		end
	end
	PatioPecas.noite(g)
end

local function cobertura(o: Kit.Obra)
	o:enfeite("Manta", -45.5, 45.5, COB, COB + 0.05, ZF + 0.5, 14.5, World.cinzaClaro)
	o:enfeite("Manta", -45.5, OESTE - 0.3, COB, COB + 0.05, 14.5, ZT - 0.5, World.cinzaClaro)
	o:enfeite("Manta", LESTE + 0.3, 45.5, COB, COB + 0.05, 14.5, ZT - 0.5, World.cinzaClaro)
	heliponto(o:grupo("Heliponto"))
	-- casa da escada e do elevador
	local y, teto = COB, COB + 11
	local saida = { 12.8, 19.4, y, y + 8.6 }
	o:parede("x", SUL, 3.4, LESTE + 0.3, y, teto, 0.6, BRANCO, { saida })
	o:portaNoVao("x", SUL, saida, World.cinza, AZUL, true, true)
	o:parede("x", ZT, OESTE - 0.3, LESTE + 0.3, TOPO, teto, 1, BRANCO)
	o:parede("z", OESTE, 14.5, ZT - 0.5, y, teto, 0.6, BRANCO)
	o:parede("z", LESTE, 15.1, ZT - 0.5, y, teto, 0.6, BRANCO)
	o:parede("z", 3.7, 15.1, ZT - 0.5, y, teto, 0.6, PAREDE)
	o:caixa("Parede", 3, 3.4, y, teto, 14.5, 15.1, BRANCO)
	o:caixa("Telhado", OESTE - 0.8, LESTE + 0.8, teto, teto + 1, 9.6, ZT + 0.8, World.branco)
	o:enfeite("Friso", OESTE - 1, LESTE + 1, teto + 1, teto + 1.4, 9.4, ZT + 1, AZUL)
	o:luminaria(-0.8, teto, 12, 5, 0.8, 18, 0.25, true)
	o:luminaria(12, teto, 22, 6, 0.8, 18, 0.25, true)
	-- ar-condicionado
	for _, z in { -14, -4 } do
		o:caixa("ArCondicionado", 16, 24, COB, COB + 4, z - 3.4, z + 3.4, World.cinzaClaro)
		for _, d in { -2, 2 } do
			o:coluna("Ventilador", 20 + d, z, COB + 4, COB + 4.2, 3.2, World.cinza, false)
		end
	end
	-- antena de rádio: treliça vermelha e branca
	local a = em(o, 36, COB, -8)
	a:caixa("Base", -4, 4, 0, 1, -4, 4, World.cinza)
	local H0, N = 34, 7
	for i = 0, N - 1 do
		local y0, y1 = 1 + i * H0 / N, 1 + (i + 1) * H0 / N
		local r0, r1 = 3 - i * 0.36, 3 - (i + 1) * 0.36
		local cor = if i % 2 == 0 then World.vermelho else World.branco
		for k = 0, 3 do
			local f = a:em(CFrame.Angles(0, k * math.pi / 2, 0))
			f:barra("Antena", Vector3.new(r0, y0, r0), Vector3.new(r1, y1, r1), 0.35, 0.35, cor)
			f:barra("Antena", Vector3.new(r0, y0, r0), Vector3.new(-r1, y1, r1), 0.2, 0.2, cor)
			f:barra("Antena", Vector3.new(r1, y1, r1), Vector3.new(-r1, y1, r1), 0.2, 0.2, cor)
		end
	end
	a:enfeite("Antena", -0.2, 0.2, H0 + 1, H0 + 9, -0.2, 0.2, World.branco)
	for _, p in { { 1.6, 20, 0 }, { -1.6, 25, 90 } } do
		Pecas.cilindro(
			a.pai,
			"Parabolica",
			3.4,
			0.6,
			a.cf * CFrame.new(p[1], p[2], -1.6) * CFrame.Angles(0, math.rad(90 + p[3]), 0),
			World.branco,
			Mat.built,
			false
		)
	end
	local g = a:grupo("LuzDaAntena")
	PatioPecas.luz(g:enfeite("Lampada", -0.5, 0.5, H0 + 9, H0 + 10, -0.5, 0.5, World.vermelho), 14, 0.6)
	PatioPecas.noite(g)
end

function Delegacia.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	casca(o:grupo("Fachada"))
	nucleo(o)
	local t = o:grupo("Terreo")
	paredesDoTerreo(t:grupo("Paredes"))
	recepcao(t:grupo("Recepcao"))
	fianca(t:grupo("Fianca"))
	celas(t:grupo("Celas"))
	fichamento(t:grupo("Fichamento"))
	garagem(t:grupo("Garagem"))
	comando(o:grupo("Comando"))
	carceragem(o:grupo("Subsolo"))
	cobertura(o:grupo("Cobertura"))
	Patio.construir(o:grupo("Patio"))
end

return Delegacia
