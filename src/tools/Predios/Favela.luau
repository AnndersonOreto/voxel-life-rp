--!strict
-- A Favela (VOX-28), na encosta leste: vielas de terra e concreto, escadarias, muros de arrimo
-- com arcos, casas empilhadas, mirante com barracas, farol, torre no alto e a mata em volta. O
-- traçado e o relevo estão em FavelaMapa; aqui ficam as peças e o terreno. Tudo em coordenadas
-- do mundo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.PracaPecas)
local Carros = require(script.Parent.CarrosPecas)
local Casa = require(script.Parent.FavelaCasa)
local Chales = require(script.Parent.Chales)
local Ilha = require(script.Parent.Parent.Ilha)
local J = require(script.Parent.MansaoJardim)
local Kit = require(script.Parent.Kit)
local LixoPecas = require(script.Parent.LixoPecas)
local Mansoes = require(script.Parent.Mansoes)
local Mapa = require(script.Parent.FavelaMapa)
local MataPecas = require(script.Parent.MataPecas)
local Moveis = require(script.Parent.Moveis)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Pier = require(script.Parent.Pier)
local Q = require(script.Parent.FavelaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local CONCRETO = Enum.Material.Concrete

local V = {}

V.TERRA = World.arenito:Lerp(World.terracota, 0.62)
V.DEGRAU = World.arenito:Lerp(World.terracota, 0.4)
V.MURO = World.branco:Lerp(World.cinzaClaro, 0.22)
V.RAMPA = 0.13 -- acima desta inclinação, beco e escadaria viram degraus

---------------------------------------------------------------------------------------------
-- Vielas

local function naRua(x: number, z: number): boolean
	for _, v in Mapa.vias() do
		if v.tipo == "rua" and Mapa.perto(v, x, z) < v.largura / 2 - 0.3 then
			return true
		end
	end
	return false
end

local function suave(t: number): number
	local u = math.clamp(t, 0, 1)
	return u * u * (3 - 2 * u)
end

-- A boca da Favela: a rua da cidade (asfalto de 28 studs, com calçadas de 8) se estreita, o
-- asfalto gasta e vira o piso das vielas. Vai do ponto 2 da via "pe" (o fim da Rua do Posto)
-- até o ponto BOCA, onde a pista comum continua.
V.BOCA = 21
local ASFALTO, CALCADA = 28, 8

local function meiaBoca(via: Mapa.Via, s: number): (number, number)
	local meia = (ASFALTO + (via.largura - ASFALTO) * suave(s / via.am[V.BOCA].s)) / 2
	return meia, CALCADA * (1 - suave((s - 2) / 30))
end

local function corDaPista(k: number): Color3
	return V.TERRA:Lerp(World.arenito, (k % 3) * 0.08)
end

local function boca(o: Kit.Obra, via: Mapa.Via, k: number)
	local g = o:grupo("Boca")
	local fim = via.am[V.BOCA].s
	local terra = corDaPista(k)
	local gasto = World.cinza:Lerp(World.marrom, 0.35)
	local function ponto(a: Mapa.Amostra, lado: number, longe: number, y: number): Vector3
		return Vector3.new(a.x + a.hz * lado * longe, y, a.z - a.hx * lado * longe)
	end
	local function quadra(nome: string, a: Vector3, b: Vector3, c: Vector3, d: Vector3, grossa: number, cor, material)
		Pecas.triangulo(g.pai, nome, a, b, c, grossa, cor, material)
		Pecas.triangulo(g.pai, nome, b, d, c, grossa, cor, material)
	end
	for i = 2, V.BOCA - 1 do
		local a, b = via.am[i], via.am[i + 1]
		local ma, ca = meiaBoca(via, a.s)
		local mb, cb = meiaBoca(via, b.s)
		-- a emenda com o asfalto da rua fica por baixo dele; a com a viela, no nível dela
		local ya, yb = if i == 2 then a.y - 0.06 else a.y, b.y
		local asfalto = a.s < fim - 12
		quadra(
			"Piso",
			ponto(a, 1, ma, ya),
			ponto(b, 1, mb, yb),
			ponto(a, -1, ma, ya),
			ponto(b, -1, mb, yb),
			2,
			if asfalto then World.cinza else terra,
			if asfalto then Enum.Material.Asphalt else CONCRETO
		)
		-- laje inteira por baixo: as cunhas do piso deixam uma fresta na diagonal
		local de, ate = Vector3.new(a.x, ya, a.z), Vector3.new(b.x, yb, b.z)
		local forro = if asfalto then World.cinza else terra
		Pecas.tira(g.pai, "Contrapiso", de, ate, math.min(ma, mb) * 2, 2, -0.03, 0, 0.3, 0.3, forro, CONCRETO, true)
		if ca > 0.3 then
			-- a calçada acompanha a curva, afina e desce até o chão
			local ha, hb = a.y + 0.58 * ca / CALCADA, b.y + 0.58 * cb / CALCADA
			local tom = World.cinzaClaro:Lerp(terra, 0.5 * (1 - ca / CALCADA))
			for _, lado in { 1, -1 } do
				quadra(
					"Calcada",
					ponto(a, lado, ma, ha),
					ponto(b, lado, mb, hb),
					ponto(a, lado, ma + ca, ha),
					ponto(b, lado, mb + cb, hb),
					2.4,
					tom,
					CONCRETO
				)
			end
		end
	end
	-- o asfalto gasta aos poucos: quadros de terra, cada vez mais, até tomar a pista toda
	local s = Random.new(613)
	for i = 5, V.BOCA - 1 do
		local a, b = via.am[i], via.am[i + 1]
		if a.s >= fim - 12 then
			break
		end
		local meia = (meiaBoca(via, a.s) + meiaBoca(via, b.s)) / 2
		local quanto = suave((a.s - 9) / (fim - 24))
		local l = (b.s - a.s) / 2 + 0.05
		local n = math.round(meia * 2 / 2.4)
		local w = meia / n
		local meio = Vector3.new((a.x + b.x) / 2, (a.y + b.y) / 2, (a.z + b.z) / 2)
		local f = g:em(CFrame.lookAt(meio, meio + Vector3.new(b.x - a.x, 0, b.z - a.z)))
		for q = 1, n do
			local x = -meia + (q * 2 - 1) * w
			-- pelas beiras a terra entra antes
			local sorte = s:NextNumber() - 0.3 * (math.abs(x) / meia) ^ 3 * quanto
			if sorte < quanto then
				local tom = terra:Lerp(World.marrom, (1 - quanto) * 0.35 + s:NextNumber(0, 0.08))
				f:enfeite("Terra", x - w, x + w, -0.2, 0.04, -l, l, tom, CONCRETO)
			elseif sorte < quanto + 0.22 then
				f:enfeite("Gasto", x - w, x + w, -0.2, 0.03, -l, l, gasto, Enum.Material.Asphalt)
			end
		end
	end
	-- mato, pedras e lajotas quebradas nas beiras
	for i = 8, V.BOCA + 12, 2 do
		local a = via.am[i]
		local m, c = 0, 0
		if i < V.BOCA then
			m, c = meiaBoca(via, a.s)
		else
			m = via.largura / 2
		end
		for _, lado in { 1, -1 } do
			local p = ponto(a, lado, m + c + s:NextNumber(1.6, 3.2), a.y - 0.5)
			local f = g:em(CFrame.new(p) * CFrame.Angles(0, s:NextNumber(0, 6), 0))
			local sorte = s:NextNumber()
			if sorte < 0.35 then
				MataPecas.arbusto(f, s:NextNumber(1, 1.7), s)
			elseif sorte < 0.6 then
				local w = s:NextNumber(0.7, 1.4)
				f:enfeite("Lajota", -w, w, 0.2, 0.8, -0.8, 0.8, World.cinzaClaro, CONCRETO)
			elseif sorte < 0.85 then
				J.PLANTAS.pedra(f, s)
			end
		end
	end
end

local function pista(o: Kit.Obra, via: Mapa.Via, k: number)
	local g = o:grupo("Viela")
	g.pai:SetAttribute("via", via.nome)
	local sobe = (k % 7) * 0.012 -- vielas que se cruzam não piscam uma na outra
	local rua = via.tipo == "rua"
	local cor = corDaPista(k)
	local passo = if rua then 2 else 1
	local n = #via.am
	local comeca = if via.nome == "pe" then V.BOCA else 1
	-- beco e escadaria passam por barrancos: a laje é mais funda, para não ficar no ar
	local grossa = if rua then 6 else 9
	for i = comeca, n - 1, passo do
		local a, b = via.am[i], via.am[math.min(i + passo, n)]
		if not rua and naRua(a.x, a.z) and naRua(b.x, b.z) then
			continue -- o beco para na beira da rua: degrau nenhum entra na pista
		end
		local l = b.s - a.s
		local dy = b.y - a.y
		local de, ate = Vector3.new(a.x, a.y, a.z), Vector3.new(b.x, b.y, b.z)
		if rua or math.abs(dy) / l < V.RAMPA then
			Pecas.tira(g.pai, "Piso", de, ate, via.largura, grossa, sobe, 0, 0.8, 0.8, cor, CONCRETO, true)
			if rua and via.nome ~= "pe" then
				-- a valeta do meio
				local escura = cor:Lerp(World.marrom, 0.35)
				Pecas.tira(g.pai, "Valeta", de, ate, 1.1, 0.1, sobe + 0.04, 0, 0.3, 0.3, escura, CONCRETO, false)
			end
			continue
		end
		local partes = math.ceil(math.abs(dy) / 1)
		for q = 1, partes do
			local p0, p1 = de:Lerp(ate, (q - 1) / partes), de:Lerp(ate, q / partes)
			local topo = math.max(p0.Y, p1.Y) + sobe
			local meio = (p0 + p1) / 2
			local cf = CFrame.lookAt(Vector3.new(meio.X, topo, meio.Z), Vector3.new(p1.X, topo, p1.Z))
				* CFrame.new(0, -grossa / 2, 0)
			local tom = if (i + q) % 2 == 0 then V.DEGRAU else cor
			Pecas.nova(g.pai, "Degrau", Vector3.new(via.largura, grossa, l / partes + 0.7), cf, tom, CONCRETO, true)
		end
	end
	-- remendos de cimento e tampas de bueiro
	if rua then
		local s = Random.new(k * 331)
		for i = comeca + 7, n - 6, 13 do
			local a = via.am[i]
			local cf = CFrame.lookAt(Vector3.new(a.x, a.y, a.z), Vector3.new(a.x + a.hx, a.y, a.z + a.hz))
			local b = via.am[i + 1]
			local pende = math.atan2(b.y - a.y, b.s - a.s)
			local r = g:em(cf * CFrame.Angles(pende, 0, 0) * CFrame.new(s:NextNumber(-3.6, 3.6), sobe, 0))
			if i % 2 == 0 then
				local w, d = s:NextNumber(1, 2.2), s:NextNumber(1, 2)
				r:enfeite("Remendo", -w, w, -0.1, 0.05, -d, d, Q.PEDRA:Lerp(cor, 0.4), CONCRETO)
			else
				r:coluna("Bueiro", 0, 0, -0.1, 0.06, 2.2, World.cinza, false)
			end
		end
	end
end

---------------------------------------------------------------------------------------------
-- Muros de arrimo

export type Trecho = { p: Vector3, fora: Vector3, topo: number, pe: number, larg: number }

-- Quanto falta até a beira da via mais perto, sem contar a própria (nem o mirante).
local function outraVia(x: number, z: number, menos: string): number
	local menor = math.huge
	for _, v in Mapa.vias() do
		if v.nome ~= menos then
			local d = Mapa.perto(v, x, z)
			menor = math.min(menor, d - v.largura / 2)
		end
	end
	return menor
end

local function trecho(x: number, z: number, nx: number, nz: number, y: number, larg: number): Trecho
	local pe = math.huge
	for _, d in { 2.5, 5, 8 } do
		pe = math.min(pe, (Mapa.solo(x + nx * d, z + nz * d)))
	end
	return {
		p = Vector3.new(x, y, z),
		fora = Vector3.new(nx, 0, nz),
		topo = y + 2.6,
		pe = math.min(pe, y - 2),
		larg = larg,
	}
end

-- Fileiras de pedaços de muro, na ordem em que se encostam.
function V.muros(): { { Trecho } }
	local filas: { { Trecho } } = {}
	local fila: { Trecho } = {}
	local function fecha()
		if #fila > 0 then
			table.insert(filas, fila)
			fila = {}
		end
	end
	for _, via in Mapa.vias() do
		for _, lado in { 1, -1 } do
			for i = 1, #via.am, 2 do
				local a = via.am[i]
				if a.muro ~= lado and not a.dupla then
					fecha()
					continue
				end
				local nx, nz = a.hz * lado, -a.hx * lado
				local longe = via.largura / 2 + 1.2
				local x, z = a.x + nx * longe, a.z + nz * longe
				local m = Mapa.MIRANTE
				local noMirante = (x - m.x) ^ 2 + (z - m.z) ^ 2 < (m.r - 1) ^ 2
				if outraVia(x, z, via.nome) < 0.8 or noMirante or (a.muro ~= lado and Mapa.emCasa(x, z, 2)) then
					fecha()
					continue
				end
				-- por fora da curva os pedaços se afastam: alarga
				local b = via.am[math.min(i + 2, #via.am)]
				local c = via.am[math.max(i - 2, 1)]
				local px = Vector3.new(b.x + b.hz * lado * longe, 0, b.z - b.hx * lado * longe)
				local qx = Vector3.new(c.x + c.hz * lado * longe, 0, c.z - c.hx * lado * longe)
				local larg = math.max((px - qx).Magnitude / (if i == 1 or i + 2 > #via.am then 1 else 2), 2) + 0.5
				table.insert(fila, trecho(x, z, nx, nz, a.y, larg))
			end
			fecha()
		end
	end
	for _, q in Mapa.FECHOS do
		local d = (q[2] - q[1]) * Vector3.new(1, 0, 1)
		local n = math.max(1, math.round(d.Magnitude / 5))
		local fora = d.Unit:Cross(Vector3.yAxis)
		for i = 1, n do
			local p = q[1]:Lerp(q[2], (i - 0.5) / n)
			table.insert(fila, trecho(p.X, p.Z, fora.X, fora.Z, p.Y, d.Magnitude / n + 0.7))
		end
		fecha()
	end
	local m = Mapa.MIRANTE
	local n = 28
	for i = 0, n do
		local ang = i / n * math.pi * 2
		local nx, nz = math.cos(ang), math.sin(ang)
		local x, z = m.x + nx * (m.r + 1), m.z + nz * (m.r + 1)
		if outraVia(x, z, "") < 0.8 then
			fecha()
			continue
		end
		table.insert(fila, trecho(x, z, nx, nz, m.y, 2 * math.pi * (m.r + 1) / n + 0.5))
	end
	fecha()
	return filas
end

local function arcada(o: Kit.Obra, a: Trecho, b: Trecho, ultimo: boolean)
	local pa, pb = Vector3.new(a.p.X, 0, a.p.Z), Vector3.new(b.p.X, 0, b.p.Z)
	local w = (pb - pa).Magnitude / 2
	local pe, topo = math.min(a.pe, b.pe), math.min(a.topo, b.topo) - 2.6
	local alto = math.clamp((topo - pe) * 0.56, 7, 13)
	local g = o:em(CFrame.lookAt((pa + pb) / 2, (pa + pb) / 2 + (a.fora + b.fora).Unit))
	local h = pe + alto
	local cor = V.MURO:Lerp(World.cinzaClaro, 0.18)
	local z0, z1 = -3.4, -0.6
	g:caixa("Pilar", -w - 1.4, -w + 1.4, pe - 4, h, z0, z1, cor)
	if ultimo then
		g:caixa("Pilar", w - 1.4, w + 1.4, pe - 4, h, z0, z1, cor)
	end
	g:caixa("Arco", -w - 1.4, w + 1.4, h, h + 1.6, z0, z1, cor)
	-- o fundo escuro, atrás do vão
	g:enfeite("Fundo", -w + 1.2, w - 1.2, pe - 4, h, -2.2, -1.7, World.cinza:Lerp(World.cinzaClaro, 0.25))
	for i, desce in { 4.4, 2.5, 1.2 } do
		for _, lado in { -1, 1 } do
			local x0, x1 = lado * (w - 1.4 - (i - 1) * 1.5), lado * (w - 1.4 - i * 1.5)
			g:caixa("Arco", math.min(x0, x1), math.max(x0, x1), h - desce, h, z0, z1, cor)
		end
	end
end

local function muros(o: Kit.Obra)
	local g = o:grupo("MurosDeArrimo")
	local s = Random.new(1207)
	for _, fila in V.muros() do
		for i, t in fila do
			local f = g:em(CFrame.lookAt(Vector3.new(t.p.X, 0, t.p.Z), Vector3.new(t.p.X, 0, t.p.Z) + t.fora))
			local m = t.larg / 2
			local cor = V.MURO:Lerp(World.cinzaClaro, s:NextNumber(0, 0.16))
			f:caixa("Muro", -m, m, t.pe - 4, t.topo, -1.2, 1.2, cor)
			f:caixa("Nervura", -0.55, 0.55, t.pe - 4, t.topo - 0.5, -1.65, -1.2, cor:Lerp(World.cinza, 0.08))
			f:caixa("Ameia", -m + 0.1, 0, t.topo, t.topo + 0.7, -1.2, 1.2, cor)
			-- limo no pé do muro
			if i % 2 == 0 and t.topo - t.pe > 8 then
				f:enfeite(
					"Limo",
					-m,
					m,
					t.pe - 1,
					t.pe + s:NextNumber(1, 3),
					-1.3,
					-1.2,
					World.verde:Lerp(World.cinzaClaro, 0.35)
				)
			end
		end
		-- arcos na base, onde o muro é alto
		local de = 1
		while de + 3 <= #fila do
			local alto = true
			for k = de, de + 3 do
				alto = alto and fila[k].topo - fila[k].pe >= 17
			end
			if alto then
				local seguinte = fila[de + 6]
				local ultimo = not seguinte or seguinte.topo - seguinte.pe < 17
				arcada(g, fila[de], fila[de + 3], ultimo)
				de += 3
			else
				de += 1
			end
		end
	end
end

-- Mural pintado no muro da entrada: morro, casas e sol, sem letras.
local function mural(o: Kit.Obra)
	local g = o:grupo("Mural")
	local pedacos: { Trecho } = {}
	for _, fila in V.muros() do
		for _, t in fila do
			if t.p.X > 1088 and t.p.X < 1158 and t.p.Z > -530 and t.p.Z < -488 then
				table.insert(pedacos, t)
			end
		end
	end
	table.sort(pedacos, function(a, b)
		return a.p.X < b.p.X
	end)
	local cores =
		{ World.amarelo, World.laranja, World.vermelho, World.magenta, World.ciano, World.azulClaro, World.lima }
	for i, t in pedacos do
		local f = g:em(CFrame.lookAt(Vector3.new(t.p.X, 0, t.p.Z), Vector3.new(t.p.X, 0, t.p.Z) + t.fora))
		local m = t.larg / 2
		local base = t.pe + 3
		f:enfeite("Tinta", -m, m, base, t.topo - 3, -1.78, -1.2, World.azulClaro:Lerp(World.ciano, 0.4))
		local y = base
		for k = 1, 3 do
			local alto = 2.2 + ((i * 5 + k * 3) % 4)
			if y + alto < t.topo - 4 then
				local w = m * (0.62 + ((i + k) % 3) * 0.16)
				f:enfeite("Tinta", -w, w, y, y + alto, -1.86, -1.7, cores[(i * 2 + k) % #cores + 1])
				f:enfeite("Tinta", -0.5, 0.5, y + 0.7, y + 1.8, -1.92, -1.8, World.cinza)
				y += alto
			end
		end
	end
end

---------------------------------------------------------------------------------------------
-- Postes e fios

local function perto(lista: { Vector3 }, x: number, z: number, longe: number): boolean
	for _, p in lista do
		if (p.X - x) ^ 2 + (p.Z - z) ^ 2 < longe * longe then
			return true
		end
	end
	return false
end

local portasDasCasas: { Vector3 }? = nil
function V.portas(): { Vector3 }
	if not portasDasCasas then
		local lista = {}
		for _, c in Mapa.casas() do
			table.insert(lista, Mapa.cf(c) * Vector3.new(Casa.porta(c), 0, -c.fundo / 2 - 1.5))
		end
		portasDasCasas = lista
	end
	return portasDasCasas :: { Vector3 }
end

local function postes(o: Kit.Obra): { Vector3 }
	local g = o:grupo("Postes")
	local s = Random.new(5521)
	local feitos: { Vector3 } = {}
	for _, via in Mapa.vias() do
		if via.semCasas or via.nome == "mirante" then
			continue
		end
		local antes: { Attachment }? = nil
		local pAntes = Vector3.zero
		local proximo = if via.nome == "pe" then via.am[V.BOCA].s + 3 else 9
		for i, a in via.am do
			if a.s < proximo then
				continue
			end
			local melhor: { any }? = nil
			for _, lado in if a.muro ~= 0 then { a.muro, -a.muro } else { 1, -1 } do
				local nx, nz = a.hz * lado, -a.hx * lado
				local dentro = a.muro == lado
				local longe = via.largura / 2 + (if dentro then -0.9 else 0.9)
				local x, z = a.x + nx * longe, a.z + nz * longe
				if perto(V.portas(), x, z, 3.4) or outraVia(x, z, via.nome) < 1 or perto(feitos, x, z, 13) then
					continue
				end
				local colado = not Mapa.livre(x + nx * 1.4, z + nz * 1.4, 0)
				if not dentro and not Mapa.livre(x + nx * 0.4, z + nz * 0.4, -0.9) then
					continue
				end
				melhor = { x, z, nx, nz, if colado and not dentro then 2.4 else 0 }
				break
			end
			if not melhor then
				continue
			end
			local x, z = melhor[1] :: number, melhor[2] :: number
			local base = Vector3.new(x, a.y, z)
			-- -X do poste aponta para a viela
			local para = Vector3.new(melhor[3] :: number, 0, melhor[4] :: number)
			local f = g:em(CFrame.fromMatrix(base, para, Vector3.yAxis))
			local alto = s:NextNumber(19, 23)
			local ganchos = Q.poste(f, alto, true, i % 5 == 0, melhor[5] :: number)
			if antes and (base - pAntes).Magnitude < 70 then
				for k, gancho in ganchos do
					Q.fio((antes :: { Attachment })[k], gancho, s:NextNumber(1.6, 3.2))
				end
			end
			antes, pAntes = ganchos, base
			table.insert(feitos, base)
			proximo = a.s + (if via.tipo == "beco" then 36 else 33)
		end
	end
	return feitos
end

---------------------------------------------------------------------------------------------
-- Lugares

local function mirante(o: Kit.Obra)
	local m = Mapa.MIRANTE
	local g = Kit.nova(o:grupo("Mirante").pai, CFrame.new(m.x, m.y, m.z))
	g:coluna("Piso", 0, 0, -3, 0.02, m.r * 2 + 1, V.TERRA, true).Material = CONCRETO
	g:coluna("Roda", 0, 0, -0.2, 0.06, 20, V.DEGRAU, false).Material = CONCRETO
	-- barracas na beira, de costas para a vista; a entrada vem do leste
	for i, graus in { 118, 160, 214, 262 } do
		local a = math.rad(graus)
		local p = Vector3.new(math.cos(a) * 18.4, 0, math.sin(a) * 18.4)
		Q.barraca(g:em(CFrame.lookAt(p, Vector3.zero)), 8.4, i)
	end
	local s = Random.new(77)
	for _, q in { { 9, -17 }, { 12, 15.5 } } do
		J.ARVORES.cerejeira(g:em(CFrame.new(q[1], 0, q[2])), s)
	end
	for _, q in { { -4, 5, 0.6 }, { -4, -5, 2.4 }, { 5, 0, 1.5 } } do
		local t = g:em(CFrame.new(q[1], 0, q[2]) * CFrame.Angles(0, q[3], 0))
		t:caixa("Mesa", -1.8, 1.8, 2.5, 2.8, -1.3, 1.3, Q.MADEIRA, Enum.Material.WoodPlanks)
		t:caixa("Pe", -0.4, 0.4, 0, 2.5, -0.4, 0.4, Q.ESCURA)
		for _, z in { -2.4, 2.4 } do
			t:caixa("Banquinho", -1.6, 1.6, 0, 1.5, z - 0.6, z + 0.6, Q.MADEIRA, Enum.Material.WoodPlanks)
		end
	end
	-- lugar para ver a cidade, entre as barracas do sul
	local b = g:em(CFrame.new(-1, 0, 21.4) * CFrame.Angles(0, math.pi, 0))
	Moveis.bancoDePraca(b)
	g:ponto("mirante", 3, 3, 22, 180)
end

local function torre(o: Kit.Obra)
	local a = Mapa.ANTENA
	local g = Kit.nova(o:grupo("Torre").pai, CFrame.new(a.x, a.y, a.z))
	local m = a.meia
	local ferro = World.cinza
	g:caixa("Base", -m, m, -9, 0, -m, m, Q.PEDRA)
	g:caixa("Sapata", -6, 6, 0, 2, -6, 6, Q.PEDRA:Lerp(World.cinza, 0.25))
	-- cerca, com a passagem do lado da trilha (-X)
	for _, q in { { "x", -m + 0.4 }, { "x", m - 0.4 }, { "z", m - 0.4 }, { "z", -m + 0.4 } } do
		local f = g:naParede(q[1] :: string, q[2] :: number, 0)
		local aberto = q[1] == "z" and (q[2] :: number) < 0
		for _, t in if aberto then { { -m, -4 }, { 4, m } } else { { -m, m } } do
			f:caixa("Corrimao", t[1], t[2], 3.2, 3.6, -0.2, 0.2, ferro)
			f:caixa("Corrimao", t[1], t[2], 1.5, 1.8, -0.12, 0.12, ferro)
			local n = math.max(1, math.round((t[2] - t[1]) / 6))
			for i = 0, n do
				local x = t[1] + (t[2] - t[1]) * i / n
				f:caixa("Montante", x - 0.2, x + 0.2, 0, 3.2, -0.2, 0.2, ferro)
			end
		end
	end
	g:caixa("Gerador", 7.5, 12.5, 0, 4.2, 5, 11, World.branco:Lerp(World.cinzaClaro, 0.3))
	g:enfeite("Porta", 7.4, 7.5, 0.4, 3.8, 6.4, 9.4, World.cinzaClaro)
	-- treliça: quatro pés que se fecham, com travessas e diagonais
	local niveis = { { 2, 4.6 }, { 16, 3.7 }, { 29, 2.9 }, { 41, 2.2 }, { 52, 1.5 }, { 62, 0.9 } }
	local cantos = { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }
	for i = 1, #niveis - 1 do
		local y0, r0, y1, r1 = niveis[i][1], niveis[i][2], niveis[i + 1][1], niveis[i + 1][2]
		local cor = if i % 2 == 1 then ferro else World.laranja:Lerp(World.vermelho, 0.4)
		for k, q in cantos do
			local p = cantos[k % 4 + 1]
			local de, ate = Vector3.new(q[1] * r0, y0, q[2] * r0), Vector3.new(q[1] * r1, y1, q[2] * r1)
			local lado0, lado1 = Vector3.new(p[1] * r0, y0, p[2] * r0), Vector3.new(p[1] * r1, y1, p[2] * r1)
			g:barra("Pe", de, ate, 0.6, 0.6, cor)
			g:barra("Travessa", ate, lado1, 0.35, 0.35, cor)
			g:barra("Diagonal", if k % 2 == 0 then de else lado0, if k % 2 == 0 then lado1 else ate, 0.28, 0.28, cor)
		end
	end
	g:caixa("Plataforma", -2.4, 2.4, 41, 41.4, -2.4, 2.4, ferro)
	for i, q in { { 44, -1.9 }, { 48, 1.8 }, { 56, -1.3 } } do
		local f = g:em(CFrame.new(q[2], q[1], if i == 2 then -1 else 1) * CFrame.Angles(math.pi / 2, 0, i))
		f:coluna("Antena", 0, 0, -0.5, 0.5, 2.8, World.branco, false)
	end
	g:enfeite("Mastro", -0.25, 0.25, 62, 76, -0.25, 0.25, ferro)
	local n = g:grupo("Luz")
	for _, y in { 41.4, 76 } do
		local l = n:enfeite("Lampada", -0.5, 0.5, y, y + 1, -0.5, 0.5, World.vermelho)
		PatioPecas.luz(l, 26, 1.4);
		(l:FindFirstChildWhichIsA("PointLight") :: PointLight).Color = Color3.fromRGB(255, 60, 50)
	end
	PatioPecas.noite(n)
	g:ponto("torre_de_radio", -9, 3, 0, -90)
end

-- O que preenche os vãos entre as casas, na beira das vielas.
local function beiradas(o: Kit.Obra, postas: { Vector3 })
	local g = o:grupo("Beiradas")
	local s = Random.new(9081)
	local n = 0
	for _, via in Mapa.vias() do
		if via.semCasas or via.nome == "pe" then
			continue
		end
		for i = 4, #via.am - 2, 2 do
			local a = via.am[i]
			for _, lado in { 1, -1 } do
				if a.muro == lado or a.dupla then
					continue
				end
				local nx, nz = a.hz * lado, -a.hx * lado
				local longe = via.largura / 2 + 4.6
				local x, z = a.x + nx * longe, a.z + nz * longe
				if not Mapa.livre(x, z, 3.4) or perto(postas, x, z, 8) or perto(V.portas(), x, z, 5) then
					continue
				end
				local f = g:em(CFrame.lookAt(Vector3.new(x, a.y, z), Vector3.new(a.x, a.y, a.z)))
				-- o piso desce até a terra; na beira do barranco não fica nada
				local pe = 0
				for _, q in { { -5, -5 }, { 5, -5 }, { 5, 5 }, { -5, 5 }, { 0, 5 }, { 0, 0 } } do
					local p = f.cf * Vector3.new(q[1], 0, q[2])
					pe = math.min(pe, Mapa.solo(p.X, p.Z) - a.y)
				end
				if pe < -6 then
					continue
				end
				n += 1
				local cor = Casa.CORES[s:NextInteger(1, #Casa.CORES)]
				if n % 5 == 1 then
					Q.barraca(f, 6.4, n)
					f:caixa("Canto", -3.9, 3.9, pe - 3.5, -0.05, -2.9, 3.5, Q.PEDRA, CONCRETO)
				else
					f:caixa("Canto", -3.6, 3.6, pe - 3.5, 0, -3.8, 3, Q.PEDRA:Lerp(V.TERRA, 0.5), CONCRETO)
					if n % 5 == 2 then
						Q.moto(f:em(CFrame.new(-1, 0, 0) * CFrame.Angles(0, 0.5, 0)), cor)
						LixoPecas.saco(f:em(CFrame.new(2.4, 0, 1.4)), s)
					elseif n % 5 == 3 then
						LixoPecas.tambor(f:em(CFrame.new(1.8, 0, 1)), n % 2 == 0)
						Q.caixote(f:em(CFrame.new(-1.4, 0, 0.8) * CFrame.Angles(0, 0.3, 0)), 2.6)
						Q.caixote(f:em(CFrame.new(-1.3, 2.1, 0.8)), 1.8, cor)
					elseif n % 5 == 4 then
						for _, q in { -3.2, 3.2 } do
							f:caixa("Esteio", q - 0.2, q + 0.2, 0, 6, 1.4, 1.8, Q.MADEIRA)
						end
						Q.varal(f, Vector3.new(-3.2, 5.8, 1.6), Vector3.new(3.2, 5.8, 1.6), s)
						f:caixa("Banquinho", -1.8, 1.8, 0, 1.6, -1.6, -0.2, Q.MADEIRA)
					else
						C.frondosa(
							f,
							s:NextNumber(17, 24),
							s:NextNumber(6, 7.4),
							MataPecas.VERDES[n % #MataPecas.VERDES + 1]
						)
						f:caixa("Canteiro", -1.7, 1.7, 0, 0.8, -1.7, 1.7, Q.PEDRA)
					end
				end
				table.insert(postas, Vector3.new(x, 0, z))
			end
		end
	end
end

local function feira(o: Kit.Obra, postas: { Vector3 })
	local g = o:grupo("Feira")
	for i, q in { { 1014, -484, 0.5 }, { 1024, -491, 2.6 }, { 1032, -482, -0.6 } } do
		Q.barraca(g:em(CFrame.new(q[1], 34, q[2]) * CFrame.Angles(0, q[3], 0)), 7, i + 1)
		table.insert(postas, Vector3.new(q[1], 0, q[2]))
	end
	-- carros velhos parados no pé do morro
	for _, q in { { 1008, -440, 1.75, "pixel" }, { 1032, -441, 1.4, "rancho" } } do
		local x, z = q[1] :: number, q[2] :: number
		local y = math.max(Mapa.solo(x, z), 13) + 0.2
		local f = g:em(CFrame.new(x, y, z) * CFrame.Angles(0, q[3] :: number, 0))
		f:caixa("Vaga", -5, 5, -2, 0.05, -10.5, 10.5, V.TERRA, CONCRETO)
		Carros.carro(f:em(CFrame.new(0, 0.05, 0)), q[4] :: string)
		table.insert(postas, Vector3.new(x, 0, z))
	end
end

---------------------------------------------------------------------------------------------
-- Mata

local BAIXAS = { "capim", "arbusto", "capim", "arbusto", "pedra", "arbusto" }

-- Lotes e matas de outros geradores, que esta mata não invade.
local function alheio(x: number, z: number): boolean
	return (x < 905 and z > -478) or (x < 844 and z < -850)
end

local function mata(o: Kit.Obra, postas: { Vector3 })
	local g = o:grupo("Mata")
	local s = Random.new(2828)
	for gx = 762, 1296, 12.5 do
		for gz = -912, -392, 12.5 do
			local x, z = gx + s:NextNumber(-4.6, 4.6), gz + s:NextNumber(-4.6, 4.6)
			local longe = Mapa.longe(x, z)
			if longe > Mapa.EMENDA or alheio(x, z) or not Mapa.livre(x, z, 2) or perto(postas, x, z, 6.5) then
				continue
			end
			local y = Mapa.solo(x, z)
			if y < 9 then
				continue
			end
			local desce = 0
			for _, d in { { 4, 0 }, { -4, 0 }, { 0, 4 }, { 0, -4 } } do
				desce = math.max(desce, math.abs(Mapa.solo(x + d[1], z + d[2]) - y))
			end
			if desce > 7 then
				continue
			end
			local arvore: number
			if longe > 0 then
				arvore = 0.74
			elseif y > 119 then
				arvore = 0.14
			elseif z > -500 and y < 19 then
				arvore = 0.16
			else
				arvore = 0.62
			end
			local f = g:em(CFrame.new(x, y - 0.3, z) * CFrame.Angles(0, s:NextNumber(0, 6), 0))
			local sorte = s:NextNumber()
			if sorte < arvore and Mapa.livre(x, z, 4.4) then
				local alto = s:NextNumber(18, 29)
				-- a copa não entra na casa ao lado
				local raio = 4.4
				while raio < 9 and Mapa.livre(x, z, raio + 0.8) do
					raio += 0.8
				end
				local largo = raio * 1.75
				if s:NextNumber() < 0.55 then
					local verde = MataPecas.VERDES[s:NextInteger(1, #MataPecas.VERDES)]
					C.frondosa(
						f,
						alto,
						math.min(alto * s:NextNumber(0.45, 0.6), largo),
						verde:Lerp(World.lima, s:NextNumber(0, 0.35))
					)
				else
					MataPecas.arvore(f, alto, math.min(alto * 0.62, largo), s)
				end
				table.insert(postas, Vector3.new(x, 0, z))
			elseif sorte < arvore + 0.26 then
				J.PLANTAS[BAIXAS[s:NextInteger(1, #BAIXAS)]](f, s)
			end
		end
	end
end

---------------------------------------------------------------------------------------------
-- Trilha da estação

local VOXEL = 4

-- Trilha de terra da passarela da Estação Leste até a rua do pé do morro.
V.TRILHA = {
	Vector3.new(1076, 12, -274),
	Vector3.new(1070, 12, -300),
	Vector3.new(1079, 12, -330),
	Vector3.new(1073, 12, -362),
	Vector3.new(1084, 12, -396),
	Vector3.new(1086, 12, -414),
}

-- Pontos da trilha, um a cada ~4 studs.
local function passos(): { Vector3 }
	local lista = {}
	for i = 1, #V.TRILHA - 1 do
		local a, b = V.TRILHA[i], V.TRILHA[i + 1]
		local n = math.ceil((b - a).Magnitude / 4)
		for k = 0, n - 1 do
			table.insert(lista, a:Lerp(b, k / n))
		end
	end
	return lista
end

local function trilha(o: Kit.Obra, postas: { Vector3 })
	local g = o:grupo("Trilha")
	local s = Random.new(415)
	local antes: { Attachment }? = nil
	for i, p in passos() do
		table.insert(postas, p)
		if i % 9 == 4 then
			local ganchos = Q.poste(g:em(CFrame.new(p + Vector3.new(4.6, 0, 0))), 19, true, false, 0)
			if antes then
				for k, gancho in ganchos do
					Q.fio((antes :: { Attachment })[k], gancho, 2.4)
				end
			end
			antes = ganchos
		elseif i % 3 == 0 then
			local lado = if i % 2 == 0 then -5.4 else 7.6
			MataPecas.arbusto(g:em(CFrame.new(p + Vector3.new(lado, -0.3, 0))), s:NextNumber(1.3, 2.2), s)
		end
	end
end

-- Só troca a grama por terra batida onde `pinta` diz; a altura do chão fica como está.
local function pintar(
	terrain: Terrain,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	pinta: (number, number) -> boolean
)
	local terra = Ilha.MATERIAIS.trilha.material
	local regiao = Region3.new(Vector3.new(x0, -4, z0), Vector3.new(x1, 28, z1))
	local mats, occ = terrain:ReadVoxels(regiao, VOXEL)
	for i = 1, mats.Size.X do
		for k = 1, mats.Size.Z do
			local x, z = x0 + (i - 0.5) * VOXEL, z0 + (k - 0.5) * VOXEL
			if not pinta(x, z) then
				continue
			end
			for n = mats.Size.Y, 1, -1 do
				if occ[i][n][k] > 0 then
					mats[i][n][k] = terra
					if n > 1 then
						mats[i][n - 1][k] = terra
					end
					break
				end
			end
		end
	end
	terrain:WriteVoxels(regiao, VOXEL, mats, occ)
end

local function pintarCaminhos(terrain: Terrain)
	local lista = passos()
	pintar(terrain, 1056, 1104, -420, -264, function(x, z)
		return perto(lista, x, z, 3.6)
	end)
	-- a rua do pé do morro: terra embaixo do piso e nas beiras, para o capim não furar a pista
	local via = Mapa.via("pe")
	pintar(terrain, 740, 1000, -520, -400, function(x, z)
		local d, a = Mapa.perto(via, x, z)
		if a.s < 1 then
			return false
		end
		local m, c = via.largura / 2, 0
		if a.s < via.am[V.BOCA].s then
			m, c = meiaBoca(via, a.s)
		end
		return d < m + c + 4 + math.noise(x / 9, z / 9, 3.1) * 2.4
	end)
end

---------------------------------------------------------------------------------------------

function V.construir(modelo: Model, _cf: CFrame)
	local o = Kit.nova(modelo, CFrame.identity)
	local vielas = o:grupo("Vielas")
	for k, via in Mapa.vias() do
		pista(vielas, via, k)
		if via.nome == "pe" then
			boca(vielas, via, k)
		end
	end
	muros(o)
	mural(o)
	local casas = o:grupo("Casas")
	for i, c in Mapa.casas() do
		Casa.construir(casas, c)
		if i % 8 == 0 then
			task.wait()
		end
	end
	mirante(o)
	local f = Mapa.FAROL
	Pier.farol(o:em(CFrame.new(f.x, f.y, f.z) * CFrame.Angles(0, math.pi, 0)))
	torre(o)
	local postas = postes(o)
	for _, q in Mapa.FECHOS do
		for i = 0, 4 do
			table.insert(postas, q[1]:Lerp(q[2], i / 4))
		end
	end
	feira(o, postas)
	beiradas(o, postas)
	trilha(o, postas)
	mata(o, postas)
end

---------------------------------------------------------------------------------------------
-- Terreno

function V.esculpir(_cf: CFrame, terrain: Terrain)
	local M = Ilha.MATERIAIS
	terrain:SetMaterialColor(M.barranco.material, M.barranco.cor)
	local X0, X1, Z0, Z1 = 752, 1304, -920, -368
	local nx, nz = (X1 - X0) / VOXEL, (Z1 - Z0) / VOXEL
	local altura, beira, usa = {}, {}, {}
	local vias = Chales.contexto().vias
	for i = 0, nx + 1 do
		altura[i], beira[i], usa[i] = {}, {}, {}
		for k = 0, nz + 1 do
			local x, z = X0 + (i - 0.5) * VOXEL, Z0 + (k - 0.5) * VOXEL
			local longe = Mapa.longe(x, z)
			local sim = longe < Mapa.EMENDA and not alheio(x, z) and Mapa.aoTrilho(x, z) > 15
			if sim and longe > 0 then
				for _, v in vias do
					sim = sim and not Mansoes.perto(v.am, x, z, v.total / 2 + 6)
				end
			end
			usa[i][k] = sim
			if longe < Mapa.EMENDA + 8 then
				altura[i][k], beira[i][k] = Mapa.solo(x, z)
				-- junto da viela vale o canto mais baixo do bloco: a terra não sobe no piso
				if beira[i][k] < 3 then
					for _, q in { { -2, -2 }, { 2, -2 }, { 2, 2 }, { -2, 2 } } do
						altura[i][k] = math.min(altura[i][k], (Mapa.solo(x + q[1], z + q[2])))
					end
				end
			else
				altura[i][k], beira[i][k] = 12, 99
			end
		end
		if i % 10 == 0 then
			task.wait()
		end
	end
	local Y0, Y1 = 0, 164
	local BLOCO = 16
	for ci = 1, nx, BLOCO do
		local ate = math.min(ci + BLOCO - 1, nx)
		local regiao = Region3.new(Vector3.new(X0 + (ci - 1) * VOXEL, Y0, Z0), Vector3.new(X0 + ate * VOXEL, Y1, Z1))
		local mats, occ = terrain:ReadVoxels(regiao, VOXEL)
		for a = 1, ate - ci + 1 do
			local i = ci + a - 1
			for k = 1, nz do
				if not usa[i][k] then
					continue
				end
				local h = altura[i][k]
				local x, z = X0 + (i - 0.5) * VOXEL, Z0 + (k - 0.5) * VOXEL
				local cai = math.max(
					math.abs(h - altura[i - 1][k]),
					math.abs(h - altura[i + 1][k]),
					math.abs(h - altura[i][k - 1]),
					math.abs(h - altura[i][k + 1])
				)
				local longe = Mapa.longe(x, z)
				local ruido = math.noise(x / 15, z / 15, 5.5)
				local topo: Enum.Material
				if cai > 4.4 and (longe < 14 or ruido > 0.1) then
					topo = M.barranco.material
				elseif beira[i][k] < 2.6 then
					topo = M.trilha.material
				elseif longe > 0 then
					topo = M.montanha.material
				elseif h > 116 or (z > -500 and h < 20) then
					topo = M.grama.material
				else
					topo = if ruido > 0.12 then M.montanha.material else M.trilha.material
				end
				for n = 1, mats.Size.Y do
					local o = (h - (Y0 + (n - 1) * VOXEL)) / VOXEL - 0.5
					if o >= 1 then
						occ[a][n][k] = 1
						mats[a][n][k] = if o < 2
							then topo
							elseif longe < 24 then M.barranco.material
							else M.pedra.material
					elseif o > 0 then
						occ[a][n][k] = math.max(o, 0.02)
						mats[a][n][k] = topo
					else
						occ[a][n][k] = 0
						mats[a][n][k] = Enum.Material.Air
					end
				end
			end
		end
		terrain:WriteVoxels(regiao, VOXEL, mats, occ)
		task.wait()
	end
	pintarCaminhos(terrain)
end

-- Lugares a que se chega a pé desde o pé do morro, em coordenadas do mundo.
function V.lugares(): { [string]: Vector3 }
	local lista: { [string]: Vector3 } = {}
	for _, via in Mapa.vias() do
		for q, a in { via.am[math.ceil(#via.am / 2)], via.am[#via.am - 1] } do
			lista[`{via.nome}_{q}`] = Vector3.new(a.x, a.y, a.z)
		end
	end
	for _, c in Mapa.casas() do
		lista[`casa_{c.n}`] = Mapa.cf(c) * Vector3.new(0, 0, 0)
		if c.andares > 1 then
			lista[`casa_{c.n}_em_cima`] = Mapa.cf(c) * Vector3.new(0, (c.andares - 1) * Casa.ALTO, 0)
		end
	end
	local m = Mapa.MIRANTE
	lista.mirante = Vector3.new(m.x + 8, m.y, m.z + 6)
	local f = Mapa.FAROL
	lista.farol = Vector3.new(f.x + 4.2, f.y, f.z + 4.2)
	return lista
end

return V
