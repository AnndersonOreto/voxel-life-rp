--!strict
-- Passeio da Avenida (VOX-30): decoração urbana na Avenida do Residencial, no lugar dos dois
-- prédios de apartamentos (pedido do dono em 23/12: "não prédios nem construção"). Um calçadão
-- comprido com árvores e floreiras e, atrás dele, da esquerda para a direita: arquibancada em
-- meia-lua, painéis de arte, jatos no chão com uma escultura, mesas de xadrez e um deque com
-- espreguiçadeiras. Um caminho liga tudo por trás e outro vai até a Rua das Casas 3.
--
-- Coordenadas: x a partir do meio do lote, com o Residencial em +X; a avenida em -Z (a calçada
-- termina em z = -39). A origem fica 3 studs à frente do meio do lote (RECUO).
-- Nada tem texto.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.PracaPecas)
local E = require(script.Parent.EstacaoPecas)
local J = require(script.Parent.MansaoJardim)
local Kit = require(script.Parent.Kit)
local L = require(script.Parent.LixoPecas)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local U = require(script.Parent.UrbanoPecas)

local World = Style.World
local Mat = Style.Material

local em = P.em

local Passeio = {}

Passeio.LARGURA, Passeio.FUNDO = 242, 64
Passeio.RECUO = 3 -- z do lote = z daqui + 3
Passeio.FRENTE = -39 -- onde a calçada da avenida termina
Passeio.ALEM = { { -121, 121, -39, 31 }, { 121, 175, -39, -13 } }

-- Pisos retos: { x0, x1, z0, z1, estilo } (o calçadão é o primeiro).
Passeio.PISOS = {
	{ -121, 121, -39, -19, "calcadao" },
	{ -108, -88, -19, -11, "concreto" }, -- entrada da arquibancada
	{ -65, -31, -19, 9, "escuro" }, -- painéis
	{ -18, 18, -19, 7, "ardosia" }, -- jatos
	{ -4, 4, 7, 12, "ardosia" },
	{ 35, 67, -19, 9, "tijolo" }, -- xadrez
	{ 68, 82, -19, -10, "escuro" }, -- bicicletas
	{ 82, 110, -19, 2, "madeira" }, -- deque
}
Passeio.RODA = { -98, -4, 12 } -- a arquibancada: x, z e raio do piso
Passeio.DEGRAUS = 3
Passeio.LARGURA_CAMINHO = 5.4
Passeio.ESCULTURA = { 0, 23.5, 7 }

-- Os caminhos passam por estes pontos, com as quinas arredondadas.
Passeio.CAMINHOS = {
	{ { -73, -20 }, { -73, 2 }, { -62, 15 }, { -40, 18 }, { -20, 14 }, { 0, 12 }, { 22, 14 } },
	{ { 22, 14 }, { 40, 17 }, { 66, 15 }, { 90, 9 }, { 112, 7 }, { 116, -8 }, { 115, -20 } },
	{ { 118, -29 }, { 134, -25 }, { 154, -24 }, { 173, -28 } },
}

-- Morrotes: x, z, altura, raio em x e em z.
local RELEVO = {
	{ -98, 24, 4.2, 30, 15 },
	{ -48, 33, 2.4, 18, 11 },
	{ -20, 32, 1.6, 12, 9 },
	{ 24, 31, 2.2, 15, 11 },
	{ 54, 32, 2.6, 17, 12 },
	{ 96, 27, 2.8, 22, 13 },
	{ 26, 0, 1, 7, 9 },
	{ 146, -15, 1.2, 14, 6 },
}

-- Árvores do calçadão, em pares entre os postes da avenida.
Passeio.ALEIA = { -109, -85, -61, -37, -13, 11, 35, 59, 83, 107 }
Passeio.FLOREIRAS = { -97, -49, -1, 47, 95 }
Passeio.POSTES = { { -67.5, -21.5 }, { -25, -21.5 }, { 23, -21.5 }, { 70, -21.5 }, { 118.5, -21.5 } }
-- postes baixos do caminho de trás e da esquina
Passeio.GLOBOS = { { -66, 17 }, { -31, 20.6 }, { 31, 19.4 }, { 74, 9.4 }, { 118.5, 2 }, { 144, -28.6 } }
Passeio.MESAS = { { 51, -12.5 }, { 51, -3.5 }, { 51, 5 }, { 41.5, -4 }, { 60.5, -4 } }
-- x, z, giro e as duas pinturas
Passeio.PAINEIS = {
	{ -56, 3.5, 12, 1, 3 },
	{ -40.5, 5, -10, 2, 1 },
	{ -35.5, -11, -62, 3, 2 },
}
Passeio.LARGURA_PAINEL = 12
-- árvores soltas: tipo, x, z
Passeio.ARVORES = {
	{ "copada", -117, -9 },
	{ "bordo", -80, -10 },
	{ "jacaranda", -24, 3 },
	{ "cerejeira", 25, -8 },
	{ "cerejeira", 28, 3 },
	{ "bordo", 75, -3 },
	{ "copada", 128, -17 },
	{ "jacaranda", 143, -16 },
	{ "bordo", 160, -17 },
	{ "cerejeira", 134, -35 },
	{ "cerejeira", 157, -34 },
}

local function suave(t: number): number
	local q = math.clamp(t, 0, 1)
	return q * q * (3 - 2 * q)
end

-- Corta as quinas de uma linha, três vezes (Chaikin).
local function curva(pontos: { { number } }): { { number } }
	local linha = pontos
	for _ = 1, 3 do
		local nova = { linha[1] }
		for i = 1, #linha - 1 do
			local a, b = linha[i], linha[i + 1]
			table.insert(nova, { a[1] * 0.75 + b[1] * 0.25, a[2] * 0.75 + b[2] * 0.25 })
			table.insert(nova, { a[1] * 0.25 + b[1] * 0.75, a[2] * 0.25 + b[2] * 0.75 })
		end
		table.insert(nova, linha[#linha])
		linha = nova
	end
	return linha
end

Passeio.TRILHAS = {} :: { { { number } } }
for _, pontos in Passeio.CAMINHOS do
	table.insert(Passeio.TRILHAS, curva(pontos))
end

-- Distância até a beira do piso mais perto (negativa: em cima dele).
function Passeio.atePiso(x: number, z: number): number
	local d = math.huge
	for _, r in Passeio.PISOS do
		local dx = math.max(r[1] - x, x - r[2])
		local dz = math.max(r[3] - z, z - r[4])
		local fora = math.sqrt(math.max(dx, 0) ^ 2 + math.max(dz, 0) ^ 2)
		d = math.min(d, if fora > 0 then fora else math.max(dx, dz))
	end
	local r = Passeio.RODA
	local roda = math.sqrt((x - r[1]) ^ 2 + (z - r[2]) ^ 2)
	-- a meia-lua dos degraus também é piso
	d = math.min(d, roda - (if z > r[2] then r[3] + Passeio.DEGRAUS * 3 else r[3]))
	local e = Passeio.ESCULTURA
	d = math.min(d, math.sqrt((x - e[1]) ^ 2 + (z - e[2]) ^ 2) - e[3])
	for _, trilha in Passeio.TRILHAS do
		for i = 1, #trilha - 1 do
			local a, b = trilha[i], trilha[i + 1]
			local vx, vz = b[1] - a[1], b[2] - a[2]
			local t = math.clamp(((x - a[1]) * vx + (z - a[2]) * vz) / (vx * vx + vz * vz), 0, 1)
			local px, pz = a[1] + vx * t - x, a[2] + vz * t - z
			d = math.min(d, math.sqrt(px * px + pz * pz) - Passeio.LARGURA_CAMINHO / 2)
		end
	end
	return d
end

function Passeio.dentro(x: number, z: number): boolean
	for _, a in Passeio.ALEM do
		if x >= a[1] and x <= a[2] and z >= a[3] and z <= a[4] then
			return true
		end
	end
	return false
end

-- Altura do gramado (0 = calçada).
function Passeio.solo(x: number, z: number): number
	local h = 0
	for _, m in RELEVO do
		h += m[3] * suave(1 - math.sqrt(((x - m[1]) / m[4]) ^ 2 + ((z - m[2]) / m[5]) ^ 2))
	end
	-- plano perto dos pisos e da beira do lote (a arquibancada segura a terra atrás dela)
	local r = Passeio.RODA
	local atras = z > r[2] + 4 and math.abs(x - r[1]) < 24
	local folga = if atras then 1 else suave((Passeio.atePiso(x, z) - 1.5) / 6)
	local beira = math.min(x + 121, 35 - z)
	return -0.4 + h * folga * suave(beira / 6)
end

function Passeio.terreno(x: number, z: number): (number?, Enum.Material)
	if not Passeio.dentro(x, z) then
		return nil, Enum.Material.Grass
	end
	local d = Passeio.atePiso(x, z)
	if d < 1.8 then
		-- terra sem grama na beira dos pisos, para os tufos não passarem por cima
		return if d < 0 then -1.7 else -0.7, Enum.Material.Ground
	end
	return Passeio.solo(x, z), Enum.Material.Grass
end

local function calcadao(o: Kit.Obra)
	local r = Passeio.PISOS[1]
	local claro = World.cinzaClaro:Lerp(World.quartzo, 0.4)
	local faixa = World.cinza:Lerp(World.pedra, 0.5)
	local quente = World.terracota:Lerp(World.arenito, 0.2)
	-- placas claras com faixas escuras, e uma tira de terracota que corre o calçadão todo
	-- (a primeira beirada entra por baixo da calçada da avenida)
	local n = 20
	local passo = (r[2] - r[1]) / n
	for i = 0, n - 1 do
		local x0 = r[1] + i * passo
		o:caixa("Calcadao", x0, x0 + passo - 1.6, -1.5, -0.02, r[3] - 1.2, r[4], claro, Mat.sidewalk)
		o:caixa("Calcadao", x0 + passo - 1.6, x0 + passo, -1.5, -0.02, r[3] - 1.2, r[4], faixa, Mat.sidewalk)
	end
	o:enfeite("Faixa", r[1], r[2], -0.1, 0.01, -26, -24.6, quente, Mat.plaza)
	o:enfeite("Faixa", r[1], r[2], -0.1, 0.01, -37, -36.2, faixa, Mat.sidewalk)

	local s = Random.new(311)
	local verdes = { World.folha, World.folha:Lerp(World.verde, 0.4), World.folha:Lerp(World.lima, 0.25) }
	for i, x in Passeio.ALEIA do
		local a = em(o, x, 0, -31)
		a:enfeite("Grelha", -2.1, 2.1, -0.2, 0.04, -2.1, 2.1, World.cinza)
		a:enfeite("Terra", -1.6, 1.6, -0.1, 0.07, -1.6, 1.6, World.marrom, Enum.Material.Ground)
		-- copa alta, para passar por baixo
		C.frondosa(em(a, 0, 0, 0, i * 47), 19.5 + i % 3, 9 + i % 2, verdes[i % #verdes + 1])
	end
	for _, x in Passeio.FLOREIRAS do
		U.floreira(em(o, x, 0, -31), 15, s)
	end
	for _, q in Passeio.POSTES do
		U.poste(em(o, q[1], 0, q[2]))
	end
	U.lixeiras(em(o, -79.5, 0, -21.2))
	U.lixeiras(em(o, 29.5, 0, -21.2))
	U.hidrante(em(o, -118, 0, -36.5))
	U.hidrante(em(o, 74, 0, -36.8))
	U.armario(em(o, -28.5, 0, -21, 0), World.ciano:Lerp(World.preto, 0.4), World.arenito)
	U.armario(em(o, 110.4, 0, -21, 0), World.terracota, World.arenito)
	for _, q in { { -66, -28 }, { 17, -33 }, { 88, -23 } } do
		U.bueiro(em(o, q[1], 0, q[2], 90))
	end
	-- folhas caídas e um ou outro papel no chão
	local folhas = { World.laranja, World.amarelo, World.marrom, World.folha }
	for i = 1, 70 do
		local x, z = Passeio.ALEIA[i % 10 + 1] + s:NextNumber(-7, 7), s:NextNumber(-37, -21)
		local f = em(o, x, 0.02, z, s:NextNumber(0, 360))
		f:enfeite("Folha", -0.22, 0.22, 0, 0.04, -0.14, 0.14, folhas[i % 4 + 1]:Lerp(World.marrom, 0.25))
	end
	for _, q in { { -84.5, -22.5 }, { 34.6, -23 }, { -45, -34.6 }, { 101, -26.8 } } do
		L.miudo(em(o, q[1], 0.02, q[2]), s)
	end
end

local function arquibancada(o: Kit.Obra)
	local r = Passeio.RODA
	local g = em(o, r[1], 0, r[2])
	local disco = g:coluna("Roda", 0, 0, -1.5, 0.06, r[3] * 2, World.cinzaClaro:Lerp(World.quartzo, 0.4))
	disco.Material = Mat.sidewalk
	local quente = World.terracota:Lerp(World.arenito, 0.2)
	g:coluna("Roda", 0, 0, 0, 0.08, 15, quente, false).Material = Mat.plaza
	g:coluna("Roda", 0, 0, 0, 0.1, 13.6, World.cinzaClaro:Lerp(World.quartzo, 0.4), false).Material = Mat.sidewalk
	U.arquibancada(g, r[3], Passeio.DEGRAUS)
end

local function centro(o: Kit.Obra)
	U.jatos(em(o, 0, J.TOPO, -6), 5, 4, 5.4)
	for _, k in { -1, 1 } do
		-- bancos compridos dos dois lados, olhando para a água
		local b = em(o, k * 15.6, J.TOPO, -6, k * 90)
		b:caixa("BancoLongo", -9, 9, 0, 1.3, -0.9, 0.9, World.cinzaClaro:Lerp(World.quartzo, 0.45))
		b:caixa("BancoLongo", -9, 9, 1.3, 1.6, -1.1, 1.1, World.carvalho, Enum.Material.WoodPlanks)
	end
	local e = Passeio.ESCULTURA
	local base = em(o, e[1], 0, e[2])
	base:coluna("Base", 0, 0, -1.5, 0.05, e[3] * 2, World.pedra:Lerp(World.cinza, 0.45)).Material = Mat.sidewalk
	U.escultura(em(base, 0, 0, 0, 52), 6)
	local s = Random.new(5)
	for i, q in
		{ { -9, -20.5 }, { -7.4, -22.3 }, { -10.6, -23 }, { 9.5, -21 }, { 11.4, -22.8 }, { -6, -19.6 }, { 6.6, 9.5 } }
	do
		U.pombo(em(o, q[1], 0.03, q[2], s:NextNumber(0, 360)), i % 2 == 0)
	end
end

local function cantos(o: Kit.Obra)
	for _, q in Passeio.PAINEIS do
		U.painel(em(o, q[1], J.TOPO, q[2], q[3]), Passeio.LARGURA_PAINEL, q[4], q[5])
	end
	-- blocos de concreto para sentar (ou andar de skate)
	for _, q in { { -54, -9, 9, 1.5 }, { -46, -14.4, 6, 1 } } do
		local b = em(o, q[1], J.TOPO, q[2], -8)
		b:caixa("Bloco", -q[3] / 2, q[3] / 2, 0, q[4], -1.2, 1.2, World.cinzaClaro:Lerp(World.quartzo, 0.45))
		b:enfeite("Quina", -q[3] / 2, q[3] / 2, q[4] - 0.12, q[4] + 0.03, -1.24, -1.08, World.cinza)
	end
	for i, q in Passeio.MESAS do
		U.mesa(em(o, q[1], J.TOPO, q[2], i * 17 % 40 - 20), i % 2 == 1)
	end
	local s = Random.new(64)
	for i, q in { { 39, -14.5 }, { 63, -14.5 }, { 39, 5 }, { 63, 5 } } do
		local a = em(o, q[1], J.TOPO, q[2])
		a:caixa("Canteiro", -1.9, 1.9, -0.2, 1.2, -1.9, 1.9, World.cinzaClaro:Lerp(World.quartzo, 0.45))
		a:enfeite("Terra", -1.6, 1.6, 1.1, 1.26, -1.6, 1.6, World.marrom, Enum.Material.Ground)
		C.frondosa(em(a, 0, 1.2, 0, i * 31), s:NextNumber(14, 16), 8.4, World.folha:Lerp(World.lima, 0.2 * (i % 2)))
	end
	U.bicicletario(em(o, 75, J.TOPO, -14), 5, { World.vermelho, World.ciano, World.preto, World.amarelo })

	-- deque, com uma árvore no meio
	local d = em(o, 97, J.TOPO, -8)
	for _, x in { -10, -5.4, 5.4, 10 } do
		U.espreguicadeira(em(d, x, 0, 3.4, if x < 0 then 6 else -6))
	end
	d:caixa("Canteiro", -2.4, 2.4, 0, 1.4, 1, 5.8, World.carvalho, Enum.Material.WoodPlanks)
	d:enfeite("Terra", -2, 2, 1.3, 1.46, 1.4, 5.4, World.marrom, Enum.Material.Ground)
	C.frondosa(em(d, 0, 1.4, 3.4), 16, 11, World.folha:Lerp(World.verde, 0.3))
end

local function verde(o: Kit.Obra)
	local s = Random.new(2312)
	for _, trilha in Passeio.TRILHAS do
		J.faixa(o, trilha, Passeio.LARGURA_CAMINHO, "seixo")
	end
	for _, q in Passeio.GLOBOS do
		C.poste(em(o, q[1], Passeio.solo(q[1], q[2]), q[2]))
	end
	local postas: { Vector3 } = {}
	-- bancos na beira do caminho: x, z, para onde olha
	for _, q in { { -52, 21.6, 0 }, { -14, 17.4, 10 }, { 14.5, 17.6, -10 }, { 50, 20.6, 0 }, { 149, -19.8, 0 } } do
		local b = em(o, q[1], -0.05, q[2], q[3])
		b:caixa("Base", -3.4, 3.4, -1.6, 0.05, -1.8, 1.8, World.cinzaClaro, Enum.Material.Slate)
		Moveis.bancoDePraca(b)
		-- nada de planta em cima nem na frente do banco
		for _, k in { -2.5, 0, 2.5 } do
			table.insert(postas, Vector3.new(q[1] + k, 0, q[2] - 1))
		end
	end
	for _, q in Passeio.GLOBOS do
		table.insert(postas, Vector3.new(q[1], 0, q[2]))
	end
	for _, q in Passeio.ARVORES do
		table.insert(postas, Vector3.new(q[2], 0, q[3]))
		J.ARVORES[q[1]](em(o, q[2], Passeio.solo(q[2], q[3]) - 0.3, q[3], s:NextNumber(0, 360)), s)
	end
	local function espalhar(
		total: number,
		distancia: number,
		folga: number,
		de: number,
		fazer: (Kit.Obra, number) -> ()
	)
		local feitos = 0
		for _ = 1, total * 40 do
			if feitos >= total then
				return
			end
			local x, z = s:NextNumber(-118, 168), s:NextNumber(de, 29)
			local aqui = Vector3.new(x, 0, z)
			local pode = Passeio.dentro(x + 2, z + 2) and Passeio.dentro(x - 2, z - 2)
			pode = pode and Passeio.atePiso(x, z) > folga
			for _, p in postas do
				pode = pode and (p - aqui).Magnitude >= distancia
			end
			if pode then
				feitos += 1
				table.insert(postas, aqui)
				fazer(em(o, x, Passeio.solo(x, z) - 0.25, z, s:NextNumber(0, 360)), feitos)
			end
		end
	end
	-- o fundo é um bosque, que esconde a cerca dos estúdios
	local tipos = { "frondosa", "copada", "pinheiro", "oliveira", "bordo", "frondosa", "pinheiro", "jacaranda" }
	espalhar(30, 8.6, 3.4, 18, function(f, i)
		J.ARVORES[tipos[i % #tipos + 1]](f, s)
	end)
	local plantas = { "arbusto", "hortensia", "lavanda", "capim", "rosa", "flores", "agave", "capim" }
	espalhar(95, 4, 0.9, -37, function(f, i)
		J.PLANTAS[plantas[i % #plantas + 1]](f, s)
	end)
	espalhar(9, 4.5, 1.8, -37, function(f, i)
		E.rocha(f, s:NextNumber(1.6, 3), i)
	end)
end

function Passeio.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, Passeio.RECUO))
	calcadao(o:grupo("Calcadao"))
	arquibancada(o:grupo("Arquibancada"))
	centro(o:grupo("Centro"))
	cantos(o:grupo("Cantos"))
	verde(o:grupo("Verde"))
	-- os pisos retos (o calçadão já foi)
	local pisos = o:grupo("Pisos")
	for i = 2, #Passeio.PISOS do
		local r = Passeio.PISOS[i]
		J.pavimento(pisos, r[1] :: number, r[2] :: number, r[3] :: number, r[4] :: number, r[5] :: string)
	end
end

-- Aonde dá para chegar a pé a partir da calçada.
function Passeio.alvos(): { [string]: Vector3 }
	local alvos = {
		roda = Vector3.new(-98, 0, -6),
		ultimo_degrau = Vector3.new(-98, 3.9, 15.4),
		paineis = Vector3.new(-48, 0, -4),
		atras_dos_paineis = Vector3.new(-49, 0, 8),
		jatos = Vector3.new(0, 0, -6),
		escultura = Vector3.new(0, 0, 23),
		xadrez = Vector3.new(46, 0, -8),
		bicicletas = Vector3.new(70, 0, -12),
		deque = Vector3.new(97, 0, -14),
		rua_das_casas = Vector3.new(170, 0, -27.5),
	}
	for i, trilha in Passeio.TRILHAS do
		for k = 1, #trilha, 5 do
			alvos["caminho_" .. i .. "_" .. k] = Vector3.new(trilha[k][1], 0, trilha[k][2])
		end
	end
	return alvos
end

function Passeio.planta(): { [string]: any }
	local alem = {}
	for _, a in Passeio.ALEM do
		table.insert(alem, { a[1], a[2], a[3] + Passeio.RECUO, a[4] + Passeio.RECUO })
	end
	return {
		construir = Passeio.construir,
		semChao = true,
		natural = true,
		alem = alem,
		terreno = function(x: number, z: number)
			return Passeio.terreno(x, z - Passeio.RECUO)
		end,
		faixa = { -12, 12 },
		lotes = { "passeio-da-avenida-esquina" },
	}
end

return Passeio
