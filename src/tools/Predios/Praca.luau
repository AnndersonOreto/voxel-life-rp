--!strict
-- Parque central (VOX-29): a quadra em frente à Prefeitura. Um lago com trilha de terra em
-- volta, pinheiros e hortênsias, no estilo do Lago Negro de Gramado, e, no canto noroeste, a
-- entrada: calçadão de tijolo onde o jogador nasce, letreiro "Voxel Life" e estacionamento na
-- diagonal. Quem nasce olha para a Agência de Empregos e a estação; virando, vê a Prefeitura.
--
-- Coordenadas da obra: z negativo = sul (Avenida Central e Prefeitura), z positivo = norte
-- (Rua Norte), x positivo = oeste (Agência de Empregos), x negativo = leste (Faculdade).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.PracaPecas)
local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Patio = require(script.Parent.PracaEstacionamento)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local T = require(script.Parent.PracaTerreno)

local World = Style.World
local Mat = Style.Material
local em = P.em

local Praca = {}

Praca.LARGURA, Praca.FUNDO = 230, 185
Praca.SPAWNS = 8
Praca.SPAWN = { x = 46, z = 41 } -- meio do grupo de spawns
Praca.OLHAR = Patio.GRAUS + 7 -- quem nasce vê a Agência à esquerda e a estação à direita

-- a obra vai um pouco além do lote (até as calçadas)
Praca.ALEM = { { -T.MX, T.MX, T.SUL, T.NORTE } }
Praca.terreno = T.chao

local function chaoEm(x: number, z: number): number
	local h = T.chao(x, z)
	return h
end

-- Número fixo entre 0 e 1 para cada par de inteiros.
local function sorte(a: number, b: number): number
	local v = math.sin(a * 127.1 + b * 311.7) * 43758.5453
	return v - math.floor(v)
end

---------------------------------------------------------------------------------------------
-- Calçamento de tijolo

local function calcamento(o: Kit.Obra)
	local function tijolo(x0: number, x1: number, z0: number, z1: number)
		o:caixa("Tijolo", x0, x1, -1.2, 0, z0, z1, C.TIJOLO, Mat.plaza)
	end
	-- canto do spawn, só até a diagonal do estacionamento
	local c = T.CANTO
	local x1, z1 = c.x + c.corte, c.z + c.corte
	tijolo(c.x, x1, z1, T.NORTE)
	tijolo(x1, 78, c.z, 78)
	tijolo(78, 106, c.z, 48)
	tijolo(106, T.MX, c.z, 27)
	-- a quina cortada: uma cunha deitada
	Pecas.cunha(
		o.pai,
		"Tijolo",
		Vector3.new(1.2, c.corte, c.corte),
		o.cf
			* CFrame.fromMatrix(
				Vector3.new(c.x + c.corte / 2, -0.6, c.z + c.corte / 2),
				-Vector3.yAxis,
				-Vector3.zAxis,
				Vector3.xAxis
			),
		C.TIJOLO,
		Mat.plaza,
		true
	)

	-- caminhos do parque, com guia de granito
	for _, s in T.TIJOLOS do
		local a, b = Vector3.new(s[1], 0, s[2]), Vector3.new(s[3], 0, s[4])
		local f = o:em(CFrame.lookAt(a, b))
		local comp, meia = (b - a).Magnitude, s[5]
		f:caixa("Tijolo", -meia, meia, -1.2, -0.02, -comp, 0, C.TIJOLO, Mat.plaza)
		-- a guia para onde começa a trilha do lago ou o largo da fonte
		local ate = 0
		while ate < comp do
			local p = a:Lerp(b, (ate + 1) / comp)
			local largo = math.sqrt((p.X - T.LARGO.x) ^ 2 + (p.Z - T.LARGO.z) ^ 2) - T.LARGO.raio
			if T.lago(p.X, p.Z) < 16 or largo < 0 then
				break
			end
			ate += 1
		end
		if ate > 1 then
			for _, l in { -1, 1 } do
				local g0, g1 = P.lados(l, meia, meia + 0.6)
				f:caixa("Guia", g0, g1, -1.2, 0.3, -ate, 0, C.GRANITO)
			end
		end
		-- pilares de pedra na entrada (o pórtico faz esse papel no canto do spawn)
		if T.canto(s[1], s[2]) > 1 then
			for _, l in { -1, 1 } do
				C.pilar(em(f, l * (meia + 1.9), 0, -2.2), 4)
			end
		end
	end

	-- largo da fonte
	local l = em(o, T.LARGO.x, 0, T.LARGO.z)
	local d = l:coluna("Tijolo", 0, 0, -1.2, 0.02, T.LARGO.raio * 2, C.TIJOLO)
	d.Material = Mat.plaza
	P.anel(l, 7.4, 0.02, 0.05, 0.8, 24, C.GRANITO)
	Moveis.fonte(l, 10)
	for i = 0, 3 do
		local g = 45 + i * 90
		local f = l:em(CFrame.Angles(0, math.rad(g), 0) * CFrame.new(0, 0.02, 12))
		Moveis.bancoDePraca(f)
		C.poste(l:em(CFrame.Angles(0, math.rad(g + 24), 0) * CFrame.new(0, 0, 12.8)))
	end

	-- meio-fio entre o parque e as calçadas, aberto nas entradas
	local function beira(nome: string, de: number, ate: number, ponto: (number) -> (number, number), lado: string)
		local ini: number? = nil
		local function fecha(fim: number)
			local i = ini
			if i and fim - i > 0.5 then
				local ax, az = ponto(i)
				local bx, bz = ponto(fim)
				local x0, xf, z0, zf = math.min(ax, bx), math.max(ax, bx), math.min(az, bz), math.max(az, bz)
				if lado == "x" then
					o:caixa(nome, x0, xf, -1.2, 0.3, z0 - 0.35, z0 + 0.35, C.GRANITO)
				else
					o:caixa(nome, x0 - 0.35, x0 + 0.35, -1.2, 0.3, z0, zf, C.GRANITO)
				end
			end
			ini = nil
		end
		for s = de, ate do
			local x, z = ponto(s)
			if T.tijolo(x, z) < 0.4 or T.esquina(x, z) < 0.2 or T.canto(x, z) < 2.4 then
				fecha(s)
			elseif not ini then
				ini = s
			end
		end
		fecha(ate)
	end
	for _, s in { -1, 1 } do
		beira("Meio-fio", -95, 95, function(t)
			return s * (T.MX - 0.35), t
		end, "z")
	end
	beira("Meio-fio", -119, 119, function(t)
		return t, T.SUL + 0.35
	end, "x")
	beira("Meio-fio", -119, 119, function(t)
		return t, T.NORTE - 0.35
	end, "x")
end

---------------------------------------------------------------------------------------------
-- Canto do spawn

local function entrada(o: Kit.Obra)
	local c = T.CANTO
	-- duas filas de quatro, paralelas ao estacionamento
	local s = em(o, Praca.SPAWN.x, 0, Praca.SPAWN.z, Patio.GRAUS)
	for i = 0, Praca.SPAWNS - 1 do
		local p = Instance.new("SpawnLocation")
		p.Name = "Spawn"
		p.Size = Vector3.new(4, 0.4, 4)
		p.CFrame = s.cf
			* CFrame.new(-12 + i % 4 * 8, 0.1, i // 4 * 8)
			* CFrame.Angles(0, math.rad(Praca.OLHAR - Patio.GRAUS), 0)
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Transparency = 1
		p.Neutral = true
		p.AllowTeamChangeOnTouch = false
		p.Duration = 0
		p.Parent = o.pai
	end

	-- muretas entre o calçadão e o parque; no corte da quina, o pórtico
	C.mureta(em(o, 0, 0, c.z, 180), -T.MX + 0.4, -(c.x + c.corte))
	C.mureta(em(o, c.x, 0, 0, -90), c.z + c.corte, T.NORTE - 0.4)
	local q = em(o, c.x + c.corte / 2, 0, c.z + c.corte / 2, 45)
	local meia = c.corte / math.sqrt(2)
	for _, l in { -1, 1 } do
		local x0, x1 = P.lados(l, 8.7, meia + 0.5)
		C.mureta(em(q, 0, 0, 0, 180), x0, x1)
	end
	C.portico(em(q, 0, 0, -0.7))

	-- letreiro, de frente para a rua, com o parque atrás
	local l = em(o:grupo("Letreiro"), 75, 0, c.z + 4.4, 180)
	PatioPecas.noite(l)
	l:caixa("Base", -27, 27, -0.4, 0.5, -1.7, 1.7, C.GRANITO)
	C.letreiro(em(l, 0, 0.5, 0), "VOXEL LIFE", 0.95, 1.7, { World.quartzo, World.lima })

	-- bancos e luz nas beiras, longe da frente de quem nasce
	for _, z in { 58, 72 } do
		Moveis.bancoDePraca(em(o, c.x + 2.6, 0, z, -90))
	end
	for _, p in { { c.x + 3, 51 }, { c.x + 3, 65 }, { c.x + 3, 79 }, { 41, 19 }, { 108, 19 } } do
		C.poste(em(o, p[1], 0, p[2]))
	end
end

---------------------------------------------------------------------------------------------
-- Lago

-- Obra em (a) virada para (b), com o y do chão.
local function rumo(o: Kit.Obra, ax: number, az: number, bx: number, bz: number, y: number): Kit.Obra
	return o:em(CFrame.lookAt(Vector3.new(ax, y, az), Vector3.new(bx, y, bz)))
end

-- Anda de (x, z) para fora do lago, na direção dada, até ficar a `d` studs da margem.
local function ateMargem(x: number, z: number, dx: number, dz: number, d: number): (number, number)
	while T.lago(x, z) < d do
		x += dx * 0.25
		z += dz * 0.25
	end
	return x, z
end

-- Meio e direção da ponte; e o ponto do lago para onde vai o deque.
local PONTE = { x = 4.5, z = -20, dx = 0.12, dz = 0.993 }
local DEQUE = { x = -26, z = 34, dx = 0.98, dz = 0.2 }

local function pontas(): (number, number, number, number)
	local ax, az = ateMargem(PONTE.x, PONTE.z, PONTE.dx, PONTE.dz, 6)
	local bx, bz = ateMargem(PONTE.x, PONTE.z, -PONTE.dx, -PONTE.dz, 6)
	return ax, az, bx, bz
end

-- Distância até a ponte e o deque (para não plantar nem pôr pedra na frente).
local function ocupado(x: number, z: number): boolean
	local ax, az, bx, bz = pontas()
	local dx, dz = ateMargem(DEQUE.x, DEQUE.z, DEQUE.dx, DEQUE.dz, 6)
	local function perto(px: number, pz: number, r: number): boolean
		return (x - px) ^ 2 + (z - pz) ^ 2 < r * r
	end
	return perto(ax, az, 9) or perto(bx, bz, 9) or perto(dx, dz, 9)
end

local function lago(o: Kit.Obra)
	local ax, az, bx, bz = pontas()
	local comp = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
	C.ponte(rumo(o:grupo("Ponte"), ax, az, bx, bz, T.TRILHA), comp, 3.2)

	local sx, sz = ateMargem(DEQUE.x, DEQUE.z, DEQUE.dx, DEQUE.dz, 6)
	local d = rumo(o:grupo("Deque"), sx, sz, DEQUE.x, DEQUE.z, T.TRILHA)
	local alcance = math.sqrt((sx - DEQUE.x) ^ 2 + (sz - DEQUE.z) ^ 2)
	C.deque(d, alcance)
	local agua = T.AGUA - T.TRILHA
	C.pedalinho(em(d, -13.6, agua, -alcance + 5, 0))
	C.pedalinho(em(d, 13.6, agua, -alcance + 4, 8))
	C.pedalinho(em(d, 3, agua, -alcance - 13, 70))

	local margem = o:grupo("Margem")
	for i, p in T.margem(0.2, 3.1) do
		if not ocupado(p[1], p[2]) then
			C.pedra(em(margem, p[1], T.AGUA, p[2], math.floor(sorte(i, 3) * 90)), i)
		end
	end
	for i, p in T.margem(2.9, 3.4) do
		-- em moitas, com intervalos para ver a água
		if sorte(i // 5, 8) > 0.3 and not ocupado(p[1], p[2]) then
			C.hortensia(em(margem, p[1], chaoEm(p[1], p[2]), p[2], i * 37 % 90), i // 5 * 4 + i % 3)
		end
	end

	-- bancos virados para a água e postes, na beira de fora da trilha
	local volta = o:grupo("VoltaDoLago")
	for i, p in T.margem(16.4, 15) do
		local x, z = p[1], p[2]
		if T.tijolo(x, z) < 3.4 or T.esquina(x, z) < 3.4 or T.canto(x, z) < 4 then
			continue
		end
		local gx, gz = T.fora(x, z)
		local graus = math.deg(math.atan2(gx, gz))
		local y = chaoEm(x, z)
		if i % 2 == 0 then
			C.poste(em(volta, x, y, z))
		else
			Moveis.bancoDePraca(em(volta, x, y + 0.1, z, graus))
		end
	end
end

---------------------------------------------------------------------------------------------
-- Árvores

-- A vista do spawn até a Prefeitura fica aberta (reta do spawn ao caminho do sul).
local function naVista(x: number, z: number): boolean
	local t = (Praca.SPAWN.z - z) / (Praca.SPAWN.z - T.SUL)
	local meio = Praca.SPAWN.x + (T.LARGO.x - Praca.SPAWN.x) * t
	return math.abs(x - meio) < 10
end

function Praca.arvores(): { { number } }
	local lista = {}
	local PASSO = 10.5
	for i = -11, 11 do
		for k = -9, 9 do
			local x = i * PASSO + (sorte(i, k) - 0.5) * 6 + k % 2 * 5
			local z = k * PASSO + (sorte(k, i + 40) - 0.5) * 6
			local beira = T.beira(x, z)
			if
				beira > 4
				and T.lago(x, z) > 20
				and T.tijolo(x, z) > 3.6
				and T.esquina(x, z) > 3
				and T.canto(x, z) > 8
				and not naVista(x, z)
			then
				-- perto das ruas, árvores de copa larga; para dentro, pinheiros
				local s = sorte(i + 7, k - 3)
				local tipo = if beira < 11 and s < 0.6 then 2 elseif s > 0.93 then 3 else 1
				table.insert(lista, { x, z, tipo, sorte(k, i) })
			end
		end
	end
	return lista
end

local function arvores(o: Kit.Obra)
	for i, a in Praca.arvores() do
		local x, z, tipo, s = a[1], a[2], a[3], a[4]
		local f = em(o, x, chaoEm(x, z), z, s * 90)
		if tipo == 1 then
			C.pinheiro(f, 25 + s * 11, 4.9 + s * 1.5, i)
		elseif tipo == 2 then
			C.frondosa(f, 16 + s * 4, 9 + s * 2, World.folha)
		else
			C.frondosa(f, 16 + s * 4, 9, C.OUTONO[i % 2 + 1])
		end
	end
end

function Praca.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	calcamento(o:grupo("Calcamento"))
	entrada(o:grupo("Entrada"))
	lago(o:grupo("Lago"))
	arvores(o:grupo("Arvores"))
	Patio.construir(o:grupo("Estacionamento"))
end

return Praca
