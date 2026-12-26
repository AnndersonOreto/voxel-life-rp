--!strict
-- Os cenários no lugar das últimas fachadas (VOX-119, pedido do dono): mata irregular com casas
-- de tijolo em obra, ruínas, sucata e o que uma cidade larga nos cantos. Nada disto é prédio,
-- comércio, parque nem ponto de interesse, e nada tem texto.
--
-- Cada trecho da cidade é um lote-área com o seu modelo. Tudo em coordenadas do mundo.

local C = require(script.Parent.CenariosPecas)
local Folhagem = require(script.Parent.PracaPecas)
local I = require(script.Parent.IndustriaPecas)
local Kit = require(script.Parent.Kit)
local L = require(script.Parent.LixoPecas)
local MataPecas = require(script.Parent.MataPecas)
local N = require(script.Parent.SerraPecas)
local P = require(script.Parent.PrefeituraPecas)
local Praia = require(script.Parent.PraiaPecas)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Solo = require(script.Parent.SoloSolto)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local em = P.em

local X = {}

export type Cena = {
	peca: string,
	x: number,
	z: number,
	giro: number, -- para onde a frente olha (0 norte, 90 leste)
	raio: number,
}
export type Trecho = {
	areas: { { number } }, -- x0, x1, z0, z1, passo da grade
	lixo: number, -- 0 (só mata) a 1
	coqueiros: boolean?,
	pinheiros: boolean?,
	cenas: { Cena },
	lagoa: { x: number, z: number, rx: number, rz: number }?,
	semente: number,
}

local function cena(peca: string, x: number, z: number, giro: number, raio: number): Cena
	return { peca = peca, x = x, z = z, giro = giro, raio = raio }
end

X.TRECHOS = {
	["cenario-costa-sul"] = {
		areas = { { -215, 345, 128, 372, 14 } },
		lixo = 0.06,
		coqueiros = true,
		semente = 41,
		cenas = {
			cena("ruinaDePedra", -26, 266, 2, 25),
			cena("poco", 132, 252, 0, 6),
			cena("restosDoPorto", -188, 240, 300, 15),
			cena("trapiche", -40, 336, 135, 7),
		},
	},
	["cenario-campo-do-viaduto"] = {
		areas = { { -690, -225, 60, 345, 15 } },
		lixo = 0.05,
		semente = 42,
		cenas = {
			cena("torres", -520, 96, 20, 10),
			cena("torre", -604, 262, 20, 10),
			cena("muro", -536, 336, 146, 14),
			cena("manilhas", -374, 183, 40, 11),
		},
	},
	["cenario-rotatoria"] = {
		areas = { { -880, -640, 340, 480, 13 }, { -770, -560, 480, 745, 15 } },
		lixo = 0.12,
		semente = 43,
		cenas = { cena("entulho", -822, 380, 33, 11) },
	},
	["cenario-norte"] = {
		areas = { { -636, -310, -446, -225, 13 } },
		lixo = 0.16,
		pinheiros = true,
		semente = 44,
		cenas = {
			cena("fabrica", -412, -404, 166, 34),
			cena("onibus", -512, -296, 24, 18),
			cena("muro", -500, -390, 150, 15),
		},
	},
	["cenario-entrada-da-favela"] = {
		areas = { { 640, 930, -620, -240, 13 } },
		lixo = 0.34,
		semente = 45,
		cenas = {
			cena("casaQueimada", 818, -404, 317, 21),
			cena("comodo", 688, -545, 137, 17),
			cena("carcaca", 738, -356, 300, 9),
			cena("pneus", 712, -316, 0, 7),
		},
	},
	["cenario-costa-leste"] = {
		areas = { { 930, 1420, -80, 480, 15 } },
		lixo = 0.05,
		coqueiros = true,
		semente = 46,
		lagoa = { x = 1192, z = 66, rx = 27, rz = 18 },
		cenas = {
			cena("sobrado", 1053, 92, 220, 25),
			cena("muro", 1228, 232, 220, 14),
			cena("manilhas", 1104, 118, 250, 11),
		},
	},
	["cenario-ruas-das-casas"] = {
		areas = { { 836, 1130, 60, 330, 13 }, { 560, 820, 110, 430, 14 }, { 880, 1270, 330, 660, 14 } },
		lixo = 0.05,
		semente = 47,
		cenas = {
			cena("casaFundacao", 911, 149, 41, 23),
			cena("casaDeTijolo", 1011, 236, 40, 25),
			cena("fundacaoVelha", 1084, 296, 40, 19),
			cena("tijolos", 864, 97, 40, 12),
		},
	},
} :: { [string]: Trecho }

-- Menor que 1: dentro da lagoa do trecho.
function X.daLagoa(t: Trecho, x: number, z: number): number
	local q = t.lagoa
	if not q then
		return math.huge
	end
	local torto = 1 + math.noise(math.atan2(z - q.z, x - q.x) * 1.3, t.semente, 0.5) * 0.35
	return math.sqrt(((x - q.x) / q.rx) ^ 2 + ((z - q.z) / q.rz) ^ 2) / torto
end

X.AGUA = 10.6 -- nível da lagoa

-- Quanto falta até a cena mais perto (negativo: em cima dela).
function X.daCena(t: Trecho, x: number, z: number): number
	local d = math.huge
	for _, c in t.cenas do
		d = math.min(d, math.sqrt((x - c.x) ^ 2 + (z - c.z) ^ 2) - c.raio)
	end
	return d
end

local function suave(t: number): number
	local q = math.clamp(t, 0, 1)
	return q * q * (3 - 2 * q)
end

function X.solo(t: Trecho, x: number, z: number): (number, Enum.Material?, number?)
	local lagoa = X.daLagoa(t, x, z)
	local fino = math.noise(x / 12, z / 12, t.semente * 0.31)
	if lagoa < 1.35 then
		return -5.5 * suave((1.3 - lagoa) / 0.6), if lagoa < 1.2 then Enum.Material.Mud else Enum.Material.Grass, X.AGUA
	end
	local s = t.semente * 0.17
	local h = math.noise(x / 27, z / 27, s) * 3.6 + math.noise(x / 11, z / 11, s + 4) * 1.1
	local cenaPerto = X.daCena(t, x, z)
	h *= suave((cenaPerto + 1) / 9) * suave((lagoa - 1.3) / 0.6)
	if cenaPerto < 1 + fino * 9 then
		return h, Enum.Material.Ground -- terra mexida em volta da obra
	end
	local falha = math.noise(x / 23, z / 23, s + 8) + fino * 0.35
	if falha > 0.4 - t.lixo * 0.7 then
		return h, Enum.Material.Ground
	elseif falha < -0.2 then
		return h, Enum.Material.LeafyGrass
	end
	return h, Enum.Material.Grass
end

---------------------------------------------------------------------------------------------
-- Cenas

type Fazer = (o: Kit.Obra, s: Random, mundo: Solo.Mundo, c: Cena, trecho: Trecho) -> ()

local FAZER: { [string]: Fazer } = {
	casaFundacao = C.casaFundacao :: any,
	casaDeTijolo = C.casaDeTijolo :: any,
	sobrado = C.sobrado :: any,
	comodo = C.comodo :: any,
	casaQueimada = C.casaQueimada :: any,
	fabrica = C.fabrica :: any,
	ruinaDePedra = C.ruinaDePedra :: any,
	fundacaoVelha = C.fundacaoVelha :: any,
	poco = C.poco :: any,
	pneus = C.pneus :: any,
	onibus = C.onibus :: any,
	manilhas = function(o, s)
		C.manilhas(o)
		MataPecas.capim(em(o, -8, 0, 2), 2.8, s)
		MataPecas.arbusto(em(o, 2, 0, 6), 2, s)
	end,
	muro = function(o, s)
		C.muro(o, 25, s)
	end,
	carcaca = function(o)
		C.carcaca(o, "rancho", false)
	end,
	tijolos = function(o, s)
		C.tijolos(o, 7, 5, 3)
		C.tijolos(em(o, -5, 0, 5, 80), 5, 3, 1)
		C.areia(em(o, 6, 0, 6), 3.4, World.arenito)
		L.palete(em(o, -7, 0, -3, 12))
		L.entulho(em(o, 1, 0, 9), 2.4, s)
	end,
	entulho = function(o, s)
		L.entulho(o, 4.4, s)
		L.entulho(em(o, 6, 0, 3, 50), 3, s)
		C.pneus(em(o, -6, 0, 4), s)
		L.manilha(em(o, 0, 3.2, -8, 20))
		L.palete(em(o, -4, 0, -5, 40))
	end,
	restosDoPorto = function(o, s)
		I.conteiner(em(o, -4, -0.6, 2, 12):em(CFrame.Angles(0, 0, math.rad(3))), C.FERRUGEM, true)
		I.conteiner(em(o, 7, -0.4, -1, -24), World.verde:Lerp(World.cinza, 0.6):Lerp(C.FERRUGEM, 0.3), false)
		C.pneus(em(o, 0, 0, -11), s)
		L.tambor(em(o, -7, 0, -11, 30), false)
		L.tambor(em(o, -9.4, 0, -10, 70), false)
	end,
	trapiche = function(o, s, mundo, c)
		-- começa onde a areia chega perto da água
		local a = math.rad(c.giro)
		local x, z = c.x, c.z
		while mundo.planta(x, z) > 5 do
			x += math.sin(a) * 2
			z -= math.cos(a) * 2
		end
		local w = Kit.nova(o.pai, CFrame.new(x, 4.6, z) * CFrame.Angles(0, -a, 0))
		C.trapiche(w, 52, s)
		local b = Solo.pousar(Kit.nova(o.pai, CFrame.identity), mundo, x - 14, z - 4, 70, 0.6)
		Praia.barco(b:em(CFrame.Angles(0, 0, math.rad(-12))), World.quartzo:Lerp(World.cinza, 0.4), C.FERRUGEM)
	end,
	torre = function() end, -- a outra ponta de "torres"
	torres = function(o, _, mundo, c, trecho)
		local pontas: { { Vector3 } } = {}
		for _, q in trecho.cenas do
			if q == c or q.peca == "torre" then
				local w = Solo.pousar(Kit.nova(o.pai, CFrame.identity), mundo, q.x, q.z, q.giro - 90, 0)
				table.insert(pontas, C.torre(w, 52))
			end
		end
		for i, a in pontas[1] do
			C.cabo(Kit.nova(o.pai, CFrame.identity), a, pontas[2][i], 7)
		end
	end,
}
X.PECAS = FAZER

---------------------------------------------------------------------------------------------
-- Vegetação

local COPAS = { World.folha, World.folha:Lerp(World.verde, 0.5), World.verde, World.lima:Lerp(World.folha, 0.6) }

local function mato(c: Kit.Obra, s: Random)
	local k = s:NextInteger(1, 9)
	if k <= 3 then
		MataPecas.arbusto(c, s:NextNumber(1.3, 2.7), s)
	elseif k <= 5 then
		MataPecas.capim(c, s:NextNumber(1.6, 3), s)
	elseif k == 6 then
		MataPecas.flores(c, s)
	elseif k == 7 then
		N.samambaia(c, s)
	elseif k == 8 then
		N.galhos(c, s)
	else
		MataPecas.pedrinha(c, s:NextNumber(0.5, 1.3), s)
	end
end

local function lixo(c: Kit.Obra, s: Random)
	local k = s:NextInteger(1, 7)
	if k == 1 then
		L.saco(c, s)
		L.saco(em(c, 1.9, 0, 0.6), s)
	elseif k == 2 then
		L.pneu(c, s:NextNumber() < 0.4)
	elseif k == 3 then
		L.entulho(c, s:NextNumber(1.8, 2.8), s)
	elseif k == 4 then
		L.papelao(c, s)
	elseif k == 5 then
		L.tambor(c, false)
	else
		L.miudo(c, s)
		L.miudo(em(c, -1.2, 0, 1), s)
	end
end

local function arvore(c: Kit.Obra, t: Trecho, y: number, s: Random): number
	if t.coqueiros and y < 12.6 and s:NextNumber() < 0.3 then
		Praia.coqueiro(c, s:NextNumber(15, 22), s:NextNumber(1, 4))
		return 4
	elseif t.pinheiros and s:NextNumber() < 0.4 then
		local alto = s:NextNumber(15, 24)
		Folhagem.pinheiro(c, alto, alto * 0.24, s:NextInteger(1, 3))
		return 4
	end
	local k = s:NextNumber()
	if k < 0.05 + t.lixo * 0.5 then
		C.doente(c, s:NextNumber(10, 15), s)
		return 3.6
	elseif k < 0.1 + t.lixo * 0.5 then
		N.partida(c, s:NextNumber(12, 18), s)
		return 5
	elseif k < 0.4 then
		Folhagem.frondosa(c, s:NextNumber(12, 19), s:NextNumber(8, 12), COPAS[s:NextInteger(1, #COPAS)])
		return 5
	end
	MataPecas.arvore(c, s:NextNumber(12, 20), s:NextNumber(8, 13), s)
	return 5
end

local function construir(t: Trecho, modelo: Model)
	local mundo = Solo.mundo(modelo)
	for _, r in t.areas do
		Solo.modelar(mundo, r, Solo.mascara(mundo, r), function(x, z)
			return X.solo(t, x, z)
		end)
	end
	local o = Kit.nova(modelo, CFrame.identity)
	local s = Random.new(1194 + t.semente)
	local ocupados: Solo.Ocupados = {}
	local g = o:grupo("Cenas")
	for _, c in t.cenas do
		FAZER[c.peca](Solo.pousar(g, mundo, c.x, c.z, c.giro, 0.1), s, mundo, c, t)
		table.insert(ocupados, { c.x, c.z, c.raio })
	end
	local lagoa = t.lagoa
	if lagoa then
		local b = o:grupo("Lagoa")
		for i = 1, 26 do
			local a = i / 26 * math.pi * 2 + s:NextNumber(-0.1, 0.1)
			local d = 6
			local function ponto(q: number): (number, number)
				return lagoa.x + math.cos(a) * q, lagoa.z + math.sin(a) * q
			end
			while X.daLagoa(t, ponto(d)) < 1.12 do
				d += 0.5
			end
			local x, z = ponto(d + s:NextNumber(0, 2))
			local c = Solo.pousar(b, mundo, x, z, i * 40, 0.3)
			local k = i % 5
			if k == 0 then
				N.rochedo(c, s:NextNumber(1, 2.2), s)
			elseif k == 1 then
				N.samambaia(c, s)
			else
				MataPecas.taboa(c, s)
			end
			if i % 6 == 0 then
				local u, v = ponto(d * 0.62)
				N.ninfeia(b:em(CFrame.new(u, X.AGUA + 0.05, v)), s)
			end
		end
	end
	for i, r in t.areas do
		local m = o:grupo("Mata" .. i)
		Solo.espalhar(mundo, r, r[5], s, ocupados, function(x, z)
			if X.daLagoa(t, x, z) < 1.3 then
				return
			end
			local y = mundo.altura(x, z)
			local c = Solo.pousar(m, mundo, x, z, s:NextNumber(0, 360), 0.3)
			local mancha = math.noise(x / 42, z / 42, t.semente * 0.7)
			local sorte = s:NextNumber()
			if sorte < t.lixo * 0.6 then
				lixo(c, s)
			elseif mancha > -0.12 and sorte < 0.66 and mundo.livre(x, z, 6) and Solo.vago(ocupados, x, z, 5) then
				table.insert(ocupados, { x, z, arvore(c, t, y, s) })
			elseif sorte < 0.88 then
				mato(c, s)
			end
		end)
	end
end

-- Plantas dos lotes-área, por id.
function X.plantas(): { [string]: any }
	local lista = {}
	for id, t in X.TRECHOS do
		lista[id] = {
			construir = function(modelo: Model, _cf: CFrame)
				construir(t, modelo)
			end,
			semChao = true,
			natural = true,
			altura = 12,
		}
	end
	return lista
end

return X
