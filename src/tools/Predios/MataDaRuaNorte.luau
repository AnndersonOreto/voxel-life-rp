--!strict
-- Mata da Rua Norte (VOX-29): o trecho sem construção entre a rua e o trilho, depois da
-- Estação Centro (pedido do dono em 23/12: só natureza, com relevo irregular e um pouco de
-- lixo jogado, para a cidade parecer de verdade). Moitas e árvores tortas em grupos, cerca
-- velha na beira do trilho com um buraco, trilha de quem corta caminho, poça com valeta, um
-- canto com sofá velho e balanço de pneu, e entulho perto da esquina.
-- Coordenadas em MataTerreno.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local E = require(script.Parent.EstacaoPecas)
local Kit = require(script.Parent.Kit)
local L = require(script.Parent.LixoPecas)
local M = require(script.Parent.MataPecas)
local Moveis = require(script.Parent.Moveis)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local PracaPecas = require(script.Parent.PracaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local T = require(script.Parent.MataTerreno)

local World = Style.World

local Mata = {}

Mata.ALEM = { T.RUA, T.NORTE }
Mata.terreno = T.chao

-- Lugares das cenas, sem árvore nem pedra em cima: { x, z, raio }.
Mata.CANTO = { 24, 3, 10 } -- sofá, tambor de fogueira e pneus
Mata.BALANCO = { 62, 9, 8 }
Mata.TRONCO = { 90, 9, 10 }
Mata.ENTULHO = { -112, -10, 10 }
Mata.CARRINHO = { -80, -13, 5 }
local CENAS = { Mata.CANTO, Mata.BALANCO, Mata.TRONCO, Mata.ENTULHO, Mata.CARRINHO, { -58, -16, 6 } }

-- Peça apoiada no chão em (x, z), inclinada como ele.
local function pousa(o: Kit.Obra, x: number, z: number, graus: number?): Kit.Obra
	local e = 1.5
	local dx = (T.solo(x + e, z) - T.solo(x - e, z)) / (2 * e)
	local dz = (T.solo(x, z + e) - T.solo(x, z - e)) / (2 * e)
	local cima = Vector3.new(-dx, 1, -dz).Unit
	local lado = cima:Cross(Vector3.zAxis).Unit
	local cf = CFrame.fromMatrix(Vector3.new(x, T.solo(x, z), z), lado, cima)
	return o:em(cf * CFrame.Angles(0, math.rad(graus or 0), 0))
end

-- Peça de pé (árvore), um pouco torta.
local function planta(o: Kit.Obra, x: number, z: number, s: Random, torta: number): Kit.Obra
	return o:em(
		CFrame.new(x, T.solo(x, z), z)
			* CFrame.Angles(s:NextNumber(-torta, torta), s:NextNumber(0, 6.2), s:NextNumber(-torta, torta))
	)
end

-- Dá para plantar aqui? `folga`: distância das trilhas e das cenas.
local function livre(x: number, z: number, folga: number): boolean
	if not T.altura(x, z) or T.daTrilha(x, z) < 2 + folga or T.daPoca(x, z) < 1.25 or T.doTrilho(x, z) < 11.5 then
		return false
	end
	if z < 50 and (z < -20 + folga or x < -136 + folga) then
		return false
	end
	for _, c in CENAS do
		if (x - c[1]) ^ 2 + (z - c[2]) ^ 2 < c[3] ^ 2 then
			return false
		end
	end
	return true
end

-- Sorteia lugares numa área até `total` peças, com distância mínima entre elas. `onde`
-- (0 a 1) é a chance em cada ponto: dá os grupos e as clareiras.
local function espalhar(
	area: { number },
	total: number,
	distancia: number,
	folga: number,
	s: Random,
	usados: { Vector3 },
	onde: (x: number, z: number) -> number,
	fazer: (x: number, z: number) -> ()
)
	local feitos = 0
	for _ = 1, total * 14 do
		if feitos >= total then
			return
		end
		local x, z = s:NextNumber(area[1], area[2]), s:NextNumber(area[3], area[4])
		if s:NextNumber() > onde(x, z) or not livre(x, z, folga) then
			continue
		end
		local p, perto = Vector3.new(x, 0, z), false
		for _, u in usados do
			if (u - p).Magnitude < distancia then
				perto = true
				break
			end
		end
		if not perto then
			table.insert(usados, p)
			fazer(x, z)
			feitos += 1
		end
	end
end

local function bosque(x: number, z: number): number
	return math.clamp(0.35 + math.noise(x / 26, z / 26, 4.4) * 2.2, 0.04, 1)
end

local function vegetacao(o: Kit.Obra)
	local s = Random.new(2906)
	for i, area in Mata.ALEM do
		local g = o:grupo(if i == 1 then "MataDaRua" else "MataDoTrilho")
		local norte = i == 2
		local troncos: { Vector3 } = {}
		espalhar(area, if norte then 34 else 44, 6.5, 2.5, s, troncos, bosque, function(x, z)
			local k = s:NextNumber()
			-- perto do trilho e do outro lado, mais pinheiros, como na mata da estação
			local pinho = if norte then 0.55 else 0.12 + math.clamp((z - 5) / 90, 0, 0.3)
			if k < pinho then
				PracaPecas.pinheiro(
					planta(g, x, z, s, 0.05),
					s:NextNumber(13, 25),
					s:NextNumber(3.4, 5.4),
					s:NextInteger(0, 8)
				)
			elseif k > 0.95 then
				M.seca(planta(g, x, z, s, 0.08), s:NextNumber(9, 13), s)
			else
				M.arvore(planta(g, x, z, s, 0.07), s:NextNumber(9, 19), s:NextNumber(7, 12), s)
			end
		end)
		espalhar(area, if norte then 16 else 26, 5, 2.5, s, troncos, function()
			return 0.6
		end, function(x, z)
			if s:NextNumber() < 0.45 then
				E.rocha(planta(g, x, z, s, 0.2), s:NextNumber(1.8, 5), s:NextInteger(0, 9))
			else
				M.pedrinha(planta(g, x, z, s, 0.1), s:NextNumber(0.5, 1.2), s)
			end
		end)
		-- mato rasteiro, também debaixo das árvores
		local baixos: { Vector3 } = {}
		espalhar(area, if norte then 24 else 52, 4, 1.5, s, baixos, function(x, z)
			return 0.25 + bosque(x, z)
		end, function(x, z)
			M.arbusto(planta(g, x, z, s, 0.1), s:NextNumber(1, 2.5), s)
		end)
		espalhar(area, if norte then 22 else 95, 2.4, 0.2, s, baixos, function()
			return 0.8
		end, function(x, z)
			M.capim(planta(g, x, z, s, 0.05), s:NextNumber(1.6, 3.6), s)
		end)
		espalhar(area, if norte then 8 else 26, 2.4, 0.6, s, baixos, function(x, z)
			return math.clamp(0.5 - bosque(x, z), 0, 1) -- flores nas clareiras
		end, function(x, z)
			M.flores(planta(g, x, z, s, 0.05), s)
		end)
	end
	-- tocos na beira das clareiras
	for _, t in { { 14, -9, 2.2 }, { -46, -7, 1.8 }, { 74, 4, 2 }, { -88, 2, 2.4 } } do
		M.toco(planta(o, t[1], t[2], s, 0.05), t[3], s)
	end
	M.tombada(pousa(o, Mata.TRONCO[1], Mata.TRONCO[2], 8), 15, s)
end

-- Poça da valeta: taboas, pedras, um pneu e a manilha que traz a água da rua.
local function poca(o: Kit.Obra)
	local s = Random.new(77)
	local g = o:grupo("Poca")
	local p = T.POCA
	for i = 1, 9 do
		local a = 0.4 + i * 0.52
		local x, z = p.x + math.cos(a) * p.rx * 1.02, p.z + math.sin(a) * p.rz * 1.05
		M.taboa(planta(g, x, z, s, 0.05), s)
	end
	for i = 1, 8 do
		local a = i * 0.79 + 0.3
		local x, z = p.x + math.cos(a) * p.rx * 1.25, p.z + math.sin(a) * p.rz * 1.3
		M.pedrinha(planta(g, x, z, s, 0.1), s:NextNumber(0.6, 1.4), s)
	end
	L.pneu(g:em(CFrame.new(p.x + 6, T.AGUA - 0.5, p.z - 3) * CFrame.Angles(0.35, 0.8, 0.2)), true)
	L.manilha(g:em(CFrame.new(T.VALETA[1], 0, -21)))
end

-- Cerca velha entre a mata e a linha: mourões de concreto tortos, arame frouxo e faltando, e
-- um buraco onde a trilha passa.
local function cerca(o: Kit.Obra)
	local s = Random.new(31)
	local g = o:grupo("CercaVelha")
	local CONCRETO = World.cinzaClaro:Lerp(World.pedra, 0.4)
	local antes: Kit.Obra? = nil
	local falta = 4
	for i = 2, #T.TRILHO - 1 do
		local a, b = T.TRILHO[i], T.TRILHO[i + 1]
		local d = Vector3.new(b[1] - a[1], 0, b[2] - a[2])
		local u = d.Unit
		while falta < d.Magnitude do
			local x = a[1] + u.X * falta + u.Z * 9.4
			local z = a[2] + u.Z * falta - u.X * 9.4
			falta += 9
			if x < -132 or x > 106 then
				continue
			end
			if math.abs(x - 17) < 6 then
				if antes then -- o mourão do buraco está caído
					local c = pousa(g, x - 1.5, z - 2.5, 60)
					c:caixa("Mourao", -0.28, 0.28, 0, 0.5, -3, 3, CONCRETO, Enum.Material.Concrete)
				end
				antes = nil
				continue
			end
			local torto = if s:NextNumber() < 0.2 then 0.32 else 0.07
			local m = g:em(
				CFrame.new(x, T.solo(x, z), z)
					* CFrame.Angles(s:NextNumber(-torto, torto), math.atan2(-u.Z, u.X), s:NextNumber(-torto, torto))
			)
			m:caixa("Mourao", -0.28, 0.28, -1.5, 4.8, -0.28, 0.28, CONCRETO, Enum.Material.Concrete)
			if antes then
				for _, y in { 1.5, 2.9, 4.3 } do
					local k = s:NextNumber()
					local pa = antes.cf:PointToWorldSpace(Vector3.new(0, y, 0))
					local pb = m.cf:PointToWorldSpace(Vector3.new(0, y, 0))
					if k < 0.16 then
						continue -- este arame sumiu
					elseif k < 0.3 then -- arrebentado: pende até o chão
						pb = pa:Lerp(pb, 0.4) - Vector3.new(0, y * 0.95, 0)
						Pecas.viga(g.pai, "Arame", pa, pb, 0.09, 0.09, World.marrom, Style.Material.built, false)
					else
						local meio = pa:Lerp(pb, 0.5) - Vector3.new(0, s:NextNumber(0.1, 0.5), 0)
						for _, par in { { pa, meio }, { meio, pb } } do
							Pecas.viga(
								g.pai,
								"Arame",
								par[1],
								par[2],
								0.09,
								0.09,
								World.cinzaClaro,
								Style.Material.built,
								false
							)
						end
					end
				end
			end
			antes = m
		end
		falta -= d.Magnitude
	end
end

-- Balanço de pneu num galho grosso.
local function balanco(o: Kit.Obra)
	local x, z = Mata.BALANCO[1], Mata.BALANCO[2]
	local s = Random.new(12)
	local g = o:grupo("BalancoDePneu")
	M.arvore(g:em(CFrame.new(x + 1, T.solo(x + 1, z + 3), z + 3)), 19, 14, s)
	local y = T.solo(x - 5, z)
	local alto = T.solo(x + 1, z + 3) + 10.6
	g:barra(
		"Galho",
		Vector3.new(x + 1.6, alto - 1, z + 3),
		Vector3.new(x - 7.6, alto + 0.6, z - 0.6),
		0.8,
		0.8,
		M.CASCA
	)
	local corda = World.betula:Lerp(World.abeto, 0.4)
	g:barra("Corda", Vector3.new(x - 5.4, alto + 0.3, z), Vector3.new(x - 5.2, y + 3.3, z), 0.16, 0.16, corda)
	local pneu = g:em(CFrame.new(x - 5.2, y + 1.3, z) * CFrame.Angles(0, 0.7, 0.06))
	L.pneu(pneu, true)
end

local function lixo(o: Kit.Obra)
	local s = Random.new(404)
	local g = o:grupo("Lixo")
	-- o canto do sofá
	local cx, cz = Mata.CANTO[1], Mata.CANTO[2]
	local velho = pousa(g, cx + 1, cz + 5.4, 6):em(CFrame.new(0, -0.35, 0) * CFrame.Angles(0, 0, 0.05))
	Moveis.sofa(velho, 6.6, World.tijolo:Lerp(World.marrom, 0.35))
	L.tambor(pousa(g, cx - 1, cz - 1), true)
	L.pneu(pousa(g, cx - 5.4, cz + 1))
	L.pneu(pousa(g, cx + 5.4, cz - 0.6))
	L.palete(pousa(g, cx - 5.6, cz + 5, 40))
	L.papelao(pousa(g, cx + 6.6, cz + 4.4, 25), s)
	for _ = 1, 9 do
		L.miudo(pousa(g, cx + s:NextNumber(-6, 6), cz + s:NextNumber(-3, 3.4)), s)
	end
	-- entulho e coisas velhas largadas perto da esquina
	local ex, ez = Mata.ENTULHO[1], Mata.ENTULHO[2]
	L.entulho(pousa(g, ex, ez, 15), 4, s)
	L.colchao(pousa(g, ex + 6.4, ez + 1, 165))
	L.televisao(pousa(g, ex - 5.6, ez - 1.4, 20))
	L.papelao(pousa(g, ex + 3.4, ez - 4.6, 50), s)
	for _, p in { { -4.6, 3.4 }, { -6.4, 2.2 }, { 5.4, -3.6 } } do
		L.saco(pousa(g, ex + p[1], ez + p[2], s:NextNumber(0, 360)), s)
	end
	L.carrinho(pousa(g, Mata.CARRINHO[1], Mata.CARRINHO[2], 200))
	L.tambor(pousa(g, -33, 37, 70), false)
	L.saco(pousa(g, 44, -16.4, 30), s)
	L.saco(pousa(g, 46.4, -15.4, 80), s)
	-- miudezas: quase tudo perto da calçada e ao longo das trilhas
	for _ = 1, 26 do
		L.miudo(pousa(g, s:NextNumber(-132, 108), -21 + 7 * s:NextNumber() ^ 2 + 0.8), s)
	end
	for _, trilha in T.TRILHAS do
		for i = 1, #trilha - 1 do
			local a, b, t = trilha[i], trilha[i + 1], s:NextNumber()
			local x, z = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
			L.miudo(pousa(g, x + s:NextNumber(-3, 3), z + s:NextNumber(-2, 2)), s)
		end
	end
end

-- O mato avança na calçada: terra que a chuva trouxe e capim na emenda.
local function calcada(o: Kit.Obra)
	local s = Random.new(8)
	local g = o:grupo("BeiraDaCalcada")
	local TERRA = World.marrom:Lerp(World.cinzaClaro, 0.62)
	for _, x in { -118, -88, -34, -6, 33, 57, 104 } do
		for k = 1, 5 do -- manchas redondas que se juntam, sem passar da beira da calçada
			local r = s:NextNumber(0.5, 1.5)
			local mancha = g:coluna(
				"Terra",
				x + k * 1.3 - 4 + s:NextNumber(-0.4, 0.4),
				-21.05 - r,
				-0.3,
				0.008 + 0.004 * k,
				r * 2,
				TERRA,
				false
			)
			mancha.Material = Enum.Material.Concrete
		end
	end
	for _ = 1, 26 do
		local x = s:NextNumber(-130, 116)
		if math.abs(x - T.VALETA[1]) > 5 then
			M.capim(g:em(CFrame.new(x, -0.3, -21 + s:NextNumber(-0.2, 0.6))), s:NextNumber(0.9, 1.9), s)
		end
	end
end

function Mata.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	vegetacao(o)
	poca(o)
	cerca(o)
	balanco(o)
	lixo(o)
	calcada(o)
end

return Mata
