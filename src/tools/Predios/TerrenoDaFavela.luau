--!strict
-- O fim da ilha ao lado da favela (VOX-119, pedido do dono): a grama vai virando terra conforme
-- chega perto do morro, com mata queimada, árvore doente, lixão, esgoto a céu aberto, campinho de
-- terra, barraco caído, carcaças e um vagão velho. Do lado do mar o verde volta. Sem texto.
--
-- Tudo em coordenadas do mundo. As funções de solo são puras; as peças nascem na altura que
-- ficou no terreno.

local C = require(script.Parent.CenariosPecas)
local Kit = require(script.Parent.Kit)
local L = require(script.Parent.LixoPecas)
local MataPecas = require(script.Parent.MataPecas)
local N = require(script.Parent.SerraPecas)
local P = require(script.Parent.PrefeituraPecas)
local Praia = require(script.Parent.PraiaPecas)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Ruas = require(script.Parent.Parent.Ruas)
local Solo = require(script.Parent.SoloSolto)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local em = P.em

local T = {}

T.AREAS = {
	{ 900, 1640, -404, -232 }, -- entre o pé do morro e a Estação Leste
	{ 1196, 1640, -960, -404 }, -- o lado do mar, em cima e embaixo do barranco
	{ 1250, 1640, -232, -96 }, -- depois da curva do trilho, até o mirante
} :: { Solo.Area }

T.MORRO = { 1010, -600 } -- de onde vem a sujeira
T.QUEIMADAS = { { 1310, -328, 44 }, { 1262, -606, 58 }, { 1528, -446, 32 } } -- x, z e raio
T.POCA = { x = 1222, z = -318, rx = 23, rz = 13 }
T.VALA = { { 1196, -372 }, { 1203, -352 }, { 1214, -338 }, { 1219, -322 } }
T.CAMPO = { x = 1380, z = -404, giro = 62, meia = 30, larga = 18 }
T.TRILHAS = {
	{ { 1080, -384 }, { 1112, -362 }, { 1150, -350 }, { 1207, -346 }, { 1256, -366 }, { 1306, -388 }, { 1352, -398 } },
	{ { 1112, -362 }, { 1122, -342 }, { 1120, -330 } },
	{ { 1404, -414 }, { 1440, -434 }, { 1474, -446 }, { 1510, -466 }, { 1552, -470 } },
} :: { { { number } } }

-- Lugares das cenas: x, z e raio. As plantas ficam fora.
T.CENAS = {
	lixao = { 1121, -314, 20 },
	barraco = { 1238, -520, 13 },
	carroQueimado = { 1290, -640, 9 },
	outroQueimado = { 1334, -352, 9 },
	carcaca = { 1172, -300, 9 },
	vagao = { 1500, -556, 30 },
	sofa = { 1346, -372, 7 },
	poste = { 1262, -304, 12 },
	pneus = { 1420, -372, 6 },
	fogueira = { 1268, -470, 7 },
} :: { [string]: { number } }

local function segmento(x: number, z: number, a: { number }, b: { number }): number
	local dx, dz = b[1] - a[1], b[2] - a[2]
	local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
	return math.sqrt((x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2)
end

local function linha(x: number, z: number, pontos: { { number } }): number
	local d = math.huge
	for i = 1, #pontos - 1 do
		d = math.min(d, segmento(x, z, pontos[i], pontos[i + 1]))
	end
	return d
end

local function suave(t: number): number
	local q = math.clamp(t, 0, 1)
	return q * q * (3 - 2 * q)
end

function T.daTrilha(x: number, z: number): number
	local d = math.huge
	for _, pontos in T.TRILHAS do
		d = math.min(d, linha(x, z, pontos))
	end
	return d
end

-- Menor que 1: dentro da poça de esgoto.
function T.daPoca(x: number, z: number): number
	return math.sqrt(((x - T.POCA.x) / T.POCA.rx) ^ 2 + ((z - T.POCA.z) / T.POCA.rz) ^ 2)
end

-- Quanto falta até o campinho (negativo: dentro dele).
function T.doCampo(x: number, z: number): number
	local c = T.CAMPO
	local a = math.rad(c.giro)
	local dx, dz = x - c.x, z - c.z
	local u, v = dx * math.cos(a) + dz * math.sin(a), -dx * math.sin(a) + dz * math.cos(a)
	return math.max(math.abs(u) - c.meia, math.abs(v) - c.larga)
end

-- 0 (verde) a 1 (só terra): pior perto do morro, em manchas.
function T.degradado(x: number, z: number): number
	local longe = math.sqrt((x - T.MORRO[1]) ^ 2 + (z - T.MORRO[2]) ^ 2)
	local perto = 1 - math.clamp((longe - 170) / 430, 0, 1)
	local grande = math.noise(x / 58, z / 58, 3.7)
	local fino = math.noise(x / 15, z / 15, 8.3)
	-- some aos poucos do lado da rua, onde começa a mata da entrada da favela
	local rua = math.clamp((x - 905) / 70, 0, 1)
	return math.clamp((0.2 + perto * 0.66 + grande * 0.62 + fino * 0.34) * (0.35 + 0.65 * rua), 0, 1)
end

-- Maior que 0: queimado.
function T.queimado(x: number, z: number): number
	local melhor = -math.huge
	for _, q in T.QUEIMADAS do
		local d = math.sqrt((x - q[1]) ^ 2 + (z - q[2]) ^ 2) / q[3]
		melhor = math.max(melhor, 1 - d + math.noise(x / 17, z / 17, 5.5) * 0.7)
	end
	return melhor
end

-- Quanto o chão muda de altura e do que ele é feito.
function T.solo(x: number, z: number): (number, Enum.Material?)
	local poca = T.daPoca(x, z)
	local vala = linha(x, z, T.VALA)
	if poca < 1.5 or vala < 5 then
		local fundo = math.max(suave((1.3 - poca) / 0.6), suave((4.6 - vala) / 3.6) * 0.75)
		return -3.6 * fundo, if poca < 1.36 or vala < 4 then Enum.Material.Mud else Enum.Material.Ground
	end
	local campo = T.doCampo(x, z)
	if campo < 1 then
		return 0, Enum.Material.Mud
	end
	local trilha = T.daTrilha(x, z)
	local fino = math.noise(x / 11, z / 11, 2.2)
	local deg = T.degradado(x, z)
	local h = math.noise(x / 25, z / 25, 6.1) * 3.4 + math.noise(x / 10, z / 10, 1.4) * 1.1
	-- sulcos que a chuva abriu na terra pelada
	local sulco = math.abs(math.noise(x / 34, z / 34, 12.5))
	local rasgo = if deg > 0.55 then suave(1 - sulco / 0.05) else 0
	h -= rasgo * 2.2
	h *= suave((campo - 1) / 10) * (1 - 0.8 * suave((6 - trilha) / 4))
	for _, c in T.CENAS do
		h *= 1 - 0.75 * suave((c[3] + 4 - math.sqrt((x - c[1]) ^ 2 + (z - c[2]) ^ 2)) / 6)
	end
	if trilha < 2.6 + fino * 1.6 then
		return h - 0.3, Enum.Material.Mud
	end
	local fogo = T.queimado(x, z)
	if fogo > 0.06 then
		return h, Enum.Material.Basalt
	elseif fogo > -0.12 or rasgo > 0.35 then
		return h, if rasgo > 0.35 then Enum.Material.Mud else Enum.Material.Ground
	elseif deg > 0.6 then
		return h, if fino > 0.22 then Enum.Material.Mud else Enum.Material.Ground
	elseif deg > 0.44 then
		-- a passagem da grama para a terra, em falhas
		return h, if fino > 0.02 then Enum.Material.Ground else Enum.Material.Grass
	elseif math.noise(x / 19, z / 19, 9.9) > 0.18 then
		return h, Enum.Material.LeafyGrass
	end
	return h, Enum.Material.Grass
end

---------------------------------------------------------------------------------------------
-- Cenas

local LODO = World.verde:Lerp(World.marrom, 0.6):Lerp(World.preto, 0.35)

local function esgoto(o: Kit.Obra, mundo: Solo.Mundo, s: Random)
	local g = o:grupo("Esgoto")
	-- o cano que sai do barranco
	local boca = T.VALA[1]
	local c = g:em(CFrame.new(boca[1], 12.6, boca[2]) * CFrame.Angles(0, math.rad(-16), 0))
	c:caixa("Muro", -5, 5, -5, 5.4, -3, -1.6, C.CONCRETO, Enum.Material.Concrete)
	for _, x in { -5.4, 5.4 } do
		c:caixa("Ala", x - 0.6, x + 0.6, -5, 3.4, -2.6, 2.6, C.CONCRETO:Lerp(World.cinza, 0.25), Enum.Material.Concrete)
	end
	c:disco("Cano", 0, 1.4, -1.2, 5, 1.8, C.CONCRETO)
	c:disco("Boca", 0, 1.4, -0.26, 4, 0.08, World.preto, false)
	c:enfeite("Escorrido", -1.4, 1.4, -4.6, 0.2, -1.58, -0.1, LODO)
	-- a água parada: placas escuras em cima da lama
	local y = 12 - 1
	local p = T.POCA
	local function lamina(x: number, z: number, d: number, i: number)
		local a = g:coluna("AguaSuja", x, z, y - 0.3, y + i * 0.012, d, LODO:Lerp(World.verde, i % 3 * 0.05), false)
		a.Reflectance = 0.04
	end
	for i, q in { { 0, 0, 24 }, { -10, 1, 18 }, { 10, -1, 18 }, { -3, -4, 14 }, { 5, 4, 14 } } do
		lamina(p.x + q[1], p.z + q[2], q[3], i)
	end
	for i = 1, #T.VALA - 1 do
		local a, b = T.VALA[i], T.VALA[i + 1]
		for k = 0, 3 do
			lamina(a[1] + (b[1] - a[1]) * k / 4, a[2] + (b[2] - a[2]) * k / 4, 6.4, i * 4 + k)
		end
	end
	-- espuma, garrafa e pneu boiando
	for i = 1, 12 do
		local a, r = i * 2.4, s:NextNumber(0.2, 0.8)
		local x, z = p.x + math.cos(a) * r * p.rx * 0.8, p.z + math.sin(a) * r * p.rz * 0.8
		if i % 3 == 0 then
			g:coluna("Espuma", x, z, y, y + 0.12, s:NextNumber(0.8, 2), World.betula:Lerp(World.cinza, 0.3), false)
		else
			L.miudo(g:em(CFrame.new(x, y, z)), s)
		end
	end
	L.pneu(g:em(CFrame.new(p.x + 9, y - 0.2, p.z + 3)))
	for i = 1, 9 do
		local a = i * 0.7
		local x, z = p.x + math.cos(a) * p.rx * 1.2, p.z + math.sin(a) * p.rz * 1.25
		if i % 3 ~= 0 then
			MataPecas.taboa(g:em(CFrame.new(x, mundo.altura(x, z), z)), s)
		end
	end
	-- a tábua por onde se atravessa a vala
	local t = g:em(CFrame.new(1208, 12.5, -346.4) * CFrame.Angles(0, math.rad(8), 0))
	for i = 0, 2 do
		t:caixa(
			"Tabua",
			-7.4,
			7.4,
			-0.3,
			0,
			-1.7 + i * 1.15,
			-0.65 + i * 1.15,
			C.TABUA:Lerp(World.cinza, i * 0.2),
			Enum.Material.WoodPlanks
		)
	end
end

local function campinho(o: Kit.Obra, mundo: Solo.Mundo, s: Random)
	local g = o:grupo("Campinho")
	local c = T.CAMPO
	local f = g:em(CFrame.new(c.x, mundo.planta(c.x, c.z), c.z) * CFrame.Angles(0, -math.rad(c.giro), 0))
	for _, l in { -1, 1 } do
		-- o gol abre para fora do campo
		C.trave(em(f, l * (c.meia - 1), 0, 0, if l == 1 then 90 else -90))
	end
	-- a cal, já apagada
	local cal = World.quartzo:Lerp(World.betula, 0.35)
	for i = 0, 13 do
		if s:NextNumber() < 0.7 then
			local x = -c.meia + 2 + i * 4.2
			for _, z in { -c.larga + 1, c.larga - 1 } do
				f:enfeite("Cal", x, x + s:NextNumber(1.6, 3.6), -0.2, 0.07, z - 0.18, z + 0.18, cal)
			end
		end
	end
	for i = 0, 7 do
		if i ~= 3 then
			f:enfeite("Cal", -0.18, 0.18, -0.2, 0.07, -c.larga + 2 + i * 4.2, -c.larga + 4.6 + i * 4.2, cal)
		end
	end
	Praia.bola(em(f, 7, 0, 3), 1.5, World.quartzo)
	-- o banco dos reservas: tábua em cima de dois pneus
	local b = em(f, 4, 0, -c.larga - 4)
	for _, x in { -3.4, 3.4 } do
		L.pneu(em(b, x, 0, 0))
		L.pneu(em(b, x, 0.86, 0))
	end
	b:caixa("Banco", -5, 5, 1.62, 1.85, -0.8, 0.8, C.TABUA, Enum.Material.WoodPlanks)
end

local function cercas(o: Kit.Obra, mundo: Solo.Mundo, s: Random)
	local g = o:grupo("CercaDaLinha")
	local rede = Ruas.montar(Ruas.chaoDaIlha())
	local trem = rede.trem
	if not trem then
		return
	end
	local antes: Vector3? = nil
	for i = 1, #trem.am, 7 do
		local p, q = trem.am[i], trem.am[math.min(i + 1, #trem.am)]
		local d = Vector3.new(q.x - p.x, 0, q.z - p.z)
		if p.x < 1300 or p.z > -272 or p.z < -650 or d.Magnitude < 0.01 then
			antes = nil
			continue
		end
		-- para dentro da curva
		local n = Vector3.new(d.Z, 0, -d.X).Unit
		if n:Dot(Vector3.new(1250 - p.x, 0, -480 - p.z)) < 0 then
			n = -n
		end
		local a = Vector3.new(p.x, 0, p.z) + n * 15
		if antes and T.daTrilha(a.X, a.Z) > 12 and s:NextNumber() < 0.86 then
			C.cercaVelha(g, antes, a, mundo.altura, s)
		end
		antes = a
	end
end

local function cenas(o: Kit.Obra, mundo: Solo.Mundo, s: Random)
	local g = o:grupo("Cenas")
	local function no(nome: string, graus: number): Kit.Obra
		local c = T.CENAS[nome]
		return Solo.pousar(g, mundo, c[1], c[2], graus, 0.1)
	end
	local lixo = no("lixao", 20)
	C.lixao(lixo, 14, s)
	C.fumaca(em(lixo, -4, 3.2, 3), 9)
	for i, q in { { 1, 4.6, 0 }, { 8, 2, 4 }, { -8, 1.2, -6 }, { 13, 0, -9 }, { -14, 0, 8 } } do
		C.urubu(em(lixo, q[1], q[2], q[3], i * 70), i == 2)
	end
	C.barracoCaido(no("barraco", 200), s)
	C.carcaca(no("carroQueimado", 35), "aurora", true)
	C.carcaca(no("outroQueimado", 280), "serrano", true)
	C.carcaca(no("carcaca", 118), "pixel", false)
	local v = T.CENAS.vagao
	local vagao = Solo.pousar(g, mundo, v[1], v[2], 68, 0.2)
	C.vagao(vagao, s)
	C.urubu(em(vagao, 6, 13.2, 0, 40), false)
	local sofa = no("sofa", 150)
	C.sofaVelho(sofa)
	L.tambor(em(sofa, 1, 0, -5.4), true)
	C.posteCaido(no("poste", 25))
	C.pneus(no("pneus", 0), s)
	-- fogueira apagada no alto, de frente para a vista
	local f = no("fogueira", 0)
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2
		MataPecas.pedrinha(em(f, math.cos(a) * 2, 0, math.sin(a) * 2), 0.6, s)
	end
	f:coluna("Cinza", 0, 0, -0.4, 0.16, 3.2, C.CINZA, false)
	MataPecas.toco(em(f, 4.6, 0, 1), 1.8, s)
	MataPecas.toco(em(f, -3.6, 0, 3.4), 1.6, s)
	for _, q in
		{ { 1160, -326, "geladeira", 40 }, { 1244, -346, "maquina", 100 }, { 1402, -350, "fogao", 10 } } :: { { any } }
	do
		C.eletrodomestico(Solo.pousar(g, mundo, q[1], q[2], q[4], 0.1), q[3])
	end
	-- o barco que ninguém buscou, na areia
	local x = 1500
	while mundo.planta(x, -334) > 7 and x < 1640 do
		x += 3
	end
	local b = Solo.pousar(g, mundo, x, -334, 60, 0.7)
	Praia.barco(b:em(CFrame.Angles(0, 0, math.rad(14))), World.azul:Lerp(World.cinza, 0.65), C.FERRUGEM)
end

---------------------------------------------------------------------------------------------
-- Vegetação

local function planta(c: Kit.Obra, x: number, z: number, s: Random, cabe: boolean, ocupados: Solo.Ocupados)
	local fogo, deg = T.queimado(x, z), T.degradado(x, z)
	local k = s:NextNumber()
	local function arvore(r: number)
		table.insert(ocupados, { x, z, r })
	end
	if fogo > 0 then
		if k < 0.42 and cabe then
			C.queimada(c, s:NextNumber(10, 21), s)
			arvore(3)
		elseif k < 0.52 then
			N.galhos(c, s)
		elseif k < 0.6 then
			MataPecas.toco(c, s:NextNumber(1.2, 2), s)
		elseif k < 0.68 then
			C.palha(c, s:NextNumber(1, 1.8), s)
		elseif k < 0.74 and fogo < 0.3 then
			MataPecas.capim(c, 1.6, s) -- o verde que já volta
		end
	elseif deg > 0.58 then
		if k < 0.12 and cabe then
			MataPecas.seca(c, s:NextNumber(9, 16), s)
			arvore(3)
		elseif k < 0.24 and cabe then
			C.doente(c, s:NextNumber(10, 17), s)
			arvore(3.4)
		elseif k < 0.42 then
			C.palha(c, s:NextNumber(1.4, 2.8), s)
		elseif k < 0.48 then
			C.cupinzeiro(c, s)
		elseif k < 0.53 then
			L.saco(c, s)
			L.saco(em(c, 1.9, 0, 0.8), s)
		elseif k < 0.62 then
			L.miudo(c, s)
			L.miudo(em(c, 1.4, 0, -1.1), s)
		elseif k < 0.65 then
			L.pneu(c, k < 0.63)
		elseif k < 0.68 then
			L.entulho(c, s:NextNumber(1.8, 2.8), s)
		elseif k < 0.74 then
			MataPecas.pedrinha(c, s:NextNumber(0.5, 1.4), s)
		elseif k < 0.78 then
			MataPecas.toco(c, s:NextNumber(1.2, 2), s)
		end
	elseif deg > 0.36 then
		if k < 0.2 and cabe then
			C.doente(c, s:NextNumber(11, 18), s)
			arvore(3.6)
		elseif k < 0.42 and cabe then
			MataPecas.arvore(c, s:NextNumber(11, 17), s:NextNumber(7, 10), s)
			arvore(4.4)
		elseif k < 0.56 then
			C.palha(c, s:NextNumber(1.6, 3), s)
		elseif k < 0.68 then
			MataPecas.arbusto(c, s:NextNumber(1.2, 2.2), s)
		elseif k < 0.76 then
			MataPecas.capim(c, s:NextNumber(1.6, 2.6), s)
		elseif k < 0.8 then
			L.miudo(c, s)
		elseif k < 0.84 then
			N.rochedo(c, s:NextNumber(1, 2.4), s)
		end
	else
		if k < 0.46 and cabe then
			MataPecas.arvore(c, s:NextNumber(13, 21), s:NextNumber(9, 13), s)
			arvore(5)
		elseif k < 0.66 then
			MataPecas.arbusto(c, s:NextNumber(1.4, 2.8), s)
		elseif k < 0.82 then
			MataPecas.capim(c, s:NextNumber(1.8, 3), s)
		elseif k < 0.88 then
			MataPecas.flores(c, s)
		elseif k < 0.94 then
			N.rochedo(c, s:NextNumber(1.2, 2.8), s)
		end
	end
end

function T.construir(modelo: Model, _cf: CFrame)
	local mundo = Solo.mundo(modelo)
	for _, area in T.AREAS do
		Solo.modelar(mundo, area, Solo.mascara(mundo, area), T.solo)
	end
	local o = Kit.nova(modelo, CFrame.identity)
	local s = Random.new(1193)
	esgoto(o, mundo, s)
	campinho(o, mundo, s)
	cenas(o, mundo, s)
	cercas(o, mundo, s)
	local ocupados: Solo.Ocupados = {}
	for _, c in T.CENAS do
		table.insert(ocupados, c)
	end
	for i, area in T.AREAS do
		local g = o:grupo("Mato" .. i)
		Solo.espalhar(mundo, area, 13, s, ocupados, function(x, z)
			if
				T.doCampo(x, z) < 4
				or T.daPoca(x, z) < 1.35
				or T.daTrilha(x, z) < 3.4
				or segmento(x, z, T.VALA[1], T.VALA[4]) < 7
			then
				return
			end
			local cabe = mundo.livre(x, z, 4.5) and Solo.vago(ocupados, x, z, 4)
			planta(Solo.pousar(g, mundo, x, z, s:NextNumber(0, 360), 0.3), x, z, s, cabe, ocupados)
		end)
	end
end

function T.planta(): { [string]: any }
	return { construir = T.construir, semChao = true, natural = true, altura = 12 }
end

return T
