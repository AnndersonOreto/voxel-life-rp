--!strict
-- Prefeitura (VOX-29), pedido de 22/12: ocupa a quadra inteira e tem que ser lembrada só pelo
-- formato. Branco e mármore por fora, madeira antiga por dentro, vidro azul.
--
--   Subsolo       o Congresso: Salão Negro, Câmara e Senado (PrefeituraPlenarios).
--   Térreo        recuado, atrás de colunas de ponta fina: saguão, atendimento, votação
--                 (urnas), Tesouro e candidaturas, sala de imprensa e o mural de leis.
--   Piso nobre    bloco suspenso sobre a entrada, com lâminas brancas na frente: Salão Verde
--                 e Salão Azul no meio, sala das comissões (oeste) e Salão Nobre (leste).
--   Cobertura     terraço com a cuia (Câmara) e a cúpula (Senado), símbolos das duas casas.
--   Torres        duas, com o vão aberto entre elas e duas pontes: gabinetes, secretarias.
--                 Cada uma tem a sua escada e um elevador, do subsolo ao topo.
--   Topo          bloco que liga as torres: gabinete presidencial (PrefeituraGabinete).
--
-- Lote de 238 x 168, com o meio em (0, 0). z negativo = Avenida Central e praça. A praça da
-- frente, o heliponto, os jardins e o estacionamento ficam em PrefeituraPraca.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Elevador = require(script.Parent.Elevador)
local Gabinete = require(script.Parent.PrefeituraGabinete)
local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Plenarios = require(script.Parent.PrefeituraPlenarios)
local Praca = require(script.Parent.PrefeituraPraca)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local MARMORE = Enum.Material.Marble
local LENHO = Enum.Material.Wood
local TECIDO = Enum.Material.Fabric

local Prefeitura = {}

Prefeitura.LARGURA = 238
Prefeitura.FUNDO = 168

local BRANCO, INTERNA, MADEIRA, MADEIRA2, OURO = P.BRANCO, P.INTERNA, P.MADEIRA, P.MADEIRA2, P.OURO
local em, lados, cx, vx, azulado = P.em, P.lados, P.cx, P.vx, P.azulado
local paredeCom, lambri, placa, piso, coluna = P.paredeCom, P.lambri, P.placa, P.piso, P.coluna
local casca, furoRedondo, aro = P.casca, P.furoRedondo, P.aro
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

Prefeitura.NIVEIS = {
	subsolo = Plenarios.PISO,
	terreo = PISO,
	nobre = NOBRE,
	cobertura = COB,
	a2 = A2,
	a3 = A3,
	topo = TOPO,
}
Prefeitura.SUBSOLO = Plenarios.SUBSOLO

-- Escada de cada torre (x para o lado leste; a do oeste é o espelho).
local NUCLEO = { 9, 25, 29, 43.5 }
local ESCADA_NOBRE = { -7.5, 7.5, -4, 24 } -- furo da escada principal no piso nobre
local PLENARIO_X, PLENARIO_Z = 49, 10 -- meio da cúpula e da cuia
-- Elevador de cada torre (lado leste; o do oeste é o espelho): x0, x1, z0, z1. Porta em +z.
local ELEVADOR = { 17.4, 25, 5, 12 }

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
	o:laje("Embasamento", -60, 60, -28, 44.6, -1, PISO, BRANCO, Plenarios.FUROS)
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
	o:comPortas({ Acesso = "funcionarios" }):portaNoVao("x", 44, fundos, MADEIRA, OURO, false, true)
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
	for _, r in Kit.recortar(-55.5, 55.5, -13.4, 43.5, Plenarios.FUROS) do
		piso(o, r[1], r[2], r[3], r[4], PISO, World.branco, MARMORE)
	end
	for _, s in { -1, 1 } do
		-- descida para o Congresso, ao lado da escada principal
		local x = s * 11.5
		o:enfeite("Tirante", x - 2.6, x - 2.45, PISO + 10.6, TETO, 0.5, 0.65, OURO)
		o:enfeite("Tirante", x + 2.45, x + 2.6, PISO + 10.6, TETO, 0.5, 0.65, OURO)
		o:letreiro("Câmara e Senado ▼", x, PISO + 9.8, 0.8, 7, 1.7, MADEIRA, World.branco)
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
		local r = em(o, s * 18, PISO, -8.6, s * 90)
		r:caixa("Balcao", -4, 4, 0, 3.4, -1, 1, MADEIRA, LENHO)
		r:caixa("Tampo", -4.4, 4.4, 3.4, 3.8, -1.3, 1.3, BRANCO, MARMORE)
		r:enfeite("Tela", -2.6, -0.4, 4.3, 5.7, 0.2, 0.4, World.preto)
		r:enfeite("Tela", -1.7, -1.3, 3.8, 4.4, 0.2, 0.4, World.cinza)
		r:letreiro(if s > 0 then "Votação" else "Informações", 0, 1.8, -1, 6, 1.4, MADEIRA, World.branco)
		Moveis.cadeira(em(r, 0, 0, 3), World.preto)
		r:ponto("informacoes", 0, 3, -4, 180)
		Moveis.planta(em(o, s * 25, PISO, -11.6), 8)
		-- coluna redonda do saguão
		o:coluna("Coluna", s * 18.6, 1.6, PISO, TETO, 2, BRANCO)
		o:coluna("Coluna", s * 18.6, 1.6, PISO, PISO + 0.8, 2.8, OURO, false)
		o:luminaria(s * 16, TETO, -6, 8, 2, 24, 0.22)
		o:luminaria(s * 16, TETO, 20, 8, 2, 22, 0.16)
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

-- Sala das comissões (oeste), sob a cuia: mesa em ferradura, plateia e telão.
local function comissoes(o: Kit.Obra)
	piso(o, -21.6, 21.6, -13.6, 33.6, 0, VERDE, Enum.Material.Carpet)
	local foco = Vector3.new(0, 0, 14)
	for i = -4, 4 do
		local a = math.rad(i * 21)
		local p = foco + Vector3.new(math.sin(a) * 11, 0, math.cos(a) * 11)
		local m = o:em(CFrame.lookAt(p, foco))
		m:caixa("Mesa", -2.1, 2.1, 0, 2.8, -2.7, -2.4, MADEIRA, LENHO)
		m:caixa("Mesa", -2.2, 2.2, 2.8, 3.1, -2.9, -1.2, MADEIRA2, LENHO)
		m:enfeite("Microfone", 0.7, 0.8, 3.1, 4.2, -2.2, -2.1, World.preto)
		Moveis.cadeira(m, if i == 0 then World.vermelho else World.preto)
	end
	Praca.tribuna(em(o, 0, 0, 12, 180))
	o:ponto("comissao", 0, 3, 9.6, 180)
	for _, s in { -1, 1 } do
		for _, z in { -10, -6, 4.5, 8.5 } do
			for k = 0, 2 do
				Moveis.cadeira(em(o, s * (6.4 + k * 3), 0, z - 1.5, 180), VERDE)
			end
		end
		Praca.bandeira(em(o, if s > 0 then 9 else -11.6, 0, 31.6), 10)
		Moveis.planta(em(o, s * 19.6, 0, 31), 8)
	end
	Moveis.tv(em(o, 0, 0, 33.4), 9, 12)
end

-- Salão Nobre (leste), sob a cúpula: recepções, posses e jantares.
local function salaoNobre(o: Kit.Obra)
	piso(o, -21.6, 21.6, -13.6, 33.6, 0, World.carvalho, Enum.Material.WoodPlanks)
	local meio = em(o, 0, 0, PLENARIO_Z)
	P.elipse(meio, 14, 12, 0.12, 28, OURO, Enum.Material.Carpet)
	P.elipse(meio, 13.4, 11.4, 0.17, 28, AZUL, Enum.Material.Carpet)
	Moveis.lustre(meio, 14, 24, 13, 50)
	for _, s in { -1, 1 } do
		Moveis.sofa(em(o, s * 7.4, 0, 15, s * 90), 8, World.quartzo)
		Moveis.sofa(em(o, s * 7.4, 0, 4.4, s * 90), 8, World.quartzo)
		-- mesas de recepção com flores
		for _, z in { -8, 26 } do
			local m = em(o, s * 14, 0, z)
			m:coluna("Mesa", 0, 0, 0, 3, 4.4, World.branco)
			m:coluna("Toalha", 0, 0, 2.9, 3.1, 4.8, OURO, false)
			m:enfeite("Flores", -0.8, 0.8, 3.1, 4.6, -0.8, 0.8, if s > 0 then World.vermelho else World.rosa)
		end
		for i, z in { -4, 13, 28 } do
			Moveis.quadro(em(o, s * 21.5, 0, z, -s * -90), 9, 7, 5, i + s + 1)
		end
		Moveis.planta(em(o, s * 19.6, 0, 31), 8)
	end
	Moveis.mesaDeCentro(em(o, 0, 0, 15), 4, 6)
	Moveis.mesaDeCentro(em(o, 0, 0, 4.4), 4, 6)
	-- piano de cauda
	local p = em(o, 0, 0, 27, 180)
	p:caixa("Piano", -2.6, 2.6, 2.4, 3.6, -3, 2, World.preto)
	p:enfeite("Teclas", -2.3, 2.3, 3.2, 3.4, 2, 2.6, World.branco)
	p:enfeite("Tampa", -2.6, -2.4, 3.6, 7, -3, 1.4, World.preto)
	for _, x in { -2.2, 2.2 } do
		p:enfeite("Pe", x - 0.2, x + 0.2, 0, 2.4, 1, 1.4, World.preto)
	end
	p:enfeite("Pe", -0.2, 0.2, 0, 2.4, -2.4, -2, World.preto)
	Moveis.cadeira(em(p, 0, 0, 4.4), World.preto)
	o:ponto("salao_nobre", 0, 3, 10, 180)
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
		placa(o, if s > 0 then "Salão Nobre" else "Comissões", s * 26.4, NOBRE + 10.8, -0.4, s * 90, 8)
		placa(o, if s > 0 then "Salão Nobre" else "Comissões", s * PLENARIO_X, NOBRE + 10.4, -14.4, 0, 8)
		Moveis.sofa(em(o, s * 24.6, NOBRE, 22, s * 90), 8, World.preto)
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

	-- as duas salas, sob a cuia e a cúpula
	local oeste = em(o:grupo("Comissoes"), -PLENARIO_X, NOBRE, 0)
	comissoes(oeste)
	aro(em(oeste, 0, 0, PLENARIO_Z), 13.2, 14.9, 2.4, 20, MADEIRA)
	aro(em(oeste, 0, 0, PLENARIO_Z), 12.6, 14.3, 0.3, 20, World.betula)
	oeste:luminaria(0, 23.2, PLENARIO_Z, 12, 12, 44, 0.55)
	local leste = em(o:grupo("SalaoNobre"), PLENARIO_X, NOBRE, 0)
	salaoNobre(leste)
	aro(em(leste, 0, 0, PLENARIO_Z), 16.6, 14.9, 2.4, 20, OURO)
	for _, c in { oeste, leste } do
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
			g:luminaria(s * 13, y + 12, 12, 5, 2, 24, 0.35)
			g:luminaria(s * 17, y + 12, 25, 6, 1.4, 18, 0.3)
			if i < 3 then
				-- sala com divisórias de vidro; do lado, o corredor do elevador
				local porta = vx(s, 9.8, 16, y, y + 8.5)
				local d0, d1 = lados(s, 9, 17.2)
				for _, r in Kit.recortar(d0, d1, y, y + 12, { porta }) do
					g:vidro(r[1], r[2], r[3], r[4], 19.9, 20.1)
				end
				g:enfeite("Travessa", d0, d1, y + 8.5, y + 9.1, 19.7, 20.3, MADEIRA, LENHO)
				g:portaNoVao("x", 20, porta, MADEIRA, OURO, false, true)
				cx(g, s, "Divisoria", 17, 17.2, y, y + 12, ELEVADOR[4], 20, INTERNA)
				placa(g, nomes[i], s * 13, y + 10, 20.4, 180, 8)
				Moveis.escrivaninha(em(g, s * 13, y, 9.6, 180), 6, MADEIRA)
				Moveis.cadeira(em(g, s * 13, y, 6.8, 180), World.preto)
				Moveis.cadeira(em(g, s * 13, y, 12.6), cor)
				g:ponto("gabinete", s * 13, y + 3, 13.6, 0)
				Moveis.arquivo(em(g, s * 15.4, y, 17, s * 90), 1)
			end
		end
		-- 3º andar aberto: Casa Civil (oeste) e gabinete do vice (leste)
		Moveis.tapete(em(g, s * 13, A3, 20.4), 8, 9, if s > 0 then World.vermelho else World.verde)
		Moveis.escrivaninha(em(g, s * 13, A3, 20.4, -s * 90), 7, MADEIRA)
		Moveis.cadeira(em(g, s * 10.4, A3, 20.4, -s * 90), World.preto)
		Moveis.cadeira(em(g, s * 16.4, A3, 18.8, s * 90), cor)
		Moveis.cadeira(em(g, s * 16.4, A3, 22, s * 90), cor)
		Praca.bandeira(em(g, if s > 0 then 9.6 else -12.2, A3, 25.6), 8)
		placa(g, if s > 0 then "Vice-presidência" else "Casa Civil", s * 17, A3 + 10, 28.6, 180, 9)
		g:ponto(if s > 0 then "vice_presidencia" else "casa_civil", s * 18.4, A3 + 3, 20.4, s * 90)
	end
end

-- Um elevador em cada torre, do subsolo ao topo.
local function elevadores(o: Kit.Obra)
	local lista = {
		{ nome = "Câmara e Senado", sigla = "S", y = Plenarios.PISO, teto = Plenarios.FORRO },
		{ nome = "Térreo", sigla = "T", y = PISO, teto = TETO },
		{ nome = "Piso nobre", sigla = "1", y = NOBRE, teto = TETO_N },
		{ nome = "Terraço", sigla = "2", y = COB, teto = A2 - 1 },
		{ nome = "Gabinetes", sigla = "3", y = A2, teto = A3 - 1 },
		{ nome = "Vice e Casa Civil", sigla = "4", y = A3, teto = TOPO - 1.5 },
		{ nome = "Presidência", sigla = "5", y = TOPO, teto = TETO_T },
	}
	for _, s in { -1, 1 } do
		local x = s * (ELEVADOR[1] + ELEVADOR[2]) / 2
		Elevador.construir(
			em(o, x, 0, (ELEVADOR[3] + ELEVADOR[4]) / 2, 180),
			if s > 0 then "Prefeitura, torre leste" else "Prefeitura, torre oeste",
			lista,
			INTERNA
		)
	end
end

function Prefeitura.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	Praca.construir(o:grupo("Quadra"))
	Plenarios.construir(o:grupo("Subsolo"))
	terreoDeFora(o:grupo("Fora"))
	bloco(o:grupo("BlocoSuspenso"))
	cupulas(o)
	torres(o)
	terreo(o:grupo("Terreo"))
	nobre(o:grupo("PisoNobre"))
	andares(o)
	elevadores(o:grupo("Elevadores"))
	Gabinete.construir(o:grupo("Presidencia"), TOPO, TETO_T, furosDosNucleos(), ELEVADOR)
end

return Prefeitura
