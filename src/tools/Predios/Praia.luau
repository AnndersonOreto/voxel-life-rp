--!strict
-- A praia (VOX-27): tudo o que fica na areia entre os prédios da costa. Calçadão de ondas, dois
-- caminhos de tábuas, quiosques, guaritas, fogueira, redário, guarda-sóis, coqueiros,
-- dunas com capim, pedras, barcos e, no lado de cima, a mata baixa da orla. Quase sem texto.
-- Também os coqueiros da Rua do Píer e a mata e as pedras dos dois morros (Planta.MORROS).
--
-- Tudo em coordenadas do mundo. O chão é lido do terreno de verdade; ruas e lotes ficam livres.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Alcas = require(script.Parent.Parent.Ruas.Alcas)
local Altura = require(script.Parent.Parent.Ilha.Altura)
local B = require(script.Parent.PraiaPecas)
local C = require(script.Parent.PracaPecas)
local Geometria = require(script.Parent.Parent.Ruas.Geometria)
local Kit = require(script.Parent.Kit)
local Lotes = require(script.Parent.Parent.Lotes)
local MataPecas = require(script.Parent.MataPecas)
local Moveis = require(script.Parent.Moveis)
local Orla = require(script.Parent.Parent.Ruas.Orla)
local P = require(script.Parent.PrefeituraPecas)
local Planta = require(script.Parent.Parent.Ilha.Planta)
local Ruas = require(script.Parent.Parent.Ruas)
local RuasPecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local Tracado = require(script.Parent.Parent.Ruas.Tracado)
local U = require(script.Parent.UrbanoPecas)

local World = Style.World
local Mat = Style.Material
local TABUA = Mat.boardwalk
local em = P.em

local Praia = {}

Praia.NIVEL = 0.3 -- nível do mar no mundo
Praia.CALCADAO = { 30, 158, 26 } -- ao longo da Rua do Píer: de, até (s) e a largura
Praia.DEGRAUS = { 72, 101, 134 } -- descidas para a areia (s)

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
	pier: any, -- a Rua do Píer
	ruas: { any }, -- as que fazem esquina com a do Píer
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
	local porNome: { [string]: any } = {}
	for _, v in rede.vias do
		porNome[v.nome] = v
		for _, a in v.am do
			if a.x < -500 and a.z > 480 then
				table.insert(perto, v)
				break
			end
		end
	end
	local postas: { { number } } = {}
	local pier = porNome["Rua do Píer"]
	local balao = Orla.ponto(pier, pier.comprimento, 0)
	return {
		pier = pier,
		ruas = { porNome["Avenida da Praia"], porNome["Rua do Aeroporto"] },
		chao = function(x: number, z: number): (number, Enum.Material?)
			local r = workspace:Raycast(Vector3.new(x, 60, z), Vector3.new(0, -120, 0), filtro)
			if r then
				return r.Position.Y, r.Material
			end
			return ilha.altura(x, z), nil
		end,
		livre = function(x: number, z: number, r: number): boolean
			local s, longe = Alcas.projetar(pier.am, x, z)
			local perto2 = longe < pier.total / 2 + Praia.CALCADAO[3] + 5 + r
			if perto2 and s < Praia.CALCADAO[2] + r and z > Orla.ponto(pier, s, 0).Z then
				return false -- o calçadão
			elseif x < -1285 + r and math.abs(z - 875) < 12 + r then
				return false -- o píer
			elseif x < -1278 + r and x > -1352 - r and z > 812 - r and z < 890 + r then
				return false -- o deque da loja de pesca
			elseif Geometria.dist(x, z, balao.X, balao.Z) < Orla.balao(pier) + 3 + r then
				return false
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

-- Areia no lugar da grama embaixo do calçadão: senão o mato brota por cima do piso.
local function semMato(L: Lugar)
	local via = L.pier
	local de, ate = Praia.CALCADAO[1] - 6, Praia.CALCADAO[2] + 6
	local fora = via.total / 2 + Praia.CALCADAO[3]
	local menor, maior = Vector3.one * math.huge, -Vector3.one * math.huge
	for s = de, ate, 4 do
		for _, lateral in { 0, fora + 8 } do
			local p = Orla.ponto(via, s, lateral)
			menor, maior = menor:Min(p), maior:Max(p)
		end
	end
	local regiao = Region3.new(menor - Vector3.yAxis * 8, maior + Vector3.yAxis * 8):ExpandToGrid(4)
	local materiais, cheio = workspace.Terrain:ReadVoxels(regiao, 4)
	local canto = regiao.CFrame.Position - regiao.Size / 2
	for i = 1, materiais.Size.X do
		for m = 1, materiais.Size.Z do
			local x, z = canto.X + (i - 0.5) * 4, canto.Z + (m - 0.5) * 4
			local s, d = Alcas.projetar(via.am, x, z)
			if s >= de and s <= ate and d <= fora + 6 and z > Orla.ponto(via, s, 0).Z then
				for k = 1, materiais.Size.Y do
					local mat = materiais[i][k][m]
					if mat == Enum.Material.Grass or mat == Enum.Material.LeafyGrass then
						materiais[i][k][m] = Enum.Material.Sand
					end
				end
			end
		end
	end
	workspace.Terrain:WriteVoxels(regiao, 4, materiais, cheio)
end

---------------------------------------------------------------------------------------------
-- Calçadão e caminhos

-- O calçadão acompanha a curva da Rua do Píer, entre a calçada dela e a areia.
local function calcadao(o: Kit.Obra, L: Lugar)
	semMato(L)
	local via = L.pier
	local de, ate = Praia.CALCADAO[1], Praia.CALCADAO[2]
	local dentro = via.total / 2
	local fora = dentro + Praia.CALCADAO[3]
	local function em3(s: number, lateral: number, sobe: number?): Vector3
		return Orla.ponto(via, s, lateral) + Vector3.yAxis * (Ruas.TOPO_CALCADA + (sobe or 0))
	end
	-- perto da esquina com a avenida e a rua do aeroporto, a calçada delas toma o lugar
	local function vale(s: number, lateral: number): boolean
		local p = em3(s, lateral)
		for _, rua in L.ruas do
			local _, d = Alcas.projetar(rua.am, p.X, p.Z)
			if d <= rua.total / 2 - 1 then
				return false
			end
		end
		return true
	end
	local n = math.floor((ate - de) / 6 + 0.5)
	for i = 0, n - 1 do
		local s0, s1 = de + (ate - de) * i / n, de + (ate - de) * (i + 1) / n
		for k = 0, 3 do
			local l0, l1 = dentro + (fora - dentro) * k / 4, dentro + (fora - dentro) * (k + 1) / 4
			if vale((s0 + s1) / 2, (l0 + l1) / 2) then
				local a, b, c, d = em3(s0, l0, -0.03), em3(s1, l0, -0.03), em3(s1, l1, -0.03), em3(s0, l1, -0.03)
				RuasPecas.triangulo(o.pai, "Calcadao", a, b, c, 5, B.BRANCO, Mat.sidewalk)
				RuasPecas.triangulo(o.pai, "Calcadao", a, c, d, 5, B.BRANCO, Mat.sidewalk)
			end
		end
	end
	-- ondas pretas, de ponta a ponta
	local passo, alto = 3.2, 1.7
	local preto = World.preto:Lerp(World.cinza, 0.25)
	for k = 0, 4 do
		local meio = dentro + 3.2 + k * 4.9
		for i = 0, math.floor((ate - de) / passo) - 1 do
			local function onda(s: number): Vector3
				return em3(s, meio + math.sin((s - de) * math.pi / 9.6) * alto)
			end
			local a, b = de + i * passo, de + (i + 1) * passo
			if vale(a, meio) and vale(b, meio) then
				o:barra("Onda", onda(a), onda(b), 2.1, 0.06, preto)
			end
		end
	end
	for i = 0, n - 1 do
		local s0, s1 = de + (ate - de) * i / n, de + (ate - de) * (i + 1) / n
		if vale(s0, fora) then
			B.viga(o, "Guia", em3(s0, fora, -2.2), em3(s1, fora, -2.2), 0.8, 5, World.cinzaClaro, true)
		end
	end
	-- de frente para o mar em `s`: x ao longo da rua, z negativo para o mar
	local function aqui(s: number, lateral: number): Kit.Obra
		local a, b = em3(s, lateral), em3(s, lateral + 1)
		return o:em(CFrame.lookAt(a, b))
	end
	for _, s in Praia.DEGRAUS do
		aqui(s, fora + 1.6):caixa("Degrau", -7, 7, -5, -0.6, -1.3, 1.3, World.cinzaClaro)
	end
	for i = 0, 4 do
		local s = de + 16 + i * 22.4
		if vale(s, fora) then
			local g = aqui(s, fora - 3.2)
			g:coluna("Canteiro", 0, 0, -1, 0.8, 5, B.BRANCO)
			g:coluna("Areia", 0, 0, 0.8, 0.9, 4.4, World.arenito, false)
			B.coqueiro(em(g, 0, 0.6, 0), 18 + i * 5 % 6, if i % 2 == 0 then 3 else -2.6)
			if i < 4 then
				Moveis.bancoDePraca(aqui(s + 11.2, fora - 2.8))
				B.lampiao(aqui(s + 5.6, fora - 1.2), 12)
			end
		end
	end
	U.lixeiras(aqui(de + 60, fora - 2.2))
	U.bicicletario(aqui(ate - 14, dentro + 4), 6, { World.vermelho, World.azul, World.amarelo, World.verde })
end

-- Os coqueiros, canteiros e bancos nas ilhas e na calçada da Rua do Píer. Nada na frente das
-- entradas, das travessias nem na ciclovia.
local function rua(o: Kit.Obra, L: Lugar)
	local via = L.pier
	local meia = via.asfalto / 2
	local function aqui(s: number, lateral: number): Kit.Obra
		local a = Orla.ponto(via, s, lateral) + Vector3.yAxis * Ruas.TOPO_CALCADA
		local b = Orla.ponto(via, s, 0) + Vector3.yAxis * Ruas.TOPO_CALCADA
		return o:em(CFrame.lookAt(a, b)) -- de frente para a pista
	end
	local function vale(s: number, lateral: number, r: number): boolean
		for _, c in via.cortes do
			if c.tipo == "no" and s > c.de - 7 - r and s < c.ate + 7 + r then
				return false
			end
		end
		local p = Orla.ponto(via, s, lateral)
		for _, e in Tracado.ENTRADAS do
			local x, z = w(e[1], e[2])
			if Geometria.dist(p.X, p.Z, x, z) < 12 + r then
				return false
			end
		end
		return true
	end
	local meio = -(meia + Orla.BANDA / 2)
	for i, q in Orla.recuos(via).ilhas do
		local len = q[2] - q[1]
		local n = math.max(1, math.floor(len / 16))
		for k = 1, n do
			local s = q[1] + (k - 0.5) * len / n
			if vale(s, meio, 0) then
				local g = aqui(s, meio)
				local x = math.min(len / n / 2 - 1, 4)
				g:caixa("Canteiro", -x, x, -1, 0.9, -3, 3, World.quartzo)
				g:enfeite("Terra", -x + 0.4, x - 0.4, 0.9, 1, -2.6, 2.6, World.marrom)
				B.coqueiro(em(g, 0, 0.8, 0), 19 + (i * 7 + k * 3) % 6, if k % 2 == 0 then 2.4 else -2.4)
				local q2 = Random.new(i * 31 + k)
				for _, dx in { -x * 0.6, x * 0.6 } do
					MataPecas.flores(em(g, dx, 0.95, 1.2), q2)
					MataPecas.arbusto(em(g, dx, 0.7, -1.3), 1.1, q2)
				end
			end
		end
	end
	-- lado do mar: coqueiros em grelhas, na beira de fora da calçada
	local s = 172
	while s < via.comprimento - 70 do
		if vale(s, meia + Orla.BANDA + 6.4, 1) then
			local g = aqui(s, meia + Orla.BANDA + 6.2)
			g:enfeite("Grelha", -1.7, 1.7, 0, 0.08, -1.5, 1.5, World.cinza)
			B.coqueiro(em(g, 0, 0, 0), 20 + s % 5, if s % 2 == 0 then 2 else -2)
		end
		s += 27
	end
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
				return Vector3.new(x, (L.chao(x, z)) + 0.32, z)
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
	B.quiosque(por(349, 1021, 0, 13, 0.6), World.ciano, "quiosque")
	B.quiosque(por(376, 1016, 0, 13, 0.6), World.laranja, "quiosque")
	local a = por(392, 1024, 180, 9)
	B.pranchas(em(a, -4, 0, 0), 5, 0)
	B.caiaque(em(a, 6, 0, 0, 10), World.amarelo)
	B.caiaque(em(a, 9.4, 0, 0.6, 4), World.vermelho)
	a:ponto("aluguel_de_prancha", 0, 3, -5, 180)
	-- guaritas viradas para o mar (sul), com a escada para a areia seca
	B.guarita(por(366, 1088, 180, 13))
	B.guarita(por(300, 1076, 180, 13))
	B.guarita(por(424, 1066, 165, 13))
	B.fogueira(por(268, 1070, 0, 13))
	-- redário embaixo dos coqueiros, na sombra da orla
	for i, q in { { 352, 936 }, { 364, 944 }, { 376, 936 }, { 370, 960 }, { 356, 966 } } do
		local g = por(q[1], q[2], i * 40, 9)
		B.rede(g, B.VIVAS[i + 1])
		g:ponto("rede", 0, 3, -3.4, 180)
	end
	-- duchas perto dos degraus do calçadão
	for i, s in { Praia.DEGRAUS[1] + 12, Praia.DEGRAUS[2] + 12, Praia.DEGRAUS[3] + 12 } do
		local p = Orla.ponto(L.pier, s, L.pier.total / 2 + Praia.CALCADAO[3] + 5)
		local px, py = p.X / 2.5 + 700, p.Z / 2.5 + 640
		B.chuveiro(por(px, py, 0, 4, 0.2))
		if i == 2 then
			U.lixeiras(por(px + 4, py + 0.4, 0, 3))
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
	B.barco(por(434, 1080, -60, 8, 0.2), World.vermelho, World.amarelo)
	-- toldos grandes de sombra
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
	virada: number?,
	so: ((number, number) -> boolean)?
)
	local postas = 0
	for _ = 1, n * 14 do
		if postas >= n then
			return
		end
		local x, z = w(s:NextNumber(area[1], area[2]), s:NextNumber(area[3], area[4]))
		local y, material = L.chao(x, z)
		if so and not so(x, z) then
			continue
		elseif y < altura[1] or y > altura[2] then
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

-- Os dois morros: pedra na encosta e na falésia, mata em cima.
local function morros(o: Kit.Obra, L: Lugar)
	local s = Random.new(1041)
	local g = o:grupo("Morros")
	local function dentro(x: number, z: number): boolean
		return Altura.morros(Planta, x, z) > 0.8
	end
	for _, q in
		{
			{ area = { 172, 366, 830, 922 }, pedras = 34, arvores = 38, baixas = 62 },
			{ area = { 392, 480, 1000, 1078 }, pedras = 22, arvores = 18, baixas = 46 },
		}
	do
		espalhar(g, L, s, q.area, q.pedras, 4.5, { 3, 40 }, nil, function(p, r)
			B.rochedo(p, r:NextNumber(3.5, 7.5), r)
		end, nil, dentro)
		espalhar(g, L, s, q.area, q.arvores, 4.4, { 12.5, 45 }, SO_GRAMA, function(p, r)
			C.frondosa(p, r:NextNumber(8, 14), r:NextNumber(6, 10), COPAS[r:NextInteger(1, #COPAS)])
		end, nil, dentro)
		espalhar(g, L, s, q.area, q.baixas, 1.6, { 12, 45 }, SO_GRAMA, function(p, r)
			if r:NextNumber() < 0.55 then
				MataPecas.arbusto(p, r:NextNumber(1.3, 2.8), r)
			else
				MataPecas.capim(p, r:NextNumber(1.6, 3), r)
			end
		end, nil, dentro)
	end
	-- onde ficava o Entreposto, ao lado da avenida
	espalhar(g, L, s, { 432, 476, 952, 992 }, 9, 5, { 10, 16 }, SO_GRAMA, function(p, r)
		C.frondosa(p, r:NextNumber(9, 13), r:NextNumber(7, 9), COPAS[r:NextInteger(1, #COPAS)])
	end)
	espalhar(g, L, s, { 432, 476, 952, 992 }, 22, 1.8, { 10, 16 }, SO_GRAMA, function(p, r)
		MataPecas.arbusto(p, r:NextNumber(1.2, 2.4), r)
	end)
end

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
	espalhar(areia, L, s, { 272, 440, 1056, 1098 }, 38, 6.6, { 5, 12.6 }, SO_AREIA, function(g, q)
		B.acampamento(g, q)
	end, 180)
	espalhar(areia, L, s, { 340, 430, 1012, 1060 }, 24, 6.6, { 6, 12.6 }, SO_AREIA, function(g, q)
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
	calcadao(o:grupo("Calcadao"), L)
	rua(o:grupo("Rua"), L)
	caminho(o:grupo("Tabuas"), L, { { 362, 1009 }, { 362, 1062 }, { 222, 1061 } }, 7)
	caminho(o:grupo("Tabuas"), L, { { 192, 972 }, { 190, 940 }, { 182, 922 } }, 6)
	fixos(o:grupo("Lugares"), L)
	morros(o, L)
	natureza(o, L)
end

-- Pontos da areia aonde se tem de chegar a pé, no mundo (só x e z).
Praia.ALVOS = { { 362, 1050 }, { 230, 1061 }, { 392, 1044 }, { 349, 1015 }, { 366, 1098 } }
Praia.mundo = w

return Praia
