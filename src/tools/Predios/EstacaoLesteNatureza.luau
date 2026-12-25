--!strict
-- A natureza dos dois lados dos trilhos na Estação Leste (VOX-30): morros baixos, pedras e
-- mata antes e depois da plataforma e do outro lado da linha. Acompanha o trilho de Ruas e
-- respeita os terrenos à venda, as ruas e os lotes vizinhos.
--
-- Coordenadas da estação (`eixo`): origem no trilho, no meio da plataforma, com y = 0 na
-- calçada; x para o leste, z positivo para a Rua do Retorno.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local E = require(script.Parent.EstacaoPecas)
local J = require(script.Parent.MansaoJardim)
local Kit = require(script.Parent.Kit)
local Lotes = require(script.Parent.Parent.Lotes)
local Mansoes = require(script.Parent.Mansoes)
local Mata = require(script.Parent.MataPecas)
local Parcela = require(script.Parent.Parent.Lotes.Parcela)
local Ruas = require(script.Parent.Parent.Ruas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local Terrenos = require(script.Parent.Terrenos)

local World = Style.World
local GRAMA, RALA, TERRA = Enum.Material.Grass, Enum.Material.LeafyGrass, Enum.Material.Ground

local N = {}

N.NOME = "Leste" -- em Tracado.TREM.estacoes
N.DE, N.ATE = -250, 240 -- até onde a mata acompanha a linha
N.NORTE, N.SUL = 46, 34 -- largura da mata de cada lado do trilho
N.PLATAFORMA = { -48, 56, 5.5, 17 } -- x0, x1, z0, z1

type Trilho = { { number } }
local guardado: { cf: CFrame, trilho: Trilho }? = nil

local function contexto(): { cf: CFrame, trilho: Trilho }
	if guardado then
		return guardado
	end
	local trem = Ruas.montar(Mansoes.contexto().chao).trem :: any
	local cf: CFrame? = nil
	for _, e in trem.estacoes do
		if e.nome == N.NOME then
			local p, dx, dz = Ruas.pontoEm(trem.am, trem.ys, trem.am[e.i].s)
			local d = Vector3.new(dx, 0, dz).Unit
			cf = CFrame.fromMatrix(p + Vector3.yAxis * Ruas.TOPO_CALCADA, if d.X < 0 then -d else d, Vector3.yAxis)
		end
	end
	assert(cf, "a Estação Leste sumiu do traçado")
	local trilho: Trilho = {}
	for _, a in trem.am do
		local q = cf:PointToObjectSpace(Vector3.new(a.x, cf.Position.Y, a.z))
		if math.abs(q.X) < 330 and math.abs(q.Z) < 160 then
			table.insert(trilho, { q.X, q.Z })
		end
	end
	table.sort(trilho, function(a, b)
		return a[1] < b[1]
	end)
	local c = { cf = cf, trilho = trilho }
	guardado = c
	return c
end

function N.eixo(): CFrame
	return contexto().cf
end

function N.trilho(): Trilho
	return contexto().trilho
end

-- Distância até o eixo do trilho; negativa do lado norte (longe da rua).
function N.doTrilho(x: number, z: number): number
	local t = contexto().trilho
	local melhor, lado = math.huge, 1
	for i = 1, #t - 1 do
		local a, b = t[i], t[i + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local k = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / math.max(dx * dx + dz * dz, 1e-6), 0, 1)
		local px, pz = x - a[1] - dx * k, z - a[2] - dz * k
		local d = math.sqrt(px * px + pz * pz)
		if d < melhor then
			melhor, lado = d, if pz < 0 then -1 else 1
		end
	end
	return melhor * lado
end

-- A faixa em volta dos trilhos é desta estação (Loteamento não planta nela).
function N.naFaixa(w: Vector3): boolean
	local q = N.eixo():PointToObjectSpace(w)
	if q.X < N.DE or q.X > N.ATE then
		return false
	end
	local d = N.doTrilho(q.X, q.Z)
	return d > -N.NORTE - 6 and d < N.SUL + 4
end

-- Passarela da plataforma para o outro lado dos trilhos, no caminho da Favela.
N.PASSARELA = { x = -63, sobe = -42, z = 14.2, alto = 18, norte = -17, desce = -45, largura = 5 }

function N.naPassarela(x: number, z: number, com: number): boolean
	local p = N.PASSARELA
	local m = p.largura / 2 + com
	return (x > p.x - m and x < p.sobe + m and z > p.z - m and z < p.z + m)
		or (math.abs(x - p.x) < m and z < p.z and z > p.desce - 9)
end

local vizinhos: { Lotes.Lote }? = nil

-- Quanto sobra até a beira do terreno à venda, da rua ou do lote mais perto (negativo: dentro).
local function folga(w: Vector3): number
	local menor = Terrenos.ateCalcada(w)
	for _, q in Terrenos.contexto().parcelas do
		local l = q.cf:PointToObjectSpace(w)
		menor = math.min(menor, -Parcela.dentro(q, l.X, l.Z))
	end
	local lista = vizinhos
	if not lista then
		local novos: { Lotes.Lote } = {}
		for _, l in Lotes.ler() do
			if not l.area and l.tipo ~= "terreno" then
				table.insert(novos, l)
			end
		end
		vizinhos = novos
		lista = novos
	end
	for _, l in lista :: { Lotes.Lote } do
		menor = math.min(menor, Lotes.distancia(l, w.X, w.Z))
	end
	return menor
end
N.folga = folga

local function suave(t: number): number
	local q = math.clamp(t, 0, 1)
	return q * q * (3 - 2 * q)
end

-- Perto da plataforma e do prédio o chão é plano.
local function naEstacao(x: number, z: number, com: number): boolean
	local p = N.PLATAFORMA
	return x > p[1] - com and x < p[2] + com and z > 0 and z < 90
end

-- Altura do chão (0 = calçada). `livre`: resultado de `folga`.
function N.altura(x: number, z: number, livre: number): number
	local d = N.doTrilho(x, z)
	local longe = math.abs(d)
	if longe < 7.5 then
		return E.CHAO - 0.8 * suave((7.5 - longe) / 3)
	end
	if naEstacao(x, z, 4) then
		return E.CHAO
	end
	local ruido = 0.5 + math.clamp(math.noise(x / 23, z / 23, 6.1) * 1.1, -0.5, 0.5)
	local largura = if d < 0 then N.NORTE else N.SUL
	local beira = math.min(x - N.DE, N.ATE - x, largura - longe, livre)
	-- as pontas da plataforma sobem devagar, para não tapar a vista
	local p = N.PLATAFORMA
	if d > 0 then
		beira = math.min(beira, math.max(p[1] - x, x - p[2]) - 4)
	end
	local alto = if d < 0 then 3.5 + 6 * ruido else 2.5 + 3 * ruido
	return E.CHAO + alto * suave((longe - 7.5) / 8) * suave(beira / 13)
end

function N.terreno(x: number, z: number): (number?, Enum.Material)
	local d = N.doTrilho(x, z)
	if d < -N.NORTE or x < N.DE or x > N.ATE then
		return nil, GRAMA
	end
	local w = N.eixo() * Vector3.new(x, 0, z)
	local livre = folga(w)
	if livre < 0.5 then
		return nil, GRAMA
	end
	if naEstacao(x, z, 6) and d > 0 then
		-- praça, prédio e plataforma: nada de capim por baixo; nos jardins, grama rala
		if z < 18 or (x > -16 and x < 35 and z < 49) or (x > -15.5 and x < 26.5) then
			return E.CHAO - 0.1, TERRA
		end
		return -0.45, RALA
	end
	if d > N.SUL then
		return nil, GRAMA
	end
	local h = N.altura(x, z, livre)
	if math.abs(d) < 9 then
		return h, TERRA
	elseif h > E.CHAO + 1 and math.abs(d) < 17 and math.noise(x / 11, z / 11, 4.7) > -0.05 then
		return h, Enum.Material.Rock
	elseif d < 0 and d > -24 and x > N.PLATAFORMA[1] - 8 and x < N.PLATAFORMA[2] + 8 then
		return h, RALA -- o canteiro em frente à plataforma: capim alto esconderia as flores
	elseif math.noise(x / 17, z / 17, 2.9) > 0.2 then
		return h, RALA
	end
	return h, GRAMA
end

---------------------------------------------------------------------------------------------
-- Plantas

local ALTAS = { "pinheiro", "copada", "pinheiro", "frondosa", "bordo", "oliveira" }

local function pe(o: Kit.Obra, x: number, z: number, y: number, s: Random): Kit.Obra
	return o:em(CFrame.new(x, y - 0.25, z) * CFrame.Angles(0, s:NextNumber(0, 6), 0))
end

-- A mata dos dois lados: grade embaralhada de árvores, pedras e moitas.
local function mata(o: Kit.Obra, s: Random)
	local g = o:grupo("Mata")
	local passo = 11.5
	for x0 = N.DE + 4, N.ATE - 4, passo do
		for z0 = -150, 70, passo do
			local x, z = x0 + s:NextNumber(-3.8, 3.8), z0 + s:NextNumber(-3.8, 3.8)
			local d = N.doTrilho(x, z)
			if d < -N.NORTE or d > N.SUL or math.abs(d) < 13 or naEstacao(x, z, 6) or N.naPassarela(x, z, 5) then
				continue
			end
			local livre = folga(g.cf * Vector3.new(x, 0, z))
			if livre < 2.5 then
				continue
			end
			local em = pe(g, x, z, N.altura(x, z, livre), s)
			-- em frente à plataforma, árvores só mais para trás: a vista fica aberta
			local vista = d < 0 and d > -21 and x > N.PLATAFORMA[1] and x < N.PLATAFORMA[2]
			local sorte = s:NextNumber()
			if sorte < 0.62 and livre > 6 and math.abs(d) > 16 and not vista then
				J.ARVORES[ALTAS[s:NextInteger(1, #ALTAS)]](em, s)
			elseif sorte < 0.8 and math.abs(d) > 15 then
				E.rocha(em, s:NextNumber(4, 7), s:NextInteger(0, 8))
			elseif sorte < 0.93 then
				Mata.arbusto(em, s:NextNumber(1.3, 2.4), s)
			else
				Mata.flores(em, s)
			end
		end
	end
end

-- Pedras, moitas e flores encostadas nos trilhos, antes e depois da plataforma. O vão do trem
-- (6 de cada lado) fica livre.
local function margens(o: Kit.Obra, s: Random)
	local g = o:grupo("Margens")
	local t = N.trilho()
	local andado, proximo, n = 0, 0, 0
	for i = 1, #t - 1 do
		local a, b = t[i], t[i + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local l = math.sqrt(dx * dx + dz * dz)
		if l < 0.01 or a[1] < N.DE + 6 or b[1] > N.ATE - 6 then
			continue
		end
		andado += l
		if andado < proximo then
			continue
		end
		proximo = andado + 5
		for _, lado in { -1, 1 } do
			n += 1
			local r = s:NextNumber(12, 14.4)
			local x, z = a[1] - dz / l * lado * r, a[2] + dx / l * lado * r
			local estacao = x > N.PLATAFORMA[1] - 5 and x < N.PLATAFORMA[2] + 5
			local livre = folga(g.cf * Vector3.new(x, 0, z))
			if livre < 1.5 or (estacao and lado == 1) or N.naPassarela(x, z, 2.5) then
				continue
			end
			local em = pe(g, x, z, N.altura(x, z, livre), s)
			if estacao then
				-- canteiro florido em frente à plataforma
				local flores = { "lavanda", "hortensia", "capim", "lavanda", "arbusto", "rosa" }
				J.PLANTAS[flores[n % #flores + 1]](em, s)
			elseif n % 5 < 2 then
				E.rocha(em:em(CFrame.new(0, 0.7, 0)), s:NextNumber(5, 6.6), n)
			elseif n % 5 < 4 then
				Mata.arbusto(em, s:NextNumber(1.6, 2.6), s)
			else
				Mata.capim(em, s:NextNumber(2.2, 3.6), s)
			end
		end
	end
	-- a segunda fila do canteiro da plataforma, mais alta
	for x = N.PLATAFORMA[1], N.PLATAFORMA[2], 4.6 do
		local z = -17.5 + s:NextNumber(-1, 1)
		local livre = folga(g.cf * Vector3.new(x, 0, z))
		local em = pe(g, x + s:NextNumber(-1, 1), z, N.altura(x, z, livre), s)
		if s:NextNumber() < 0.5 then
			Mata.arbusto(em, s:NextNumber(1.4, 2.2), s)
		else
			J.PLANTAS.hortensia(em, s)
		end
	end
end

function N.construir(o: Kit.Obra)
	local g = o:grupo("Natureza")
	local s = Random.new(4127)
	mata(g, s)
	margens(g, s)
	-- cerca viva entre a plataforma e o fundo dos terrenos vizinhos
	local verde = World.folha:Lerp(World.verde, 0.35)
	local p = N.PLATAFORMA
	for _, q in { { p[1] + 1, -15 }, { 31, p[2] - 1 } } do
		g:caixa("CercaViva", q[1], q[2], E.CHAO - 0.5, 4.2, p[4] - 0.2, p[4] + 1.2, verde, GRAMA)
	end
end

return N
