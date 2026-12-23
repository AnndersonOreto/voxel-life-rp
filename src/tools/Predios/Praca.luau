--!strict
-- Praça central (VOX-29): a quadra em frente à Prefeitura, onde o jogador nasce. O spawn fica
-- numa ilha redonda no meio do espelho d'água, com quatro passagens; em volta, passeio,
-- jardins, palco, quiosques, xadrez e pista de skate; ao norte, o estacionamento.
--
-- Coordenadas da obra: z negativo = sul (Avenida Central e Prefeitura), z positivo = norte
-- (Rua Norte), x positivo = oeste (Agência de Empregos), x negativo = leste (Faculdade).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.PracaPecas)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Patio = require(script.Parent.PracaEstacionamento)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local GRAMA = Enum.Material.Grass
local em, lados = P.em, P.lados

local Praca = {}

Praca.LARGURA, Praca.FUNDO = 230, 185
Praca.SPAWNS = 8

local MX, SUL = 119.8, -96.6 -- até a calçada das ruas
local MEIO = -22 -- z do meio da ilha do spawn
local ILHA, BORDA, PASSEIO, FLORES = 22, 30, 42, 46 -- raios
local PISO = World.arenito:Lerp(World.quartzo, 0.45)
local PISO_ESCURO = World.arenito:Lerp(World.cinza, 0.35)
local TOPO = 0.02 -- altura do passeio

-- a obra vai um pouco além do lote (até as calçadas)
Praca.ALEM = { { -121, 121, -98, 98 } }

-- Arco em volta da ilha: de a0 a a1 graus (0 = sul, 90 = leste, 180 = norte, 270 = oeste).
local function arco(
	o: Kit.Obra,
	nome: string,
	a0: number,
	a1: number,
	r0: number,
	r1: number,
	y0: number,
	y1: number,
	cor: Color3,
	mat: Enum.Material?,
	colide: boolean?
)
	local n = math.max(1, math.floor((a1 - a0) / 8 + 0.5))
	local da = (a1 - a0) / n
	for i = 0, n - 1 do
		-- topos um tico diferentes: as pontas se sobrepõem e não podem piscar
		local y = y1 + i % 2 * 0.012
		P.setor(o, nome, 0, math.rad(a0 + (i + 0.5) * da), math.rad(da), r0, r1, y0, y, cor, mat, colide)
	end
end

-- Peça a `r` studs do meio da ilha, no ângulo dado, virada para o meio.
local function naRoda(o: Kit.Obra, graus: number, r: number, y: number): Kit.Obra
	return o:em(CFrame.Angles(0, math.rad(graus), 0) * CFrame.new(0, y, -r) * CFrame.Angles(0, math.pi, 0))
end

local function chao(o: Kit.Obra)
	o:caixa("Chao", -MX, MX, -1.2, -0.04, SUL, Patio.Z0, PISO, Mat.plaza)
	-- as quatro alamedas, em cor mais clara
	o:enfeite("Alameda", -5, 5, -0.04, 0, SUL, MEIO - PASSEIO + 1, World.quartzo, Mat.plaza)
	for _, s in { -1, 1 } do
		local a, b = lados(s, PASSEIO - 1, MX)
		o:enfeite("Alameda", a, b, -0.04, 0, MEIO - 3.6, MEIO + 3.6, World.quartzo, Mat.plaza)
	end
	o:enfeite("Alameda", -MX, MX, -0.04, 0, 33, 36.6, World.quartzo, Mat.plaza)
end

---------------------------------------------------------------------------------------------
-- Ilha do spawn

local function rosaDosVentos(o: Kit.Obra)
	local y = 0.14
	local function ponta(graus: number, r: number, base: number, clara: Color3, escura: Color3)
		local a = math.rad(graus)
		local f = Vector3.new(-math.sin(a), 0, -math.cos(a))
		local l = Vector3.new(-f.Z, 0, f.X)
		local function v(p: Vector3): Vector3
			return o.cf:PointToWorldSpace(p + Vector3.new(0, y + (if r > 7 then 0.02 else 0), 0))
		end
		local d = f * base
		Pecas.triangulo(o.pai, "RosaDosVentos", v(Vector3.zero), v(d + l * base), v(f * r), 0.06, clara, Mat.built)
		Pecas.triangulo(o.pai, "RosaDosVentos", v(Vector3.zero), v(d - l * base), v(f * r), 0.06, escura, Mat.built)
	end
	for i = 0, 3 do
		ponta(45 + i * 90, 6.4, 1.5, World.lima, World.verde)
	end
	for i = 0, 3 do
		ponta(i * 90, 9.4, 1.6, World.branco, C.GRAFITE)
	end
	P.anel(o, 10.4, 0.08, 0.05, 0.5, 32, World.verde)
end

local function spawns(o: Kit.Obra)
	for i = 0, Praca.SPAWNS - 1 do
		local a = (i + 0.5) * 2 * math.pi / Praca.SPAWNS
		local s = Instance.new("SpawnLocation")
		s.Name = "Spawn"
		s.Size = Vector3.new(4, 0.4, 4)
		-- todos virados para a Prefeitura
		s.CFrame = o.cf * CFrame.new(math.sin(a) * 14.6, 0.1, math.cos(a) * 14.6)
		s.Anchored = true
		s.CanCollide = false
		s.CanTouch = false
		s.CanQuery = false
		s.CastShadow = false
		s.Transparency = 1
		s.Neutral = true
		s.AllowTeamChangeOnTouch = false
		s.Duration = 0
		s.Parent = o.pai
	end
end

local function ilha(o: Kit.Obra)
	local d = o:coluna("Passeio", 0, 0, -0.8, TOPO, PASSEIO * 2 + 1, PISO_ESCURO)
	d.Material = Mat.plaza
	local c = o:coluna("Ilha", 0, 0, -0.8, 0.08, ILHA * 2, World.quartzo)
	c.Material = Mat.plaza
	P.anel(o, ILHA - 1.4, 0.08, 0.05, 0.9, 40, World.terracota)
	P.anel(o, PASSEIO - 1.2, TOPO, 0.05, 0.8, 56, World.quartzo)
	rosaDosVentos(o)
	spawns(o)

	-- quatro tanques em arco; entre eles, as passagens
	local g = o:grupo("LuzDaAgua")
	for i = 0, 3 do
		local a0, a1 = i * 90 + 16, i * 90 + 74
		arco(o, "Borda", a0, a1, ILHA, ILHA + 1.2, -0.6, 1.1, World.quartzo)
		arco(o, "Borda", a0, a1, BORDA - 1.2, BORDA, -0.6, 1.1, World.quartzo)
		for _, a in { a0 + 1.4, a1 - 1.4 } do
			P.setor(o, "Borda", 0, math.rad(a), math.rad(2.8), ILHA, BORDA, -0.6, 1.13, World.quartzo)
		end
		arco(o, "Agua", a0 + 1, a1 - 1, ILHA + 1, BORDA - 1, 0, 0.78, World.azulClaro, Mat.glass)
		-- jatos
		for k = 0, 4 do
			local a = a0 + 9 + k * 10
			local h = 3 + (if k % 2 == 0 then 0 else 1.4) + (if k == 2 then 1 else 0)
			local f = naRoda(o, a, (ILHA + BORDA) / 2, 0)
			local j = f:enfeite("Jato", -0.22, 0.22, 0.7, h, -0.22, 0.22, World.branco)
			j.Transparency = 0.45
			local e = f:enfeite("Espuma", -0.7, 0.7, 0.76, 0.98, -0.7, 0.7, World.branco)
			e.Transparency = 0.4
			if k % 2 == 1 then
				local l = naRoda(g, a, (ILHA + BORDA) / 2 + 1.6, 0)
				PatioPecas.luz(l:enfeite("Lampada", -0.4, 0.4, 0.7, 0.86, -0.4, 0.4, World.azulClaro), 9, 0.5)
			end
		end
	end
	PatioPecas.noite(g)

	-- para onde vai cada passagem, pintado no chão
	local r = (ILHA + BORDA) / 2
	local fundo, letra = C.GRAFITE, World.branco
	M.pintar(o, "PREFEITURA", 0, 0.06, -r, 9.4, 2.2, 0, fundo, letra)
	M.pintar(o, "FACULDADE", -r, 0.06, 0, 9.4, 2.2, 90, fundo, letra)
	M.pintar(o, "PALCO E GARAGEM", 0, 0.06, r, 10.4, 2.2, 180, fundo, letra)
	M.pintar(o, "EMPREGOS", r, 0.06, 0, 9.4, 2.2, -90, fundo, letra)
end

-- Mureta e flores em volta do passeio, com as passagens abertas.
local MURETA = { { 12.5, 54 }, { 66, 79.7 }, { 100.3, 131.5 } }

local function roda(o: Kit.Obra)
	local cores = { World.vermelho, World.amarelo, World.rosa, World.branco, World.roxo }
	for _, s in { -1, 1 } do
		for t, m in MURETA do
			local a0, a1 = m[1], m[2]
			if s == -1 then
				a0, a1 = 360 - m[2], 360 - m[1]
			end
			arco(o, "Mureta", a0, a1, PASSEIO, PASSEIO + 1.2, -0.6, 1.3, World.quartzo)
			arco(o, "Terra", a0, a1, PASSEIO + 1.2, FLORES, 0, 0.7, World.marrom, Enum.Material.Ground, false)
			local n = math.floor((a1 - a0) / 2.6)
			for i = 0, n - 1 do
				local a = a0 + (i + 0.5) * (a1 - a0) / n
				for fila, r in { PASSEIO + 2, PASSEIO + 3.3 } do
					local f = naRoda(o, a + (fila - 1) * 0.6, r, 0)
					local h = 1.2 + (i * 3 + fila) % 3 * 0.2
					f:enfeite("Folhagem", -0.7, 0.7, 0.6, h, -0.5, 0.5, M.VERDES[(i + fila) % 3 + 1], GRAMA)
					f:enfeite("Flor", -0.45, 0.45, h, h + 0.45, -0.35, 0.35, cores[(i // 3 + t + fila) % #cores + 1])
				end
			end
		end
		-- bancos virados para a água e postes
		for _, a in { 24, 43, 73, 107, 124 } do
			Moveis.bancoDePraca(naRoda(o, s * a, PASSEIO - 1.6, TOPO))
		end
		for _, a in { 33.5, 52, 115.5 } do
			Moveis.poste(naRoda(o, s * a, PASSEIO - 1.4, TOPO), 12)
		end
	end
	-- placas de direção, na boca da alameda da Prefeitura
	local azul, verde, vermelho = World.azul, World.verde, World.vermelho
	C.direcoes(em(o, 10.6, TOPO, -37.6), {
		{ "Agência de Empregos", verde, 247, 44 },
		{ "Banco", azul, 232, -232 },
		{ "Delegacia", azul, 411, -274 },
		{ "Mercado", World.laranja, 256, -431 },
		{ "Academia", World.laranja, 197, -530 },
	})
	C.direcoes(em(o, -10.6, TOPO, -37.6), {
		{ "Prefeitura", azul, 190, -260 },
		{ "Hospital", vermelho, -264, -245 },
		{ "Faculdade", verde, -218, 31 },
		{ "Jornal", verde, -206, -64 },
		{ "Hotel", World.laranja, 190, -260 },
		{ "Estação de trem", World.marrom, -150, 178 },
	})
end

---------------------------------------------------------------------------------------------
-- Jardins

local LAWN = 114 -- |x| do fim dos gramados

-- Gramado em tiras de 2 studs, recortado pela roda. `dentro`: |x| mínimo; `furo`: retângulo
-- { x0, x1, z0, z1 } (em |x|) que fica sem grama.
local function gramado(o: Kit.Obra, s: number, z0: number, z1: number, dentro: number, furos: { { number } })
	local function tira(a: number, b: number, c: number, d: number)
		if b - a < 0.3 then
			return
		end
		local x0, x1 = lados(s, a, b)
		o:caixa("Gramado", x0, x1, -0.6, 0.42, c, d, World.lima, GRAMA)
	end
	local z = z0
	while z < z1 - 0.01 do
		local fim = math.min(z + 2, z1)
		-- corta no começo e no fim dos furos, para as tiras acabarem retas
		for _, f in furos do
			for _, corte in { f[3], f[4] } do
				if corte > z + 0.01 and corte < fim - 0.01 then
					fim = corte
				end
			end
		end
		local perto = math.min(math.abs(z - MEIO), math.abs(fim - MEIO))
		local r = PASSEIO + 1.6
		local a = dentro
		if perto < r then
			a = math.max(a, math.sqrt(r * r - perto * perto))
		end
		local meio = (z + fim) / 2
		local cortes = {}
		for _, f in furos do
			if meio > f[3] and meio < f[4] then
				table.insert(cortes, f)
			end
		end
		table.sort(cortes, function(p, q)
			return p[1] < q[1]
		end)
		for _, f in cortes do
			tira(a, math.min(f[1], LAWN), z, fim)
			a = math.max(a, f[2])
		end
		tira(a, LAWN, z, fim)
		z = fim
	end
	-- meio-fio do lado das ruas
	local x0, x1 = lados(s, LAWN, LAWN + 0.6)
	local function fora(c: number, d: number)
		o:caixa("Meio-fio", x0, x1, -0.6, 0.46, c, d, World.cinzaClaro)
	end
	local c = z0
	for _, f in furos do
		if f[2] >= LAWN then
			fora(c, f[3])
			c = f[4]
		end
	end
	fora(c, z1)
end

-- Terraço do quiosque: x de 62 a 106, z de -84 a -50.
local T = { x0 = 62, x1 = 106, z0 = -84, z1 = -50 }
local NICHO = { 9, 31, -90, -65 } -- maquete (oeste) e mural (leste), ao lado da alameda

local function terraco(o: Kit.Obra, s: number, q: C.Quiosque)
	local x0, x1 = lados(s, T.x0, T.x1)
	o:caixa("Terraco", x0, x1, -0.6, 0.5, T.z0, T.z1, World.quartzo, Mat.plaza)
	-- ligação com a roda, com a avenida e com a rua do lado
	local d = o:em(CFrame.new(0, 0, MEIO) * CFrame.Angles(0, math.rad(-s * 60), 0))
	d:caixa("Caminho", -4, 4, -0.6, 0.47, -74, -PASSEIO + 0.2, PISO, Mat.plaza)
	x0, x1 = lados(s, 78, 86)
	o:caixa("Caminho", x0, x1, -0.6, 0.47, -91, T.z0, PISO, Mat.plaza)
	x0, x1 = lados(s, T.x1, LAWN + 0.6)
	o:caixa("Caminho", x0, x1, -0.6, 0.47, -71, -63, PISO, Mat.plaza)
	C.quiosque(em(o, s * 87, 0.5, -57), q)
	for _, p in { { 67.4, -70 }, { 71.4, -79 }, { 91.6, -78.6 }, { 101, -78.6 } } do
		C.mesa(em(o, s * p[1], 0.5, p[2]), q.cor)
	end
end

local function nichos(o: Kit.Obra)
	for _, s in { -1, 1 } do
		-- canteiros nos cantos do nicho
		Moveis.canteiro(em(o, s * 29.2, 0, -68), 3.4, 5.4, { World.vermelho, World.branco })
		Moveis.poste(em(o, s * 10.4, 0, -88.6), 12)
		Moveis.poste(em(o, s * 10.4, 0, -66.4), 12)
	end
	C.maquete(em(o, 20, 0, -77))
	local m = { { -25.6, -85.6, "PREFEITURA", World.azul }, { -14.8, -85.6, "EVENTOS", World.laranja } }
	for i, t in m do
		C.mural(em(o, t[1], 0, t[2], 180), t[3] :: string, t[4] :: Color3, i)
	end
	C.mural(em(o, -29.4, 0, -76.6, -90), "ANÚNCIOS", World.verde, 5)
	o:ponto("mural_da_cidade", -19.6, 3, -79.6, 0)
end

local function jardins(o: Kit.Obra)
	local caminhoSul = { { 9, 31, NICHO[3], NICHO[4] } }
	for _, s in { -1, 1 } do
		gramado(o, s, -91, MEIO - 7.5, 9, {
			caminhoSul[1],
			{ T.x1, LAWN + 1, -71, -63 },
		})
		gramado(o, s, MEIO + 7.5, 31, 32, { { 73, 83, 20, 31 }, { 73, 83, MEIO + 7.5, -3 } })
	end
	terraco(o:grupo("Cafe"), 1, {
		nome = "CAFÉ DA PRAÇA",
		loja = "cafe",
		cor = World.verde,
		itens = { "Café", "Pão de queijo", "Bolos" },
		produtos = { World.arenito, World.marrom, World.latao, World.rosa },
	})
	terraco(o:grupo("Sorveteria"), -1, {
		nome = "SORVETERIA",
		loja = "sorveteria",
		cor = World.magenta,
		itens = { "Sorvete", "Açaí", "Milk-shake" },
		produtos = { World.rosa, World.branco, World.marrom, World.lima, World.roxo },
	})
	nichos(o:grupo("Informacoes"))
	C.pergolado(em(o:grupo("Xadrez"), 78, 0.42, 9))
	C.pistaDeSkate(em(o:grupo("PistaDeSkate"), -79, 0.48, 10))
	-- passagem até a pista e o pergolado
	for _, s in { -1, 1 } do
		local x0, x1 = lados(s, 73, 83)
		o:caixa("Caminho", x0, x1, -0.6, 0.44, MEIO + 7.5, -3, PISO, Mat.plaza)
		o:caixa("Caminho", x0, x1, -0.6, 0.44, 20, 31, PISO, Mat.plaza)
	end
end

local function verdes(o: Kit.Obra)
	local arvores = {
		{ 110, -86 },
		{ 110, -50 },
		{ 56, -86 },
		{ 39, -82 },
		{ 52, -42 },
		{ 72, -38 },
		{ 98, -40 },
	}
	for i, p in arvores do
		for _, s in { -1, 1 } do
			Moveis.arvore(em(o, s * p[1], 0.4, p[2], i * 41 + s * 20), 15 + i % 3 * 1.8, 8 + i % 2)
		end
	end
	for i, p in
		{ { 105, -8 }, { 106, 22 }, { 52, -4 }, { 42, 24 }, { -110, -8 }, { -110, 26 }, { -48, -5 }, { -42, 24 } }
	do
		Moveis.arvore(em(o, p[1], 0.4, p[2], i * 53), 14 + i % 3 * 1.8, 7.6 + i % 2)
	end
	for _, s in { -1, 1 } do
		-- alamedas do leste e do oeste
		for _, x in { 58, 90, 112 } do
			for _, z in { MEIO - 6.4, MEIO + 6.4 } do
				Moveis.poste(em(o, s * x, 0, z), 12)
			end
		end
		for _, x in { 66, 101 } do
			Moveis.bancoDePraca(em(o, s * x, 0, MEIO - 6, 180))
			Moveis.bancoDePraca(em(o, s * x, 0, MEIO + 6))
		end
		for _, x in { 34, 90 } do
			Moveis.poste(em(o, s * x, 0, 31.8), 12)
		end
		C.bicicletario(em(o, s * 117.4, 0, 12), 6)
		-- lixeiras
		for _, p in { { 60, -90 }, { 48, 32 }, { 108, MEIO + 6 } } do
			o:caixa("Lixeira", s * p[1] - 0.7, s * p[1] + 0.7, 0, 2.6, p[2] - 0.7, p[2] + 0.7, World.verde)
			o:enfeite("Lixeira", s * p[1] - 0.8, s * p[1] + 0.8, 2.6, 2.9, p[2] - 0.8, p[2] + 0.8, C.GRAFITE)
		end
	end
	C.pontoDeTaxi(em(o, 44, 0, -93.6))
end

function Praca.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	chao(o:grupo("Chao"))
	local centro = em(o, 0, 0, MEIO)
	ilha(centro:grupo("Ilha"))
	roda(centro:grupo("Roda"))
	jardins(o:grupo("Jardins"))
	verdes(o:grupo("Verdes"))
	C.palco(em(o:grupo("Palco"), 0, 0, 24.6))
	Patio.construir(o:grupo("Estacionamento"))
end

return Praca
