--!strict
-- A praia (VOX-27): tudo o que fica na areia entre os prédios da costa. Calçadão de ondas, dois
-- caminhos de tábuas, quadras, quiosques, guaritas, fogueira, redário, guarda-sóis, coqueiros,
-- dunas com capim, pedras, barcos e, no lado de cima, a mata baixa da orla. Quase sem texto.
--
-- Tudo em coordenadas do mundo. O chão é lido do terreno de verdade; ruas e lotes ficam livres.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Alcas = require(script.Parent.Parent.Ruas.Alcas)
local B = require(script.Parent.PraiaPecas)
local C = require(script.Parent.PracaPecas)
local Geometria = require(script.Parent.Parent.Ruas.Geometria)
local Kit = require(script.Parent.Kit)
local Lotes = require(script.Parent.Parent.Lotes)
local MataPecas = require(script.Parent.MataPecas)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Ruas = require(script.Parent.Parent.Ruas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local U = require(script.Parent.UrbanoPecas)

local World = Style.World
local Mat = Style.Material
local TABUA = Mat.boardwalk
local em = P.em

local Praia = {}

Praia.NIVEL = 0.3 -- nível do mar no mundo
Praia.CALCADAO = { -896, -760, 899, 927 } -- x0, x1, z0, z1
Praia.PISO = 13.2 -- a mesma altura da calçada das ruas

function Praia.planta(): any
	return { construir = Praia.construir, semChao = true, natural = true, altura = 12 }
end

-- Pixel do mapa (desenho do dono) para o mundo.
local function w(px: number, py: number): (number, number)
	return (px - 700) * 2.5, (py - 640) * 2.5
end

type Lugar = {
	chao: (number, number) -> (number, Enum.Material?),
	livre: (number, number, number) -> boolean,
	marcar: (number, number, number) -> (),
}

local function lugar(): Lugar
	local ilha = Ruas.chaoDaIlha()
	local rede = Ruas.montar(ilha)
	local filtro = RaycastParams.new()
	filtro.FilterType = Enum.RaycastFilterType.Include
	filtro.FilterDescendantsInstances = { workspace.Terrain }
	filtro.IgnoreWater = true
	local lotes = {}
	for _, l in Lotes.ler() do
		if not l.area then
			table.insert(lotes, l)
		end
	end
	local perto = {}
	for _, v in rede.vias do
		for _, a in v.am do
			if a.x < -500 and a.z > 480 then
				table.insert(perto, v)
				break
			end
		end
	end
	local postas: { { number } } = {}
	local c = Praia.CALCADAO
	return {
		chao = function(x: number, z: number): (number, Enum.Material?)
			local r = workspace:Raycast(Vector3.new(x, 60, z), Vector3.new(0, -120, 0), filtro)
			if r then
				return r.Position.Y, r.Material
			end
			return ilha.altura(x, z), nil
		end,
		livre = function(x: number, z: number, r: number): boolean
			if x > c[1] - r and x < c[2] + r and z > c[3] - 4 - r and z < c[4] + 6 + r then
				return false
			elseif x < -1285 + r and math.abs(z - 875) < 12 + r then
				return false -- o píer
			end
			for _, p in postas do
				if Geometria.dist(p[1], p[2], x, z) < p[3] + r then
					return false
				end
			end
			for _, l in lotes do
				if Lotes.distancia(l, x, z) < 2.5 + r then
					return false
				end
			end
			for _, v in perto do
				local _, d = Alcas.projetar(v.am, x, z)
				if d < v.total / 2 + 1.5 + r then
					return false
				end
			end
			if rede.trem then
				local _, d = Alcas.projetar(rede.trem.am, x, z)
				if d < 18 + r then
					return false
				end
			end
			return true
		end,
		marcar = function(x: number, z: number, r: number)
			table.insert(postas, { x, z, r })
		end,
	}
end

---------------------------------------------------------------------------------------------
-- Calçadão e caminhos

local function calcadao(o: Kit.Obra)
	local c, y = Praia.CALCADAO, Praia.PISO
	local x0, x1, z0, z1 = c[1], c[2], c[3], c[4]
	o:caixa("Calcadao", x0, x1, y - 5, y, z0, z1, B.BRANCO, Mat.sidewalk)
	-- ondas pretas, de ponta a ponta
	local passo, alto = 3.2, 1.7
	for k = 0, 4 do
		local z = z0 + 3.4 + k * 5.3
		for i = 0, math.floor((x1 - x0) / passo) - 1 do
			local a, b = x0 + i * passo, x0 + (i + 1) * passo
			local function onda(x: number): Vector3
				return Vector3.new(x, y + 0.02, z + math.sin((x - x0) * math.pi / 9.6) * alto)
			end
			o:barra("Onda", onda(a), onda(b), 2.1, 0.06, World.preto:Lerp(World.cinza, 0.25))
		end
	end
	o:caixa("Guia", x0, x1, y - 5, y + 0.35, z1, z1 + 0.8, World.cinzaClaro)
	for _, x in { x0 + 24, x0 + 68, x1 - 24 } do
		o:caixa("Degrau", x - 7, x + 7, y - 5, y - 0.6, z1 + 0.8, z1 + 3, World.cinzaClaro)
	end
	for i = 0, 5 do
		local x = x0 + 12 + i * 22.4
		local g = em(o, x, y, z1 - 3)
		g:coluna("Canteiro", 0, 0, -1, 0.8, 5, B.BRANCO)
		g:coluna("Areia", 0, 0, 0.8, 0.9, 4.4, World.arenito, false)
		B.coqueiro(em(g, 0, 0.6, 0), 18 + i * 5 % 6, if i % 2 == 0 then 3 else -2.6)
		if i < 5 then
			Moveis.bancoDePraca(em(o, x + 11.2, y, z1 - 2.6, 180))
			B.lampiao(em(o, x + 5.6, y, z1 - 1, 180), 12)
		end
	end
	U.lixeiras(em(o, x0 + 44, y, z1 - 2))
	U.bicicletario(em(o, x1 - 14, y, z0 + 4), 6, { World.vermelho, World.azul, World.amarelo, World.verde })
end

-- Caminho de tábuas por cima da areia, passando pelos pontos (em pixels do mapa).
local function caminho(o: Kit.Obra, L: Lugar, pontos: { { number } }, largura: number)
	local g = o:grupo("Caminho")
	local n = 0
	for i = 1, #pontos - 1 do
		local ax, az = w(pontos[i][1], pontos[i][2])
		local bx, bz = w(pontos[i + 1][1], pontos[i + 1][2])
		local c = Geometria.dist(ax, az, bx, bz)
		local k = math.floor(c / 3 + 0.5)
		for j = 0, k - 1 do
			local function em3(t: number): Vector3
				local x, z = ax + (bx - ax) * t, az + (bz - az) * t
				return Vector3.new(x, (L.chao(x, z)) + 0.12, z)
			end
			local a, b = em3(j / k), em3((j + 1) / k)
			local p = g:em(CFrame.lookAt((a + b) / 2, b))
			n += 1
			local m = largura / 2 + (n * 7 % 5) * 0.12
			local cor = if n % 3 == 0 then B.DEQUE:Lerp(B.CLARA, 0.2) else B.DEQUE
			p:caixa("Tabua", -m, m, -0.5, 0.12, -1.42, 1.42, cor, TABUA)
			if j % 2 == 0 then
				L.marcar((a.X + b.X) / 2, (a.Z + b.Z) / 2, largura / 2 + 0.6)
			end
			if n % 14 == 7 then
				local s = if n % 28 == 7 then 1 else -1
				B.tocha(p:em(CFrame.new(s * (largura / 2 + 1.4), 0, 0)))
			end
		end
	end
end

---------------------------------------------------------------------------------------------
-- Lugares fixos

local function fixos(o: Kit.Obra, L: Lugar)
	-- põe uma peça no chão de (px, py), virada `graus`, e guarda `r` studs em volta
	local function por(px: number, py: number, graus: number, r: number, sobe: number?): Kit.Obra
		local x, z = w(px, py)
		L.marcar(x, z, r)
		return em(o, x, (L.chao(x, z)) + (sobe or 0), z, graus)
	end
	B.quadra(por(398, 1036, 0, 28), 44, 24, true)
	B.quadra(por(392, 1062, 0, 38, 0.1), 60, 34, false)
	B.quiosque(por(349, 1021, 0, 13, 0.6), World.ciano, "quiosque")
	B.quiosque(por(374, 1021, 0, 13, 0.6), World.laranja, "quiosque")
	local a = por(424, 1022, 180, 9)
	B.pranchas(em(a, -4, 0, 0), 5, 0)
	B.caiaque(em(a, 6, 0, 0, 10), World.amarelo)
	B.caiaque(em(a, 9.4, 0, 0.6, 4), World.vermelho)
	a:ponto("aluguel_de_prancha", 0, 3, -5, 180)
	-- guaritas viradas para o mar (sul), com a escada para a areia seca
	B.guarita(por(366, 1088, 180, 13))
	B.guarita(por(300, 1076, 180, 13))
	B.guarita(por(446, 1034, 150, 13))
	B.fogueira(por(268, 1070, 0, 13))
	-- redário embaixo dos coqueiros, na sombra da orla
	for i, q in { { 352, 936 }, { 364, 944 }, { 376, 936 }, { 370, 960 }, { 356, 966 } } do
		local g = por(q[1], q[2], i * 40, 9)
		B.rede(g, B.VIVAS[i + 1])
		g:ponto("rede", 0, 3, -3.4, 180)
	end
	-- duchas perto dos degraus do calçadão
	for i, px in { 346, 356, 390 } do
		B.chuveiro(por(px, 1014.4, 0, 4, 0.2))
		if i == 2 then
			U.lixeiras(por(361, 1014, 0, 3))
		end
	end
	-- mirante da ponta norte
	local g = por(178, 920, 90, 13)
	g:caixa("Mirante", -8, 8, -6, 0.6, -7, 7, B.DEQUE, TABUA)
	g:caixa("Degrau", -3, 3, -6, 0, 7, 9, B.DEQUE, TABUA)
	g:guarda("x", -6.6, -8, 8, 0.6, B.VIGA)
	for _, x in { -7.7, 7.7 } do
		g:guarda("z", x, -6.6, 7, 0.6, B.VIGA)
	end
	Moveis.bancoDePraca(em(g, 0, 0.6, 2))
	B.sombreiro(em(g, 5, 0.6, 3))
	g:ponto("mirante", 0, 3.6, -3, 0)
	-- jangadas e barcos puxados na areia, com redes de pesca secando
	for i, q in { { 206, 1014, 80 }, { 201, 1022, 95 }, { 209, 1030, 70 } } do
		local b = por(q[1], q[2], q[3], 9, 0.2)
		if i == 2 then
			B.barco(b, World.azul, B.BRANCO)
		else
			B.jangada(b, if i == 1 then World.laranja else B.BRANCO)
		end
	end
	B.barco(por(446, 1024, -60, 8, 0.2), World.vermelho, World.amarelo)
	-- toldos grandes de sombra perto do futebol
	for i, px in { 330, 342 } do
		local s = por(px, 1072, i * 12, 9)
		for _, x in { -6, 6 } do
			for _, z in { -4.5, 4.5 } do
				B.poste(s, x, z, -2, if z > 0 then 8 else 10, 0.5)
			end
		end
		B.viga(
			s,
			"Toldo",
			Vector3.new(0, 10.1, -5.4),
			Vector3.new(0, 8, 5.4),
			13.4,
			0.2,
			if i == 1 then World.amarelo else World.ciano
		)
		for k = 0, 2 do
			B.espreguicadeira(em(s, -4 + k * 4, 0, 0, 180), B.VIVAS[k + i + 1])
		end
	end
	-- raias de boias no mar, na frente das guaritas
	for i = 0, 16 do
		local x, z = w(276 + i * 10, 1140 - math.abs(i - 8) * 1.6)
		B.boiaDoMar(em(o, x, Praia.NIVEL, z), if i % 2 == 0 then World.laranja else World.amarelo)
	end
end

---------------------------------------------------------------------------------------------
-- O que se espalha

local COPAS = { World.folha, World.folha:Lerp(World.verde, 0.5), World.verde }

-- Tenta pôr `n` peças em lugares sorteados do retângulo { px0, px1, py0, py1 } que passem no
-- teste da altura (e do material, se vier). A peça recebe o lugar e o sorteio.
local function espalhar(
	o: Kit.Obra,
	L: Lugar,
	s: Random,
	area: { number },
	n: number,
	r: number,
	altura: { number },
	materiais: { [Enum.Material]: boolean }?,
	peca: (Kit.Obra, Random) -> (),
	virada: number?
)
	local postas = 0
	for _ = 1, n * 14 do
		if postas >= n then
			return
		end
		local x, z = w(s:NextNumber(area[1], area[2]), s:NextNumber(area[3], area[4]))
		local y, material = L.chao(x, z)
		if y < altura[1] or y > altura[2] then
			continue
		elseif materiais and material and not materiais[material] then
			continue
		elseif not L.livre(x, z, r) then
			continue
		end
		local graus = if virada then virada + s:NextNumber(-22, 22) else s:NextNumber(0, 360)
		peca(em(o, x, y, z, graus), s)
		L.marcar(x, z, r)
		postas += 1
	end
end

local SO_AREIA = { [Enum.Material.Sand] = true }
local SO_GRAMA = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true, [Enum.Material.Ground] = true }

local function natureza(o: Kit.Obra, L: Lugar)
	local s = Random.new(2712)
	local areia, mata, mar = o:grupo("Areia"), o:grupo("Orla"), o:grupo("Pedras")
	local toda = { 172, 480, 880, 1112 }
	-- pedras primeiro: as pontas da praia
	for _, a in { { 172, 200, 930, 1060 }, { 200, 300, 1052, 1100 }, { 420, 482, 1018, 1080 }, { 172, 200, 885, 960 } } do
		espalhar(mar, L, s, a, 7, 5, { -4, 4.5 }, nil, function(g, q)
			B.rochedo(g, q:NextNumber(3, 6.5), q)
		end)
	end
	-- famílias na areia seca, viradas para o mar (sul)
	espalhar(areia, L, s, { 272, 440, 1056, 1098 }, 34, 6.6, { 5, 12.6 }, SO_AREIA, function(g, q)
		B.acampamento(g, q)
	end, 180)
	espalhar(areia, L, s, { 340, 446, 1012, 1060 }, 12, 6.6, { 6, 12.6 }, SO_AREIA, function(g, q)
		B.acampamento(g, q)
	end, 180)
	espalhar(areia, L, s, { 200, 285, 1052, 1080 }, 7, 6.6, { 4, 12.6 }, SO_AREIA, function(g, q)
		B.acampamento(g, q)
	end, 200)
	-- coqueiros em toda a areia e na beira da grama
	espalhar(mata, L, s, toda, 74, 3.2, { 6.5, 13 }, nil, function(g, q)
		B.coqueiro(g, q:NextNumber(15, 25), q:NextNumber(-4, 4))
	end)
	-- mata baixa da orla, na grama do norte
	espalhar(mata, L, s, { 176, 390, 882, 976 }, 26, 5.4, { 8, 14 }, SO_GRAMA, function(g, q)
		C.frondosa(g, q:NextNumber(9, 14), q:NextNumber(7, 10), COPAS[q:NextInteger(1, #COPAS)])
	end)
	espalhar(mata, L, s, { 176, 470, 882, 1010 }, 60, 2, { 7, 14 }, SO_GRAMA, function(g, q)
		local sorte = q:NextNumber()
		if sorte < 0.45 then
			MataPecas.arbusto(g, q:NextNumber(1.4, 2.6), q)
		elseif sorte < 0.75 then
			MataPecas.flores(g, q)
		else
			C.pedra(g, q:NextInteger(1, 3))
		end
	end)
	-- capim das dunas
	espalhar(areia, L, s, toda, 90, 1.4, { 5, 13 }, nil, function(g, q)
		MataPecas.capim(g, q:NextNumber(1.4, 3), q)
	end)
	-- o que o mar traz: conchas, estrelas, troncos e gaivotas
	espalhar(areia, L, s, { 180, 470, 1000, 1112 }, 54, 0.8, { 1.6, 8 }, nil, function(g, q)
		B.concha(g, q:NextInteger(1, 8))
	end)
	espalhar(areia, L, s, { 180, 470, 1000, 1112 }, 20, 1.2, { 1.4, 9 }, nil, function(g)
		B.gaivota(g)
	end)
	espalhar(areia, L, s, { 180, 470, 1000, 1112 }, 8, 3.4, { 2, 7 }, nil, function(g, q)
		local c = q:NextNumber(2.4, 4.4)
		B.viga(g, "TroncoSeco", Vector3.new(-c, 0.5, 0), Vector3.new(c, 0.3, 0.6), 1.1, 1, World.betula, true)
		B.viga(g, "TroncoSeco", Vector3.new(c * 0.3, 0.6, 0), Vector3.new(c * 0.6, 1.9, -1.6), 0.4, 0.4, World.betula)
	end)
	espalhar(areia, L, s, { 270, 440, 1050, 1100 }, 6, 2.6, { 4, 11 }, SO_AREIA, function(g)
		B.castelo(g)
	end)
end

function Praia.construir(modelo: Model, _cf: CFrame)
	local o = Kit.nova(modelo, CFrame.identity)
	local L = lugar()
	calcadao(o:grupo("Calcadao"))
	caminho(o:grupo("Tabuas"), L, { { 362, 1012.6 }, { 362, 1056 }, { 222, 1055 } }, 7)
	caminho(o:grupo("Tabuas"), L, { { 192, 972 }, { 190, 940 }, { 182, 922 } }, 6)
	fixos(o:grupo("Lugares"), L)
	natureza(o, L)
end

-- Pontos da areia aonde se tem de chegar a pé, no mundo (só x e z).
Praia.ALVOS = { { 362, 1050 }, { 230, 1055 }, { 398, 1036 }, { 349, 1015 }, { 366, 1098 } }
Praia.mundo = w

return Praia
