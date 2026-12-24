--!strict
-- Bar da praia (VOX-27): um salão aberto dos quatro lados, embaixo de um telhado grande de
-- palha, com o balcão no meio. Em volta, no deque: mesas, tablado de música ao vivo, jogos,
-- redes e coqueiros. Só bebidas sem álcool.
--
-- Coordenadas: z = 0 na beira do lote (a rua em -Z), +z para os fundos; há rua dos dois lados.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local B = require(script.Parent.PraiaPecas)
local Jogos = require(script.Parent.HotelJogos)
local Kit = require(script.Parent.Kit)
local L = require(script.Parent.LazerPecas)
local M = require(script.Parent.HotelMoveis)
local MataPecas = require(script.Parent.MataPecas)
local P = require(script.Parent.PrefeituraPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local TABUA = Mat.boardwalk
local GRAMA = Enum.Material.Grass
local em = P.em

local Bar = {}

Bar.LARGURA = 124
Bar.FUNDO = 74

local PISO = 0.12
local MEIO = 36 -- z do meio do salão
local TERRA = World.ciano:Lerp(World.lima, 0.25)

-- Canteiro redondo de madeira com um coqueiro e folhagem.
local function canteiro(o: Kit.Obra, altura: number, inclina: number, s: Random)
	o:coluna("Canteiro", 0, 0, -1, 1.3, 5.4, B.VIGA)
	o:coluna("Terra", 0, 0, 1.3, 1.4, 4.8, World.marrom, false)
	B.coqueiro(em(o, 0, 1.2, 0), altura, inclina)
	for i = 0, 4 do
		local a = i * 1.26
		MataPecas.capim(em(o, math.cos(a) * 1.6, 1.3, math.sin(a) * 1.6), s:NextNumber(1.6, 2.6), s)
	end
end

-- Mesa alta redonda com 3 banquetas.
local function mesaAlta(o: Kit.Obra, cor: Color3)
	o:coluna("Barril", 0, 0, 0, 3.4, 2.2, B.VIGA)
	o:coluna("Aro", 0, 0, 2.5, 2.8, 2.3, World.cinza, false)
	o:coluna("Tampo", 0, 0, 3.4, 3.75, 3.8, B.CLARA)
	o:coluna("Copo", 0.8, 0.4, 3.75, 4.7, 0.5, World.laranja, false)
	o:coluna("Copo", -0.6, -0.7, 3.75, 4.6, 0.5, World.rosa, false)
	for i = 0, 2 do
		local f = em(o, 0, 0, 0, i * 120 + 20)
		f:coluna("Banqueta", 0, -3.2, 0, 2.3, 0.4, B.VIGA, false)
		B.assento(f:coluna("Banqueta", 0, -3.2, 2.3, 2.7, 1.8, cor))
	end
end

local function chao(o: Kit.Obra)
	local s = Random.new(27)
	o:caixa("Calcada", -62, 62, -3, 0, -6.5, 1, World.cinzaClaro, Mat.sidewalk)
	o:caixa("Deque", -61, 61, -3, PISO, 1, 73, B.DEQUE, TABUA)
	-- cerca-viva em volta, com entradas na frente e uma nos fundos
	local function sebe(x0: number, x1: number, z0: number, z1: number)
		o:caixa("Floreira", x0, x1, 0, 1.5, z0, z1, B.VIGA)
		o:enfeite("CercaViva", x0 + 0.25, x1 - 0.25, 1.4, 2.9, z0 + 0.25, z1 - 0.25, World.folha, GRAMA)
	end
	sebe(-61, -34, 1, 2.8)
	sebe(-22, -9, 1, 2.8)
	sebe(9, 22, 1, 2.8)
	sebe(34, 61, 1, 2.8)
	sebe(-61, -59.2, 2.8, 71.2)
	sebe(59.2, 61, 2.8, 71.2)
	sebe(-61, -20, 71.2, 73)
	sebe(20, 61, 71.2, 73)
	for i, q in
		{
			{ -56, 6.4, 3 },
			{ 56, 6.4, -3 },
			{ -31, 8, 2.4 },
			{ 31, 8, -2.4 },
			{ -31, 66, 3 },
			{ 31, 66, -3 },
			{ 56, 46, -2 },
			{ -56, 40, 2 },
		}
	do
		canteiro(em(o, q[1], PISO, q[2]), 19 + i * 3 % 7, q[3], s)
	end
	for _, q in { { -8, 6 }, { 8, 6 }, { -28, 18 }, { 28, 18 }, { -28, 54 }, { 28, 54 } } do
		B.tocha(em(o, q[1], PISO, q[2]))
	end
end

local function salao(o: Kit.Obra)
	-- esteios e o telhado
	for _, x in { -27, -13.5, 13.5, 27 } do
		for _, z in { MEIO - 21, MEIO + 21 } do
			B.poste(o, x, z, 0, 12.4, 1.3)
			for _, s in { -1, 1 } do
				B.viga(o, "MaoFrancesa", Vector3.new(x, 9, z), Vector3.new(x + s * 3, 12, z), 0.5, 0.5, B.VIGA)
			end
		end
	end
	for _, x in { -27, 27 } do
		B.poste(o, x, MEIO, 0, 12.4, 1.3)
	end
	for _, z in { MEIO - 21, MEIO + 21 } do
		o:enfeite("Viga", -30, 30, 12, 13, z - 0.5, z + 0.5, B.VIGA)
	end
	for _, x in { -27, 0, 27 } do
		o:enfeite("Viga", x - 0.5, x + 0.5, 12.4, 13.2, MEIO - 24, MEIO + 24, B.VIGA)
	end
	B.telhadoDePalha(em(o, 0, 0, MEIO), 64, 52, 13, 13)

	-- balcão em volta da ilha de bebidas
	local g = em(o, 0, PISO, MEIO)
	local function lado(f: Kit.Obra, largura: number, bancos: number, a: number?, b: number?)
		local m = largura / 2
		local trechos = if a and b then { { -m, a }, { b, m } } else { { -m, m } }
		for _, t in trechos do
			f:caixa("Balcao", t[1], t[2], 0, 3.5, -0.9, 0.6, TERRA)
			f:caixa("Tampo", t[1] - 0.4, t[2] + 0.4, 3.5, 3.9, -1.7, 0.9, B.CLARA)
			for i = 0, math.floor((t[2] - t[1]) / 2) - 1 do
				local x = t[1] + i * 2
				f:enfeite("Bambu", x + 0.1, x + 0.9, 0.2, 3.4, -1.05, -0.9, B.PALHA)
			end
		end
		for i = 1, bancos do
			local x = -m + (i - 0.5) * largura / bancos
			if not (a and b) or x < a - 0.8 or x > b + 0.8 then
				f:coluna("Banqueta", x, -3.4, 0, 2.3, 0.4, B.VIGA, false)
				B.assento(f:coluna("Banqueta", x, -3.4, 2.3, 2.7, 1.8, B.VIVAS[i % #B.VIVAS + 1]))
			end
		end
	end
	lado(em(g, 0, 0, -8), 28, 8)
	lado(em(g, 0, 0, 8, 180), 28, 8, -2.6, 2.6)
	lado(em(g, 14, 0, 0, -90), 14.6, 4)
	lado(em(g, -14, 0, 0, 90), 14.6, 4)
	-- ilha: estante de garrafas dos dois lados, frutas, pia e gelo
	local i = em(g, 0, 0, 0)
	i:caixa("Ilha", -8, 8, 0, 3.2, -1.4, 1.4, B.VIGA)
	i:caixa("Tampo", -8.2, 8.2, 3.2, 3.5, -1.6, 1.6, World.quartzo)
	i:caixa("Estante", -8, 8, 3.5, 10, -0.15, 0.15, B.VIGA)
	for k = 0, 2 do
		local y = 4.9 + k * 1.8
		i:enfeite("Prateleira", -8, 8, y - 0.2, y, -0.9, 0.9, B.CLARA)
		for n = 0, 10 do
			local x = -7.2 + n * 1.44
			for _, z in { -0.55, 0.55 } do
				local cor = B.VIVAS[(n * 3 + k * 2 + (if z > 0 then 1 else 0)) % #B.VIVAS + 1]
				i:enfeite("Garrafa", x - 0.22, x + 0.22, y, y + 1.15 + n % 2 * 0.2, z - 0.2, z + 0.2, cor)
			end
		end
	end
	for n = 0, 4 do
		i:coluna("CocoVerde", -6.8 + n * 1.3, -1, 3.5, 4.4, 0.95, World.lima:Lerp(World.verde, 0.3), false)
		i:enfeite(
			"Fruta",
			2 + n * 1.1,
			2.8 + n * 1.1,
			3.5,
			4.1,
			0.6,
			1.3,
			({ World.laranja, World.amarelo, World.vermelho })[n % 3 + 1]
		)
	end
	i:enfeite("Liquidificador", 6.4, 7.2, 3.5, 5, -1.3, -0.5, World.vidro)
	for _, q in { { -7, -11.8, 180 }, { 7, -11.8, 180 }, { -17.8, 0, -90 }, { 17.8, 0, 90 } } do
		g:ponto("bar", q[1], 3, q[2], q[3])
	end
	g:ponto("barman", 0, 3, -4.6, 0)
	-- lustres de corda, entre as vigas
	for _, x in { -20, 0, 20 } do
		for _, z in { -14, 14 } do
			g:enfeite("Fio", x - 0.06, x + 0.06, 9.4, 13, z - 0.06, z + 0.06, World.preto)
			g:coluna("Cupula", x, z, 8.2, 9.5, 2.6, B.PALHA2, false)
			g:luminaria(x, 8.2, z, 1.1, 1.1, 20, 0.4)
		end
	end
	for _, q in { { -22, -13.6 }, { 22, -13.6 }, { -22, 13.6 }, { 22, 13.6 } } do
		mesaAlta(em(g, q[1], 0, q[2]), World.amarelo)
	end
end

-- Oeste (+x): música ao vivo e mesas de frente para o tablado.
local function musica(o: Kit.Obra)
	local g = em(o, 46, PISO, 62)
	g:caixa("Tablado", -11, 11, -1, 1, -6, 7, B.VIGA, TABUA)
	g:caixa("Degrau", -3, 3, -1, 0.5, -7.4, -6, B.VIGA)
	for _, x in { -10.4, 10.4 } do
		for _, z in { -5.4, 6.4 } do
			B.poste(g, x, z, 0, 12, 0.9)
		end
	end
	g:caixa("Fundo", -10, 10, 1, 11.4, 6.2, 6.6, B.CLARA)
	for i, cor in { World.laranja, World.amarelo, World.laranja } do
		local r = 4.4 - i * 1.1
		g:disco("Sol", 0, 6, 6.2 - i * 0.04, r * 2, 0.1, cor)
	end
	B.telhadoDePalha(em(g, 0, 0, 0.5), 25, 17, 11.8, 5)
	L.som(em(g, -8.6, 1, -3.6, 8), 2.2, 5, 2)
	L.som(em(g, 8.6, 1, -3.6, -8), 2.2, 5, 2)
	g:coluna("Banqueta", 0, 0, 1, 3.4, 0.4, B.VIGA, false)
	B.assento(g:coluna("Banqueta", 0, 0, 3.4, 3.8, 1.8, World.vermelho))
	g:coluna("Pedestal", 0, -2.2, 1, 6, 0.15, World.preto, false)
	g:enfeite("Microfone", -0.2, 0.2, 5.9, 6.4, -2.5, -2, World.cinza)
	local v = em(g, 4, 1, 1.6, 20)
	v:enfeite("Violao", -0.9, 0.9, 0.3, 1.9, -0.25, 0.25, World.terracota)
	v:enfeite("Violao", -0.65, 0.65, 1.9, 3, -0.25, 0.25, World.terracota)
	v:enfeite("Braco", -0.14, 0.14, 3, 5.6, -0.12, 0.12, World.preto)
	g:luminaria(0, 11.4, -1, 2, 2, 20, 0.45)
	g:ponto("musica_ao_vivo", 0, 4, -0.8, 0)
	for i, q in { { 40, 44 }, { 51, 36 }, { 40, 28 }, { 51, 20 } } do
		B.sombreiro(em(o, q[1], PISO, q[2]))
		o:coluna("Mesa", q[1], q[2], 2.6, 2.95, 3.4, B.CLARA)
		for k = 0, 2 do
			B.cadeira(em(o, q[1], PISO, q[2], k * 120 + 180):em(CFrame.new(0, 0, 3.8)), B.VIVAS[(i + k) % 8 + 1])
		end
	end
end

-- Leste (-x): jogos embaixo de outro telhado e redes nos fundos.
local function jogos(o: Kit.Obra)
	local g = em(o, -46, PISO, 24)
	for _, x in { -9.4, 9.4 } do
		for _, z in { -13, 0, 13 } do
			B.poste(g, x, z, 0, 11.4, 1)
		end
	end
	B.telhadoDePalha(g, 24, 32, 11.2, 5)
	Jogos.sinuca(em(g, 0, 0, -5.4))
	Jogos.hoquei(em(g, 5, 0, 5.4, 0))
	g:caixa("Parede", -9, 9, 0, 9, 13, 13.4, B.CLARA)
	Jogos.dardos(em(g, -5, 0, 13))
	for _, z in { -6, 6 } do
		g:luminaria(0, 11, z, 1.6, 1.6, 20, 0.45)
	end
	for i, z in { 48.5, 55.5, 62.5 } do
		B.rede(em(o, -46, PISO, z), B.VIVAS[i * 2 + 1])
		o:ponto("rede", -46, 3, z - 3.2, 180)
	end
end

local function sanitarios(o: Kit.Obra)
	local z0, z1, alto = 64, 73, 10
	local portas: { Kit.Vao } = { { -8.4, -5, PISO, 8.4 }, { 5, 8.4, PISO, 8.4 } }
	o:parede("x", z0, -15, 15, 0, alto, 0.8, B.CLARA, portas)
	o:parede("x", z1 - 0.4, -15, 15, 0, alto, 0.8, B.CLARA)
	for _, x in { -14.6, 0, 14.6 } do
		o:parede("z", x, z0 + 0.4, z1 - 0.8, 0, alto, 0.8, B.CLARA)
	end
	o:caixa("Teto", -16, 16, alto, alto + 0.6, z0 - 2, z1 + 0.4, B.VIGA)
	for i = 0, 15 do
		o:enfeite("Bambu", -15 + i * 2, -14.1 + i * 2, alto + 0.6, alto + 1.4, z0 - 2, z1 + 0.4, B.PALHA)
	end
	for i, v in portas do
		M.porta(o, "x", z0, v)
		P.placa(o, if i == 1 then "M" else "H", (v[1] + v[2]) / 2, 9.2, z0 - 0.45, 0, 2)
		o:luminaria(if i == 1 then -7 else 7, alto - 0.1, 68, 2, 1, 14, 0.35, true)
	end
	local g = em(o, 0, PISO, 0)
	L.sanitario(g, -14.2, -0.4, z0 + 0.4, z1 - 0.8, TERRA, -1)
	L.sanitario(g, 0.4, 14.2, z0 + 0.4, z1 - 0.8, TERRA, 1)
end

function Bar.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -Bar.FUNDO / 2))
	chao(o:grupo("Chao"))
	salao(o:grupo("Salao"))
	musica(o:grupo("Musica"))
	jogos(o:grupo("Jogos"))
	sanitarios(o:grupo("Sanitarios"))
	-- pórtico da entrada
	local p = em(o:grupo("Entrada"), 0, 0, 2)
	for _, x in { -7.4, 7.4 } do
		B.poste(p, x, 0, -1, 13, 1.2)
	end
	p:caixa("Verga", -9.6, 9.6, 12, 13.2, -0.6, 0.6, B.VIGA)
	p:letreiroGrande("MARÉ ALTA", 0, 10.4, -0.2, 13, 2.8, B.VIGA, World.amarelo)
	em(p, 0, 0, 0, 180):letreiroGrande("MARÉ ALTA", 0, 10.4, -0.2, 13, 2.8, B.VIGA, World.amarelo)
	B.varal(p, Vector3.new(-7.4, 12, 0), Vector3.new(-27, 12, 13), 1.4)
	B.varal(p, Vector3.new(7.4, 12, 0), Vector3.new(27, 12, 13), 1.4)
end

function Bar.alvos(): { [string]: Vector3 }
	return {
		balcao = Vector3.new(-7, PISO, 24.4),
		dentro_do_balcao = Vector3.new(0, PISO, 31.6),
		tablado = Vector3.new(46, PISO + 1, 60),
		mesas = Vector3.new(45.6, PISO, 32),
		sinuca = Vector3.new(-46, PISO, 14),
		redes = Vector3.new(-46, PISO, 59),
		sanitario_1 = Vector3.new(-6.8, PISO, 66),
		sanitario_2 = Vector3.new(6.8, PISO, 66),
	}
end

return Bar
