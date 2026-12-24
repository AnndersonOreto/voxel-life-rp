--!strict
-- Peças do lado de fora das casas da Rua das Mansões (VOX-30): pavimentos, muros, árvores,
-- arbustos, piscinas de várias formas e o que cada quintal tem de seu (gazebo, lareira,
-- churrasqueira, quadra, fonte...). Origem no chão, no meio da peça, com a frente em -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.PracaPecas)
local E = require(script.Parent.EstudiosPecas)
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
local GRAMA = Enum.Material.Grass
local LENHO = Enum.Material.Wood
local TABUA = Enum.Material.WoodPlanks
local em = P.em

local J = {}

---------------------------------------------------------------------------------------------
-- Pavimentos: cor e material do que se pisa

local CLARO = World.cinzaClaro:Lerp(World.quartzo, 0.45)

J.PISOS = {
	concreto = { CLARO, Enum.Material.Concrete },
	escuro = { World.pedra:Lerp(World.cinza, 0.45), Enum.Material.Concrete },
	paralelepipedo = { World.pedra:Lerp(World.cinzaClaro, 0.4), Enum.Material.Cobblestone },
	tijolo = { World.tijolo, Enum.Material.Brick },
	ardosia = { World.cinza:Lerp(World.pedra, 0.45), Enum.Material.Slate },
	seixo = { World.arenito:Lerp(World.cinzaClaro, 0.45), Enum.Material.Pebble },
	travertino = { World.arenito:Lerp(World.quartzo, 0.6), Enum.Material.Limestone },
	marmore = { World.quartzo, Enum.Material.Marble },
	madeira = { World.carvalho:Lerp(World.abeto, 0.4), TABUA },
	madeiraEscura = { World.abeto:Lerp(World.marrom, 0.5), TABUA },
	madeiraClara = { World.betula:Lerp(World.quartzo, 0.2), TABUA },
	terracota = { World.terracota:Lerp(World.arenito, 0.2), Enum.Material.Pavement },
	placas = { CLARO, Enum.Material.Concrete },
	lajes = { World.cinzaClaro:Lerp(World.arenito, 0.3), Enum.Material.Slate },
} :: { [string]: { any } }

J.TOPO = 0.05

-- Um retângulo de pavimento. "placas" e "lajes" deixam grama nas juntas.
function J.pavimento(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number, estilo: string)
	local p = J.PISOS[estilo]
	assert(p, "pavimento desconhecido: " .. estilo)
	if estilo ~= "placas" and estilo ~= "lajes" then
		o:caixa("Pavimento", x0, x1, -1.5, J.TOPO, z0, z1, p[1], p[2])
		return
	end
	o:caixa("Junta", x0, x1, -1.5, -0.12, z0, z1, World.folha:Lerp(World.lima, 0.4), GRAMA)
	local lx, lz = 5, 4
	if estilo == "lajes" then
		lx, lz = 3.2, 2.6
	end
	local nx = math.max(1, math.floor((x1 - x0) / lx + 0.5))
	local nz = math.max(1, math.floor((z1 - z0) / lz + 0.5))
	local a, b = (x1 - x0) / nx, (z1 - z0) / nz
	for i = 1, nx do
		for k = 1, nz do
			local x, z = x0 + (i - 0.5) * a, z0 + (k - 0.5) * b
			o:caixa(
				"Placa",
				x - a / 2 + 0.25,
				x + a / 2 - 0.25,
				-0.5,
				J.TOPO,
				z - b / 2 + 0.25,
				z + b / 2 - 0.25,
				p[1],
				p[2]
			)
		end
	end
end

-- Pavimento ao longo de pontos { x, z }, em curva.
function J.faixa(o: Kit.Obra, pontos: { { number } }, largura: number, estilo: string)
	local p = J.PISOS[estilo]
	for i = 1, #pontos - 1 do
		local a, b = pontos[i], pontos[i + 1]
		local va, vb = Vector3.new(a[1], 0, a[2]), Vector3.new(b[1], 0, b[2])
		local cf = CFrame.lookAt((va + vb) / 2, vb)
		o:em(cf):caixa(
			"Pavimento",
			-largura / 2,
			largura / 2,
			-1.5,
			J.TOPO - (i % 2) * 0.012,
			-(vb - va).Magnitude / 2 - largura * 0.09,
			(vb - va).Magnitude / 2 + largura * 0.09,
			p[1],
			p[2]
		)
	end
end

---------------------------------------------------------------------------------------------
-- Muros: um trecho de `comprimento`, com o meio na origem. `solo`: o chão mais alto dos dois
-- lados; `base`: até onde o muro desce.

J.ALTURAS = {
	reboco = 5.4,
	hera = 5.8,
	pedra = 4.8,
	tijolo = 5.2,
	sebe = 6,
	grade = 5.6,
	ripado = 5.6,
	vidro = 3.8,
	concreto = 5,
}

function J.muro(o: Kit.Obra, comprimento: number, base: number, solo: number, estilo: string, cor: Color3, n: number)
	local m = comprimento / 2 + 0.05
	local topo = solo + J.ALTURAS[estilo]
	local e = 0.6
	if estilo == "reboco" or estilo == "hera" then
		o:caixa("Muro", -m, m, base, topo, -e, e, cor)
		o:enfeite("Tampo", -m, m, topo, topo + 0.3, -e - 0.2, e + 0.2, World.quartzo)
		if estilo == "hera" then
			for i = 0, math.max(1, math.floor(comprimento / 3.2)) - 1 do
				local t = (i * 7 + n * 5) % 9
				local x = -m + 1.6 + i * 3.2
				for _, s in { -1, 1 } do
					local desce = 2.4 + (t + s) % 5 * 0.7
					o:enfeite(
						"Hera",
						x - 1.5,
						x + 1.2 + t % 3 * 0.3,
						topo - desce,
						topo + 0.35 + t % 2 * 0.25,
						math.min(s * e, s * (e + 0.35)),
						math.max(s * e, s * (e + 0.35)),
						M.VERDES[(t + i) % 3 + 1],
						GRAMA
					)
				end
			end
		end
	elseif estilo == "pedra" then
		o:caixa("Muro", -m, m, base, topo, -e - 0.1, e + 0.1, World.pedra:Lerp(World.arenito, 0.25), Enum.Material.Rock)
		o:enfeite("Tampo", -m, m, topo, topo + 0.35, -e - 0.3, e + 0.3, World.cinzaClaro)
	elseif estilo == "tijolo" then
		o:caixa("Muro", -m, m, base, topo, -e + 0.1, e - 0.1, World.tijolo)
		o:caixa("Pilastra", -m, -m + 1.5, base, topo + 0.5, -e - 0.15, e + 0.15, World.tijolo:Lerp(World.preto, 0.12))
		o:enfeite("Tampo", -m, m, topo, topo + 0.3, -e - 0.1, e + 0.1, World.quartzo)
	elseif estilo == "concreto" then
		o:caixa("Muro", -m, m, base, topo, -e, e, World.cinzaClaro:Lerp(World.quartzo, 0.2), Enum.Material.Concrete)
		for _, y in { solo + 1.6, solo + 3.3 } do
			o:enfeite("Friso", -m, m, y, y + 0.14, -e - 0.03, e + 0.03, World.cinza)
		end
	elseif estilo == "sebe" then
		o:caixa("Mureta", -m, m, base, solo + 0.8, -e, e, cor)
		o:caixa("CercaViva", -m, m, solo + 0.8, topo, -0.95, 0.95, World.folha, GRAMA)
	elseif estilo == "grade" then
		o:caixa("Mureta", -m, m, base, solo + 1.5, -e, e, cor)
		o:enfeite("Tampo", -m, m, solo + 1.5, solo + 1.75, -e - 0.15, e + 0.15, World.quartzo)
		for _, y in { solo + 2.1, topo - 0.5 } do
			o:enfeite("Grade", -m, m, y, y + 0.2, -0.1, 0.1, M.METAL)
		end
		local k = math.max(2, math.floor(comprimento / 1.3))
		for i = 0, k do
			local x = -m + 0.1 + (comprimento - 0.1) * i / k
			o:enfeite("Barra", x - 0.09, x + 0.09, solo + 1.7, topo, -0.09, 0.09, M.METAL)
		end
		local c = o:caixa("Barreira", -m, m, solo + 1.5, topo, -0.1, 0.1, World.branco)
		c.Transparency = 1
		c.CastShadow = false
	elseif estilo == "ripado" then
		o:caixa("Mureta", -m, m, base, solo + 0.6, -e, e, World.cinzaClaro)
		o:caixa("Pilarete", -m, -m + 0.5, solo, topo, -0.3, 0.3, M.METAL)
		for y = solo + 0.8, topo - 0.6, 0.8 do
			o:caixa("Ripa", -m, m, y, y + 0.62, -0.15, 0.15, cor, LENHO)
		end
	else
		o:caixa("Muro", -m, m, base, solo + 0.5, -e, e, cor)
		o:guarda("x", 0, -m, m, solo + 0.5, M.METAL)
	end
end

---------------------------------------------------------------------------------------------
-- Árvores e plantas

J.ARVORES = {
	palmeira = function(o: Kit.Obra, s: Random)
		E.palmeira(o, s:NextNumber(17, 24))
	end,
	palmeirinha = function(o: Kit.Obra, s: Random)
		E.palmeira(o, s:NextNumber(9, 12))
	end,
	cipreste = function(o: Kit.Obra, s: Random)
		local h = s:NextNumber(12, 16)
		o:coluna("Tronco", 0, 0, -1.5, 2, 0.8, World.marrom)
		local cor = World.verde:Lerp(World.folha, 0.35)
		for i, p in { { 0, 2.7 }, { 0.3, 3.1 }, { 0.6, 2.4 }, { 0.82, 1.3 } } do
			local y = 1 + h * p[1]
			local r = p[2] / 2
			o:em(CFrame.Angles(0, i * 0.8, 0)):enfeite("Folhas", -r, r, y, y + h * 0.33, -r, r, cor, GRAMA)
		end
	end,
	frondosa = function(o: Kit.Obra, s: Random)
		C.frondosa(o, s:NextNumber(13, 17), s:NextNumber(9, 12), M.VERDES[s:NextInteger(1, 3)])
	end,
	cerejeira = function(o: Kit.Obra, s: Random)
		C.frondosa(o, s:NextNumber(10, 13), s:NextNumber(8, 10), World.rosa:Lerp(World.quartzo, 0.35))
	end,
	jacaranda = function(o: Kit.Obra, s: Random)
		C.frondosa(o, s:NextNumber(13, 16), s:NextNumber(9, 11), World.roxo:Lerp(World.quartzo, 0.45))
	end,
	oliveira = function(o: Kit.Obra, s: Random)
		C.frondosa(o, s:NextNumber(8, 10), s:NextNumber(6.5, 8), World.verde:Lerp(World.cinzaClaro, 0.45))
	end,
	bordo = function(o: Kit.Obra, s: Random)
		C.frondosa(o, s:NextNumber(9, 12), s:NextNumber(7.5, 9), World.vermelho:Lerp(World.laranja, 0.25))
	end,
	pinheiro = function(o: Kit.Obra, s: Random)
		C.pinheiro(o, s:NextNumber(17, 23), s:NextNumber(4.6, 5.6), s:NextInteger(1, 3))
	end,
	copada = function(o: Kit.Obra, s: Random)
		Mata.arvore(o, s:NextNumber(14, 18), s:NextNumber(9, 12), s)
	end,
} :: { [string]: (Kit.Obra, Random) -> () }

J.PLANTAS = {
	hortensia = function(o: Kit.Obra, s: Random)
		C.hortensia(o, s:NextInteger(1, 60))
	end,
	arbusto = function(o: Kit.Obra, s: Random)
		Mata.arbusto(o, s:NextNumber(1.6, 2.3), s)
	end,
	bola = function(o: Kit.Obra, s: Random)
		local r = s:NextNumber(1.1, 1.6)
		for i = 0, 1 do
			o:em(CFrame.new(0, r * 0.8, 0) * CFrame.Angles(0, i * math.pi / 4, 0))
				:enfeite("Buxo", -r, r, -r, r, -r, r, World.folha, GRAMA)
		end
		o:enfeite("Buxo", -r * 0.7, r * 0.7, r * 1.7, r * 2.1, -r * 0.7, r * 0.7, World.folha, GRAMA)
	end,
	cubo = function(o: Kit.Obra, _s: Random)
		o:enfeite("Buxo", -1.3, 1.3, -0.5, 2.4, -1.3, 1.3, World.folha:Lerp(World.verde, 0.3), GRAMA)
	end,
	agave = function(o: Kit.Obra, s: Random)
		local cor = World.ciano:Lerp(World.cinzaClaro, 0.6):Lerp(World.folha, 0.3)
		local r = s:NextNumber(1.5, 2.1)
		for i = 0, 7 do
			local a = i * math.pi / 4
			o:barra(
				"Agave",
				Vector3.new(0, -0.1, 0),
				Vector3.new(math.cos(a) * r, 1.1 + i % 2 * 0.7, math.sin(a) * r),
				0.5,
				0.2,
				cor
			)
		end
	end,
	lavanda = function(o: Kit.Obra, s: Random)
		o:enfeite("Lavanda", -1.4, 1.4, -0.5, 0.9, -1.1, 1.1, World.verde:Lerp(World.cinzaClaro, 0.4), GRAMA)
		for _ = 1, 7 do
			local x, z, h = s:NextNumber(-1.2, 1.2), s:NextNumber(-0.9, 0.9), s:NextNumber(1.6, 2.2)
			o:enfeite("Flor", x - 0.14, x + 0.14, 0.9, h, z - 0.14, z + 0.14, World.roxo:Lerp(World.quartzo, 0.3))
		end
	end,
	flores = function(o: Kit.Obra, s: Random)
		Mata.flores(o, s)
		Mata.flores(o, s)
	end,
	capim = function(o: Kit.Obra, s: Random)
		Mata.capim(o, s:NextNumber(2.4, 3.4), s)
	end,
	cacto = function(o: Kit.Obra, s: Random)
		local h = s:NextNumber(3.5, 6)
		local cor = World.verde:Lerp(World.folha, 0.3)
		o:enfeite("Cacto", -0.55, 0.55, -0.5, h, -0.55, 0.55, cor)
		o:enfeite("Cacto", 0.55, 1.7, h * 0.4, h * 0.4 + 0.7, -0.35, 0.35, cor)
		o:enfeite("Cacto", 1.1, 1.8, h * 0.4, h * 0.8, -0.35, 0.35, cor)
		o:enfeite("Cacto", -1.6, -0.55, h * 0.55, h * 0.55 + 0.6, -0.35, 0.35, cor)
		o:enfeite("Cacto", -1.6, -1, h * 0.55, h * 0.9, -0.35, 0.35, cor)
	end,
	rosa = function(o: Kit.Obra, s: Random)
		o:enfeite("Roseira", -1.2, 1.2, -0.5, 1.7, -1.2, 1.2, World.folha:Lerp(World.verde, 0.3), GRAMA)
		local cor = if s:NextInteger(1, 2) == 1 then World.vermelho else World.quartzo
		for _ = 1, 7 do
			local x, y, z = s:NextNumber(-1.1, 1.1), s:NextNumber(1, 1.9), s:NextNumber(-1.25, 1.25)
			o:enfeite("Rosa", x - 0.24, x + 0.24, y - 0.24, y + 0.24, z - 0.24, z + 0.24, cor)
		end
	end,
	pedra = function(o: Kit.Obra, s: Random)
		C.pedra(o, s:NextInteger(1, 40))
	end,
} :: { [string]: (Kit.Obra, Random) -> () }

---------------------------------------------------------------------------------------------
-- Piscinas

-- A forma de uma piscina: em cada x (crescente), a borda da frente e a de trás.
export type Forma = { { number } } -- { x, z0, z1 }

function J.forma(tipo: string, w: number, d: number): Forma
	local a, b = w / 2, d / 2
	local lista: Forma = {}
	if tipo == "redonda" or tipo == "feijao" then
		for i = 0, 10 do
			local t = math.pi * i / 10
			local x, z = -a * math.cos(t), b * math.sin(t)
			local entra = 0
			if tipo == "feijao" then
				-- a cintura da frente entra, como um grão de feijão
				entra = 0.95 * b * math.exp(-((x / a) * 2.4) ^ 2)
			end
			table.insert(lista, { x, -z + entra, z })
		end
	elseif tipo == "ele" then
		lista = { { -a, -b, b }, { a * 0.05, -b, b }, { a * 0.05, -b, -b * 0.05 }, { a, -b, -b * 0.05 } }
	elseif tipo == "grega" then
		local r = b * 0.62
		for i = 0, 5 do
			local t = math.pi / 2 * i / 5
			table.insert(lista, { -a + r - r * math.cos(t), -r * math.sin(t), r * math.sin(t) })
		end
		table.insert(lista, { -a + r, -b, b })
		table.insert(lista, { a - r, -b, b })
		for i = 5, 0, -1 do
			local t = math.pi / 2 * i / 5
			table.insert(lista, { a - r + r * math.cos(t), -r * math.sin(t), r * math.sin(t) })
		end
	elseif tipo == "oitavada" then
		local c = math.min(a, b) * 0.58
		lista = { { -a, -b + c, b - c }, { -a + c, -b, b }, { a - c, -b, b }, { a, -b + c, b - c } }
	elseif tipo == "cruz" then
		lista = {
			{ -a, -b * 0.5, b * 0.5 },
			{ -a * 0.55, -b * 0.5, b * 0.5 },
			{ -a * 0.55, -b, b },
			{ a * 0.55, -b, b },
			{ a * 0.55, -b * 0.5, b * 0.5 },
			{ a, -b * 0.5, b * 0.5 },
		}
	else
		lista = { { -a, -b, b }, { a, -b, b } }
	end
	return lista
end

J.FUNDURA = -5

-- Piscina com o meio na origem e o deque (dx0, dx1, dz0, dz1, contados dela) em volta. O
-- terreno por baixo sai em J.buraco e a água em J.agua.
function J.piscina(o: Kit.Obra, forma: Forma, deck: { number }, estilo: string, azulejo: Color3, borda: Color3)
	local g = o:grupo("Piscina")
	local piso = J.PISOS[estilo]
	local n = #forma
	local xa, xb = forma[1][1], forma[n][1]
	local function chapa(x0: number, x1: number, z0: number, z1: number)
		if x1 - x0 > 0.03 and z1 - z0 > 0.03 then
			g:caixa("Deck", x0, x1, -1, 0.06, z0, z1, piso[1], piso[2])
		end
	end
	chapa(deck[1], xa, deck[3], deck[4])
	chapa(xb, deck[2], deck[3], deck[4])
	local function canto(a: Vector3, b: Vector3, c: Vector3)
		Pecas.triangulo(g.pai, "Deck", g.cf * a, g.cf * b, g.cf * c, 1, piso[1], piso[2])
	end
	for i = 1, n - 1 do
		local p, q = forma[i], forma[i + 1]
		if q[1] - p[1] < 0.03 then
			continue
		end
		chapa(p[1], q[1], math.max(p[3], q[3]), deck[4])
		chapa(p[1], q[1], deck[3], math.min(p[2], q[2]))
		for _, k in { 2, 3 } do
			if math.abs(p[k] - q[k]) > 0.03 then
				local fora = if k == 3 then math.max(p[3], q[3]) else math.min(p[2], q[2])
				local x = if (p[k] < q[k]) == (k == 3) then p[1] else q[1]
				canto(Vector3.new(p[1], 0.06, p[k]), Vector3.new(q[1], 0.06, q[k]), Vector3.new(x, 0.06, fora))
			end
		end
	end
	-- fundo, casco e borda, aresta por aresta
	local z0, z1 = math.huge, -math.huge
	for _, p in forma do
		z0, z1 = math.min(z0, p[2]), math.max(z1, p[3])
	end
	g:caixa("FundoDaPiscina", xa - 1, xb + 1, J.FUNDURA - 1, J.FUNDURA, z0 - 1, z1 + 1, azulejo)
	local function aresta(ax: number, az: number, bx: number, bz: number)
		local a, b = Vector3.new(ax, 0, az), Vector3.new(bx, 0, bz)
		local l = (b - a).Magnitude
		if l < 0.05 then
			return
		end
		local f = g:em(CFrame.lookAt((a + b) / 2, b))
		f:caixa("Casco", -0.35, 0.35, J.FUNDURA, 0.05, -l / 2 - 0.25, l / 2 + 0.25, azulejo)
		f:enfeite("Borda", -0.65, 0.65, 0.05, 0.26, -l / 2 - 0.4, l / 2 + 0.4, borda)
	end
	aresta(xa, forma[1][2], xa, forma[1][3])
	aresta(xb, forma[n][2], xb, forma[n][3])
	for i = 1, n - 1 do
		local p, q = forma[i], forma[i + 1]
		aresta(p[1], p[2], q[1], q[2])
		aresta(p[1], p[3], q[1], q[3])
	end
	-- degraus dentro da água, no meio da borda da frente
	local frente = -math.huge
	for i = 1, n - 1 do
		if forma[i][1] <= 0 and forma[i + 1][1] >= 0 and forma[i + 1][1] > forma[i][1] then
			local t = -forma[i][1] / (forma[i + 1][1] - forma[i][1])
			frente = forma[i][2] + (forma[i + 1][2] - forma[i][2]) * t
		end
	end
	for i = 0, 2 do
		g:caixa("Degrau", -2, 2, J.FUNDURA, -1.3 - i * 1.1, frente + 0.3 + i * 1.2, frente + 1.5 + i * 1.2, azulejo)
	end
	local luz = g:grupo("LuzDaPiscina")
	for _, t in { 0.3, 0.7 } do
		local x = xa + (xb - xa) * t
		local l = luz:enfeite("Lampada", x - 0.6, x + 0.6, J.FUNDURA + 0.02, J.FUNDURA + 0.2, -0.6, 0.6, World.quartzo)
		PatioPecas.luz(l, 16, 0.7)
	end
	PatioPecas.noite(luz)
end

function J.limites(forma: Forma): (number, number, number, number)
	local z0, z1 = math.huge, -math.huge
	for _, p in forma do
		z0, z1 = math.min(z0, p[2]), math.max(z1, p[3])
	end
	return forma[1][1], forma[#forma][1], z0, z1
end

---------------------------------------------------------------------------------------------
-- Coisas de quintal. Cada uma: { meia largura, meio fundo, função }.

local TOALHAS = { World.azulClaro, World.laranja, World.ciano, World.amarelo, World.vermelho, World.lima }

local function luzinha(o: Kit.Obra, x: number, y: number, z: number, alcance: number, brilho: number)
	local g = o:grupo("Luz")
	local l = g:enfeite("Lampada", x - 0.3, x + 0.3, y, y + 0.5, z - 0.3, z + 0.3, World.betula)
	PatioPecas.luz(l, alcance, brilho)
	PatioPecas.noite(g)
end

local function sofa(o: Kit.Obra, largura: number, cor: Color3)
	local m = largura / 2
	o:caixa("Sofa", -m, m, 0.3, 1.5, -1.3, 1.4, World.quartzo:Lerp(World.cinzaClaro, 0.3))
	o:caixa("Sofa", -m, m, 1.5, 3.4, 0.7, 1.4, World.quartzo:Lerp(World.cinzaClaro, 0.3))
	local n = math.max(1, math.floor(largura / 2.6))
	for i = 1, n do
		local x = -m + (i - 0.5) * largura / n
		o:enfeite("Almofada", x - 0.9, x + 0.9, 1.6, 3, 0.35, 0.75, cor, Enum.Material.Fabric)
	end
end

J.ITENS = {
	espreguicadeiras = {
		6,
		4.5,
		function(o: Kit.Obra, n: number)
			local cor = TOALHAS[n % #TOALHAS + 1]
			for _, x in { -4, 0.2, 4.2 } do
				if x > -1 or n % 2 == 0 then
					M.espreguicadeira(em(o, x, 0, 0), cor)
				end
			end
			M.guardaSol(em(o, if n % 2 == 0 then 2.2 else -3.4, 0, 0.8), cor, World.quartzo)
		end,
	},
	gazebo = {
		7,
		7,
		function(o: Kit.Obra, n: number)
			local cor = if n % 2 == 0 then World.quartzo else World.abeto
			o:caixa("Piso", -6, 6, -1, 0.4, -6, 6, CLARO)
			for _, x in { -5.4, 5.4 } do
				for _, z in { -5.4, 5.4 } do
					o:caixa("Pilar", x - 0.4, x + 0.4, 0.4, 9, z - 0.4, z + 0.4, cor)
				end
				o:enfeite("Viga", x - 0.3, x + 0.3, 9, 9.7, -5.8, 5.8, cor)
				o:enfeite("Viga", -5.8, 5.8, 9, 9.7, x - 0.3, x + 0.3, cor)
			end
			Q.telhado(o, -6.8, 6.8, -6.8, 6.8, 9.6, 0.55, true, true)
			sofa(em(o, 0, 0.4, 3.6), 7.4, TOALHAS[n % #TOALHAS + 1])
			o:caixa("Mesinha", -1.8, 1.8, 0.4, 1.7, -1.2, 1, World.abeto, LENHO)
			luzinha(o, 0, 8.6, 0, 16, 0.4)
		end,
	},
	pergola = {
		8,
		6,
		function(o: Kit.Obra, n: number)
			local cor = if n % 2 == 0 then World.abeto else World.quartzo
			for _, x in { -7, 7 } do
				for _, z in { -5, 5 } do
					o:caixa("Pilar", x - 0.4, x + 0.4, -0.5, 9, z - 0.4, z + 0.4, cor)
				end
				o:enfeite("Viga", x - 0.3, x + 0.3, 9, 9.8, -6, 6, cor)
			end
			for i = 0, 10 do
				local z = -5.8 + i * 1.15
				o:enfeite("Ripa", -8, 8, 9.8, 10.3, z - 0.18, z + 0.18, cor)
			end
			o:caixa("Mesa", -4.4, 4.4, 2.6, 2.95, -1.5, 1.5, World.carvalho, LENHO)
			for _, x in { -3.6, 3.6 } do
				o:enfeite("Pe", x - 0.25, x + 0.25, 0, 2.6, -1.1, 1.1, M.METAL)
			end
			for _, s in { -1, 1 } do
				o:caixa("Banco", -4.2, 4.2, 1.3, 1.6, s * 2.9 - 0.7, s * 2.9 + 0.7, World.carvalho, LENHO)
				o:enfeite("Pe", -3.4, 3.4, 0, 1.3, s * 2.9 - 0.2, s * 2.9 + 0.2, M.METAL)
			end
			luzinha(o, 0, 8.8, 0, 16, 0.4)
		end,
	},
	lareira = {
		6,
		6,
		function(o: Kit.Obra, n: number)
			o:coluna("Piso", 0, 0, -1, 0.08, 12.5, J.PISOS.seixo[1])
			o:coluna("Lareira", 0, 0, 0, 1.6, 4, World.pedra)
			o:coluna("Brasa", 0, 0, 1.6, 1.7, 3, World.cinza, false)
			for i = 0, 3 do
				local a = i * math.pi / 2 + math.pi / 4
				M.poltrona(
					em(o, math.sin(a) * 4.6, 0, math.cos(a) * 4.6, math.deg(a)),
					TOALHAS[(n + i % 2) % #TOALHAS + 1]
				)
			end
			local g = o:grupo("Fogo")
			for i, p in { { 0, 0, 1.5 }, { 0.5, 0.3, 1 }, { -0.5, 0.2, 1.1 } } do
				local f = g:enfeite(
					"Lampada",
					p[1] - 0.25,
					p[1] + 0.25,
					1.7,
					1.7 + p[3],
					p[2] - 0.25,
					p[2] + 0.25,
					World.laranja
				)
				if i == 1 then
					PatioPecas.luz(f, 16, 0.7)
				end
			end
			PatioPecas.noite(g)
		end,
	},
	churrasco = {
		6,
		3.5,
		function(o: Kit.Obra, n: number)
			local cor = if n % 2 == 0 then World.tijolo else World.pedra
			o:caixa("Bancada", -5.4, 5.4, 0, 3.1, 0.4, 2.8, cor)
			o:caixa("Tampo", -5.6, 5.6, 3.1, 3.4, 0.2, 2.9, World.cinza, Enum.Material.Marble)
			o:caixa("Churrasqueira", -4.6, -1.2, 3.4, 5.2, 0.8, 2.8, cor)
			o:enfeite("Boca", -4.2, -1.6, 3.6, 4.8, 0.7, 0.85, World.preto)
			o:caixa("Coifa", -3.8, -2, 5.2, 9, 1.2, 2.8, cor)
			o:enfeite("Cuba", 1, 3, 3.4, 3.46, 1, 2.2, M.METAL)
			for _, x in { 0, 2.6, 5 } do
				o:coluna("Banqueta", x, -1.6, 0, 2.2, 0.25, M.METAL, false)
				o:coluna("Banqueta", x, -1.6, 2.2, 2.6, 1.6, World.quartzo, false)
			end
		end,
	},
	mesa = {
		4,
		4,
		function(o: Kit.Obra, n: number)
			M.mesaPosta(o, TOALHAS[n % #TOALHAS + 1])
			M.guardaSol(o, World.quartzo, TOALHAS[(n + 2) % #TOALHAS + 1])
		end,
	},
	tenis = {
		31,
		14,
		function(o: Kit.Obra, n: number)
			local dentro = if n % 2 == 0 then World.azul:Lerp(World.ciano, 0.25) else World.terracota
			o:caixa("Quadra", -31, 31, -0.9, 0.1, -14, 14, World.verde:Lerp(World.folha, 0.5))
			o:enfeite("Piso", -26, 26, 0.1, 0.13, -11, 11, dentro)
			for _, s in { -1, 1 } do
				o:enfeite("Linha", s * 25.8 - 0.2, s * 25.8 + 0.2, 0.13, 0.17, -11, 11, World.branco)
				o:enfeite("Linha", s * 14 - 0.15, s * 14 + 0.15, 0.13, 0.17, -8.4, 8.4, World.branco)
				for _, z in { 8.4, 10.8 } do
					o:enfeite("Linha", -26, 26, 0.13, 0.17, s * z - 0.15, s * z + 0.15, World.branco)
				end
				o:caixa("Poste", -0.2, 0.2, 0, 3.4, s * 12 - 0.2, s * 12 + 0.2, M.METAL)
			end
			o:enfeite("Linha", -14, 14, 0.13, 0.17, -0.15, 0.15, World.branco)
			local rede = o:caixa("Rede", -0.08, 0.08, 0.3, 3, -12, 12, World.preto)
			rede.Transparency = 0.45
			o:enfeite("Fita", -0.12, 0.12, 3, 3.3, -12, 12, World.branco)
		end,
	},
	basquete = {
		11,
		9,
		function(o: Kit.Obra, n: number)
			local cor = if n % 2 == 0 then World.terracota else World.ciano:Lerp(World.cinza, 0.4)
			o:caixa("Quadra", -11, 11, -0.9, 0.08, -9, 9, World.pedra, Enum.Material.Concrete)
			o:enfeite("Garrafao", -4, 4, 0.08, 0.12, -1, 9, cor)
			for _, x in { -4, 4 } do
				o:enfeite("Linha", x - 0.12, x + 0.12, 0.12, 0.15, -1, 9, World.branco)
			end
			o:enfeite("Linha", -4, 4, 0.12, 0.15, -1.12, -0.88, World.branco)
			o:caixa("Poste", -0.35, 0.35, 0, 9, 8, 8.7, M.METAL)
			o:caixa("Tabela", -3, 3, 8.6, 12.4, 6.4, 6.7, World.branco)
			o:enfeite("Tabela", -1, 1, 9.4, 11, 6.32, 6.4, World.vermelho)
			o:enfeite("Braco", -0.25, 0.25, 9.4, 9.9, 6.7, 8.4, M.METAL)
			for i = 0, 7 do
				local a, b = i * math.pi / 4, (i + 1) * math.pi / 4
				o:barra(
					"Aro",
					Vector3.new(math.cos(a) * 0.9, 9.4, 5.3 + math.sin(a) * 0.9),
					Vector3.new(math.cos(b) * 0.9, 9.4, 5.3 + math.sin(b) * 0.9),
					0.18,
					0.18,
					World.laranja
				)
			end
		end,
	},
	fonte = {
		6,
		6,
		function(o: Kit.Obra, _n: number)
			o:coluna("Fonte", 0, 0, -1, 1.7, 11, World.quartzo)
			local a = o:coluna("Agua", 0, 0, 1.7, 1.75, 9.6, World.azulClaro, false)
			a.Material = Mat.glass
			a.Transparency = 0.35
			o:coluna("Fonte", 0, 0, 1.7, 4.6, 1.5, World.quartzo)
			o:coluna("Fonte", 0, 0, 4.6, 5.3, 5.4, World.quartzo)
			local b = o:coluna("Agua", 0, 0, 5.3, 5.36, 4.6, World.azulClaro, false)
			b.Material = Mat.glass
			b.Transparency = 0.35
			o:coluna("Fonte", 0, 0, 5.3, 7, 0.8, World.quartzo)
			for i = 0, 5 do
				local t = i * math.pi / 3
				local x, z = math.cos(t), math.sin(t)
				local j = o:enfeite(
					"Jato",
					x * 2.5 - 0.12,
					x * 2.5 + 0.12,
					1.8,
					5,
					z * 2.5 - 0.12,
					z * 2.5 + 0.12,
					World.vidro
				)
				j.Transparency = 0.4
			end
			luzinha(o, 0, 7, 0, 18, 0.4)
		end,
	},
	spa = {
		4.5,
		4.5,
		function(o: Kit.Obra, n: number)
			local cor = if n % 2 == 0 then World.abeto else World.pedra
			for _, s in { -1, 1 } do
				o:caixa("Spa", -4, 4, 0, 2.6, s * 3.6 - 0.4, s * 3.6 + 0.4, cor)
				o:caixa("Spa", s * 3.6 - 0.4, s * 3.6 + 0.4, 0, 2.6, -3.2, 3.2, cor)
			end
			o:caixa("Fundo", -3.2, 3.2, 0, 0.9, -3.2, 3.2, World.quartzo)
			local a = o:enfeite("Agua", -3.2, 3.2, 0.9, 2.2, -3.2, 3.2, World.azulClaro, Mat.glass)
			a.Transparency = 0.4
			o:caixa("Degrau", -1.6, 1.6, 0, 1.3, -5.2, -4, cor)
		end,
	},
	horta = {
		6,
		4,
		function(o: Kit.Obra, n: number)
			for i, z in { -2.4, 1.4 } do
				o:caixa("Canteiro", -5.4, 5.4, -0.4, 1.3, z - 1.3, z + 1.3, World.carvalho, LENHO)
				o:enfeite("Terra", -5.1, 5.1, 1.3, 1.38, z - 1, z + 1, World.marrom, Enum.Material.Ground)
				for k = 0, 5 do
					local x = -4.4 + k * 1.75
					local cor = if (k + i + n) % 3 == 0
						then World.vermelho
						elseif (k + i) % 3 == 1 then World.laranja
						else World.lima
					o:enfeite(
						"Pe",
						x - 0.6,
						x + 0.6,
						1.3,
						2.3 + (k + n) % 2 * 0.5,
						z - 0.6,
						z + 0.6,
						World.folha,
						GRAMA
					)
					o:enfeite("Fruto", x - 0.2, x + 0.25, 1.9, 2.3, z - 0.75, z - 0.55, cor)
				end
			end
		end,
	},
	balanco = {
		4,
		2.5,
		function(o: Kit.Obra, n: number)
			for _, s in { -1, 1 } do
				o:barra("Pe", Vector3.new(s * 3.6, 0, -1.8), Vector3.new(s * 3.6, 7, 0), 0.4, 0.4, World.abeto)
				o:barra("Pe", Vector3.new(s * 3.6, 0, 1.8), Vector3.new(s * 3.6, 7, 0), 0.4, 0.4, World.abeto)
				o:enfeite("Corda", s * 2.6 - 0.06, s * 2.6 + 0.06, 1.9, 7, -0.06, 0.06, M.METAL)
			end
			o:enfeite("Viga", -4, 4, 6.8, 7.3, -0.25, 0.25, World.abeto)
			o:caixa("Banco", -2.8, 2.8, 1.6, 1.9, -0.9, 0.9, World.carvalho, LENHO)
			o:caixa("Encosto", -2.8, 2.8, 1.9, 3.8, 0.7, 0.95, World.carvalho, LENHO)
			o:enfeite("Almofada", -2.4, -0.8, 1.9, 3, 0.3, 0.7, TOALHAS[n % #TOALHAS + 1], Enum.Material.Fabric)
		end,
	},
	golfe = {
		8,
		6,
		function(o: Kit.Obra, _n: number)
			for i, p in { { -2.6, 0, 9.6 }, { 2.4, 0.8, 9 } } do
				o:coluna("Green", p[1], p[2], -1, 0.03 + i * 0.012, p[3], World.lima, false).Material = GRAMA
			end
			o:coluna("Buraco", 3.4, 1.4, 0.05, 0.09, 0.7, World.preto, false)
			o:enfeite("Haste", 3.35, 3.45, 0, 5, 1.35, 1.45, World.branco)
			o:enfeite("Bandeira", 3.45, 5, 3.9, 4.9, 1.35, 1.45, World.vermelho)
			for _, x in { -4.4, -3.4 } do
				o:enfeite("Bola", x, x + 0.25, 0.06, 0.3, -0.6, -0.35, World.branco)
			end
		end,
	},
	lago = {
		7,
		5,
		function(o: Kit.Obra, n: number)
			-- laguinho raso: espelho d'água com pedras em volta e vitórias-régias
			for i, p in { { -2, 0, 8 }, { 2.4, 0.4, 7 } } do
				local a = o:coluna(
					"Agua",
					p[1],
					p[2],
					-0.3,
					0.02 + i * 0.012,
					p[3],
					World.azulClaro:Lerp(World.ciano, 0.4),
					false
				)
				a.Material = Mat.glass
				a.Transparency = 0.15
			end
			for i = 0, 13 do
				local t = i * math.pi / 7
				C.pedra(em(o, math.cos(t) * 6.6, 0.1, math.sin(t) * 4.6), n + i * 3)
			end
			for i, p in { { -3, 1 }, { -1, -1.4 }, { 3, 1.2 }, { 2.2, -1 } } do
				o:coluna("VitoriaRegia", p[1], p[2], 0.05, 0.12, 1.3 + i % 2 * 0.4, World.folha, false)
			end
		end,
	},
	zen = {
		8,
		6,
		function(o: Kit.Obra, n: number)
			o:caixa("Areia", -8, 8, -1, 0.05, -6, 6, World.quartzo:Lerp(World.arenito, 0.35), Enum.Material.Sand)
			for i = -5, 5 do
				o:enfeite("Sulco", -7.6, 7.6, 0.05, 0.1, i - 0.12, i + 0.12, World.arenito:Lerp(World.cinzaClaro, 0.3))
			end
			for i, p in { { -4, 1.4 }, { -2.4, 0.4 }, { 3.6, -1.6 }, { 4.8, 2.4 } } do
				C.pedra(em(o, p[1], 0.5, p[2]), n + i * 5)
			end
			o:caixa("Lanterna", 4, 5, 0, 2.2, -4.4, -3.4, World.pedra)
			o:caixa("Lanterna", 3.6, 5.4, 2.2, 3.4, -4.8, -3, World.cinzaClaro)
			o:caixa("Lanterna", 3.2, 5.8, 3.4, 3.8, -5.2, -2.6, World.pedra)
		end,
	},
	rede = {
		7,
		2.5,
		function(o: Kit.Obra, n: number)
			for _, s in { -1, 1 } do
				E.palmeira(em(o, s * 6, 0, 0, n * 40), 12 + s)
			end
			local cor = TOALHAS[(n + 1) % #TOALHAS + 1]
			for i = 0, 5 do
				local a, b = -5.4 + i * 1.8, -3.6 + i * 1.8
				local function y(x: number): number
					return 2 + (x / 5.4) ^ 2 * 2.6
				end
				o:barra("Rede", Vector3.new(a, y(a), 0), Vector3.new(b, y(b), 0), 2.2, 0.15, cor)
			end
		end,
	},
	casinha = {
		2.5,
		2.5,
		function(o: Kit.Obra, _n: number)
			o:caixa("Casinha", -1.6, 1.6, 0, 2.6, -1.8, 1.8, World.vermelho)
			o:enfeite("Porta", -0.8, 0.8, 0, 1.9, -1.9, -1.8, World.preto)
			o:frontao(-2, 2, 2.6, 4, -2, 2, World.cinza)
		end,
	},
	lenha = {
		4,
		1.8,
		function(o: Kit.Obra, n: number)
			-- pilha de lenha debaixo de um telhadinho
			for _, x in { -3.6, 3.6 } do
				for _, z in { -1.2, 1.2 } do
					o:caixa("Pilar", x - 0.2, x + 0.2, -0.5, 4.4 + z * 0.35, z - 0.2, z + 0.2, World.abeto, LENHO)
				end
			end
			for k = 0, 3 do
				for i = 0, 6 - k % 2 do
					local x = -2.9 + i * 0.95 + k % 2 * 0.47
					local cor = World.carvalho:Lerp(World.marrom, ((i * 5 + k * 3 + n) % 4) * 0.12)
					o:enfeite("Lenha", x - 0.43, x + 0.43, 0.1 + k * 0.85, 0.9 + k * 0.85, -1.1, 1.1, cor, LENHO)
				end
			end
			Q.agua(o, -4.1, 4.1, -1.9, 1.9, 3.9, 0.35, World.cinza, World.abeto)
		end,
	},
	camaElastica = {
		5,
		5,
		function(o: Kit.Obra, n: number)
			for i = 0, 5 do
				local t = i * math.pi / 3
				local x, z = math.cos(t) * 4.2, math.sin(t) * 4.2
				o:enfeite("Haste", x - 0.12, x + 0.12, -0.3, 7, z - 0.12, z + 0.12, M.METAL)
			end
			o:coluna("Aro", 0, 0, 2, 2.35, 9, TOALHAS[n % #TOALHAS + 1])
			o:coluna("Lona", 0, 0, 2.35, 2.42, 7.6, World.preto, false)
			local rede = o:coluna("Rede", 0, 0, 2.42, 6.8, 8.5, World.cinza, false)
			rede.Transparency = 0.82
		end,
	},
	varal = {
		6,
		1.5,
		function(o: Kit.Obra, n: number)
			for _, s in { -1, 1 } do
				o:caixa("Poste", s * 5.6 - 0.2, s * 5.6 + 0.2, -0.5, 6.4, -0.2, 0.2, World.cinzaClaro)
				o:enfeite("Travessa", s * 5.6 - 0.15, s * 5.6 + 0.15, 6.1, 6.4, -1.2, 1.2, World.cinzaClaro)
			end
			for _, z in { -1, 1 } do
				o:enfeite("Corda", -5.6, 5.6, 6.2, 6.26, z - 0.03, z + 0.03, World.quartzo)
			end
			for i, x in { -4.2, -1.6, 1.2, 3.6 } do
				local z = if i % 2 == 0 then -1 else 1
				local cor = TOALHAS[(n + i) % #TOALHAS + 1]
				o:enfeite("Roupa", x - 1, x + 1, 3.4 + i % 3 * 0.5, 6.25, z - 0.06, z + 0.06, cor, Enum.Material.Fabric)
			end
		end,
	},
	galpao = {
		4.6,
		3.6,
		function(o: Kit.Obra, n: number)
			local cor = if n % 2 == 0
				then World.vermelho:Lerp(World.tijolo, 0.4)
				else World.azulClaro:Lerp(World.cinza, 0.5)
			o:caixa("Galpao", -3.8, 3.8, -0.6, 6.6, -2.8, 2.8, cor)
			o:enfeite("Porta", -1.8, 1.8, 0, 5.6, -2.95, -2.8, World.quartzo)
			o:enfeite("Fresta", -0.06, 0.06, 0, 5.6, -3, -2.95, cor)
			Q.telhado(o, -4.3, 4.3, -3.4, 3.4, 6.5, 0.6, false, false, World.cinza)
			for _, s in { -1, 1 } do
				local w = em(o, s * 3.8, 0, 0, if s > 0 then -90 else 90)
				Q.oitao(w, -2.8, 2.8, 6.6, 8.3, 0, 0.3, cor, false)
			end
		end,
	},
	piscininha = {
		4.8,
		4.8,
		function(o: Kit.Obra, n: number)
			local cor = if n % 2 == 0 then World.azulClaro else World.ciano
			o:coluna("Piscina", 0, 0, -0.4, 2.2, 9, cor)
			o:coluna("Borda", 0, 0, 2.2, 2.5, 9.3, World.quartzo)
			local a = o:coluna("Agua", 0, 0, 2.5, 2.53, 8.4, World.azulClaro:Lerp(World.vidro, 0.4), false)
			a.Material = Mat.glass
			a.Transparency = 0.1
			o:coluna("Boia", 1.4, 1, 2.5, 3, 2.6, TOALHAS[(n + 1) % #TOALHAS + 1], false)
			o:coluna("Boia", 1.4, 1, 3, 3.03, 1.2, World.azulClaro, false)
		end,
	},
	bar = {
		7,
		5,
		function(o: Kit.Obra, n: number)
			-- quiosque de sucos ao lado da piscina
			for _, x in { -5.6, 5.6 } do
				for _, z in { -3.4, 3.4 } do
					o:coluna("Pilar", x, z, -0.5, 9, 0.8, World.abeto)
				end
			end
			Q.telhado(o, -6.8, 6.8, -4.6, 4.6, 8.8, 0.5, true, true)
			M.balcaoDeBar(em(o, 0, 0, -0.6), 9.6, 3, World.abeto, World.quartzo)
			M.garrafas(em(o, 0, 0, 3.2), 8, 6.6)
			luzinha(o, 0, 8.2, 0, 16, 0.4 + n % 2 * 0.05)
		end,
	},
} :: { [string]: { any } }

return J
