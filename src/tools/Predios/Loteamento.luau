--!strict
-- O que fica em volta dos 15 terrenos da Rua do Retorno (VOX-30): a entrada com muro baixo e
-- jardim dos dois lados da rua, as árvores novas da calçada, o caminho com bancos que sai do
-- balão de retorno, o recanto e o mirante de madeira na beira do mar. Sem nada escrito.
--
-- O caminho usa as coordenadas do eixo da rua: origem na ponta dela (o meio do balão), z para a
-- frente (o mar) e x para o lado do trilho.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.PracaPecas)
local ChaleQuintal = require(script.Parent.ChaleQuintal)
local EstacaoLesteNatureza = require(script.Parent.EstacaoLesteNatureza)
local Geometria = require(script.Parent.Parent.Ruas.Geometria)
local HotelMoveis = require(script.Parent.HotelMoveis)
local J = require(script.Parent.MansaoJardim)
local Kit = require(script.Parent.Kit)
local Lotes = require(script.Parent.Parent.Lotes)
local Mansoes = require(script.Parent.Mansoes)
local Mata = require(script.Parent.MataPecas)
local Moveis = require(script.Parent.Moveis)
local Parcela = require(script.Parent.Parent.Lotes.Parcela)
local RuaDoRetorno = require(script.Parent.Parent.Lotes.RuaDoRetorno)
local Ruas = require(script.Parent.Parent.Ruas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local Terrenos = require(script.Parent.Terrenos)

local World = Style.World
local LENHO = Enum.Material.Wood

local Loteamento = {}

Loteamento.CENTRO = Vector3.new(1404, 0, -140) -- do lote "loteamento", que não é girado
Loteamento.LARGURA = 6 -- do caminho
-- curvas por 4 pontos: do balão ao campo, o ramo que passa pelo recanto e os dois até o mirante
Loteamento.CAMINHOS = {
	{ { 0, 32 }, { 2, 56 }, { -2, 78 }, { 0, 102 } },
	{ { 0, 102 }, { 4, 128 }, { 20, 146 }, { 16, 172 } },
	{ { 16, 172 }, { 13, 190 }, { 2, 196 }, { 0, 212 } },
	{ { 0, 102 }, { -10, 122 }, { -34, 126 }, { -35, 150 } },
	{ { -35, 150 }, { -36, 180 }, { -4, 184 }, { 0, 206 } },
}
Loteamento.RECANTO = { -35, 150, 7.5 } -- x, z e raio
Loteamento.MIRANTE = 211 -- z onde o deque começa
Loteamento.DEQUE = { { -13, 13, 0, 13 }, { -7, 7, 13, 22 } } -- x0, x1, z0, z1 a partir dali
-- x, z e para onde olha (graus: 0 = para a rua, 180 = para o mar)
Loteamento.BANCOS = {
	{ -5.4, 56, -90 },
	{ 5.4, 84, 90 },
	{ 9.2, 118, 110 },
	{ 22.5, 160, 100 },
	{ -42.6, 150, -90 },
	{ -27.4, 150, 90 },
	{ -22, 188, 150 },
}
Loteamento.POSTES = { { 5.4, 46 }, { -5.4, 74 }, { 5.6, 99 }, { 18, 138 }, { 15, 196 }, { -17, 114 }, { -43, 162 } }
-- poucas árvores e baixas, para não tapar o mar de quem mora nos terrenos grandes
Loteamento.ARVORES = {
	{ "frondosa", -9, 146 },
	{ "oliveira", 30, 122 },
	{ "cerejeira", -28, 114 },
	{ "bordo", -46, 142 },
	{ "oliveira", 34, 178 },
	{ "cerejeira", -10, 172 },
	{ "oliveira", -40, 186 },
}
Loteamento.ENTRADA = 48 -- s onde começa o muro da entrada

type Ponto = { p: Vector3, n: Vector3, s: number, lado: number }

local function sobre(via: Ruas.Via, s: number, lado: number, longe: number): Ponto
	local p = Ruas.pontoEm(via.am, via.ys, math.clamp(s, 0, via.comprimento))
	local a = Ruas.pontoEm(via.am, via.ys, math.clamp(s - 3, 0, via.comprimento - 1))
	local b = Ruas.pontoEm(via.am, via.ys, math.clamp(s + 3, 1, via.comprimento))
	local nx, nz = Geometria.normal(b.X - a.X, b.Z - a.Z)
	local n = Vector3.new(nx, 0, nz) * lado
	return { p = p + n * longe, n = n, s = s, lado = lado }
end

-- O eixo da rua, no nível da calçada.
function Loteamento.eixo(): CFrame
	local via = Terrenos.contexto().via
	local p, dx, dz = Ruas.pontoEm(via.am, via.ys, via.comprimento)
	local d = Vector3.new(dx, 0, dz).Unit
	local o = p + Vector3.yAxis * Ruas.TOPO_CALCADA
	return CFrame.lookAt(o, o - d)
end

local trilhas: { { { number } } } = {}
for _, q in Loteamento.CAMINHOS do
	local pontos = {}
	for i = 0, 16 do
		local t = i / 16
		local u = 1 - t
		local a, b, c, d = u ^ 3, 3 * u * u * t, 3 * u * t * t, t ^ 3
		table.insert(pontos, {
			a * q[1][1] + b * q[2][1] + c * q[3][1] + d * q[4][1],
			a * q[1][2] + b * q[2][2] + c * q[3][2] + d * q[4][2],
		})
	end
	table.insert(trilhas, pontos)
end
Loteamento.TRILHAS = trilhas

-- Distância até a beira do pavimento mais perto (negativo: em cima dele).
function Loteamento.atePiso(x: number, z: number): number
	local r = Loteamento.RECANTO
	local d = math.sqrt((x - r[1]) ^ 2 + (z - r[2]) ^ 2) - r[3]
	for _, pontos in trilhas do
		for i = 1, #pontos - 1 do
			local a, b = pontos[i], pontos[i + 1]
			local dx, dz = b[1] - a[1], b[2] - a[2]
			local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
			local px, pz = a[1] + dx * t - x, a[2] + dz * t - z
			d = math.min(d, math.sqrt(px * px + pz * pz) - Loteamento.LARGURA / 2)
		end
	end
	return d
end

local function noDeque(x: number, z: number, folga: number): boolean
	for _, a in Loteamento.DEQUE do
		local zd = z - Loteamento.MIRANTE
		if x > a[1] - folga and x < a[2] + folga and zd > a[3] - folga and zd < a[4] + folga then
			return true
		end
	end
	return false
end

-- Altura natural do chão num ponto do mundo, contada da calçada.
local function natural(p: Vector3): number
	return Mansoes.contexto().chao.altura(p.X, p.Z) - Loteamento.eixo().Position.Y
end

-- Dentro de algum dos 15 terrenos (com `folga` em volta)?
local function emTerreno(p: Vector3, folga: number): boolean
	for _, q in Terrenos.contexto().parcelas do
		local l = q.cf:PointToObjectSpace(p)
		if Parcela.dentro(q, l.X, l.Z) > -folga then
			return true
		end
	end
	return false
end

-- Altura do chão junto do caminho: no nível dele, descendo devagar até o campo.
function Loteamento.solo(x: number, z: number): number
	local h = natural(Loteamento.eixo() * Vector3.new(x, 0, z))
	if h < -4 then
		return h
	end
	local t = math.clamp((Loteamento.atePiso(x, z) - 4) / 22, 0, 1)
	t = t * t * (3 - 2 * t)
	return -0.3 + (h + 0.3) * t
end

local GRAMA, RALA, TERRA = Enum.Material.Grass, Enum.Material.LeafyGrass, Enum.Material.Ground

-- O jardim da entrada vai de `ENTRADA` até o primeiro terreno de cada lado.
local JARDIM = 13.5 -- da calçada para dentro

local function noJardim(p: Vector3): boolean
	local via = Terrenos.contexto().via
	local s = Lotes.projetar(via, p.X, p.Z)
	local q = sobre(via, s, 1, 0)
	local d = (p - q.p):Dot(q.n)
	local lado = if d >= 0 then 1 else -1
	local longe = math.abs(d) - via.total / 2
	return s > Loteamento.ENTRADA - 1 and s < RuaDoRetorno.INICIO[lado] and longe > -0.3 and longe < JARDIM
end

function Loteamento.terreno(x: number, z: number): (number?, Enum.Material)
	local p = Loteamento.CENTRO + Vector3.new(x, 0, z)
	local e = Loteamento.eixo():PointToObjectSpace(Vector3.new(p.X, Loteamento.eixo().Position.Y, p.Z))
	local raio = math.sqrt(e.X * e.X + e.Z * e.Z)
	if raio < 34 then
		return -1.3, TERRA -- debaixo do balão: a grama furava a calçada
	end
	if emTerreno(p, 0.5) then
		return nil, GRAMA
	end
	if noJardim(p) then
		return -0.35, RALA
	end
	if e.Z < 20 or raio < 34.4 then
		return nil, GRAMA
	end
	if noDeque(e.X, e.Z, 3) then
		return math.min(natural(p), -1.8), TERRA
	end
	local d = Loteamento.atePiso(e.X, e.Z)
	if d < 0.4 then
		return -0.8, TERRA -- perto do caminho só há grama rala: nada fura o pavimento
	elseif d > 27 or natural(p) < -4 then
		return nil, GRAMA
	end
	return Loteamento.solo(e.X, e.Z), if d < 9 then RALA else GRAMA
end

local function perto(lista: { Vector3 }, p: Vector3, r: number): boolean
	for _, q in lista do
		if (q.X - p.X) ^ 2 + (q.Z - p.Z) ^ 2 < r * r then
			return true
		end
	end
	return false
end

-- Onde vão as árvores da calçada: fora das entradas dos terrenos e do balão.
function Loteamento.calcadas(): { Ponto }
	local ctx = Terrenos.contexto()
	local via = ctx.via
	local pontos: { Ponto } = {}
	for lado = -1, 1, 2 do
		for s = 54, via.comprimento - 40, 21 do
			for _, vai in { 0, 4, -4, 8, -8 } do
				local q = sobre(via, s + (lado + 1) * 5 + vai, lado, via.total / 2 - 5.6)
				local pode = q.s < via.comprimento - 34
				-- a frente da Estação Leste e a faixa de pedestres ficam abertas
				local praca = q.s > RuaDoRetorno.ESTACAO[1] + 2 and q.s < RuaDoRetorno.ESTACAO[2] - 2
				local faixa = math.abs(q.s - RuaDoRetorno.TRAVESSIA) < 8
				if (lado == 1 and praca) or (lado == -1 and faixa) then
					pode = false
				end
				for id, p in ctx.parcelas do
					local l = p.cf:PointToObjectSpace(q.p)
					if l.Z > -20 and l.Z < 8 and math.abs(l.X) < 60 then
						local f = Terrenos.FICHAS[id]
						pode = pode and math.abs(l.X - f.entrada) > 8 and math.abs(l.X - f.placa) > 4
					end
				end
				for _, outro in pontos do
					pode = pode and (outro.p - q.p).Magnitude > 13
				end
				if pode then
					table.insert(pontos, q)
					break
				end
			end
		end
	end
	return pontos
end

local PEDRA = World.pedra:Lerp(World.arenito, 0.35)

-- Os outros lotes da cidade em volta (nem áreas, nem terrenos): nada daqui entra neles.
local function vizinhosDaRua(): { Lotes.Lote }
	local lista = {}
	for _, l in Lotes.ler() do
		if not l.area and l.tipo ~= "terreno" then
			table.insert(lista, l)
		end
	end
	return lista
end

-- Um lado da entrada: floreira na calçada, muro baixo de pedra entre dois pilares e o jardim.
local function entrada(o: Kit.Obra, lado: number, s: Random, vizinhos: { Lotes.Lote })
	local via = Terrenos.contexto().via
	local de, ate = Loteamento.ENTRADA, RuaDoRetorno.INICIO[lado]
	local meio = sobre(via, (de + ate) / 2, lado, via.total / 2)
	local base = CFrame.lookAt(meio.p, meio.p - meio.n) + Vector3.yAxis * Ruas.TOPO_CALCADA
	local g = o:grupo("Entrada"):em(base)
	local m = (ate - de) / 2
	-- terra e flores entre a calçada e o muro
	g:enfeite("Terra", -m + 1, m - 1, -0.6, 0.06, 0.1, 3, World.marrom, TERRA)
	local flores = { "lavanda", "flores", "lavanda", "rosa", "capim" }
	for i = 0, math.floor((2 * m - 6) / 2.1) do
		local x = -m + 3 + i * 2.1
		J.PLANTAS[flores[i % #flores + 1]](g:em(CFrame.new(x, 0, 1.5 + s:NextNumber(-0.3, 0.3))), s)
	end
	-- o muro sobe nas pontas
	g:caixa("Muro", -m + 2.4, m - 2.4, -1.8, 2.3, 3.2, 4.6, PEDRA, Enum.Material.Rock)
	g:caixa("Muro", -m + 2.4, m - 2.4, 2.3, 2.65, 3, 4.8, World.quartzo, Enum.Material.Concrete)
	for _, k in { -1, 1 } do
		local a, b = math.min(k * (m - 2.4), k * (m - 9)), math.max(k * (m - 2.4), k * (m - 9))
		g:caixa("Muro", a, b, 2.65, 3.7, 3.2, 4.6, PEDRA, Enum.Material.Rock)
		g:caixa("Muro", a, b, 3.7, 4.05, 3, 4.8, World.quartzo, Enum.Material.Concrete)
		C.pilar(g:em(CFrame.new(k * (m - 1.4), 0, 3.9)), 5.2)
	end
	g:enfeite("CercaViva", -m + 3, m - 3, -0.8, 3.1, 4.9, 6.9, World.folha:Lerp(World.verde, 0.4), GRAMA)
	local function livre(x: number, z: number, folga: number): boolean
		local p = g.cf * Vector3.new(x, 0, z)
		for _, l in vizinhos do
			if Lotes.distancia(l, p.X, p.Z) <= folga then
				return false
			end
		end
		return true
	end
	-- atrás do muro, árvores floridas e canteiros (ao lado de um prédio, só o que couber)
	local arvores = { "jacaranda", "oliveira", "cerejeira" }
	local n = math.max(2, math.floor(2 * m / 13))
	for i = 1, n do
		local x = -m + (i - 0.5) * 2 * m / n
		if livre(x, 10.4, 4) then
			J.ARVORES[arvores[(i + lado) % #arvores + 1]](g:em(CFrame.new(x, -0.4, 10.4 + s:NextNumber(-0.6, 0.6))), s)
		end
		if i < n and livre(x + m / n, 9, 1.4) then
			J.PLANTAS[if i % 2 == 0 then "hortensia" else "arbusto"](g:em(CFrame.new(x + m / n, -0.3, 9)), s)
		end
	end
end

-- Árvore nova: tronco fino preso em duas estacas, copa pequena e alta.
local function arvoreNova(b: Kit.Obra, s: Random, cor: Color3)
	b:enfeite("Canteiro", -1.7, 1.7, -0.4, 0.06, -1.7, 1.7, World.cinza)
	b:enfeite("Terra", -1.4, 1.4, 0, 0.1, -1.4, 1.4, World.marrom, TERRA)
	for _, x in { -1, 1 } do
		b:caixa("Tutor", x - 0.12, x + 0.12, -1, 4.6, -0.12, 0.12, World.betula, LENHO)
		b:enfeite("Tutor", math.min(0, x), math.max(0, x), 3.9, 4.1, -0.06, 0.06, World.marrom)
	end
	C.frondosa(b:em(CFrame.Angles(0, s:NextNumber(0, 6), 0)), s:NextNumber(12.5, 14), s:NextNumber(5.4, 6.4), cor)
end

local function mirante(o: Kit.Obra)
	local g = o:grupo("Mirante"):em(CFrame.new(0, 0, Loteamento.MIRANTE))
	local madeira = World.carvalho:Lerp(World.abeto, 0.45)
	ChaleQuintal.deque(g, Loteamento.DEQUE, { { -4, 4, -8, 0.3 } }, function(x: number, z: number): number
		return math.min(natural(g.cf * Vector3.new(x, 0, z)), -1.8)
	end, "tora", madeira, madeira)
	-- pérgola em cima dos bancos, virada para o mar
	local p = g:em(CFrame.new(0, 0.03, 5))
	for _, x in { -11, -5, 5, 11 } do
		for _, z in { -2.6, 2.6 } do
			p:caixa("Pilar", x - 0.3, x + 0.3, 0, 8.2, z - 0.3, z + 0.3, madeira, LENHO)
		end
	end
	for _, z in { -2.6, 2.6 } do
		p:enfeite("Viga", -12, 12, 8.2, 8.8, z - 0.25, z + 0.25, madeira, LENHO)
	end
	for i = 0, 12 do
		p:enfeite("Ripa", -11.4 + i * 1.9 - 0.15, -11.4 + i * 1.9 + 0.15, 8.8, 9.2, -3.6, 3.6, madeira, LENHO)
	end
	for _, x in { -8, 8 } do
		Moveis.bancoDePraca(p:em(CFrame.new(x, 0, -0.6) * CFrame.Angles(0, math.pi, 0)))
	end
	local l = g:em(CFrame.new(0, 0.03, 19.8))
	l:coluna("Pe", 0, 0, 0, 3.4, 0.5, HotelMoveis.METAL)
	l:coluna("Pe", 0, 0, 0, 0.3, 1.6, HotelMoveis.METAL)
	l:em(CFrame.new(0, 4, 0) * CFrame.Angles(math.rad(6), 0, 0))
		:caixa("Luneta", -0.45, 0.45, -0.4, 0.5, -1.2, 1.2, World.cinzaClaro)
	for _, x in { -11.5, 11.5 } do
		C.poste(g:em(CFrame.new(x, 0.03, 11.4)))
	end
end

local function caminho(o: Kit.Obra)
	local s = Random.new(3107)
	local g = o:grupo("Caminho")
	for _, pontos in trilhas do
		J.faixa(g, pontos, Loteamento.LARGURA, "travertino")
	end
	-- o recanto: um círculo de pavimento com bancos
	local r = Loteamento.RECANTO
	local piso = J.PISOS.travertino
	local disco = g:em(CFrame.new(r[1], 0, r[2])):coluna("Largo", 0, 0, -1.5, J.TOPO + 0.02, r[3] * 2, piso[1])
	disco.Material = piso[2]
	for _, q in Loteamento.BANCOS do
		local b = g:em(CFrame.new(q[1], -0.05, q[2]) * CFrame.Angles(0, math.rad(q[3]), 0))
		b:caixa("Base", -3.4, 3.4, -1.6, 0.05, -1.6, 1.6, World.cinzaClaro, Enum.Material.Slate)
		Moveis.bancoDePraca(b)
	end
	for _, q in Loteamento.POSTES do
		C.poste(g:em(CFrame.new(q[1], Loteamento.solo(q[1], q[2]), q[2])))
	end
	for _, q in Loteamento.ARVORES do
		J.ARVORES[q[1]](g:em(CFrame.new(q[2], Loteamento.solo(q[2], q[3]) - 0.3, q[3])), s)
	end
	mirante(o)

	local function livre(x: number, z: number, folga: number): boolean
		for _, lista in { Loteamento.BANCOS, Loteamento.POSTES } do
			for _, q in lista do
				if (q[1] - x) ^ 2 + (q[2] - z) ^ 2 < (3 + folga) ^ 2 then
					return false
				end
			end
		end
		for _, q in Loteamento.ARVORES do
			if (q[2] - x) ^ 2 + (q[3] - z) ^ 2 < 4 then
				return false
			end
		end
		return Loteamento.atePiso(x, z) > folga and not noDeque(x, z, 2)
	end
	-- entre os dois terrenos grandes, canteiros dos dois lados do caminho
	local v = o:grupo("Campo")
	local canteiro = { "lavanda", "capim", "hortensia", "flores", "arbusto", "rosa" }
	local k = 0
	for z = 40, 97, 2.6 do
		for _, x in { -7.2, 7.2 } do
			k += 1
			local px, pz = x + s:NextNumber(-0.5, 0.5), z + s:NextNumber(-0.6, 0.6)
			if livre(px, pz, 1) then
				J.PLANTAS[canteiro[(k * 5 + k // 4) % #canteiro + 1]](v:em(CFrame.new(px, -0.35, pz)), s)
			end
		end
	end
	-- o campo até a beira do mar: capim, flores e pedras em manchas
	for z = 102, 232, 7 do
		for x = -63, 63, 7 do
			local px, pz = x + s:NextNumber(-2.6, 2.6), z + s:NextNumber(-2.6, 2.6)
			local w = o.cf * Vector3.new(px, 0, pz)
			local h = Loteamento.solo(px, pz)
			local mancha = math.noise(px / 16, pz / 16, 4.4)
			if h < -7 or mancha < -0.08 or not livre(px, pz, 1.6) or emTerreno(w, 2) then
				continue
			end
			local em = v:em(CFrame.new(px, h - 0.15, pz))
			local sorte = s:NextNumber()
			if h < -2.4 or sorte < 0.1 then
				Mata.pedrinha(em, s:NextNumber(0.7, if h < -2.4 then 2.6 else 1.4), s)
			elseif sorte < 0.55 then
				Mata.capim(em, s:NextNumber(1.6, 3.2), s)
			elseif sorte < 0.88 then
				Mata.flores(em, s)
			else
				Mata.arbusto(em, s:NextNumber(1, 1.8), s)
			end
		end
	end
end

-- Beiras verdes atrás dos terrenos: de s até s, lado, de onde até onde (do meio da rua).
Loteamento.BEIRAS = {
	{ 96, 432, 1, 71, 104 },
	{ 90, 432, -1, 75, 128 },
}
-- E os campos em volta dos terrenos grandes, no eixo do caminho: x0, x1, z0, z1.
Loteamento.CAMPOS = {
	{ -170, -88, 4, 150 }, -- até a praia do lado de dentro da curva
	{ 88, 104, 0, 100 }, -- junto do trilho
	{ 62, 100, 104, 210 },
}

local function verde(o: Kit.Obra)
	local ctx = Terrenos.contexto()
	local via = ctx.via
	local trilho = Mansoes.contexto().trilho
	local chao = Mansoes.contexto().chao
	local s = Random.new(5519)
	local postes: { Vector3 } = {}
	local ruas = workspace:FindFirstChild("Ruas")
	for _, p in if ruas then ruas:GetDescendants() else {} do
		if p.Name == "Poste" and p:IsA("Model") then
			table.insert(postes, p:GetPivot().Position)
		end
	end

	local g = o:grupo("ArvoresDaRua")
	local cores =
		{ World.roxo:Lerp(World.quartzo, 0.4), World.folha:Lerp(World.verde, 0.3), World.folha:Lerp(World.lima, 0.35) }
	for i, q in Loteamento.calcadas() do
		if not perto(postes, q.p, 6) then
			local b = g:em(CFrame.lookAt(q.p, q.p + q.n) + Vector3.yAxis * Ruas.TOPO_CALCADA)
			arvoreNova(b, s, cores[i % #cores + 1])
		end
	end

	local vizinhos = vizinhosDaRua()
	local mata = o:grupo("Verde")
	local postas: { Vector3 } = {}
	local arvores = { "pinheiro", "copada", "pinheiro", "frondosa", "oliveira" }
	local function planta(em: Vector3, mancha: number, corte: number)
		local h = chao.altura(em.X, em.Z)
		local arvore = mancha > corte
		local r = if arvore then 5 else 2
		if h < 5 or perto(postas, em, 7) or emTerreno(em, r) or Mansoes.perto(trilho, em.X, em.Z, 11 + r) then
			return
		end
		if EstacaoLesteNatureza.naFaixa(em) then
			return -- a mata da linha do trem é de lá
		end
		for _, v in Mansoes.contexto().vias do
			if Mansoes.perto(v.am, em.X, em.Z, v.total / 2 + r) then
				return
			end
		end
		for _, l in vizinhos do
			if Lotes.distancia(l, em.X, em.Z) <= r then
				return
			end
		end
		local b = mata:em(CFrame.new(em.X, h - 0.3, em.Z) * CFrame.Angles(0, s:NextNumber(0, 6), 0))
		if arvore then
			J.ARVORES[arvores[s:NextInteger(1, #arvores)]](b, s)
		elseif s:NextNumber() < 0.6 then
			Mata.arbusto(b, s:NextNumber(1.2, 2.2), s)
		else
			Mata.capim(b, s:NextNumber(2, 3.4), s)
		end
		table.insert(postas, em)
	end
	for k, t in Loteamento.BEIRAS do
		for q = t[1], t[2], 8 do
			for longe = t[4], t[5], 8 do
				local em = sobre(via, q + s:NextNumber(-3.5, 3.5), t[3], longe + s:NextNumber(-3, 3)).p
				planta(em, math.noise(em.X / 24, em.Z / 24, 7.5 + k), -0.05)
			end
		end
	end
	local eixo = Loteamento.eixo()
	for k, t in Loteamento.CAMPOS do
		for x = t[1], t[2], 9 do
			for z = t[3], t[4], 9 do
				local em = eixo * Vector3.new(x + s:NextNumber(-3.5, 3.5), 0, z + s:NextNumber(-3.5, 3.5))
				planta(em, math.noise(em.X / 26, em.Z / 26, 3.5 + k), 0.04)
			end
		end
	end
end

function Loteamento.construir(modelo: Model, _cf: CFrame)
	local mundo = Kit.nova(modelo, CFrame.identity)
	local s = Random.new(811)
	local vizinhos = vizinhosDaRua()
	entrada(mundo, 1, s, vizinhos)
	entrada(mundo, -1, s, vizinhos)
	verde(mundo)
	caminho(Kit.nova(modelo, Loteamento.eixo()))
end

-- Para conferir a pé (Andar.perdidos), em coordenadas do eixo da rua.
function Loteamento.alvos(): { [string]: Vector3 }
	local r = Loteamento.RECANTO
	return {
		campo = Vector3.new(0, 0, 102),
		recanto = Vector3.new(r[1], 0, r[2]),
		mirante = Vector3.new(0, 0, Loteamento.MIRANTE + 10),
		ponta = Vector3.new(4, 0, Loteamento.MIRANTE + 19),
		pergola = Vector3.new(8, 0, Loteamento.MIRANTE + 6.6),
	}
end

function Loteamento.planta(): { [string]: any }
	local c = Loteamento.CENTRO
	return setmetatable({}, {
		__index = function(_, campo: string): any
			if campo == "construir" then
				return Loteamento.construir
			elseif campo == "semChao" or campo == "natural" then
				return true
			elseif campo == "altura" then
				return Loteamento.eixo().Position.Y
			elseif campo == "faixa" then
				return { -16, 8 }
			elseif campo == "alem" then
				-- o balão, o caminho até o mar e os dois lados da entrada
				return {
					{ 1206 - c.X, 1486 - c.X, -206 - c.Z, -70 - c.Z },
					{ 900 - c.X, 1010 - c.X, -60 - c.Z, 70 - c.Z },
				}
			elseif campo == "terreno" then
				return Loteamento.terreno
			end
			return nil
		end,
	}) :: any
end

return Loteamento
