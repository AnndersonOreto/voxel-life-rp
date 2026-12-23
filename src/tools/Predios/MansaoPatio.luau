--!strict
-- O lado de fora das Mansões (VOX-30): muro da frente com portões, escada de pedra quando a
-- rua fica mais alta ou mais baixa que a casa, entrada de carros, cercas-vivas, guarda-corpo
-- na beira do penhasco, piscina, deck e jardim.
--
-- O lote tem 84 x 80 (x de -42 a 42, z de -40 a 40). A calçada da rua acaba em z = -44; a
-- altura dela em cada x vem de `rua` (0 = piso da casa) e, nas curvas, a beira vem de `beira`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.PracaPecas)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Mata = require(script.Parent.MataPecas)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Q = require(script.Parent.MansaoPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local TABUA = Enum.Material.WoodPlanks
local GRAMA = Enum.Material.Grass
local em = P.em

local Patio = {}

Patio.X, Patio.Z = 42, 40
Patio.LARGURA = 8 -- da calçada
Patio.FUNDURA = -5

-- { x0, x1, z0, z1 }
export type Area = { number }

-- O que cada planta de casa diz sobre o lote (sempre com a garagem do lado de -x).
export type Planta = {
	porta: { number }, -- porta da frente: x do meio e z da parede
	portao: number, -- x do portão de pedestres
	carros: number?, -- x do meio do portão de carros
	boca: { number }?, -- em vez dele, a boca da garagem no morro: { x, altura do piso, z }
	patioDeCarros: Area?,
	duros: { Area }, -- casa, deck e caminhos: sem grama
	caminhos: { Area },
	deck: Area,
	piscina: Area,
	arvores: { { number } }, -- { x, z, altura, copa }
	moitas: { { number } }, -- { x, z }
	luzes: { { number } }, -- { x, z }
	arandelas: { { number } }, -- { x, y, z }
}

export type Lote = {
	numero: number,
	cores: Q.Cores,
	rua: (number) -> number,
	beira: (number) -> number, -- z da beira de dentro da calçada
	esquerda: string, -- "cerca" ou "guarda"
	direita: string,
	fundos: string,
}

local function dentroDe(a: Area, x: number, z: number, folga: number): boolean
	return x > a[1] - folga and x < a[2] + folga and z > a[3] - folga and z < a[4] + folga
end

-- O chão do lote (Predios.gerar): plano, com grama no jardim e concreto debaixo do que é
-- construído. Na beira da frente, desce com a rua quando ela fica mais baixa.
function Patio.terreno(planta: Planta, lote: Lote): (number, number) -> (number?, Enum.Material)
	return function(x: number, z: number): (number?, Enum.Material)
		if math.abs(x) > Patio.X or z > Patio.Z or z < lote.beira(x) - 1 then
			return nil, GRAMA
		end
		local rua = lote.rua(x)
		if z < -40.7 or (z < (if planta.boca then -37.5 else -39) and rua < -1) then
			-- a faixa entre a calçada e o muro
			local passagem = math.abs(x - planta.portao) < 5
			for _, meio in { planta.carros or 1000, if planta.boca then planta.boca[1] else 1000 } do
				passagem = passagem or math.abs(x - meio) < 10
			end
			return rua - (if passagem then 1.8 else 0.6), if passagem then Enum.Material.Concrete else GRAMA
		end
		for _, a in planta.duros do
			if dentroDe(a, x, z, 3) then
				return -1.5, Enum.Material.Concrete
			end
		end
		return -0.35, GRAMA
	end
end

---------------------------------------------------------------------------------------------
-- Frente

-- Muro da frente: base de pedra que acompanha a rua, ripas de metal e cerca-viva por dentro.
-- `vaos`: os portões (intervalos em x).
local function muro(o: Kit.Obra, lote: Lote, vaos: { Area }, semPilar: boolean)
	local g = o:grupo("Muro")
	local cortes = { -Patio.X, Patio.X }
	for x = -36, 36, 6 do
		table.insert(cortes, x)
	end
	for _, v in vaos do
		table.insert(cortes, v[1])
		table.insert(cortes, v[2])
	end
	table.sort(cortes)
	for i = 1, #cortes - 1 do
		local a, b = cortes[i], cortes[i + 1]
		local meio = (a + b) / 2
		local aberto = false
		for _, v in vaos do
			aberto = aberto or (meio > v[1] and meio < v[2])
		end
		if aberto or b - a < 0.05 then
			continue
		end
		local rua = math.max(lote.rua(a), lote.rua(b))
		local baixo = math.min(lote.rua(a), lote.rua(b), 0) - 4
		local alto = math.max(rua, 0) + 1.3
		g:caixa("Muro", a, b, baixo, alto, -40.7, -39.3, lote.cores.base)
		g:enfeite("Tampo", a, b, alto, alto + 0.25, -40.9, -39.1, World.quartzo)
		if rua < -2 then
			-- a rua passa embaixo: vidro, para não tapar a vista
			g:guarda("x", -40, a, b, alto + 0.25, M.METAL)
		else
			for k = 0, 3 do
				local y = alto + 0.55 + k * 0.85
				g:enfeite("Ripa", a, b, y, y + 0.45, -40.12, -39.88, M.METAL)
			end
			g:caixa("Pilarete", a, a + 0.35, alto, alto + 3.7, -40.2, -39.8, M.METAL)
			g:caixa("CercaViva", a, b, -0.6, alto + 3.2, -39.2, -37.4, World.folha, GRAMA)
		end
	end
	for i, v in vaos do
		if semPilar and i == #vaos then
			continue
		end
		for _, x in { v[1] - 0.8, v[2] + 0.8 } do
			local rua = lote.rua(x)
			local topo = math.max(rua, 0) + 6
			g:caixa("Pilar", x - 0.8, x + 0.8, math.min(rua, 0) - 4, topo, -40.9, -39.1, lote.cores.base)
			g:enfeite("Tampo", x - 1, x + 1, topo, topo + 0.35, -41.1, -38.9, World.quartzo)
			local n = g:grupo("Luz")
			local l = n:enfeite("Lampada", x - 0.35, x + 0.35, topo - 1.9, topo - 0.7, -41.05, -40.9, World.betula)
			PatioPecas.luz(l, 12, 0.3)
			PatioPecas.noite(n)
		end
	end
end

-- Portão de pedestres e a escada de pedra entre a calçada e o jardim.
local function pedestres(o: Kit.Obra, planta: Planta, lote: Lote)
	local g = o:grupo("Portao")
	local x = planta.portao
	local x0, x1 = x - 3, x + 3
	local h = lote.rua(x)
	local n = math.ceil(math.abs(h))
	local cor = World.cinzaClaro:Lerp(World.quartzo, 0.35)
	local beira = lote.beira(x) - 0.4
	local fim = beira
	if h > 0.6 then
		-- desce: patamar na altura da rua e degraus para dentro
		g:caixa("Patamar", x0, x1, -3, h, beira, -39, cor)
		g:lance(x0, x1, -39, -39 + n * 1.3, h, 0, -3, cor)
		fim = -39 + n * 1.3
		for _, s in { x0 - 0.4, x1 + 0.4 } do
			for i = 1, n do
				local z = -39 + (i - 1) * 1.3
				g:caixa("Lateral", s - 0.4, s + 0.4, -3, h - (i - 1) * h / n + 0.8, z, z + 1.3, lote.cores.base)
			end
		end
	elseif h < -0.6 then
		-- sobe
		fim = beira + n * 1.3
		g:lance(x0, x1, beira, fim, h, 0, h - 3, cor)
		for _, s in { x0 - 0.4, x1 + 0.4 } do
			for i = 1, n do
				local z = beira + (i - 1) * 1.3
				-- passando do muro, a lateral também segura a terra do jardim
				local topo = if n >= 5 and z > -40.5 then 0.5 else h - i * h / n + 0.9
				g:caixa("Lateral", s - 0.4, s + 0.4, h - 3, topo, z, z + 1.3, lote.cores.base)
			end
			if n >= 5 then
				g:guarda("z", s, -39, fim, 0.5, M.METAL)
				g:barra("Corrimao", Vector3.new(s, h + 3.6, beira + 0.3), Vector3.new(s, 3.6, fim), 0.3, 0.3, M.METAL)
			end
		end
	end
	if fim < -36 then
		g:caixa("Soleira", x0, x1, -3, 0.05, fim, -36, cor)
	end
	-- o portão, aberto, e o número da casa
	-- (escada comprida: o portão fica no alto dela)
	local y, z = math.max(h, 0.05), -39.6
	if h < -0.6 then
		y, z = 0.05, math.max(fim + 0.3, -39.6)
	end
	g:porta(x0 + 0.1, z, y + 0.1, 5.7, 5, 1, 88, M.METAL, true)
	local topo = math.max(h, 0) + 3.6
	em(g, x1 + 0.8, topo, -40.95, 0):letreiro(tostring(lote.numero), 0, 0, 0, 1.4, 1.7, M.METAL, World.quartzo)
	-- caixa de correio
	g:caixa("Correio", x0 - 1.4, x0 - 0.2, topo - 0.9, topo + 0.2, -41.6, -40.9, M.METAL)
	g:enfeite("Fresta", x0 - 1.2, x0 - 0.4, topo - 0.2, topo - 0.08, -41.65, -41.6, World.quartzo)
end

-- Entrada de carros: guia rebaixada, rampa da calçada até o piso e o pátio da garagem.
local function carros(o: Kit.Obra, planta: Planta, lote: Lote)
	local boca, p = planta.boca, planta.patioDeCarros
	local x = planta.carros or (if boca then boca[1] else nil)
	if not x then
		return
	end
	local g = o:grupo("Entrada")
	local h, beira = lote.rua(x), lote.beira(x)
	local incl = math.atan((lote.rua(x + 7) - lote.rua(x - 7)) / 14)
	local vira = math.atan((lote.beira(x + 7) - lote.beira(x - 7)) / 14)
	Pecas.cunha(
		g.pai,
		"GuiaRebaixada",
		Vector3.new(16, 0.7, 2.4),
		g.cf
			* CFrame.new(x, h - 0.33, beira - Patio.LARGURA)
			* CFrame.Angles(0, -vira, 0)
			* CFrame.new(0, 0, -1.2)
			* CFrame.Angles(0, 0, incl),
		World.cinzaClaro,
		Mat.sidewalk,
		true
	)
	-- a rampa torce: acompanha a ladeira da rua numa ponta e chega nivelada na outra
	local y1, z1 = 0.03, if p then p[3] + 0.1 else -32
	if boca then
		y1, z1 = boca[2] + 0.02, boca[3]
	end
	local function ponto(lado: number, t: number): Vector3
		local px = x + lado * 8
		local z0 = lote.beira(px) - 0.4
		return g.cf * Vector3.new(px, (lote.rua(px) - 0.02) * (1 - t) + y1 * t, z0 * (1 - t) + z1 * t)
	end
	for i = 0, 3 do
		local a, b, c, d = ponto(-1, i / 4), ponto(1, i / 4), ponto(-1, (i + 1) / 4), ponto(1, (i + 1) / 4)
		Pecas.triangulo(g.pai, "Rampa", a, b, c, 1.4, World.pedra, Mat.sidewalk)
		Pecas.triangulo(g.pai, "Rampa", b, c, d, 1.4, World.pedra, Mat.sidewalk)
	end
	if not p then
		return
	end
	g:caixa("PatioDeCarros", p[1], p[2], -1.4, 0.03, p[3], p[4], World.pedra, Mat.sidewalk)
	-- juntas do piso
	for z = p[3] + 5, p[4] - 2, 5 do
		g:enfeite("Junta", p[1], p[2], 0.03, 0.05, z - 0.1, z + 0.1, World.cinzaClaro)
	end
	-- portão de correr, aberto atrás do muro
	local y = math.max(h, 0)
	for k = 0, 4 do
		g:enfeite("PortaoDeCorrer", x + 8.4, x + 23, y + 0.5 + k, y + 1 + k, -38.95, -38.7, M.METAL)
	end
end

---------------------------------------------------------------------------------------------
-- Lados, piscina e jardim

local function lados(o: Kit.Obra, lote: Lote)
	local g = o:grupo("Cercas")
	local function lado(eixo: string, pos: number, a0: number, a1: number, tipo: string)
		local f = g:naParede(eixo, pos, (a0 + a1) / 2)
		local m = (a1 - a0) / 2
		if tipo == "guarda" then
			f:caixa("Muro", -m, m, -12, 0.4, -0.7, 0.7, lote.cores.base)
			f:guarda("x", 0, -m, m, 0.4, M.METAL)
		else
			f:caixa("Muro", -m, m, -4, 0.5, -0.7, 0.7, lote.cores.base)
			f:caixa("CercaViva", -m, m, 0.5, 5.4, -0.8, 0.8, World.folha, GRAMA)
		end
	end
	lado("z", -41.3, -39.3, 38.6, lote.esquerda)
	lado("z", 41.3, -39.3, 38.6, lote.direita)
	lado("x", 39.3, -42, 42, lote.fundos)
	if lote.fundos == "guarda" then
		local pedra = World.cinzaClaro:Lerp(World.quartzo, 0.35)
		g:caixa("Passeio", -40.6, 40.6, -1.4, 0.04, 35.4, 38.6, pedra, Mat.plaza)
	end
end

-- Onde cavar e onde pôr água (Predios.gerar). Entre a piscina e o barranco ficam uns 8 studs
-- de terra: com menos do que isso o Roblox desenha a água do lado de fora do morro.
function Patio.buraco(p: Area): Area
	return { p[1] - 3, p[2] + 3, Patio.FUNDURA - 3, -0.6, p[3] - 2, p[4] + 2 }
end
function Patio.agua(p: Area): Area
	return { p[1] - 0.8, p[2] + 0.8, Patio.FUNDURA - 1, -1.2, p[3], p[4] }
end

local function piscina(o: Kit.Obra, planta: Planta, lote: Lote)
	local g = o:grupo("Piscina")
	local x0, x1, z0, z1 = table.unpack(planta.piscina)
	local d = planta.deck
	local azulejo = World.azulClaro:Lerp(World.quartzo, 0.45)
	g:laje("Deck", d[1], d[2], d[3], d[4], -1, 0.06, lote.cores.madeira, { { x0, x1, z0, z1 } }, TABUA)
	local fundo = Patio.FUNDURA
	g:caixa("FundoDaPiscina", x0 - 1, x1 + 1, fundo - 1, fundo, z0 - 1, z1 + 1, azulejo)
	for _, z in { z0 - 1, z1 } do
		g:caixa("Casco", x0 - 1, x1 + 1, fundo, -1, z, z + 1, azulejo)
		g:enfeite("Borda", x0 - 1, x1 + 1, 0.06, 0.24, z, z + 1, World.quartzo)
	end
	for _, x in { x0 - 1, x1 } do
		g:caixa("Casco", x, x + 1, fundo, -1, z0, z1, azulejo)
		g:enfeite("Borda", x, x + 1, 0.06, 0.24, z0, z1, World.quartzo)
	end
	for _, z in { { z0, z0 + 0.1 }, { z1 - 0.1, z1 } } do
		g:enfeite("Azulejo", x0, x1, -1.4, 0.22, z[1], z[2], azulejo)
	end
	for _, x in { { x0, x0 + 0.1 }, { x1 - 0.1, x1 } } do
		g:enfeite("Azulejo", x[1], x[2], -1.4, 0.22, z0 + 0.1, z1 - 0.1, azulejo)
	end
	for i = 0, 3 do
		g:caixa("Degrau", x0 + i * 1.5, x0 + 1.5 + i * 1.5, fundo, -1.1 - i, z0, z1, azulejo)
	end
	local n = g:grupo("LuzDaPiscina")
	for i = 1, 3 do
		local x = x0 + (x1 - x0) * i / 4
		local l = n:enfeite("Lampada", x - 0.6, x + 0.6, -3, -2.2, z1 - 0.13, z1 - 0.02, World.quartzo)
		PatioPecas.luz(l, 16, 0.7)
	end
	PatioPecas.noite(n)
end

local function jardim(o: Kit.Obra, planta: Planta, lote: Lote)
	local g = o:grupo("Jardim")
	local s = Random.new(lote.numero * 97)
	local pedra = World.cinzaClaro:Lerp(World.quartzo, 0.35)
	for _, c in planta.caminhos do
		g:caixa("Caminho", c[1], c[2], -1.4, 0.05, c[3], c[4], pedra, Mat.plaza)
	end
	for i, a in planta.arvores do
		C.frondosa(
			em(g, a[1], -0.4, a[2], i * 67 + lote.numero * 31),
			a[3] + s:NextNumber(-1, 1.5),
			a[4],
			M.VERDES[(i + lote.numero) % 3 + 1]
		)
	end
	for i, p in planta.moitas do
		local onde = em(g, p[1], -0.35, p[2], i * 40)
		if (i + lote.numero) % 3 == 0 then
			C.hortensia(onde, i * 5 + lote.numero * 3)
		else
			Mata.arbusto(onde, s:NextNumber(1.6, 2.4), s)
		end
	end
	for _, l in planta.luzes do
		local n = g:grupo("Balizador")
		n:enfeite("Haste", l[1] - 0.2, l[1] + 0.2, -0.5, 2, l[2] - 0.2, l[2] + 0.2, M.METAL)
		local lamp = n:enfeite("Lampada", l[1] - 0.3, l[1] + 0.3, 2, 2.5, l[2] - 0.3, l[2] + 0.3, World.betula)
		PatioPecas.luz(lamp, 12, 0.3)
		PatioPecas.noite(n)
	end
	for _, a in planta.arandelas do
		Q.arandela(em(g, a[1], a[2], a[3]))
	end
end

-- O morro que sobra por cima da calçada e da rua, em fatias que seguem a ladeira.
function Patio.limpar(lote: Lote, ate: number): { Area }
	local caixas = {}
	for x = -Patio.X, Patio.X - 6, 6 do
		local y = math.min(lote.rua(x), lote.rua(x + 6))
		table.insert(caixas, { x, x + 6, y - 3.5, y + 14, ate, lote.beira(x + 3) + 0.5 })
	end
	return caixas
end

function Patio.construir(o: Kit.Obra, planta: Planta, lote: Lote)
	local vaos = { { planta.portao - 3, planta.portao + 3 } }
	if planta.carros then
		table.insert(vaos, { planta.carros - 8, planta.carros + 8 })
	end
	if planta.boca then
		table.insert(vaos, { planta.boca[1] - 8.6, planta.boca[1] + 8.6 })
	end
	muro(o, lote, vaos, planta.boca ~= nil)
	pedestres(o, planta, lote)
	carros(o, planta, lote)
	lados(o, lote)
	piscina(o, planta, lote)
	jardim(o, planta, lote)
end

return Patio
