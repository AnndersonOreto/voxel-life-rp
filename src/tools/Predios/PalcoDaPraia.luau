--!strict
-- Palco da praia (VOX-27): concha branca em arcos com o mar atrás, público na areia, torre de
-- som, camarote de madeira, bar de palha, camarins dos dois lados e bilheteria na rua.
--
-- Coordenadas: z = 0 na beira do lote (a rua em -Z), +z para o mar. A areia fica 1,2 abaixo da
-- calçada na entrada e desce até uns 5 no lado do poente (-x).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local B = require(script.Parent.PraiaPecas)
local Kit = require(script.Parent.Kit)
local L = require(script.Parent.LazerPecas)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light
local TABUA = Mat.boardwalk
local em = P.em

local Palco = {}

Palco.LARGURA = 112
Palco.FUNDO = 130

local ALTO = 4 -- piso do palco
local FRENTE, FUNDOS = 78, 117
local FUNDURA = -9 -- até onde as bases entram na areia
local AREIA = -1.2
local PRETO = L.ESCURO
local BRANCO = B.BRANCO
local CIANO, MAGENTA = World.ciano, World.magenta

function Palco.planta(): any
	return { construir = Palco.construir, semChao = true, natural = true }
end

-- Cerca de bambu ao longo de x (em `z`) ou de z (em `x`).
local function bambu(o: Kit.Obra, a: Vector3, b: Vector3, alto: number)
	local n = (b - a).Magnitude
	local g = o:em(CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0))
	local m = n / 2
	g:caixa("CercaDeBambu", -m, m, FUNDURA, alto, -0.25, 0.25, B.PALHA2)
	local k = math.floor(n / 3)
	for i = 0, k - 1 do
		local x = -m + (i + 0.5) * n / k
		g:enfeite("Bambu", x - 0.7, x + 0.7, FUNDURA + 3, alto + i % 3 * 0.25, -0.45, 0.45, B.PALHA)
	end
	for _, y in { 1.6, alto - 1.4 } do
		g:enfeite("Travessa", -m, m, y, y + 0.35, -0.6, 0.6, B.VIGA)
	end
end

local function entrada(o: Kit.Obra)
	o:caixa("Calcada", -56, 56, -3, 0, -6.5, 1, World.cinzaClaro, Mat.sidewalk)
	o:caixa("Deque", -55, 55, FUNDURA, 0.06, 1, 11, B.DEQUE, TABUA)
	o:caixa("Degrau", -24, 24, FUNDURA, -0.55, 11, 13, B.DEQUE, TABUA)
	-- pórtico
	for _, x in { -14, 14 } do
		for _, z in { 3, 7 } do
			B.poste(o, x, z, 0, 14.6, 1.4)
		end
		B.viga(o, "MaoFrancesa", Vector3.new(x, 9, 3), Vector3.new(x * 0.7, 12.8, 3), 0.7, 0.7, B.VIGA)
	end
	o:caixa("Verga", -17, 17, 12.8, 14, 2.2, 3.8, B.VIGA)
	o:caixa("Verga", -17, 17, 12.8, 14, 6.2, 7.8, B.VIGA)
	for i = 0, 11 do
		o:enfeite("Ripa", -16.4 + i * 2.9, -15.9 + i * 2.9, 14, 14.6, 1, 9, B.CLARA)
	end
	for _, q in { { 2, 0 }, { 8, 180 } } do
		em(o, 0, 0, q[1], q[2]):letreiroGrande("PALCO DO MAR", 0, 10.6, -0.2, 22, 3, B.VIGA, World.amarelo)
	end
	-- bilheterias
	for i, x in { -21, 21 } do
		local g = em(o, x, 0.06, 6)
		local cor = if i == 1 then CIANO else World.laranja
		local v: Kit.Vao = { -2.6, 2.6, 3.4, 7.2 }
		g:parede("x", -3, -4, 4, 0, 8.6, 0.6, cor, { v }, B.CLARA)
		g:parede("z", -3.7, -2.7, 3.4, 0, 8.6, 0.6, cor)
		g:parede("z", 3.7, -2.7, 3.4, 0, 8.6, 0.6, cor)
		g:caixa("Tampo", -2.9, 2.9, 3.1, 3.4, -4, -2.4, B.CLARA)
		g:enfeite("Tela", 1, 2.2, 3.4, 4.6, -2.4, -2.2, World.preto)
		B.telhadoDePalha(g, 11, 10, 8.6, 3)
		g:luminaria(0, 8.5, 0.4, 1.2, 1.2, 14, 0.4)
		g:ponto("bilheteria_do_palco", 0, 3, -5.6, 180)
	end
	for _, x in { -5, 5 } do
		L.corda(em(o, 0, 0.06, 0), x, -1, 9)
	end
	bambu(o, Vector3.new(-54.6, 0, 4), Vector3.new(-26, 0, 4), 7)
	bambu(o, Vector3.new(26, 0, 4), Vector3.new(54.6, 0, 4), 7)
	for _, x in { -54.6, 54.6 } do
		bambu(o, Vector3.new(x, 0, 4), Vector3.new(x, 0, FRENTE), 7)
	end
	for _, q in { { -44, 1.6 }, { -33, 2.4 }, { 33, -2 }, { 44, -2.6 } } do
		o:caixa("Canteiro", q[1] - 1.8, q[1] + 1.8, 0, 1.1, 0.4, 3.4, B.VIGA)
		B.coqueiro(em(o, q[1], 0.9, 1.9), 17 + math.abs(q[1]) % 5, q[2])
	end
end

-- Um arco da concha: elipse de meia largura `a` e altura `h`, com `d` de fundo.
local function arco(o: Kit.Obra, z: number, a: number, base: number, h: number, d: number, cor: Color3, fita: Color3?)
	local n = 16
	local function ponto(i: number): Vector3
		local t = math.pi * i / n
		return Vector3.new(math.cos(t) * a, base + math.sin(t) * h, z)
	end
	for i = 0, n - 1 do
		local p, q = ponto(i), ponto(i + 1)
		local v = q - p
		local f = o:em(CFrame.new((p + q) / 2) * CFrame.Angles(0, 0, math.atan2(v.Y, v.X)))
		local m = v.Magnitude / 2 + 0.25
		f:caixa("Concha", -m, m, -0.4, 0.4, -d / 2, d / 2, cor)
		if fita then
			f:enfeite("FitaDeLuz", -m, m, 0.25, 0.75, -d / 2 - 0.15, -d / 2 + 0.2, fita):SetAttribute("Lampada", true)
		end
	end
	for _, x in { -a, a } do
		o:caixa("PilarDaConcha", x - 0.7, x + 0.7, ALTO, base + 0.6, z - 0.9, z + 0.9, cor)
	end
end

local function palco(o: Kit.Obra)
	o:caixa("Palco", -55, 55, FUNDURA, ALTO - 0.4, FRENTE, FUNDOS, PRETO)
	o:caixa("PisoDoPalco", -55.4, 55.4, ALTO - 0.4, ALTO, FRENTE - 0.4, FUNDOS + 0.4, World.abeto, TABUA)
	local noite = o:grupo("LuzDoPalco")
	for i = 0, 17 do
		local x = -38 + i * 4.3
		noite
			:enfeite("Led", x, x + 3.9, 0.6, 2.6, FRENTE - 0.15, FRENTE, if i % 2 == 0 then CIANO else MAGENTA)
			:SetAttribute("Lampada", true)
	end
	for k = 0, 5 do
		local a, h = 37 - k * 1.7, 18 - k * 1.5
		arco(
			noite,
			86 + k * 5.4,
			a,
			13,
			h,
			5.4,
			if k % 2 == 0 then BRANCO else World.cinzaClaro,
			if k % 2 == 0 then (if k == 2 then MAGENTA else CIANO) else nil
		)
	end
	PatioPecas.noite(noite)

	-- treliça de luz dentro da concha
	L.trelica(o, Vector3.new(-24, 25, 85), Vector3.new(24, 25, 85), 1.6, World.cinza)
	for i = 0, 6 do
		local cor = ({ CIANO, MAGENTA, World.amarelo })[i % 3 + 1]
		L.refletor(em(o, -21 + i * 7, 24, 85, 180), cor)
	end
	for i, x in { -18, 0, 18 } do
		L.luzDeCor(o, x, 23.6, 88, ({ CIANO, World.quartzo, MAGENTA })[i], 34, 0.8)
	end

	-- som e telões dos dois lados
	for _, s in { -1, 1 } do
		L.som(em(o, s * 33, ALTO, 81, s * -8), 5, 13, 4)
		L.som(em(o, s * 16, ALTO, 80), 3.4, 1.6, 2.4)
		local t = em(o, s * 47, ALTO, 82)
		for _, x in { -6.4, 6.4 } do
			t:caixa("Torre", x - 0.5, x + 0.5, 0, 20, 0.6, 1.6, World.cinza)
		end
		t:caixa("Telao", -7, 7, 8, 19, 0, 0.6, PRETO)
		local tela = t:grupo("Tela")
		for i = 0, 5 do
			for k = 0, 3 do
				local cor = World.azul:Lerp(if (i + k) % 3 == 0 then CIANO else MAGENTA, ((i * 2 + k) % 5) / 5)
				tela:enfeite("Telao", -6.6 + i * 2.2, -4.5 + i * 2.2, 8.4 + k * 2.6, 10.9 + k * 2.6, -0.1, 0, cor)
					:SetAttribute("Lampada", true)
			end
		end
		PatioPecas.noite(tela)
		-- escada da plateia para o palco
		local a, b = P.lados(s, 41, 46)
		o:lance(a, b, FRENTE - 12, FRENTE - 0.4, -6, ALTO, nil, World.abeto)
	end
	o:coluna("Pedestal", 0, 84, ALTO, ALTO + 5, 0.15, World.preto, false)
	o:enfeite("Microfone", -0.2, 0.2, ALTO + 4.9, ALTO + 5.4, 83.7, 84.3, World.cinza)
	o:ponto("palco", 0, ALTO + 3, 86, 0)
	o:ponto("palco", -14, ALTO + 3, 90, 0)
	o:ponto("palco", 14, ALTO + 3, 90, 0)
	-- descida para a areia, atrás
	o:lance(-5, 5, FUNDOS + 13, FUNDOS + 0.4, -8, ALTO, nil, World.abeto)
	o:guarda("x", FUNDOS, -40, -5.4, ALTO, BRANCO)
	o:guarda("x", FUNDOS, 5.4, 40, ALTO, BRANCO)
end

-- Camarim: x para fora do palco, espelhado por `s`.
local function camarim(o: Kit.Obra, s: number)
	local a, b = P.lados(s, 41, 55)
	local z0, z1, h = 90, FUNDOS - 0.4, ALTO + 10
	local porta: Kit.Vao = { 100, 104.4, ALTO, ALTO + 8.4 }
	local janela: Kit.Vao = { 95, 111, ALTO + 3.6, ALTO + 7.6 }
	local perto, longe = 41.4 * s, 54.6 * s
	o:parede("x", z0, a, b, ALTO, h, 0.8, BRANCO, {}, B.CLARA)
	o:parede("x", z1, a, b, ALTO, h, 0.8, B.CLARA, {}, BRANCO)
	local dentro, fora = B.CLARA, BRANCO
	o:parede(
		"z",
		perto,
		z0 + 0.4,
		z1 - 0.4,
		ALTO,
		h,
		0.8,
		if s == 1 then fora else dentro,
		{ porta },
		if s == 1 then dentro else fora
	)
	o:parede(
		"z",
		longe,
		z0 + 0.4,
		z1 - 0.4,
		ALTO,
		h,
		0.8,
		if s == 1 then dentro else fora,
		{ janela },
		if s == 1 then fora else dentro
	)
	M.vidraca(o, "z", longe, janela, 4)
	M.porta(o, "z", perto, porta)
	o:caixa("Teto", a - 0.6, b + 0.6, h, h + 0.7, z0 - 0.6, z1 + 0.6, BRANCO)
	-- bancada com espelhos iluminados na parede da frente
	local g = em(o, 48 * s, ALTO, z0 + 0.4, 180)
	g:caixa("Bancada", -5.6, 5.6, 2.8, 3.1, -2.2, 0, B.CLARA)
	for i = 0, 2 do
		local x = -3.7 + i * 3.7
		local e = g:enfeite("Espelho", x - 1.3, x + 1.3, 3.8, 7.2, -0.15, 0, World.vidro, Mat.glass)
		e.Reflectance = 0.3
		for k = 0, 3 do
			for _, q in { x - 1.5, x + 1.5 } do
				g:enfeite("Lampada", q - 0.14, q + 0.14, 4 + k, 4.3 + k, -0.3, 0, World.betula, LUZ)
			end
		end
		Moveis.cadeira(em(g, x, 0, -3.4, 180), if s == 1 then MAGENTA else CIANO)
	end
	Moveis.sofa(em(o, 48 * s, ALTO, z1 - 2.4), 9, if s == 1 then MAGENTA else CIANO)
	local r = em(o, 48 * s, ALTO, 108)
	r:enfeite("Arara", -4, 0, 6.4, 6.6, -0.1, 0.1, World.cinzaClaro)
	for _, x in { -4, 0 } do
		r:enfeite("Arara", x - 0.1, x + 0.1, 0, 6.4, -0.1, 0.1, World.cinzaClaro)
	end
	for i = 0, 4 do
		r:enfeite("Figurino", -3.6 + i * 0.75, -3.1 + i * 0.75, 2, 6.3, -0.8, 0.8, B.VIVAS[i + 2])
	end
	o:luminaria(48 * s, h, 103, 3, 2, 20, 0.45)
	o:ponto("camarim", 48 * s, ALTO + 3, 98, 0)
end

local function plateia(o: Kit.Obra)
	-- grade na frente do palco
	for i = 0, 11 do
		local x = -37 + i * 6.2
		o:caixa("Grade", x, x + 5.8, 1.9, 2.3, 71.8, 72.2, World.cinzaClaro)
		for k = 0, 4 do
			o:enfeite("Grade", x + k * 1.4, x + 0.2 + k * 1.4, FUNDURA, 1.9, 71.9, 72.1, World.cinzaClaro)
		end
	end
	-- torre de som no meio
	local t = em(o, 0, 0, 30)
	t:caixa("Base", -8, 8, FUNDURA, 1, -5, 5, B.VIGA, TABUA)
	for _, x in { -7.4, 7.4 } do
		for _, z in { -4.4, 4.4 } do
			B.poste(t, x, z, 1, 12, 0.8)
		end
	end
	t:caixa("Cobertura", -9, 9, 12, 12.6, -6, 6, BRANCO)
	t:caixa("Mesa", -6, 6, 1, 4, 1.4, 3.6, PRETO)
	for i = 0, 11 do
		t:enfeite("Controle", -5.6 + i, -5.2 + i, 4, 4.2, 1.8, 3, B.VIVAS[i % #B.VIVAS + 1])
	end
	t:enfeite("Tela", -2, 2, 4.4, 6.4, 3.2, 3.4, CIANO, LUZ)
	t:caixa("Degrau", 8, 10, FUNDURA, -0.1, -3, 3, B.VIGA)
	t:ponto("mesa_de_som", 0, 4, -0.4, 180)

	-- camarote de madeira no lado nascente (+x)
	local v = em(o, 42, 0, 50)
	v:caixa("Deque", -11, 11, FUNDURA, 2.4, -13, 13, B.DEQUE, TABUA)
	v:guarda("x", 12.8, -11, 11, 2.4, B.VIGA)
	v:guarda("z", -10.8, -13, 13, 2.4, B.VIGA)
	v:guarda("z", 10.8, -13, 13, 2.4, B.VIGA)
	v:guarda("x", -12.8, -4, 11, 2.4, B.VIGA)
	v:lance(-10, -4.6, -22, -13, -4, 2.4, nil, B.DEQUE)
	for i, z in { -7, 3 } do
		Moveis.sofa(em(v, 2, 2.4, z), 10, if i == 1 then CIANO else MAGENTA)
		Moveis.mesaDeCentro(em(v, 2, 2.4, z + 4.4), 4, 2.2)
	end
	for _, x in { -8, 8 } do
		B.sombreiro(em(v, x, 2.4, 0))
	end
	v:ponto("camarote_do_palco", 2, 5.4, 9.6, 180)

	-- bar de palha no lado do poente, que olha para a plateia
	B.quiosque(em(o, -43, -1.6, 34, -90), World.laranja, "bar")
	B.quiosque(em(o, -43, -2, 56, -90), CIANO, "bar")
	for i = 0, 5 do
		local z = 18 + i * 10
		for _, x in { -52, 52 } do
			if x < 0 or i < 1 or i > 4 then
				B.tocha(em(o, x, AREIA, z))
			end
		end
	end
end

function Palco.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -Palco.FUNDO / 2))
	entrada(o:grupo("Entrada"))
	palco(o:grupo("Concha"))
	camarim(o:grupo("Camarim"), -1)
	camarim(o:grupo("Camarim"), 1)
	plateia(o:grupo("Plateia"))
end

function Palco.alvos(): { [string]: Vector3 }
	return {
		plateia = Vector3.new(0, -1.2, 60),
		no_palco = Vector3.new(0, ALTO, 88),
		camarim_1 = Vector3.new(-48, ALTO, 98),
		camarim_2 = Vector3.new(48, ALTO, 98),
		camarote = Vector3.new(42, 2.4, 58),
		torre_de_som = Vector3.new(0, 1, 29.4),
		atras = Vector3.new(0, ALTO, 113),
	}
end

return Palco
