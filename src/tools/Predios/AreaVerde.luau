--!strict
-- A área verde do Residencial (VOX-30): um gramado com morrotes baixos, caminhos que se
-- encontram num largo com uma árvore grande, bancos, postes e canteiros. O mesmo modelo traz
-- as árvores das calçadas das quatro Ruas das Casas, o verde entre os quintais e a beira do
-- mar e o mirante com bancos no fim da Rua das Casas 4. Sem brinquedos, quadra nem texto.
--
-- O gramado usa as coordenadas do lote (a Rua das Casas 2 em -Z, a Rua das Casas 4 em +X); o
-- resto usa as do mundo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.PracaPecas)
local Casas = require(script.Parent.Casas)
local Geometria = require(script.Parent.Parent.Ruas.Geometria)
local J = require(script.Parent.MansaoJardim)
local Kit = require(script.Parent.Kit)
local Mansoes = require(script.Parent.Mansoes)
local Moveis = require(script.Parent.Moveis)
local Parcela = require(script.Parent.Parent.Lotes.Parcela)
local Ruas = require(script.Parent.Parent.Ruas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World

local Area = {}

Area.LOTE = { 40, 35 } -- meia frente e meio fundo
Area.LARGO = { 0, 2, 10.5 } -- x, z e raio do largo
Area.LARGURA = 5.4 -- dos caminhos
-- cada caminho sai da calçada (ou de outro caminho) e chega ao largo: curva por 4 pontos
Area.CAMINHOS = {
	{ { -25, -39 }, { -27, -20 }, { -20, -8 }, { -8, -2 } },
	{ { 43, 20 }, { 28, 23 }, { 20, 12 }, { 8, 6 } },
	{ { 41, -36 }, { 30, -26 }, { 20, -16 }, { 6, -6 } },
	{ { -23, -14 }, { -40, 6 }, { -32, 28 }, { -12, 27 } },
	{ { -12, 27 }, { 4, 27 }, { 14, 24 }, { 21, 16.5 } },
}
-- morrotes baixos: x, z, altura, raio
Area.RELEVO = {
	{ -9, -24, 1.7, 13 },
	{ 34, -7, 1.5, 12 },
	{ -17, 12, 1.1, 9 },
	{ 6, -31, 0.8, 9 },
}
-- árvores: tipo, x, z
Area.ARVORES = {
	{ "frondosa", -9, -23 },
	{ "copada", 9, -28 },
	{ "cerejeira", 1, -17 },
	{ "jacaranda", 34, -8 },
	{ "cerejeira", 23, -3 },
	{ "bordo", 37, 7 },
	{ "copada", -35.5, -24 },
	{ "bordo", -36, -4 },
	{ "frondosa", -17, 12 },
	{ "jacaranda", -36, 30 },
	{ "pinheiro", -22, 32.5 },
	{ "copada", 3, 32.5 },
	{ "pinheiro", 17, 32 },
	{ "frondosa", 33, 31 },
	{ "oliveira", 5, 18.5 },
}
-- bancos na beira dos caminhos: x, z, para onde olha (graus)
Area.BANCOS = {
	{ -27.8, 10, 90 },
	{ -9, 22, 180 },
	{ 26, -17, 40 },
	{ 30, 15.4, 180 },
}
Area.POSTES = { { -20.5, -24 }, { 24.5, -26.5 }, { 34, 26 }, { -23, 20.5 }, { 12, 14.5 }, { -13, -9.5 } }

-- As ruas que ganham árvores na calçada: nome, de s até s e distância entre elas.
Area.CALCADAS = {
	{ "Rua das Casas 1", 42, 330, 26 },
	{ "Rua das Casas 2", 4, 330, 26 },
	{ "Rua das Casas 3", 58, 284, 26 },
	{ "Rua das Casas 4", 50, 262, 26 },
}
-- Beiras verdes atrás dos quintais: via, de s até s, lado, de onde até onde (do meio da rua).
Area.BEIRAS = {
	{ "Rua das Casas 1", 44, 330, 1, 86, 128 },
	{ "Rua das Casas 2", -6, 84, -1, 82, 120 },
	{ "Rua das Casas 2", 150, 324, -1, 86, 122 },
	{ "Rua das Casas 2", 84, 150, -1, 24, 100 }, -- em volta do balão da Rua das Casas 4
	{ "Rua das Casas 1", 280, 329, -1, 24, 70 }, -- o fim da Rua das Casas 1
}

local function bezier(q: { { number } }, t: number): { number }
	local u = 1 - t
	local a, b, c, d = u ^ 3, 3 * u * u * t, 3 * u * t * t, t ^ 3
	return {
		a * q[1][1] + b * q[2][1] + c * q[3][1] + d * q[4][1],
		a * q[1][2] + b * q[2][2] + c * q[3][2] + d * q[4][2],
	}
end

local trilhas: { { { number } } } = {}
for _, q in Area.CAMINHOS do
	local pontos = {}
	for i = 0, 14 do
		table.insert(pontos, bezier(q, i / 14))
	end
	table.insert(trilhas, pontos)
end

-- Distância até a beira do pavimento mais perto (negativo: em cima dele).
function Area.atePiso(x: number, z: number): number
	local d = math.sqrt((x - Area.LARGO[1]) ^ 2 + (z - Area.LARGO[2]) ^ 2) - Area.LARGO[3]
	for _, pontos in trilhas do
		for i = 1, #pontos - 1 do
			local a, b = pontos[i], pontos[i + 1]
			local dx, dz = b[1] - a[1], b[2] - a[2]
			local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
			local px, pz = a[1] + dx * t - x, a[2] + dz * t - z
			d = math.min(d, math.sqrt(px * px + pz * pz) - Area.LARGURA / 2)
		end
	end
	return d
end

-- Altura do gramado (0 = calçada).
function Area.solo(x: number, z: number): number
	local h = -0.3
	for _, m in Area.RELEVO do
		local t = math.clamp(1 - math.sqrt((x - m[1]) ^ 2 + (z - m[2]) ^ 2) / m[4], 0, 1)
		h += m[3] * t * t * (3 - 2 * t)
	end
	-- plano na beira dos caminhos
	local t = math.clamp((Area.atePiso(x, z) - 1.5) / 6, 0, 1)
	return -0.3 + (h + 0.3) * t
end

function Area.terreno(x: number, z: number): (number?, Enum.Material)
	if math.abs(x) > Area.LOTE[1] or math.abs(z) > Area.LOTE[2] then
		return nil, Enum.Material.Grass
	end
	if Area.atePiso(x, z) < 1.6 then
		return -1.6, Enum.Material.Ground
	end
	return Area.solo(x, z), Enum.Material.Grass
end

local function gramado(o: Kit.Obra)
	local s = Random.new(77)
	local g = o:grupo("Gramado")
	for _, pontos in trilhas do
		J.faixa(g, pontos, Area.LARGURA, "terracota")
	end
	-- o largo, com um canteiro redondo e a árvore grande
	local lx, lz, r = Area.LARGO[1], Area.LARGO[2], Area.LARGO[3]
	local piso = J.PISOS.terracota
	local largo = g:em(CFrame.new(lx, 0, lz))
	local disco = largo:coluna("Largo", 0, 0, -1.5, J.TOPO + 0.02, r * 2, piso[1])
	disco.Material = piso[2]
	local aro = largo:coluna("Canteiro", 0, 0, -1, 1.3, 9, World.pedra:Lerp(World.quartzo, 0.4))
	aro.Material = Enum.Material.Slate
	largo:coluna("Terra", 0, 0, 1.3, 1.36, 8, World.marrom, false).Material = Enum.Material.Ground
	C.frondosa(largo:em(CFrame.new(0, 1.2, 0)), 21, 16, World.folha:Lerp(World.verde, 0.3))
	for i = 0, 7 do
		local a = i * math.pi / 4 + 0.3
		J.PLANTAS[if i % 2 == 0 then "flores" else "arbusto"](
			largo:em(CFrame.new(math.cos(a) * 2.9, 1.3, math.sin(a) * 2.9)),
			s
		)
	end
	-- bancos em volta do canteiro, de costas para a árvore
	for _, graus in { 45, 165, 285 } do
		Moveis.bancoDePraca(largo:em(CFrame.Angles(0, math.rad(graus), 0) * CFrame.new(0, J.TOPO, -6.3)))
	end
	for _, q in Area.BANCOS do
		local b = g:em(CFrame.new(q[1], -0.05, q[2]) * CFrame.Angles(0, math.rad(q[3]), 0))
		b:caixa("Base", -3.4, 3.4, -1.6, 0.05, -1.8, 1.8, World.cinzaClaro, Enum.Material.Slate)
		Moveis.bancoDePraca(b)
	end
	for _, q in Area.POSTES do
		C.poste(g:em(CFrame.new(q[1], Area.solo(q[1], q[2]), q[2])))
	end
	for _, q in Area.ARVORES do
		J.ARVORES[q[1]](g:em(CFrame.new(q[2], Area.solo(q[2], q[3]) - 0.3, q[3])), s)
	end
	-- canteiros soltos no gramado, longe do que já está lá
	local flores = { "hortensia", "flores", "lavanda", "arbusto", "rosa", "capim" }
	for i = 1, 70 do
		local x, z = s:NextNumber(-38, 38), s:NextNumber(-32, 33)
		local livre = Area.atePiso(x, z) > 1.8 and Area.atePiso(x, z) < 9
		for _, lista in { Area.BANCOS, Area.POSTES } do
			for _, q in lista do
				livre = livre and (q[1] - x) ^ 2 + (q[2] - z) ^ 2 > 24
			end
		end
		for _, q in Area.ARVORES do
			livre = livre and (q[2] - x) ^ 2 + (q[3] - z) ^ 2 > 7
		end
		if livre then
			J.PLANTAS[flores[i % #flores + 1]](g:em(CFrame.new(x, Area.solo(x, z) - 0.15, z)), s)
		end
	end
end

type Ponto = { p: Vector3, n: Vector3 }

local function sobre(via: Ruas.Via, s: number, lado: number, longe: number): Ponto
	local p = Ruas.pontoEm(via.am, via.ys, math.clamp(s, 0, via.comprimento))
	local a = Ruas.pontoEm(via.am, via.ys, math.clamp(s - 3, 0, via.comprimento - 1))
	local b = Ruas.pontoEm(via.am, via.ys, math.clamp(s + 3, 1, via.comprimento))
	local nx, nz = Geometria.normal(b.X - a.X, b.Z - a.Z)
	local n = Vector3.new(nx, 0, nz) * lado
	return { p = p + n * longe, n = n }
end

local function perto(lista: { Vector3 }, p: Vector3, r: number): boolean
	for _, q in lista do
		if (q.X - p.X) ^ 2 + (q.Z - p.Z) ^ 2 < r * r then
			return true
		end
	end
	return false
end

-- Onde vão as árvores da calçada (fora de caminhos, entradas de carros e cruzamentos).
function Area.calcadas(): { Ponto }
	local ctx = Casas.contexto()
	local pontos = {}
	for _, rua in Area.CALCADAS do
		for _, via in ctx.vias do
			if via.nome ~= rua[1] then
				continue
			end
			for lado = -1, 1, 2 do
				for s = rua[2], math.min(rua[3], via.comprimento - 40), rua[4] do
					-- um pouco para a frente ou para trás, se ali é uma entrada
					for _, vai in { 0, 4, -4, 8, -8 } do
						local q = sobre(via, s + (lado + 1) * 6 + vai, lado, via.total / 2 - 5.6)
						local pode = true
						for _, v in ctx.vias do
							if v ~= via and Mansoes.perto(v.am, q.p.X, q.p.Z, v.total / 2 + 9) then
								pode = false
							end
						end
						for id, p in ctx.parcelas do
							local l = p.cf:PointToObjectSpace(q.p)
							if l.Z < -20 or l.Z > 8 then
								continue
							end
							local f = Casas.FICHAS[id].quintal
							pode = pode and math.abs(l.X - f.portao) > 4.6
							for _, c in f.carros do
								pode = pode and math.abs(l.X - c.x) > c.w / 2 + 2.4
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
		end
	end
	return pontos
end

local function verde(o: Kit.Obra)
	local ctx = Casas.contexto()
	local chao = Mansoes.contexto().chao
	local s = Random.new(4123)
	local postes: { Vector3 } = {}
	local ruas = workspace:FindFirstChild("Ruas")
	for _, p in if ruas then ruas:GetDescendants() else {} do
		if p.Name == "Poste" and p:IsA("Model") then
			table.insert(postes, p:GetPivot().Position)
		end
	end

	local g = o:grupo("ArvoresDaRua")
	-- copa alta, para passar por baixo
	local cores = {
		World.rosa:Lerp(World.quartzo, 0.35),
		World.folha:Lerp(World.verde, 0.35),
		World.vermelho:Lerp(World.laranja, 0.25),
		World.folha:Lerp(World.lima, 0.3),
	}
	for i, q in Area.calcadas() do
		if perto(postes, q.p, 6) then
			continue
		end
		local b = g:em(CFrame.lookAt(q.p, q.p + q.n) + Vector3.yAxis * Ruas.TOPO_CALCADA)
		b:enfeite("Canteiro", -1.7, 1.7, -0.4, 0.06, -1.7, 1.7, World.cinza)
		b:enfeite("Terra", -1.4, 1.4, 0, 0.1, -1.4, 1.4, World.marrom, Enum.Material.Ground)
		local giro = b:em(CFrame.Angles(0, s:NextNumber(0, 6), 0))
		C.frondosa(giro, s:NextNumber(14.5, 16.5), s:NextNumber(7, 8.4), cores[(i // 5) % #cores + 1])
	end

	-- o mirante: um patamar de lajes depois do balão da Rua das Casas 4, virado para o mar
	local mirante: Ponto? = nil
	for _, via in ctx.vias do
		if via.nome == "Rua das Casas 4" then
			local fim = Ruas.pontoEm(via.am, via.ys, via.comprimento)
			local antes = Ruas.pontoEm(via.am, via.ys, via.comprimento - 6)
			local d = Vector3.new(fim.X - antes.X, 0, fim.Z - antes.Z).Unit
			mirante = { p = fim + d * 34, n = d }
		end
	end
	assert(mirante, "a Rua das Casas 4 sumiu do traçado")
	local base = CFrame.lookAt(mirante.p, mirante.p + mirante.n) + Vector3.yAxis * Ruas.TOPO_CALCADA
	local m = o:grupo("Mirante"):em(base)
	m:caixa("Patamar", -13, 13, -7, 0, -9, 1.5, World.arenito:Lerp(World.quartzo, 0.4), Enum.Material.Slate)
	for _, x in { -7, 7 } do
		Moveis.bancoDePraca(m:em(CFrame.new(x, 0, -4.6)))
	end
	for _, l in { { -13, 13, -9, -8.4 }, { -13, -12.4, -8.4, 0 }, { 12.4, 13, -8.4, 0 } } do
		m:caixa("Mureta", l[1], l[2], 0, 1.9, l[3], l[4], World.pedra:Lerp(World.quartzo, 0.3), Enum.Material.Slate)
	end
	C.poste(m:em(CFrame.new(0, 0, -7)))

	-- árvores e arbustos em manchas entre os quintais e a beira do mar
	local mata = o:grupo("Verde")
	local postas: { Vector3 } = {}
	local arvores = { "copada", "frondosa", "pinheiro", "oliveira", "copada", "bordo" }
	local plantas = { "arbusto", "capim", "flores", "pedra", "arbusto", "hortensia", "capim" }
	for k, t in Area.BEIRAS do
		local via: Ruas.Via? = nil
		for _, v in ctx.vias do
			if v.nome == t[1] then
				via = v
			end
		end
		assert(via, "falta a " .. t[1])
		for q = t[2], t[3], 9 do
			for longe = t[5], t[6], 9 do
				local a = math.clamp(q + s:NextNumber(-4, 4), 0, via.comprimento)
				local em = sobre(via, a, t[4], longe + s:NextNumber(-3.5, 3.5)).p
				local h = chao.altura(em.X, em.Z)
				local mancha = math.noise(em.X / 30, em.Z / 30, 2.5 + k)
				local arvore = mancha > 0.02
				local r = if arvore then 4.4 else 2.2
				local pode = h > 7 and not perto(postas, em, 6.5) and not perto(postes, em, 5)
				for _, p in ctx.parcelas do
					local l = p.cf:PointToObjectSpace(em)
					pode = pode and Parcela.dentro(p, l.X, l.Z) < -r
				end
				for _, v in ctx.vias do
					pode = pode and not Mansoes.perto(v.am, em.X, em.Z, v.total / 2 + r)
					if v.nome == "Rua das Casas 4" or v.nome == "Rua das Casas 1" then
						local fim = Ruas.pontoEm(v.am, v.ys, v.comprimento)
						pode = pode and Vector3.new(fim.X - em.X, 0, fim.Z - em.Z).Magnitude > 35 + r
					end
				end
				-- a vista do mirante fica aberta
				local l = base:PointToObjectSpace(em)
				pode = pode and not (math.abs(l.X) < 16 and l.Z < 4)
				if not pode then
					continue
				end
				local b = mata:em(CFrame.new(em.X, h - 0.4, em.Z) * CFrame.Angles(0, s:NextNumber(0, 6), 0))
				if arvore then
					J.ARVORES[arvores[s:NextInteger(1, #arvores)]](b, s)
				elseif s:NextNumber() < 0.6 then
					J.PLANTAS[plantas[s:NextInteger(1, #plantas)]](b, s)
				else
					continue
				end
				table.insert(postas, em)
			end
		end
	end
end

function Area.construir(modelo: Model, cf: CFrame)
	gramado(Kit.nova(modelo, cf))
	verde(Kit.nova(modelo, CFrame.identity))
end

function Area.planta(): { [string]: any }
	local x, z = Area.LOTE[1], Area.LOTE[2]
	return {
		construir = Area.construir,
		semChao = true,
		natural = true,
		alem = { { -x, x, -z, z } },
		terreno = Area.terreno,
		faixa = { -12, 8 },
	}
end

return Area
