--!strict
-- Terreno de uma casa numa rua em curva (VOX-30): um pedaço da beira da rua, de s0 a s1, com
-- as divisas perpendiculares à rua. Assim os vizinhos encostam muro com muro, sem frestas.
--
-- Tudo em coordenadas da parcela: a origem fica na beira de dentro da calçada, no meio da
-- frente; x corre ao longo da rua, z entra no terreno e a rua fica em -Z. As alturas são
-- contadas da calçada no meio da frente.

local Geometria = require(script.Parent.Parent.Ruas.Geometria)
local RuaDasMansoes = require(script.Parent.RuaDasMansoes)
local Ruas = require(script.Parent.Parent.Ruas)

local Parcela = {}

export type Parcela = {
	cf: CFrame,
	fundo: number,
	borda: { { number } }, -- { x, z, altura } da beira da calçada, com x crescente
	-- cantos: frente e fundos do lado de -x e do lado de +x
	esq: { { number } },
	dir: { { number } },
	-- o maior retângulo que cabe (é o lote): meia largura, de z0 a z1
	meia: number,
	z0: number,
	z1: number,
}

local function pontoENormal(via: Ruas.Via, s: number): (Vector3, number, number)
	local p = Ruas.pontoEm(via.am, via.ys, s)
	local a = Ruas.pontoEm(via.am, via.ys, math.max(s - 3, 0))
	local b = Ruas.pontoEm(via.am, via.ys, math.min(s + 3, via.comprimento))
	local nx, nz = Geometria.normal(b.X - a.X, b.Z - a.Z)
	return p, nx, nz
end

local function retangulo(p: Parcela)
	local meia = math.huge
	for _, lado in { p.esq, p.dir } do
		for _, canto in lado do
			meia = math.min(meia, math.abs(canto[1]))
		end
	end
	p.meia = meia
	p.z0, p.z1 = 0, math.min(p.esq[2][2], p.dir[2][2])
	for _, b in p.borda do
		if math.abs(b[1]) <= meia + 2 then
			p.z0 = math.max(p.z0, b[2])
		end
	end
end

-- O maior retângulo de um terreno que afina nos fundos: menos fundo, mais largura.
local function recortar(p: Parcela)
	local maior = 0
	for z = p.z0 + 12, math.min(p.esq[2][2], p.dir[2][2]), 2 do
		local a, b = Parcela.divisas(p, z)
		local c, d = Parcela.divisas(p, p.z0)
		local meia = math.min(-a, b, -c, d)
		if meia * (z - p.z0) > maior then
			maior = meia * (z - p.z0)
			p.meia, p.z1 = meia, z
		end
	end
	for _, b in p.borda do
		if math.abs(b[1]) <= p.meia + 2 then
			p.z0 = math.max(p.z0, b[2])
		end
	end
end

-- Do meio do balão de retorno até a beira de fora da calçada dele (veja Ruas).
function Parcela.raio(via: Ruas.Via): number
	return via.total / 2 + 12
end

-- `lado`: 1 (esquerda da via, no sentido de s) ou -1.
-- `balao`: a frente recua para acompanhar a calçada do balão do fim da rua.
function Parcela.naVia(via: Ruas.Via, s0: number, s1: number, lado: number, fundo: number, balao: boolean?): Parcela
	local p, nx, nz = pontoENormal(via, (s0 + s1) / 2)
	local n = Vector3.new(nx, 0, nz) * lado
	local origem = p + n * (via.total / 2) + Vector3.yAxis * Ruas.TOPO_CALCADA
	local cf = CFrame.lookAt(origem, origem - n)
	local function em(s: number, longe: number): { number }
		local q, mx, mz = pontoENormal(via, s)
		local r = cf:PointToObjectSpace(q + Vector3.new(mx, 0, mz) * lado * longe)
		return { r.X, r.Z, r.Y + Ruas.TOPO_CALCADA }
	end
	local borda = {}
	local n2 = math.ceil((s1 - s0 + 24) / 4)
	for i = 0, n2 do
		local s = s0 - 12 + (s1 - s0 + 24) * i / n2
		local longe = via.total / 2
		if balao then
			local d = math.max(via.comprimento - s, 0)
			longe = math.max(longe, math.sqrt(math.max(Parcela.raio(via) ^ 2 - d * d, 0)))
		end
		table.insert(borda, em(s, longe))
	end
	if borda[1][1] > borda[#borda][1] then
		local ao: { { number } } = {}
		for i = #borda, 1, -1 do
			table.insert(ao, borda[i])
		end
		borda = ao
	end
	local a = { em(s0, via.total / 2), em(s0, via.total / 2 + fundo) }
	local b = { em(s1, via.total / 2), em(s1, via.total / 2 + fundo) }
	if a[1][1] > b[1][1] then
		a, b = b, a
	end
	local parcela: Parcela = { cf = cf, fundo = fundo, borda = borda, esq = a, dir = b, meia = 0, z0 = 0, z1 = 0 }
	retangulo(parcela)
	return parcela
end

-- Terreno reto, no fim da via: `longe` studs depois do último ponto dela.
function Parcela.noFim(via: Ruas.Via, longe: number, largura: number, fundo: number): Parcela
	local p, dx, dz = Ruas.pontoEm(via.am, via.ys, via.comprimento)
	local dir = Vector3.new(dx, 0, dz).Unit
	local origem = p + dir * longe + Vector3.yAxis * Ruas.TOPO_CALCADA
	local m = largura / 2
	local parcela: Parcela = {
		cf = CFrame.lookAt(origem, origem - dir),
		fundo = fundo,
		borda = { { -m - 12, 0, 0 }, { m + 12, 0, 0 } },
		esq = { { -m, 0 }, { -m, fundo } },
		dir = { { m, 0 }, { m, fundo } },
		meia = m,
		z0 = 0,
		z1 = fundo,
	}
	return parcela
end

-- Terreno ao lado do eixo da rua, depois do balão: a frente é o arco da calçada do balão. A
-- origem fica na linha da ponta da rua, e `fundo` conta dali.
function Parcela.noCanto(via: Ruas.Via, lado: number, vao: number, largura: number, fundo: number): Parcela
	local p, dx, dz = Ruas.pontoEm(via.am, via.ys, via.comprimento)
	local dir = Vector3.new(dx, 0, dz).Unit
	local nx, nz = Geometria.normal(dir.X, dir.Z)
	local m = largura / 2
	local origem = p + Vector3.new(nx, 0, nz) * lado * (vao + m) + Vector3.yAxis * Ruas.TOPO_CALCADA
	local cf = CFrame.lookAt(origem, origem - dir)
	local fim = cf:PointToObjectSpace(p + Vector3.yAxis * Ruas.TOPO_CALCADA)
	local raio = Parcela.raio(via)
	local borda = {}
	for x = -m - 12, m + 12, 2 do
		table.insert(borda, { x, math.sqrt(math.max(raio * raio - (x - fim.X) ^ 2, 0)), 0 })
	end
	local parcela: Parcela = {
		cf = cf,
		fundo = fundo,
		borda = borda,
		esq = { { -m, 0 }, { -m, fundo } },
		dir = { { m, 0 }, { m, fundo } },
		meia = 0,
		z0 = 0,
		z1 = 0,
	}
	retangulo(parcela)
	return parcela
end

-- A parcela de um terreno da lista (RuaDasMansoes).
function Parcela.doTerreno(via: Ruas.Via, t: RuaDasMansoes.Terreno): Parcela
	if t.s0 and t.s1 then
		local p = Parcela.naVia(via, t.s0, t.s1, t.lado or 1, t.fundo, t.balao)
		if t.esquina then
			recortar(p)
		end
		return p
	end
	if t.canto then
		return Parcela.noCanto(via, t.lado or 1, t.canto[1], t.canto[2], t.fundo)
	end
	return Parcela.noFim(via, RuaDasMansoes.LONGE, t.frente or 100, t.fundo)
end

-- Beira da calçada em x: z e altura.
function Parcela.frente(p: Parcela, x: number): (number, number)
	local b = p.borda
	for i = 1, #b - 1 do
		if x <= b[i + 1][1] or i == #b - 1 then
			local t = math.clamp((x - b[i][1]) / math.max(b[i + 1][1] - b[i][1], 1e-3), 0, 1)
			return b[i][2] + (b[i + 1][2] - b[i][2]) * t, b[i][3] + (b[i + 1][3] - b[i][3]) * t
		end
	end
	return 0, 0
end

-- x das divisas em z (a de -x e a de +x).
function Parcela.divisas(p: Parcela, z: number): (number, number)
	local function em(l: { { number } }): number
		return l[1][1] + (l[2][1] - l[1][1]) * (z - l[1][2]) / (l[2][2] - l[1][2])
	end
	return em(p.esq), em(p.dir)
end

-- z do muro dos fundos em x.
function Parcela.fundos(p: Parcela, x: number): number
	local a, b = p.esq[2], p.dir[2]
	return a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1])
end

-- Quanto (x, z) fica para dentro do terreno (negativo: fora).
function Parcela.dentro(p: Parcela, x: number, z: number): number
	local a, b = Parcela.divisas(p, z)
	return math.min(x - a, b - x, z - (Parcela.frente(p, x)), Parcela.fundos(p, x) - z)
end

return Parcela
