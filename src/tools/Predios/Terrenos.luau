--!strict
-- Os 15 terrenos à venda da Rua do Retorno (VOX-30): nada construído, só o mato, a terra batida
-- da entrada, a placa de "Vende-se" com o número e a cerca de madeira em todas as divisas.
-- Nenhum é igual ao outro (FICHAS). As medidas dos lotes estão em Lotes/RuaDoRetorno.
--
-- Nada no chão mostra onde a casa vai: a área em que ela cabe é só um ponto invisível.
--
-- Cada terreno tem dois pontos: `terreno`, na placa (terreno-1-terreno-1 é o id da propriedade),
-- com `tamanho` e `vagas`; e `area_de_construcao`, no meio da área e virado para a rua, com
-- `largura` e `fundo`. O grupo "AVenda" (a placa e o mato de dentro da área) é o que some quando
-- alguém compra; a cerca e o resto ficam.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Andar = require(script.Parent.Andar)
local J = require(script.Parent.MansaoJardim)
local Kit = require(script.Parent.Kit)
local LixoPecas = require(script.Parent.LixoPecas)
local Mansoes = require(script.Parent.Mansoes)
local Mata = require(script.Parent.MataPecas)
local Parcela = require(script.Parent.Parent.Lotes.Parcela)
local RuaDoRetorno = require(script.Parent.Parent.Lotes.RuaDoRetorno)
local Ruas = require(script.Parent.Parent.Ruas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local LENHO = Enum.Material.Wood
local TABUA = Enum.Material.WoodPlanks

local Terrenos = {}

Terrenos.CHAO = -0.35 -- o gramado, contado da calçada
Terrenos.RECUO = { frente = 9, lado = 4, fundos = 6 } -- da divisa até a área de construção

export type Area = { x0: number, x1: number, z0: number, z1: number }
-- `u`: de uma divisa (-1) à outra (1); `v`: da calçada (0) aos fundos (1)
type Extra = { any }
type Ficha = {
	entrada: number, -- x do meio da entrada de terra batida
	placa: number, -- x da placa
	estilo: string, -- postes, forca ou cavalete
	cor: string, -- da placa
	cerca: string, -- ripas, tres ou xis
	terra: number, -- quanto chão pelado e quanto mato alto (0 a 1)
	mato: number,
	extras: { Extra },
}

Terrenos.FICHAS = {
	["terreno-1"] = {
		entrada = 8,
		placa = -7,
		estilo = "postes",
		cor = "vermelha",
		cerca = "ripas",
		terra = 0.3,
		mato = 0.4,
		extras = { { "arvore", "oliveira", -0.7, 0.9 }, { "toco", 0.55, 0.62 }, { "touceira", 0.8, 0.94 } },
	},
	["terreno-2"] = {
		entrada = -6,
		placa = 6,
		estilo = "forca",
		cor = "verde",
		cerca = "ripas",
		terra = 0.55,
		mato = 0.2,
		extras = { { "pedras", 0.6, 0.85 }, { "touceira", -0.6, 0.93 }, { "flores", 0.2, 0.95 } },
	},
	["terreno-3"] = {
		entrada = 9,
		placa = -5,
		estilo = "cavalete",
		cor = "amarela",
		cerca = "tres",
		terra = 0.2,
		mato = 0.7,
		extras = { { "tombada", 0.1, 0.55 }, { "arvore", "copada", 0.75, 0.91 }, { "flores", -0.5, 0.5 } },
	},
	["terreno-4"] = {
		entrada = 7,
		placa = -7,
		estilo = "postes",
		cor = "verde",
		cerca = "ripas",
		terra = 0.45,
		mato = 0.35,
		extras = { { "arbustos", -0.8, 0.9 }, { "pedras", 0.1, 0.92 }, { "pneu", 0.7, 0.35 } },
	},
	["terreno-5"] = {
		entrada = -9,
		placa = 3,
		estilo = "forca",
		cor = "vermelha",
		cerca = "xis",
		terra = 0.3,
		mato = 0.5,
		extras = { { "arvore", "bordo", -0.75, 0.9 }, { "toco", -0.2, 0.45 }, { "touceira", 0.85, 0.6 } },
	},
	["terreno-6"] = {
		entrada = 8,
		placa = -6,
		estilo = "cavalete",
		cor = "verde",
		cerca = "ripas",
		terra = 0.6,
		mato = 0.15,
		extras = { { "pedras", -0.7, 0.6 }, { "flores", 0.6, 0.93 }, { "arbustos", 0.1, 0.94 } },
	},
	["terreno-7"] = {
		entrada = -9,
		placa = 9,
		estilo = "forca",
		cor = "verde",
		cerca = "tres",
		terra = 0.35,
		mato = 0.35,
		extras = {
			{ "arvore", "bordo", 0.8, 0.92 },
			{ "pedras", -0.75, 0.9 },
			{ "tombada", 0.45, 0.7 },
			{ "flores", 0.1, 0.93 },
		},
	},
	["terreno-8"] = {
		entrada = -25,
		placa = -11,
		estilo = "postes",
		cor = "vermelha",
		cerca = "ripas",
		terra = 0.3,
		mato = 0.4,
		extras = {
			{ "arvore", "copada", 0.85, 0.35 },
			{ "arvore", "oliveira", 0.85, 0.94 },
			{ "pedras", 0.5, 0.2 },
			{ "flores", 0.6, 0.28 },
			{ "toco", 0.2, 0.75 },
			{ "touceira", 0.7, 0.12 },
		},
	},
	["terreno-9"] = {
		entrada = 25,
		placa = 11,
		estilo = "forca",
		cor = "amarela",
		cerca = "xis",
		terra = 0.45,
		mato = 0.3,
		extras = {
			{ "arvore", "oliveira", -0.85, 0.94 },
			{ "arvore", "cerejeira", -0.8, 0.22 },
			{ "seca", -0.35, 0.18 },
			{ "pedras", -0.6, 0.6 },
			{ "touceira", -0.5, 0.1 },
			{ "flores", 0.2, 0.8 },
		},
	},
	["terreno-10"] = {
		entrada = 9,
		placa = -5,
		estilo = "cavalete",
		cor = "vermelha",
		cerca = "ripas",
		terra = 0.2,
		mato = 0.6,
		extras = {
			{ "arvore", "copada", -0.8, 0.92 },
			{ "flores", 0.4, 0.6 },
			{ "arbustos", 0.75, 0.93 },
			{ "pedras", -0.75, 0.25 },
		},
	},
	["terreno-11"] = {
		entrada = 7,
		placa = -6,
		estilo = "postes",
		cor = "verde",
		cerca = "tres",
		terra = 0.5,
		mato = 0.25,
		extras = {
			{ "arvore", "cerejeira", 0.8, 0.9 },
			{ "pedras", -0.8, 0.88 },
			{ "toco", 0.5, 0.4 },
			{ "touceira", 0, 0.94 },
		},
	},
	["terreno-12"] = {
		entrada = -7,
		placa = 6,
		estilo = "forca",
		cor = "amarela",
		cerca = "ripas",
		terra = 0.25,
		mato = 0.5,
		extras = {
			{ "arvore", "copada", 0.8, 0.9 },
			{ "arvore", "oliveira", -0.75, 0.92 },
			{ "toco", -0.35, 0.5 },
			{ "flores", 0.3, 0.7 },
		},
	},
	["terreno-13"] = {
		entrada = 0,
		placa = -11,
		estilo = "forca",
		cor = "vermelha",
		cerca = "xis",
		terra = 0.3,
		mato = 0.55,
		extras = { { "arvore", "copada", 0.3, 0.86 }, { "arbustos", 0.88, 0.3 }, { "pedras", -0.85, 0.25 } },
	},
	["terreno-14"] = {
		entrada = -9,
		placa = 4,
		estilo = "cavalete",
		cor = "amarela",
		cerca = "ripas",
		terra = 0.4,
		mato = 0.4,
		extras = { { "tombada", 0.2, 0.6 }, { "arvore", "bordo", -0.8, 0.9 }, { "flores", 0.7, 0.92 } },
	},
	["terreno-15"] = {
		entrada = 10,
		placa = -6,
		estilo = "postes",
		cor = "vermelha",
		cerca = "tres",
		terra = 0.55,
		mato = 0.2,
		extras = {
			{ "arvore", "oliveira", 0.8, 0.9 },
			{ "pedras", -0.5, 0.45 },
			{ "touceira", -0.85, 0.7 },
			{ "pneu", 0.1, 0.9 },
		},
	},
} :: { [string]: Ficha }

export type Contexto = { via: Ruas.Via, parcelas: { [string]: Parcela.Parcela } }

local guardado: Contexto? = nil

function Terrenos.contexto(): Contexto
	if guardado then
		return guardado
	end
	local via: Ruas.Via? = nil
	for _, v in Mansoes.contexto().vias do
		if v.nome == RuaDoRetorno.VIA then
			via = v
		end
	end
	assert(via, "a Rua do Retorno sumiu do traçado")
	local parcelas = {}
	for _, t in RuaDoRetorno.TERRENOS do
		parcelas[t.id] = Parcela.doTerreno(via, t)
	end
	local ctx: Contexto = { via = via, parcelas = parcelas }
	guardado = ctx
	return ctx
end

-- A área de construção: o maior retângulo do terreno, descontados os recuos.
function Terrenos.area(id: string): Area
	local p = Terrenos.contexto().parcelas[id]
	local r = Terrenos.RECUO
	local z0 = p.z0 + r.frente
	local melhor: Area = { x0 = 0, x1 = 0, z0 = z0, z1 = z0 }
	local maior = 0
	for z1 = z0 + 10, math.min(p.esq[2][2], p.dir[2][2]) - r.fundos do
		local a, b = Parcela.divisas(p, z0)
		local c, d = Parcela.divisas(p, z1)
		local x0, x1 = math.ceil(math.max(a, c) + r.lado), math.floor(math.min(b, d) - r.lado)
		if (x1 - x0) * (z1 - z0) > maior then
			maior = (x1 - x0) * (z1 - z0)
			melhor = { x0 = x0, x1 = x1, z0 = z0, z1 = z1 }
		end
	end
	return melhor
end

local function semente(id: string): number
	return 900 + (tonumber(string.match(id, "%d+$")) or 0) * 37
end

-- Aonde não se chega a pé saindo da calçada (com o terreno já gerado no Workspace).
function Terrenos.andar(id: string): { string }
	local p = Terrenos.contexto().parcelas[id]
	local f = Terrenos.FICHAS[id]
	local a = Terrenos.area(id)
	local y = Terrenos.CHAO
	return Andar.perdidos(p.cf, Vector3.new(f.entrada, 0.2, Parcela.frente(p, f.entrada) - 2), {
		entrada = Vector3.new(f.entrada, y, a.z0 + 5),
		esquerda = Vector3.new(a.x0 + 3, y, a.z1 - 3),
		direita = Vector3.new(a.x1 - 3, y, a.z1 - 3),
	}, { p.esq[2][1] - 4, p.dir[2][1] + 4, -4, p.fundo + 2 })
end

-- (u, v) da ficha -> x, z da parcela
local function ponto(p: Parcela.Parcela, u: number, v: number): (number, number)
	local fundo = math.min(p.esq[2][2], p.dir[2][2])
	local a, b = Parcela.divisas(p, v * fundo)
	local x = (a + b) / 2 + u * (b - a) / 2
	local frente = Parcela.frente(p, x)
	return x, math.max(v * fundo, frente + 2)
end

-- O chão, em coordenadas da parcela (nil: fora do terreno).
function Terrenos.chao(id: string, x: number, z: number): (number?, Enum.Material)
	local p = Terrenos.contexto().parcelas[id]
	if Parcela.dentro(p, x, z) < -0.5 then
		return nil, Enum.Material.Grass
	end
	local f = Terrenos.FICHAS[id]
	local a = Terrenos.area(id)
	local n = semente(id) / 10
	-- a entrada: terra batida da calçada até dentro da área de construção, com a beira irregular
	local torto = math.noise(z / 7, n) * 2.4
	if math.abs(x - f.entrada - torto) < 4.6 and z < a.z0 + 7 then
		return Terrenos.CHAO - 0.1, Enum.Material.Ground
	end
	local mancha = math.noise(x / 13 + n, z / 13, 0.5) + math.noise(x / 5, z / 5, n) * 0.35
	if mancha > 0.62 - f.terra then
		return Terrenos.CHAO - 0.08, Enum.Material.Ground
	elseif mancha < f.mato - 0.75 and z - Parcela.frente(p, x) > 5 then
		return Terrenos.CHAO + 0.05, Enum.Material.Grass
	end
	return Terrenos.CHAO, Enum.Material.LeafyGrass
end

---------------------------------------------------------------------------------------------
-- Placa

local CORES = {
	vermelha = { World.vermelho:Lerp(World.preto, 0.12), World.quartzo },
	verde = { World.verde:Lerp(World.preto, 0.25), World.quartzo },
	amarela = { World.amarelo:Lerp(World.laranja, 0.25), World.preto },
} :: { [string]: { Color3 } }
local MADEIRA = World.abeto:Lerp(World.carvalho, 0.3)

-- Duas tábuas: a faixa "VENDE-SE" e o número do terreno. A frente olha para a rua (-Z).
local function letras(o: Kit.Obra, y: number, numero: number, cores: { Color3 })
	o:letreiro("VENDE-SE", 0, y + 2.75, -0.14, 5.4, 1.5, cores[1], cores[2])
	o:letreiro(tostring(numero), 0, y + 1, -0.14, 5.4, 2, World.quartzo, World.cinza:Lerp(World.preto, 0.5))
	-- as costas de madeira
	o:enfeite("Tabua", -2.8, 2.8, y - 0.15, y + 3.65, -0.14, 0.1, MADEIRA, TABUA)
end

local PLACAS = {
	postes = function(o: Kit.Obra, numero: number, cores: { Color3 })
		for _, x in { -2.3, 2.3 } do
			o:caixa("Haste", x - 0.2, x + 0.2, -1.5, 5.9, 0.1, 0.5, MADEIRA, LENHO)
		end
		letras(o, 2.1, numero, cores)
	end,
	-- um poste só, com a placa pendurada no braço
	forca = function(o: Kit.Obra, numero: number, cores: { Color3 })
		o:caixa("Haste", -3.9, -3.4, -1.5, 7.6, -0.25, 0.25, World.quartzo, LENHO)
		o:enfeite("Haste", -4.2, 3.2, 6.8, 7.2, -0.2, 0.2, World.quartzo, LENHO)
		o:barra("Haste", Vector3.new(-3.6, 5.3, 0), Vector3.new(-2.2, 6.9, 0), 0.25, 0.25, World.quartzo)
		for _, x in { -2.2, 2.2 } do
			o:enfeite("Corrente", x - 0.06, x + 0.06, 6, 6.9, -0.06, 0.06, World.cinza)
		end
		letras(o, 2.4, numero, cores)
	end,
	-- cavalete baixo, um pouco inclinado para trás
	cavalete = function(o: Kit.Obra, numero: number, cores: { Color3 })
		local g = o:em(CFrame.Angles(math.rad(-9), 0, 0))
		for _, x in { -2.4, 2.4 } do
			g:caixa("Haste", x - 0.18, x + 0.18, -1, 4.6, 0.1, 0.4, MADEIRA, LENHO)
			o:barra("Haste", Vector3.new(x, 4.2, 0.9), Vector3.new(x, -0.4, 2.6), 0.3, 0.3, MADEIRA)
		end
		letras(g, 0.8, numero, cores)
	end,
} :: { [string]: (Kit.Obra, number, { Color3 }) -> () }

---------------------------------------------------------------------------------------------
-- Cercas das divisas

Terrenos.DA_CALCADA = 1.2 -- a cerca começa a esta distância da calçada da rua e do balão

-- Distância de um ponto do mundo até a beira de fora da calçada (negativo: em cima da rua).
function Terrenos.ateCalcada(w: Vector3): number
	local via = Terrenos.contexto().via
	local fim = via.am[#via.am]
	local d = math.sqrt((w.X - fim.x) ^ 2 + (w.Z - fim.z) ^ 2) - Parcela.raio(via)
	for i = 1, #via.am - 1 do
		local a, b = via.am[i], via.am[i + 1]
		local dx, dz = b.x - a.x, b.z - a.z
		local t = math.clamp(((w.X - a.x) * dx + (w.Z - a.z) * dz) / (dx * dx + dz * dz), 0, 1)
		local q = math.sqrt((a.x + dx * t - w.X) ^ 2 + (a.z + dz * t - w.Z) ^ 2)
		d = math.min(d, q - via.total / 2)
	end
	return d
end

type Trecho = { de: Vector3, ate: Vector3 }

-- Os dois lados e os fundos, no mundo.
local function lados(id: string): { Trecho }
	local p = Terrenos.contexto().parcelas[id]
	local function no(q: { number }): Vector3
		return p.cf * Vector3.new(q[1], Terrenos.CHAO, q[2])
	end
	return {
		{ de = no(p.esq[1]), ate = no(p.esq[2]) },
		{ de = no(p.dir[1]), ate = no(p.dir[2]) },
		{ de = no(p.esq[2]), ate = no(p.dir[2]) },
	}
end

local function numeroDe(id: string): number
	return tonumber(string.match(id, "%d+$")) or 0
end

-- A cerca deste ponto já é a de um vizinho de número menor?
local function doVizinho(id: string, w: Vector3): boolean
	for outro in Terrenos.FICHAS do
		if numeroDe(outro) < numeroDe(id) then
			for _, l in lados(outro) do
				local d = l.ate - l.de
				local t = math.clamp((w - l.de):Dot(d) / d:Dot(d), 0, 1)
				if (l.de + d * t - w).Magnitude < 1.3 then
					return true
				end
			end
		end
	end
	return false
end

-- Os trechos de cerca que este terreno constrói, no mundo: os lados e os fundos, da calçada
-- para dentro. A divisa entre dois vizinhos é de quem tem o número menor.
function Terrenos.cercas(id: string): { Trecho }
	local feitos: { Trecho } = {}
	for _, l in lados(id) do
		local comprimento = (l.ate - l.de).Magnitude
		local n = math.max(1, math.floor(comprimento + 0.5))
		local de: Vector3? = nil
		local ate: Vector3? = nil
		for i = 0, n do
			local w = l.de:Lerp(l.ate, i / n)
			local vale = Terrenos.ateCalcada(w) > Terrenos.DA_CALCADA and not doVizinho(id, w)
			if vale then
				de = de or w
				ate = w
			end
			if de and ate and (not vale or i == n) then
				if (ate - de).Magnitude > 2.5 then
					table.insert(feitos, { de = de, ate = ate })
				end
				de, ate = nil, nil
			end
		end
	end
	return feitos
end

-- Três jeitos de cerca de madeira: duas ripas, três ripas ou ripas em X.
local ALTURAS = { ripas = { 1.2, 2.4 }, tres = { 0.8, 1.7, 2.6 }, xis = { 0.7, 2.5 } } :: { [string]: { number } }

local function cerca(o: Kit.Obra, a: Vector3, b: Vector3, estilo: string, tom: Color3, s: Random)
	local d = b - a
	local comprimento = d.Magnitude
	local g = o:grupo("Divisa"):em(CFrame.fromMatrix(a, d.Unit, Vector3.yAxis))
	local n = math.max(1, math.floor(comprimento / 7.5 + 0.5))
	local passo = comprimento / n
	for i = 0, n do
		-- os mourões das pontas são mais grossos e retos, com o topo pintado de branco
		local ponta = i == 0 or i == n
		local r = if ponta then 0.36 else 0.27
		local alto = if ponta then 3.6 else 3.1 + s:NextNumber(-0.15, 0.2)
		local torto = if ponta then 0 else 0.05
		local m = g:em(
			CFrame.new(i * passo, 0, 0) * CFrame.Angles(s:NextNumber(-torto, torto), 0, s:NextNumber(-torto, torto))
		)
		m:caixa("Mourao", -r, r, -1.5, alto, -r, r, Mata.CASCA, LENHO)
		if ponta then
			m:enfeite("Mourao", -r - 0.03, r + 0.03, alto - 0.6, alto + 0.04, -r - 0.03, r + 0.03, World.quartzo)
		end
	end
	for i = 0, n - 1 do
		local x0, x1 = i * passo, (i + 1) * passo
		for _, y in ALTURAS[estilo] do
			local cai = s:NextNumber(-0.09, 0.09)
			g:barra("Ripa", Vector3.new(x0, y, -0.32), Vector3.new(x1, y - cai, -0.32), 0.14, 0.5, tom)
		end
		if estilo == "xis" then
			g:barra("Ripa", Vector3.new(x0, 0.8, 0.28), Vector3.new(x1, 2.4, 0.28), 0.12, 0.36, tom)
			g:barra("Ripa", Vector3.new(x0, 2.4, 0.4), Vector3.new(x1, 0.8, 0.4), 0.12, 0.36, tom)
		end
		if s:NextNumber() < 0.3 then
			Mata.capim(g:em(CFrame.new((x0 + x1) / 2, 0, s:NextNumber(-0.4, 0.4))), s:NextNumber(1.4, 2.4), s)
		end
	end
end

---------------------------------------------------------------------------------------------
-- O que cada terreno tem de seu

local EXTRAS = {
	toco = function(o: Kit.Obra, s: Random)
		Mata.toco(o, s:NextNumber(1.7, 2.4), s)
		Mata.capim(o:em(CFrame.new(1.8, 0, 0.8)), 1.8, s)
	end,
	tombada = function(o: Kit.Obra, s: Random)
		Mata.tombada(o:em(CFrame.Angles(0, s:NextNumber(-0.7, 0.7), 0)), s:NextNumber(9, 12), s)
	end,
	seca = function(o: Kit.Obra, s: Random)
		Mata.seca(o, s:NextNumber(9, 11), s)
	end,
	pedras = function(o: Kit.Obra, s: Random)
		for i, q in { { 0, 0 }, { 2.3, 0.7 }, { 0.8, -1.9 } } do
			Mata.pedrinha(o:em(CFrame.new(q[1], 0, q[2])), 1.6 / (i ^ 0.6), s)
		end
	end,
	touceira = function(o: Kit.Obra, s: Random)
		for _ = 1, 5 do
			Mata.capim(o:em(CFrame.new(s:NextNumber(-2.4, 2.4), 0, s:NextNumber(-1.8, 1.8))), s:NextNumber(2, 3.4), s)
		end
	end,
	flores = function(o: Kit.Obra, s: Random)
		for i = 0, 2 do
			Mata.flores(o:em(CFrame.new(i * 1.7 - 1.7, 0, s:NextNumber(-1, 1))), s)
		end
	end,
	arbustos = function(o: Kit.Obra, s: Random)
		for i = 0, 1 do
			Mata.arbusto(o:em(CFrame.new(i * 2.4 - 1.2, 0, i * 0.8)), s:NextNumber(1.2, 1.9), s)
		end
	end,
	pneu = function(o: Kit.Obra, s: Random)
		LixoPecas.pneu(o)
		Mata.capim(o:em(CFrame.new(1.6, 0, 0.4)), 1.6, s)
	end,
} :: { [string]: (Kit.Obra, Random) -> () }

function Terrenos.construir(id: string, modelo: Model, cf: CFrame)
	local p = Terrenos.contexto().parcelas[id]
	local f = Terrenos.FICHAS[id]
	local a = Terrenos.area(id)
	local s = Random.new(semente(id))
	local numero = tonumber(string.match(id, "%d+$")) or 0
	local y = Terrenos.CHAO
	-- `cf` é o meio do lote; a obra usa a beira da calçada como origem
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -(p.z0 + p.z1) / 2))
	local venda = o:grupo("AVenda")

	local zp = Parcela.frente(p, f.placa) + 3
	local placa = venda:grupo("Placa"):em(CFrame.new(f.placa, y, zp) * CFrame.Angles(0, s:NextNumber(-0.12, 0.12), 0))
	PLACAS[f.estilo](placa, numero, CORES[f.cor])

	local tom = Mata.SECA:Lerp(if numero % 3 == 0 then World.cinza else MADEIRA, (numero % 4) * 0.14)
	for _, c in Terrenos.cercas(id) do
		cerca(o, p.cf:PointToObjectSpace(c.de), p.cf:PointToObjectSpace(c.ate), f.cerca, tom, s)
	end

	local dono = o:grupo("Mato")
	local function onde(x: number, z: number): Kit.Obra
		local dentro = x > a.x0 - 1 and x < a.x1 + 1 and z > a.z0 - 1 and z < a.z1 + 1
		return if dentro then venda else dono
	end
	local cheios: { { number } } = { { f.placa, zp, 4 } }
	for _, e in f.extras do
		local arvore = e[1] == "arvore"
		local x, z = ponto(p, if arvore then e[3] else e[2], if arvore then e[4] else e[3])
		local g = onde(x, z):em(CFrame.new(x, y, z))
		if arvore then
			J.ARVORES[e[2]](g, s)
		else
			EXTRAS[e[1]](g, s)
		end
		table.insert(cheios, { x, z, if e[1] == "tombada" then 7 else 3.4 })
	end
	-- mato solto por todo o terreno, menos na entrada
	local fundo = math.max(p.esq[2][2], p.dir[2][2])
	for _ = 1, math.floor(fundo * (p.dir[1][1] - p.esq[1][1]) / 95) do
		local x = s:NextNumber(math.min(p.esq[1][1], p.esq[2][1]), math.max(p.dir[1][1], p.dir[2][1]))
		local z = s:NextNumber(0, fundo)
		local livre = Parcela.dentro(p, x, z) > 1.8 and (math.abs(x - f.entrada) > 6.4 or z > a.z0 + 9)
		for _, q in cheios do
			livre = livre and (q[1] - x) ^ 2 + (q[2] - z) ^ 2 > q[3] ^ 2
		end
		if livre then
			local g = onde(x, z):em(CFrame.new(x, y, z))
			local sorte = s:NextNumber()
			if sorte < 0.5 then
				Mata.capim(g, s:NextNumber(1.2, 2.6), s)
			elseif sorte < 0.72 then
				Mata.flores(g, s)
			elseif sorte < 0.9 then
				Mata.pedrinha(g, s:NextNumber(0.35, 0.8), s)
			else
				Mata.arbusto(g, s:NextNumber(0.8, 1.3), s)
			end
			table.insert(cheios, { x, z, 2 })
		end
	end

	local tamanho = ""
	for _, t in RuaDoRetorno.TERRENOS do
		if t.id == id then
			tamanho = t.tamanho
		end
	end
	local t = o:ponto("terreno", f.placa, 3, zp - 2)
	t:SetAttribute("tamanho", tamanho)
	t:SetAttribute("vagas", RuaDoRetorno.TAMANHOS[tamanho].vagas)
	local m = o:ponto("area_de_construcao", (a.x0 + a.x1) / 2, y + 1, (a.z0 + a.z1) / 2)
	m:SetAttribute("largura", a.x1 - a.x0)
	m:SetAttribute("fundo", a.z1 - a.z0)
end

local function planta(id: string): { [string]: any }
	local p = Terrenos.contexto().parcelas[id]
	local zc = (p.z0 + p.z1) / 2
	return {
		construir = function(modelo: Model, cf: CFrame)
			Terrenos.construir(id, modelo, cf)
		end,
		semChao = true,
		natural = true,
		altura = p.cf.Position.Y,
		faixa = { -16, 12 },
		alem = {
			{
				math.min(p.esq[1][1], p.esq[2][1]) - 1,
				math.max(p.dir[1][1], p.dir[2][1]) + 1,
				-6 - zc,
				math.max(p.esq[2][2], p.dir[2][2]) + 1 - zc,
			},
		},
		terreno = function(x: number, z: number): (number?, Enum.Material)
			return Terrenos.chao(id, x, z + zc)
		end,
	}
end

-- As plantas para Predios.PLANTAS, calculadas só quando alguém as usa.
function Terrenos.plantas(): { [string]: any }
	local plantas = {}
	for id in Terrenos.FICHAS do
		local pronta: { [string]: any }? = nil
		plantas[id] = setmetatable({}, {
			__index = function(_, campo: string): any
				local q = pronta or planta(id)
				pronta = q
				return q[campo]
			end,
		})
	end
	return plantas
end

return Terrenos
