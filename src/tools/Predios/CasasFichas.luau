--!strict
-- As casas do Residencial (VOX-30), uma linha para cada terreno de RuasDasCasas: a planta
-- (CasasPlantas), se vai espelhada, a distância da rua, as cores, a frente e o quintal. Os
-- vizinhos nunca repetem planta nem cor. `itens` do quintal: { tipo, x, longe, graus }, com x
-- na planta (antes de espelhar) e `longe` contado da parede dos fundos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Casa = require(script.Parent.MansaoCasa)
local Plantas = require(script.Parent.CasasPlantas)
local Quintal = require(script.Parent.MansaoQuintal)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local W = Style.World

export type Ficha = { casa: Casa.Ficha, quintal: Quintal.Ficha, planta: string }

local BRANCO = W.quartzo
local CREME = W.betula:Lerp(W.quartzo, 0.55)
local AMARELA = W.amarelo:Lerp(W.quartzo, 0.5)
local AZUL = W.azulClaro:Lerp(W.quartzo, 0.42)
local AZUL_ESCURO = W.azul:Lerp(W.cinza, 0.5):Lerp(W.azulClaro, 0.2)
local SALVIA = W.folha:Lerp(W.quartzo, 0.5)
local VERDE = W.verde:Lerp(W.folha, 0.25)
local VERMELHA = W.vermelho:Lerp(W.tijolo, 0.35)
local TIJOLO = W.tijolo:Lerp(W.terracota, 0.35)
local CINZA = W.cinzaClaro:Lerp(W.quartzo, 0.3)
local CORAL = W.terracota:Lerp(W.quartzo, 0.4)
local AGUA = W.ciano:Lerp(W.quartzo, 0.5)
local AREIA = W.arenito:Lerp(W.quartzo, 0.3)
local PRETO = W.preto:Lerp(W.cinza, 0.4)
local CARVALHO = W.carvalho:Lerp(W.abeto, 0.3)
local ESCURA = W.abeto:Lerp(W.marrom, 0.4)

local T_GRAFITE = W.cinza:Lerp(W.pedra, 0.2)
local T_MARROM = W.marrom:Lerp(W.cinza, 0.25)
local T_VINHO = W.vermelho:Lerp(W.preto, 0.4)
local T_VERDE = W.verde:Lerp(W.preto, 0.4)
local T_AZUL = W.azul:Lerp(W.cinza, 0.7)
local T_CINZA = W.pedra:Lerp(W.cinza, 0.35)

type Linha = {
	planta: string,
	espelho: boolean?,
	dx: number?,
	recuo: number,
	parede: Color3,
	telha: Color3,
	porta: Color3,
	moldura: Color3?,
	base: Color3?,
	cozinha: Color3?,
	frente: string,
	fundos: string,
	cerca: Color3?,
	carro: string?,
	caminho: string?,
	patio: string?,
	arvores: { { any } }, -- { tipo, x, z }: x da planta, z da calçada
	plantas: { string },
	itens: { { any } },
	muda: ((Plantas.Casa) -> ())?,
}

local LINHAS: { Linha } = {
	-- Rua das Casas 1, lado do mar
	{
		planta = "ranchoLongo",
		recuo = 11.5,
		parede = SALVIA,
		telha = T_GRAFITE,
		porta = ESCURA,
		frente = "sebe",
		fundos = "tabuas",
		cerca = CARVALHO,
		carro = "concreto",
		patio = "madeira",
		arvores = { { "bordo", 0, 4 } },
		plantas = { "hortensia", "bola" },
		itens = {
			{ "piscininha", -20, 14 },
			{ "churrasco", 2, 17.4, 0 },
			{ "mesa", -9.5, 13 },
			{ "camaElastica", 20, 13 },
		},
	},
	{
		planta = "familia",
		espelho = true,
		recuo = 14,
		parede = AZUL,
		telha = T_GRAFITE,
		porta = VERMELHA,
		frente = "estacas",
		fundos = "tabuas",
		cerca = BRANCO,
		patio = "madeira",
		arvores = { { "frondosa", -19, 3.6 } },
		plantas = { "rosa", "arbusto" },
		itens = { { "pergola", -13, 16 }, { "balanco", 3, 19 }, { "casinha", 21, 21 }, { "horta", 14, 11 } },
	},
	{
		planta = "colonial",
		recuo = 15,
		parede = TIJOLO,
		telha = T_CINZA,
		porta = PRETO,
		base = BRANCO,
		frente = "sebe",
		fundos = "sebe",
		carro = "tijolo",
		caminho = "tijolo",
		patio = "tijolo",
		arvores = { { "copada", -5, 5 } },
		plantas = { "bola", "hortensia" },
		itens = { { "lareira", -16, 13.5 }, { "espreguicadeiras", 9, 8 }, { "galpao", 21, 16 } },
	},
	{
		planta = "quadrada",
		recuo = 14,
		parede = AMARELA,
		telha = T_MARROM,
		porta = T_VERDE,
		frente = "estacas",
		fundos = "tabuas",
		cerca = CARVALHO,
		arvores = { { "cerejeira", -14.5, 3.4 } },
		plantas = { "flores", "arbusto" },
		itens = { { "varal", -13, 18 }, { "horta", 12, 17 }, { "mesa", 0, 12 } },
	},
	{
		planta = "recorte",
		espelho = true,
		recuo = 15,
		parede = CINZA,
		telha = T_AZUL,
		porta = AMARELA,
		frente = "aberta",
		fundos = "ripas",
		cerca = CARVALHO,
		carro = "escuro",
		arvores = { { "pinheiro", 2, 4 } },
		plantas = { "lavanda", "capim" },
		itens = { { "camaElastica", -14, 16 }, { "churrasco", 0, 20, 0 }, { "mesa", 10, 8 } },
	},
	-- 6: do outro lado da Rua das Casas 1
	{
		planta = "colonial",
		espelho = true,
		recuo = 13,
		parede = BRANCO,
		telha = T_GRAFITE,
		porta = AZUL_ESCURO,
		cozinha = AZUL_ESCURO,
		frente = "estacas",
		fundos = "tabuas",
		cerca = BRANCO,
		patio = "lajes",
		arvores = { { "bordo", -4.6, 3.8 } },
		plantas = { "hortensia", "bola" },
		itens = { { "mesa", -14, 12 }, { "basquete", 12.6, 8.6 } },
		muda = function(c: Plantas.Casa)
			-- telhado de quatro águas e entrada com colunas
			c.volumes[2].teto = "quatro"
			c.volumes[2].f = "janelas"
			c.porta.cobertura = "colunas"
		end,
	},
	-- 7 e 8: Rua das Casas 2, ao lado da área verde
	{
		planta = "sobrado",
		recuo = 14,
		parede = CORAL,
		telha = T_GRAFITE,
		porta = BRANCO,
		frente = "sebe",
		fundos = "tabuas",
		cerca = CARVALHO,
		arvores = { { "oliveira", -16, 4.4 } },
		plantas = { "hortensia", "lavanda" },
		itens = { { "balanco", -14, 17 }, { "horta", 12, 16 }, { "mesa", 1, 13 } },
	},
	{
		planta = "fazenda",
		espelho = true,
		recuo = 9.5,
		parede = BRANCO,
		telha = T_GRAFITE,
		porta = T_VINHO,
		moldura = PRETO,
		frente = "aberta",
		fundos = "ripas",
		cerca = ESCURA,
		carro = "seixo",
		patio = "madeira",
		arvores = { { "cerejeira", 2, 5 } },
		plantas = { "lavanda", "bola" },
		itens = { { "lareira", -11, 17 } },
	},
	-- 9 e 10: a ponta da Rua das Casas 2
	{
		planta = "bangalo",
		recuo = 14,
		parede = AGUA,
		telha = T_CINZA,
		porta = AMARELA,
		frente = "estacas",
		fundos = "tabuas",
		cerca = BRANCO,
		arvores = { { "palmeirinha", 1.6, 3.6 } },
		plantas = { "agave", "flores" },
		itens = { { "rede", -9, 14 }, { "churrasco", 10, 13, 0 } },
	},
	{
		planta = "chale",
		espelho = true,
		recuo = 13,
		parede = CREME,
		telha = T_VINHO,
		porta = T_VINHO,
		frente = "aberta",
		fundos = "sebe",
		caminho = "ardosia",
		arvores = { { "copada", 0, 4 } },
		plantas = { "hortensia", "flores" },
		itens = { { "mesa", -2, 9.6 }, { "balanco", 11, 11 } },
	},
	-- 11 a 13: do outro lado da área verde
	{
		planta = "tresPartes",
		recuo = 13,
		parede = BRANCO,
		telha = T_GRAFITE,
		porta = CARVALHO,
		moldura = PRETO,
		cozinha = T_VERDE,
		frente = "aberta",
		fundos = "ripas",
		cerca = CARVALHO,
		carro = "seixo",
		patio = "madeira",
		arvores = { { "bordo", -23, 6 }, { "oliveira", 1.5, 4 } },
		plantas = { "lavanda", "capim" },
		itens = { { "pergola", -14, 13.5 }, { "camaElastica", 20, 13 }, { "casinha", 4, 16 } },
	},
	{
		planta = "fazenda",
		recuo = 10,
		parede = VERMELHA,
		telha = T_GRAFITE,
		porta = BRANCO,
		frente = "estacas",
		fundos = "tabuas",
		cerca = CARVALHO,
		arvores = { { "frondosa", 1.5, 5 } },
		plantas = { "rosa", "bola" },
		itens = { { "horta", -12, 20 }, { "mesa", -2, 13 } },
	},
	{
		planta = "ranchoLongo",
		espelho = true,
		recuo = 11.5,
		parede = AREIA,
		telha = T_MARROM,
		porta = AZUL_ESCURO,
		base = TIJOLO,
		frente = "tijolo",
		fundos = "sebe",
		carro = "tijolo",
		caminho = "tijolo",
		patio = "terracota",
		arvores = { { "jacaranda", 0, 4 } },
		plantas = { "bola", "rosa" },
		itens = { { "pergola", -20.5, 14.4 }, { "churrasco", 1, 17.4, 0 }, { "galpao", 21, 16 } },
	},
	-- 14 a 16: Rua das Casas 3, lado de dentro
	{
		planta = "rancho",
		dx = -5.6,
		recuo = 15,
		parede = CREME,
		telha = T_VERDE,
		porta = T_VERDE,
		frente = "sebe",
		fundos = "tabuas",
		cerca = CARVALHO,
		arvores = { { "cerejeira", 23, 9 } },
		plantas = { "flores", "arbusto" },
		itens = {},
	},
	{
		planta = "moderna",
		recuo = 9.5,
		parede = BRANCO,
		telha = T_GRAFITE,
		porta = W.laranja:Lerp(W.terracota, 0.4),
		base = T_GRAFITE,
		cozinha = CARVALHO,
		frente = "aberta",
		fundos = "ripas",
		cerca = CARVALHO,
		carro = "escuro",
		caminho = "placas",
		arvores = { { "palmeirinha", -15, 4.2 } },
		plantas = { "agave", "capim" },
		itens = {},
	},
	{
		planta = "sobrado",
		espelho = true,
		recuo = 9.5,
		parede = AZUL_ESCURO:Lerp(W.quartzo, 0.25),
		telha = T_CINZA,
		porta = AMARELA,
		frente = "estacas",
		fundos = "tabuas",
		cerca = BRANCO,
		arvores = { { "bordo", -16.4, 4 } },
		plantas = { "hortensia", "bola" },
		itens = {},
	},
	-- 17 a 19: Rua das Casas 3, do lado da Igreja
	{
		planta = "bangalo",
		espelho = true,
		recuo = 14,
		parede = AMARELA,
		telha = T_VINHO,
		porta = T_VINHO,
		frente = "tijolo",
		fundos = "sebe",
		arvores = { { "frondosa", 1.6, 3.6 }, { "oliveira", -23, 14 } },
		plantas = { "rosa", "flores" },
		itens = { { "balanco", 6, 8.6 } },
	},
	{
		planta = "quadrada",
		espelho = true,
		recuo = 14,
		parede = SALVIA,
		telha = T_GRAFITE,
		porta = BRANCO,
		frente = "aberta",
		fundos = "tabuas",
		cerca = CARVALHO,
		arvores = { { "copada", -15, 3.6 } },
		plantas = { "hortensia", "arbusto" },
		itens = { { "varal", -12, 13 }, { "mesa", 10, 10 } },
	},
	{
		planta = "chale",
		recuo = 13,
		parede = CORAL,
		telha = T_MARROM,
		porta = AGUA,
		frente = "estacas",
		fundos = "tabuas",
		cerca = CARVALHO,
		arvores = { { "cerejeira", 0, 4 } },
		plantas = { "lavanda", "flores" },
		itens = { { "horta", -11, 9.6 }, { "casinha", 13, 11 } },
	},
	-- 20: Rua das Casas 4, ao lado da área verde
	{
		planta = "recorte",
		recuo = 15,
		parede = AZUL,
		telha = T_CINZA,
		porta = BRANCO,
		frente = "estacas",
		fundos = "tabuas",
		cerca = BRANCO,
		arvores = { { "oliveira", -4.5, 4 } },
		plantas = { "rosa", "hortensia" },
		itens = { { "piscininha", -12, 13 }, { "churrasco", 9, 16, 0 } },
	},
	-- 21 a 23: Rua das Casas 4, do outro lado
	{
		planta = "rancho",
		espelho = true,
		recuo = 16,
		parede = VERDE:Lerp(W.quartzo, 0.3),
		telha = T_MARROM,
		porta = CARVALHO,
		frente = "aberta",
		fundos = "ripas",
		cerca = CARVALHO,
		carro = "seixo",
		arvores = { { "bordo", 3.8, 4 } },
		plantas = { "capim", "lavanda" },
		itens = { { "lareira", -11, 10.6 }, { "galpao", 13, 13 } },
	},
	{
		planta = "moderna",
		espelho = true,
		recuo = 13,
		parede = CINZA,
		telha = T_GRAFITE,
		porta = AMARELA,
		base = T_VINHO,
		cozinha = ESCURA,
		frente = "sebe",
		fundos = "ripas",
		cerca = ESCURA,
		carro = "escuro",
		caminho = "placas",
		arvores = { { "copada", -14.5, 4.6 } },
		plantas = { "agave", "cubo" },
		itens = { { "espreguicadeiras", -11, 12 }, { "churrasco", 9, 13, 0 } },
	},
	{
		planta = "bangalo",
		recuo = 13,
		parede = BRANCO,
		telha = T_VERDE,
		porta = VERMELHA,
		frente = "estacas",
		fundos = "tabuas",
		cerca = BRANCO,
		arvores = { { "jacaranda", 1.6, 3.6 } },
		plantas = { "flores", "bola" },
		itens = {},
		muda = function(c: Plantas.Casa)
			-- a empena vira para a rua
			c.volumes[1].teto = "duasz"
			c.volumes[1].oitao = { f = "ripa" }
		end,
	},
}

local function montar(l: Linha): Ficha
	local c = (Plantas :: any)[l.planta]()
	if l.muda then
		l.muda(c)
	end
	local dx = l.dx or 0
	local s = if l.espelho then -1 else 1
	if l.espelho then
		Plantas.espelhar(c)
	end
	Plantas.mover(c, dx, l.recuo)
	c.cores = {
		parede = l.parede,
		base = l.base or W.pedra:Lerp(W.arenito, 0.3),
		madeira = W.quartzo, -- pilares e vigas da varanda
		caixilho = l.moldura or BRANCO,
		moldura = l.moldura or BRANCO,
		piso = W.betula:Lerp(W.carvalho, 0.25),
		cozinha = l.cozinha or BRANCO:Lerp(l.porta, 0.35),
		portao = BRANCO,
		porta = l.porta,
		faixa = BRANCO,
		telha = l.telha,
		forro = BRANCO,
	}
	if l.planta == "moderna" then
		c.cores.madeira = CARVALHO
		c.cores.portao = CARVALHO
	end

	-- a casa no terreno: fundos, entrada dos carros, porta e onde a cerca começa
	local zb, de = 0, math.huge
	local carros, vagas = {}, 0
	local px = c.porta.a
	local pv = c.volumes[c.porta.v]
	local ate = pv.z[1] - (if c.porta.cobertura == "marquise" or c.porta.cobertura == "colunas" then 7.6 else 5.7)
	for _, w in c.volumes do
		if w.garagem then
			vagas += w.garagem.n
			local largura = w.x[2] - w.x[1] - 2
			table.insert(
				carros,
				{ x = (w.x[1] + w.x[2]) / 2, w = largura, ate = w.z[1] - 0.6, estilo = l.carro or "concreto" }
			)
		end
		if w.aberto then
			if px > w.x[1] and px < w.x[2] then
				ate = w.z[1] - 0.6
			end
		elseif (w.y or 0) == 0 then
			local solta = w.garagem and w.z[1] > l.recuo + 20
			if not w.garagem then
				zb = math.max(zb, w.z[2])
			end
			if w.z[2] > l.recuo + 1 and not solta then
				de = math.min(de, w.z[2] - 2)
			end
		end
	end
	c.classe = if vagas > 1 then "media" else "simples"
	local function em(x: number): number
		return s * x + dx
	end
	local itens = {}
	for _, i in l.itens do
		table.insert(itens, { i[1], em(i[2]), zb + i[3], (i[4] or 0) * s })
	end
	local arvores = {}
	for _, a in l.arvores do
		table.insert(arvores, { a[1], em(a[2]), a[3] })
	end
	-- o patio sai da porta dos fundos
	local a, b = em(if vagas > 1 then -17 else -15), em(if vagas > 1 then -3 else 1)
	local fundoDoPatio = if #l.itens > 0 then 6 else 5
	return {
		planta = l.planta,
		casa = c,
		quintal = {
			sobe = 0.45,
			muro = { frente = "reboco", lados = "reboco", cor = BRANCO },
			bairro = {
				frente = l.frente,
				fundos = l.fundos,
				cor = l.cerca or CARVALHO,
				de = de,
				correio = if l.porta == BRANCO then l.telha else l.porta,
			},
			portao = px,
			caminho = { estilo = l.caminho or "concreto", largura = 4.4, pontos = { { px, ate } } },
			carros = carros,
			pisos = {
				{ math.min(a, b), math.max(a, b), zb + 0.45, zb + fundoDoPatio, l.patio or "concreto" },
			},
			itens = itens,
			arvores = arvores,
			jardim = { borda = {}, arvores = {}, fila = 20, frente = {}, casa = l.plantas },
		} :: any,
	}
end

local Fichas = {}

Fichas.LISTA = {} :: { [string]: Ficha }
for n, l in LINHAS do
	Fichas.LISTA["casa-" .. n] = montar(l)
end
Fichas.TOTAL = #LINHAS

return Fichas
