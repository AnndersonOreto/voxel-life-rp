--!strict
-- Balada da praia (VOX-27): caixa branca de ripas por fora e toda preta por dentro, sem janela:
-- só as luzes da festa iluminam. O foyer (bilheteria e chapelaria) não abre para a pista: sai-se
-- dele por um túnel de luz com uma curva, e as saídas para o terraço têm antecâmara, então a
-- luz do dia não entra. Dentro: pista de LED, cabine de DJ, bar comprido, camarote num mezanino
-- com o escritório do Promoter e jogos. Fora: terraço com piscina, cabanas e jardim que desce
-- para a areia. Só bebidas sem álcool.
--
-- Coordenadas: z = 0 na beira do lote (a rua em -Z), +z para o mar. A areia fica 1,2 abaixo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local B = require(script.Parent.PraiaPecas)
local J = require(script.Parent.MansaoJardim)
local Jogos = require(script.Parent.HotelJogos)
local Kit = require(script.Parent.Kit)
local L = require(script.Parent.LazerPecas)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Q = require(script.Parent.MansaoPecas)
local Relevo = require(script.Parent.Relevo)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light
local TABUA = Mat.boardwalk
local em = P.em

local Balada = {}

Balada.LARGURA = 170
Balada.FUNDO = 120

local PISO = 0.12
local X0, X1, Z0, Z1, ALTO = -80, 44, 8, 68, 26
local MEZ = 12 -- piso do camarote
local XM, ZW = -44, 26 -- beira do mezanino; parede dos sanitários
local PORTA = -12 -- meio da entrada
local TUNEL = { 2, 12 } -- entre o foyer e a pista
local SAIDAS: { { number } } = { { -61.4, -54.6, 1 }, { 23.6, 30.4, -1 } } -- para o terraço
local FIM = 118 -- beira do terraço
local PISCINA = { 8, 90 } -- meio
local FORMA = { { -26, -10, 10 }, { 26, -10, 10 } }
local ESCADA = { -43.5, -37.5, 30, 54 }

local BRANCO = B.BRANCO
local PRETO = L.ESCURO
local FOSCO = World.preto -- paredes e teto da festa
local MADEIRA = World.carvalho:Lerp(World.abeto, 0.45)
local CIANO, MAGENTA, ROXO = World.ciano, World.magenta, World.roxo

function Balada.planta(): any
	local cx, cz = PISCINA[1], PISCINA[2] - Balada.FUNDO / 2
	return {
		construir = Balada.construir,
		semChao = true,
		chao = Enum.Material.Sand,
		subsolo = { { cx - 29, cx + 29, J.FUNDURA - 3, -0.6, cz - 13, cz + 13 } },
		agua = { { cx - 26.7, cx + 26.7, J.FUNDURA - 1, -1.2, cz - 10.7, cz + 10.7 } },
	}
end

-- Antecâmara de uma saída: um corredor preto em S. A passagem para a pista fica do lado `s` da
-- porta, com uma divisória no meio: de nenhum ponto da pista se vê o lado de fora.
local function antecamara(o: Kit.Obra, v: Kit.Vao, s: number)
	local z = Z1 - 7.5
	local function x(t: number): number
		return if s < 0 then v[1] - t else v[2] + t
	end
	local function de(t0: number, t1: number): (number, number)
		return math.min(x(t0), x(t1)), math.max(x(t0), x(t1))
	end
	local longe, perto = 11, -(v[2] - v[1]) - 1
	local a, b = de(perto, longe)
	local p0, p1 = de(6.8, 10.6)
	o:parede("x", z, a - 0.4, b + 0.4, 0, 10.4, 0.8, FOSCO, { { p0, p1, PISO, 9 } })
	for _, t in { perto, longe } do
		o:parede("z", x(t), z + 0.4, Z1 - 0.5, 0, 10.4, 0.8, FOSCO)
	end
	o:parede("z", x(3.2), z + 0.4, Z1 - 3.2, 0, 10.4, 0.8, FOSCO)
	o:caixa("Forro", a - 0.4, b + 0.4, 10.4, 10.8, z - 0.4, Z1 - 0.5, FOSCO)
	o:enfeite("Batente", p0, p1, 9, 9.3, z - 0.6, z - 0.4, CIANO, LUZ)
end

local function casca(o: Kit.Obra)
	o:caixa("Calcada", -85, 85, -3, 0, -6.5, 1, B.PASSEIO, Mat.sidewalk)
	o:caixa("Embasamento", X0 - 2, 84, -4, 0, 1, Z1, World.pedra)
	o:enfeite("Praca", X0 - 1, X1 + 1, 0, 0.06, 1, Z0, BRANCO:Lerp(World.cinzaClaro, 0.35))
	o:enfeite("Piso", X0, X1, 0, PISO, Z0, Z1, PRETO)

	local entrada: Kit.Vao = { PORTA - 8, PORTA + 8, PISO, 10.6 }
	local porta: Kit.Vao = { PORTA - 3.6, PORTA + 3.6, PISO, 9.2 }
	o:parede("x", Z0, X0 - 0.5, X1 + 0.5, 0, ALTO, 1, BRANCO, { entrada }, FOSCO)
	M.vidraca(o, "x", Z0, entrada, 4, { porta })
	M.portaDeVidro(o, "x", Z0, porta)
	o:parede("z", X0, Z0 + 0.5, Z1 - 0.5, 0, ALTO, 1, BRANCO, {}, FOSCO)
	o:parede("z", X1, Z0 + 0.5, Z1 - 0.5, 0, ALTO, 1, FOSCO, {}, BRANCO)
	-- fundos: parede fechada; cada saída tem uma antecâmara preta
	local saidas: { Kit.Vao } = {}
	for i, q in SAIDAS do
		saidas[i] = { q[1], q[2], PISO, 9 }
	end
	o:parede("x", Z1, X0 - 0.5, X1 + 0.5, 0, ALTO, 1, FOSCO, saidas, BRANCO)
	for i, v in saidas do
		o:portaNoVao("x", Z1, v, PRETO, M.METAL)
		antecamara(o, v, SAIDAS[i][3])
		o:enfeite("Saida", v[1] + 1.6, v[2] - 1.6, 9.8, 10.2, Z1 + 0.5, Z1 + 0.7, CIANO, LUZ)
	end
	-- por fora, os fundos têm ripas de madeira e jardim vertical, para o terraço não ver um muro
	local atras = em(o, 0, 0, Z1 + 0.5, 180)
	Q.ripado(atras, 52, 76, 0.1, ALTO, 0, MADEIRA)
	Q.ripado(atras, -10, 36, 0.1, ALTO, 0, MADEIRA)
	M.jardimVertical(em(o, 13, 0, Z1 + 0.5, 180), 5, 0.6, 20)
	M.jardimVertical(em(o, -44, 0, Z1 + 0.5, 180), 12, 0.6, 20)
	M.jardimVertical(em(o, 38, 0, Z1 + 0.5, 180), 8, 0.6, 20)
	o:enfeite("Teto", X0 + 0.5, X1 - 0.5, ALTO - 0.15, ALTO, Z0 + 0.5, Z1 - 0.5, FOSCO)
	o:caixa("Laje", X0 - 1.6, X1 + 1.6, ALTO, ALTO + 1.2, Z0 - 1.6, Z1 + 1.6, BRANCO)
	for _, x in { -60, 20 } do
		o:caixa("ArCondicionado", x - 4, x + 4, ALTO + 1.2, ALTO + 4.4, 34, 40, L.ACO)
	end

	-- frente: ripado em volta da entrada, marquise, nome em relevo e fitas de luz
	Q.ripado(o, PORTA - 22, PORTA - 8.4, 0.1, ALTO, Z0 - 0.5, MADEIRA)
	Q.ripado(o, PORTA + 8.4, PORTA + 22, 0.1, ALTO, Z0 - 0.5, MADEIRA)
	o:enfeite("Painel", PORTA - 8.4, PORTA + 8.4, 10.6, ALTO, Z0 - 0.9, Z0 - 0.5, PRETO)
	o:caixa("Marquise", PORTA - 11, PORTA + 11, 10.8, 11.8, 1.6, Z0 - 0.5, BRANCO)
	for _, x in { PORTA - 6, PORTA, PORTA + 6 } do
		o:luminaria(x, 10.8, 4.6, 1.4, 1.4, 18, 0.45)
	end
	Relevo.escrever(o, "ONDA", PORTA, 14.6, Z0 - 0.9, 7, 0.8, BRANCO)
	local n = o:grupo("Fitas")
	for i, y in { 5, 10, 15, 20 } do
		local cor = if i % 2 == 0 then MAGENTA else CIANO
		for _, t in { { X0 - 0.6, PORTA - 22 }, { PORTA + 22, X1 + 0.6 } } do
			n:enfeite("Fita", t[1], t[2], y, y + 0.35, Z0 - 0.7, Z0 - 0.5, cor):SetAttribute("Lampada", true)
		end
		n:enfeite("Fita", X0 - 0.7, X0 - 0.5, y, y + 0.35, Z0 - 0.6, Z1 + 0.6, cor):SetAttribute("Lampada", true)
		n:enfeite("Fita", X1 + 0.5, X1 + 0.7, y, y + 0.35, Z0 - 0.6, Z1 + 0.6, cor):SetAttribute("Lampada", true)
	end
	PatioPecas.noite(n)
	for _, x in { -70, -56, -42, 18, 32 } do
		M.jardineira(em(o, x, 0.06, 4.4), 3.2, 9, 5)
	end
	-- fila da entrada
	for _, x in { PORTA - 5, PORTA + 5 } do
		L.corda(em(o, 0, 0.06, 0), x, -4, 5)
	end
	o:ponto("seguranca_da_balada", PORTA + 6.6, 3, 5, 0)
end

local function foyer(o: Kit.Obra)
	local a, b, z = PORTA - 14, TUNEL[1], 22
	local sai: Kit.Vao = { 9.4, 15, PISO, 9 } -- para o túnel
	o:parede("x", z, a, b, 0, MEZ, 0.8, FOSCO)
	o:parede("z", a, Z0 + 0.5, z + 0.4, 0, MEZ, 0.8, FOSCO)
	o:parede("z", b, Z0 + 0.5, ZW + 0.4, 0, MEZ, 0.8, FOSCO, { sai })
	o:caixa("Forro", a - 0.4, b + 0.4, MEZ, MEZ + 0.8, Z0 + 0.5, z + 0.4, FOSCO)
	o:enfeite("Fita", a - 0.4, b + 0.4, MEZ + 0.2, MEZ + 0.5, z + 0.4, z + 0.5, MAGENTA, LUZ)
	for _, k in { sai[1] - 0.3, sai[2] } do
		o:enfeite("Batente", b - 0.5, b + 0.5, PISO, 9.3, k, k + 0.3, MAGENTA, LUZ)
	end
	o:enfeite("Batente", b - 0.5, b + 0.5, 9, 9.3, sai[1] - 0.3, sai[2] + 0.3, MAGENTA, LUZ)
	for i, q in { { a + 3.4, 14.6, -90 }, { PORTA + 1, z - 4, 0 } } do
		local g = em(o, q[1], PISO, q[2], q[3])
		g:caixa("Balcao", -4, 4, 0, 3.4, -0.8, 0.8, PRETO)
		g:enfeite("Luz", -4, 4, 0.3, 0.6, -0.9, -0.8, MAGENTA, LUZ)
		g:caixa("Tampo", -4.2, 4.2, 3.4, 3.7, -1.1, 1, World.cinza)
		if i == 1 then
			g:enfeite("Tela", -2.4, -0.8, 4, 5.2, -0.1, 0.1, CIANO, LUZ)
			g:enfeite("Pulseiras", 0.8, 2.6, 3.7, 4.1, -0.5, 0.4, World.lima)
			g:ponto("bilheteria_da_balada", 0, 3, -3.2, 180)
		else
			-- chapelaria: arara com casacos atrás do balcão
			g:enfeite("Arara", -4, 4, 6.8, 7, 2.2, 2.4, World.cinzaClaro)
			for k = 0, 7 do
				local x = -3.5 + k
				g:enfeite("Casaco", x - 0.35, x + 0.35, 3.4, 6.7, 1.8, 2.8, B.VIVAS[k % #B.VIVAS + 1]:Lerp(PRETO, 0.35))
			end
			g:ponto("chapelaria", 0, 3, -3.2, 180)
		end
	end
	for _, x in { PORTA - 6, PORTA + 6 } do
		L.luzDeCor(o, x, MEZ - 0.1, 15, ROXO, 18, 0.7)
	end
end

-- Túnel de luz: do lado do foyer para a pista, com uma curva (de fora não se vê a festa).
local function tunel(o: Kit.Obra)
	local a, b = TUNEL[1], TUNEL[2]
	local sai: Kit.Vao = { a + 0.8, a + 7.2, PISO, 9.4 }
	o:parede("z", b, Z0 + 0.5, ZW + 0.4, 0, MEZ, 0.8, FOSCO)
	o:parede("x", ZW, a + 0.4, b - 0.4, 0, MEZ, 0.8, FOSCO, { sai })
	o:caixa("Forro", a + 0.4, b + 0.4, MEZ, MEZ + 0.8, Z0 + 0.5, ZW + 0.4, FOSCO)
	for i, z in { 10, 13.4, 16.8, 20.2, 23.6 } do
		local cor = ({ MAGENTA, ROXO, CIANO })[i % 3 + 1]
		o:enfeite("Arco", b - 0.7, b - 0.4, PISO, MEZ - 0.6, z, z + 0.4, cor, LUZ)
		if z > 16 then
			o:enfeite("Arco", a + 0.4, a + 0.7, PISO, MEZ - 0.6, z, z + 0.4, cor, LUZ)
		end
		o:enfeite("Arco", a + 0.4, b - 0.4, MEZ - 0.6, MEZ - 0.3, z, z + 0.4, cor, LUZ)
	end
	L.luzDeCor(o, (a + b) / 2, MEZ, 12, MAGENTA, 16, 0.6)
	L.luzDeCor(o, (a + b) / 2, MEZ, 21, CIANO, 16, 0.6)
	for _, x in { sai[1] - 0.3, sai[2] } do
		o:enfeite("Batente", x, x + 0.3, PISO, 9.7, ZW - 0.5, ZW + 0.5, CIANO, LUZ)
	end
	o:enfeite("Batente", sai[1] - 0.3, sai[2] + 0.3, 9.4, 9.7, ZW - 0.5, ZW + 0.5, CIANO, LUZ)
end

local function pista(o: Kit.Obra)
	local g = o:grupo("Pista")
	local cores = { MAGENTA, CIANO, ROXO, World.azul }
	g:caixa("BaseDaPista", -32.4, 8.4, 0, PISO + 0.1, 27.6, 54.4, World.preto)
	for i = 0, 7 do
		for k = 0, 4 do
			local x, z = -32 + i * 5, 28 + k * 5.2
			local acesa = (i + k) % 2 == 0
			local cor = cores[(i + k * 3) % 4 + 1]
			g:enfeite(
				"PisoDeLed",
				x + 0.15,
				x + 4.85,
				PISO + 0.1,
				PISO + 0.16,
				z + 0.15,
				z + 5.05,
				if acesa then cor:Lerp(World.preto, 0.25) else FOSCO,
				if acesa then LUZ else nil
			)
		end
	end
	for _, q in { { -22, 41 }, { -12, 34 }, { -2, 41 }, { -12, 48 } } do
		o:ponto("pista_de_danca", q[1], 3, q[2], 180)
	end

	-- cabine: palco baixo na frente de uma parede preta com molduras de luz
	local c = em(o, PORTA, PISO, 61)
	c:caixa("PalcoDoDj", -13, 13, 0, 2, -4.6, 5.4, PRETO)
	c:enfeite("Luz", -13, 13, 1.5, 1.8, -4.7, -4.6, CIANO, LUZ)
	c:caixa("Degrau", 13, 15, 0, 1, -2, 3, PRETO)
	c:caixa("Degrau", -15, -13, 0, 1, -2, 3, PRETO)
	L.mesaDeDj(em(c, 0, 2, -1.6), 10, MAGENTA)
	c:ponto("cabine_de_dj", 0, 5, 1.8, 0)
	for _, s in { -1, 1 } do
		L.som(em(c, s * 18, 0, -2, s * -10), 4, 12, 3)
		-- colunas de LED dos dois lados da cabine
		local a, b = P.lados(s, 9, 11.4)
		c:caixa("ColunaDeLed", a, b, 2, 17, 3, 4.6, PRETO)
		for k = 0, 5 do
			c:enfeite("Led", a + 0.2, b - 0.2, 2.6 + k * 2.4, 4.6 + k * 2.4, 2.9, 3, cores[(k + s) % 4 + 1], LUZ)
		end
	end

	for i = 0, 4 do
		local m, y0, y1 = 20 - i * 3.6, 3 + i * 1.7, 23 - i * 1.7
		local f = em(o, PORTA, 0, Z1 - 0.5)
		local cor = cores[i % 4 + 1]
		f:enfeite("Moldura", -m, m, y1 - 0.4, y1, -0.3, 0, cor, LUZ)
		f:enfeite("Moldura", -m, m, y0, y0 + 0.4, -0.3, 0, cor, LUZ)
		f:enfeite("Moldura", -m, -m + 0.4, y0 + 0.4, y1 - 0.4, -0.3, 0, cor, LUZ)
		f:enfeite("Moldura", m - 0.4, m, y0 + 0.4, y1 - 0.4, -0.3, 0, cor, LUZ)
	end

	-- no alto: treliça com refletores, anéis de luz e o globo
	local t = em(o, PORTA, 0, 41)
	local y, a, b = 21, 20, 13
	local cantos = { Vector3.new(-a, y, -b), Vector3.new(a, y, -b), Vector3.new(a, y, b), Vector3.new(-a, y, b) }
	for i, p in cantos do
		L.trelica(t, p, cantos[i % 4 + 1], 1.4, World.cinza)
		t:enfeite("Tirante", p.X - 0.1, p.X + 0.1, y, ALTO, p.Z - 0.1, p.Z + 0.1, World.cinza)
	end
	for i = 0, 4 do
		local x = -16 + i * 8
		L.refletor(em(t, x, y - 1, -b, 180), cores[i % 4 + 1])
		L.refletor(em(t, x, y - 1, b), cores[(i + 2) % 4 + 1])
	end
	P.anel(t, 11, 19.6, 0.5, 0.8, 24, MAGENTA, LUZ)
	P.anel(t, 7.6, 18.4, 0.5, 0.8, 20, CIANO, LUZ)
	for i = 0, 3 do
		local d = i * math.pi / 2 + 0.6
		t:barra(
			"Tirante",
			Vector3.new(math.cos(d) * 11, 19.8, math.sin(d) * 11),
			Vector3.new(math.cos(d) * 11, ALTO, math.sin(d) * 11),
			0.1,
			0.1,
			World.cinza
		)
		t:barra(
			"Tirante",
			Vector3.new(math.cos(d) * 7.6, 18.6, math.sin(d) * 7.6),
			Vector3.new(math.cos(d) * 7.6, ALTO, math.sin(d) * 7.6),
			0.1,
			0.1,
			World.cinza
		)
	end
	local globo =
		Pecas.nova(t.pai, "Globo", Vector3.one * 4.4, t.cf * CFrame.new(0, 17, 0), World.quartzo, Mat.glass, false)
	globo.Shape = Enum.PartType.Ball
	globo.Reflectance = 0.45
	t:enfeite("Fio", -0.08, 0.08, 19, ALTO, -0.08, 0.08, World.cinza)
	for i, q in { { -14, -8 }, { 14, -8 }, { -14, 8 }, { 14, 8 } } do
		L.luzDeCor(t, q[1], y - 1.2, q[2], cores[i], 30, 1.1)
	end
end

local function salao(o: Kit.Obra)
	-- bar comprido na parede leste
	local b = em(o, 35.6, PISO, 45, 90)
	M.balcaoDeBar(b, 28, 8, PRETO, World.cinza)
	b:enfeite("Luz", -14, 14, 0.3, 0.6, -1.3, -1.2, CIANO, LUZ)
	b:ponto("bar", -7, 3, -4.6, 180)
	b:ponto("bar", 7, 3, -4.6, 180)
	b:ponto("barman", 0, 3, 3, 0)
	M.garrafas(em(o, X1 - 0.9, PISO, 45, 90), 26, 11)
	o:enfeite("PainelDoBar", X1 - 0.7, X1 - 0.5, 12, 20, 31, 59, ROXO:Lerp(World.preto, 0.4))
	for i = 0, 2 do
		o:enfeite("Luz", X1 - 0.8, X1 - 0.7, 13 + i * 2.6, 13.4 + i * 2.6, 31, 59, MAGENTA, LUZ)
	end
	for _, z in { 36, 54 } do
		L.luzDeCor(o, 32, 12, z, CIANO, 20, 0.6)
		o:enfeite("Fio", 31.95, 32.05, 12, ALTO, z - 0.05, z + 0.05, World.cinza)
	end

	-- sofás entre o foyer e os sanitários, e nichos embaixo do camarote
	for _, x in { -46, -34 } do
		Moveis.sofa(em(o, x, PISO, 10.6, 180), 10, ROXO)
		Moveis.mesaDeCentro(em(o, x, PISO, 15), 4, 2.4)
	end
	for i, z in { 35, 46.4, 57.8 } do
		local g = em(o, X0 + 0.5, PISO, z, -90)
		Moveis.sofa(em(g, 0, 0, -2.2), 9, if i == 2 then CIANO:Lerp(PRETO, 0.35) else MAGENTA:Lerp(PRETO, 0.35))
		Moveis.mesaDeCentro(em(g, 0, 0, -6.6), 4.4, 2.4)
		for _, x in { -5.4, 5.4 } do
			g:caixa("Divisoria", x - 0.3, x + 0.3, 0, 6, -6, 0, PRETO)
			g:enfeite("Luz", x - 0.32, x + 0.32, 5.9, 6.1, -6.02, 0, MAGENTA, LUZ)
		end
		L.luzDeCor(o, -70, MEZ - 0.9, z, if i == 2 then CIANO else MAGENTA, 15, 0.6)
	end
	-- mesas altas em volta da pista
	for _, q in { { 18, 32 }, { 22, 40 }, { 16, 50 }, { -50, 34 }, { -50, 50 }, { 22, 21 }, { 32, 22 } } do
		o:coluna("MesaAlta", q[1], q[2], PISO, 3.6, 0.6, World.cinzaClaro)
		o:coluna("MesaAlta", q[1], q[2], 3.6, 3.9, 3.6, World.cinza)
		o:coluna("Copo", q[1] + 0.6, q[2], 3.9, 4.8, 0.5, World.laranja, false)
	end

	-- jogos e sofás, a leste do túnel
	Jogos.danca(em(o, 18, PISO, 11.4, 180))
	Moveis.sofa(em(o, 31, PISO, 10.6, 180), 10, ROXO)
	Moveis.mesaDeCentro(em(o, 31, PISO, 15), 4, 2.4)
	for i = 0, 2 do
		local nomes = { "NAVE", "CORRIDA", "LUTA" }
		Jogos.fliperama(
			em(o, X1 - 2.2, PISO, 11.6 + i * 4.6, 90),
			({ CIANO, World.laranja, MAGENTA })[i + 1],
			nomes[i + 1]
		)
	end
	L.luzDeCor(o, 18, 14, 16, MAGENTA, 18, 0.6)
	L.luzDeCor(o, 31, 14, 16, ROXO, 18, 0.6)
end

local function altos(o: Kit.Obra)
	local e = ESCADA
	-- sanitários embaixo, escritório do Promoter em cima
	local wc: { Kit.Vao } = { { -75, -71.4, PISO, 8.6 }, { -60.6, -57, PISO, 8.6 } }
	local sala: Kit.Vao = { -62, -58, MEZ, MEZ + 8.6 }
	o:parede("x", ZW, X0 + 0.5, -52, 0, MEZ - 0.8, 0.8, FOSCO, wc)
	o:parede("x", ZW, X0 + 0.5, -52, MEZ, ALTO, 0.8, FOSCO, { sala })
	local janela: Kit.Vao = { 11, 24, MEZ + 2.6, MEZ + 9 }
	o:parede("z", -52, Z0 + 0.5, ZW + 0.4, 0, ALTO, 0.8, FOSCO, { janela })
	M.vidraca(o, "z", -52, janela, 4.4)
	o:parede("z", -66, Z0 + 0.5, ZW - 0.4, 0, MEZ - 0.8, 0.8, FOSCO)
	o:caixa("Mezanino", X0 + 0.5, -52, MEZ - 0.8, MEZ, Z0 + 0.5, ZW, PRETO)
	o:caixa("Mezanino", X0 + 0.5, XM, MEZ - 0.8, MEZ, ZW, Z1 - 0.5, PRETO)
	o:caixa("Mezanino", XM, e[2], MEZ - 0.8, MEZ, e[4] - 0.3, e[4] + 6, PRETO)
	for i, v in wc do
		M.porta(o, "x", ZW, v)
		P.placa(o, if i == 1 then "M" else "H", (v[1] + v[2]) / 2, 9.8, ZW + 0.45, 180, 2)
	end
	M.porta(o, "x", ZW, sala)
	local g = em(o, 0, PISO, 0)
	-- os sanitários abrem para +z: a mobília vem girada
	L.sanitario(em(g, -73, 0, ZW, 180), -6.6, 6.6, 0.4, 17.1, MAGENTA:Lerp(PRETO, 0.3), 1)
	L.sanitario(em(g, -59, 0, ZW, 180), -6.6, 6.6, 0.4, 17.1, CIANO:Lerp(PRETO, 0.3), -1)
	for _, x in { -73, -59 } do
		o:luminaria(x, MEZ - 0.9, 17, 3, 2, 18, 0.4, true)
	end

	-- escada, guarda-corpos e pilares
	o:lance(e[1], e[2], e[3], e[4], PISO, MEZ, nil, PRETO)
	for _, x in { e[1] + 0.1, e[2] - 0.1 } do
		B.viga(o, "Corrimao", Vector3.new(x, 3.2, e[3]), Vector3.new(x, MEZ + 3.1, e[4]), 0.3, 0.3, CIANO)
	end
	o:guarda("z", XM, ZW, e[4] - 0.2, MEZ, CIANO)
	o:guarda("z", XM, e[4] + 6, Z1 - 0.6, MEZ, CIANO)
	o:guarda("z", e[2] - 0.1, e[4], e[4] + 6, MEZ, CIANO)
	o:guarda("x", e[4] + 5.9, XM, e[2], MEZ, CIANO)
	o:guarda("x", ZW + 0.1, -52, XM, MEZ, CIANO)
	o:enfeite("Fita", XM, XM + 0.12, MEZ - 0.6, MEZ - 0.2, ZW, Z1 - 0.6, MAGENTA, LUZ)
	for _, z in { ZW + 1, 62 } do
		o:coluna("Pilar", XM - 1, z, 0, MEZ - 0.8, 1.2, PRETO)
	end

	-- camarote: sofás virados para a pista, bar próprio
	for i, z in { 32, 42, 52 } do
		local s = em(o, -72, MEZ, z, -90)
		Moveis.sofa(em(s, 0, 0, 1), 8, World.latao:Lerp(PRETO, 0.35))
		Moveis.mesaDeCentro(em(s, 0, 0, -3.4), 4, 2.2)
		if i < 3 then
			M.poltrona(em(s, 4.8, 0, -8.6, 180), World.latao:Lerp(PRETO, 0.35))
		end
		o:luminaria(-64, ALTO, z, 1.4, 1.4, 22, 0.4)
	end
	M.balcaoDeBar(em(o, -56, MEZ, 63.4, 180), 12, 4, PRETO, World.cinza)
	L.corda(em(o, 0, MEZ, 0), -47, 57.6, 60.4)
	o:ponto("camarote", -60, MEZ + 3, 42, -90)

	-- escritório
	local d = em(o, -66, MEZ, 15)
	Moveis.escrivaninha(em(d, 0, 0, 0, 180), 8, MADEIRA)
	Moveis.cadeira(em(d, 0, 0, -3.2, 180), PRETO)
	Moveis.estante(em(o, -76, MEZ, Z0 + 1.4, 180), 6, 8, MADEIRA)
	Moveis.sofa(em(o, X0 + 2.2, MEZ, 20, -90), 7, ROXO)
	Moveis.planta(em(o, -54, MEZ, 10.4), 6)
	d:ponto("escritorio_do_promoter", 0, 3, 3.6, 0)
	o:luminaria(-66, ALTO - 4, 17, 3, 2, 22, 0.4)
	o:caixa("Forro", X0 + 0.5, -52.4, ALTO - 4, ALTO - 3.6, Z0 + 0.5, ZW - 0.4, FOSCO)
end

local function terraco(o: Kit.Obra)
	local px, pz = PISCINA[1], PISCINA[2]
	J.piscina(
		em(o, px, 0, pz),
		FORMA :: any,
		{ X0 - 2 - px, 46 - px, Z1 - pz, FIM - pz },
		"travertino",
		CIANO:Lerp(BRANCO, 0.35),
		BRANCO
	)
	o:ponto("piscina", px, 3, pz - 13, 180)
	-- saia do terraço e degrau para a areia
	for _, q in { { X0 - 2, 84, FIM - 0.6, FIM }, { X0 - 2, X0 - 1.4, Z1, FIM - 0.6 } } do
		o:caixa("Saia", q[1], q[2], -5, -0.02, q[3], q[4], World.pedra)
	end
	o:caixa("Degrau", -40, 40, -4, -0.6, FIM, FIM + 2.4, BRANCO)
	o:guarda("x", FIM - 0.4, X0 - 2, -40, 0.06, BRANCO)
	o:guarda("x", FIM - 0.4, 40, 84, 0.06, BRANCO)
	o:guarda("z", X0 - 1.6, Z1 + 1.8, FIM - 0.4, 0.06, BRANCO)

	-- cabanas brancas com cortina
	for i, z in { 78, 93, 108 } do
		local g = em(o, -68, 0.06, z, -90)
		for _, x in { -5.4, 5.4 } do
			for _, k in { -5, 5 } do
				g:caixa("Pilar", x - 0.3, x + 0.3, 0, 9.4, k - 0.3, k + 0.3, BRANCO)
			end
			g:enfeite("Cortina", x - 0.12, x + 0.12, 0.3, 9, 0.6, 4.6, BRANCO:Lerp(World.arenito, 0.2))
		end
		g:caixa("Cobertura", -6.2, 6.2, 9.4, 9.9, -5.8, 5.8, BRANCO)
		Moveis.sofa(em(g, 0, 0, 3), 9, if i == 2 then CIANO else World.quartzo:Lerp(World.arenito, 0.4))
		Moveis.mesaDeCentro(em(g, 0, 0, -1.6), 4, 2.2)
		B.lampiao(em(o, X0, 0, z + 7.5, -90), 9)
	end
	B.quiosque(em(o, -36, 0, 98, -90), MAGENTA, "bar")
	for i = 0, 6 do
		M.espreguicadeira(em(o, -12 + i * 7.6, 0.06, 109, 180), B.VIVAS[i + 1])
		if i % 2 == 0 then
			B.guardaSol(em(o, -8.4 + i * 7.6, 0.06, 109, i * 15), BRANCO, if i % 4 == 0 then CIANO else MAGENTA)
		end
	end
	-- a copa tem 8,5 studs para cada lado: longe da parede, para não atravessar
	for _, q in { { -47, 78.5 }, { -28, 78.5 }, { 41, 78.5 }, { 41, 105 } } do
		o:caixa("Canteiro", q[1] - 2, q[1] + 2, 0, 1.2, q[2] - 2, q[2] + 2, BRANCO)
		B.coqueiro(em(o, q[1], 1, q[2]), 17 + q[2] % 5, if q[1] < 0 then 2.4 else -2.4)
	end
end

-- Jardim do leste: fechado para a rua, com fogueira, redes e sofás embaixo dos varais.
local function jardim(o: Kit.Obra)
	o:caixa("Embasamento", 46, 84, -4, -1, Z1, FIM - 0.6, World.pedra)
	o:caixa("Deque", 46, 84, -1, 0.08, 2.4, FIM, B.DEQUE, TABUA)
	o:caixa("Muro", 45, 84.6, 0, 8.4, 1.4, 2.4, BRANCO)
	o:caixa("Muro", 84, 84.6, -4, 8.4, 2.4, Z1, BRANCO)
	M.jardimVertical(em(o, 65, 0, 1.4), 34, 1, 7.8)
	M.jardimVertical(em(o, 65, 0, 2.4, 180), 34, 1, 7.8)
	o:guarda("z", 84.2, Z1 + 0.4, FIM - 0.4, 0.06, BRANCO)
	B.fogueira(em(o, 66, 0.1, 98))
	for i, z in { 14, 28 } do
		local g = em(o, 73, 0.08, z, 90)
		Moveis.sofa(em(g, 0, 0, 3), 9, if i == 1 then CIANO else MAGENTA)
		Moveis.mesaDeCentro(em(g, 0, 0, -1.4), 4.4, 2.4)
		M.poltrona(em(g, -3, 0, -6, 180), World.quartzo)
		M.poltrona(em(g, 3, 0, -6, 180), World.quartzo)
	end
	for i, z in { 44, 53, 62 } do
		B.rede(em(o, 70, 0.08, z), B.VIVAS[i * 2])
	end
	for _, q in { { 54.5, 8, 1 }, { 80, 7, -2 }, { 54.5, 38, 1.4 }, { 79, 76, -3 }, { 54.5, 80, 2 }, { 79, 114, -2 } } do
		o:caixa("Canteiro", q[1] - 2, q[1] + 2, 0, 1.2, q[2] - 2, q[2] + 2, B.VIGA)
		B.coqueiro(em(o, q[1], 1, q[2]), 18 + q[2] % 4, q[3])
	end
	for i = 0, 3 do
		local z = 10 + i * 15
		B.varal(o, Vector3.new(X1 + 0.6, 12, z), Vector3.new(83.8, 8.2, z + 8), 1.6)
	end
	for _, z in { 70, 86, 112 } do
		B.tocha(em(o, 82, 0, z))
	end
end

function Balada.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -Balada.FUNDO / 2))
	casca(o:grupo("Casca"))
	foyer(o:grupo("Foyer"))
	tunel(o:grupo("Tunel"))
	pista(o:grupo("Festa"))
	salao(o:grupo("Salao"))
	altos(o:grupo("Altos"))
	terraco(o:grupo("Terraco"))
	jardim(o:grupo("Jardim"))
end

function Balada.alvos(): { [string]: Vector3 }
	return {
		foyer = Vector3.new(PORTA, PISO, 13),
		tunel = Vector3.new(7, PISO, 18),
		pista = Vector3.new(-12, PISO, 40),
		cabine = Vector3.new(PORTA, PISO + 2, 63.4),
		bar = Vector3.new(28, PISO, 45),
		atras_do_bar = Vector3.new(39.6, PISO, 45),
		jogos = Vector3.new(34, PISO, 24.4),
		camarote = Vector3.new(-58, MEZ, 42),
		escritorio = Vector3.new(-60, MEZ, 21),
		sanitario_1 = Vector3.new(-73.2, PISO, 20),
		sanitario_2 = Vector3.new(-58.8, PISO, 20),
		terraco = Vector3.new(-50, 0.06, 90),
		jardim = Vector3.new(58, 0.08, 40),
		saida_para_a_areia = Vector3.new(0, 0.06, 115),
	}
end

return Balada
