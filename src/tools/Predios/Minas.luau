--!strict
-- Minas (VOX-26): o pátio cortado na rocha, o pórtico de madeira com os trilhos e os três níveis
-- dentro da montanha, cada um mais fundo e mais escuro. As cavernas são terreno (MinasTraco); aqui
-- ficam as escoras, os trilhos, as luzes, os blocos de minério e os pontos de função.
--
-- Coordenadas: z = 0 na beira do lote (a estrada em -Z), +z para dentro da montanha; x = 0 no
-- meio; y = 0 no pátio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Elevador = require(script.Parent.Elevador)
local G = require(script.Parent.MontanhaPecas)
local Kit = require(script.Parent.Kit)
local L = require(script.Parent.LixoPecas)
local P = require(script.Parent.PrefeituraPecas)
local Q = require(script.Parent.EmpresaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local T = require(script.Parent.MinasTraco)

local World = Style.World
local LENHO = Enum.Material.Wood
local TABUA = Enum.Material.WoodPlanks
local ROCHA = Enum.Material.Rock
local em = P.em

local Minas = {}

Minas.FUNDO = 46
Minas.PORTAL = 33 -- z da frente do pórtico
Minas.CASA = { 25, 44, 14, 32 } -- vestiário: x0, x1, z0, z1

local CLARA = World.quartzo:Lerp(World.betula, 0.5)

-- Quanto cada nível é iluminado: alcance, brilho e de quantas em quantas escoras há lampião.
local LUZ = { { 30, 0.6, 1 }, { 24, 0.6, 2 }, { 18, 0.5, 2 } }

---------------------------------------------------------------------------------------------
-- Pátio

local function portico(o: Kit.Obra)
	local g = em(o:grupo("Portico"), 0, 0, Minas.PORTAL)
	local grosso = 1.1
	for _, z in { 0, 6, 12 } do
		for _, l in { -1, 1 } do
			g:caixa("Esteio", l * 9.4 - grosso, l * 9.4 + grosso, -2, 16, z - grosso, z + grosso, G.TORA, LENHO)
			G.viga(g, "MaoFrancesa", Vector3.new(l * 9.4, 11, z), Vector3.new(l * 5, 16, z), 1, 1, G.ESCURA, LENHO)
		end
		g:caixa("Travessa", -12.4, 12.4, 16, 18, z - 1, z + 1, G.TORA, LENHO)
	end
	-- telhado de tábuas
	for _, l in { -1, 1 } do
		G.viga(
			g,
			"Telhado",
			Vector3.new(l * 7, 20.6, -3),
			Vector3.new(l * 7, 20.6, 15),
			15.6,
			0.6,
			G.ESCURA,
			TABUA,
			true
		)
		local t = g.pai:GetChildren()[#g.pai:GetChildren()] :: BasePart
		t.CFrame *= CFrame.Angles(0, 0, math.rad(l * 24))
	end
	g:enfeite("Cumeeira", -0.7, 0.7, 23.5, 24.4, -3.3, 15.3, G.TORA, LENHO)
	for _, x in { -6, 0, 6 } do
		local topo = 23.4 - math.abs(x) * 0.44
		g:caixa("Pendural", x - 0.5, x + 0.5, 18, topo, -0.6, 0.6, G.TORA, LENHO)
	end
	g:letreiroGrande("MINAS", 0, 19.9, -0.7, 9.4, 3, G.FERRO, World.amarelo)
	for _, x in { -7.6, 7.6 } do
		G.lampiao(em(g, x, 15.9, -1.2), 24, 0.55)
	end
end

-- Vestiário dos mineiros: madeira, com armários, bancos e as picaretas na parede.
local function vestiario(o: Kit.Obra)
	local c = Minas.CASA
	local g = o:grupo("Vestiario")
	local x0, x1, z0, z1 = c[1], c[2], c[3], c[4]
	local meio = (x0 + x1) / 2
	g:caixa("Piso", x0 - 1, x1 + 1, -1, 0.3, z0 - 4, z1 + 1, G.TORA, TABUA)
	local porta = { meio - 2.4, meio + 2.4, 0.3, 8.5 }
	local janelas = { { x0 + 1.6, x0 + 5.4, 3.4, 7.4 }, { x1 - 5.4, x1 - 1.6, 3.4, 7.4 } }
	g:parede("x", z0, x0, x1, 0.3, 11, 0.7, G.TORA, { porta, janelas[1], janelas[2] }, CLARA)
	g:parede("x", z1, x0, x1, 0.3, 11, 0.7, CLARA, nil, G.TORA)
	for _, l in { { x0, G.TORA, CLARA }, { x1, CLARA, G.TORA } } do
		g:parede("z", l[1], z0, z1, 0.3, 11, 0.7, l[2], { { z0 + 6, z0 + 12, 3.4, 7.4 } }, l[3])
		g:janela("z", l[1], { z0 + 6, z0 + 12, 3.4, 7.4 }, G.ESCURA, G.ESCURA)
	end
	for _, j in janelas do
		g:janela("x", z0, j, G.ESCURA, G.ESCURA)
	end
	g:portaNoVao("x", z0, porta, G.ESCURA, G.ESCURA)
	-- telhado de uma água, com a varanda
	local a, b = Vector3.new(meio, 13.6, z0 - 5.5), Vector3.new(meio, 11.2, z1 + 2)
	G.viga(g, "Telhado", a, b, x1 - x0 + 4, 0.6, World.cinza, nil, true)
	g:caixa("Forro", x0, x1, 11, 11.2, z0, z1, CLARA)
	g:caixa("Empena", x0, x1, 11.2, 12.7, z0 - 0.35, z0 + 0.35, G.TORA)
	for _, x in { x0, x1 } do
		g:caixa("Esteio", x - 0.4, x + 0.4, 0.3, 13, z0 - 4, z0 - 3.2, G.ESCURA, LENHO)
	end
	g:luminaria(meio, 11, (z0 + z1) / 2, 5, 1, 22, 0.34)
	-- armários no fundo, banco no meio e as ferramentas
	for i = 0, 5 do
		local x = x0 + 1.2 + i * 2.4
		local cor = if i % 2 == 0 then World.ciano:Lerp(World.cinza, 0.3) else World.cinzaClaro
		g:caixa("Armario", x, x + 2.3, 0.3, 8, z1 - 2.4, z1 - 0.4, cor)
		g:enfeite("Puxador", x + 1.8, x + 2, 3.8, 4.8, z1 - 2.6, z1 - 2.4, World.preto)
	end
	local banco = g:caixa("Banco", x0 + 3, x1 - 7, 1.6, 2, z0 + 9, z0 + 10.6, G.TORA, LENHO)
	banco:AddTag("Assento")
	for _, x in { x0 + 3.6, x1 - 7.6 } do
		g:caixa("Pe", x - 0.2, x + 0.2, 0.3, 1.6, z0 + 9.2, z0 + 10.4, G.ESCURA, LENHO)
	end
	local parede = em(g, x1 - 0.5, 0.3, z0 + 3.4, 90)
	parede:enfeite("Painel", -2, 2, 3, 8, -0.2, 0, G.ESCURA, TABUA)
	for i = -1, 1 do
		local x = i * 1.25
		parede:enfeite("Cabo", x - 0.12, x + 0.12, 3.3, 7.2, -0.45, -0.2, G.CORTE, LENHO)
		parede:enfeite("Picareta", x - 0.9, x + 0.9, 6.6, 7, -0.55, -0.3, World.cinzaClaro)
	end
	-- capacetes numa prateleira
	local p = em(g, x0 + 0.5, 0.3, z0 + 3.4, -90)
	p:caixa("Prateleira", -2, 2, 5.6, 5.8, -1.6, 0, G.ESCURA, LENHO)
	for i = -1, 1 do
		p:coluna("Capacete", i * 1.2, -0.8, 5.8, 6.4, 1.1, World.amarelo, false)
		p:enfeite("Farol", i * 1.2 - 0.2, i * 1.2 + 0.2, 5.95, 6.3, -1.45, -1.3, World.quartzo)
	end
end

local function patio(o: Kit.Obra, s: Random)
	-- o ramal onde os vagonetes esperam
	local g = o:grupo("Patio")
	G.trilho(g, { Vector3.new(0, 0, 24), Vector3.new(-5, 0, 16), Vector3.new(-16, 0, 10), Vector3.new(-34, 0, 9) })
	G.vagonete(em(g, -20, 0, 9.7, 88), G.MINERIOS.carvao, s)
	G.vagonete(em(g, -27, 0, 9.4, 88), G.MINERIOS.ferro, s)
	G.vagonete(em(g, 0, 0, 14), nil, s)
	-- caixa de descarga: rampa de toras com o monte de minério
	for i, m in { { -42, 26, World.cinza }, { -31, 30, G.MINERIOS.ferro:Lerp(World.pedra, 0.5) } } do
		for k = 1, 13 do
			local a, r = s:NextNumber(0, 6.28), s:NextNumber(0, 4.4)
			local t = s:NextNumber(0.8, 1.9)
			local alto = math.max(0, 3.4 - r * 0.8)
			local c = g:em(
				CFrame.new(m[1] + math.cos(a) * r, alto, m[2] + math.sin(a) * r)
					* CFrame.Angles(s:NextNumber(0, 1), k, s:NextNumber(0, 1))
			)
			c:caixa("Pedra", -t, t, -t, t, -t, t, m[3]:Lerp(World.pedra, (k + i) % 3 * 0.25), ROCHA)
		end
	end
	G.tabuas(em(g, -40, 0, 12, 90), 12, 5, 3)
	for i, p in { { 17, 27 }, { 19.6, 28.4 }, { 17.6, 30.2 } } do
		g:coluna("Barril", p[1], p[2], 0, 3.4, 2.3, if i == 2 then G.FERRUGEM else World.cinza)
	end
	L.palete(em(g, -17, 0, 24, 20))
	for i, c in { { 0, 0 }, { 2.7, 0.2 }, { 1.2, 0.1 } } do
		local y = if i == 3 then 3 else 0.6
		g:caixa("Caixote", -18.4 + c[1], -16 + c[1], y, y + 2.4, 22.8 + c[2], 25.2 + c[2], G.TORA, TABUA)
	end
	Q.compressor(em(g, 19, 0, 20, 90))
	G.refletor(em(g, -13, 0, 30, 150), 34, 0.9)
	G.refletor(em(g, 14, 0, 5, 20), 34, 0.9)
end

---------------------------------------------------------------------------------------------
-- Cavernas

local TRILHO = {
	Vector3.new(0, 0, 24),
	Vector3.new(0, 0, 86),
	Vector3.new(-5, 0, 98),
	Vector3.new(-12, 0, 106),
	Vector3.new(-14, 0, 114),
	Vector3.new(-14, 0, 133),
	Vector3.new(-9, -1.5, 140),
	Vector3.new(86, T.NIVEIS[2] + 1.8, 140),
	Vector3.new(92, T.NIVEIS[2], 134),
	Vector3.new(92, T.NIVEIS[2], 114),
	Vector3.new(84, T.NIVEIS[2], 105),
	Vector3.new(60, T.NIVEIS[2], 98),
	Vector3.new(50, T.NIVEIS[2], 88),
	Vector3.new(48, T.NIVEIS[2], 80),
	Vector3.new(48, T.NIVEIS[2], 63),
	Vector3.new(43, T.NIVEIS[2] - 1.8, 56),
	Vector3.new(-60, T.NIVEIS[3] + 2.1, 56),
	Vector3.new(-66, T.NIVEIS[3], 62),
	Vector3.new(-66, T.NIVEIS[3], 86),
	Vector3.new(-56, T.NIVEIS[3], 98),
	Vector3.new(-40, T.NIVEIS[3], 104),
}
Minas.TRILHO = TRILHO

local function galerias(o: Kit.Obra)
	local g = o:grupo("Escoras")
	local n = 0
	for _, q in T.GALERIAS do
		local passo = q.escoras
		if passo == nil then
			continue -- galeria sem escoras
		end
		local d = Vector3.new(q.b.X - q.a.X, 0, q.b.Z - q.a.Z)
		local l = d.Magnitude
		local k = math.max(1, math.floor((l - 2 * q.meia) / passo))
		for i = 0, k do
			local t = (q.meia + (l - 2 * q.meia) * i / k) / l
			local p = q.a:Lerp(q.b, t)
			if p.Z < Minas.PORTAL + 16 then
				continue -- ali é o pórtico
			end
			local e = g:em(CFrame.lookAt(p, p + d.Unit))
			local alto = q.alto - 3.6
			G.escora(e, q.meia - 1.5, alto)
			n += 1
			local luz = LUZ[q.nivel]
			if n % luz[3] == 0 then
				G.lampiao(e:em(CFrame.new(0, alto, 0)), luz[1], luz[2])
			end
		end
	end
	G.trilho(o, TRILHO)
end

local function rochas(o: Kit.Obra, s: Random)
	local g = o:grupo("Pedras")
	for _, sala in T.SALAS do
		for i = 1, 7 do
			local a = i / 7 * math.pi * 2 + s:NextNumber(-0.3, 0.3)
			local f = s:NextNumber(0.8, 0.92)
			local p = sala.c + Vector3.new(math.cos(a) * sala.rx * f, 0, math.sin(a) * sala.rz * f)
			local e = p - T.ELEVADOR
			local fora = T.noLago(p.X, p.Z, 2) or Vector3.new(e.X, 0, e.Z).Magnitude < 9
			for _, q in T.GALERIAS do
				local _, d = T.naGaleria(q, p.X, p.Z)
				fora = fora or (d < q.meia + 2 and math.abs(p.Y - q.a.Y) < 42)
			end
			if fora then
				continue
			end
			local r = s:NextNumber(0.7, 1.6)
			local cor = World.pedra:Lerp(World.preto, 0.1 + sala.nivel * 0.14)
			local c = g:em(CFrame.new(p) * CFrame.Angles(s:NextNumber(-0.4, 0.4), a, s:NextNumber(-0.4, 0.4)))
			c:caixa("Pedra", -r, r, -r, r * 0.8, -r * 0.8, r * 0.8, cor, T.MATERIAIS[sala.nivel])
		end
	end
end

-- Lampião num poste de madeira.
local function poste(o: Kit.Obra, p: Vector3, nivel: number)
	local g = em(o, p.X, p.Y, p.Z)
	g:caixa("Poste", -0.35, 0.35, -1, 9.4, -0.35, 0.35, G.ESCURA, LENHO)
	g:caixa("Braco", -0.3, 2.2, 8.7, 9.1, -0.25, 0.25, G.ESCURA, LENHO)
	G.lampiao(em(g, 1.8, 8.7, 0), LUZ[nivel][1] + 4, LUZ[nivel][2])
end

local function cristal(o: Kit.Obra, p: Vector3, s: Random)
	local g = o:grupo("Cristal")
	for i = 1, 3 do
		local alto, r = s:NextNumber(1.2, 3), s:NextNumber(0.25, 0.45)
		local cf = CFrame.new(p + Vector3.new(i - 2, 0, s:NextNumber(-0.6, 0.6)))
			* CFrame.Angles(s:NextNumber(-0.4, 0.4), i, s:NextNumber(-0.4, 0.4))
		local c = g:em(cf)
		local b = c:enfeite("Cristal", -r, r, -0.5, alto, -r, r, World.ciano, Enum.Material.Neon)
		if i == 2 then
			local luz = Instance.new("PointLight")
			luz.Range = 16
			luz.Brightness = 0.6
			luz.Color = World.azulClaro
			luz.Parent = b
		end
	end
end

local function salas(o: Kit.Obra, s: Random)
	local N2, N3 = T.NIVEIS[2], T.NIVEIS[3]
	local g = o:grupo("Salas")
	-- nível 1: claro, com movimento
	for _, p in { { 14, 74 }, { 24, 108 }, { -30, 88 }, { 6, 114 }, { 84, 82 }, { -82, 70 } } do
		poste(g, Vector3.new(p[1], 0, p[2]), 1)
	end
	G.vagonete(em(g, 18, 0, 100, 40), G.MINERIOS.carvao, s)
	G.vagonete(em(g, 0, 0, 80), G.MINERIOS.pedra, s)
	G.tabuas(em(g, -24, 0, 78, 30), 11, 4, 2)
	G.placa(em(g, 13, 0, 70, 180 - 25), "Nível 1", 6.4, 2.2, 3.4)
	-- a descida
	G.placa(em(g, -22.5, 0, 114, 12), "Nível 2", 6, 2.2, 3.4)
	-- nível 2: menos luz
	for _, p in { { 66, 112 }, { 40, 88 }, { -20, 94 }, { 122, 64 } } do
		poste(g, Vector3.new(p[1], N2, p[2]), 2)
	end
	G.vagonete(em(g, 70, N2, 90, 70), G.MINERIOS.ferro, s)
	G.placa(em(g, 58, N2, 80, 0), "Nível 3", 6, 2.2, 3.4)
	-- nível 3: quase escuro; o lago e os cristais dão o caminho
	for _, p in { { -34, 96 }, { -52, 130 } } do
		poste(g, Vector3.new(p[1], N3, p[2]), 3)
	end
	poste(g, Vector3.new(32, N3, 110), 3)
	G.vagonete(em(g, -38, N3, 104.8, 70), G.MINERIOS.ouro, s)
	local l = T.LAGO
	for i = 0, 5 do
		local a = i * 1.05 + 0.4
		local p = l.c + Vector3.new(math.cos(a) * (l.rx + 1.6), 0, math.sin(a) * (l.rz + 1.6))
		if T.rocha(p + Vector3.yAxis) < 0.5 then
			cristal(g, p, s)
		end
	end
	-- passarela de tábuas até a beira do lago
	g:caixa("Deque", -63, -57, 0.1 + N3 - 0.6, N3 + 0.35, 121, 128, G.TORA, TABUA)
end

local function minerios(o: Kit.Obra, s: Random)
	local g = o:grupo("Minerios")
	for _, q in T.minerios() do
		G.minerio(g:em(CFrame.lookAt(q.p, q.p + q.olha)), q.tipo, s)
		local chao = T.NIVEIS[q.nivel] + 3
		local de = q.p + q.olha * 4.2
		local graus = math.deg(math.atan2(q.olha.X, q.olha.Z))
		local p = g:ponto(`minerio_{q.nivel}`, de.X, chao, de.Z, graus)
		p:SetAttribute("minerio", q.tipo)
		p:SetAttribute("nivel", q.nivel)
	end
end

function Minas.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -Minas.FUNDO / 2))
	local s = Random.new(2607)
	portico(o)
	vestiario(o)
	patio(o, s)
	galerias(o)
	salas(o, s)
	rochas(o, s)
	minerios(o, s)
	local e = T.ELEVADOR
	Elevador.construir(em(o:grupo("Gaiola"), e.X, 0, e.Z), "Minas", {
		{ nome = "Nível 3", sigla = "3", y = T.NIVEIS[3] + 0.05, teto = T.NIVEIS[3] + 28 },
		{ nome = "Nível 2", sigla = "2", y = T.NIVEIS[2] + 0.05, teto = T.NIVEIS[2] + 18 },
		{ nome = "Nível 1", sigla = "1", y = 0.05, teto = 24 },
	}, G.TORA, true)
end

-- Os lugares em que o jogador precisa chegar a pé, com o y do chão.
function Minas.alvos(): { [string]: Vector3 }
	local N2, N3 = T.NIVEIS[2], T.NIVEIS[3]
	return {
		patio = Vector3.new(6, 0, 6),
		vestiario = Vector3.new(34.5, 0.3, 20),
		salao_1 = Vector3.new(6, 0, 96),
		leste_1 = Vector3.new(92, 0, 92),
		oeste_1 = Vector3.new(-84, 0, 80),
		elevador_1 = Vector3.new(-28, 0.1, 105),
		salao_2 = Vector3.new(66, N2, 100),
		leste_2 = Vector3.new(118, N2, 72),
		oeste_2 = Vector3.new(-14, N2, 102),
		elevador_2 = Vector3.new(-28, N2, 105),
		salao_3 = Vector3.new(-44, N3, 112),
		leste_3 = Vector3.new(36, N3, 118),
		elevador_3 = Vector3.new(-28, N3, 105),
	}
end

function Minas.planta(): { [string]: any }
	return {
		construir = Minas.construir,
		semChao = true,
		chao = Enum.Material.Ground,
		alem = { { -11, 11, -29, -22 } },
		esculpir = function(cf: CFrame, terrain: Terrain)
			T.cavar(cf * CFrame.new(0, 0, -Minas.FUNDO / 2), terrain)
		end,
	}
end

return Minas
