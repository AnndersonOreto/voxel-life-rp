--!strict
-- As 5 Casas da Encosta (VOX-30), uma ficha para cada. x corre ao longo da estrada, z entra no
-- terreno (0 = beira do asfalto, o vale fica em +z) e y = 0 é o piso da casa. O que cada campo
-- faz está em MansaoCasa (a casa) e ChaleQuintal (o terreno).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Casa = require(script.Parent.MansaoCasa)
local Kit = require(script.Parent.Kit)
local Quintal = require(script.Parent.ChaleQuintal)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local W = Style.World

export type Ficha = { casa: Casa.Ficha, quintal: Quintal.Ficha }

local PEDRA = W.pedra:Lerp(W.arenito, 0.25)
local PEDRA_ESCURA = W.pedra:Lerp(W.cinza, 0.4)
local CANELA = W.abeto:Lerp(W.carvalho, 0.35)
local MEL = W.carvalho:Lerp(W.betula, 0.35)
local CEDRO = W.carvalho:Lerp(W.tijolo, 0.45)
local ESCURA = W.abeto:Lerp(W.marrom, 0.5)
local CARVAO = W.preto:Lerp(W.marrom, 0.35):Lerp(W.cinza, 0.25)
local PRETO = W.preto:Lerp(W.cinza, 0.35)
local CREME = W.betula:Lerp(W.quartzo, 0.6)
local PINHO = W.betula:Lerp(W.carvalho, 0.35)

local TELHA_VERDE = W.verde:Lerp(W.preto, 0.45)
local TELHA_MARROM = W.marrom:Lerp(W.cinza, 0.4)
local TELHA_CHUMBO = W.cinza:Lerp(W.pedra, 0.05)
local TELHA_CINZA = W.pedra:Lerp(W.cinza, 0.35)
local TELHA_VERMELHA = W.tijolo:Lerp(W.vermelho, 0.35):Lerp(W.marrom, 0.3)

local function v(x0: number, x1: number, z0: number, z1: number, resto: { [string]: any }): any
	resto.x, resto.z = { x0, x1 }, { z0, z1 }
	return resto
end

local function b(
	vol: number,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	parede: string,
	porta: string,
	em: number
): any
	return { v = vol, x = { x0, x1 }, z = { z0, z1 }, parede = parede, porta = porta, em = em }
end

-- O mesmo revestimento em todos os lados.
local function todos(tipo: string): { [string]: string }
	return { f = tipo, t = tipo, e = tipo, d = tipo }
end

-- Jardineiras de flores na fachada: x0, x1, altura e z da parede.
local function floreiras(x0: number, x1: number, y: number, z: number): (Kit.Obra, Casa.Cores) -> ()
	return function(o: Kit.Obra, c: Casa.Cores)
		local g = o:grupo("Floreiras")
		g:enfeite("Floreira", x0, x1, y, y + 1.1, z - 1.7, z - 0.5, c.madeira:Lerp(W.preto, 0.2), Enum.Material.Wood)
		g:enfeite("Folhas", x0 + 0.2, x1 - 0.2, y + 0.9, y + 1.6, z - 1.6, z - 0.6, W.folha, Enum.Material.Grass)
		local n = math.floor((x1 - x0) / 0.8)
		for i = 1, n do
			local x = x0 + (i - 0.5) * (x1 - x0) / n
			local cor = if i % 3 == 0 then W.quartzo else W.vermelho
			local h = y + 1.4 + i * 7 % 3 * 0.15
			g:enfeite("Flor", x - 0.25, x + 0.25, h, h + 0.45, z - 1.75 + i % 2 * 0.4, z - 1.25 + i % 2 * 0.4, cor)
		end
	end
end

local Fichas = {}

Fichas.LISTA = {
	-- 1: cabana de toras, térrea, telhado verde-escuro e alpendre na frente
	["casa-encosta-1"] = {
		casa = {
			classe = "media",
			cores = {
				parede = CANELA,
				base = PEDRA,
				madeira = CANELA,
				caixilho = CREME,
				moldura = CREME,
				portao = ESCURA,
				porta = TELHA_VERDE,
				cozinha = TELHA_VERDE:Lerp(W.quartzo, 0.15),
				piso = MEL,
				faixa = ESCURA,
				telha = TELHA_VERDE,
				forro = MEL,
			},
			volumes = {
				v(-22, 5, 18, 42, {
					f = "janelas",
					t = "porta",
					e = "cega",
					acab = todos("tora"),
					teto = "duasx",
					inclina = 0.7,
					vao = true,
					oitao = { e = "tora", d = "tora" },
				}),
				v(5, 27, 16, 38, {
					garagem = { lado = "f", n = 2 },
					d = "altinha",
					acab = todos("tora"),
					teto = "duasz",
					inclina = 0.7,
					oitao = { f = "tora", t = "tora" },
				}),
				v(-22, 5, 10.5, 18, { aberto = true, h = 10, teto = "agua", inclina = 0.2 }),
			},
			cozinha = { v = 1, lado = "e", a = 31, largura = 12, ilha = 7 },
			banheiros = { b(1, -6, 5, 33, 42, "t", "e", 36.5) },
			porta = { v = 1, lado = "f", a = -10, largura = 5 },
			servico = 25,
			chamines = { { -24.6, 24, 27 } },
		},
		quintal = {
			sobe = -0.2,
			cerca = { estilo = "tora", cor = CANELA },
			caminho = { largura = 4.6, estilo = "ardosia", pontos = { { -10, -0.4 }, { -10, 9.8 } } },
			carros = { { x = 16, w = 20, ate = 15.4, estilo = "seixo" } },
			varandas = { { -25.5, 5.5, 42.5, 60 }, { 5.5, 27, 38.5, 60 } },
			guarda = "tora",
			madeira = CANELA,
			itens = {
				{ "lareira", -2, 52.4 },
				{ "mesa", 10.5, 52 },
				{ "balanco", 21, 52, 180 },
				{ "lenha", -25, 34, 90 },
			},
			arvores = { { "pinheiro", -25, 7.5 }, { "bordo", 1, 6.6 } },
			plantas = { "arbusto", "capim", "pedra", "flores" },
		},
	},
	-- 2: chalé alpino, pedra embaixo, madeira em cima e floreiras
	["casa-encosta-2"] = {
		casa = {
			classe = "media",
			cores = {
				parede = CREME,
				base = PEDRA,
				madeira = CEDRO,
				caixilho = W.quartzo,
				moldura = W.quartzo,
				portao = CEDRO,
				porta = CEDRO,
				cozinha = CREME,
				piso = PINHO,
				faixa = ESCURA,
				telha = TELHA_MARROM,
				forro = PINHO,
			},
			volumes = {
				v(-7, 19, 16, 40, {
					cor = "base",
					f = "janelas",
					t = "porta",
					d = "estreitas",
					acab = { f = "pedra", t = "pedra", d = "pedra" },
				}),
				v(-7, 21, 14, 42, {
					y = 12,
					cor = "madeira",
					f = "venezianas",
					t = "porta",
					e = "altinha",
					d = "janelas",
					acab = todos("ripa"),
					teto = "duasz",
					inclina = 0.7,
					avanco = 2.6,
					ponta = 4,
					oitao = { f = "ripa", t = "ripa" },
				}),
				v(-27, -7, 20, 40, {
					cor = "base",
					garagem = { lado = "f", n = 2 },
					e = "altinha",
					acab = { f = "pedra", e = "pedra", t = "pedra" },
					teto = "duasx",
					inclina = 0.55,
					oitao = { e = "ripa" },
				}),
			},
			escadas = { { x = { 13.5, 18.5 }, z = { 36, 21.6 }, y = 0 } },
			cozinha = { v = 1, lado = "t", a = -1, largura = 11, ilha = 6 },
			banheiros = { b(1, -7, 3, 16, 25, "f", "d", 21.5), b(2, -7, 4, 14, 23, "f", "d", 19) },
			paredes = {
				{ eixo = "x", pos = 27, a = { -7, 12.5 }, y = 12, portas = { 7 } },
				{ eixo = "z", pos = 12.5, a = { 27, 42 }, y = 12, portas = {} },
			},
			porta = { v = 1, lado = "f", a = 10 },
			servico = 28.5,
			sacadas = { { v = 2, lado = "t", a = { -7, 21 }, fundo = 5 } },
			chamines = { { -3, 28, 37, 24 } },
			extra = floreiras(-5.5, 19.5, 13.2, 14),
		},
		quintal = {
			sobe = -0.2,
			cerca = { estilo = "pedra", cor = CEDRO, direita = true },
			caminho = { largura = 5, estilo = "lajes", pontos = { { 10, -0.4 }, { 10, 15 } } },
			carros = { { x = -17, w = 18, ate = 19.4, estilo = "paralelepipedo" } },
			varandas = { { -27, 22, 40.5, 60 } },
			guarda = "xis",
			madeira = CEDRO,
			itens = { { "spa", -21, 53 }, { "mesa", -6, 52 }, { "espreguicadeiras", 13, 54 } },
			arvores = { { "pinheiro", 24.5, 9 }, { "cerejeira", -3.5, 8.6 } },
			plantas = { "hortensia", "flores", "lavanda", "arbusto" },
		},
	},
	-- 3: chalé em A, com a frente e os fundos de vidro, mezanino e garagem solta
	["casa-encosta-3"] = {
		casa = {
			classe = "media",
			cores = {
				parede = MEL,
				base = PEDRA_ESCURA,
				madeira = MEL,
				caixilho = PRETO,
				portao = PRETO,
				porta = PRETO,
				cozinha = PRETO,
				piso = PINHO,
				faixa = MEL,
				telha = TELHA_CHUMBO,
				forro = PINHO,
			},
			volumes = {
				v(0, 22, 14, 44, {
					cor = "madeira",
					f = "altas",
					t = "porta",
					acab = { f = "ripa", t = "ripa" },
					teto = "duasz",
					inclina = 1.45,
					avanco = 7,
					ponta = 3,
					vao = true,
					tirante = 7.5,
					oitao = { f = "vidro", t = "vidro" },
				}),
				v(-29, -9, 22, 42, {
					cor = "madeira",
					h = 11.4,
					garagem = { lado = "f", n = 2 },
					e = "altinha",
					acab = { f = "ripa", t = "ripa", e = "ripa", d = "ripa" },
					teto = "duasz",
					inclina = 1.1,
					avanco = 1,
					ponta = 2,
					oitao = { f = "ripa", t = "ripa" },
				}),
			},
			escadas = { { x = { 2.5, 7.5 }, z = { 40.4, 26 }, y = 0, solta = true } },
			mezaninos = { { x = { 0.5, 21.5 }, z = { 14.6, 26 }, y = 12, escada = { 2.5, 7.5 } } },
			cozinha = { v = 1, lado = "d", a = 37.2, largura = 12, ilha = 7 },
			banheiros = { b(1, 12, 22, 14, 23, "f", "e", 19.5) },
			porta = { v = 1, lado = "f", a = 6, largura = 5, vidro = true },
			chamines = { { 18.6, 28.4, 31 } },
		},
		quintal = {
			sobe = -0.2,
			cerca = { estilo = "tabuas", cor = MEL },
			caminho = { largura = 4.6, estilo = "ardosia", pontos = { { 6, -0.4 }, { 6, 13.2 } } },
			carros = { { x = -19, w = 18, ate = 21.4, estilo = "escuro" } },
			varandas = { { -29, -8.5, 42.5, 60 }, { -8.5, 29, 44.5, 60 } },
			guarda = "cabo",
			madeira = PINHO,
			itens = { { "lareira", -20, 52 }, { "espreguicadeiras", 3, 54 }, { "mesa", 21, 52 } },
			arvores = { { "pinheiro", 25, 8 }, { "pinheiro", -4.5, 12 } },
			plantas = { "capim", "pedra", "lavanda", "capim" },
		},
	},
	-- 4: madeira escura, duas empenas ligadas por um corredor de vidro
	["casa-encosta-4"] = {
		casa = {
			classe = "media",
			cores = {
				parede = CARVAO,
				base = PEDRA,
				madeira = CARVAO,
				caixilho = PRETO,
				portao = MEL,
				porta = MEL,
				cozinha = MEL,
				piso = MEL,
				faixa = PRETO,
				telha = TELHA_CINZA,
				forro = MEL,
			},
			volumes = {
				v(-27, -7, 12, 34, {
					garagem = { lado = "f", n = 2 },
					e = "fita",
					acab = todos("ripa"),
					teto = "duasz",
					inclina = 0.85,
					avanco = 0.8,
					oitao = { f = "ripa", t = "ripa" },
				}),
				v(0, 22, 16, 44, { f = "altas", t = "porta", acab = todos("ripa") }),
				v(0, 22, 16, 44, {
					y = 12,
					f = "altas",
					t = "porta",
					e = "altinha",
					acab = todos("ripa"),
					teto = "duasz",
					inclina = 0.85,
					avanco = 0.8,
					ponta = 2.4,
					vao = true,
					oitao = { f = "vidro", t = "vidro" },
				}),
				v(-7, 0, 18, 30, { h = 11.2, cor = "base", f = "altas", t = "altas" }),
			},
			escadas = { { x = { 16.5, 21.5 }, z = { 35.4, 21 }, y = 0 } },
			cozinha = { v = 2, lado = "e", a = 37.4, largura = 12, ilha = 7 },
			banheiros = { b(2, 6, 15, 16, 25, "f", "t", 10.5), b(3, 0, 8.5, 16, 25, "f", "d", 22) },
			paredes = {
				{ eixo = "x", pos = 29, a = { 0, 15.5 }, y = 12, portas = { 9 } },
				{ eixo = "z", pos = 15.5, a = { 29, 44 }, y = 12, portas = { 40 } },
			},
			porta = { v = 4, lado = "f", a = -3.5, largura = 4.4, vidro = true },
			servico = 26.5,
			sacadas = { { v = 3, lado = "t", a = { 0, 22 }, fundo = 5 } },
			chamines = { { 24.5, 30, 38 } },
		},
		quintal = {
			sobe = -0.2,
			cerca = { estilo = "xis", cor = CARVAO, direita = true },
			caminho = { largura = 4, estilo = "lajes", pontos = { { -3.5, -0.4 }, { -3.5, 17 } } },
			carros = { { x = -17, w = 18, ate = 11.4, estilo = "seixo" } },
			varandas = { { -27, -6.5, 34.5, 60 }, { -6.5, -0.5, 30.5, 60 }, { -0.5, 26.6, 44.5, 60 } },
			guarda = "vidro",
			madeira = MEL,
			itens = { { "spa", -20.5, 41 }, { "lareira", -18, 53 }, { "espreguicadeiras", 13, 54 } },
			arvores = { { "pinheiro", 24, 9 }, { "copada", 7, 9 } },
			plantas = { "capim", "agave", "pedra", "lavanda" },
		},
	},
	-- 5: madeira clara sobre pedra, telhado vermelho e alpendre comprido
	["casa-encosta-5"] = {
		casa = {
			classe = "media",
			cores = {
				parede = MEL,
				base = PEDRA,
				madeira = MEL,
				caixilho = ESCURA,
				moldura = ESCURA,
				portao = ESCURA,
				porta = ESCURA,
				cozinha = TELHA_VERMELHA,
				piso = CANELA,
				faixa = ESCURA,
				telha = TELHA_VERMELHA,
				forro = PINHO,
			},
			volumes = {
				v(-27, -1, 18, 42, {
					cor = "base",
					f = "grandes",
					t = "porta",
					e = "janelas",
					acab = todos("pedra"),
				}),
				v(-27, -1, 18, 42, {
					y = 12,
					cor = "madeira",
					f = "janelas",
					t = "porta",
					e = "janelas",
					d = "altinha",
					acab = todos("tora"),
					teto = "duasx",
					inclina = 0.75,
					avanco = 2.2,
					oitao = { e = "tora", d = "tora" },
				}),
				v(-1, 21, 22, 42, {
					cor = "madeira",
					garagem = { lado = "f", n = 2 },
					d = "altinha",
					acab = todos("tora"),
					teto = "duasx",
					inclina = 0.5,
					oitao = { d = "tora" },
				}),
				v(-27, -1, 10.5, 18, { aberto = true, h = 10, teto = "agua", inclina = 0.2 }),
			},
			escadas = { { x = { -26.5, -21.5 }, z = { 37, 22.6 }, y = 0 } },
			cozinha = { v = 1, lado = "t", a = -8, largura = 12, ilha = 7 },
			banheiros = { b(1, -11, -1, 18, 26, "f", "t", -8), b(2, -12, -1, 33, 42, "t", "e", 36) },
			paredes = { { eixo = "z", pos = -12, a = { 18, 33 }, y = 12, portas = { 26 } } },
			porta = { v = 1, lado = "f", a = -16 },
			servico = 31,
			sacadas = { { v = 2, lado = "t", a = { -27, -12 }, fundo = 5 } },
			chamines = { { -8, 27, 37, 24 } },
		},
		quintal = {
			sobe = -0.2,
			cerca = { estilo = "tora", cor = MEL, direita = true },
			caminho = { largura = 5, estilo = "paralelepipedo", pontos = { { -16, -0.4 }, { -16, 9.8 } } },
			carros = { { x = 10, w = 19, ate = 21.4, estilo = "ardosia" } },
			varandas = { { -28, 22, 42.5, 60 } },
			guarda = "ripa",
			madeira = MEL,
			itens = { { "pergola", -16.4, 52.8 }, { "spa", 15, 52 }, { "lareira", 1, 53 }, { "lenha", 24.6, 33, -90 } },
			arvores = { { "bordo", 25, 12 }, { "pinheiro", -25.5, 6.8 } },
			plantas = { "flores", "arbusto", "hortensia", "capim" },
		},
	},
} :: { [string]: Ficha }

return Fichas
