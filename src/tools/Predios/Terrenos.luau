--!strict
-- Os 15 terrenos à venda da Rua do Retorno (VOX-30): nada construído, só o mato, a terra batida
-- da entrada, a placa de "Vende-se" com o número e a área de construção marcada com estacas e
-- corda. Nenhum é igual ao outro (FICHAS). As medidas dos lotes estão em Lotes/RuaDoRetorno.
--
-- Cada terreno tem dois pontos: `terreno`, na placa (terreno-1-terreno-1 é o id da propriedade),
-- com `tamanho` e `vagas`; e `area_de_construcao`, no meio da área marcada e virado para a rua,
-- com `largura` e `fundo`. O grupo "AVenda" (placa, estacas, corda e o mato de dentro da área)
-- é o que some quando alguém compra; o resto fica.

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
	divisa: string?, -- a cerca da divisa do lado -x
	fundos: string?,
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
		divisa = "arame",
		fundos = "arame",
		terra = 0.3,
		mato = 0.4,
		extras = { { "arvore", "oliveira", -0.7, 0.9 }, { "toco", 0.55, 0.62 }, { "touceira", 0.8, 0.94 } },
	},
	["terreno-2"] = {
		entrada = -6,
		placa = 6,
		estilo = "forca",
		cor = "verde",
		terra = 0.55,
		mato = 0.2,
		extras = { { "pedras", 0.6, 0.85 }, { "touceira", -0.6, 0.93 }, { "flores", 0.2, 0.95 } },
	},
	["terreno-3"] = {
		entrada = 9,
		placa = -5,
		estilo = "cavalete",
		cor = "amarela",
		divisa = "mato",
		fundos = "arame",
		terra = 0.2,
		mato = 0.7,
		extras = { { "tombada", 0.1, 0.55 }, { "arvore", "copada", 0.75, 0.91 }, { "flores", -0.5, 0.5 } },
	},
	["terreno-4"] = {
		entrada = 7,
		placa = -7,
		estilo = "postes",
		cor = "verde",
		divisa = "ripas",
		terra = 0.45,
		mato = 0.35,
		extras = { { "arbustos", -0.8, 0.9 }, { "pedras", 0.1, 0.92 }, { "pneu", 0.7, 0.35 } },
	},
	["terreno-5"] = {
		entrada = -9,
		placa = 3,
		estilo = "forca",
		cor = "vermelha",
		fundos = "ripas",
		terra = 0.3,
		mato = 0.5,
		extras = { { "arvore", "bordo", -0.75, 0.9 }, { "toco", -0.2, 0.45 }, { "touceira", 0.85, 0.6 } },
	},
	["terreno-6"] = {
		entrada = 8,
		placa = -6,
		estilo = "cavalete",
		cor = "verde",
		divisa = "arame",
		fundos = "arame",
		terra = 0.6,
		mato = 0.15,
		extras = { { "pedras", -0.7, 0.6 }, { "flores", 0.6, 0.93 }, { "arbustos", 0.1, 0.94 } },
	},
	["terreno-7"] = {
		entrada = 10,
		placa = -9,
		estilo = "postes",
		cor = "amarela",
		divisa = "mato",
		fundos = "arame",
		terra = 0.25,
		mato = 0.5,
		extras = {
			{ "arvore", "copada", 0.8, 0.9 },
			{ "arvore", "oliveira", -0.75, 0.92 },
			{ "toco", -0.35, 0.5 },
			{ "flores", 0.3, 0.7 },
		},
	},
	["terreno-8"] = {
		entrada = -9,
		placa = 9,
		estilo = "forca",
		cor = "verde",
		divisa = "ripas",
		fundos = "arame",
		terra = 0.35,
		mato = 0.35,
		extras = {
			{ "arvore", "bordo", 0.8, 0.92 },
			{ "pedras", -0.75, 0.9 },
			{ "tombada", 0.45, 0.7 },
			{ "flores", 0.1, 0.93 },
		},
	},
	["terreno-9"] = {
		entrada = -25,
		placa = -11,
		estilo = "postes",
		cor = "vermelha",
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
	["terreno-10"] = {
		entrada = 25,
		placa = 11,
		estilo = "forca",
		cor = "amarela",
		divisa = "arame",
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
	["terreno-11"] = {
		entrada = 9,
		placa = -5,
		estilo = "cavalete",
		cor = "vermelha",
		divisa = "ripas",
		terra = 0.2,
		mato = 0.6,
		extras = {
			{ "arvore", "copada", -0.8, 0.92 },
			{ "flores", 0.4, 0.6 },
			{ "arbustos", 0.75, 0.93 },
			{ "pedras", -0.75, 0.25 },
		},
	},
	["terreno-12"] = {
		entrada = 8,
		placa = -8,
		estilo = "postes",
		cor = "verde",
		divisa = "mato",
		fundos = "ripas",
		terra = 0.5,
		mato = 0.25,
		extras = {
			{ "arvore", "cerejeira", 0.8, 0.9 },
			{ "pedras", -0.8, 0.88 },
			{ "toco", 0.5, 0.4 },
			{ "touceira", 0, 0.94 },
		},
	},
	["terreno-13"] = {
		entrada = 0,
		placa = -11,
		estilo = "forca",
		cor = "vermelha",
		divisa = "arame",
		terra = 0.3,
		mato = 0.55,
		extras = { { "arvore", "copada", 0.3, 0.86 }, { "arbustos", 0.88, 0.3 }, { "pedras", -0.85, 0.25 } },
	},
	["terreno-14"] = {
		entrada = -9,
		placa = 4,
		estilo = "cavalete",
		cor = "amarela",
		divisa = "ripas",
		fundos = "arame",
		terra = 0.4,
		mato = 0.4,
		extras = { { "tombada", 0.2, 0.6 }, { "arvore", "bordo", -0.8, 0.9 }, { "flores", 0.7, 0.92 } },
	},
	["terreno-15"] = {
		entrada = 10,
		placa = -6,
		estilo = "postes",
		cor = "vermelha",
		divisa = "arame",
		fundos = "mato",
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
	-- a entrada: terra batida da calçada até dentro da área marcada, com a beira irregular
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
-- Estacas e corda

local CORDA = World.betula:Lerp(World.quartzo, 0.35)

local function marcar(o: Kit.Obra, a: Area, entrada: number, s: Random)
	local g = o:grupo("Marcacao")
	local y = Terrenos.CHAO
	local anterior: Vector3? = nil
	local primeira: Vector3? = nil
	local function estaca(x: number, z: number): Vector3
		local alto = s:NextNumber(2.2, 2.7)
		local b = g:em(
			CFrame.new(x, y, z)
				* CFrame.Angles(s:NextNumber(-0.07, 0.07), s:NextNumber(0, 1.5), s:NextNumber(-0.07, 0.07))
		)
		b:caixa("Estaca", -0.17, 0.17, -1.4, alto, -0.17, 0.17, MADEIRA:Lerp(World.betula, 0.35), LENHO)
		b:enfeite("Ponta", -0.19, 0.19, alto - 0.5, alto + 0.03, -0.19, 0.19, World.laranja)
		return Vector3.new(x, y + 1.75, z)
	end
	local function corda(de: Vector3, ate: Vector3)
		-- a corda cede um pouco no meio
		local meio = (de + ate) / 2 - Vector3.yAxis * s:NextNumber(0.15, 0.4)
		g:barra("Corda", de, meio, 0.1, 0.1, CORDA)
		g:barra("Corda", meio, ate, 0.1, 0.1, CORDA)
		if s:NextNumber() < 0.4 then
			local f = de:Lerp(meio, 0.8)
			g:enfeite("Fita", f.X - 0.12, f.X + 0.12, f.Y - 0.75, f.Y, f.Z - 0.04, f.Z + 0.04, World.laranja)
		end
	end
	local voltas = {
		{ a.x0, a.z0, a.x0, a.z1 },
		{ a.x0, a.z1, a.x1, a.z1 },
		{ a.x1, a.z1, a.x1, a.z0 },
		{ a.x1, a.z0, a.x0, a.z0 },
	}
	for lado, q in voltas do
		local comprimento = math.abs(q[3] - q[1]) + math.abs(q[4] - q[2])
		local n = math.max(2, math.floor(comprimento / 9 + 0.5))
		local fracoes = {}
		for i = 0, n - 1 do
			table.insert(fracoes, i / n)
		end
		-- na frente, o vão da entrada: uma estaca de cada lado e nada de corda no meio
		local vao = nil :: number?
		if lado == 4 then
			fracoes = { 0 }
			local e0, e1 = (a.x1 - entrada - 4.5) / comprimento, (a.x1 - entrada + 4.5) / comprimento
			if e0 * comprimento > 9 then
				table.insert(fracoes, e0 / 2)
			end
			if e0 * comprimento > 1 then
				table.insert(fracoes, e0)
			end
			vao = #fracoes
			if e1 < 1 then
				table.insert(fracoes, e1)
				if (1 - e1) * comprimento > 9 then
					table.insert(fracoes, (1 + e1) / 2)
				end
			end
		end
		for i, t in fracoes do
			local v = estaca(q[1] + (q[3] - q[1]) * t, q[2] + (q[4] - q[2]) * t)
			if anterior and not (vao and i == vao + 1) then
				corda(anterior, v)
			end
			primeira = primeira or v
			anterior = v
		end
	end
	if anterior and primeira then
		corda(anterior, primeira)
	end
end

---------------------------------------------------------------------------------------------
-- Divisas

-- Cerca velha de a até b, com falhas.
local function divisa(o: Kit.Obra, a: Vector3, b: Vector3, estilo: string, s: Random)
	local d = b - a
	local comprimento = d.Magnitude
	if comprimento < 6 then
		return
	end
	local base = CFrame.fromMatrix(a, d.Unit, Vector3.yAxis)
	local g = o:grupo("Divisa"):em(base)
	if estilo == "mato" then
		local x = 2
		while x < comprimento - 2 do
			local em = g:em(CFrame.new(x, 0, s:NextNumber(-0.7, 0.7)))
			if s:NextNumber() < 0.45 then
				Mata.arbusto(em, s:NextNumber(1, 1.7), s)
			else
				Mata.capim(em, s:NextNumber(1.8, 3), s)
			end
			x += s:NextNumber(3, 5.5)
		end
		return
	end
	local n = math.max(1, math.floor(comprimento / 8 + 0.5))
	local passo = comprimento / n
	for i = 0, n do
		local m =
			g:em(CFrame.new(i * passo, 0, 0) * CFrame.Angles(s:NextNumber(-0.08, 0.08), 0, s:NextNumber(-0.06, 0.06)))
		local alto = if estilo == "arame" then 3.6 else 3
		m:caixa("Mourao", -0.28, 0.28, -1.5, alto + s:NextNumber(-0.2, 0.3), -0.28, 0.28, Mata.CASCA, LENHO)
	end
	for i = 0, n - 1 do
		local x0, x1 = i * passo, (i + 1) * passo
		if estilo == "arame" then
			for _, y in { 1.2, 2.2, 3.2 } do
				g:barra("Arame", Vector3.new(x0, y, 0), Vector3.new(x1, y, 0), 0.07, 0.07, World.cinza)
			end
		else
			for _, y in { 1.2, 2.4 } do
				-- de vez em quando a ripa caiu de um lado
				local sorte = s:NextNumber()
				local cai = if sorte < 0.12 then y + 0.2 else s:NextNumber(-0.1, 0.1)
				if sorte < 0.92 then
					g:barra("Ripa", Vector3.new(x0, y, -0.32), Vector3.new(x1, y - cai, -0.32), 0.14, 0.5, Mata.SECA)
				end
			end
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
	marcar(venda, a, f.entrada, s)

	-- marcos de concreto nas quatro pontas do terreno
	local pontas = {
		{ p.esq[1][1] + 0.6, Parcela.frente(p, p.esq[1][1]) + 0.7 },
		{ p.dir[1][1] - 0.6, Parcela.frente(p, p.dir[1][1]) + 0.7 },
		{ p.esq[2][1] + 0.6, p.esq[2][2] - 0.7 },
		{ p.dir[2][1] - 0.6, p.dir[2][2] - 0.7 },
	}
	for _, q in pontas do
		o:caixa("Marco", q[1] - 0.3, q[1] + 0.3, -2, 1, q[2] - 0.3, q[2] + 0.3, World.quartzo, Enum.Material.Concrete)
	end

	if f.divisa then
		local z0 = Parcela.frente(p, p.esq[1][1]) + 2.4
		local xa, xb = Parcela.divisas(p, z0), p.esq[2][1]
		divisa(o, Vector3.new(xa, y, z0), Vector3.new(xb, y, p.esq[2][2] - 0.6), f.divisa, s)
	end
	if f.fundos then
		local e, d = p.esq[2], p.dir[2]
		divisa(o, Vector3.new(e[1] + 1.4, y, e[2] - 0.6), Vector3.new(d[1] - 1.4, y, d[2] - 0.6), f.fundos, s)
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
