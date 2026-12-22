--!strict
-- Prefeitura (VOX-29), pedido de 22/12: ocupa a quadra inteira e tem que ser lembrada só pelo
-- formato. Branco e mármore por fora, madeira antiga por dentro, vidro azul.
--
--   Térreo        recuado, atrás de colunas de ponta fina: saguão, atendimento, votação
--                 (urnas), Tesouro e candidaturas, sala de imprensa e o mural de leis.
--   Piso nobre    bloco suspenso sobre a entrada, com lâminas brancas na frente: Salão Verde
--                 e Salão Azul no meio, Câmara dos Deputados (oeste) e Senado (leste).
--   Cobertura     terraço com a cuia (Câmara) e a cúpula (Senado), que são o teto dos plenários.
--   Torres        duas, com o vão aberto entre elas e duas pontes: gabinetes, secretarias.
--   Topo          bloco que liga as torres: gabinete presidencial, com sacada para a praça.
--
-- Lote de 238 x 168, com o meio em (0, 0). z negativo = Avenida Central e praça. A praça da
-- frente, o heliponto, os jardins e o estacionamento ficam em PrefeituraPraca.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Praca = require(script.Parent.PrefeituraPraca)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local MARMORE = Enum.Material.Marble
local LENHO = Enum.Material.Wood
local TECIDO = Enum.Material.Fabric

local Prefeitura = {}

Prefeitura.LARGURA = 238
Prefeitura.FUNDO = 168

local BRANCO = World.quartzo
local INTERNA = World.quartzo:Lerp(World.arenito, 0.25)
local MADEIRA = World.marrom
local MADEIRA2 = World.abeto
local OURO = World.latao
local VERDE = World.verde
local AZUL = World.azul

local PISO = 4.2 -- térreo
local TETO = 17.2
local NOBRE = 18.2 -- piso nobre
local TETO_N = 33.2
local COB = 34.2 -- cobertura = 1º andar das torres
local A2 = 47.2
local A3 = 60.2
local TOPO = 73.2 -- gabinete presidencial
local TETO_T = 86.2

Prefeitura.NIVEIS = { terreo = PISO, nobre = NOBRE, cobertura = COB, a2 = A2, a3 = A3, topo = TOPO }

-- Escada de cada torre (x para o lado leste; a do oeste é o espelho).
local NUCLEO = { 9, 25, 29, 43.5 }
local ESCADA_NOBRE = { -7.5, 7.5, -4, 24 } -- furo da escada principal no piso nobre
local PLENARIO_X, PLENARIO_Z = 49, 10 -- meio de cada plenário

---------------------------------------------------------------------------------------------
-- Ajudas

local function em(o: Kit.Obra, x: number, y: number, z: number, graus: number?): Kit.Obra
	return o:em(CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(graus or 0), 0))
end

-- Intervalo espelhado: s = 1 (leste) ou -1 (oeste).
local function lados(s: number, a: number, b: number): (number, number)
	return math.min(s * a, s * b), math.max(s * a, s * b)
end

local function cx(
	o: Kit.Obra,
	s: number,
	nome: string,
	a: number,
	b: number,
	y0: number,
	y1: number,
	z0: number,
	z1: number,
	cor: Color3,
	mat: Enum.Material?,
	colide: boolean?
): Part
	local x0, x1 = lados(s, a, b)
	return o:caixa(nome, x0, x1, y0, y1, z0, z1, cor, mat, colide)
end

local function vx(s: number, a: number, b: number, y0: number, y1: number): Kit.Vao
	local x0, x1 = lados(s, a, b)
	return { x0, x1, y0, y1 }
end

-- Vidro azul das fachadas.
local function azulado(o: Kit.Obra, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number)
	local p = o:vidro(x0, x1, y0, y1, z0, z1)
	p.Color = World.azulClaro
	p.Transparency = 0.45
end

-- Janela azul num vão, com caixilho branco no meio.
local function janela(o: Kit.Obra, eixo: string, pos: number, v: Kit.Vao)
	local f = o:naParede(eixo, pos, (v[1] + v[2]) / 2)
	local m = (v[2] - v[1]) / 2
	azulado(f, -m, m, v[3], v[4], -0.12, 0.12)
	f:enfeite("Caixilho", -0.12, 0.12, v[3], v[4], -0.25, 0.25, BRANCO)
end

-- Parede com janelas (vidro azul) e passagens (só o vão).
local function paredeCom(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	a0: number,
	a1: number,
	y0: number,
	y1: number,
	esp: number,
	janelas: { Kit.Vao },
	passagens: { Kit.Vao }?
)
	local vaos = table.clone(janelas)
	for _, p in passagens or {} do
		table.insert(vaos, p)
	end
	o:parede(eixo, pos, a0, a1, y0, y1, esp, BRANCO, vaos)
	for _, j in janelas do
		janela(o, eixo, pos, j)
	end
end

-- Painel de madeira antiga na parede, com réguas. `lado`: 1 = na face de +pos.
local function lambri(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	lado: number,
	a0: number,
	a1: number,
	y: number,
	altura: number,
	vaos: { Kit.Vao }?
)
	for _, r in Kit.recortar(a0, a1, y, y + altura, vaos or {}) do
		local f = o:naParede(eixo, pos, (r[1] + r[2]) / 2)
		local m = (r[2] - r[1]) / 2
		local z0, z1 = lados(lado, 0, 0.2)
		f:enfeite("Lambri", -m, m, r[3], r[4], z0, z1, MADEIRA, LENHO)
		if r[4] > y + altura - 0.01 then
			z0, z1 = lados(lado, 0, 0.35)
			f:enfeite("Friso", -m, m, r[4], r[4] + 0.3, z0, z1, OURO)
		end
	end
end

local function placa(o: Kit.Obra, texto: string, x: number, y: number, z: number, graus: number, largura: number)
	em(o, x, y, z, graus):letreiro(texto, 0, 0, 0, largura, 1.5, MADEIRA, World.branco)
end

local function piso(
	o: Kit.Obra,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	y: number,
	cor: Color3,
	mat: Enum.Material
)
	local p = o:enfeite("Piso", x0, x1, y, y + 0.06, z0, z1, cor, mat)
	if mat == MARMORE then
		-- a textura do mármore é cinza: meio transparente sobre o branco, o piso fica claro
		p.Transparency = 0.5
	end
end

-- Coluna de ponta fina em cima e embaixo, larga perto da base (como as do Alvorada).
local function coluna(o: Kit.Obra, x: number, z: number, y0: number, y1: number, meia: number)
	local ym = y0 + (y1 - y0) * 0.36
	o:frontao(x - meia, x + meia, ym, y1 + 0.6, z - 0.7, z + 0.7, BRANCO)
	o:em(CFrame.new(x, ym, z) * CFrame.Angles(0, 0, math.pi)):frontao(-meia, meia, 0, ym - y0 + 0.3, -0.7, 0.7, BRANCO)
end

-- Casca de revolução em facetas, pelo perfil { raio, altura } (cúpula e cuia).
local function casca(o: Kit.Obra, perfil: { { number } }, n: number, esp: number, cor: Color3)
	local function p(i: number, k: number): Vector3
		local a = (k + 0.5) * 2 * math.pi / n
		local r = perfil[i][1]
		return o.cf:PointToWorldSpace(Vector3.new(math.cos(a) * r, perfil[i][2], math.sin(a) * r))
	end
	for i = 1, #perfil - 1 do
		for k = 0, n - 1 do
			local a, b, c, d = p(i, k), p(i, k + 1), p(i + 1, k + 1), p(i + 1, k)
			Pecas.triangulo(o.pai, "Casca", a, b, c, esp, cor, Mat.built)
			if perfil[i + 1][1] > 0.05 then
				Pecas.triangulo(o.pai, "Casca", a, c, d, esp, cor, Mat.built)
			end
		end
	end
end

-- Furo redondo (em retângulos) de raio r em volta de (x, z).
local function furoRedondo(x: number, z: number, r: number): { Kit.Vao }
	local furos: { Kit.Vao } = {}
	for _, g in { 8, 16, 24, 32, 40, 48, 56, 64, 72, 82 } do
		local a, b = math.cos(math.rad(g)) * r, math.sin(math.rad(g)) * r
		table.insert(furos, { x - a, x + a, z - b, z + b })
	end
	return furos
end

local function aro(o: Kit.Obra, raio: number, y: number, altura: number, n: number, cor: Color3)
	for i = 1, n do
		local a, b = (i - 0.5) * 2 * math.pi / n, (i + 0.5) * 2 * math.pi / n
		o:barra(
			"Aro",
			Vector3.new(math.cos(a) * raio, y, math.sin(a) * raio),
			Vector3.new(math.cos(b) * raio, y, math.sin(b) * raio),
			0.5,
			altura,
			cor
		)
	end
end

---------------------------------------------------------------------------------------------
-- Casca do prédio

local function furosDosNucleos(): { Kit.Vao }
	local furos: { Kit.Vao } = {}
	for _, s in { -1, 1 } do
		local a, b = lados(s, NUCLEO[1], NUCLEO[2])
		table.insert(furos, { a, b, NUCLEO[3], NUCLEO[4] })
	end
	return furos
end

-- Um andar da escada da torre: dois lances com patamar no meio.
local function escada(o: Kit.Obra, s: number, y0: number, y1: number)
	local ym = (y0 + y1) / 2
	local a, b = lados(s, 9, 16.5)
	o:lance(a, b, 29, 39, y0, ym, nil, BRANCO)
	a, b = lados(s, 17.5, 25)
	o:lance(a, b, 39, 29, ym, y1, nil, BRANCO)
	cx(o, s, "Patamar", 9, 25, ym - 0.6, ym, 39, 43.5, BRANCO)
	cx(o, s, "Divisa", 16.5, 17.5, y0, y1, 29.4, 39, INTERNA)
	o:luminaria(s * 17, y1 - 0.9 + (y1 - y0) / 2 - 0.4, 42.6, 5, 1, 18, 0.35)
end

local function terreoDeFora(o: Kit.Obra)
	-- embasamento e terraço da entrada
	o:caixa("Embasamento", -60, 60, -1, PISO, -28, 44.6, BRANCO)
	for _, s in { -1, 1 } do
		-- guarda-corpo na beira do terraço, fora das escadas
		local a, b = lados(s, 36.4, 59.8)
		o:guarda("x", -27.6, a, b, PISO, World.cinza)
		o:guarda("z", s * 59.6, -27.6, 12, PISO, World.cinza)
		o:guarda("z", s * 59.6, 20, 44.4, PISO, World.cinza)
		for _, x in { 10, 24, 38, 52 } do
			coluna(o, s * x, -25.4, PISO, TETO, 3)
		end
		-- escada lateral (heliponto a leste, bosque a oeste)
		local lat = o:em(CFrame.new(0, 0, 16) * CFrame.Angles(0, s * math.pi / 2, 0))
		lat:lance(-4, 4, 69, 60, 0, PISO, -1, BRANCO)
	end
	-- frente de vidro com montantes de madeira
	local entrada = { -5, 5, PISO, PISO + 9.5 }
	for _, r in Kit.recortar(-56, 56, PISO, TETO, { entrada }) do
		azulado(o, r[1], r[2], r[3], r[4], -14.12, -13.88)
	end
	for _, s in { -1, 1 } do
		for i = 0, 6 do
			local x = s * (5.4 + i * 8.4)
			o:caixa("Montante", x - 0.3, x + 0.3, PISO, TETO, -14.6, -13.4, MADEIRA, LENHO)
		end
	end
	o:enfeite("Travessa", -56, 56, PISO + 9.5, PISO + 10.1, -14.5, -13.5, MADEIRA, LENHO)
	o:portaNoVao("x", -14, { -5, 5, PISO, PISO + 9.5 }, MADEIRA, OURO, true)
	-- lados: madeira com janelas; fundos brancos
	for _, s in { -1, 1 } do
		local janelas = {
			{ -10, -4, PISO + 2.5, PISO + 10.5 },
			{ 2, 8, PISO + 2.5, PISO + 10.5 },
			{ 24, 30, PISO + 2.5, PISO + 10.5 },
			{ 35, 41, PISO + 2.5, PISO + 10.5 },
		}
		local porta = { 13, 19, PISO, PISO + 9 }
		paredeCom(o, "z", s * 56, -14, 44, PISO, TETO, 1, janelas, { porta })
		o:portaNoVao("z", s * 56, porta, MADEIRA, OURO, false, s > 0)
		local vaos = table.clone(janelas)
		table.insert(vaos, porta)
		for _, r in Kit.recortar(-14.5, 44.5, PISO, TETO, vaos) do
			cx(o, s, "PainelDeMadeira", 56.5, 56.8, r[3], r[4], r[1], r[2], MADEIRA2, LENHO, false)
		end
	end
	local fundos = { -4, 4, PISO, PISO + 9 }
	paredeCom(o, "x", 44, -56.5, 56.5, PISO, TETO, 1, {
		{ -50, -42, PISO + 3, PISO + 10 },
		{ -38, -30, PISO + 3, PISO + 10 },
		{ 30, 38, PISO + 3, PISO + 10 },
		{ 42, 50, PISO + 3, PISO + 10 },
	}, { fundos })
	o:portaNoVao("x", 44, fundos, MADEIRA, OURO, false, true)
	-- escada dos fundos, até o estacionamento
	o:lance(-6, 6, 52.5, 44.6, 0, PISO, -1, BRANCO)
end

-- Bloco suspenso: o piso nobre, com as lâminas na frente.
local function bloco(o: Kit.Obra)
	local furos = furosDosNucleos()
	table.insert(furos, ESCADA_NOBRE)
	o:laje("Laje", -72, 72, -33, 46, TETO, NOBRE, BRANCO, furos)
	-- viga da frente, com o nome
	o:caixa("Viga", -72, 72, 15.4, TETO, -33, -31.4, BRANCO)
	o:letreiro("PREFEITURA", 0, 16.8, -33, 34, 2.4, BRANCO, World.preto)
	-- cobertura, com os furos dos plenários
	furos = furosDosNucleos()
	for _, s in { -1, 1 } do
		for _, f in furoRedondo(s * PLENARIO_X, PLENARIO_Z, if s > 0 then 18 else 14.2) do
			table.insert(furos, f)
		end
	end
	o:laje("Cobertura", -72, 72, -33, 46, TETO_N, COB, BRANCO, furos)
	-- platibanda
	o:caixa("Platibanda", -72, 72, COB, COB + 2.8, -33, -32, BRANCO)
	o:caixa("Platibanda", -72, 72, COB, COB + 2.8, 45, 46, BRANCO)
	for _, s in { -1, 1 } do
		cx(o, s, "Platibanda", 71, 72, COB, COB + 2.8, -32, 45, BRANCO)
	end
	-- frente: vidro azul atrás das lâminas
	azulado(o, -71, 71, NOBRE, TETO_N, -27.3, -27)
	o:enfeite("Travessa", -71, 71, NOBRE + 7.3, NOBRE + 7.7, -27.5, -26.8, World.cinza)
	for i = 0, 24 do
		local x = -71.4 + i * 142.8 / 24
		-- as lâminas giram aos poucos, do meio para as pontas
		local giro = CFrame.Angles(0, math.rad((i - 12) * 2.2), 0)
		o:em(CFrame.new(x, 0, -29.8) * giro):caixa("Lamina", -0.45, 0.45, NOBRE, TETO_N, -2.4, 2.4, BRANCO)
	end
	-- lados e fundos
	for _, s in { -1, 1 } do
		local janelas = {}
		for _, z in { -25, -18.5 } do
			table.insert(janelas, { z, z + 4.5, NOBRE + 1, NOBRE + 13 })
		end
		table.insert(janelas, { 36.5, 42.5, NOBRE + 2.5, NOBRE + 11 })
		paredeCom(o, "z", s * 71.5, -27, 45, NOBRE, TETO_N, 1, janelas)
		for i = 0, 5 do
			local z = -8 + i * 7.4
			cx(o, s, "Lamina", 72, 73.4, TETO, COB, z - 0.4, z + 0.4, BRANCO)
		end
	end
	paredeCom(o, "x", 45.5, -72, 72, NOBRE, TETO_N, 1, {
		{ -64, -56, NOBRE + 2.5, NOBRE + 11 },
		{ -42, -34, NOBRE + 2.5, NOBRE + 11 },
		{ -5.5, 5.5, NOBRE + 1, NOBRE + 12 },
		{ 34, 42, NOBRE + 2.5, NOBRE + 11 },
		{ 56, 64, NOBRE + 2.5, NOBRE + 11 },
	})
	-- luz por baixo do bloco, sobre a entrada (acende à noite)
	local g = o:grupo("LuzDaEntrada")
	for _, x in { -45, -17, 17, 45 } do
		local l = g:enfeite("Lampada", x - 3, x + 3, TETO - 0.25, TETO, -20.6, -19.4, World.betula)
		Praca.luz(l, 34, 0.8)
	end
	Praca.noite(g)
end

-- Cúpula do Senado (leste) e cuia da Câmara (oeste), sobre a cobertura.
local function cupulas(o: Kit.Obra)
	local g = o:grupo("Cupulas")
	local senado = em(g, PLENARIO_X, COB, PLENARIO_Z)
	casca(senado, { { 19.5, -0.1 }, { 18, 3.6 }, { 13.6, 7.6 }, { 7.4, 10.2 }, { 0, 11.2 } }, 20, 0.6, BRANCO)
	aro(senado, 19.7, 0.2, 0.7, 20, World.cinza)
	local camara = em(g, -PLENARIO_X, COB, PLENARIO_Z)
	casca(camara, { { 14.6, -0.1 }, { 17, 2.6 }, { 19.6, 6 }, { 21.4, 10 } }, 20, 0.6, BRANCO)
	aro(camara, 21.2, 10.1, 0.8, 20, BRANCO)
	camara:coluna("Tampa", 0, 0, 7.4, 8, 39.6, BRANCO)
end

local function torres(o: Kit.Obra)
	local niveis = { COB, A2, A3 }
	for _, s in { -1, 1 } do
		local g = o:grupo(if s > 0 then "TorreLeste" else "TorreOeste")
		-- pisos (o da cobertura já é a laje do bloco)
		local a, b = lados(s, NUCLEO[1], NUCLEO[2])
		local x0, x1 = lados(s, 8.5, 25.5)
		for _, y in { A2, A3 } do
			g:laje("Laje", x0, x1, 4.8, 44, y - 1, y, BRANCO, { { a, b, NUCLEO[3], NUCLEO[4] } })
		end
		-- frente: pano de vidro azul de cima a baixo, entre dois pilares brancos
		x0, x1 = lados(s, 9.5, 24.5)
		azulado(g, x0, x1, COB, TOPO - 1.5, 4.2, 4.5)
		for _, p in { { 7.6, 9.5 }, { 24.5, 26.4 } } do
			cx(g, s, "Pilar", p[1], p[2], COB, TOPO - 1.5, 2.4, 5, BRANCO)
		end
		for _, x in { 13.2, 17, 20.8 } do
			cx(g, s, "Montante", x - 0.12, x + 0.12, COB, TOPO - 1.5, 3.9, 4.6, World.cinza, nil, false)
		end
		for _, y in { A2, A3 } do
			g:enfeite("Travessa", x0, x1, y - 1, y, 3.8, 4.8, World.cinza)
		end
		-- lados e fundos
		local fora: { Kit.Vao } = {}
		local dentro: { Kit.Vao } = {}
		local tras: { Kit.Vao } = {}
		for i, y in niveis do
			table.insert(fora, { 6.5, 12, y + 1.5, y + 10.5 })
			table.insert(fora, { 14, 19, y + 1.5, y + 10.5 })
			table.insert(fora, { 32, 38, y + 5, y + 10.5 })
			table.insert(dentro, { 14.6, 19, y + 1.5, y + 10.5 })
			if i ~= 3 then
				table.insert(dentro, { 6.5, 12, y + 1.5, y + 10.5 })
			end
			table.insert(tras, vx(s, 12, 22, y + 5.5, y + 11))
		end
		local terraco = { 22, 28, COB, COB + 9 }
		paredeCom(g, "z", s * 25.5, 5, 44, COB, TOPO - 1.5, 1, fora, { terraco })
		g:portaNoVao("z", s * 25.5, terraco, MADEIRA, OURO, true, s > 0)
		paredeCom(g, "z", s * 8.5, 5, 44, COB, TOPO - 1.5, 1, dentro, {
			{ 21.5, 27.5, A2, A2 + 9 },
			{ 6.5, 13.5, A3, A3 + 9 },
		})
		paredeCom(g, "x", 44, x0 - 1.5, x1 + 1.5, COB, TOPO - 1.5, 1, tras)
		-- escadas, do térreo ao topo
		local degraus = o:grupo("EscadaDaTorre")
		local todos = { PISO, NOBRE, COB, A2, A3, TOPO }
		for i = 1, #todos - 1 do
			escada(degraus, s, todos[i], todos[i + 1])
		end
		-- paredes da escada nos andares de baixo
		for _, y in { { PISO, TETO }, { NOBRE, TETO_N } } do
			cx(o, s, "Parede", 8, 9, y[1], y[2], 29, 44, INTERNA)
			cx(o, s, "Parede", 25, 26, y[1], y[2], 29, 44, INTERNA)
		end
		cx(o, s, "Parede", 9, 25, NOBRE, TETO_N, 43.5, 44.4, INTERNA)
	end
	-- pontes: a de trás no 2º andar, a da frente no 3º
	local g = o:grupo("Pontes")
	for _, p in { { A2, 20.5, 28.5 }, { A3, 5.5, 14.5 } } do
		local y, z0, z1 = p[1], p[2], p[3]
		g:caixa("Ponte", -8, 8, y - 1.6, y, z0, z1, BRANCO)
		g:caixa("Ponte", -8, 8, y + 9, y + 10.6, z0, z1, BRANCO)
		azulado(g, -8, 8, y, y + 9, z0 + 0.1, z0 + 0.4)
		azulado(g, -8, 8, y, y + 9, z1 - 0.4, z1 - 0.1)
		for _, x in { -4, 0, 4 } do
			g:enfeite("Montante", x - 0.15, x + 0.15, y, y + 9, z0, z0 + 0.5, BRANCO)
			g:enfeite("Montante", x - 0.15, x + 0.15, y, y + 9, z1 - 0.5, z1, BRANCO)
		end
		g:enfeite("Passadeira", -8, 8, y, y + 0.08, (z0 + z1) / 2 - 1.8, (z0 + z1) / 2 + 1.8, World.vermelho, TECIDO)
		g:luminaria(0, y + 9, (z0 + z1) / 2, 8, 1, 18, 0.35)
	end
end

---------------------------------------------------------------------------------------------
-- Térreo

local function terreo(o: Kit.Obra)
	piso(o, -55.5, 55.5, -13.4, 43.5, PISO, World.branco, MARMORE)
	for _, s in { -1, 1 } do
		local a, b = lados(s, 9.6, 10.6)
		o:enfeite("Faixa", a, b, PISO, PISO + 0.1, -13.4, 28.6, World.cinza, MARMORE)
	end
	-- escada principal, com passadeira
	o:lance(-6, 6, 1, 24, PISO, NOBRE, nil, BRANCO, World.vermelho)
	for _, s in { -1, 1 } do
		local alto = Vector3.new(0, 3.4, 0)
		o:barra(
			"Corrimao",
			Vector3.new(s * 6.2, PISO, 0) + alto,
			Vector3.new(s * 6.2, NOBRE, 24) + alto,
			0.4,
			0.4,
			OURO
		)
		for i = 0, 4 do
			local t = i / 4
			local y = PISO + (NOBRE - PISO) * t
			o:enfeite("Balaustre", s * 6.2 - 0.15, s * 6.2 + 0.15, y - 0.3, y + 3.4, 24 * t - 0.15, 24 * t + 0.15, OURO)
		end
	end
	-- recepção dos dois lados da entrada
	for _, s in { -1, 1 } do
		local r = em(o, s * 16, PISO, -4)
		r:caixa("Balcao", -5, 5, 0, 3.4, -1, 1, MADEIRA, LENHO)
		r:caixa("Tampo", -5.4, 5.4, 3.4, 3.8, -1.3, 1.3, BRANCO, MARMORE)
		r:enfeite("Tela", -2.6, -0.4, 4.3, 5.7, 0.2, 0.4, World.preto)
		r:enfeite("Tela", -1.7, -1.3, 3.8, 4.4, 0.2, 0.4, World.cinza)
		r:letreiro(if s > 0 then "Votação" else "Informações", 0, 1.8, -1, 6, 1.4, MADEIRA, World.branco)
		Moveis.cadeira(em(r, 0, 0, 3), World.preto)
		r:ponto("informacoes", 0, 3, -4, 180)
		Moveis.planta(em(o, s * 24, PISO, -11), 8)
		-- colunas redondas do saguão
		for _, z in { 2, 14 } do
			o:coluna("Coluna", s * 18, z, PISO, TETO, 2, BRANCO)
			o:coluna("Coluna", s * 18, z, PISO, PISO + 0.8, 2.8, OURO, false)
		end
		o:luminaria(s * 16, TETO, -6, 8, 2, 26, 0.35)
		o:luminaria(s * 16, TETO, 20, 8, 2, 26, 0.35)
	end

	-- paredes das alas: vidro e madeira na frente, corredor lateral, salas nos fundos
	for _, s in { -1, 1 } do
		local vao = { -7, 1, PISO, PISO + 9.5 }
		for _, r in Kit.recortar(-13.4, 12, PISO, TETO, { vao }) do
			local x0, x1 = lados(s, 26.9, 27.1)
			o:vidro(x0, x1, r[3], r[4], r[1], r[2])
		end
		for _, z in { -13, -7.3, 1.3, 7, 11.7 } do
			cx(o, s, "Montante", 26.6, 27.4, PISO, TETO, z - 0.3, z + 0.3, MADEIRA, LENHO)
		end
		cx(o, s, "Travessa", 26.7, 27.3, PISO + 9.5, PISO + 10.1, -13, 12, MADEIRA, LENHO, false)
		o:parede("x", 12, (lados(s, 27, 55.5)), select(2, lados(s, 27, 55.5)), PISO, TETO, 0.8, INTERNA)
		local porta = vx(s, 38, 44, PISO, PISO + 9)
		o:parede("x", 20, (lados(s, 27, 55.5)), select(2, lados(s, 27, 55.5)), PISO, TETO, 0.8, INTERNA, { porta })
		o:portaNoVao("x", 20, porta, MADEIRA, OURO)
		o:parede("z", s * 27, 20, 43.5, PISO, TETO, 0.8, INTERNA)
		-- madeira no corredor e no saguão
		local a, b = lados(s, 27.4, 55.4)
		lambri(o, "x", 12.4, 1, a, b, PISO, 5)
		lambri(o, "x", 19.6, -1, a, b, PISO, 5, { vx(s, 37.4, 44.6, PISO, PISO + 9) })
		lambri(o, "z", s * 26.6, -s, 20, 28.8, PISO, 10)
		o:luminaria(s * 41, TETO, 16, 10, 1.4, 22, 0.35)
		for _, x in { 33, 49 } do
			o:luminaria(s * x, TETO, -2, 6, 3, 24, 0.35)
			o:luminaria(s * x, TETO, 32, 6, 3, 24, 0.35)
		end
	end
	placa(o, "Atendimento", -26.4, PISO + 10.8, -3, -90, 8)
	placa(o, "Votação", 26.4, PISO + 10.8, -3, 90, 8)
	placa(o, "Tesouro e candidaturas", -41, PISO + 10.2, 19.6, 0, 12)
	placa(o, "Imprensa", 41, PISO + 10.2, 19.6, 0, 8)

	-- mural de leis (oeste) e painel do Tesouro (leste), no saguão
	for _, m in { { -26.3, -90, "LEIS DA CIDADE", "mural_leis" }, { 26.3, 90, "TESOURO DA CIDADE", "painel_tesouro" } } do
		local p = em(o, m[1] :: number, PISO, 24.4, m[2] :: number)
		p:enfeite("Moldura", -4, 4, 2.4, 9, -0.15, 0, OURO)
		p:enfeite("Quadro", -3.7, 3.7, 2.7, 8.7, -0.3, -0.1, World.preto)
		p:letreiro(m[3] :: string, 0, 7.8, -0.3, 6.6, 1.2, World.preto, World.branco)
		p:ponto(m[4] :: string, 0, 3, -4, 180)
	end

	-- atendimento: 4 guichês virados para o saguão
	local g = o:grupo("Atendimento")
	for i, nome in { "Impostos", "Empresas", "Imóveis", "Licenças" } do
		local z = -10.6 + (i - 1) * 6
		local b = em(g, -45, PISO, z, -90)
		b:caixa("Balcao", -3, 3, 0, 3.4, -0.9, 0.9, MADEIRA, LENHO)
		b:caixa("Tampo", -3, 3, 3.4, 3.7, -1.1, 1.1, BRANCO, MARMORE)
		b:vidro(-2.8, 2.8, 4.6, 7.4, -0.1, 0.1)
		b:letreiro(nome, 0, 8.2, 0.2, 5, 1.3, MADEIRA, World.branco)
		b:enfeite("Tela", 0.6, 2.4, 4, 5.3, 0.3, 0.5, World.preto)
		Moveis.cadeira(em(b, 0, 0, 2.8), World.preto)
		b:ponto("atendimento", 0, 3, -3.4, 180)
	end
	for _, z in { -10, -2, 6 } do
		Moveis.sofa(em(g, -34, PISO, z, 90), 6, MADEIRA)
	end

	-- votação: mesa de identificação e 5 cabines com urna
	g = o:grupo("Votacao")
	Moveis.escrivaninha(em(g, 34, PISO, 7, 90), 7, MADEIRA)
	Moveis.cadeira(em(g, 36.8, PISO, 7, 90), World.preto)
	for i = 0, 4 do
		local u = em(g, 52, PISO, -11 + i * 5, 90)
		u:caixa("Cabine", -2.4, -2.2, 0, 6.6, -1.6, 2.6, World.branco)
		u:caixa("Cabine", 2.2, 2.4, 0, 6.6, -1.6, 2.6, World.branco)
		u:caixa("Mesa", -2.2, 2.2, 2.9, 3.2, 0, 2.4, MADEIRA, LENHO)
		u:enfeite("Urna", -1, 1, 3.2, 4.8, 0.6, 1.8, World.branco)
		u:enfeite("Urna", -0.8, 0.2, 3.7, 4.6, 0.5, 0.6, World.vidroEscuro)
		u:enfeite("Tecla", 0.35, 0.8, 3.5, 4.5, 0.5, 0.6, World.preto)
		u:ponto("urna", 0, 3, -2, 180)
	end
	g:enfeite("Passadeira", 31, 45, PISO + 0.05, PISO + 0.12, -4.6, -1.4, AZUL, TECIDO)

	-- Tesouro e candidaturas
	g = o:grupo("Tesouro")
	Moveis.tapete(em(g, -41.5, PISO, 31), 22, 12, VERDE)
	for i, x in { -49, -34 } do
		Moveis.escrivaninha(em(g, x, PISO, 34), 8, MADEIRA)
		Moveis.cadeira(em(g, x, PISO, 36.8), World.preto)
		Moveis.cadeira(em(g, x - 1.8, PISO, 30.4, 180), VERDE)
		Moveis.cadeira(em(g, x + 1.8, PISO, 30.4, 180), VERDE)
		em(g, x, PISO, 28):ponto(if i == 1 then "tesouro" else "candidatura", 0, 3, 0, 180)
	end
	Moveis.arquivo(em(g, -41.5, PISO, 42), 2)
	Moveis.estante(em(g, -28.4, PISO, 34, 90), 12, 8, MADEIRA)

	-- sala de imprensa: púlpito, fundo com o brasão e plateia
	g = o:grupo("Imprensa")
	g:caixa("Palco", 47, 55.4, PISO, PISO + 1, 24, 41, MADEIRA, LENHO)
	g:enfeite("Fundo", 55, 55.4, PISO + 1, PISO + 11.5, 25, 40, AZUL)
	em(g, 55, PISO + 8, 32.5, 90):letreiro("PREFEITURA", 0, 0, 0, 11, 2, AZUL, World.branco)
	Praca.tribuna(em(g, 50, PISO + 1, 32.5, 90))
	em(g, 50, PISO, 32.5, 90):ponto("imprensa", 0, 4, 2)
	Praca.bandeira(em(g, 53, PISO + 1, 27), 8)
	Praca.bandeira(em(g, 53, PISO + 1, 38), 8)
	for _, x in { 32, 36, 40 } do
		for i = 0, 3 do
			Moveis.cadeira(em(g, x, PISO, 25.5 + i * 4 + (if i > 1 then 2 else 0), -90), AZUL)
		end
	end

	-- entrada dos funcionários, entre as escadas
	g = o:grupo("EntradaDosFuncionarios")
	for _, s in { -1, 1 } do
		cx(g, s, "Catraca", 2.6, 3.4, PISO, PISO + 3.2, 33, 36, World.cinza)
	end
	g:caixa("Balcao", -7.6, -4.6, PISO, PISO + 3.4, 31.5, 37, MADEIRA, LENHO)
	g:ponto("seguranca", 0, PISO + 3, 39, 0)
	g:luminaria(0, TETO, 36, 4, 4, 20, 0.35)
end

---------------------------------------------------------------------------------------------
-- Piso nobre

-- Mesa de parlamentar, com cadeira e microfone. A frente (-Z) olha para a Mesa Diretora.
local function bancada(o: Kit.Obra, cor: Color3)
	o:caixa("Bancada", -1.7, 1.7, 0, 2.8, -2.7, -2.4, MADEIRA, LENHO)
	o:caixa("Bancada", -1.75, 1.75, 2.8, 3.1, -2.8, -1.3, MADEIRA2, LENHO)
	o:enfeite("Microfone", 0.9, 1, 3.1, 4.1, -2.2, -2.1, World.preto)
	Moveis.cadeira(o, cor)
end

-- Plenário no formato brasileiro, visto do meio (x) com y = 0 no piso. Mesa Diretora ao fundo
-- (+Z), bancadas em arco de frente para ela, tribunas dos lados, painéis de votação na parede
-- e galeria do público atrás.
local function plenario(
	o: Kit.Obra,
	nome: string,
	tipo: string,
	tapete: Color3,
	cadeiras: Color3,
	raios: { number },
	passo: number
)
	piso(o, -21.6, 21.6, -13.6, 33.6, 0, tapete, TECIDO)
	local foco = Vector3.new(0, 0, 31)
	for _, r in raios do
		for _, s in { -1, 1 } do
			local arco = 4.6
			while true do
				local a = arco / r
				local x = math.sin(a) * r
				if x > 16.4 or a > math.rad(66) then
					break
				end
				local p = Vector3.new(s * x, 0, foco.Z - math.cos(a) * r)
				bancada(o:em(CFrame.lookAt(p, foco)), cadeiras)
				arco += passo
			end
		end
	end
	-- Mesa Diretora, em dois degraus
	o:caixa("Tablado", -14.6, 14.6, 0, 0.7, 22.8, 33.6, MADEIRA, LENHO)
	o:caixa("Tablado", -13.4, 13.4, 0.7, 1.4, 24, 33.6, MADEIRA, LENHO)
	o:caixa("MesaDiretora", -8.6, 8.6, 1.4, 4.4, 26.6, 27, MADEIRA2, LENHO)
	o:caixa("MesaDiretora", -8.8, 8.8, 4.4, 4.8, 26.4, 28.6, MADEIRA, LENHO)
	o:enfeite("Filete", -8.6, 8.6, 3.8, 4, 26.5, 26.6, OURO)
	for i = -2, 2 do
		local x = i * 3.6
		Moveis.cadeira(em(o, x, 1.4, 30.2), if i == 0 then World.vermelho else World.preto)
		o:enfeite("Microfone", x + 0.6, x + 0.7, 4.8, 5.8, 27.2, 27.3, World.preto)
	end
	o:caixa("Espaldar", -1.4, 1.4, 5.8, 8, 31, 31.4, World.vermelho)
	o:ponto(`mesa_{tipo}`, 0, 4.4, 30, 0)
	for _, s in { -1, 1 } do
		Praca.tribuna(em(o, s * 11.4, 1.4, 25.6))
		o:ponto(`tribuna_{tipo}`, s * 11.4, 4.4, 28, 0)
		Praca.bandeira(em(o, if s > 0 then 7 else -9.7, 1.4, 32.4), 9)
		-- painel de votação
		local q = em(o, s * 15.6, 8.6, 33.4)
		q:enfeite("Painel", -5, 5, -3.2, 3.2, -0.4, 0, World.preto)
		q:letreiro(if s < 0 then "VOTAÇÃO" else nome, 0, 2.1, -0.4, 9, 1.3, World.preto, World.amarelo)
		q:letreiro(if s < 0 then "SIM 0" else "PRESENTES 0", 0, 0.2, -0.4, 9, 1.4, World.preto, World.lima)
		q:letreiro(if s < 0 then "NÃO 0" else "SESSÃO ENCERRADA", 0, -1.8, -0.4, 9, 1.4, World.preto, World.branco)
	end
	o:ponto(`plenario_{tipo}`, 0, 3, 16, 180)
	-- parede do fundo: ripas de madeira e brasão
	o:enfeite("Lambri", -10, 10, 0, 14.6, 33.2, 33.6, MADEIRA, LENHO)
	for i = -8, 8 do
		o:enfeite("Ripa", i * 1.2 - 0.2, i * 1.2 + 0.2, 1.4, 14.4, 33, 33.2, MADEIRA2, LENHO)
	end
	o:disco("Brasao", 0, 10.6, 32.8, 4.4, 0.4, OURO)
	o:disco("Brasao", 0, 10.6, 32.6, 3.2, 0.4, tapete)
	-- galeria do público, separada por guarda-corpo
	o:guarda("x", -5, -21.4, 21.4, 0, OURO)
	for _, s in { -1, 1 } do
		for _, z in { -7.6, -11.4 } do
			local a, b = lados(s, 4, 20.6)
			o:caixa("Banco", a, b, 1.4, 1.9, z - 1, z + 0.8, cadeiras)
			o:caixa("Banco", a, b, 1.9, 4.4, z - 1.3, z - 1, cadeiras)
			o:enfeite("Pe", a + 0.6, b - 0.6, 0, 1.4, z - 0.8, z + 0.4, MADEIRA, LENHO)
		end
	end
	o:ponto(`galeria_{tipo}`, 0, 3, -7, 180)
end

local function nobre(o: Kit.Obra)
	piso(o, -71, 71, -27, -14, NOBRE, World.branco, MARMORE)
	for _, r in Kit.recortar(-27, 27, -14, 45, { ESCADA_NOBRE, table.unpack(furosDosNucleos()) }) do
		piso(o, r[1], r[2], r[3], r[4], NOBRE, World.branco, MARMORE)
	end
	-- guarda-corpo em volta da escada principal (aberto atrás, onde ela chega)
	local f = ESCADA_NOBRE
	o:guarda("x", f[3] - 0.3, f[1] - 0.3, f[2] + 0.3, NOBRE, OURO)
	o:guarda("z", f[1] - 0.3, f[3] - 0.3, f[4], NOBRE, OURO)
	o:guarda("z", f[2] + 0.3, f[3] - 0.3, f[4], NOBRE, OURO)

	for _, s in { -1, 1 } do
		local cor = if s > 0 then AZUL else VERDE
		-- paredes do plenário
		local publico = vx(s, PLENARIO_X - 3, PLENARIO_X + 3, NOBRE, NOBRE + 9)
		local a, b = lados(s, 27, 71)
		o:parede("x", -14, a, b, NOBRE, TETO_N, 0.8, INTERNA, { publico })
		o:portaNoVao("x", -14, publico, MADEIRA, OURO, false, true)
		lambri(o, "x", -14.4, -1, a, b, NOBRE, 5, { vx(s, PLENARIO_X - 3.6, PLENARIO_X + 3.6, NOBRE, NOBRE + 9) })
		local entrada = { -3.4, 2.6, NOBRE, NOBRE + 9 }
		o:parede("z", s * 27, -14, 45, NOBRE, TETO_N, 0.8, INTERNA, { entrada })
		o:portaNoVao("z", s * 27, entrada, MADEIRA, OURO, false, s > 0)
		lambri(o, "z", s * 26.6, -s, -14.4, 28.8, NOBRE, 10, { { -4, 3.2, NOBRE, NOBRE + 10 } })
		lambri(o, "z", s * 27.4, s, -13.6, 33.6, NOBRE, 7, { { -4, 3.2, NOBRE, NOBRE + 9 } })
		lambri(o, "z", s * 71, -s, -13.6, 33.6, NOBRE, 7)
		-- salas atrás do plenário
		local p1 = vx(s, PLENARIO_X - 20, PLENARIO_X - 16, NOBRE, NOBRE + 8.5)
		local p2 = vx(s, PLENARIO_X + 16, PLENARIO_X + 20, NOBRE, NOBRE + 8.5)
		o:parede("x", 34, a, b, NOBRE, TETO_N, 0.8, INTERNA, { p1, p2 })
		o:portaNoVao("x", 34, p1, MADEIRA, OURO)
		o:portaNoVao("x", 34, p2, MADEIRA, OURO)
		o:parede("z", s * PLENARIO_X, 34, 45, NOBRE, TETO_N, 0.8, INTERNA)
		local g = o:grupo(if s > 0 then "SalasDoSenado" else "SalasDaCamara")
		piso(g, a + 0.4, b, 34.4, 45, NOBRE, World.carvalho, Enum.Material.WoodPlanks)
		-- presidência da casa (junto da torre) e cafezinho (na ponta)
		Moveis.escrivaninha(em(g, s * 41.5, NOBRE, 41), 7, MADEIRA)
		Moveis.cadeira(em(g, s * 41.5, NOBRE, 43.6), World.preto)
		Moveis.cadeira(em(g, s * 41.5, NOBRE, 37.6, 180), cor)
		Moveis.planta(em(g, s * 47, NOBRE, 43), 6)
		g:ponto(if s > 0 then "presidencia_senado" else "presidencia_camara", s * 41.5, NOBRE + 3, 43, 0)
		Moveis.sofa(em(g, s * 54, NOBRE, 43.2), 7, cor)
		g:caixa(
			"Balcao",
			(lados(s, 59.5, 66)),
			select(2, lados(s, 59.5, 66)),
			NOBRE,
			NOBRE + 3.4,
			42.8,
			44.6,
			MADEIRA,
			LENHO
		)
		g:enfeite("Cafeteira", s * 62 - 0.7, s * 62 + 0.7, NOBRE + 3.4, NOBRE + 5, 43.2, 44.2, World.cinza)
		g:luminaria(s * 38, TETO_N, 39.5, 5, 2, 22, 0.3)
		g:luminaria(s * 60, TETO_N, 39.5, 5, 2, 22, 0.3)

		-- Salão Verde (Câmara) e Salão Azul (Senado)
		local ta, tb = lados(s, 9, 26.4)
		o:enfeite("Carpete", ta, tb, NOBRE + 0.06, NOBRE + 0.12, -13.6, 26, cor, TECIDO)
		placa(
			o,
			if s > 0 then "Senado" else "Câmara dos Deputados",
			s * 26.4,
			NOBRE + 10.8,
			-0.4,
			s * 90,
			if s > 0 then 7 else 11
		)
		placa(o, "Galeria do público", s * PLENARIO_X, NOBRE + 10.4, -14.4, 0, 9)
		Moveis.sofa(em(o, s * 23, NOBRE, 12, s * 90), 8, World.preto)
		Moveis.sofa(em(o, s * 14, NOBRE, 12, -s * 90), 8, World.preto)
		Moveis.mesaDeCentro(em(o, s * 18.5, NOBRE, 12), 3, 5)
		Moveis.planta(em(o, s * 24.4, NOBRE, 20), 7)
		Moveis.planta(em(o, s * 24.4, NOBRE, -11), 7)
		o:luminaria(s * 18, TETO_N, -6, 4, 8, 28, 0.3)
		o:luminaria(s * 18, TETO_N, 16, 4, 8, 28, 0.3)
		-- galeria das lâminas
		for _, x in { 34, 64 } do
			Moveis.sofa(em(o, s * x, NOBRE, -16.4), 8, MADEIRA)
			o:luminaria(s * x, TETO_N, -20, 10, 2, 26, 0.3)
		end
	end
	o:luminaria(0, TETO_N, -20, 10, 2, 28, 0.3)
	Moveis.lustre(em(o, 0, 0, 10), TETO_N - 5.5, TETO_N, 10, 40)

	-- painel de azulejos azuis e brancos atrás da escada, no estilo de Brasília
	local g = o:grupo("Azulejos")
	g:caixa("Parede", -8, 8, NOBRE, TETO_N, 33.6, 34, World.branco)
	for i = 0, 7 do
		for k = 0, 6 do
			local x, y = -7 + i * 2, NOBRE + 1.4 + k * 2
			local giro = (i * 3 + k * 5 + i * k) % 4
			local t = g:em(CFrame.new(x, y, 33.6) * CFrame.Angles(0, 0, giro * math.pi / 2))
			t:enfeite("Azulejo", -0.95, 0.95, -0.95, 0, -0.12, 0, if (i + k) % 3 == 0 then World.azulClaro else AZUL)
			t:enfeite("Azulejo", 0, 0.95, 0, 0.95, -0.12, 0, World.azulClaro)
		end
	end

	-- os dois plenários
	local camara = em(o:grupo("CamaraDosDeputados"), -PLENARIO_X, NOBRE, 0)
	plenario(camara, "CÂMARA", "camara", VERDE, World.preto, { 13, 19.3, 25.6, 31.9 }, 3.7)
	aro(em(camara, 0, 0, PLENARIO_Z), 13.2, 14.9, 2.4, 20, MADEIRA)
	aro(em(camara, 0, 0, PLENARIO_Z), 12.6, 14.3, 0.3, 20, World.betula)
	camara:luminaria(0, 23.2, PLENARIO_Z, 12, 12, 44, 0.55)
	local senado = em(o:grupo("Senado"), PLENARIO_X, NOBRE, 0)
	plenario(senado, "SENADO", "senado", AZUL, World.marrom, { 13.5, 20.5, 27.5 }, 4.6)
	aro(em(senado, 0, 0, PLENARIO_Z), 16.6, 14.9, 2.4, 20, OURO)
	-- placas de luz penduradas na cúpula, como no plenário de verdade
	for _, r in { { 6, 6, 23.2 }, { 11.5, 12, 20.4 } } do
		for i = 1, r[2] do
			local a = i * 2 * math.pi / r[2]
			local x, z = math.cos(a) * r[1], PLENARIO_Z + math.sin(a) * r[1]
			senado:enfeite("Placa", x - 0.9, x + 0.9, r[3], r[3] + 0.15, z - 0.9, z + 0.9, World.betula, Mat.light)
		end
	end
	senado:luminaria(0, 22.4, PLENARIO_Z, 5, 5, 46, 0.55)
	for _, c in { camara, senado } do
		for _, x in { -16, 16 } do
			c:luminaria(x, 15, -9, 5, 2, 22, 0.3)
			c:luminaria(x, 15, 28, 4, 2, 20, 0.3)
		end
	end
end

---------------------------------------------------------------------------------------------
-- Torres por dentro

local function andares(o: Kit.Obra)
	for _, s in { -1, 1 } do
		local g = o:grupo(if s > 0 then "SalasLeste" else "SalasOeste")
		local a, b = lados(s, 9, 25)
		local cor = if s > 0 then AZUL else VERDE
		local nomes = if s > 0 then { "Senadores", "Segurança Pública" } else { "Deputados", "Fazenda" }
		for i, y in { COB, A2, A3 } do
			g:laje(
				"Piso",
				a,
				b,
				5,
				29,
				y,
				y + 0.06,
				if i == 3 then cor else World.carvalho,
				nil,
				if i == 3 then TECIDO else Enum.Material.WoodPlanks
			)
			g:luminaria(s * 17, y + 12, 12, 8, 2, 24, 0.35)
			g:luminaria(s * 17, y + 12, 25, 6, 1.4, 18, 0.3)
			if i < 3 then
				-- sala com divisória de vidro; a frente da escada fica livre
				local porta = vx(s, 14, 20, y, y + 8.5)
				for _, r in Kit.recortar(a, b, y, y + 12, { porta }) do
					g:vidro(r[1], r[2], r[3], r[4], 19.9, 20.1)
				end
				g:enfeite("Travessa", a, b, y + 8.5, y + 9.1, 19.7, 20.3, MADEIRA, LENHO)
				g:portaNoVao("x", 20, porta, MADEIRA, OURO, false, true)
				placa(g, nomes[i], s * 17, y + 10, 20.4, 180, 9)
				for k, z in { 8, 15 } do
					Moveis.escrivaninha(em(g, s * 20.4, y, z, s * 90), 5.4, MADEIRA)
					Moveis.cadeira(em(g, s * 23.2, y, z, s * 90), World.preto)
					Moveis.cadeira(em(g, s * 17.2, y, z, -s * 90), cor)
					g:ponto("gabinete", s * 17, y + 3, z, -s * 90)
					if k == 1 then
						Moveis.estante(em(g, s * 10, y, 13, -s * 90), 10, 7, MADEIRA)
					end
				end
			end
		end
		-- 3º andar aberto: comissões (oeste) e gabinete do vice (leste)
		if s < 0 then
			Moveis.mesaDeReuniao(em(g, -18.6, A3, 15.5, 90), 12, 4, MADEIRA, cor)
			placa(g, "Comissões", -17, A3 + 10, 28.6, 180, 7)
			g:ponto("comissao", -14, A3 + 3, 22, 0)
		else
			Moveis.tapete(em(g, 19, A3, 15), 10, 11, World.vermelho)
			Moveis.escrivaninha(em(g, 20.4, A3, 15, 90), 7, MADEIRA)
			Moveis.cadeira(em(g, 23.2, A3, 15, 90), World.preto)
			Moveis.cadeira(em(g, 17, A3, 13.2, -90), cor)
			Moveis.cadeira(em(g, 17, A3, 16.8, -90), cor)
			Praca.bandeira(em(g, 23.6, A3, 21), 8)
			placa(g, "Vice-presidência", 17, A3 + 10, 28.6, 180, 9)
			g:ponto("vice_presidencia", 16, A3 + 3, 15, -90)
		end
	end
end

---------------------------------------------------------------------------------------------
-- Topo: gabinete presidencial

local function presidencia(o: Kit.Obra)
	local y = TOPO
	-- moldura branca e grossa em volta do bloco
	o:laje("Laje", -31, 31, -5, 46, y - 1.5, y, BRANCO, furosDosNucleos())
	o:caixa("Cobertura", -31, 31, TETO_T, TETO_T + 2.5, -5, 46, BRANCO)
	for _, s in { -1, 1 } do
		paredeCom(o, "z", s * 29.5, -5, 46, y, TETO_T, 3, {
			{ 5, 16, y + 2, y + 10.5 },
			{ 22, 27.5, y + 2, y + 10.5 },
		}, { { -4.4, 0.4, y + 3.4, y + 12 } })
	end
	paredeCom(o, "x", 45.5, -28, 28, y, TETO_T, 1, {
		{ -6, 6, y + 2, y + 10.5 },
	})
	-- frente de vidro azul e sacada para a praça
	local sacada = { 7.4, 12.8, y, y + 8.5 }
	for _, r in Kit.recortar(-28, 28, y, TETO_T, { sacada }) do
		azulado(o, r[1], r[2], r[3], r[4], 0.88, 1.12)
	end
	for i = -4, 4 do
		local x = i * 7 - (if i == 1 then 0.4 else 0)
		o:enfeite("Montante", x - 0.2, x + 0.2, y, TETO_T, 0.6, 1.4, World.cinza)
	end
	o:portaNoVao("x", 1, sacada, World.cinza, World.cinza, true, true)
	o:guarda("x", -4.6, -28, 28, y, World.cinza)

	-- paredes de dentro
	local gabinete = { -3, 3, y, y + 9 }
	local reuniao = { -24, -19, y, y + 8.5 }
	local estar = { 19, 24, y, y + 8.5 }
	o:parede("x", 20.5, -28, 28, y, TETO_T, 0.8, INTERNA, { gabinete, reuniao, estar })
	o:portaNoVao("x", 20.5, gabinete, MADEIRA, OURO, false, true)
	o:portaNoVao("x", 20.5, reuniao, MADEIRA, OURO, false, true)
	o:portaNoVao("x", 20.5, estar, MADEIRA, OURO, false, true)
	lambri(o, "x", 20.9, 1, -28, 28, y, 5, {
		{ -3.6, 3.6, y, y + 9 },
		{ -24.6, -18.4, y, y + 9 },
		{ 18.4, 24.6, y, y + 9 },
	})
	lambri(o, "x", 20.1, -1, -13.1, 13.1, y, 10, { { -3.6, 3.6, y, y + 10 } })
	for _, s in { -1, 1 } do
		o:parede("z", s * 13.5, 1.2, 20.1, y, TETO_T, 0.8, INTERNA)
		lambri(o, "z", s * 13.1, -s, 1.4, 20.1, y, 10)
		-- escada da torre: paredes e guarda-corpo do lance que não sobe mais
		cx(o, s, "Parede", 8, 9, y, TETO_T, 29, 44.4, INTERNA)
		cx(o, s, "Parede", 25, 28, y, TETO_T, 29, 45, INTERNA)
		cx(o, s, "Parede", 9, 25, y, TETO_T, 43.5, 44.4, INTERNA)
		local a, b = lados(s, 9, 16.5)
		o:guarda("x", 29, a, b, y, OURO)
		cx(o, s, "Divisa", 16.5, 17.5, y, y + 3.4, 29, 39, INTERNA)
	end

	piso(o, -28, 28, 1.2, 20.1, y, World.carvalho, Enum.Material.WoodPlanks)
	piso(o, -28, 28, 20.9, 29, y, World.branco, MARMORE)
	piso(o, -8, 8, 29, 45, y, World.carvalho, Enum.Material.WoodPlanks)

	-- gabinete do presidente: mesa de costas para a janela, sofás e estantes
	local g = o:grupo("GabinetePresidencial")
	Moveis.tapete(em(g, 0, y, 11), 20, 15, AZUL)
	Moveis.escrivaninha(em(g, 0, y, 7.4, 180), 9, MADEIRA)
	Moveis.cadeira(em(g, 0, y, 4.4, 180), World.vermelho)
	g:caixa("Espaldar", -1.2, 1.2, y + 4.6, y + 6.4, 3.3, 3.65, World.vermelho)
	Moveis.cadeira(em(g, -2.3, y, 10.8), World.preto)
	Moveis.cadeira(em(g, 2.3, y, 10.8), World.preto)
	for _, s in { -1, 1 } do
		Moveis.estante(em(g, s * 12.3, y, 9, s * 90), 8, 9, MADEIRA2)
		Moveis.sofa(em(g, s * 11, y, 16.8, s * 90), 5.4, MADEIRA)
		Praca.bandeira(em(g, s * 5.8, y, 2.2, if s > 0 then 180 else 0), 9)
		Moveis.quadro(em(g, s * 8.4, y, 20), 6.6, 5, 3.4, s + 2)
	end
	Moveis.mesaDeCentro(em(g, 7.2, y, 16.8), 2, 3)
	g:disco("Brasao", 0, y + 10.8, 19.9, 2.4, 0.3, OURO)
	g:luminaria(0, TETO_T, 11, 10, 2, 30, 0.35)
	g:ponto("gabinete_presidencial", 0, y + 3, 3.6, 180)
	g:ponto("sancao", 0, y + 3, 11.6, 0)

	-- reunião ministerial (oeste) e sala de estar (leste)
	g = o:grupo("ReuniaoMinisterial")
	Moveis.mesaDeReuniao(em(g, -20.6, y, 8.6, 90), 11, 4.4, MADEIRA, World.preto)
	g:luminaria(-20.6, TETO_T, 10, 3, 8, 26, 0.35)
	g:ponto("reuniao_ministerial", -20.6, y + 3, 18, 0)
	g = o:grupo("SalaDeEstar")
	Moveis.tapete(em(g, 20.6, y, 10), 11, 12, World.vermelho)
	Moveis.sofa(em(g, 25.6, y, 10, 90), 9, MADEIRA)
	Moveis.sofa(em(g, 20.6, y, 4, 180), 7, MADEIRA)
	Moveis.mesaDeCentro(em(g, 20.4, y, 10), 4, 4)
	Moveis.planta(em(g, 26, y, 18), 7)
	g:luminaria(20.6, TETO_T, 10, 3, 8, 26, 0.35)

	-- antessala: secretária, espera e segurança
	g = o:grupo("Antessala")
	Moveis.escrivaninha(em(g, 0, y, 30.6), 8, MADEIRA)
	Moveis.cadeira(em(g, 0, y, 33.4), World.preto)
	placa(g, "Presidência", 0, y + 10.6, 20.9, 180, 9)
	placa(g, "Reunião", -21.5, y + 10, 20.9, 180, 6)
	placa(g, "Sala de estar", 21.5, y + 10, 20.9, 180, 7)
	g:ponto("secretaria", 0, y + 3, 27, 180)
	Moveis.sofa(em(g, -10.8, y, 23, 180), 7, World.preto)
	Moveis.sofa(em(g, 10.8, y, 23, 180), 7, World.preto)
	Moveis.sofa(em(g, 0, y, 42.6), 8, MADEIRA)
	Moveis.planta(em(g, -6.4, y, 43), 6)
	Moveis.planta(em(g, 6.4, y, 43), 6)
	for _, x in { -18, 0, 18 } do
		g:luminaria(x, TETO_T, 25, 8, 1.4, 22, 0.35)
	end
	g:luminaria(0, TETO_T, 38, 4, 4, 20, 0.35)

	-- luz da moldura e do mastro, à noite
	local noite = o:grupo("LuzDoTopo")
	for _, x in { -20, 0, 20 } do
		local l = noite:enfeite("Lampada", x - 6, x + 6, TETO_T - 0.25, TETO_T, -3, -2, World.betula)
		Praca.luz(l, 26, 0.7)
	end
	Praca.noite(noite)
	Praca.bandeira(em(o, 0, TETO_T + 2.5, 20), 22, 3)
end

function Prefeitura.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	Praca.construir(o:grupo("Quadra"))
	terreoDeFora(o:grupo("Fora"))
	bloco(o:grupo("BlocoSuspenso"))
	cupulas(o)
	torres(o)
	terreo(o:grupo("Terreo"))
	nobre(o:grupo("PisoNobre"))
	andares(o)
	presidencia(o:grupo("Presidencia"))
end

return Prefeitura
