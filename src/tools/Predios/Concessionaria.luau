--!strict
-- Concessionária Fusion (VOX-31, refeita em 24/12 a pedido do dono): salão de vidro alto, em
-- cima de um pódio de três degraus, com uma cobertura escura que sobe para um lado. Por dentro,
-- um saguão só, da altura de quase três andares: 4 carros populares à esquerda e 2 de luxo à
-- direita, com bastante espaço em volta, recepção e escada no meio. Atrás, contratos, banheiros,
-- copa e o estúdio de personalização; em cima, o mezanino com café, lounge e gerência. O carro
-- comprado sai pelo cubo de vidro da esquerda, que tem rampa até a rua.
--
-- Coordenadas: z = 0 na beira do lote (a rua em -Z), +z para os fundos; x = 0 no meio do
-- PRÉDIO, que fica C.MEIO studs à direita do meio do lote.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Carros = require(script.Parent.CarrosPecas)
local Elevador = require(script.Parent.Elevador)
local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Praca = require(script.Parent.PracaPecas)
local Q = require(script.Parent.MansaoPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local MARMORE = Enum.Material.Marble
local em = P.em

local C = {}

C.MEIO = 14
C.FUNDO_DO_LOTE = 72
C.PISO = 3
C.X = 70
C.Z0, C.Z1 = 28, 106
C.MURO = 86 -- parede entre o salão e as salas
C.MEZANINO = 76 -- beira do mezanino
C.ANDAR = 17 -- piso do mezanino
C.ALTO = 33 -- forro do salão
C.ALEM = { { -59, 90, 72, 110 } } -- o que passa dos fundos do lote (contado do meio do lote)
C.CALCADA = 13

local PISO, X, Z0, Z1, MURO = C.PISO, C.X, C.Z0, C.Z1, C.MURO
local MEZ, Y2, ALTO = C.MEZANINO, C.ANDAR, C.ALTO
local PRETO = World.preto:Lerp(World.cinza, 0.35)
local GRAFITE = World.cinza:Lerp(World.preto, 0.2)
local CLARO = World.quartzo:Lerp(World.branco, 0.35)
local OURO = World.latao
local LED = World.betula:Lerp(World.branco, 0.55)
local COURO = World.marrom

-- Carros em exposição: modelo, x, z, giro.
C.VITRINE = {
	{ "aurora", -54, 43, 28 },
	{ "pixel", -27, 43, 28 },
	{ "serrano", -54, 67, 28 },
	{ "rancho", -27, 67, 28 },
	{ "relampago", 29, 45, -30 },
	{ "imperador", 54, 63, -30 },
}

-- Placa inclinada, esticada em z: da ponta `a` até a `b` (x, y).
local function fita(
	o: Kit.Obra,
	nome: string,
	a: Vector2,
	b: Vector2,
	z0: number,
	z1: number,
	esp: number,
	cor: Color3,
	mat: Enum.Material?,
	colide: boolean?
)
	local d = Vector3.new(b.X - a.X, b.Y - a.Y, 0)
	local meio = Vector3.new((a.X + b.X) / 2, (a.Y + b.Y) / 2, (z0 + z1) / 2)
	local cf = CFrame.fromMatrix(meio, d.Unit, Vector3.new(0, 0, 1):Cross(d.Unit))
	Pecas.nova(o.pai, nome, Vector3.new(d.Magnitude, esp, z1 - z0), o.cf * cf, cor, mat or Mat.built, colide ~= false)
end

---------------------------------------------------------------------------------------------
-- Casco

local DOBRA =
	{ Vector2.new(-79, 0), Vector2.new(-73, 36), Vector2.new(-6, 34.8), Vector2.new(77, 48.6), Vector2.new(73, 0) }

-- FUSION em letras de relevo, de blocos: cada traço é { x0, x1, y0, y1 }, da esquerda para a
-- direita de quem olha da rua (por isso o x da obra vem trocado de sinal).
local LETRAS = {
	{ { 0, 1.1, 0, 5.4 }, { 1.1, 4.6, 4.3, 5.4 }, { 1.1, 3.8, 2.2, 3.3 } },
	{ { 0, 1.1, 0, 5.4 }, { 3.5, 4.6, 0, 5.4 }, { 1.1, 3.5, 0, 1.1 } },
	{
		{ 0, 4.6, 4.3, 5.4 },
		{ 0, 1.1, 2.15, 4.3 },
		{ 1.1, 4.6, 2.15, 3.25 },
		{ 3.5, 4.6, 0, 2.15 },
		{ 0, 3.5, 0, 1.1 },
	},
	{ { 0, 1.1, 0, 5.4 } },
	{ { 0, 1.1, 0, 5.4 }, { 3.5, 4.6, 0, 5.4 }, { 1.1, 3.5, 0, 1.1 }, { 1.1, 3.5, 4.3, 5.4 } },
	{ { 0, 1.1, 0, 5.4 }, { 3.5, 4.6, 0, 5.4 } },
}

local function nome(o: Kit.Obra)
	local g = o:grupo("LetreiroFusion")
	local x = 0
	for i, tracos in LETRAS do
		local largura = 0
		for _, t in tracos do
			largura = math.max(largura, t[2])
			g:enfeite("Letra", -x - t[2], -x - t[1], t[3], t[4], -0.7, 0, OURO)
			g:enfeite("Letra", -x - t[2] + 0.08, -x - t[1] - 0.08, t[3] + 0.08, t[4] - 0.08, -0.8, -0.7, LED, Mat.light)
		end
		if i == #LETRAS then
			-- a diagonal do N
			g:barra("Letra", Vector3.new(-x - 0.7, 4.9, -0.4), Vector3.new(-x - 3.9, 0.5, -0.4), 0.7, 1, LED)
		end
		x += largura + 1.6
	end
end

local function cobertura(o: Kit.Obra)
	local g = o:grupo("Cobertura")
	-- laje reta (forro do salão) e a coroa que cresce para a direita
	g:caixa("Laje", -X - 1, X + 1, ALTO, ALTO + 0.8, 19.5, Z1 + 1, PRETO)
	g:caixa("Coroa", -72, -6, ALTO + 0.8, ALTO + 1.4, 21, Z1, PRETO)
	local base, alto = ALTO + 0.8, 12.8
	Pecas.cunha(
		g.pai,
		"Coroa",
		Vector3.new(Z1 - 21, alto, 80),
		g.cf * CFrame.new(34, base + alto / 2, (21 + Z1) / 2) * CFrame.Angles(0, math.pi / 2, 0),
		PRETO,
		Mat.built,
		true
	)
	-- a fita: sobe do chão, corre por cima e desce do outro lado
	for i = 1, #DOBRA - 1 do
		local teto = i == 2 or i == 3
		local zf = if teto then Z1 + 1.6 else 31
		fita(g, "Fita", DOBRA[i], DOBRA[i + 1], 18.6, zf, 1.7, GRAFITE)
		fita(g, "Filete", DOBRA[i], DOBRA[i + 1], 18.4, 18.65, 0.4, LED, Mat.light, false)
	end
	for _, p in { DOBRA[2], DOBRA[3], DOBRA[4] } do
		local q = g:em(CFrame.new(p.X, p.Y, 0))
		q:disco("Quina", 0, 0, (18.6 + 31) / 2, 1.7, 12.4, GRAFITE)
	end
	-- forro de madeira do beiral e os pilares em V
	g:enfeite("Beiral", -X - 1, X + 1, ALTO - 0.15, ALTO, 19.5, Z0, World.carvalho, Mat.boardwalk)
	for _, x in { -52, -27, 27, 52 } do
		g:caixa("Sapata", x - 1, x + 1, PISO, PISO + 0.5, 20.8, 22.8, PRETO)
		for _, s in { -1, 1 } do
			g:barra("PilarEmV", Vector3.new(x, PISO, 21.8), Vector3.new(x + s * 5.4, ALTO, 21.8), 0.9, 0.9, GRAFITE)
		end
	end
	nome(g:em(CFrame.new(67, ALTO + 1.7, 20.9)))
	-- máquinas, escondidas atrás da coroa
	for i, x in { -56, -38, -20 } do
		local z = 84 + i % 2 * 6
		g:caixa("ArCondicionado", x - 3, x + 3, ALTO + 1.6, ALTO + 6, z - 2.4, z + 2.4, GRAFITE)
	end
	local noite = o:grupo("LuzDaFrente")
	for _, x in { -62, -40, -16, 16, 40, 62 } do
		local l = noite:enfeite("Lampada", x - 1.6, x + 1.6, ALTO - 0.3, ALTO - 0.15, 23.4, 24.4, LED)
		PatioPecas.luz(l, 34, 0.7)
	end
	for _, x in { -46, 46 } do
		PatioPecas.luz(noite:enfeite("Lampada", x - 14, x + 14, 1.2, 1.4, 19.85, 20.05, LED), 18, 0.5)
	end
	PatioPecas.noite(noite)
end

-- Vidro de vitrine: mais claro que o das janelas, para ver os carros da rua.
local function clarear(g: Kit.Obra)
	for _, p in g.pai:GetDescendants() do
		if p:IsA("BasePart") and p.Name == "Vidro" then
			p.Transparency = 0.78
			p.Color = World.vidro
		end
	end
end

local function casco(o: Kit.Obra)
	local g = o:grupo("Casco")
	g:caixa("Podio", -72, 72, -2.4, PISO - 0.1, 20, Z1 + 2, GRAFITE)
	g:caixa("Terraco", -72.4, 72.4, PISO - 0.5, PISO, 19.8, Z0 + 0.8, CLARO, MARMORE)
	g:caixa("Piso", -X, X, PISO - 0.2, PISO, Z0 + 0.8, Z1, CLARO, MARMORE)
	g:enfeite("Piso", 9, X - 1, PISO - 0.02, PISO + 0.03, Z0 + 0.9, MURO, PRETO).Reflectance = 0.06
	g:enfeite("Piso", -6, 6, PISO - 0.02, PISO + 0.03, Z0 + 0.9, 54, World.carvalho, Mat.boardwalk)
	for _, x in { -6.2, 6.2, 9 } do
		g:enfeite("Filete", x - 0.12, x + 0.12, PISO, PISO + 0.05, Z0 + 0.9, MURO, OURO)
	end
	g:lance(-15, 15, 13.8, 19.8, 0, PISO, -1, CLARO)
	-- frente e cantos de vidro, do chão ao forro
	local v = o:grupo("Vidros")
	local porta = { -5, 5, PISO, PISO + 10 }
	M.vidraca(v, "x", Z0 + 0.4, { -X + 0.6, X - 0.6, PISO, ALTO }, 11.6, { porta })
	M.portaDeVidro(v, "x", Z0 + 0.4, porta)
	M.vidraca(v, "z", -X + 0.4, { Z0 + 0.8, 39.6, PISO, ALTO }, 11)
	M.vidraca(v, "z", X - 0.4, { Z0 + 0.8, 64, PISO, ALTO }, 11.7)
	clarear(v)
	v:enfeite("Travessa", -X + 0.6, X - 0.6, Y2 - 0.3, Y2 + 0.3, Z0, Z0 + 0.8, PRETO)
	-- pórtico dourado da entrada
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 6.4, 7.6)
		g:caixa("Portico", a, b, PISO, PISO + 13.4, Z0 - 3, Z0 + 1, PRETO)
		local c, d = P.lados(s, 6.3, 6.42)
		g:enfeite("Filete", c, d, PISO, PISO + 12, Z0 - 3.05, Z0 - 2.8, LED, Mat.light)
	end
	g:caixa("Portico", -7.6, 7.6, PISO + 12, PISO + 13.4, Z0 - 3, Z0 + 1, PRETO)
	-- paredes cegas: laterais do fundo e o fundo
	local entrega = { 51, 58, PISO, PISO + 9 }
	g:parede("z", -X + 0.5, 39.6, Z1 - 1, PISO, ALTO, 1, GRAFITE, { entrega }, CLARO)
	M.portaDeVidro(g, "z", -X + 0.5, entrega)
	g:parede("z", X - 0.5, 64, Z1 - 1, PISO, ALTO, 1, PRETO, nil, GRAFITE)
	local saida = { -7.4, -3, PISO, PISO + 8.4 }
	local altas: { Kit.Vao } = { { -64, -28, Y2 + 2.4, Y2 + 11 }, { 34, 64, Y2 + 2.4, Y2 + 11 } }
	local furos: { Kit.Vao } = { saida, altas[1], altas[2] }
	for _, x in { -61, -46, 32, 47, 60 } do
		local w = { x - 3, x + 3, PISO + 7, PISO + 10.4 }
		table.insert(furos, w)
		M.vidraca(g, "x", Z1 - 0.5, w, 3)
	end
	g:parede("x", Z1 - 0.5, -X, X, PISO, ALTO, 1, CLARO, furos, GRAFITE)
	for _, w in altas do
		M.vidraca(g, "x", Z1 - 0.5, w, 6)
	end
	M.porta(g, "x", Z1 - 0.5, saida, true)
	g:lance(-9, -1.4, 110, Z1 + 2, 0, PISO, -1, GRAFITE)
end

---------------------------------------------------------------------------------------------
-- Salão

-- Totem alto ao lado do carro: modelo e tipo. O preço entra com o módulo de veículos.
local function totem(o: Kit.Obra, ficha: Carros.Ficha)
	o:caixa("Totem", -2.2, 2.2, 0, 0.3, -0.8, 0.8, OURO)
	o:caixa("Totem", -2, 2, 0.3, 6.8, -0.25, 0.25, PRETO)
	o:enfeite("Filete", -2.02, 2.02, 1.2, 1.3, -0.3, 0.3, LED, Mat.light)
	-- dos dois lados: dá para ler de quem chega e de quem já está em volta do carro
	for _, lado in { o, em(o, 0, 0, 0, 180) } do
		lado:letreiro(ficha.nome, 0, 5.5, -0.25, 3.9, 1.7, PRETO, World.quartzo).Name = "NomeDoCarro"
		lado:letreiro(ficha.tipo, 0, 3.9, -0.25, 3.6, 1.1, PRETO, World.betula).Name = "TipoDoCarro"
	end
end

local function exposicao(o: Kit.Obra)
	local g = o:grupo("Exposicao")
	for i, v in C.VITRINE do
		local modelo, x, z, giro = v[1] :: string, v[2] :: number, v[3] :: number, v[4] :: number
		local ficha = Carros.FICHAS[modelo]
		local luxo = ficha.classe == "luxo"
		local c = em(g, x, PISO, z)
		local y = 0.06
		if luxo then
			c:coluna("Plataforma", 0, 0, 0, 0.8, 22, GRAFITE)
			c:coluna("Plataforma", 0, 0, 0.8, 0.84, 20.4, PRETO, false).Reflectance = 0.08
			P.anel(c, 11.05, 0.08, 0.2, 0.2, 28, LED, Mat.light)
			P.anel(c, 10.6, 0.8, 0.08, 0.3, 28, OURO)
			y = 0.84
		else
			c:coluna("Disco", 0, 0, 0, 0.05, 20, World.cinzaClaro:Lerp(World.branco, 0.45), false)
			P.anel(c, 10.1, 0, 0.09, 0.22, 28, LED, Mat.light)
		end
		Carros.carro(em(g, x, PISO + y, z, giro), modelo)
		-- aro de luz pendurado em cima do carro
		local aro = em(g, x, 0, z)
		local ya = PISO + 16
		P.anel(aro, 7.4, ya, 0.5, 0.5, 20, if luxo then OURO else World.quartzo)
		P.anel(aro, 7.4, ya - 0.1, 0.12, 0.36, 20, LED, Mat.light)
		for k = 0, 2 do
			local a = k * math.pi * 2 / 3 + 0.4
			local dx, dz = math.cos(a) * 7.4, math.sin(a) * 7.4
			aro:enfeite("Cabo", dx - 0.05, dx + 0.05, ya, ALTO, dz - 0.05, dz + 0.05, PRETO)
		end
		aro:luminaria(0, ya + 0.2, 0, 1.6, 1.6, 30, 0.42, true)
		aro:enfeite("Cabo", -0.05, 0.05, ya, ALTO, -0.05, 0.05, PRETO)
		local lado = if luxo then -1 else 1
		totem(em(g, x, 0, z, giro):em(CFrame.new(lado * 9.6, PISO, -7.4)), ficha)
		local p = em(g, x, 0, z, giro):ponto("exposicao_de_carro", lado * 9.6, PISO + 3, -11, 180)
		p:SetAttribute("numero", i)
		p:SetAttribute("classe", ficha.classe)
		p:SetAttribute("modelo", modelo)
	end
end

local function forro(o: Kit.Obra)
	local g = o:grupo("Forro")
	-- linhas de luz em diagonal no forro escuro
	for i = 0, 7 do
		local l =
			g:em(CFrame.new(-58 + i * 16.5, ALTO, 52) * CFrame.Angles(0, math.rad(if i % 2 == 0 then 24 else -18), 0))
		l:enfeite("LinhaDeLuz", -0.22, 0.22, -0.12, 0, -20, 20, LED, Mat.light)
	end
	-- três aros grandes, um dentro do outro, sobre a recepção
	for i, r in { 9, 6.4, 3.8 } do
		local t = g:em(CFrame.new(0, 25.6 - i * 1.7, 42) * CFrame.Angles(math.rad(7 - i * 5), 0, math.rad(i * 6 - 11)))
		P.anel(t, r, 0, 0.6, 0.5, 24, OURO)
		P.anel(t, r, -0.12, 0.14, 0.36, 24, LED, Mat.light)
	end
	for k = 0, 3 do
		local a = k * math.pi / 2 + 0.6
		local dx, dz = math.cos(a) * 8.6, 42 + math.sin(a) * 8.6
		g:enfeite("Cabo", dx - 0.05, dx + 0.05, 24.4, ALTO, dz - 0.05, dz + 0.05, OURO)
	end
	g:luminaria(0, 21, 42, 1, 1, 34, 0.45)
	-- luz embaixo do mezanino
	for _, x in { -56, -32, -14, 14, 32, 56 } do
		g:luminaria(x, Y2 - 1, 81, 9, 0.6, 22, 0.32, true)
	end
end

local function recepcao(o: Kit.Obra)
	local g = o:grupo("Recepcao")
	-- balcão em três faces, mármore branco com base iluminada
	for _, s in { -1, 0, 1 } do
		local b = g:em(CFrame.new(s * 5.3, PISO, 44 + math.abs(s) * 1.05) * CFrame.Angles(0, math.rad(-s * 28), 0))
		b:caixa("Balcao", -3, 3, 0.4, 3.5, -0.9, 0.9, CLARO, MARMORE)
		b:enfeite("Filete", -2.9, 2.9, 0.15, 0.4, -0.8, 0.8, LED, Mat.light)
		b:caixa("Tampo", -3.1, 3.1, 3.5, 3.75, -1.1, 1.2, PRETO)
		b:enfeite("Friso", -3, 3, 2.7, 2.85, -0.96, -0.9, OURO)
		if s ~= 0 then
			b:enfeite("Tela", -1, 1, 4.4, 5.8, 0.4, 0.55, PRETO)
			b:enfeite("Tela", -0.15, 0.15, 3.75, 4.5, 0.4, 0.6, World.cinza)
			b:ponto("venda_de_carro", 0, 3, -4, 180)
			Moveis.cadeira(em(b, 0, 0, 3, 0), COURO)
		end
	end
end

-- Escada do salão ao mezanino, com guarda de vidro inclinada.
local function escada(o: Kit.Obra)
	local g = o:grupo("Escada")
	local z0, z1 = 53, MEZ
	g:lance(-4.6, 4.6, z0, z1, PISO, Y2, nil, CLARO, PRETO)
	for _, s in { -1, 1 } do
		local x = s * 4.9
		g:barra("Longarina", Vector3.new(x, PISO + 0.2, z0), Vector3.new(x, Y2 - 0.4, z1), 0.4, 1.8, PRETO)
		g:barra("Corrimao", Vector3.new(x, PISO + 3.8, z0), Vector3.new(x, Y2 + 3.4, z1), 0.35, 0.35, OURO)
		for i = 0, 7 do
			local t = i / 7
			local z, y = z0 + (z1 - z0) * t, PISO + (Y2 - PISO) * t
			g:enfeite("Balaustre", x - 0.1, x + 0.1, y, y + 3.7 - 0.2 * t, z - 0.1, z + 0.1, OURO)
		end
	end
end

local function mezanino(o: Kit.Obra)
	local g = o:grupo("Mezanino")
	g:caixa("Laje", -X + 1, X - 1, Y2 - 1, Y2 - 0.1, MEZ, Z1 - 1, PRETO)
	g:caixa("Piso", -X + 1, X - 1, Y2 - 0.1, Y2, MEZ, Z1 - 1, World.carvalho, Mat.boardwalk)
	g:enfeite("Filete", -X + 1, X - 1, Y2 - 0.9, Y2 - 0.65, MEZ - 0.12, MEZ, LED, Mat.light)
	g:guarda("x", MEZ + 0.4, -X + 1, -4.9, Y2, OURO)
	g:guarda("x", MEZ + 0.4, 4.9, X - 1, Y2, OURO)
	for _, x in { -44, -17, 17, 44 } do
		g:coluna("Pilar", x, MEZ + 2, PISO, Y2 - 1, 1.5, PRETO)
		g:coluna("Pilar", x, MEZ + 2, Y2, ALTO, 1.1, PRETO)
	end
	Elevador.construir(em(g, -14, 0, MURO + Elevador.FUNDO / 2), "Fusion", {
		{ nome = "Salão", sigla = "T", y = PISO, teto = Y2 - 1 },
		{ nome = "Mezanino", sigla = "2", y = Y2, teto = ALTO },
	}, GRAFITE)
	-- café à esquerda
	M.balcaoDeBar(em(g, -48, Y2, 97), 20, 7, PRETO, CLARO)
	M.garrafas(em(g, -48, Y2, Z1 - 2.2), 18, 6.6)
	for i, x in { -61, -46, -31 } do
		Moveis.tapete(em(g, x, Y2, 84), 10, 8, World.cinza)
		Moveis.mesaDeCentro(em(g, x, Y2, 84), 3, 2)
		M.poltrona(em(g, x - 3.8, Y2, 84, -90), if i == 2 then World.cinzaClaro else COURO)
		M.poltrona(em(g, x + 3.8, Y2, 84, 90), if i == 2 then World.cinzaClaro else COURO)
	end
	M.jardineira(em(g, -22, Y2, 102), 3, 1.8, 6)
	-- lounge com vista para os carros de luxo
	Moveis.tapete(em(g, 24, Y2, 90), 16, 14, World.cinza)
	Moveis.sofa(em(g, 24, Y2, 98.6), 12, COURO)
	Moveis.mesaDeCentro(em(g, 24, Y2, 91.4), 5, 3)
	M.poltrona(em(g, 17.4, Y2, 90, -90), World.cinzaClaro)
	M.poltrona(em(g, 30.6, Y2, 90, 90), World.cinzaClaro)
	Moveis.quadro(em(g, 24, Y2, Z1 - 1), 6.4, 10, 5, 2)
	M.jardineira(em(g, 13, Y2, 102), 3, 1.8, 6)
	-- gerência, toda de vidro
	local porta = { 40, 45, Y2, Y2 + 8.6 }
	M.vidraca(g, "x", 87, { 37, X - 1, Y2, Y2 + 11 }, 6.4, { porta })
	M.portaDeVidro(g, "x", 87, porta)
	M.vidraca(g, "z", 37, { 87, Z1 - 1, Y2, Y2 + 11 }, 6)
	g:caixa("Teto", 36.6, X - 1, Y2 + 11, Y2 + 11.6, 86.6, Z1 - 1, PRETO)
	Moveis.tapete(em(g, 54, Y2, 96), 18, 12, World.cinzaClaro)
	Moveis.escrivaninha(em(g, 54, Y2, 98), 10, World.abeto)
	Moveis.cadeira(em(g, 54, Y2, 101, 0), COURO)
	for _, x in { 51.6, 56.4 } do
		Moveis.cadeira(em(g, x, Y2, 94, 180), PRETO)
	end
	Moveis.estante(em(g, X - 1.8, Y2, 97, 90), 9, 8, World.abeto)
	Moveis.planta(em(g, 40, Y2, 102.4), 6)
	g:ponto("gerencia_da_concessionaria", 54, Y2 + 3, 92.4, 180)
	g:luminaria(54, Y2 + 11, 96, 9, 0.8, 24, 0.4)
	for _, x in { -58, -38, -14, 24 } do
		g:luminaria(x, Y2 + 12.6, 92, 8, 0.6, 28, 0.34)
		for _, s in { -3.6, 3.6 } do
			g:enfeite("Cabo", x + s - 0.05, x + s + 0.05, Y2 + 12.6, ALTO, 91.95, 92.05, PRETO)
		end
	end
end

---------------------------------------------------------------------------------------------
-- Salas do térreo

local function salas(o: Kit.Obra)
	local g = o:grupo("Salas")
	local teto = Y2 - 1
	local contratos, wcs =
		{ -48, -42, PISO, PISO + 9 }, { { -34.6, -31, PISO, PISO + 8.4 }, { -25.6, -22, PISO, PISO + 8.4 } }
	local corredor, copa = { -8.4, -2, PISO, PISO + 9 }, { 5, 9, PISO, PISO + 8.4 }
	local vidroA, vidroB = { -67, -40, PISO, PISO + 10 }, { 22, 67, PISO, PISO + 10 }
	local estudio = { 38, 46, PISO, PISO + 9 }
	g:parede("x", MURO, -X + 1, -18, PISO, teto, 0.6, CLARO, { vidroA, wcs[1], wcs[2] }, CLARO)
	g:parede("x", MURO, -10, X - 1, PISO, teto, 0.6, PRETO, { corredor, copa, vidroB }, CLARO)
	M.vidraca(g, "x", MURO, vidroA, 5.4, { contratos })
	M.portaDeVidro(g, "x", MURO, contratos)
	M.vidraca(g, "x", MURO, vidroB, 5.6, { estudio })
	M.portaDeVidro(g, "x", MURO, estudio)
	M.porta(g, "x", MURO, wcs[1])
	M.porta(g, "x", MURO, wcs[2])
	M.porta(g, "x", MURO, copa)
	for _, x in { -38, -29, -19, 1, 20 } do
		g:parede("z", x, MURO + 0.3, Z1 - 1, PISO, teto, 0.5, CLARO)
	end
	g:parede("x", MURO + Elevador.FUNDO + 0.3, -18.7, -10, PISO, teto, 0.5, CLARO)
	g:parede("z", -9.9, MURO + 0.3, Z1 - 1, PISO, teto, 0.4, CLARO)
	-- contratos: três mesas
	for i, x in { -62, -52, -42.4 } do
		Moveis.escrivaninha(em(g, x, PISO, 98.4), 6.6, World.abeto)
		Moveis.cadeira(em(g, x, PISO, 101.4, 0), COURO)
		for _, s in { -1.6, 1.6 } do
			Moveis.cadeira(em(g, x + s, PISO, 94.6, 180), PRETO)
		end
		g:ponto("contrato_de_carro", x, PISO + 3, 92.6, 180):SetAttribute("numero", i)
	end
	Moveis.planta(em(g, -67, PISO, 89), 6)
	g:luminaria(-60, teto, 95, 10, 0.8, 24, 0.36, true)
	g:luminaria(-46, teto, 95, 10, 0.8, 24, 0.36, true)
	-- banheiros
	for i, x in { -33.5, -24 } do
		H.pia(em(g, x + 3.4, PISO, 95, 90))
		g:caixa("Vaso", x - 3.2, x - 1.2, PISO, PISO + 1.6, 101.4, 103.8, World.branco)
		g:caixa("Vaso", x - 3.2, x - 1.2, PISO + 1.6, PISO + 3.4, 103.8, 104.8, World.branco)
		g:parede("z", x + 0.4, 99, Z1 - 1, PISO, PISO + 7, 0.3, if i == 1 then GRAFITE else COURO)
		g:luminaria(x, teto, 95, 5, 0.8, 18, 0.34, true)
	end
	-- corredor de serviço e copa
	g:luminaria(-5, teto, 96, 1, 9, 18, 0.32, true)
	Q.cozinha(em(g, 10.5, PISO, Z1 - 1.4), 12, PRETO)
	H.mesaRedonda(em(g, 13.6, PISO, 94), CLARO)
	g:luminaria(10, teto, 95, 8, 0.8, 22, 0.34, true)
	-- estúdio Fusion: cores, rodas e couros para escolher
	local cores = {
		World.vermelho,
		World.laranja,
		World.amarelo,
		World.verde,
		World.ciano,
		World.azul,
		World.preto,
		World.branco,
	}
	for i, cor in cores do
		local x = 22.4 + i * 2.3
		local capo = g:em(CFrame.new(x, PISO + 6, Z1 - 1.6) * CFrame.Angles(math.rad(-8), 0, 0))
		capo:enfeite("Amostra", -0.95, 0.95, -2.6, 2.6, -0.2, 0.1, cor).Reflectance = 0.08
	end
	g:enfeite("Filete", 23.2, 42.4, PISO + 2.9, PISO + 3.05, Z1 - 1.8, Z1 - 1, LED, Mat.light)
	for i = 0, 5 do
		local cf = g.cf * CFrame.new(46.6 + i * 3.6, PISO + 6, Z1 - 1.5) * CFrame.Angles(0, math.pi / 2, 0)
		local aro = if i % 3 == 0 then OURO elseif i % 3 == 1 then World.quartzo else World.cinza
		Pecas.cilindro(g.pai, "Roda", 3.1, 0.7, cf, PRETO, Mat.built, false)
		Pecas.cilindro(g.pai, "Roda", 2.3, 0.8, cf, aro, Mat.built, false)
		Pecas.cilindro(g.pai, "Roda", 0.7, 0.9, cf, PRETO, Mat.built, false)
	end
	g:caixa("Mesa", 30, 42, PISO, PISO + 3, 95.4, 98.8, PRETO)
	g:caixa("Mesa", 29.8, 42.2, PISO + 3, PISO + 3.2, 95.2, 99, CLARO, MARMORE)
	for i, cor in { COURO, PRETO, World.arenito, World.vermelho, World.cinzaClaro } do
		g:enfeite("Couro", 29.4 + i * 2.1, 31.1 + i * 2.1, PISO + 3.2, PISO + 3.4, 96, 98.2, cor)
	end
	Moveis.sofa(em(g, X - 2.6, PISO, 96, 90), 10, COURO)
	Moveis.mesaDeCentro(em(g, 61.6, PISO, 96), 3, 5)
	M.jardineira(em(g, 23.4, PISO, 90), 2.8, 1.8, 5)
	for _, x in { 30, 44, 58 } do
		g:luminaria(x, teto, 96, 8, 0.8, 24, 0.36, true)
	end
end

-- Detalhes do salão: ripado iluminado atrás dos carros de luxo, bancos e vasos.
local function ambiente(o: Kit.Obra)
	local g = o:grupo("Ambiente")
	for i = 0, 9 do
		local z = 65.4 + i * 1.05
		g:enfeite("Ripa", X - 1.5, X - 1, PISO, ALTO, z, z + 0.6, World.abeto, Mat.boardwalk)
	end
	for i = 0, 11 do
		local z = 60 + i * 1.3
		g:enfeite("Ripa", -X + 1, -X + 1.4, PISO, ALTO, z, z + 0.7, World.carvalho, Mat.boardwalk)
	end
	for _, q in { { -10.6, 32.6 }, { 10.6, 32.6 }, { -65, 80.6 }, { 65, 80.6 }, { -65.6, 32.6 }, { 65.6, 32.6 } } do
		M.jardineira(em(g, q[1], PISO, q[2]), 3, 2, 6.4)
	end
	for _, q in { { -11.4, 56 }, { 11.4, 60 } } do
		g:caixa("Banco", q[1] - 1.3, q[1] + 1.3, PISO, PISO + 1.6, q[2] - 5, q[2] + 5, PRETO)
		g:caixa("Banco", q[1] - 1.4, q[1] + 1.4, PISO + 1.6, PISO + 2, q[2] - 5.1, q[2] + 5.1, COURO)
	end
end

---------------------------------------------------------------------------------------------
-- Cubo de entrega (x -98 a -70) e o lado de fora

local EX0, EX1, EZ0, EZ1 = -98, -X, 40, 68
local EM = -86 -- meio da saída de carros

local function entrega(o: Kit.Obra)
	local g = o:grupo("CuboDeEntrega")
	local alto = PISO + 15
	g:caixa("Podio", EX0 - 1, EX1 - 2, -2.4, PISO - 0.1, EZ0, EZ1 + 1, GRAFITE)
	g:caixa("Piso", EX0 - 1, EX1, PISO - 0.1, PISO, EZ0, EZ1 + 1, PRETO)
	local v = g:grupo("Vidros")
	local saida = { EM - 6.4, EM + 6.4, PISO, PISO + 11 }
	M.vidraca(v, "x", EZ0 + 0.4, { EX0, EX1, PISO, alto }, 7, { saida })
	M.vidraca(v, "z", EX0 + 0.2, { EZ0 + 0.4, EZ1, PISO, alto }, 7)
	clarear(v)
	g:parede("x", EZ1 + 0.4, EX0, EX1, PISO, alto, 0.8, World.abeto, nil, GRAFITE)
	g:caixa("Teto", EX0 - 1.2, EX1, alto, alto + 1.2, EZ0 - 2, EZ1 + 1.2, GRAFITE)
	g:enfeite("Filete", EX0 - 1.2, EX1, alto + 0.4, alto + 0.7, EZ0 - 2.15, EZ0 - 2, LED, Mat.light)
	-- pórticos de luz e o disco onde o carro aparece
	for _, z in { 46, 54, 62 } do
		g:enfeite("Portico", EM - 8.4, EM - 8, PISO, alto - 1.6, z - 0.2, z + 0.2, LED, Mat.light)
		g:enfeite("Portico", EM + 8, EM + 8.4, PISO, alto - 1.6, z - 0.2, z + 0.2, LED, Mat.light)
		g:enfeite("Portico", EM - 8.4, EM + 8.4, alto - 2, alto - 1.6, z - 0.2, z + 0.2, LED, Mat.light)
	end
	local d = em(g, EM, PISO, 54)
	d:coluna("Disco", 0, 0, 0, 0.06, 20, GRAFITE, false)
	P.anel(d, 9.8, 0, 0.1, 0.25, 28, OURO)
	g:luminaria(EM, alto, 54, 5, 5, 30, 0.45, true)
	g:ponto("entrega_de_carro", EM, PISO + 3, 54, 0)
	-- rampa e caminho até a rua
	Pecas.cunha(
		g.pai,
		"Rampa",
		Vector3.new(12.8, PISO, 14),
		g.cf * CFrame.new(EM, PISO / 2, EZ0 - 7),
		World.cinza,
		Mat.street,
		true
	)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 6.4, 7)
		g:caixa("Guia", EM + a, EM + b, -0.6, 0.4, 0, EZ0, CLARO)
		g:barra(
			"Guia",
			Vector3.new(EM + s * 6.7, 0.4, EZ0 - 14),
			Vector3.new(EM + s * 6.7, PISO + 0.4, EZ0),
			0.6,
			0.6,
			CLARO
		)
	end
	g:caixa("Asfalto", EM - 6.4, EM + 6.4, -1, 0.03, 0, EZ0, World.cinza, Mat.street)
	PatioPecas.entrada(em(g, EM, 0, 0), 6.4, C.CALCADA)
end

local function frente(o: Kit.Obra)
	local g = o:grupo("Frente")
	-- por baixo da calçada curva, para não sobrar grama
	g:caixa("Calcada", -104, 76, -1.4, -0.04, -6.5, 0.4, World.cinzaClaro, Mat.sidewalk)
	g:caixa("Passeio", -79, 76, -1, 0.02, 0, 20, World.cinzaClaro:Lerp(World.branco, 0.25), Mat.sidewalk)
	g:enfeite("Passadeira", -15, 15, 0.02, 0.05, 0, 13.8, CLARO, MARMORE)
	-- espelhos d'água dos dois lados da escada
	for _, s in { -1, 1 } do
		local x0, x1 = P.lados(s, 18, 68)
		g:caixa("Borda", x0, x1, 0, 0.9, 3, 17, PRETO)
		g:enfeite("Agua", x0 + 0.7, x1 - 0.7, 0.86, 0.96, 3.7, 16.3, World.ciano:Lerp(World.azulClaro, 0.6), Mat.glass)
		for i = 0, 3 do
			local x = s * (25 + i * 12)
			g:caixa("Ilha", x - 1.6, x + 1.6, 0.9, 1.4, 8.4, 11.6, CLARO)
			if i % 2 == 0 then
				M.jardineira(em(g, x, 1.4, 10), 2.4, 1.2, 4.6)
			else
				g:enfeite("Jato", x - 0.18, x + 0.18, 1.4, 4.6, 9.82, 10.18, World.vidro, Mat.glass)
				g:enfeite("Jato", x - 0.5, x + 0.5, 1.4, 1.8, 9.5, 10.5, World.quartzo, Mat.glass)
			end
		end
	end
	-- jardins das laterais e dos fundos
	PatioPecas.gramado(g, -104, EM - 7, 0.4, 72)
	PatioPecas.gramado(g, EM + 7, -72.6, 20.4, EZ0)
	PatioPecas.gramado(g, EM - 7, -72.2, EZ1 + 1.2, 72)
	PatioPecas.gramado(g, 72.4, 76, 20.4, 110)
	PatioPecas.gramado(g, -73, -9.4, Z1 + 2, 110)
	PatioPecas.gramado(g, -1, 72.4, Z1 + 2, 110)
	for i = 0, 3 do
		Praca.frondosa(em(g, -101, 0.3, 9 + i * 18, i * 50), 12 + i % 2 * 3, 6, World.folha)
	end
	PatioPecas.cerca(g, 74.4, 75.6, 21, 109)
	PatioPecas.cerca(g, -103.6, -102.6, 1, 71.4)
end

-- Aonde se chega a pé (Andar.perdidos), nas coordenadas do prédio.
function C.alvos(): { [string]: Vector3 }
	local lista = {
		recepcao = Vector3.new(0, PISO, 38),
		atras_do_balcao = Vector3.new(0, PISO, 47.6),
		contratos = Vector3.new(-57, PISO, 92),
		banheiro = Vector3.new(-33, PISO, 91),
		banheiro_2 = Vector3.new(-24, PISO, 91),
		copa = Vector3.new(7, PISO, 91),
		estudio = Vector3.new(48, PISO, 92),
		fundos = Vector3.new(-5, PISO, 100),
		mezanino = Vector3.new(0, Y2, 82),
		cafe = Vector3.new(-48, Y2, 91),
		lounge = Vector3.new(24, Y2, 86),
		gerencia = Vector3.new(46, Y2, 91),
		entrega = Vector3.new(-86, PISO, 54),
		rampa = Vector3.new(-86, 0.03, 12),
	}
	-- quatro lados de cada carro
	for _, v in C.VITRINE do
		local x, z = v[2] :: number, v[3] :: number
		for i, d in { { 12.6, 0 }, { -12.6, 0 }, { 0, 12.6 }, { 0, -12.6 } } do
			lista[`{v[1]}_{i}`] = Vector3.new(x + d[1], PISO, z + d[2])
		end
	end
	return lista
end

function C.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(C.MEIO, 0, -C.FUNDO_DO_LOTE / 2))
	casco(o)
	cobertura(o)
	exposicao(o)
	forro(o)
	recepcao(o)
	escada(o)
	mezanino(o)
	salas(o)
	clarear(o)
	ambiente(o)
	entrega(o)
	frente(o)
end

return C
