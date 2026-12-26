--!strict
-- Torre de controle (VOX-33): prédio baixo na avenida, fuste de concreto com elevador e a
-- cabine de vidro a 64 studs do chão, com vista para a pista inteira.
-- Coordenadas: z = 0 na beira do lote (a Rua do Hangar em -Z), +z para a pista; y = 0 na calçada.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local A = require(script.Parent.AeroportoPecas)
local D = require(script.Parent.DelegaciaMoveis)
local Elevador = require(script.Parent.Elevador)
local H = require(script.Parent.HospitalMoveis)
local I = require(script.Parent.IndustriaPecas)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em

local S = {}

S.LARGURA = 30
S.FUNDO = 34
S.CENTRO = Vector3.new(160, 13.2, 795.5)
S.CABINE = 64 -- piso da cabine

local F = 0.4
local X, Z0, Z1, ALTO = 13, 3, 31, 12.4
local ZE, ZC = 12, 17 -- z do elevador e do meio da cabine
local TETO = S.CABINE + 12.4
local CONCRETO = A.CONCRETO:Lerp(World.branco, 0.35)

local function base(o: Kit.Obra)
	local g = o:grupo("Base")
	g:caixa("Piso", -X, X, -3, F, Z0, Z1, World.cinzaClaro:Lerp(World.quartzo, 0.5), Mat.plaza)
	local porta: Kit.Vao = { -3.5, 3.5, F, F + 8.4 }
	local frente: { Kit.Vao } = { porta, { -11, -6, 3, 9.6 }, { 6, 11, 3, 9.6 } }
	local tras: { Kit.Vao } = { { -11, 11, 3, 10 } }
	local lado: { Kit.Vao } = { { 18, 28, 3, 9.6 } }
	g:parede("x", Z0 + 0.5, -X, X, F, ALTO, 1, CONCRETO, frente, A.BRANCO)
	g:parede("x", Z1 - 0.5, -X, X, F, ALTO, 1, A.BRANCO, tras, CONCRETO)
	g:parede("z", -X + 0.5, Z0 + 1, Z1 - 1, F, ALTO, 1, CONCRETO, lado, A.BRANCO)
	g:parede("z", X - 0.5, Z0 + 1, Z1 - 1, F, ALTO, 1, A.BRANCO, lado, CONCRETO)
	for i = 2, 3 do
		M.vidraca(g, "x", Z0 + 0.5, frente[i], 5)
	end
	M.vidraca(g, "x", Z1 - 0.5, tras[1], 5)
	for _, x in { -X + 0.5, X - 0.5 } do
		M.vidraca(g, "z", x, lado[1], 5)
	end
	M.portaDeVidro(g, "x", Z0 + 0.5, porta, true)
	g:caixa("Laje", -X - 0.6, X + 0.6, ALTO, ALTO + 0.9, Z0 - 0.6, Z1 + 0.6, A.BRANCO)
	g:enfeite("Faixa", -X - 0.7, X + 0.7, ALTO - 0.5, ALTO + 0.1, Z0 - 0.7, Z1 + 0.7, A.AZUL)
	g:caixa("Marquise", -5, 5, 9.6, 10, Z0 - 4, Z0, A.METAL)
	g:letreiro("TORRE DE CONTROLE", 0, 11.2, Z0 - 0.1, 14, 1.5, A.AZUL, World.branco)
	-- recepção
	H.balcao(em(g, 8.6, F, 10, 90), 6, 1, A.AZUL)
	Moveis.cadeira(em(g, 11, F, 10, -90), World.azul)
	H.longarina(em(g, -10, F, 9, -90), 3, World.azul:Lerp(World.cinza, 0.3))
	H.vestiario(em(g, 9.4, F, 28.4), 2, A.METAL, World.cinzaClaro)
	Moveis.planta(em(g, -10.4, F, 28), 6)
	Moveis.planta(em(g, -10.6, F, 5.8), 5)
	g:luminaria(-8, ALTO, 18, 2, 2, 20, 0.28)
	g:luminaria(8, ALTO, 18, 2, 2, 20, 0.28)
	g:luminaria(0, ALTO, 25, 4, 1.4, 18, 0.24)
end

local function fuste(o: Kit.Obra)
	local g = em(o, 0, 0, ZC - 1.5):grupo("Fuste")
	local y = ALTO + 0.8
	P.casca(g, { { 9, y }, { 8, 30 }, { 7.6, 54 } }, 8, 0.8, CONCRETO)
	-- frestas de vidro e nervuras nas quatro faces
	for i = 0, 3 do
		local f = g:em(CFrame.Angles(0, i * math.pi / 2, 0))
		f:barra("Fresta", Vector3.new(0, y + 1, -8.5), Vector3.new(0, 53.5, -7.15), 2, 0.4, A.VIDRO)
		for _, s in { -1.3, 1.3 } do
			f:barra("Nervura", Vector3.new(s, y, -8.7), Vector3.new(s, 54, -7.35), 0.5, 0.8, A.BRANCO)
		end
	end
	P.casca(
		em(o, 0, 0, ZC),
		{ { 7.4, 52.6 }, { 9.6, 57 }, { 14.6, S.CABINE - 0.6 }, { 14.8, S.CABINE + 0.6 } },
		8,
		0.8,
		A.BRANCO
	)
end

local function cabine(o: Kit.Obra)
	local c = em(o, 0, 0, ZC):grupo("Cabine")
	local y = S.CABINE
	-- piso furado no poço do elevador
	local e = ZE - ZC
	local poco: Kit.Vao = { -3.8, 3.8, e - 3.5, e + 3.5 }
	c:laje("Piso", -13.2, 13.2, -5.4, 5.4, y - 0.6, y, World.cinza, { poco })
	for i, q in { { 5.4, 8.6, 11.4 }, { 8.6, 11, 8.4 }, { 11, 13.2, 5.9 } } do
		c:laje("Piso", -q[3], q[3], q[1], q[2], y - 0.6, y, World.cinza)
		c:laje("Piso", -q[3], q[3], -q[2], -q[1], y - 0.6, y, World.cinza, { poco })
		c:enfeite("Junta", -q[3], q[3], y - 0.62, y + 0.01, q[1] - 0.02 * i, q[1], A.ESCURO)
	end
	-- peitoril, vidro inclinado para fora e montantes
	P.casca(c, { { 14.4, y - 0.4 }, { 14.6, y + 2.6 } }, 8, 0.5, A.BRANCO)
	local g = c:grupo("Vidros")
	P.casca(g, { { 14.6, y + 2.6 }, { 16.4, y + 11 } }, 8, 0.2, World.azulClaro)
	for _, p in g.pai:GetDescendants() do
		if p:IsA("BasePart") then
			p.Material = Mat.glass
			p.Transparency = 0.72
			p.CastShadow = false
		end
	end
	for i = 0, 7 do
		local a = (i + 0.5) * math.pi / 4
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		c:barra(
			"Montante",
			d * 14.6 + Vector3.yAxis * (y + 2.4),
			d * 16.4 + Vector3.yAxis * (y + 11.2),
			0.35,
			0.35,
			A.ESCURO
		)
	end
	P.aro(c, 14.7, y + 2.7, 0.4, 8, A.ESCURO)
	-- telhado, varanda das antenas e a luz vermelha
	P.casca(c, { { 0.1, y + 10.9 }, { 17.6, y + 10.9 } }, 8, 0.3, A.ESCURO)
	P.casca(c, { { 17.6, y + 11 }, { 17.8, y + 12.8 }, { 12, y + 14 }, { 0.05, y + 14.4 } }, 8, 0.6, A.BRANCO)
	c:coluna("Radome", 5, 4, y + 13.6, y + 16, 4.6, A.BRANCO, false)
	A.ovo(c, "Radome", 5, y + 16.4, 4, Vector3.new(6, 6, 6), A.BRANCO)
	for i, q in { { -6, -4, 13 }, { -3, 5, 9 }, { 2, -6, 7 } } do
		c:enfeite(
			"Antena",
			q[1] - 0.12,
			q[1] + 0.12,
			y + 13.6,
			y + 14 + q[3],
			q[2] - 0.12,
			q[2] + 0.12,
			if i == 1 then World.vermelho else World.branco
		)
	end
	for _, k in { 18, 21, 24 } do
		c:enfeite("Antena", -7, -5, y + k, y + k + 0.15, -4.1, -3.9, World.branco)
	end
	local n = c:grupo("LuzDeAviso")
	A.foco(n, -6, y + 27, -4, 0.9, 0.9, 0.9, A.LUZ.vermelha, 26, 1.4)
	PatioPecas.noite(n)
	-- bancadas voltadas para a pista
	for i, a in { 180, 135, 225 } do
		local k = em(c, 0, y, 0, a)
		D.console(em(k, 0, 0, -11))
		Moveis.cadeira(em(k, 0, 0, -8.2), World.preto)
		k:ponto("torre_de_controle", 0, 3, -8.4, 0):SetAttribute("numero", i)
	end
	local r = em(c, 10.4, y, -3, 90)
	r:caixa("Bancada", -3, 3, 0, 3, -0.9, 0.9, A.BRANCO)
	r:enfeite("Radar", -2.4, 0, 3.1, 5.4, 0, 0.3, World.preto)
	r:enfeite("Radar", -2.2, -0.2, 3.3, 5.2, -0.06, 0, World.verde:Lerp(World.lima, 0.5), Mat.light)
	r:enfeite("Radio", 0.6, 2.6, 3, 4.6, -0.3, 0.6, A.ESCURO)
	Moveis.planta(em(c, -10, y, -5), 4.4)
	c:luminaria(-6, y + 10.7, 4, 1.6, 1.6, 18, 0.16)
	c:luminaria(6, y + 10.7, 4, 1.6, 1.6, 18, 0.16)
end

local function fora(o: Kit.Obra)
	local g = o:grupo("Frente")
	-- o lote começa recuado da rua: o caminho até a porta
	g:caixa("Caminho", -4, 4, -1.4, 0.06, -21, Z0 + 0.3, World.pedra:Lerp(World.quartzo, 0.4), Mat.plaza)
	for _, s in { -1, 1 } do
		local x0, x1 = P.lados(s, 4.4, 15)
		PatioPecas.gramado(g, x0, x1, -20.6, 2)
		x0, x1 = P.lados(s, 5, 6.2)
		PatioPecas.cerca(g, x0, x1, -19, 1)
		I.alambrado(g, Vector3.new(s * 15, 0.1, -12), Vector3.new(s * 15, 0.1, 6), 9)
		I.alambrado(g, Vector3.new(s * 13, 0.1, 6), Vector3.new(s * 15, 0.1, 6), 9)
		Moveis.arvore(em(g, s * 10.6, 0.35, -8, s * 50), 14, 8)
		Moveis.poste(em(g, s * 7.6, 0.35, -16), 10)
	end
end

function S.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -S.FUNDO / 2))
	base(o)
	fuste(o)
	cabine(o)
	fora(o)
	Elevador.construir(em(o, 0, 0, ZE, 180), "Torre de Controle", {
		{ nome = "Térreo", sigla = "T", y = F, teto = ALTO },
		{ nome = "Cabine", sigla = "C", y = S.CABINE, teto = TETO - 1.6 },
	}, CONCRETO)
end

S.INICIO = Vector3.new(0, 0.1, -16)
S.LIMITES = { -15, 15, -21, 32 }
function S.alvos(): { [string]: Vector3 }
	return {
		recepcao = Vector3.new(4.6, F, 6),
		elevador = Vector3.new(0, F, 18),
		fundos = Vector3.new(0, F, 27),
	}
end

function S.planta(): any
	return {
		construir = S.construir,
		altura = S.CENTRO.Y,
		alem = { { -15, 15, -38, -17 } },
	}
end

return S
