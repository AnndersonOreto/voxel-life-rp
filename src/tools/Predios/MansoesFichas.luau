--!strict
-- As 21 casas da Rua das Mansões (VOX-30), uma ficha para cada. x corre ao longo da rua, z
-- entra no terreno (0 = beira da calçada) e y = 0 é o piso da casa. O que cada campo faz está
-- em MansaoCasa (a casa) e MansaoQuintal (o terreno). Os testes conferem se tudo cabe.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Casa = require(script.Parent.MansaoCasa)
local Quintal = require(script.Parent.MansaoQuintal)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local W = Style.World

export type Ficha = { casa: Casa.Ficha, quintal: Quintal.Ficha }

local CLARA = W.quartzo:Lerp(W.branco, 0.25)
local AREIA = W.arenito:Lerp(W.quartzo, 0.5)
local CREME = W.betula:Lerp(W.quartzo, 0.6)
local GRAFITE = W.cinza:Lerp(W.pedra, 0.2)
local CONCRETO = W.cinzaClaro:Lerp(W.quartzo, 0.15)
local PEDRA = W.pedra:Lerp(W.cinza, 0.25)
local PEDRA_CLARA = W.pedra:Lerp(W.arenito, 0.4)
local CARVALHO = W.carvalho:Lerp(W.abeto, 0.35)
local CEDRO = W.carvalho:Lerp(W.tijolo, 0.4)
local ESCURA = W.abeto:Lerp(W.marrom, 0.5)
local TIJOLO = W.tijolo:Lerp(W.marrom, 0.2)
local PRETO = W.preto:Lerp(W.cinza, 0.35)
local AZULADA = W.azul:Lerp(W.cinza, 0.6):Lerp(W.quartzo, 0.2)
local OLIVA = W.verde:Lerp(W.cinza, 0.45):Lerp(W.arenito, 0.2)
local BARRO = W.terracota:Lerp(W.quartzo, 0.45)
local OCRE = W.amarelo:Lerp(W.arenito, 0.45):Lerp(W.quartzo, 0.3)
local MARINHO = W.azul:Lerp(W.preto, 0.45)
local VERDE_ESCURO = W.verde:Lerp(W.preto, 0.4)

-- Azulejos de piscina
local AGUA_CLARA = W.azulClaro:Lerp(W.quartzo, 0.45)
local TURQUESA = W.ciano:Lerp(W.quartzo, 0.3)
local ANIL = W.azul:Lerp(W.azulClaro, 0.45)
local VERDE_AGUA = W.ciano:Lerp(W.verde, 0.3):Lerp(W.quartzo, 0.25)
local PETROLEO = W.azul:Lerp(W.cinza, 0.5)

-- Volume: x0, x1, z0, z1 e o resto.
local function v(x0: number, x1: number, z0: number, z1: number, resto: { [string]: any }): any
	resto.x, resto.z = { x0, x1 }, { z0, z1 }
	return resto
end

-- Banheiro: volume, x0, x1, z0, z1, parede das peças, lado da porta e onde ela fica.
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

local Fichas = {}

Fichas.LISTA = {
	-- 1: casa de fazenda moderna, tábua branca e telhado de duas águas para a rua
	["mansao-1"] = {
		casa = {
			cores = {
				parede = CLARA,
				base = PEDRA_CLARA,
				madeira = CARVALHO,
				caixilho = PRETO,
				moldura = PRETO,
				portao = CARVALHO,
				porta = CARVALHO,
				cozinha = MARINHO,
			},
			volumes = {
				v(-20, 5, 28, 54, { f = "janelas", t = "porta", e = "janelas" }),
				v(-20, 5, 28, 54, {
					y = 12,
					f = "janelas",
					t = "janelas",
					e = "janelas",
					d = "altinha",
					teto = "duasz",
					inclina = 0.75,
				}),
				v(5, 26, 30, 54, { garagem = { lado = "f", n = 2 }, d = "altinha", teto = "duasx", inclina = 0.5 }),
				v(-20, 5, 20, 28, { aberto = true, h = 11 }),
			},
			escadas = { { x = { -19.5, -14.5 }, z = { 46, 31.6 }, y = 0 } },
			cozinha = { v = 1, lado = "t", a = -2, largura = 12, ilha = 8 },
			banheiros = { b(1, -7, 5, 28, 37, "f", "e", 34.6), b(2, -7, 5, 45, 54, "t", "e", 47.5) },
			paredes = { { eixo = "z", pos = -7, a = { 28, 45 }, y = 12, portas = { 36 } } },
			porta = { v = 1, lado = "f", a = -13 },
			servico = 40,
		},
		quintal = {
			sobe = 1.2,
			muro = { frente = "ripado", lados = "sebe", cor = CLARA },
			portao = -13,
			caminho = { estilo = "lajes", largura = 5, pontos = { { -13, 19.5 } } },
			carros = { { x = 15.5, w = 18, ate = 22, estilo = "seixo" } },
			pisos = { { 6.5, 24.5, 22, 29.5, "seixo" }, { -19, 4, 54.5, 58, "madeira" } },
			piscina = {
				forma = "reta",
				x = 2,
				z = 71.5,
				w = 22,
				d = 9,
				deck = { -13, 19, 58, 79 },
				estilo = "madeira",
				azulejo = AGUA_CLARA,
			},
			itens = { { "espreguicadeiras", 11, 61, 0 }, { "balanco", -17, 63, 90 } },
			jardim = {
				borda = { "lavanda", "capim", "arbusto" },
				arvores = { "oliveira", "frondosa" },
				fila = 15,
				frente = { "lavanda" },
				casa = { "hortensia", "bola" },
			},
		},
	},
	-- 2: térrea em L, telhado de quatro águas, garagem colada na rua
	["mansao-2"] = {
		casa = {
			cores = {
				parede = AREIA,
				base = PEDRA_CLARA,
				madeira = ESCURA,
				caixilho = ESCURA,
				moldura = CREME,
				portao = ESCURA,
				porta = ESCURA,
				piso = W.terracota,
				cozinha = CREME,
			},
			volumes = {
				v(-33, 6, 22, 44, { f = "janelas", t = "porta", teto = "quatro" }),
				v(6, 28, 30, 66, { f = "cega", d = "janelas", e = "porta", t = "janelas", teto = "quatro" }),
				v(6, 29, 8, 30, { garagem = { lado = "f", n = 2 }, d = "altinha", e = "altinha", teto = "quatro" }),
			},
			cozinha = { v = 1, lado = "e", a = 33, largura = 14, ilha = 8 },
			banheiros = { b(2, 16, 28, 57, 66, "t", "f", 22), b(1, -20, -8, 22, 31, "f", "t", -14) },
			paredes = { { eixo = "x", pos = 48, a = { 6, 28 }, y = 0, portas = { 11 } } },
			porta = { v = 1, lado = "f", a = -2.5, cobertura = "colunas" },
			servico = 26,
		},
		quintal = {
			sobe = 0.8,
			muro = { frente = "reboco", lados = "hera", cor = AREIA },
			portao = -2.5,
			caminho = { estilo = "terracota", largura = 6, pontos = { { -2.5, 16.4 } } },
			carros = { { x = 17.5, w = 21, ate = 7.4, estilo = "terracota" } },
			pisos = { { -32, 5, 44.5, 48, "terracota" } },
			piscina = {
				forma = "ele",
				x = -19.5,
				z = 62,
				w = 26,
				d = 17,
				deck = { -35, 4, 48, 74 },
				estilo = "terracota",
				azulejo = TURQUESA,
				borda = CREME,
			},
			itens = { { "churrasco", -20, 79, 0 }, { "espreguicadeiras", -1, 60, 90 }, { "fonte", -22, 11 } },
			jardim = {
				borda = { "rosa", "arbusto", "bola" },
				arvores = { "cipreste", "oliveira" },
				fila = 11,
				frente = { "bola", "rosa" },
				casa = { "lavanda", "agave" },
			},
		},
	},
	-- 3: cubos brancos, andar de cima atravessado, garagem para 3
	["mansao-3"] = {
		casa = {
			cores = {
				parede = CLARA,
				base = GRAFITE,
				madeira = CARVALHO,
				caixilho = PRETO,
				portao = GRAFITE,
				faixa = CLARA,
				cozinha = CARVALHO,
			},
			volumes = {
				v(-32, 4, 20, 42, { cor = "base", garagem = { lado = "f", n = 3 }, e = "fita" }),
				v(
					4,
					28,
					26,
					62,
					{ f = "altas", d = "altas", t = "porta", e = "altas", teto = "terraco", pedra = true }
				),
				v(
					-12,
					16,
					22,
					54,
					{ y = 12, f = "altas", t = "altas", e = "fita", d = "porta", beiral = 1.2, acab = { e = "ripa" } }
				),
			},
			escadas = { { x = { 4.5, 9.5 }, z = { 35.5, 49.9 }, y = 0 } },
			cozinha = { v = 2, lado = "d", a = 45, largura = 14, ilha = 8 },
			banheiros = { b(2, 4, 16, 53, 62, "t", "f", 12.8), b(3, -12, 0, 45, 54, "t", "f", -6) },
			paredes = { { eixo = "z", pos = 0, a = { 22, 45 }, y = 12, portas = { 30 } } },
			porta = { v = 2, lado = "f", a = 19, largura = 7, vidro = true, cobertura = "marquise" },
			servico = 28.6,
		},
		quintal = {
			sobe = 1.6,
			muro = { frente = "concreto", lados = "concreto", cor = CONCRETO },
			portao = 19,
			caminho = { estilo = "placas", largura = 7, pontos = { { 19, 20.4 } } },
			carros = { { x = -14, w = 32, ate = 14, estilo = "escuro" } },
			pisos = { { -31, 3, 14, 19.5, "escuro" }, { -30, 3.4, 42.6, 64, "marmore" } },
			piscina = {
				forma = "reta",
				x = -8.5,
				z = 74,
				w = 37,
				d = 9,
				deck = { -30, 26, 64, 80.2 },
				estilo = "marmore",
				azulejo = ANIL,
				borda = PRETO,
			},
			itens = { { "lareira", -21, 53 }, { "espreguicadeiras", 19, 74, -90 }, { "mesa", -4, 50 } },
			jardim = {
				borda = { "capim", "cubo" },
				arvores = { "palmeirinha", "copada" },
				fila = 14,
				frente = { "cubo" },
				casa = { "agave", "capim" },
			},
		},
	},
	-- 4: clássica, colunas de dois andares; garagem nos fundos, no fim de uma entrada comprida
	["mansao-4"] = {
		casa = {
			cores = {
				parede = CREME,
				base = W.quartzo,
				madeira = ESCURA,
				caixilho = W.quartzo,
				moldura = W.quartzo,
				portao = W.quartzo,
				porta = PRETO,
				cozinha = W.quartzo,
			},
			volumes = {
				v(-24, 14, 26, 50, { f = "janelas", t = "porta", e = "janelas", d = "janelas", pedra = true }),
				v(-24, 14, 26, 50, {
					y = 12,
					f = "janelas",
					t = "janelas",
					e = "janelas",
					d = "janelas",
					teto = "quatro",
					inclina = 0.45,
				}),
				v(8, 43, 60, 81.6, { garagem = { lado = "f", n = 3 }, e = "janelas", teto = "quatro" }),
			},
			escadas = { { x = { -23.5, -18.5 }, z = { 46, 31.6 }, y = 0 } },
			cozinha = { v = 1, lado = "t", a = 5, largura = 14, ilha = 9 },
			banheiros = { b(1, 2, 14, 26, 35, "f", "e", 32.6), b(2, 2, 14, 41, 50, "t", "e", 43.4) },
			paredes = {
				{ eixo = "z", pos = 2, a = { 26, 41 }, y = 12, portas = { 34 } },
				{ eixo = "z", pos = -11, a = { 26, 50 }, y = 12, portas = { 40 } },
			},
			porta = { v = 1, lado = "f", a = -5, largura = 7, cobertura = "portico" },
			chamines = { { -26.6, 40, 34 } },
		},
		quintal = {
			sobe = 1.8,
			muro = { frente = "grade", lados = "sebe", cor = CREME },
			portao = -5,
			caminho = { estilo = "travertino", largura = 8, pontos = { { -5, 18.4 } } },
			carros = { { x = 22.5, w = 11, ate = 48, estilo = "travertino" } },
			pisos = { { 9, 43, 48.2, 59.5, "travertino" }, { -23, 8.9, 50.6, 57, "travertino" } },
			piscina = {
				forma = "grega",
				x = -17,
				z = 70,
				w = 30,
				d = 15,
				deck = { -38.5, 1, 57, 83 },
				estilo = "travertino",
				azulejo = AGUA_CLARA,
			},
			itens = { { "fonte", -20, 11.5 }, { "espreguicadeiras", -37.4, 72, 90 } },
			canteiros = { { -2, 9, 9, 13, "rosa" }, { -2, 9, 17, 20.5, "rosa" } },
			jardim = {
				borda = { "bola", "rosa" },
				arvores = { "cipreste" },
				fila = 8,
				frente = { "cubo" },
				casa = { "bola" },
			},
		},
	},
	-- 5: torre de três andares com terraços para os dois lados
	["mansao-5"] = {
		casa = {
			cores = {
				parede = CLARA,
				base = PEDRA,
				madeira = CEDRO,
				caixilho = GRAFITE,
				portao = CEDRO,
				porta = CEDRO,
				cozinha = GRAFITE,
			},
			volumes = {
				v(-26, 12, 30, 54, { cor = "base", f = "altas", t = "porta", e = "estreitas", acab = { f = "pedra" } }),
				v(-26, 12, 30, 54, { y = 12, f = "fita", t = "altas", e = "estreitas", d = "porta", teto = "terraco" }),
				v(-26, 0, 30, 54, {
					y = 24,
					cor = "madeira",
					f = "altas",
					t = "altas",
					e = "estreitas",
					d = "porta",
					beiral = 2.2,
					acab = { f = "ripa", d = "ripa", e = "ripa" },
				}),
				v(12, 36, 32, 54, { garagem = { lado = "f", n = 2 }, d = "altinha", teto = "terraco" }),
			},
			escadas = {
				{ x = { -25.5, -20.5 }, z = { 50, 35.6 }, y = 0 },
				{ x = { -25.5, -20.5 }, z = { 50, 35.6 }, y = 12 },
			},
			cozinha = { v = 1, lado = "t", a = -9.4, largura = 13, ilha = 8 },
			banheiros = {
				b(1, 0, 12, 30, 39, "f", "e", 36.4),
				b(2, 0, 12, 45, 54, "t", "f", 6),
				b(3, -12, 0, 45, 54, "t", "f", -6),
			},
			paredes = { { eixo = "z", pos = -6, a = { 30, 54 }, y = 12, portas = { 38 } } },
			porta = { v = 1, lado = "f", a = -8, largura = 7, vidro = true, cobertura = "marquise" },
			servico = 46,
		},
		quintal = {
			sobe = 2.4,
			muro = { frente = "pedra", lados = "pedra", cor = PEDRA_CLARA },
			portao = -8,
			caminho = { estilo = "ardosia", largura = 6, pontos = { { -8, 24.4 } } },
			carros = { { x = 20, w = 21, ate = 24, estilo = "paralelepipedo" } },
			pisos = { { 12.5, 35, 24, 31.5, "paralelepipedo" }, { -25, 11, 54.6, 62, "ardosia" } },
			piscina = {
				forma = "feijao",
				x = -12,
				z = 80,
				w = 32,
				d = 19,
				deck = { -36, 10, 62, 97 },
				estilo = "madeiraClara",
				azulejo = VERDE_AGUA,
				borda = PEDRA_CLARA,
			},
			itens = { { "spa", 20, 64 }, { "pergola", 26, 82, 90 }, { "espreguicadeiras", -14, 66, 0 } },
			jardim = {
				borda = { "capim", "pedra", "arbusto" },
				arvores = { "pinheiro", "copada" },
				fila = 13,
				frente = { "capim", "agave" },
				casa = { "capim" },
			},
		},
	},
	-- 6: térrea no fundo do terreno, atrás de um jardim comprido com palmeiras
	["mansao-6"] = {
		casa = {
			cores = {
				parede = CLARA,
				base = PEDRA_CLARA,
				madeira = ESCURA,
				caixilho = ESCURA,
				moldura = AREIA,
				portao = ESCURA,
				porta = ESCURA,
				piso = W.terracota:Lerp(W.arenito, 0.3),
				cozinha = OLIVA,
			},
			volumes = {
				v(-30, 14, 66, 90, { f = "altas", t = "porta", e = "janelas", teto = "quatro", inclina = 0.42 }),
				v(-34, -14, 44, 66, { f = "janelas", e = "janelas", d = "altas", teto = "quatro", inclina = 0.42 }),
				v(14, 34, 64, 86, { garagem = { lado = "f", n = 2 }, d = "altinha", teto = "quatro", inclina = 0.42 }),
			},
			cozinha = { v = 1, lado = "t", a = 3, largura = 15, ilha = 10 },
			banheiros = { b(2, -34, -22, 44, 53, "f", "t", -28), b(1, -30, -18, 81, 90, "t", "d", 83.4) },
			porta = { v = 1, lado = "f", a = -4, largura = 8, cobertura = "pergola" },
			servico = 74,
		},
		quintal = {
			sobe = 2.6,
			muro = { frente = "hera", lados = "reboco", cor = CLARA },
			portao = -4,
			caminho = { estilo = "seixo", largura = 7, pontos = { { -4, 57.4 } } },
			carros = { { x = 19, w = 12, ate = 42, estilo = "seixo" } },
			pisos = { { 13, 32, 42.2, 63.5, "seixo" }, { -29, 13, 90.6, 94, "terracota" } },
			piscina = {
				forma = "reta",
				x = -6.5,
				z = 99,
				w = 32,
				d = 6,
				deck = { -24.4, 14, 94, 102.8 },
				estilo = "terracota",
				azulejo = ANIL,
				borda = CLARA,
			},
			itens = { { "lago", -22, 26 }, { "lareira", 28, 97 }, { "zen", -18, 12 } },
			arvores = {
				{ "palmeira", 10.4, 8 },
				{ "palmeira", 10.4, 18 },
				{ "palmeira", 10.4, 28 },
				{ "palmeira", 10.4, 38 },
				{ "palmeira", 2.6, 13 },
				{ "palmeira", 2.6, 23 },
				{ "palmeira", 2.6, 33 },
				{ "palmeira", 2.6, 43 },
				{ "palmeira", 28, 30 },
			},
			jardim = {
				borda = { "agave", "arbusto", "capim" },
				arvores = { "palmeira", "jacaranda" },
				fila = 13,
				frente = { "agave" },
				casa = { "agave", "flores" },
			},
		},
	},
	-- 7: mansão grande, com pátio de carros, fonte e garagem de lado
	["mansao-7"] = {
		casa = {
			cores = {
				parede = OCRE,
				base = W.quartzo,
				madeira = ESCURA,
				caixilho = W.quartzo,
				moldura = W.quartzo,
				portao = ESCURA,
				porta = ESCURA,
				cozinha = ESCURA,
			},
			volumes = {
				v(-34, 26, 56, 84, { f = "janelas", t = "porta", e = "janelas", d = "janelas", pedra = true }),
				v(
					-34,
					26,
					56,
					84,
					{ y = 12, f = "janelas", t = "porta", e = "janelas", d = "janelas", teto = "quatro", inclina = 0.5 }
				),
				v(
					14,
					34,
					20,
					56,
					{ garagem = { lado = "e", n = 3 }, f = "janelas", d = "altinha", teto = "quatro", inclina = 0.5 }
				),
			},
			escadas = { { x = { -33.5, -28.5 }, z = { 79, 64.6 }, y = 0 } },
			cozinha = { v = 1, lado = "t", a = 2, largura = 16, ilha = 11 },
			banheiros = {
				b(1, 14, 26, 75, 84, "t", "f", 20),
				b(2, 14, 26, 75, 84, "t", "e", 77.4),
				b(2, -8, 4, 75, 84, "t", "f", -2),
			},
			paredes = {
				{ eixo = "z", pos = 14, a = { 56, 75 }, y = 12, portas = { 66 } },
				{ eixo = "z", pos = -16, a = { 56, 84 }, y = 12, portas = { 66 } },
			},
			porta = { v = 1, lado = "f", a = -8, largura = 8, cobertura = "colunas" },
			servico = 20,
			sacadas = { { v = 2, lado = "t", a = { -32, -17 }, fundo = 6 } },
			chamines = { { -36.6, 60, 34 } },
		},
		quintal = {
			sobe = 2.4,
			muro = { frente = "grade", lados = "reboco", cor = OCRE },
			portao = -8,
			caminho = { estilo = "travertino", largura = 6, pontos = { { -8, 15.4 } } },
			carros = {
				{ x = -22, w = 13, ate = 16, estilo = "paralelepipedo" },
				{ x = 5, w = 12, ate = 16, estilo = "paralelepipedo" },
			},
			pisos = { { -31, 13.4, 16, 48.2, "paralelepipedo" }, { -30, 24, 84.6, 87, "travertino" } },
			piscina = {
				forma = "cruz",
				x = 0,
				z = 96,
				w = 40,
				d = 14,
				deck = { -28, 32, 87, 103.8 },
				estilo = "travertino",
				azulejo = TURQUESA,
			},
			itens = {
				{ "fonte", -8, 31 },
				{ "gazebo", -46, 94.5 },
				{ "espreguicadeiras", -26, 96, 90 },
				{ "churrasco", 41, 92, 90 },
			},
			canteiros = { { -31, -16, 50, 54, "rosa" }, { 0, 13, 50, 54, "rosa" } },
			jardim = {
				borda = { "bola", "hortensia", "cubo" },
				arvores = { "frondosa", "cipreste", "cipreste" },
				fila = 10,
				frente = { "bola" },
				casa = { "bola", "rosa" },
			},
		},
	},
	-- 8: grafite e cedro, andar de cima em balanço, abaixo do nível da rua
	["mansao-8"] = {
		casa = {
			cores = {
				parede = GRAFITE,
				base = PEDRA,
				madeira = CEDRO,
				caixilho = PRETO,
				portao = CEDRO,
				porta = CEDRO,
				faixa = GRAFITE,
				cozinha = CEDRO,
				piso = CARVALHO,
			},
			volumes = {
				v(-14, 10, 40, 76, { cor = "base", f = "altas", t = "porta", e = "estreitas", d = "altinha" }),
				v(-20, 18, 32, 72, {
					y = 12,
					f = "altas",
					t = "altas",
					e = "estreitas",
					d = "fita",
					beiral = 1.4,
					acab = { f = "ripa", e = "ripa" },
				}),
				v(10, 31, 40, 62, { garagem = { lado = "f", n = 2 }, d = "altinha" }),
			},
			escadas = { { x = { -13.5, -8.5 }, z = { 70, 55.6 }, y = 0 } },
			cozinha = { v = 1, lado = "d", a = 69, largura = 12, ilha = 8 },
			banheiros = {
				b(1, -14, -2, 40, 49, "f", "t", -5),
				b(2, 6, 18, 63, 72, "t", "e", 65.4),
				b(2, -20, -8, 32, 41, "f", "t", -12),
			},
			paredes = { { eixo = "z", pos = 4, a = { 32, 63 }, y = 12, portas = { 44 } } },
			porta = { v = 1, lado = "f", a = 4, largura = 7 },
			servico = 55,
		},
		quintal = {
			sobe = -1.4,
			muro = { frente = "ripado", lados = "concreto", cor = CEDRO },
			portao = -4,
			caminho = { estilo = "placas", largura = 6, pontos = { { -4, 24 }, { 4, 24 }, { 4, 39.5 } } },
			carros = { { x = 18.5, w = 16, ate = 24, estilo = "concreto" } },
			pisos = { { 10.5, 30, 24, 39.5, "concreto" }, { -14, 10, 76.6, 80, "escuro" } },
			piscina = {
				forma = "reta",
				x = -2,
				z = 89.8,
				w = 30,
				d = 11,
				deck = { -28, 19, 80, 98.6 },
				estilo = "escuro",
				azulejo = PETROLEO,
				borda = PRETO,
			},
			itens = { { "bar", 32, 84, 0 }, { "espreguicadeiras", -23, 90, 90 }, { "zen", -13, 16 } },
			jardim = {
				borda = { "capim", "agave", "capim" },
				arvores = { "bordo", "pinheiro" },
				fila = 13,
				frente = { "capim" },
				casa = { "agave", "pedra" },
			},
		},
	},
	-- 9: celeiro moderno, sala de pé-direito duplo e quadra de tênis
	["mansao-9"] = {
		casa = {
			cores = {
				parede = PRETO:Lerp(GRAFITE, 0.6),
				base = PEDRA_CLARA,
				madeira = CARVALHO,
				caixilho = PRETO,
				moldura = PRETO,
				portao = CARVALHO,
				porta = CARVALHO,
				cozinha = CLARA,
			},
			volumes = {
				v(-22, 2, 24, 60, {
					h = 24,
					f = "altas",
					t = "porta",
					e = "grandes",
					d = "cega",
					teto = "duasz",
					inclina = 0.7,
					acab = { f = "ripa" },
				}),
				v(2, 30, 34, 58, { t = "janelas", d = "grandes" }),
				v(2, 30, 34, 58, {
					y = 12,
					cor = "madeira",
					f = "porta",
					t = "grandes",
					d = "grandes",
					teto = "duasx",
					inclina = 0.7,
				}),
				v(8, 30, 12, 34, {
					cor = "base",
					garagem = { lado = "f", n = 2 },
					d = "altinha",
					e = "altinha",
					teto = "terraco",
					acab = { e = "pedra", d = "pedra", f = "pedra" },
				}),
			},
			escadas = { { x = { 24.5, 29.5 }, z = { 54, 39.6 }, y = 0 } },
			cozinha = { v = 2, lado = "t", a = 11, largura = 14, ilha = 9 },
			banheiros = { b(1, -22, -10, 51, 60, "t", "d", 53.4), b(3, 2, 14, 49, 58, "t", "d", 51.4) },
			paredes = { { eixo = "z", pos = 14, a = { 34, 49 }, y = 12, portas = { 40 } } },
			porta = { v = 1, lado = "f", a = -10, largura = 8, cobertura = "marquise" },
			servico = 14,
			chamines = { { -24.6, 40, 40 } },
		},
		quintal = {
			sobe = 1,
			muro = { frente = "pedra", lados = "sebe", cor = PEDRA_CLARA },
			portao = -10,
			caminho = { estilo = "madeira", largura = 7, pontos = { { -10, 18.4 } } },
			carros = { { x = 19, w = 19, ate = 11.5, estilo = "concreto" } },
			pisos = { { -9, 1, 60.6, 64, "madeira" }, { 3, 29, 58.6, 63, "lajes" } },
			piscina = {
				forma = "reta",
				x = -20,
				z = 74.5,
				w = 28,
				d = 11,
				deck = { -42, 0, 64, 84 },
				estilo = "madeira",
				azulejo = AGUA_CLARA,
				borda = PEDRA_CLARA,
			},
			itens = { { "tenis", 4, 98.5 }, { "pergola", 14, 73 }, { "churrasco", 34, 74, 90 }, { "balanco", -32, 20 } },
			jardim = {
				borda = { "capim", "lavanda", "arbusto" },
				arvores = { "copada", "pinheiro", "frondosa" },
				fila = 14,
				frente = { "capim", "lavanda" },
				casa = { "capim", "lavanda" },
			},
		},
	},
	-- 10: três andares em degraus, concreto e madeira
	["mansao-10"] = {
		casa = {
			cores = {
				parede = CONCRETO,
				base = CONCRETO:Lerp(W.cinza, 0.35),
				madeira = CARVALHO,
				caixilho = PRETO,
				portao = CARVALHO,
				porta = CARVALHO,
				faixa = CONCRETO,
				cozinha = CARVALHO,
			},
			volumes = {
				v(
					-30,
					4,
					30,
					58,
					{ cor = "base", f = "altas", t = "porta", e = "fita", teto = "terraco", pedra = true }
				),
				v(-30, 20, 36, 58, {
					y = 12,
					f = "porta",
					t = "altas",
					e = "fita",
					d = "altas",
					teto = "terraco",
					acab = { e = "ripa" },
				}),
				v(-30, -4, 36, 58, {
					y = 24,
					cor = "madeira",
					f = "altas",
					t = "altas",
					e = "fita",
					d = "porta",
					beiral = 2.6,
					acab = { f = "ripa", e = "ripa", t = "ripa" },
				}),
				v(4, 35, 28, 52, { cor = "base", garagem = { lado = "f", n = 3 }, d = "altinha", teto = "terraco" }),
			},
			escadas = {
				{ x = { -29.5, -24.5 }, z = { 54, 39.6 }, y = 0 },
				{ x = { -29.5, -24.5 }, z = { 54, 39.6 }, y = 12 },
			},
			cozinha = { v = 1, lado = "t", a = -5, largura = 14, ilha = 9 },
			banheiros = {
				b(1, -8, 4, 30, 39, "f", "e", 36.4),
				b(2, 8, 20, 49, 58, "t", "e", 51.4),
				b(3, -16, -4, 49, 58, "t", "e", 51.4),
			},
			paredes = { { eixo = "z", pos = -2, a = { 36, 58 }, y = 12, portas = { 42 } } },
			porta = { v = 1, lado = "f", a = -17, largura = 8, vidro = true, cobertura = "marquise" },
			servico = 45,
		},
		quintal = {
			sobe = 3,
			muro = { frente = "vidro", lados = "concreto", cor = CONCRETO },
			portao = -17,
			caminho = { estilo = "concreto", largura = 8, pontos = { { -17, 24.4 } } },
			carros = { { x = 19.5, w = 29, ate = 20, estilo = "escuro" } },
			pisos = { { 5, 34, 20, 27.5, "escuro" }, { -30, 18, 58.6, 66, "concreto" } },
			piscina = {
				forma = "ele",
				x = -10,
				z = 85,
				w = 34,
				d = 20,
				deck = { -36, 14, 66, 104 },
				estilo = "madeiraEscura",
				azulejo = ANIL,
				borda = CONCRETO,
			},
			itens = {
				{ "spa", 26, 70 },
				{ "lareira", 27, 93.5 },
				{ "espreguicadeiras", -10, 69.4 },
				{ "golfe", 27, 81 },
			},
			jardim = {
				borda = { "cubo", "capim", "agave" },
				arvores = { "palmeira", "palmeirinha" },
				fila = 12,
				frente = { "agave", "capim" },
				casa = { "cubo" },
			},
		},
	},
	-- 11: tijolo aparente, três andares e chaminé
	["mansao-11"] = {
		casa = {
			cores = {
				parede = TIJOLO,
				base = TIJOLO:Lerp(W.preto, 0.15),
				madeira = ESCURA,
				caixilho = W.quartzo,
				moldura = W.quartzo,
				portao = VERDE_ESCURO,
				porta = VERDE_ESCURO,
				cozinha = VERDE_ESCURO,
			},
			volumes = {
				v(-26, 2, 22, 48, { f = "janelas", t = "porta", e = "janelas" }),
				v(-26, 2, 22, 48, { y = 12, f = "janelas", t = "janelas", e = "janelas", d = "janelas" }),
				v(-26, 2, 22, 48, {
					y = 24,
					f = "janelas",
					t = "janelas",
					e = "janelas",
					d = "janelas",
					teto = "duasx",
					inclina = 0.7,
				}),
				v(2, 27, 28, 50, { garagem = { lado = "f", n = 2 }, d = "janelas", teto = "quatro", inclina = 0.6 }),
			},
			escadas = {
				{ x = { -25.5, -20.5 }, z = { 44, 29.6 }, y = 0 },
				{ x = { -25.5, -20.5 }, z = { 44, 29.6 }, y = 12 },
			},
			cozinha = { v = 1, lado = "t", a = -5, largura = 13, ilha = 8 },
			banheiros = {
				b(1, -10, 2, 22, 31, "f", "e", 28.4),
				b(2, -10, 2, 39, 48, "t", "e", 41.4),
				b(3, -10, 2, 39, 48, "t", "e", 41.4),
			},
			paredes = {
				{ eixo = "z", pos = -10, a = { 22, 39 }, y = 12, portas = { 30 } },
				{ eixo = "z", pos = -10, a = { 22, 39 }, y = 24, portas = { 30 } },
			},
			porta = { v = 1, lado = "f", a = -15.5, cobertura = "colunas" },
			servico = 34,
			chamines = { { -28.6, 38, 46 } },
		},
		quintal = {
			sobe = 1.8,
			muro = { frente = "tijolo", lados = "tijolo", cor = TIJOLO },
			portao = -15.5,
			caminho = { estilo = "tijolo", largura = 6, pontos = { { -15.5, 16.4 } } },
			carros = { { x = 14.5, w = 20, ate = 20, estilo = "tijolo" } },
			pisos = { { 4.5, 24.5, 20, 27.5, "tijolo" }, { -25, 1, 48.6, 58, "lajes" } },
			piscina = {
				forma = "redonda",
				x = 8,
				z = 77,
				w = 22,
				d = 22,
				deck = { -8, 24, 60, 93 },
				estilo = "tijolo",
				azulejo = TURQUESA,
			},
			itens = {
				{ "balanco", -26, 54, 90 },
				{ "horta", -22, 72 },
				{ "casinha", -28, 84 },
				{ "mesa", -14, 86 },
				{ "churrasco", 16, 56 },
			},
			jardim = {
				borda = { "hortensia", "flores", "arbusto" },
				arvores = { "bordo", "frondosa" },
				fila = 13,
				frente = { "hortensia", "bola" },
				casa = { "hortensia" },
			},
		},
	},
	-- 12: recuada, com a piscina na frente, escondida da rua por uma sebe
	["mansao-12"] = {
		casa = {
			cores = {
				parede = BARRO,
				base = PEDRA_CLARA,
				madeira = CARVALHO,
				caixilho = ESCURA,
				portao = CARVALHO,
				porta = CARVALHO,
				faixa = CREME,
				cozinha = CARVALHO,
			},
			volumes = {
				v(-22, 2, 56, 84, { f = "porta", t = "janelas", e = "estreitas" }),
				v(-22, 14, 56, 80, {
					y = 12,
					cor = "madeira",
					f = "altas",
					t = "grandes",
					e = "estreitas",
					d = "fita",
					beiral = 2,
					acab = { f = "ripa", d = "ripa" },
				}),
				v(2, 24, 58, 80, { garagem = { lado = "f", n = 2 }, d = "altinha", teto = "terraco" }),
			},
			escadas = { { x = { -21.5, -16.5 }, z = { 77, 62.6 }, y = 0 } },
			cozinha = { v = 1, lado = "t", a = -6, largura = 13, ilha = 8 },
			banheiros = { b(2, 2, 14, 71, 80, "t", "f", 8) },
			paredes = { { eixo = "z", pos = -3, a = { 56, 80 }, y = 12, portas = { 64 } } },
			porta = { v = 1, lado = "f", a = -2, largura = 5 },
			servico = 66,
		},
		quintal = {
			sobe = 1.6,
			muro = { frente = "sebe", lados = "reboco", cor = CREME },
			portao = -2,
			caminho = { estilo = "travertino", largura = 5, pontos = { { -2, 55.4 } } },
			carros = { { x = 14, w = 17, ate = 32, estilo = "travertino" } },
			pisos = { { 4, 23.5, 32, 57.5, "travertino" } },
			piscina = {
				forma = "reta",
				x = -14.5,
				z = 31,
				w = 11,
				d = 32,
				deck = { -23.4, -5.4, 9, 55.4 },
				estilo = "madeiraClara",
				azulejo = VERDE_AGUA,
				borda = CREME,
			},
			itens = { { "balanco", -8, 89 }, { "mesa", 12, 88 } },
			jardim = {
				borda = { "arbusto", "agave" },
				arvores = { "cipreste", "palmeirinha" },
				fila = 9,
				frente = {},
				casa = { "agave", "lavanda" },
			},
		},
	},
	-- 13: mediterrânea, venezianas verdes e telhado de quatro águas
	["mansao-13"] = {
		casa = {
			cores = {
				parede = BARRO:Lerp(CREME, 0.35),
				base = PEDRA_CLARA,
				madeira = ESCURA,
				caixilho = W.quartzo,
				moldura = CREME,
				portao = VERDE_ESCURO,
				porta = VERDE_ESCURO,
				piso = W.terracota,
				cozinha = CREME,
			},
			volumes = {
				v(-28, 4, 20, 44, { f = "venezianas", t = "porta", e = "venezianas", teto = "terraco" }),
				v(
					-28,
					-4,
					20,
					44,
					{ y = 12, f = "venezianas", t = "venezianas", e = "venezianas", d = "porta", teto = "quatro" }
				),
				v(4, 30, 24, 46, { garagem = { lado = "f", n = 2 }, d = "janelas", teto = "quatro" }),
			},
			escadas = { { x = { -27.5, -22.5 }, z = { 40, 25.6 }, y = 0 } },
			cozinha = { v = 1, lado = "t", a = -5, largura = 14, ilha = 8 },
			banheiros = { b(1, -8, 4, 20, 29, "f", "e", 26.4), b(2, -16, -4, 35, 44, "t", "f", -10) },
			porta = { v = 1, lado = "f", a = -15, cobertura = "pergola" },
			servico = 36,
		},
		quintal = {
			sobe = 1.8,
			muro = { frente = "hera", lados = "reboco", cor = CREME },
			portao = -15,
			caminho = { estilo = "terracota", largura = 5, pontos = { { -15, 14.4 } } },
			carros = { { x = 17, w = 22, ate = 16, estilo = "terracota" } },
			pisos = { { 6, 28, 16, 23.5, "terracota" }, { -27, 3, 44.6, 48, "terracota" } },
			piscina = {
				forma = "feijao",
				x = -14,
				z = 57,
				w = 26,
				d = 13,
				deck = { -37, 6, 48, 65.4 },
				estilo = "travertino",
				azulejo = TURQUESA,
				borda = BARRO,
			},
			itens = { { "gazebo", 27, 57.5 }, { "espreguicadeiras", -32.3, 57, 90 } },
			jardim = {
				borda = { "lavanda", "rosa", "agave" },
				arvores = { "cipreste", "oliveira", "cipreste" },
				fila = 9,
				frente = { "lavanda", "rosa" },
				casa = { "rosa" },
			},
		},
	},
	-- 14: térrea dos anos 60, em U em volta da piscina
	["mansao-14"] = {
		casa = {
			cores = {
				parede = CLARA,
				base = PEDRA,
				madeira = CEDRO,
				caixilho = CEDRO,
				portao = W.laranja:Lerp(W.tijolo, 0.4),
				porta = W.laranja:Lerp(W.tijolo, 0.4),
				faixa = CLARA,
				cozinha = CEDRO,
			},
			volumes = {
				v(
					-30,
					8,
					16,
					36,
					{ cor = "base", f = "altinha", t = "porta", e = "cega", beiral = 2.6, acab = { f = "pedra" } }
				),
				v(8, 30, 14, 36, { garagem = { lado = "f", n = 2 }, d = "altinha", beiral = 2.6 }),
				v(-30, -12, 36, 66, { d = "porta", t = "altinha", e = "altinha", f = "cega", beiral = 2.6 }),
				v(14, 30, 36, 66, { e = "porta", t = "altinha", d = "altinha", f = "cega", beiral = 2.6 }),
			},
			cozinha = { v = 1, lado = "e", a = 25, largura = 13, ilha = 8 },
			banheiros = { b(3, -30, -18, 57, 66, "t", "f", -24), b(4, 18, 30, 57, 66, "t", "f", 24) },
			paredes = { { eixo = "x", pos = 49, a = { -30, -12 }, y = 0, portas = { -26 } } },
			porta = { v = 1, lado = "f", a = 0, largura = 8 },
			servico = 22,
		},
		quintal = {
			sobe = 0.8,
			muro = { frente = "concreto", lados = "ripado", cor = CEDRO },
			portao = 0,
			caminho = { estilo = "placas", largura = 8, pontos = { { 0, 10.4 } } },
			carros = { { x = 19, w = 20, ate = 13.4, estilo = "concreto" } },
			piscina = {
				forma = "reta",
				x = 1,
				z = 52,
				w = 13,
				d = 22,
				deck = { -11.3, 13.3, 36.6, 74.6 },
				estilo = "concreto",
				azulejo = AGUA_CLARA,
				borda = CEDRO,
			},
			itens = { { "espreguicadeiras", 1, 68.6, 180 } },
			jardim = {
				borda = { "agave", "cacto", "pedra" },
				arvores = { "palmeira" },
				fila = 13,
				frente = { "agave", "cacto" },
				casa = { "agave" },
			},
		},
	},
	-- 15: tábua azul-acinzentada, varanda na frente inteira; garagem do outro lado
	["mansao-15"] = {
		casa = {
			cores = {
				parede = AZULADA,
				base = W.quartzo,
				madeira = CARVALHO,
				caixilho = W.quartzo,
				moldura = W.quartzo,
				portao = W.quartzo,
				porta = W.vermelho:Lerp(W.preto, 0.25),
				cozinha = W.quartzo,
			},
			volumes = {
				v(-8, 27, 28, 54, { f = "janelas", t = "porta", d = "janelas" }),
				v(-8, 27, 28, 54, {
					y = 12,
					f = "janelas",
					t = "janelas",
					e = "janelas",
					d = "janelas",
					teto = "duasx",
					inclina = 0.6,
				}),
				v(-30, -8, 32, 54, { garagem = { lado = "f", n = 2 }, e = "janelas", teto = "duasx", inclina = 0.6 }),
				v(-8, 27, 20, 28, { aberto = true, h = 11, cor = "base" }),
			},
			escadas = { { x = { 21.5, 26.5 }, z = { 50, 35.6 }, y = 0 } },
			cozinha = { v = 1, lado = "t", a = 0, largura = 14, ilha = 8 },
			banheiros = { b(1, -8, 4, 28, 37, "f", "d", 34.4), b(2, -8, 4, 45, 54, "t", "d", 47.4) },
			paredes = { { eixo = "z", pos = 4, a = { 28, 45 }, y = 12, portas = { 36 } } },
			porta = { v = 1, lado = "f", a = 12 },
			servico = 40.5,
		},
		quintal = {
			sobe = 1.4,
			muro = { frente = "grade", lados = "sebe", cor = W.quartzo },
			portao = 12,
			caminho = { estilo = "tijolo", largura = 5, pontos = { { 12, 19.4 } } },
			carros = { { x = -18.5, w = 19, ate = 24, estilo = "concreto" } },
			pisos = { { -28, -9, 24, 31.5, "concreto" }, { -7, 26, 54.6, 57, "madeira" } },
			piscina = {
				forma = "oitavada",
				x = 9,
				z = 67,
				w = 24,
				d = 13,
				deck = { -8, 28, 57, 76 },
				estilo = "madeira",
				azulejo = ANIL,
			},
			itens = { { "balanco", -18, 62 }, { "horta", -26, 72 }, { "mesa", -14, 71 } },
			jardim = {
				borda = { "hortensia", "bola", "flores" },
				arvores = { "cerejeira", "frondosa" },
				fila = 13,
				frente = { "hortensia" },
				casa = { "hortensia", "bola" },
			},
		},
	},
	-- 16: vidro e madeira, andar de cima passando por cima da garagem
	["mansao-16"] = {
		casa = {
			cores = {
				parede = CLARA,
				base = GRAFITE,
				madeira = CARVALHO,
				caixilho = PRETO,
				portao = GRAFITE,
				porta = GRAFITE,
				faixa = CLARA,
				cozinha = GRAFITE,
			},
			volumes = {
				v(-20, 3, 24, 52, { f = "altas", t = "porta", e = "altas", pedra = true }),
				v(-20, 20, 20, 44, {
					y = 12,
					cor = "madeira",
					f = "altas",
					t = "grandes",
					e = "altas",
					d = "estreitas",
					beiral = 2,
					acab = { f = "ripa", d = "ripa", t = "ripa" },
				}),
				v(3, 23, 26, 48, { cor = "base", garagem = { lado = "f", n = 2 }, d = "cega" }),
			},
			escadas = { { x = { -19.5, -14.5 }, z = { 40, 25.6 }, y = 0 } },
			cozinha = { v = 1, lado = "t", a = -3.4, largura = 11.6, ilha = 7 },
			banheiros = { b(2, 8, 20, 35, 44, "t", "e", 37.4) },
			paredes = { { eixo = "z", pos = -2, a = { 20, 44 }, y = 12, portas = { 28 } } },
			porta = { v = 1, lado = "f", a = -6, largura = 8, vidro = true },
			servico = 36,
		},
		quintal = {
			sobe = 1,
			muro = { frente = "vidro", lados = "ripado", cor = CARVALHO },
			portao = -6,
			caminho = { estilo = "placas", largura = 7, pontos = { { -6, 23.4 } } },
			carros = { { x = 13.5, w = 18, ate = 17, estilo = "ardosia" } },
			pisos = { { 4.5, 22.5, 17, 25.5, "ardosia" }, { -19, 2, 52.6, 57, "ardosia" } },
			piscina = {
				forma = "reta",
				x = 0,
				z = 68,
				w = 32,
				d = 8,
				deck = { -20, 23, 57, 76 },
				estilo = "ardosia",
				azulejo = PETROLEO,
				borda = GRAFITE,
			},
			itens = { { "lareira", 15, 55.4 } },
			jardim = {
				borda = { "capim", "cubo" },
				arvores = { "bordo", "oliveira" },
				fila = 12,
				frente = { "cubo", "capim" },
				casa = { "capim" },
			},
		},
	},
	-- 17: a menor da rua, um andar só
	["mansao-17"] = {
		casa = {
			cores = {
				parede = OLIVA,
				base = PEDRA_CLARA,
				madeira = CARVALHO,
				caixilho = CREME,
				moldura = CREME,
				portao = CREME,
				porta = CARVALHO,
				cozinha = CREME,
			},
			volumes = {
				v(
					-16,
					3,
					16,
					41,
					{ f = "janelas", t = "janelas", e = "porta", teto = "duasz", inclina = 0.7, acab = { f = "pedra" } }
				),
				v(
					3,
					22,
					12,
					34,
					{ garagem = { lado = "f", n = 2 }, d = "janelas", t = "janelas", teto = "duasx", inclina = 0.6 }
				),
			},
			cozinha = { v = 1, lado = "t", a = -3.6, largura = 12, ilha = 7 },
			banheiros = { b(1, -16, -4.6, 16, 25, "f", "t", -8.4) },
			porta = { v = 1, lado = "f", a = -0.7, largura = 4.4, cobertura = "oitao" },
			servico = 28,
		},
		quintal = {
			sobe = 0.6,
			muro = { frente = "ripado", lados = "sebe", cor = CREME },
			portao = -0.7,
			caminho = { estilo = "seixo", largura = 4.4, pontos = { { -0.7, 10.4 } } },
			carros = { { x = 13, w = 17, ate = 11.4, estilo = "lajes" } },
			pisos = { { -3, 14, 41.6, 56, "madeira" } },
			itens = { { "spa", 9, 48 }, { "mesa", 0, 47 } },
			jardim = {
				borda = { "flores", "hortensia", "arbusto" },
				arvores = { "cerejeira", "copada" },
				fila = 12,
				frente = { "flores", "lavanda" },
				casa = { "flores", "hortensia" },
			},
		},
	},
	-- 18: dois andares, com o jardim da piscina um nível abaixo
	["mansao-18"] = {
		casa = {
			cores = {
				parede = CREME,
				base = W.arenito,
				madeira = CEDRO,
				caixilho = ESCURA,
				portao = CEDRO,
				porta = CEDRO,
				faixa = CREME,
				cozinha = CEDRO,
			},
			volumes = {
				v(
					-21,
					2,
					20,
					46,
					{ cor = "base", f = "grandes", t = "porta", e = "estreitas", acab = { f = "pedra", e = "pedra" } }
				),
				v(-21, 14, 22, 46, { y = 12, f = "fita", t = "altas", e = "fita", d = "fita", beiral = 3 }),
				v(2, 23, 24, 46, { garagem = { lado = "f", n = 2 }, d = "altinha", t = "janelas" }),
			},
			escadas = { { x = { -20.5, -15.5 }, z = { 42, 27.6 }, y = 0 } },
			cozinha = { v = 1, lado = "t", a = -4, largura = 11, ilha = 7 },
			banheiros = { b(2, 2, 14, 37, 46, "t", "e", 39.4) },
			paredes = { { eixo = "z", pos = -8, a = { 22, 46 }, y = 12, portas = { 32 } } },
			porta = { v = 1, lado = "f", a = -8, cobertura = "marquise" },
			servico = 34,
		},
		quintal = {
			sobe = 1.6,
			muro = { frente = "pedra", lados = "reboco", cor = CREME, fundura = 12 },
			portao = -8,
			caminho = { estilo = "travertino", largura = 6, pontos = { { -8, 14.4 } } },
			carros = { { x = 12.5, w = 18, ate = 17, estilo = "tijolo" } },
			pisos = { { 3.5, 21.5, 17, 23.5, "tijolo" }, { -19, 20, 46.6, 52.8, "travertino" } },
			nivel = { z = 53.4, y = -5, escada = -13 },
			piscina = {
				forma = "reta",
				x = 4,
				z = 66,
				w = 24,
				d = 8,
				deck = { -18, 21, 56, 73 },
				estilo = "travertino",
				azulejo = AGUA_CLARA,
			},
			jardim = {
				borda = { "bola", "capim" },
				arvores = { "palmeirinha", "jacaranda" },
				fila = 12,
				frente = { "bola" },
				casa = { "lavanda" },
			},
		},
	},
	-- 19: três andares e terraço no alto, com vista por cima da rua de baixo
	["mansao-19"] = {
		casa = {
			cores = {
				parede = CLARA,
				base = CLARA:Lerp(W.cinzaClaro, 0.5),
				madeira = ESCURA,
				caixilho = MARINHO,
				portao = MARINHO,
				porta = MARINHO,
				faixa = CLARA,
				cozinha = MARINHO,
			},
			volumes = {
				v(-24, 2, 26, 54, { f = "grandes", t = "porta", e = "estreitas", pedra = true }),
				v(
					-24,
					2,
					26,
					54,
					{ y = 12, f = "grandes", t = "altas", e = "estreitas", d = "porta", teto = "terraco" }
				),
				v(
					-24,
					-4,
					30,
					54,
					{ y = 24, f = "porta", t = "altas", e = "estreitas", d = "grandes", teto = "terraco", beiral = 1.5 }
				),
				v(2, 25, 30, 52, { garagem = { lado = "f", n = 2 }, d = "altinha", teto = "terraco" }),
			},
			escadas = {
				{ x = { -23.5, -18.5 }, z = { 50, 35.6 }, y = 0 },
				{ x = { -23.5, -18.5 }, z = { 50, 35.6 }, y = 12 },
			},
			cozinha = { v = 1, lado = "t", a = -5, largura = 13, ilha = 8 },
			banheiros = { b(2, -10, 2, 45, 54, "t", "e", 47.4), b(3, -16, -4, 45, 54, "t", "f", -8) },
			porta = { v = 1, lado = "f", a = -8, largura = 7, cobertura = "colunas" },
			servico = 38,
		},
		quintal = {
			sobe = 1.4,
			muro = { frente = "reboco", lados = "hera", cor = CLARA },
			portao = -8,
			caminho = { estilo = "marmore", largura = 6, pontos = { { -8, 20.4 } } },
			carros = { { x = 14, w = 20, ate = 22, estilo = "marmore" } },
			pisos = { { 4, 24, 22, 29.5, "marmore" }, { -23, 1, 54.6, 58, "marmore" } },
			piscina = {
				forma = "oitavada",
				x = 5,
				z = 69,
				w = 28,
				d = 13,
				deck = { -22, 24, 58, 78 },
				estilo = "marmore",
				azulejo = TURQUESA,
				borda = MARINHO,
			},
			itens = { { "espreguicadeiras", -17, 68, 90 } },
			jardim = {
				borda = { "cubo", "rosa" },
				arvores = { "palmeira", "cipreste" },
				fila = 11,
				frente = { "cubo", "rosa" },
				casa = { "cubo" },
			},
		},
	},
	-- 20: pavilhão de vidro, térreo, com a vista toda nos fundos
	["mansao-20"] = {
		casa = {
			cores = {
				parede = GRAFITE:Lerp(PRETO, 0.4),
				base = PEDRA,
				madeira = CARVALHO,
				caixilho = PRETO,
				portao = PRETO,
				porta = CARVALHO,
				faixa = GRAFITE,
				cozinha = CARVALHO,
			},
			volumes = {
				v(-21, 25, 36, 56, { f = "altas", t = "porta", e = "altas", d = "altas", beiral = 3.4, pedra = true }),
				v(6, 25, 14, 36, {
					cor = "base",
					garagem = { lado = "f", n = 2 },
					e = "cega",
					d = "cega",
					acab = { e = "pedra", d = "pedra" },
				}),
			},
			cozinha = { v = 1, lado = "e", a = 46, largura = 14, ilha = 9 },
			banheiros = { b(1, 13, 25, 47, 56, "t", "e", 49.4) },
			porta = { v = 1, lado = "f", a = -3, largura = 8 },
			servico = 16,
		},
		quintal = {
			sobe = 0.8,
			muro = { frente = "concreto", lados = "vidro", cor = GRAFITE },
			portao = -3,
			caminho = { estilo = "placas", largura = 6, pontos = { { -3, 30.4 } } },
			carros = { { x = 15.5, w = 17, ate = 13.4, estilo = "escuro" } },
			pisos = { { -20, 24, 56.6, 59, "escuro" } },
			piscina = {
				forma = "reta",
				x = 3,
				z = 69,
				w = 36,
				d = 8,
				deck = { -21, 26, 59, 75.6 },
				estilo = "escuro",
				azulejo = PETROLEO,
				borda = GRAFITE,
			},
			itens = { { "zen", -14, 20 } },
			jardim = {
				borda = { "capim", "pedra", "agave" },
				arvores = { "bordo", "pinheiro" },
				fila = 14,
				frente = { "capim", "pedra" },
				casa = { "agave" },
			},
		},
	},
	-- 21: a Mansão do Alto, a maior de todas, no fim da rua
	["mansao-21"] = {
		casa = {
			cores = {
				parede = CLARA,
				base = W.quartzo,
				madeira = ESCURA,
				caixilho = W.quartzo,
				moldura = AREIA,
				portao = ESCURA,
				porta = ESCURA,
				cozinha = ESCURA,
			},
			volumes = {
				v(-30, 30, 56, 88, { f = "janelas", t = "porta", e = "janelas", d = "janelas", pedra = true }),
				v(
					-30,
					30,
					56,
					88,
					{ y = 12, f = "janelas", t = "janelas", e = "janelas", d = "janelas", teto = "terraco" }
				),
				v(
					-18,
					18,
					56,
					88,
					{ y = 24, f = "janelas", t = "altas", e = "porta", d = "porta", teto = "quatro", inclina = 0.55 }
				),
				v(-58, -30, 60, 84, { f = "altas", t = "porta", e = "janelas" }),
				v(
					-58,
					-30,
					60,
					84,
					{ y = 12, f = "janelas", t = "janelas", e = "janelas", teto = "quatro", inclina = 0.5 }
				),
				v(30, 56, 60, 84, { f = "altas", t = "porta", d = "janelas" }),
				v(
					30,
					56,
					60,
					84,
					{ y = 12, f = "janelas", t = "janelas", d = "janelas", teto = "quatro", inclina = 0.5 }
				),
				v(
					46,
					70,
					8,
					60,
					{ garagem = { lado = "e", n = 5 }, f = "janelas", d = "altinha", teto = "quatro", inclina = 0.5 }
				),
			},
			escadas = {
				{ x = { -9, -4 }, z = { 82, 67.6 }, y = 0 },
				{ x = { -9, -4 }, z = { 82, 67.6 }, y = 12 },
			},
			cozinha = { v = 1, lado = "t", a = 14, largura = 18, ilha = 13 },
			banheiros = {
				b(1, 18, 30, 56, 65, "f", "e", 62.4),
				b(1, -30, -18, 56, 65, "f", "d", 62.4),
				b(2, 18, 30, 79, 88, "t", "e", 81.4),
				b(3, 6, 18, 79, 88, "t", "e", 81.4),
				b(5, -58, -46, 75, 84, "t", "d", 77.4),
				b(7, 44, 56, 75, 84, "t", "e", 77.4),
			},
			paredes = {
				{ eixo = "z", pos = -20, a = { 56, 88 }, y = 12, portas = { 62 } },
				{ eixo = "z", pos = 18, a = { 56, 79 }, y = 12, portas = { 72 } },
				{ eixo = "z", pos = 6, a = { 56, 79 }, y = 24, portas = { 64 } },
			},
			porta = { v = 1, lado = "f", a = 0, largura = 8, cobertura = "portico" },
			servico = 51,
		},
		quintal = {
			largo = true,
			sobe = 3,
			muro = { frente = "grade", lados = "hera", cor = CLARA, fundura = 12 },
			portao = 0,
			caminho = { estilo = "travertino", largura = 7, pontos = { { 0, 15 } } },
			carros = {
				{ x = -24, w = 13, ate = 18, estilo = "paralelepipedo" },
				{ x = 24, w = 13, ate = 18, estilo = "paralelepipedo" },
			},
			curvas = {
				{
					pontos = {
						{ -24, 17 },
						{ -23.4, 24 },
						{ -21, 31 },
						{ -16, 37 },
						{ -8.5, 40.8 },
						{ 0, 42 },
						{ 8.5, 40.8 },
						{ 16, 37 },
						{ 21, 31 },
						{ 23.4, 24 },
						{ 24, 17 },
					},
					w = 13,
					estilo = "paralelepipedo",
				},
			},
			pisos = { { 29, 45.4, 8, 59.4, "paralelepipedo" }, { -57, 55, 88.6, 92, "travertino" } },
			piscina = {
				forma = "cruz",
				x = 26,
				z = 110,
				w = 50,
				d = 18,
				deck = { -6, 56, 92, 124 },
				estilo = "travertino",
				azulejo = AGUA_CLARA,
			},
			itens = {
				{ "fonte", 0, 25 },
				{ "tenis", -42, 113.5 },
				{ "gazebo", 65.6, 94 },
				{ "bar", 65.4, 112, 90 },
				{ "espreguicadeiras", 14, 95.6 },
				{ "espreguicadeiras", 40, 95.6 },
				{ "lago", -56, 20 },
				{ "pergola", -56, 40 },
			},
			canteiros = { { -29, -12, 50.5, 54.4, "rosa" }, { 12, 28, 50.5, 54.4, "rosa" } },
			jardim = {
				borda = { "bola", "hortensia", "cubo" },
				arvores = { "cipreste", "frondosa", "palmeira" },
				fila = 11,
				frente = { "bola", "rosa" },
				casa = { "bola", "rosa", "hortensia" },
			},
		},
	},
} :: { [string]: Ficha }

return Fichas
