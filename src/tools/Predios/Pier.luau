--!strict
-- Píer de pesca (VOX-27): 330 studs de madeira mar adentro, do fim da Rua do Píer até um T com
-- pérgola, mesas e o farol, que tem escada por dentro e um mirante no alto. Na entrada, um
-- deque liga o píer à loja de Artigos de pesca (LojaDePesca.luau).
--
-- Coordenadas: z = 0 na ponta da praia, +z para o mar; x = 0 no meio (+x = sul). y = 0 é o
-- piso, na altura fixa Pier.ALTURA, a mesma da calçada no fim da rua.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local B = require(script.Parent.PraiaPecas)
local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local U = require(script.Parent.UrbanoPecas)

local World = Style.World
local TABUA = Style.Material.boardwalk
local em = P.em

local Pier = {}

Pier.ALTURA = 13.2 -- no mundo
Pier.LARGURA = 70
Pier.FUNDO = 330
Pier.MEIA = 10
Pier.T = { -34, 34, 268, 322 }
Pier.FAROL = { 0, 299 } -- meio da torre
Pier.GALERIA = 32
Pier.LOJA = { -58, 0, 58 } -- deque da loja: x de fora, z0, z1
Pier.ESCADA = { 196, 206 } -- descida para os barcos, no lado sul

local FUNDO_DO_MAR = -43
local AGUA = -12.9 -- nível do mar, contado do piso

function Pier.planta(): any
	return {
		construir = Pier.construir,
		semChao = true,
		altura = Pier.ALTURA,
		chao = Enum.Material.Sand, -- sem grama furando as tábuas da entrada
		alem = { { -64, 24, -Pier.FUNDO / 2 - 24, -Pier.FUNDO / 2 + 70 } },
	}
end

local function piso(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number)
	o:caixa("Deque", x0, x1, -0.9, 0, z0, z1, B.DEQUE, TABUA)
	for _, x in { x0, x1 } do
		o:enfeite("Longarina", x - 0.35, x + 0.35, -1.7, 0.1, z0, z1, B.VIGA)
	end
	for _, z in { z0, z1 } do
		o:enfeite("Longarina", x0, x1, -1.7, 0.1, z - 0.35, z + 0.35, B.VIGA)
	end
end

local function estaca(o: Kit.Obra, x: number, z: number, topo: number)
	o:coluna("Estaca", x, z, FUNDO_DO_MAR, topo, 1.5, B.VIGA)
	o:coluna("Musgo", x, z, AGUA - 1, AGUA + 1.4, 1.6, World.verde:Lerp(World.preto, 0.2), false)
end

-- Guarda-corpo de madeira, de a até b, num dos eixos.
local function guarda(o: Kit.Obra, eixo: string, pos: number, a: number, b: number)
	local f = o:naParede(eixo, pos, (a + b) / 2)
	local m = math.abs(b - a) / 2
	f:caixa("Corrimao", -m, m, 3.1, 3.45, -0.45, 0.45, B.CLARA)
	f:caixa("Travessa", -m, m, 1.5, 1.8, -0.12, 0.12, B.VIGA)
	local n = math.max(1, math.floor(m * 2 / 7 + 0.5))
	for i = 0, n do
		local x = -m + m * 2 * i / n
		f:caixa("Balaustre", x - 0.25, x + 0.25, -0.8, 3.1, -0.25, 0.25, B.VIGA)
	end
end

-- Lugar de pescar na beira: suporte de vara no corrimão. Olha para o mar em -Z.
local function pesca(o: Kit.Obra, n: number)
	o:enfeite("Suporte", -0.25, 0.25, 3.4, 4.4, -0.3, 0.3, World.cinza)
	if n % 3 == 0 then
		o:barra("Vara", Vector3.new(0, 3.2, 0.7), Vector3.new(0.5, 9.4, -5.6), 0.16, 0.16, World.preto)
		o:barra("Linha", Vector3.new(0.5, 9.4, -5.6), Vector3.new(0.7, AGUA, -9), 0.05, 0.05, B.BRANCO)
		o:enfeite("Boia", 0.45, 0.95, AGUA, AGUA + 0.5, -9.25, -8.75, World.vermelho)
	end
	if n % 4 == 1 then
		o:coluna("Balde", 2, 1.4, 0, 1.4, 1.3, World.azulClaro, false)
	end
	o:ponto("ponto_de_pesca", 0, 3, 2.4, 0)
end

-- O farol listrado, com escada por dentro (o meio dele é a origem; a porta olha para -Z). A
-- Favela tem um igual.
function Pier.farol(o: Kit.Obra)
	local g = o:grupo("Farol")
	local topo = Pier.GALERIA
	local vermelho = World.vermelho
	g:caixa("Base", -8, 8, -0.8, 0.06, -8, 8, World.pedra)
	-- paredes em faixas; a porta olha para a praia (-Z)
	local porta: Kit.Vao = { -2.2, 2.2, 0.06, 8.6 }
	for i = 0, 3 do
		local cor = if i % 2 == 0 then B.BRANCO else vermelho
		local y0, y1 = if i == 0 then 0.06 else i * 8, (i + 1) * 8 - (if i == 3 then 1 else 0)
		local janela: Kit.Vao = { -1.1, 1.1, i * 8 + 2.6, i * 8 + 6 }
		g:parede("x", -6.5, -7, 7, y0, y1, 1, cor, if i < 2 then { porta } else { janela }, B.BRANCO)
		g:parede("x", 6.5, -7, 7, y0, y1, 1, B.BRANCO, { janela }, cor)
		g:parede("z", -6.5, -6, 6, y0, y1, 1, cor, { janela }, B.BRANCO)
		g:parede("z", 6.5, -6, 6, y0, y1, 1, B.BRANCO, { janela }, cor)
		for _, q in { { "x", 6.5 }, { "z", -6.5 }, { "z", 6.5 } } do
			g:janela(q[1] :: string, q[2] :: number, janela, World.cinza)
		end
		if i >= 2 then
			g:janela("x", -6.5, janela, World.cinza)
		end
	end
	g:portaNoVao("x", -6.5, porta, World.azul, B.BRANCO, false, true)
	g:caixa("Nucleo", -2.4, 2.4, 0.06, topo - 1, -2.4, 2.4, B.BRANCO)
	-- escada em volta do núcleo: um lance por parede, com um patamar em cada quina
	for i = 0, topo / 4 - 1 do
		local f = g:em(CFrame.Angles(0, -i * math.pi / 2, 0))
		local y0 = if i == 0 then 0.06 else i * 4
		f:lance(2.4, 6, -2.4, 2.4, y0, (i + 1) * 4, nil, B.DEQUE)
		if i < topo / 4 - 1 then
			f:caixa("Patamar", 2.4, 6, (i + 1) * 4 - 0.8, (i + 1) * 4, 2.4, 6, B.DEQUE)
		end
		if i % 2 == 1 then
			f:luminaria(5.4, i * 4 + 7.4, 5.4, 0.8, 0.8, 16, 0.4)
		end
	end
	-- galeria, com a lanterna no meio
	g:laje(
		"Galeria",
		-9.4,
		9.4,
		-9.4,
		9.4,
		topo - 1,
		topo,
		World.cinza,
		{ { -6, 2.4, -6, -2.4 }, { -6, -2.4, -6, 3.4 } }
	)
	for _, q in { { "x", -9.2 }, { "x", 9.2 }, { "z", -9.2 }, { "z", 9.2 } } do
		local f = g:naParede(q[1] :: string, q[2] :: number, 0)
		f:caixa("Corrimao", -9.4, 9.4, topo + 3, topo + 3.3, -0.2, 0.2, World.preto)
		for i = 0, 8 do
			local x = -9 + i * 2.25
			f:caixa("Balaustre", x - 0.12, x + 0.12, topo, topo + 3, -0.12, 0.12, World.preto)
		end
	end
	for _, q in { { "z", -2.2, -2.4, 3.6 }, { "x", 3.6, -6, -2.2 }, { "x", -2.2, -2.2, 2.4 } } do
		local a, b = q[3] :: number, q[4] :: number
		local f = g:naParede(q[1] :: string, q[2] :: number, (a + b) / 2)
		f:caixa("Corrimao", -(b - a) / 2, (b - a) / 2, topo + 2.8, topo + 3.05, -0.12, 0.12, World.preto)
		for _, x in { -(b - a) / 2, (b - a) / 2 } do
			f:caixa("Balaustre", x - 0.12, x + 0.12, topo, topo + 2.8, -0.12, 0.12, World.preto)
		end
	end
	local noite = g:grupo("Lanterna")
	noite:coluna("Pedestal", 0.6, 1, topo, topo + 3.6, 3, World.cinza)
	local luz = noite:coluna("Lampada", 0.6, 1, topo + 3.6, topo + 7, 2.2, World.betula, false)
	PatioPecas.luz(luz, 60, 2)
	PatioPecas.noite(noite)
	for _, x in { -2.4, 2.4 } do
		for _, z in { -2.4, 2.4 } do
			g:coluna("Montante", x + 0.6, z + 1, topo, topo + 9, 0.6, World.cinza)
		end
	end
	for i, q in { { 14, 9 }, { 10.6, 10.4 }, { 6.6, 11.8 }, { 2.6, 13.2 } } do
		local r = q[1] / 2
		g:enfeite(
			"Cupula",
			0.6 - r,
			0.6 + r,
			topo + q[2],
			topo + q[2] + 1.5,
			1 - r,
			1 + r,
			if i % 2 == 1 then vermelho else vermelho:Lerp(World.preto, 0.15)
		)
	end
	g:coluna("Antena", 0.6, 1, topo + 14.7, topo + 18, 0.3, World.cinza, false)
	g:ponto("mirante", 4.4, topo + 3, 6, 180)
end

-- Pérgola com mesas e a bancada de limpar peixe, num lado do T.
local function pergola(o: Kit.Obra, x: number, z: number, s: number)
	local g = em(o:grupo("Pergola"), x, 0, z)
	for _, a in { -7, 7 } do
		for _, b in { -10, 10 } do
			B.poste(g, a, b, 0, 10, 0.9)
		end
		g:caixa("Travessa", a - 0.4, a + 0.4, 10, 10.8, -12, 12, B.VIGA)
	end
	for i = 0, 9 do
		local k = -11 + i * 2.44
		g:enfeite("Ripa", -9, 9, 10.8, 11.4, k - 0.3, k + 0.3, B.CLARA)
	end
	U.mesa(em(g, 0, 0, -5), false)
	U.mesa(em(g, 0, 0, 5), true)
	B.varal(g, Vector3.new(-7, 9.6, -10), Vector3.new(7, 9.6, 10), 1.2)
	B.varal(g, Vector3.new(7, 9.6, -10), Vector3.new(-7, 9.6, 10), 1.2)
	local b = em(o, x + s * 1, 0, Pier.T[3] + 3.4)
	b:caixa("Bancada", -4, 4, 0, 3, -1.2, 1.2, B.VIGA)
	b:caixa("Tampo", -4.3, 4.3, 3, 3.3, -1.5, 1.5, World.cinzaClaro)
	b:enfeite("Cuba", 1.4, 3.6, 3.3, 3.36, -0.9, 0.7, World.cinza)
	b:enfeite("Torneira", 2.4, 2.6, 3.3, 4.6, 0.8, 1, World.branco)
	b:enfeite("Peixe", -2.8, -0.4, 3.3, 3.7, -0.4, 0.3, World.azulClaro:Lerp(World.cinzaClaro, 0.5))
	b:enfeite("Peixe", -3.5, -2.8, 3.3, 3.75, -0.55, 0.45, World.azulClaro:Lerp(World.cinza, 0.4))
	b:ponto("limpar_peixe", 0, 3, 3.4, 0)
end

function Pier.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -Pier.FUNDO / 2))
	local m, t, loja = Pier.MEIA, Pier.T, Pier.LOJA
	local g = o:grupo("Estrutura")
	piso(g, -m, m, -14, t[3]) -- começa na calçada do balão, no fim da rua
	piso(g, -34, -m, -11, 0) -- da calçada direto para o deque da loja
	piso(g, t[1], t[2], t[3], t[4])
	piso(g, loja[1], -m, loja[2], loja[3])
	for z = -8, t[3] - 6, 15 do
		for _, x in { -m + 1, m - 1 } do
			estaca(g, x, z, -0.9)
		end
		if z % 30 == 7 then
			g:barra("Tirante", Vector3.new(-m + 1, -2, z), Vector3.new(m - 1, AGUA + 1, z), 0.4, 0.4, B.VIGA)
			g:barra("Tirante", Vector3.new(m - 1, -2, z), Vector3.new(-m + 1, AGUA + 1, z), 0.4, 0.4, B.VIGA)
		end
	end
	for _, x in { t[1] + 1, -17, 0, 17, t[2] - 1 } do
		for _, z in { t[3] + 1, t[3] + 18, t[4] - 17, t[4] - 1 } do
			estaca(g, x, z, -0.9)
		end
	end
	for _, x in { loja[1] + 1, -42, -26, -14 } do
		for _, z in { loja[2] + 1, 20, 38, loja[3] - 1 } do
			estaca(g, x, z, -0.9)
		end
	end

	-- guarda-corpo, com a abertura da escada dos barcos e a do deque da loja
	local e = Pier.ESCADA
	guarda(g, "z", m, 4, e[1])
	guarda(g, "z", m, e[2], t[3])
	guarda(g, "z", -m, loja[3], t[3])
	guarda(g, "x", loja[3], loja[1], -m)
	guarda(g, "z", loja[1], loja[2], loja[3])
	guarda(g, "x", t[3], t[1], -m)
	guarda(g, "x", t[3], m, t[2])
	guarda(g, "x", t[4], t[1], t[2])
	guarda(g, "z", t[1], t[3], t[4])
	guarda(g, "z", t[2], t[3], t[4])

	-- lugares de pescar dos dois lados e em volta do T
	local n = 0
	for z = 76, 256, 30 do
		for _, s in { -1, 1 } do
			if s == -1 or z + 4 < e[1] or z > e[2] + 4 then
				n += 1
				pesca(em(o, s * m, 0, z + (if s == 1 then 8 else 0), if s == 1 then -90 else 90), n)
			end
		end
	end
	for _, x in { -26, -13, 13, 26 } do
		n += 1
		pesca(em(o, x, 0, t[4], 180), n)
	end
	for _, z in { t[3] + 14, t[4] - 12 } do
		for _, s in { -1, 1 } do
			n += 1
			pesca(em(o, s * t[2], 0, z, if s == 1 then -90 else 90), n)
		end
	end

	-- lampiões, bancos, lixeiras e boias de salvamento, alternados
	for i = 0, 7 do
		local s = if i % 2 == 0 then 1 else -1
		local z = 30 + i * 32
		if s == 1 or z > loja[3] then
			B.lampiao(em(o, s * (m - 0.8), 0, z, s * 90), 11)
		end
		if z + 10 < t[3] and (s == -1 or z + 15 < e[1] or z > e[2]) then
			Moveis.bancoDePraca(em(o, -s * (m - 2), 0, z + 6, if s == 1 then 90 else -90))
		end
	end
	U.lixeiras(em(o, m - 1.8, 0, 12, 90))
	for _, z in { 90, 230 } do
		local f = em(o, m - 0.7, 2.4, z, 90)
		for i = 0, 7 do
			local a = i * math.pi / 4
			local x, y = math.cos(a) * 1.1, math.sin(a) * 1.1
			f:enfeite(
				"BoiaDeSalvamento",
				x - 0.45,
				x + 0.45,
				y - 0.45,
				y + 0.45,
				-0.3,
				0.1,
				if i % 2 == 0 then World.vermelho else B.BRANCO
			)
		end
	end

	-- escada até o flutuante, com os barcos amarrados
	local cais = o:grupo("Cais")
	local zc = (e[1] + e[2]) / 2
	local descida = cais:em(CFrame.new(m, 0, zc) * CFrame.Angles(0, math.pi / 2, 0))
	descida:lance(-3.4, 3.4, 0, 15.5, 0, AGUA + 1.4, nil, B.DEQUE)
	for _, x in { -3.6, 3.6 } do
		B.viga(descida, "Corrimao", Vector3.new(x, 3.2, 0), Vector3.new(x, AGUA + 4.6, 15.5), 0.3, 0.3, B.CLARA)
	end
	cais:caixa("Flutuante", m + 15.5, m + 25.5, AGUA - 0.6, AGUA + 1.4, zc - 24, zc + 24, B.DEQUE, TABUA)
	for _, z in { zc - 22, zc, zc + 22 } do
		cais:coluna("Estaca", m + 24.7, z, FUNDO_DO_MAR, AGUA + 5, 1.2, B.VIGA)
	end
	for i, z in { zc - 14, zc + 13 } do
		local cor = if i == 1 then World.azul else World.verde
		B.barco(em(cais, m + 29.5, AGUA - 0.5, z, 180 * (i - 1)), cor, B.BRANCO)
		cais:ponto("atracadouro", m + 20.5, AGUA + 4.4, z, -90)
	end

	pergola(o, -22, t[3] + 32, -1)
	pergola(o, 22, t[3] + 32, 1)
	Pier.farol(em(o, Pier.FAROL[1], 0, Pier.FAROL[2]))
	-- pórtico de madeira na entrada
	local p = em(o:grupo("Portico"), 0, 0, -6)
	for _, x in { -9, 9 } do
		B.poste(p, x, 0, -3, 15, 1.4)
		B.viga(p, "MaoFrancesa", Vector3.new(x, 9, 0), Vector3.new(x * 0.6, 13, 0), 0.6, 0.6, B.VIGA)
	end
	p:caixa("Verga", -12, 12, 13, 14.4, -0.7, 0.7, B.VIGA)
	p:caixa("Verga", -13.4, 13.4, 15, 15.9, -0.9, 0.9, B.VIGA)
	for _, s in { 0, 180 } do
		em(p, 0, 11.6, 0, s):letreiro("PÍER", 0, 0, -0.3, 8, 2.4, B.CLARA, B.VIGA)
	end
	for _, x in { -3, 3 } do
		p:enfeite("Corrente", x - 0.08, x + 0.08, 12.6, 13.2, -0.08, 0.08, World.preto)
	end
end

-- Pontos do piso aonde se tem de chegar a pé (coordenadas da obra, a partir da rua).
function Pier.alvos(): { [string]: Vector3 }
	local zc = (Pier.ESCADA[1] + Pier.ESCADA[2]) / 2
	return {
		meio = Vector3.new(0, 0, 130),
		ponta_sul = Vector3.new(29, 0, 316),
		ponta_norte = Vector3.new(-29, 0, 316),
		dentro_do_farol = Vector3.new(-4.2, 0, 294.8),
		mirante = Vector3.new(4.4, Pier.GALERIA, 305),
		cais = Vector3.new(29.5, AGUA + 1.4, zc),
		loja = Vector3.new(-14, 0, 30),
		pescar = Vector3.new(-7, 0, 76),
	}
end

return Pier
