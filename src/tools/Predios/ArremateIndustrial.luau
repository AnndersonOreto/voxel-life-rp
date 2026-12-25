--!strict
-- Como as ruas industriais terminam (VOX-32), em coordenadas do mundo; quem constrói é o
-- VerdeIndustrial, que planta o resto em volta:
--   * a esquina do carro-forte: a curva da rua ganha um largo com árvores e bancos;
--   * a rotatória: uma árvore grande no meio da ilha, com pedras e flores;
--   * o fim da Rua dos Tanques: um mirante de madeira por cima do barranco, de frente para o mar;
--   * as árvores alinhadas dos dois lados da Rua dos Tanques.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.PracaPecas)
local ChaleQuintal = require(script.Parent.ChaleQuintal)
local E = require(script.Parent.EstacaoPecas)
local I = require(script.Parent.IndustriaPecas)
local J = require(script.Parent.MansaoJardim)
local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Ruas = require(script.Parent.Parent.Ruas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local Tracado = require(script.Parent.Parent.Ruas.Tracado)
local U = require(script.Parent.UrbanoPecas)

local World = Style.World
local Mat = Style.Material
local em = P.em

local A = {}

A.CALCADA = 13.2 -- topo da calçada aqui (o chão é plano)

local ROT = Tracado.ROTATORIAS.i_x1
A.ROTATORIA = Vector3.new(-1157.5, A.CALCADA, 100)
A.ESQUINA = { -1188, -1121, 340, 364 } -- x0, x1, z0, z1 do largo
A.CURVA = { -1121.5, 292.5, 58 } -- centro (x, z) e raio da beira de fora da calçada na curva
A.LOTE = 354 -- z da frente do carro-forte
A.MIRANTE = Vector3.new(-1511.5, A.CALCADA, 100)
-- com z para o mar, a partir do MIRANTE: x0, x1, z0, z1
A.DEQUE = { { -12, 12, 0, 16 }, { -5, 5, 16, 44 }, { -14, 14, 44, 62 } }

-- Entradas da base de combustível, que cruzam o gramado (x do mundo).
local ENTRADAS = { { -1387, -1355 }, { -1418, -1398 } }

-- Árvores alinhadas da Rua dos Tanques: { x, z }.
A.ARVORES = {} :: { { number } }
for i = 0, 9 do
	local x = -1438 + i * 24
	for _, z in { 69, 131 } do
		local livre = x < -1212
		for _, e in ENTRADAS do
			livre = livre and not (z < 100 and x > e[1] - 5 and x < e[2] + 5)
		end
		if livre then
			table.insert(A.ARVORES, { x, z })
		end
	end
end

-- (x, z) com folga r cai em cima de alguma coisa daqui?
function A.ocupa(x: number, z: number, r: number): boolean
	local dx, dz = x - A.ROTATORIA.X, z - A.ROTATORIA.Z
	if math.sqrt(dx * dx + dz * dz) < ROT.raio + 12 + r then
		return true
	end
	local e = A.ESQUINA
	if x > e[1] - 1 - r and x < e[2] + r and z > e[3] - 1 - r and z < e[4] + 4 + r then
		return true
	end
	local m = A.MIRANTE
	if x < m.X + 6 + r and math.abs(z - m.Z) < 15 + r then
		return true
	end
	for _, q in ENTRADAS do
		if z > 56 and z < 80 and x > q[1] - r and x < q[2] + r then
			return true
		end
	end
	for _, q in A.ARVORES do
		if math.abs(x - q[1]) < 2 + r and math.abs(z - q[2]) < 2 + r then
			return true
		end
	end
	return false
end

-- Os tufos da grama furam o piso: debaixo do largo e do mirante o chão vira terra.
function A.tirarGrama(terreno: Terrain)
	local e, m = A.ESQUINA, A.MIRANTE
	local caixas = { { e[1], e[2], e[3], e[4] }, { e[2], -1084, 344, A.LOTE + 2 } }
	for _, d in A.DEQUE do
		table.insert(caixas, { m.X - d[4], m.X - d[3] + 2, m.Z + d[1], m.Z + d[2] })
	end
	for _, c in caixas do
		-- em voxels inteiros, os que têm o meio debaixo do piso
		local x0, x1 = math.floor(c[1] / 4) * 4, math.ceil(c[2] / 4) * 4
		local z0, z1 = math.floor(c[3] / 4) * 4, math.ceil(c[4] / 4) * 4
		local regiao = Region3.new(Vector3.new(x0, -8, z0), Vector3.new(x1, 20, z1))
		for _, grama in { Enum.Material.Grass, Enum.Material.LeafyGrass } do
			terreno:ReplaceMaterial(regiao, 4, grama, Enum.Material.Ground)
		end
	end
end

-- Beira de fora da calçada da curva: o z em que ela passa em x.
function A.beira(x: number): number
	local c = A.CURVA
	local d = math.abs(x - c[1])
	return if x > c[1] then c[2] + c[3] elseif d >= c[3] then c[2] else c[2] + math.sqrt(c[3] ^ 2 - d ^ 2)
end

local function canteiro(o: Kit.Obra, lado: number, s: Random, cor: Color3)
	local m = lado / 2
	o:caixa("Mureta", -m, m, -0.6, 1.4, -m, m, I.CONCRETO)
	o:caixa("Capa", -m - 0.2, m + 0.2, 1.4, 1.7, -m - 0.2, m + 0.2, World.cinza)
	o:enfeite("Terra", -m + 0.5, m - 0.5, 1.4, 1.78, -m + 0.5, m - 0.5, World.marrom, Enum.Material.Ground)
	C.frondosa(em(o, 0, 1.5, 0), 13, 8, cor)
	for i, q in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
		local tipo = if i % 2 == 0 then "lavanda" else "flores"
		J.PLANTAS[tipo](em(o, q[1] * (m - 1.3), 1.7, q[2] * (m - 1.3)), s)
	end
end

-- O lado de fora da curva, em frente ao portão de pedestres do carro-forte.
local function esquina(o: Kit.Obra)
	local g = o:grupo("LargoDaEsquina"):em(CFrame.new(0, A.CALCADA, 0))
	local s = Random.new(77)
	local e = A.ESQUINA
	local piso = World.pedra:Lerp(World.cinzaClaro, 0.45)
	-- o piso acompanha a curva em tiras e passa por baixo da calçada
	local passo = 1.5
	for x = e[1], -1085, passo do
		local a, b = x, math.min(x + passo, -1084)
		local de = if a < -1180 then e[3] + 1 else math.min(A.beira(a), A.beira(b)) - 1
		local ate = if b <= -1176 then e[4] else A.LOTE
		-- o portão dos carros-fortes tem a própria entrada
		g:caixa("Piso", a, b, -2.4, -0.05, de, ate, piso, Mat.plaza)
	end
	-- mureta de pedra e cerca-viva onde o largo encontra o mato
	g:caixa("Mureta", e[1] - 0.6, e[1] + 0.6, -2, 1.7, e[3] + 1, e[4] + 0.6, E.PEDRA2)
	g:caixa("Mureta", e[1] - 0.6, -1177, -2, 1.7, e[4] - 0.6, e[4] + 0.6, E.PEDRA2)
	g:enfeite("CercaViva", e[1] - 2.8, e[1] - 0.6, -1.4, 2.6, e[3] + 1, e[4] + 2.8, World.folha, Enum.Material.Grass)
	g:enfeite("CercaViva", e[1] - 0.6, -1177, -1.4, 2.6, e[4] + 0.6, e[4] + 2.8, World.folha, Enum.Material.Grass)
	canteiro(em(g, -1172.4, 0, 347.6), 5.6, s, World.folha:Lerp(World.verde, 0.45))
	canteiro(em(g, -1182, 0, 358), 5.6, s, World.folha)
	Moveis.bancoDePraca(em(g, -1185.2, 0, 348.6, -90))
	Moveis.bancoDePraca(em(g, -1164.6, 0, 351.6, 180))
	U.poste(em(g, -1178.6, 0, 351.8, 45))
	U.lixeiras(em(g, -1159.4, 0, 351.4, 180))
	-- balizadores na curva: ninguém corta caminho por cima do largo
	for i = 0, 5 do
		local a = math.rad(112 + i * 9.5)
		local r = A.CURVA[3] - 7
		local x, z = A.CURVA[1] + math.cos(a) * r, A.CURVA[2] + math.sin(a) * r
		g:coluna("Balizador", x, z, 0, 2.6, 0.9, I.ESCURO)
		g:coluna("Balizador", x, z, 2, 2.3, 0.96, World.amarelo, false)
	end
end

local function ilha(o: Kit.Obra)
	-- a grama da ilha fica 0,35 acima da calçada
	local g = o:grupo("IlhaDaRotatoria"):em(CFrame.new(A.ROTATORIA + Vector3.yAxis * 0.35))
	local s = Random.new(12)
	-- a árvore: tronco grosso com raízes e uma copa larga em camadas
	local casca = World.marrom:Lerp(World.abeto, 0.3)
	g:coluna("Tronco", 0, 0, -1, 13, 3, casca)
	for i = 0, 4 do
		local a = math.rad(i * 72 + 10)
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		g:barra("Raiz", d * 0.8 + Vector3.yAxis * 1.8, d * 3.6 - Vector3.yAxis * 0.2, 1, 1, casca)
		g:barra("Galho", Vector3.yAxis * 10.6, d * 6.4 + Vector3.yAxis * (15.4 + i % 2), 0.9, 0.9, casca)
	end
	local verdes = { World.folha, World.folha:Lerp(World.verde, 0.5), World.verde }
	for i = 0, 4 do
		local a = math.rad(i * 72 + 10)
		local c = em(g, math.cos(a) * 6.6, 17 + i % 2 * 1.6, math.sin(a) * 6.6, i * 27)
		c:enfeite("Folhas", -4.4, 4.4, -2.8, 2.8, -4.4, 4.4, verdes[i % 3 + 1], Enum.Material.Grass)
	end
	em(g, 0, 20.6, 0, 20):enfeite("Folhas", -5.8, 5.8, -3.6, 3.4, -5.8, 5.8, verdes[1], Enum.Material.Grass)
	em(g, 0.8, 25, -0.6, 52):enfeite("Folhas", -3.8, 3.8, -2.2, 2, -3.8, 3.8, verdes[2], Enum.Material.Grass)
	-- anel de flores e pedras baixas: quem dirige vê o outro lado
	local tipos = { "hortensia", "lavanda", "rosa", "flores" }
	for i = 0, 27 do
		local a = math.rad(i * 360 / 28)
		local r = 11.4 + (i % 2) * 1.5
		J.PLANTAS[tipos[i // 7 + 1]](em(g, math.cos(a) * r, 0, math.sin(a) * r), s)
	end
	for i, a in { 40, 160, 285 } do
		E.rocha(em(g, math.cos(math.rad(a)) * 7.4, 0.3, math.sin(math.rad(a)) * 7.4), 2.4 + i % 2 * 0.8, i)
	end
	for i = 0, 3 do
		local a = math.rad(45 + i * 90)
		local l = g:enfeite("Lampada", -0.5, 0.5, 0, 0.5, -0.5, 0.5, World.betula)
		l.CFrame = g.cf * CFrame.new(math.cos(a) * 5, 0.25, math.sin(a) * 5)
		PatioPecas.luz(l, 20, 0.9)
	end
	PatioPecas.noite(g)
end

-- Do balão ao barranco: um passeio curto de madeira e, na ponta, uma praça sobre o mar.
local function mirante(o: Kit.Obra, chao: Ruas.Chao)
	local g = o:grupo("Mirante"):em(CFrame.new(A.MIRANTE) * CFrame.Angles(0, math.rad(-90), 0))
	local madeira = World.carvalho:Lerp(World.abeto, 0.45)
	g:caixa("Piso", -12, 12, -2.4, -0.04, -3, 0.2, World.cinzaClaro, Mat.sidewalk)
	ChaleQuintal.deque(g, A.DEQUE, { { -12, 12, -4, 0.3 } }, function(x: number, z: number): number
		local p = g.cf * Vector3.new(x, 0, z)
		return math.min(chao.altura(p.X, p.Z) - A.CALCADA, -1.8)
	end, "tora", madeira, madeira)
	local y = 0.03
	for _, q in { { -9.4, 5, -90 }, { 9.4, 5, 90 }, { -11, 52, -90 }, { 11, 52, 90 } } do
		Moveis.bancoDePraca(em(g, q[1], y, q[2], q[3]))
	end
	for _, q in { { -10.6, 13.6 }, { 10.6, 13.6 }, { -12.4, 46 }, { 12.4, 46 }, { -12.4, 60 }, { 12.4, 60 } } do
		C.poste(em(g, q[1], y, q[2]))
	end
	for _, x in { -6, 6 } do
		local l = em(g, x, y, 59.4)
		l:coluna("Pe", 0, 0, 0, 3.4, 0.5, World.cinza)
		l:em(CFrame.new(0, 4, 0) * CFrame.Angles(math.rad(-6), 0, 0))
			:caixa("Luneta", -0.45, 0.45, -0.4, 0.5, -1.2, 1.2, World.cinzaClaro)
	end
	E.lixeira(em(g, 9.6, y, 10.6))
	-- balizadores: os carros dão a volta no balão, o mirante é de quem está a pé
	for x = -9, 9, 4.5 do
		g:coluna("Balizador", x, -2, 0, 2.6, 0.9, I.ESCURO)
		g:coluna("Balizador", x, -2, 2, 2.3, 0.96, World.amarelo, false)
	end
end

function A.construir(o: Kit.Obra, chao: Ruas.Chao)
	esquina(o)
	ilha(o)
	mirante(o, chao)
	local g = o:grupo("ArvoresDaRua")
	local cores = { World.folha:Lerp(World.verde, 0.5), World.folha, World.verde }
	for i, q in A.ARVORES do
		C.frondosa(em(g, q[1], chao.altura(q[1], q[2]) - 0.15, q[2], i * 37), 13 + i % 3, 8 + i % 2, cores[i % 3 + 1])
	end
end

return A
