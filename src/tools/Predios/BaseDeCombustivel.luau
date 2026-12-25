--!strict
-- Base de combustível (VOX-32), no fim da Rua dos Tanques, na beira do mar: tanques grandes
-- numa bacia de contenção, tubulação, casa de bombas e a cobertura onde o caminhão-tanque
-- enche. Os caminhões entram por um portão, passam por baixo dos braços de carga, dão a volta
-- pelos fundos e saem pelo outro. As cores são as do posto.
--
-- Coordenadas: z = 0 na beira do lote (a rua em -Z), +z para os fundos; +x é o lado do mar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DelegaciaMoveis = require(script.Parent.DelegaciaMoveis)
local I = require(script.Parent.IndustriaPecas)
local Kit = require(script.Parent.Kit)
local MataPecas = require(script.Parent.MataPecas)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local PostoLoja = require(script.Parent.PostoLoja)
local Q = require(script.Parent.EmpresaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local T = require(script.Parent.CaminhoesPecas)

local World = Style.World
local Mat = Style.Material
local em = P.em

local B = {}

B.LARGURA, B.FUNDO = 150, 92
B.CALCADA = 7.2
B.RECUO = 18 -- do lote até a calçada: gramado com árvores, cortado pelas duas entradas
B.PISTAS = { -31, -13 } -- x do meio de cada pista de carga
B.PORTOES = { { -38, -10 }, { 5, 21 } } -- entrada e saída (x)
B.TANQUES = { { 37, 41, 22, 24 }, { 62, 41, 22, 24 }, { 43, 71, 28, 28 } } -- x, z, diâmetro, altura
B.ESFERA = { 65, 74, 15, 13 } -- x, z, diâmetro, altura do centro
B.PLATAFORMA = 10.6

local VERMELHO = PostoLoja.VERMELHO
local BRANCO = World.quartzo
local CANO = World.cinzaClaro
local PISO = 0.3
local COB = { -42, -2, 22, 60, 17.5 } -- cobertura: x0, x1, z0, z1, altura
local BACIA = { 23, 74, 27, 90 }

---------------------------------------------------------------------------------------------
-- Tanques

-- Tanque de teto cônico, com a escada em caracol, corrimão e a faixa da marca.
local function tanque(o: Kit.Obra, d: number, alto: number, numero: number)
	local r = d / 2
	o:coluna("Base", 0, 0, -1, 0.8, d + 2, I.CONCRETO)
	o:coluna("Tanque", 0, 0, 0.8, alto, d, BRANCO)
	for i = 1, 3 do
		o:coluna("Emenda", 0, 0, alto * i / 4, alto * i / 4 + 0.2, d + 0.2, World.cinzaClaro, false)
	end
	o:coluna("Faixa", 0, 0, alto - 5.6, alto - 2.8, d + 0.3, VERMELHO, false)
	P.casca(o, { { r + 0.4, alto }, { r * 0.5, alto + 1.5 }, { 0, alto + 2.6 } }, 20, 0.3, World.cinzaClaro)
	o:coluna("Respiro", 0, 0, alto + 2, alto + 4, 1.2, I.ACO, false)
	P.aro(o, r - 0.2, alto + 3, 0.2, 20, VERMELHO)
	P.aro(o, r - 0.2, alto + 1.7, 0.2, 20, VERMELHO)
	for i = 1, 20 do
		local a = i * math.pi / 10
		local x, z = math.cos(a) * (r - 0.2), math.sin(a) * (r - 0.2)
		o:enfeite("Balaustre", x - 0.1, x + 0.1, alto, alto + 3, z - 0.1, z + 0.1, VERMELHO)
	end
	-- caracol: três quartos de volta
	local n = math.floor(alto / 1.1)
	for i = 0, n do
		local a = -math.pi / 2 + i / n * math.pi * 1.5
		local f = o:em(CFrame.Angles(0, a, 0))
		local y = 0.8 + (alto - 0.8) * i / n
		f:enfeite("Degrau", r - 0.1, r + 2.6, y - 0.2, y, -0.8, 0.8, I.ACO, Enum.Material.DiamondPlate)
		if i % 2 == 0 then
			f:enfeite("Balaustre", r + 2.45, r + 2.6, y, y + 3.2, -0.08, 0.08, VERMELHO)
		end
	end
	for i = 0, n - 1 do
		local function p(k: number): Vector3
			local a = -math.pi / 2 + k / n * math.pi * 1.5
			return Vector3.new(math.cos(a) * (r + 2.5), 4 + (alto - 0.8) * k / n, -math.sin(a) * (r + 2.5))
		end
		o:barra("Corrimao", p(i), p(i + 1), 0.2, 0.2, VERMELHO)
	end
	-- número grande para a rua
	o:letreiro(tostring(numero), 0, alto * 0.52, -r - 0.2, 5, 5, BRANCO, VERMELHO)
end

local function esfera(o: Kit.Obra, d: number, y: number)
	local b = Instance.new("Part")
	b.Name = "Esfera"
	b.Shape = Enum.PartType.Ball
	b.Anchored = true
	b.Size = Vector3.new(d, d, d)
	b.CFrame = o.cf * CFrame.new(0, y, 0)
	b.Color = BRANCO
	b.Material = Mat.built
	b.Parent = o.pai
	o:coluna("Cinta", 0, 0, y - 0.8, y + 0.8, d + 0.2, VERMELHO, false)
	for i = 0, 5 do
		local a = i * math.pi / 3
		local x, z = math.cos(a) * d * 0.47, math.sin(a) * d * 0.47
		o:coluna("Pe", x, z, 0, y, 1.1, I.ACO)
		local c = a + math.pi / 3
		o:barra(
			"Trava",
			Vector3.new(x, 1, z),
			Vector3.new(math.cos(c) * d * 0.47, y - 3, math.sin(c) * d * 0.47),
			0.25,
			0.25,
			I.ACO
		)
	end
	o:coluna("Topo", 0, 0, y + d / 2 - 0.3, y + d / 2 + 1.4, 2.2, I.ACO, false)
end

local function bacia(o: Kit.Obra)
	local g = o:grupo("Tanques")
	local x0, x1, z0, z1 = BACIA[1], BACIA[2], BACIA[3], BACIA[4]
	g:caixa("Fundo", x0, x1, -4, 0.02, z0, z1, World.pedra:Lerp(World.arenito, 0.2), Enum.Material.Pebble)
	for _, r in { { x0, x1, z0, z0 + 1 }, { x0, x1, z1 - 1, z1 }, { x0, x0 + 1, z0, z1 }, { x1 - 1, x1, z0, z1 } } do
		g:caixa("Mureta", r[1], r[2], -4, 3.2, r[3], r[4], I.CONCRETO)
		g:enfeite("Pingadeira", r[1] - 0.2, r[2] + 0.2, 3.2, 3.5, r[3] - 0.2, r[4] + 0.2, World.amarelo)
	end
	for i, t in B.TANQUES do
		tanque(em(g, t[1], 0, t[2]), t[3], t[4], i)
	end
	esfera(em(g, B.ESFERA[1], 0, B.ESFERA[2]), B.ESFERA[3], B.ESFERA[4])
	-- canos no chão, ligando os tanques
	for _, c in
		{
			{ "x", 1.5, 49.5, 26, 1.6, 53.6 },
			{ "x", 1.1, 40, 26, 1.4, 55.4 },
			{ "z", 1.5, 25.6, 24, 1.6, 42 },
			{ "z", 1.1, 27, 24, 1.4, 42 },
		} :: { { any } }
	do
		local eixo, d = c[1], c[2]
		if eixo == "x" then
			Q.deitado(g, "Cano", "x", d, c[4], c[3], c[5], c[6], if d > 1.2 then VERMELHO else CANO, true)
		else
			Q.deitado(g, "Cano", "z", d, c[4], c[3], c[5], c[6], if d > 1.2 then VERMELHO else CANO, true)
		end
	end
	for _, q in { { 37, 53.6 }, { 62, 53.6 }, { 25.6, 34 } } do
		g:disco("Registro", q[1], 3.2, q[2], 1.8, 0.25, World.amarelo)
		g:enfeite("Haste", q[1] - 0.12, q[1] + 0.12, 1.6, 3.2, q[2] - 0.12, q[2] + 0.12, I.ACO)
	end
end

-- Ponte de canos dos tanques até a cobertura, por cima da pista de saída.
local function tubulacao(o: Kit.Obra)
	local g = o:grupo("Tubulacao")
	local y, z = 18.6, 42
	for _, x in { 25.5, 2 } do
		for _, s in { -2.6, 2.6 } do
			g:caixa("Pilar", x - 0.4, x + 0.4, 0, y + 3, z + s - 0.4, z + s + 0.4, I.ACO)
		end
		g:caixa("Travessa", x - 0.4, x + 0.4, y - 1, y - 0.4, z - 3, z + 3, I.ACO)
		g:caixa("Travessa", x - 0.4, x + 0.4, y + 2.6, y + 3.2, z - 3, z + 3, I.ACO)
	end
	for _, s in { -2.6, 2.6 } do
		g:enfeite("Longarina", 2, 25.5, y - 1, y - 0.4, z + s - 0.25, z + s + 0.25, I.ACO)
		g:enfeite("Longarina", 2, 25.5, y + 2.6, y + 3.1, z + s - 0.25, z + s + 0.25, I.ACO)
		for i = 0, 3 do
			local a = 2 + i * 5.87
			local de, ate = if i % 2 == 0 then y - 0.7 else y + 2.8, if i % 2 == 0 then y + 2.8 else y - 0.7
			g:barra("Trava", Vector3.new(a, de, z + s), Vector3.new(a + 5.87, ate, z + s), 0.3, 0.3, I.ACO)
		end
	end
	for i, c in { VERMELHO, CANO, World.amarelo } do
		local zc = z - 1.7 + (i - 1) * 1.7
		Q.deitado(g, "Cano", "x", 1.1, 49, 1.5, y + 0.2, zc, c)
		g:coluna("Cano", 26, zc, 1.4, y + 0.7, 1.1, c, false)
	end
	g:letreiro("4,2 m", 13, y - 0.1, z - 3, 5, 1.6, World.amarelo, World.preto)
end

---------------------------------------------------------------------------------------------
-- Carregamento

local function carregamento(o: Kit.Obra)
	local g = o:grupo("Carregamento")
	local x0, x1, z0, z1, y = COB[1], COB[2], COB[3], COB[4], COB[5]
	g:caixa("Cobertura", x0, x1, y, y + 0.6, z0, z1, BRANCO)
	for _, r in
		{
			{ x0, x1, z0 - 0.3, z0 + 0.3 },
			{ x0, x1, z1 - 0.3, z1 + 0.3 },
			{ x0 - 0.3, x0 + 0.3, z0, z1 },
			{ x1 - 0.3, x1 + 0.3, z0, z1 },
		}
	do
		g:caixa("Testeira", r[1], r[2], y - 1, y + 2, r[3], r[4], VERMELHO)
	end
	g:letreiroGrande("BASE DE COMBUSTÍVEL", (x0 + x1) / 2, y + 0.5, z0 - 0.45, 34, 2.4, VERMELHO, World.branco)
	-- três ilhas com pilares; na do meio fica a plataforma alta
	for _, x in { -40.4, -22, -3.6 } do
		local m = if x == -22 then 2.6 else 1.4
		g:caixa("Ilha", x - m, x + m, -1, 0.6, z0 + 2, z1 - 2, I.CONCRETO)
		g:enfeite("Borda", x - m - 0.05, x + m + 0.05, 0.3, 0.55, z0 + 1.95, z1 - 1.95, World.amarelo)
		for _, z in { z0 + 4, z1 - 4 } do
			if x ~= -22 or z < 40 then
				g:caixa("Pilar", x - 0.6, x + 0.6, 0.6, y, z - 0.6, z + 0.6, BRANCO)
			end
		end
	end
	local h = B.PLATAFORMA
	g:caixa("Plataforma", -24.4, -19.6, h - 0.4, h, 27.6, 44, I.ACO, Enum.Material.DiamondPlate)
	for _, x in { -24.2, -19.8 } do
		for _, z in { 32, 43 } do
			g:caixa("Pilar", x - 0.3, x + 0.3, 0.6, h - 0.4, z - 0.3, z + 0.3, VERMELHO)
		end
	end
	g:lance(-23.6, -20.4, 57.4, 44, 0.6, h, nil, I.ACO)
	for _, x in { -23.8, -20.2 } do
		g:barra("Corrimao", Vector3.new(x, 4, 57.4), Vector3.new(x, h + 3.4, 44), 0.22, 0.22, VERMELHO)
	end
	for _, x in { -24.3, -19.7 } do
		for _, r in { { 27.6, 32.4 }, { 39.6, 44 } } do
			g:enfeite("Guarda", x - 0.12, x + 0.12, h + 3.2, h + 3.4, r[1], r[2], VERMELHO)
			g:caixa("Guarda", x - 0.08, x + 0.08, h + 1.6, h + 1.8, r[1], r[2], VERMELHO)
			for _, z in r do
				g:caixa("Guarda", x - 0.12, x + 0.12, h, h + 3.4, z - 0.12, z + 0.12, VERMELHO)
			end
		end
	end
	g:caixa("Guarda", -24.3, -19.7, h + 3.2, h + 3.4, 27.5, 27.7, VERMELHO)
	-- em cada pista: passarela até o topo do caminhão, braço de carga, painel e marcas
	for i, x in B.PISTAS do
		local s = if i == 1 then -1 else 1
		local a, b = P.lados(s, 2.4, 7)
		g:caixa("Passarela", -22 + a, -22 + b, h - 0.3, h, 34, 38, I.ACO, Enum.Material.DiamondPlate)
		local bx = -22 + s * 2
		g:coluna("Coluna", bx, 30, h, 15.4, 0.8, World.amarelo, false)
		g:barra("Braco", Vector3.new(bx, 15.2, 30), Vector3.new(x + s * -1, 15.2, 33), 0.6, 0.6, World.amarelo)
		g:barra("Braco", Vector3.new(x + s * -1, 15.2, 33), Vector3.new(x, 12.4, 34), 0.5, 0.5, World.amarelo)
		g:coluna("Bico", x, 34, 11.2, 12.8, 0.7, I.ESCURO, false)
		g:barra("Cano", Vector3.new(bx, y - 0.4, 42), Vector3.new(bx, 15.2, 30), 0.5, 0.5, VERMELHO)
		-- bomba no chão, com o painel de quem carrega
		local p = em(g, -22 + s * 1.3, 0.6, 31, if s == -1 then 90 else -90)
		p:caixa("Bomba", -2, 2, 0, 5.6, -0.9, 0.6, VERMELHO)
		p:enfeite("Painel", -1.6, 1.6, 2.8, 5, -1, -0.9, I.ESCURO)
		p:enfeite("Visor", -1.2, 1.2, 3.7, 4.7, -1.06, -1, World.ciano, Mat.light)
		p:enfeite("Botao", -1, -0.4, 3, 3.4, -1.08, -1, World.lima, Mat.light)
		p:enfeite("Botao", 0.4, 1, 3, 3.4, -1.08, -1, World.vermelho, Mat.light)
		g:ponto("carregamento_de_combustivel", -22 + s * 4.4, 3, 28.4, if s == -1 then -90 else 90)
			:SetAttribute("numero", i)
		for _, l in { -5.4, 5.4 } do
			PatioPecas.linha(g, x + l - 0.2, x + l + 0.2, z0, z1, World.amarelo)
		end
		PatioPecas.linha(g, x - 5.2, x + 5.2, z1 - 3, z1 - 2, World.branco)
		I.numero(g, tostring(i), x, 14, 7, World.branco)
		g:luminaria(x, y, 32, 1.4, 6, 26, 0.38, true)
		g:luminaria(x, y, 50, 1.4, 6, 26, 0.38, true)
	end
	T.tanque(em(g, B.PISTAS[2], 0.03, 37, 180), VERMELHO, BRANCO, VERMELHO)
	for _, x in { -40.4, -3.6 } do
		I.extintor(em(g, x, 0.6, 27.2))
	end
end

---------------------------------------------------------------------------------------------
-- Escritório, bombas e pátio

local function escritorio(o: Kit.Obra)
	local g = o:grupo("Escritorio")
	local x0, x1, z0, z1, y1 = -72, -47, 10, 36, 11
	local porta: Kit.Vao = { 18, 23.4, PISO, PISO + 8 } -- em x1, para o pátio
	local vidro: Kit.Vao = { 25, 34, PISO + 3, PISO + 8 }
	local frente: Kit.Vao = { -68, -51, PISO + 3, PISO + 8 }
	g:caixa("Base", x0 - 0.5, x1 + 0.5, -3, PISO, z0 - 0.5, z1 + 0.5, I.CONCRETO)
	g:enfeite(
		"Piso",
		x0 + 0.5,
		x1 - 0.5,
		PISO,
		PISO + 0.03,
		z0 + 0.5,
		z1 - 0.5,
		World.quartzo:Lerp(World.cinzaClaro, 0.5)
	)
	g:parede("x", z0, x0 - 0.5, x1 + 0.5, PISO, y1, 1, BRANCO, { frente }, BRANCO)
	g:parede("x", z1, x0 - 0.5, x1 + 0.5, PISO, y1, 1, BRANCO, {}, BRANCO)
	g:parede("z", x0, z0 + 0.5, z1 - 0.5, PISO, y1, 1, BRANCO, {}, BRANCO)
	g:parede("z", x1, z0 + 0.5, z1 - 0.5, PISO, y1, 1, BRANCO, { porta, vidro }, BRANCO)
	g:janela("x", z0, frente, VERMELHO, VERMELHO)
	g:janela("z", x1, vidro, VERMELHO, VERMELHO)
	g:portaNoVao("z", x1, porta, VERMELHO, I.ESCURO, true, true)
	g:caixa("Cobertura", x0 - 1.6, x1 + 2.6, y1, y1 + 0.8, z0 - 1.6, z1 + 1.6, World.cinza)
	g:caixa("Testeira", x0 - 1.7, x1 + 2.7, y1 + 0.4, y1 + 2, z0 - 1.7, z0 - 1.2, VERMELHO)
	g:caixa("Testeira", x1 + 2.2, x1 + 2.7, y1 + 0.4, y1 + 2, z0 - 1.2, z1 + 1.6, VERMELHO)
	-- painel dos tanques: um nível colorido para cada
	local p = em(g, -60, PISO, z1 - 0.5)
	p:enfeite("Painel", -9, 9, 3, 9.4, -0.4, 0, I.ESCURO)
	for i = 0, 3 do
		local x = -6.6 + i * 4.4
		local nivel = ({ 0.8, 0.55, 0.7, 0.35 })[i + 1]
		p:enfeite("Tanque", x - 1.4, x + 1.4, 4, 8.6, -0.5, -0.4, World.quartzo)
		p:enfeite(
			"Nivel",
			x - 1.2,
			x + 1.2,
			4.2,
			4.2 + 4.2 * nivel,
			-0.55,
			-0.5,
			if nivel < 0.4 then World.laranja else World.lima,
			Mat.light
		)
	end
	for _, x in { -64.6, -55.4 } do
		DelegaciaMoveis.console(em(g, x, PISO, 30))
		Moveis.cadeira(em(g, x, PISO, 27.4, 180), World.preto)
	end
	g:ponto("controle_da_base", -60, PISO + 3, 27, 180)
	-- balcão de quem chega para carregar
	g:caixa("Balcao", -59, -57, PISO, PISO + 3.3, 11.4, 19, VERMELHO)
	g:caixa("Tampo", -59.3, -56.5, PISO + 3.3, PISO + 3.6, 11.2, 19.3, World.betula)
	Moveis.cadeira(em(g, -62, PISO, 15, -90), World.preto)
	g:ponto("balcao_da_base", -54, PISO + 3, 15.4, 90)
	I.armarios(em(g, x0 + 0.6, PISO, 18, -90), 6, VERMELHO)
	Moveis.planta(em(g, -49.4, PISO, 12.4), 4.6)
	g:luminaria(-54, y1, 16, 4, 1.2, 20, 0.36)
	g:luminaria(-60, y1, 27, 5, 1.2, 22, 0.36)
end

local function bombas(o: Kit.Obra)
	local g = o:grupo("CasaDeBombas")
	local x0, x1, z0, z1, y1 = -72, -48, 44, 66, 11
	g:caixa("Base", x0, x1, -3, PISO, z0, z1, I.CONCRETO)
	for _, x in { x0 + 0.6, x1 - 0.6 } do
		for _, z in { z0 + 0.6, z1 - 0.6 } do
			g:caixa("Pilar", x - 0.5, x + 0.5, PISO, y1, z - 0.5, z + 0.5, VERMELHO)
		end
	end
	g:caixa("Cobertura", x0 - 1.4, x1 + 1.4, y1, y1 + 0.7, z0 - 1.4, z1 + 1.4, World.cinza)
	g:caixa("Mureta", x0, x0 + 0.6, PISO, 4, z0, z1, BRANCO)
	for i = 0, 2 do
		local z = 48.6 + i * 6.4
		local c = ({ VERMELHO, World.verde, World.azul })[i + 1]
		g:caixa("Base", -67, -57, PISO, 1.1, z - 1.7, z + 1.7, I.CONCRETO)
		Q.deitado(g, "Motor", "x", 2.6, 4.4, -64, 2.6, z, c, true)
		Q.deitado(g, "Motor", "x", 1.4, 1.6, -61, 2.6, z, I.ACO)
		g:disco("Bomba", -59.2, 2.6, z, 3.2, 1.8, c, true)
		Q.deitado(g, "Cano", "x", 1, 6, -55.6, 2, z, CANO)
		g:coluna("Cano", -52.6, z, 1.5, y1, 1, CANO)
		g:disco("Manometro", -59.2, 5, z - 0.4, 1.1, 0.3, BRANCO)
		g:enfeite("Haste", -59.3, -59.1, 4.1, 4.6, z - 0.1, z + 0.1, I.ACO)
	end
	g:luminaria(-61, y1, 55, 6, 1.2, 24, 0.36, true)
	-- combate a incêndio: dois tanques de água, canhão e hidrantes
	for i, q in { { -65, 77 }, { -52, 77 } } do
		local c = em(g, q[1], 0, q[2])
		c:coluna("Base", 0, 0, -3, 0.5, 11.6, I.CONCRETO)
		c:coluna("Caixa", 0, 0, 0.5, 14, 10.4, World.azul:Lerp(World.quartzo, 0.25))
		c:coluna("Tampa", 0, 0, 14, 14.6, 11, World.cinzaClaro, false)
		for k = 1, 2 do
			c:coluna("Cinta", 0, 0, k * 4.6, k * 4.6 + 0.4, 10.7, World.cinzaClaro, false)
		end
		if i == 1 then
			Q.deitado(c, "Cano", "x", 1, 6, 6.6, 1.5, 0, World.vermelho)
		end
	end
	for _, q in { { 21.4, 25, 90 }, { -44, 68, -60 } } do
		local c = em(g, q[1], 0, q[2], q[3])
		c:coluna("Canhao", 0, 0, 0, 3.6, 0.7, World.vermelho)
		c:disco("Canhao", 0, 3.4, 0, 1.2, 0.8, World.vermelho)
		c:barra("Canhao", Vector3.new(0, 3.6, 0), Vector3.new(0, 5, -3), 0.55, 0.55, World.vermelho)
	end
end

local function patio(o: Kit.Obra)
	local g = o:grupo("Patio")
	local m = B.LARGURA / 2
	g:caixa("Solo", -m, m, -5, -0.9, 0, B.FUNDO, World.cinza)
	PatioPecas.asfalto(g, -44, BACIA[1], 0, B.FUNDO - 1)
	PatioPecas.asfalto(g, BACIA[1], m, 0, BACIA[3])
	g:caixa("Calcada", -m, -44, -1, 0.02, 0, B.FUNDO, World.pedra:Lerp(World.branco, 0.1), Mat.sidewalk)
	g:caixa("Calcada", -44, m, -1, 0.02, BACIA[4], B.FUNDO, World.pedra, Mat.sidewalk)
	g:caixa("Calcada", BACIA[2], m, -1, 0.02, BACIA[3], BACIA[4], World.pedra, Mat.sidewalk)
	for _, p in B.PORTOES do
		local meia = (p[2] - p[1]) / 2
		g:caixa("Entrada", p[1], p[2], -1.6, 0.03, -B.RECUO, 0, World.cinza, Mat.street)
		PatioPecas.entrada(em(g, (p[1] + p[2]) / 2, 0, -B.RECUO), meia, B.CALCADA)
	end
	-- cerca com os dois portões e a guarita no meio
	local function trecho(x0: number, z0: number, x1: number, z1: number)
		I.alambrado(g, Vector3.new(x0, 0, z0), Vector3.new(x1, 0, z1), 9)
	end
	trecho(-m + 0.6, 1, B.PORTOES[1][1] - 0.6, 1)
	trecho(B.PORTOES[2][2] + 0.6, 1, m - 0.6, 1)
	trecho(-m + 0.6, B.FUNDO - 0.6, -m + 0.6, 1)
	trecho(m - 0.6, 1, m - 0.6, B.FUNDO - 0.6)
	trecho(m - 0.6, B.FUNDO - 0.6, -m + 0.6, B.FUNDO - 0.6)
	I.guarita(em(g, -2.5, 0, 6.4), VERMELHO)
	g:ponto("portaria_da_base", -2.5, 3, 11.4, 0)
	DelegaciaMoveis.cancela(em(g, -8.6, 0.03, 6, 180), 14)
	DelegaciaMoveis.cancela(em(g, 3.6, 0.03, 6), 14)
	-- espera dos caminhões-tanque, deitados na frente dos tanques
	for i = 0, 2 do
		PatioPecas.linha(g, 34, 66, 4 + i * 10.6, 4.4 + i * 10.6)
	end
	PatioPecas.linha(g, 65.6, 66, 4, 25.6)
	for i = 1, 2 do
		local z = 9.5 + (i - 1) * 10.6
		g:caixa("Batente", 63.6, 64.2, 0, 0.6, z - 3, z + 3, World.amarelo)
		g:ponto("vaga_de_caminhao_tanque", 49, 3, z, -90):SetAttribute("numero", i)
	end
	T.tanque(em(g, 49.4, 0.03, 20.1, -90), BRANCO, VERMELHO, BRANCO)
	-- setas da volta
	for _, q in { { -22, 9, 180 }, { -5, 74, -90 }, { 13, 56, 0 }, { 13, 20, 0 } } do
		local s = em(g, q[1], 0, q[2], q[3])
		PatioPecas.linha(s, -0.35, 0.35, -4, 4)
		for _, l in { -1, 1 } do
			local p = s:enfeite("Seta", -0.35, 0.35, 0.03, 0.07, -1.6, 1.6, World.branco)
			p.CFrame = s.cf * CFrame.new(l * 1.05, 0.05, -3) * CFrame.Angles(0, math.rad(l * 42), 0)
		end
	end
	for _, q in { { 20, 62, 90 }, { -44.6, 40, -90 }, { -20, 86, 180 }, { 71, 23, 45 } } do
		I.poste(em(g, q[1], 0, q[2], q[3]), 20, false)
	end
	-- jardim da frente
	local s = Random.new(5150)
	PatioPecas.gramado(g, -73, -44, 2, 8)
	for i = 0, 4 do
		MataPecas.arbusto(em(g, -70 + i * 6, 0.4, 5), 1.7, s)
	end
	for i, x in { -38, -30, 0 } do
		Q.carga(em(g, x, 0.03, 87, i * 8), "tambor", 2.6, i)
	end
end

-- As duas entradas cruzam o gramado: sem grama debaixo delas (em coordenadas do lote).
B.ALEM = {}
for _, p in B.PORTOES do
	table.insert(B.ALEM, { p[1] - 1, p[2] + 1, -B.FUNDO / 2 - B.RECUO, -B.FUNDO / 2 })
end

function B.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -B.FUNDO / 2))
	patio(o)
	bacia(o)
	tubulacao(o)
	carregamento(o)
	escritorio(o)
	bombas(o)
end

function B.alvos(): { [string]: Vector3 }
	return {
		balcao = Vector3.new(-53.6, PISO, 15.4),
		controle = Vector3.new(-60, PISO, 25.4),
		pista_1 = Vector3.new(-26.4, 0.03, 28.4),
		pista_2 = Vector3.new(-18.6, 0.6, 27),
		plataforma = Vector3.new(-22, B.PLATAFORMA, 36),
		passarela = Vector3.new(-28, B.PLATAFORMA, 36),
		bombas = Vector3.new(-50, PISO, 47),
		fundos = Vector3.new(-5, 0.03, 74),
		saida = Vector3.new(13, 0.03, 3),
		vaga = Vector3.new(49, 0.03, 9.5),
	}
end

return B
