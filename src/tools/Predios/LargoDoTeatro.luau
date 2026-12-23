--!strict
-- Largo do Teatro (VOX-29): os dois lotes entre o Teatro e a concessionária, só decoração da
-- cidade (pedido do dono em 23/12). Uma pracinha de pedra com fonte, bancos, canteiros e postes
-- antigos, e um jardim com relevo, árvores e dois caminhos de terra, sem nada escrito.
--
-- Coordenadas do Teatro (a origem é o meio do lote dele): x cresce para longe do Teatro, z = -65
-- fica perto da calçada e +z vai para os fundos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.PracaPecas)
local E = require(script.Parent.EstacaoPecas)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.MataPecas)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local em = P.em

local Largo = {}

Largo.LARGURA, Largo.FUNDO = 78, 144
Largo.ORIGEM = { 103, -2 } -- o meio deste lote, nas coordenadas do Teatro
Largo.ALEM = { { -39, 43, -72, 72 } }
Largo.PRACA = { 64, 104, -18 } -- de x a x, da calçada até z
Largo.FONTE = { 84, -42, 13 }
Largo.RECANTO = { 82, 44, 7 }

-- beira de dentro da calçada, que faz uma curva: { x, z }
local BEIRA = {
	{ 64, -70.5 },
	{ 72, -68 },
	{ 84, -65 },
	{ 96, -62 },
	{ 108, -57 },
	{ 120, -52 },
	{ 132, -46 },
	{ 144, -39 },
	{ 150, -35 },
}

Largo.CAMINHOS = {
	{ { 84, -18 }, { 90, -4 }, { 88, 12 }, { 80, 26 }, { 82, 44 } },
	{ { 104, -36 }, { 114, -31 }, { 126, -29 }, { 135, -34 }, { 139, -43 } },
}

-- Morrotes: x, z, altura, raios em x e em z.
local RELEVO = {
	{ 114, -14, 2.4, 12, 9 },
	{ 74, 6, 2, 10, 11 },
	{ 102, 26, 2.6, 13, 13 },
	{ 70, 58, 2.2, 10, 11 },
	{ 104, 56, 3, 16, 12 },
	{ 118, -43, 1, 9, 6 },
}

local function suave(t: number): number
	local q = math.clamp(t, 0, 1)
	return q * q * (3 - 2 * q)
end

function Largo.calcada(x: number): number
	for i = 1, #BEIRA - 1 do
		local a, b = BEIRA[i], BEIRA[i + 1]
		if x <= b[1] then
			return a[2] + (b[2] - a[2]) * math.clamp((x - a[1]) / (b[1] - a[1]), 0, 1)
		end
	end
	return BEIRA[#BEIRA][2]
end

function Largo.doCaminho(x: number, z: number): number
	local d = math.huge
	for _, pontos in Largo.CAMINHOS do
		for i = 1, #pontos - 1 do
			local a, b = pontos[i], pontos[i + 1]
			local dx, dz = b[1] - a[1], b[2] - a[2]
			local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
			d = math.min(d, math.sqrt((x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2))
		end
	end
	local r = Largo.RECANTO
	return math.min(d, math.sqrt((x - r[1]) ^ 2 + (z - r[2]) ^ 2) - r[3] + 2.5)
end

-- Distância até a beira do lote da concessionária e até os fundos (negativa: fora do jardim).
function Largo.doLimite(x: number, z: number): number
	-- as duas faces do lote vizinho que olham para cá, a partir do canto (102, 12)
	local frente = (12 - z) * 0.834 - (x - 102) * 0.551
	local lado = (z - 12) * 0.555 - (x - 102) * 0.832
	return math.min(math.max(frente, lado), 70 - z, 146 - x)
end

function Largo.naPraca(x: number, z: number): boolean
	local p = Largo.PRACA
	return x >= p[1] and x <= p[2] and z <= p[3]
end

-- Altura do chão, ou nil fora do jardim.
function Largo.altura(x: number, z: number): number?
	local limite = Largo.doLimite(x, z)
	if x < 64 or limite < 0 or z < Largo.calcada(x) + 1.5 then
		return nil
	end
	if Largo.naPraca(x, z) then
		return -1.2
	end
	local h = 0.5 + math.noise(x / 17, z / 17, 3.3) * 1.2
	for _, m in RELEVO do
		h += m[3] * suave(1 - math.sqrt(((x - m[1]) / m[4]) ^ 2 + ((z - m[2]) / m[5]) ^ 2))
	end
	h *= 1 - 0.75 * suave(1 - (Largo.doCaminho(x, z) - 2) / 4)
	-- perto da calçada, da praça e do Teatro o chão fica rente ao piso
	local p = Largo.PRACA
	local daPraca = math.max(x - p[2], z - p[3])
	h *= suave(math.min(z - Largo.calcada(x), x - 63, daPraca) / 7)
	return -0.4 + h - 0.8 * suave(1 - limite / 5)
end

function Largo.solo(x: number, z: number): number
	return Largo.altura(x, z) or -1.2
end

function Largo.terreno(x: number, z: number): (number?, Enum.Material)
	local tx, tz = x + Largo.ORIGEM[1], z + Largo.ORIGEM[2]
	local h = Largo.altura(tx, tz)
	if not h then
		return nil, Enum.Material.Grass
	end
	if Largo.naPraca(tx, tz) then
		return h, Enum.Material.Concrete
	end
	return h, if Largo.doCaminho(tx, tz) < 2.8 then Enum.Material.Ground else Enum.Material.Grass
end

local function praca(o: Kit.Obra)
	local p = Largo.PRACA
	local cor = World.arenito:Lerp(World.cinzaClaro, 0.62)
	-- em tiras, para acompanhar a curva da calçada (passa um pouco por baixo dela)
	local n = 10
	for i = 0, n - 1 do
		local x0, x1 = p[1] + (p[2] - p[1]) * i / n, p[1] + (p[2] - p[1]) * (i + 1) / n
		o:caixa("Piso", x0, x1, -1.6, -0.03, Largo.calcada(x0) - 1.5, p[3], cor, Mat.plaza)
	end
	local f = em(o, Largo.FONTE[1], -0.03, Largo.FONTE[2])
	f:coluna("Roda", 0, 0, 0, 0.05, 31, World.arenito:Lerp(World.pedra, 0.5), false).Material = Mat.plaza
	local fonte = f:grupo("Fonte")
	Moveis.fonte(fonte, Largo.FONTE[3])
	for _, d in fonte.pai:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Fonte" then
			d.Color = World.arenito:Lerp(World.pedra, 0.68) -- a pedra gasta do Teatro
		end
	end
	for i = 0, 3 do
		local a = i * math.pi / 2
		-- bancos de frente para a fonte e, entre eles, canteiros baixos
		Moveis.bancoDePraca(f:em(CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 12.4)))
		local c = f:em(CFrame.Angles(0, a + math.pi / 4, 0) * CFrame.new(0, 0, 18.6))
		Moveis.canteiro(c, 9, 4, { World.vermelho, World.quartzo, World.amarelo })
	end
	for _, q in { { 67, -23 }, { 101, -23 }, { 67, -62 }, { 101, -55 } } do
		C.poste(em(o, q[1], 0, q[2]))
	end
end

-- Livre para plantar? `folga`: distância dos caminhos e das beiras.
local function livre(x: number, z: number, folga: number): boolean
	local h = Largo.altura(x, z)
	if not h or Largo.naPraca(x - folga, z - folga) or Largo.doLimite(x, z) < folga + 1 then
		return false
	end
	return x > 64 + folga and z > Largo.calcada(x) + folga + 1 and Largo.doCaminho(x, z) > 2.4 + folga
end

local function jardim(o: Kit.Obra)
	local s = Random.new(1908)
	local usados: { Vector3 } = {}
	local function espalhar(total: number, distancia: number, folga: number, fazer: (Kit.Obra, number) -> ())
		local feitos = 0
		for _ = 1, total * 30 do
			if feitos >= total then
				return
			end
			local x, z = s:NextNumber(65, 145), s:NextNumber(-66, 69)
			local aqui = Vector3.new(x, 0, z)
			local bom = livre(x, z, folga)
			for _, u in usados do
				bom = bom and (u - aqui).Magnitude >= distancia
			end
			if bom then
				table.insert(usados, aqui)
				feitos += 1
				fazer(em(o, x, Largo.solo(x, z), z, s:NextNumber(0, 360)), feitos)
			end
		end
	end
	local verdes = { World.folha, World.folha:Lerp(World.verde, 0.45), World.folha:Lerp(World.verde, 0.75) }
	espalhar(26, 9, 3.4, function(f, i)
		C.frondosa(f, s:NextNumber(16, 23), s:NextNumber(9, 12), verdes[i % 3 + 1])
	end)
	espalhar(16, 4.4, 1.2, function(f, i)
		C.hortensia(f, i * 3)
	end)
	espalhar(20, 3.6, 0.8, function(f)
		M.arbusto(f, s:NextNumber(1, 1.7), s)
	end)
	espalhar(5, 5, 1.6, function(f, i)
		E.rocha(f, s:NextNumber(1.8, 3), i)
	end)
	espalhar(34, 2.6, 0.3, function(f, i)
		if i % 3 == 0 then
			M.flores(f, s)
		else
			M.capim(f, s:NextNumber(1, 1.8), s)
		end
	end)
	-- recanto no fim do caminho: dois bancos e um poste
	local r = Largo.RECANTO
	local c = em(o, r[1], Largo.solo(r[1], r[2]), r[2])
	for _, g in { -35, 60 } do
		Moveis.bancoDePraca(c:em(CFrame.Angles(0, math.rad(g), 0) * CFrame.new(0, 0, 4.6)))
	end
	C.poste(em(c, 4.6, 0, 5.4))
	C.poste(em(o, 120, Largo.solo(120, -34), -34.4))
end

function Largo.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(-Largo.ORIGEM[1], 0, -Largo.ORIGEM[2]))
	praca(o:grupo("Praca"))
	jardim(o:grupo("Jardim"))
end

return Largo
