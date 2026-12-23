--!strict
-- Sala do Teatro (VOX-29): plateia que desce até o palco, balcão, seis camarotes, corredores
-- laterais, cabine de luz, boca de cena dourada, cortina, coxias e um cenário montado.
-- Coordenadas do Teatro.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local D = require(script.Parent.TeatroMedidas)
local E = require(script.Parent.EstudiosPecas)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light
local TECIDO = Enum.Material.Fabric
local TABUA = Enum.Material.WoodPlanks

local em, cx, lados, vx = P.em, P.cx, P.lados, P.vx

local Sala = {}

local PISO, ANDAR, TETO = D.PISO, D.ANDAR, D.TETO
local ZS, ZC, ZA, ZP, ZB = D.ZS, D.ZC, D.ZA, D.ZP, D.ZB
local FILAS, PASSO = D.FILAS, D.PASSO
local OURO, VINHO = D.OURO, D.VINHO
local ESCURO = E.ESCURO
local BOCA = { 19, 22 } -- meia largura e altura (a partir do chão) da boca de cena
Sala.BALCAO = 4 -- filas do balcão
Sala.CAMAROTES = { { -4, 3 }, { 3, 10 }, { 10, 17 } }

-- fila i conta do palco para o fundo
function Sala.altura(i: number): number
	return PISO * (i - 1) / FILAS
end

-- lugares de uma fila: um bloco no meio e um de cada lado, com dois corredores
local function fila(o: Kit.Obra, y: number, z: number)
	for k = -3, 3 do
		E.assento(em(o, k * 2.6, y, z, 180), World.vermelho, true)
	end
	for _, s in { -1, 1 } do
		for k = 0, 4 do
			E.assento(em(o, s * (14.8 + k * 2.6), y, z, 180), World.vermelho, true)
		end
	end
end

local function plateia(o: Kit.Obra)
	local g = o:grupo("Plateia")
	g:caixa("Fosso", -30, 30, -1.4, 0, ZC + FILAS * PASSO, ZA, World.marrom, TABUA)
	for i = 1, FILAS do
		local z1 = ZC + (FILAS - i + 1) * PASSO
		local y = Sala.altura(i)
		g:caixa("Degrau", -30, 30, -1.4, y, z1 - PASSO, z1, VINHO, TECIDO)
		for _, x in { -11, 11 } do
			g:enfeite("LuzDoDegrau", x - 1.6, x + 1.6, y - 0.12, y - 0.02, z1, z1 + 0.06, World.betula, LUZ)
		end
		fila(g, y, z1 - 1.5)
	end
	g:enfeite("Carpete", -29.5, 29.5, PISO, PISO + 0.06, ZS + 0.5, ZC, VINHO, TECIDO)
	g:ponto("plateia", 11, 3, 15, 180)
	-- escadinhas da plateia ao palco
	for _, s in { -1, 1 } do
		local a, b = lados(s, 21, 25)
		g:lance(a, b, 17.2, ZA, 0, PISO, 0, World.marrom)
	end
	M.piano(em(g, -13, 0, 18.7, 90))
	-- cabine de luz e som, embaixo do balcão
	local c = g:grupo("CabineDeLuz")
	c:parede("x", ZC - 0.6, -6, 6, PISO, PISO + 9, 0.5, World.marrom, { { -5, 5, PISO + 3.4, PISO + 7.6 } })
	for _, s in { -1, 1 } do
		local v = if s > 0 then { { ZS + 0.9, ZC - 1, PISO, PISO + 8 } } else {}
		c:parede("z", s * 6, ZS + 0.5, ZC - 0.35, PISO, PISO + 9, 0.5, World.marrom, v)
	end
	c:caixa("Teto", -6.3, 6.3, PISO + 9, PISO + 9.4, ZS + 0.5, ZC - 0.3, World.marrom)
	c:caixa("Mesa", -5, 5, PISO + 2.6, PISO + 2.9, ZC - 1.9, ZC - 0.9, World.preto)
	for i = 0, 11 do
		local cor = ({ World.vermelho, World.amarelo, World.lima })[i % 3 + 1]
		c:enfeite("Botao", -4.6 + i * 0.8, -4.2 + i * 0.8, PISO + 2.9, PISO + 3, ZC - 1.6, ZC - 1.3, cor, LUZ)
	end
	c:ponto("cabine_de_luz", 0, PISO + 3, ZC - 3.2, 180)
end

local function balcao(o: Kit.Obra)
	local g = o:grupo("Balcao")
	local topo = ANDAR
	g:caixa("Laje", -30, 30, topo - 0.9, topo, ZS + 0.5, ZC, VINHO, TECIDO)
	for i = 1, Sala.BALCAO do
		local z0 = ZC + (i - 1) * PASSO
		local y = topo - i * 0.8
		g:caixa("Degrau", -30, 30, y - 1, y, z0, z0 + PASSO, VINHO, TECIDO)
		fila(g, y, z0 + PASSO - 1.5)
	end
	local z = ZC + Sala.BALCAO * PASSO
	local y = topo - Sala.BALCAO * 0.8
	g:caixa("Parapeito", -30, 30, y - 1.6, y + 2.6, z, z + 0.6, World.quartzo)
	g:enfeite("Friso", -30, 30, y + 2.6, y + 3, z - 0.2, z + 0.8, OURO)
	g:enfeite("Friso", -30, 30, y - 1.6, y - 1.2, z + 0.6, z + 0.8, OURO)
	for i = 0, 9 do
		local x = -27 + i * 6
		g:enfeite("Ornamento", x - 1.8, x + 1.8, y - 0.4, y + 1.9, z + 0.6, z + 0.75, OURO)
		g:enfeite("Ornamento", x - 1.4, x + 1.4, y, y + 1.5, z + 0.75, z + 0.85, VINHO)
	end
	-- luz embaixo do balcão
	for _, x in { -20, 20 } do
		g:luminaria(x, y - 1, -8, 3, 1, 22, 0.24)
		g:luminaria(x, topo - 0.9, -23.6, 3, 1, 18, 0.24)
	end
end

local function lateral(o: Kit.Obra, s: number)
	local g = o:grupo(if s > 0 then "LadoNorte" else "LadoSul")
	-- parede da sala: em cima, uma porta para cada camarote
	local vaos = {}
	for _, c in Sala.CAMAROTES do
		local m = (c[1] + c[2]) / 2
		table.insert(vaos, { m - 1.8, m + 1.8, ANDAR, ANDAR + 8 })
	end
	local corredor, sala = World.quartzo, VINHO
	local a, b = if s > 0 then sala else corredor, if s > 0 then corredor else sala
	g:parede("z", s * 30.3, ZS + 0.5, ZP - 0.5, 0, TETO, 0.6, a, vaos, b)
	for _, v in vaos do
		g:portaNoVao("z", s * 30.3, v, World.marrom, OURO, false, s < 0)
	end
	for i, c in Sala.CAMAROTES do
		cx(g, s, "Camarote", 24, 30, ANDAR - 1, ANDAR, c[1], c[2], VINHO, TECIDO)
		cx(g, s, "Parapeito", 23.6, 24.2, ANDAR - 1.4, ANDAR + 2.8, c[1], c[2], World.quartzo)
		cx(g, s, "Friso", 23.4, 24.4, ANDAR + 2.8, ANDAR + 3.1, c[1], c[2], OURO)
		cx(g, s, "Ornamento", 23.45, 23.6, ANDAR - 0.4, ANDAR + 2, c[1] + 1.4, c[2] - 1.4, OURO, nil, false)
		cx(g, s, "Ornamento", 23.35, 23.45, ANDAR, ANDAR + 1.6, c[1] + 1.8, c[2] - 1.8, VINHO, nil, false)
		for _, z in { c[1] + 0.15, c[2] - 0.15 } do
			cx(g, s, "Divisoria", 24.2, 30, ANDAR, ANDAR + 9.4, z - 0.15, z + 0.15, VINHO)
			cx(g, s, "Coluna", 23.7, 24.3, ANDAR + 3.1, ANDAR + 9.4, z - 0.25, z + 0.25, OURO, nil, false)
		end
		cx(g, s, "Dossel", 23.4, 30, ANDAR + 9.4, ANDAR + 10.2, c[1], c[2], OURO)
		cx(g, s, "Cortina", 23.7, 24, ANDAR + 7.4, ANDAR + 9.4, c[1] + 0.3, c[2] - 0.3, World.vermelho, TECIDO, false)
		local m = (c[1] + c[2]) / 2
		for _, z in { m - 1.7, m + 1.7 } do
			E.assento(em(g, s * 26, ANDAR, z, s * 90 + s * 40), World.vermelho, true)
		end
		g:luminaria(s * 27.4, ANDAR + 9.4, m, 1.4, 1.4, 12, 0.3)
		g:ponto("camarote", s * 28.6, ANDAR + 3, m, s * 90):SetAttribute("numero", i + (if s > 0 then 3 else 0))
	end
	-- pilastras da sala, embaixo dos camarotes e do balcão
	for _, z in { -3.6, 6.6, 16.6 } do
		cx(g, s, "Pilastra", 29.4, 30, 0, ANDAR - 1, z - 0.6, z + 0.6, OURO, nil, false)
		cx(g, s, "Arandela", 28.8, 29.4, 9, 10.4, z - 0.4, z + 0.4, World.betula, LUZ, false)
	end
	-- corredores: embaixo leva às coxias; em cima, aos camarotes
	local x0, x1 = lados(s, 30.6, D.MX - 1)
	g:enfeite("Carpete", x0, x1, PISO, PISO + 0.06, ZS + 0.5, ZP - 0.5, VINHO, TECIDO)
	g:caixa("Laje", x0, x1, ANDAR - 0.8, ANDAR, ZS + 0.5, ZP - 0.5, D.DENTRO)
	g:enfeite("Carpete", x0, x1, ANDAR, ANDAR + 0.06, ZS + 0.5, ZP - 0.5, VINHO, TECIDO)
	for i, z in { -16, 0, 15 } do
		g:luminaria(s * 34.8, ANDAR - 0.8, z, 2, 3, 20, 0.28)
		g:luminaria(s * 34.8, ANDAR + 11, z, 2, 3, 20, 0.28)
		D.cartaz(em(g, s * (D.MX - 1), PISO, z, s * 90), i + (if s > 0 then 0 else 1), 2, 7)
	end
	g:caixa("Forro", x0, x1, ANDAR + 11, ANDAR + 11.4, ZS + 0.5, ZP - 0.5, D.DENTRO)
end

local function forro(o: Kit.Obra)
	local g = o:grupo("Forro")
	g:enfeite("Forro", -30, 30, TETO - 0.3, TETO - 0.05, ZS + 0.5, ZP - 0.5, VINHO)
	local c = em(g, 0, 0, -2)
	-- medalhão claro com anéis dourados e o lustre grande
	c:coluna("Medalhao", 0, 0, TETO - 0.45, TETO - 0.3, 40, World.arenito:Lerp(World.quartzo, 0.5), false)
	c:coluna("Medalhao", 0, 0, TETO - 0.6, TETO - 0.45, 26, World.azulClaro:Lerp(World.quartzo, 0.6), false)
	P.anel(c, 20, TETO - 0.9, 0.6, 0.8, 32, OURO)
	P.anel(c, 13, TETO - 0.9, 0.4, 0.5, 28, OURO)
	Moveis.lustre(c, TETO - 7, TETO - 0.6, 13, 50)
	for i = 0, 7 do
		local a = i * math.pi / 4
		g:luminaria(math.cos(a) * 24, TETO - 0.3, -2 + math.sin(a) * 18, 1.6, 1.6, 34, 0.24)
	end
	-- vara de luz da frente, virada para o palco
	E.trelica(em(g, 0, 0, 4, 180), -20, 20, TETO - 8, 10, World.rosa)
end

local function palco(o: Kit.Obra)
	local g = o:grupo("Palco")
	g:enfeite("Tablado", -D.MX + 1, D.MX - 1, PISO, PISO + 0.08, ZA, ZB, World.carvalho, TABUA)
	g:enfeite("Beira", -30, 30, PISO - 0.6, PISO + 0.1, ZA - 0.12, ZA, OURO)
	for i = 0, 8 do
		g:enfeite(
			"LuzDaRibalta",
			-18 + i * 4.5 - 0.8,
			-18 + i * 4.5 + 0.8,
			PISO,
			PISO + 0.5,
			ZA + 0.2,
			ZA + 0.7,
			World.betula,
			LUZ
		)
	end
	-- boca de cena
	local m, alto = BOCA[1], BOCA[2]
	local coxias = { vx(-1, 32.6, 36.6, PISO, PISO + 8.6), vx(1, 32.6, 36.6, PISO, PISO + 8.6) }
	g:parede(
		"x",
		ZP,
		-D.MX + 1,
		D.MX - 1,
		PISO,
		TETO,
		1,
		VINHO,
		{ { -m, m, PISO, alto }, coxias[1], coxias[2] },
		ESCURO
	)
	for _, v in coxias do
		g:portaNoVao("x", ZP, v, World.marrom, OURO)
	end
	local f = em(g, 0, 0, ZP - 0.5)
	for _, s in { -1, 1 } do
		cx(f, s, "Moldura", m, m + 2.4, PISO, alto + 2.4, -0.9, 0, OURO)
		cx(f, s, "Moldura", m + 0.7, m + 1.7, PISO + 1, alto, -1.1, -0.9, World.quartzo, nil, false)
	end
	f:caixa("Moldura", -m, m, alto, alto + 2.4, -0.9, 0, OURO)
	f:enfeite("Moldura", -m, m, alto + 0.7, alto + 1.7, -1.1, -0.9, World.quartzo)
	f:enfeite("Brasao", -4, 4, alto + 1, alto + 6, -1.3, -0.5, OURO)
	D.mascara(em(f, 1.8, alto + 3.6, -1.3), 1.5, true, World.quartzo)
	D.mascara(em(f, -1.8, alto + 3.6, -1.3), 1.5, false, World.quartzo)
	-- cortina aberta: pregas nos lados e a sanefa em cima
	for i = 0, 12 do
		local x = -m + (i + 0.5) * m * 2 / 13
		local desce = 3 + math.abs(i - 6) * 0.35
		g:enfeite(
			"Sanefa",
			x - 1.55,
			x + 1.55,
			alto - desce,
			alto,
			ZP + 0.6 + i % 2 * 0.25,
			ZP + 1.1 + i % 2 * 0.25,
			World.vermelho,
			TECIDO
		)
		g:enfeite(
			"Franja",
			x - 1.55,
			x + 1.55,
			alto - desce - 0.3,
			alto - desce,
			ZP + 0.6 + i % 2 * 0.25,
			ZP + 1.1 + i % 2 * 0.25,
			OURO
		)
	end
	for _, s in { -1, 1 } do
		local c = g:grupo("Cortina")
		c.pai:SetAttribute("lado", s)
		for i = 0, 5 do
			local a = m - 5.6 + i * 1.1
			cx(
				c,
				s,
				"Prega",
				a,
				a + 0.9,
				PISO + 0.1,
				alto,
				ZP + 1.5 + i % 2 * 0.4,
				ZP + 2.2 + i % 2 * 0.4,
				World.vermelho,
				TECIDO,
				false
			)
		end
		-- pernas pretas das coxias
		for _, z in { 30, 36, 42 } do
			for i = 0, 4 do
				cx(
					g,
					s,
					"Perna",
					18 + i * 1.5,
					19.3 + i * 1.5,
					PISO + 0.1,
					24,
					z + i % 2 * 0.3,
					z + 0.4 + i % 2 * 0.3,
					World.preto,
					TECIDO,
					false
				)
			end
		end
		E.refletor(em(g, s * 22, PISO, 33, s * 70))
		E.refletor(em(g, s * 22, PISO, 39, s * 70))
		g:ponto("coxia", s * 29, PISO + 3, 33, s * 90)
	end
	for _, z in { 31, 37, 43 } do
		g:enfeite("Bambolina", -26, 26, 22, 27, z, z + 0.3, World.preto, TECIDO)
		E.trelica(em(g, 0, 0, z - 2.4, 0), -20, 20, 26, 8, if z == 37 then World.azulClaro else World.rosa)
	end
	for _, x in { -10, 10 } do
		g:luminaria(x, 25, 30, 2, 1, 34, 0.5)
		g:luminaria(x, 25, 40, 2, 1, 34, 0.42)
	end
	for _, x in { -30, 30 } do
		g:luminaria(x, 24, 36, 2, 1, 28, 0.22)
	end
	g:ponto("palco_do_teatro", 0, PISO + 3, 29, 0)
	-- telão pintado: noite de lua numa vila
	local t = em(g, 0, PISO, 46.6)
	t:enfeite("Telao", -24, 24, 0, 21, 0, 0.2, World.azul:Lerp(World.preto, 0.35))
	t:enfeite("Telao", -24, 24, 0, 9, -0.05, 0, World.azul:Lerp(World.roxo, 0.4))
	t:disco("Lua", 12, 15.4, -0.1, 5, 0.1, World.betula:Lerp(World.quartzo, 0.5))
	for i = 0, 15 do
		local x, y = -22 + i * 47 % 45, 11 + i * 29 % 9
		t:enfeite("Estrela", x, x + 0.3, y, y + 0.3, -0.08, 0, World.quartzo, LUZ)
	end
	for i = 0, 8 do
		local x, h = -24 + i * 5.4, 5 + i * 5 % 4 * 1.2
		t:enfeite("Casa", x, x + 5, 0, h, -0.12, -0.05, World.preto:Lerp(World.azul, 0.35))
		t:frontao(x - 0.3, x + 5.3, h, h + 2, -0.12, -0.05, World.preto:Lerp(World.azul, 0.25))
		t:enfeite("Luz", x + 1.8, x + 3, h - 2.4, h - 1, -0.16, -0.12, World.amarelo, LUZ)
	end
	-- cenário: a torre com a sacada, a árvore e o banco
	local c = em(g, -11, PISO, 40.6)
	c:caixa("Torre", -4, 4, 0, 13, 0, 0.6, World.pedra)
	for i = 0, 17 do
		local x, y = -3.4 + i % 4 * 1.9 + i // 4 % 2 * 0.5, 0.6 + i // 4 * 2.5
		c:enfeite("Pedra", x, x + 1.3, y, y + 0.8, -0.1, 0, World.cinzaClaro)
	end
	for i = 0, 3 do
		c:caixa("Ameia", -4 + i * 2.2, -2.6 + i * 2.2, 13, 14.2, 0, 0.6, World.pedra)
	end
	c:enfeite("Janela", -1.5, 1.5, 7, 11.4, -0.15, 0, World.preto)
	c:caixa("Sacada", -2.6, 2.6, 6.2, 6.8, -2.8, 0, World.pedra)
	for i = 0, 5 do
		c:enfeite("Balaustre", -2.5 + i * 0.95, -2.2 + i * 0.95, 6.8, 8.6, -2.8, -2.5, World.quartzo)
	end
	c:caixa("Sacada", -2.6, 2.6, 8.6, 9, -2.9, -2.4, World.quartzo)
	c:enfeite("Hera", 1.8, 3.9, 0, 11, -0.3, 0, World.folha, Enum.Material.Grass)
	local a = em(g, 11.4, PISO, 40.4)
	a:caixa("Arvore", -0.7, 0.7, 0, 8, 0, 0.3, World.marrom)
	for _, p in { { 0, 10, 3.4 }, { -2.4, 8.6, 2.2 }, { 2.4, 8.8, 2.3 } } do
		a:enfeite("Copa", p[1] - p[3], p[1] + p[3], p[2] - p[3] * 0.7, p[2] + p[3] * 0.7, -0.1, 0.4, World.folha)
	end
	Moveis.bancoDePraca(em(g, 8.4, PISO, 37))
end

function Sala.construir(o: Kit.Obra)
	plateia(o)
	balcao(o)
	for _, s in { -1, 1 } do
		lateral(o, s)
	end
	forro(o)
	palco(o)
end

return Sala
