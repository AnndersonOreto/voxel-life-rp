--!strict
-- Shopping Voxel (VOX-29): dois andares em volta de um átrio com claraboia. No térreo, 8
-- lojas, informações, café e caixas eletrônicos; no 2º, praça de alimentação, fliperama e o
-- cinema. Entradas pela Rua Leste e pelo estacionamento da quadra.
--
-- Coordenadas: x = largura, z negativo = Rua Leste, z positivo = estacionamento. y = 0 é o
-- piso do térreo, na altura da calçada.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.ShoppingCinema)
local D = require(script.Parent.DelegaciaMoveis)
local Elevador = require(script.Parent.Elevador)
local Galeria = require(script.Parent.Galeria)
local HotelJogos = require(script.Parent.HotelJogos)
local Kit = require(script.Parent.Kit)
local Lojas = require(script.Parent.ShoppingLojas)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local MARMORE = Enum.Material.Marble
local TECIDO = Enum.Material.Fabric
local LENHO = Enum.Material.Wood

local Shopping = {}

Shopping.LARGURA = 155
Shopping.FUNDO = 120

-- o meio do prédio fica 4 studs atrás do meio do lote: sobra a calçada da frente
Shopping.ORIGEM = CFrame.new(0, 0, 4)

local X = 74 -- paredes de fora, por dentro
local FRENTE, FUNDOS = -57, 53.5
local TETO, A2, COB = 15, 16, 35
Shopping.A2 = A2
local HALL = 14 -- meia largura das entradas
local CORREDOR = 20 -- vitrines em z = -20 e z = 20
local VAZIO = { 8, 46, -10, 4 } -- |x| e z do vazio do átrio
local ESTEIRAS = { -6, 0 } -- z das escadas rolantes

local GRAFITE = World.preto:Lerp(World.cinza, 0.55)
local PAREDE = World.quartzo:Lerp(World.branco, 0.3)
local MADEIRA = M.MADEIRA
local DESTAQUE = World.laranja

local em = P.em
local vao, vidraca = M.vao, M.vidraca

Shopping.TERREO = {
	{ id = "esportes", x = -59, s = -1 },
	{ id = "moda", x = -29, s = -1 },
	{ id = "eletronicos", x = 29, s = -1 },
	{ id = "brinquedos", x = 59, s = -1 },
	{ id = "moveis", x = -59, s = 1 },
	{ id = "livraria", x = -29, s = 1 },
	{ id = "joalheria", x = 29, s = 1 },
	{ id = "farmacia", x = 59, s = 1 },
}

---------------------------------------------------------------------------------------------
-- Estrutura

local function estrutura(o: Kit.Obra)
	local g = o:grupo("Estrutura")
	g:laje("Chao", -77.5, 77.5, -67.6, 56, -1, -0.03, World.cinzaClaro, { { -75, 75, FRENTE, 54.5 } }, Mat.sidewalk)
	g:caixa("Piso", -75, 75, -1, 0, FRENTE, 54.5, World.quartzo)
	P.piso(g, -X, X, -CORREDOR, CORREDOR, 0, World.quartzo, MARMORE)
	P.piso(g, -HALL, HALL, FRENTE + 0.5, -CORREDOR, 0, World.quartzo, MARMORE)
	P.piso(g, -HALL, HALL, CORREDOR, FUNDOS, 0, World.quartzo, MARMORE)
	local furos = {}
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, VAZIO[1], VAZIO[2])
		table.insert(furos, { a, b, VAZIO[3], VAZIO[4] })
	end
	g:laje("Laje", -X, X, FRENTE, FUNDOS, TETO, A2, World.quartzo, furos)
	-- piso claro do 2º andar, em volta do vazio, com um filete escuro
	for _, r in Kit.recortar(-X, X, -CORREDOR, 13.5, furos) do
		P.piso(g, r[1], r[2], r[3], r[4], A2, World.quartzo, MARMORE)
	end
	g:laje("Cobertura", -75, 75, FRENTE, 54.5, COB, COB + 1, World.quartzo, { { -44, 44, -11, 5 } })
	-- claraboia
	local v = g:vidro(-44, 44, COB + 0.4, COB + 0.7, -11, 5)
	v.Transparency = 0.5
	for i = 0, 11 do
		g:enfeite("Viga", -44 + i * 8 - 0.2, -44 + i * 8 + 0.2, COB - 0.4, COB + 0.9, -11, 5, PAREDE)
	end
	g:enfeite("Viga", -44, 44, COB - 0.4, COB + 0.9, -3.2, -2.8, PAREDE)
	-- paredes dos lados: uma janela alta de cada lado no 2º andar
	for _, s in { -1, 1 } do
		local janela = if s < 0 then { -52, -26, 19, 31 } else { -40, -22, 19, 31 }
		g:parede("z", s * 74.5, FRENTE, 54.5, 0, COB + 3, 1, PAREDE, { janela })
		vidraca(g, "z", s * 74.5, janela, 5)
		for _, z in { -46, -22, 4, 30 } do
			M.jardimVertical(em(g, s * 75, 0, z, -s * 90), 14, 3, 13)
		end
		g:enfeite("Friso", s * 75 - 0.15, s * 75 + 0.15, TETO, A2 + 0.6, FRENTE, 54.5, GRAFITE)
	end
	-- fundos: portas de vidro e a cortina de aço da doca
	local portas = { vao(-6.5, -0.7, 0, 9), vao(0.7, 6.5, 0, 9) }
	g:parede("x", 54, -75, 75, 0, COB + 3, 1, PAREDE, portas)
	for _, p in portas do
		M.portaDeVidro(g, "x", 54, p, true)
	end
	local f = em(g, 0, 0, 54.5, 180)
	f:caixa("Marquise", -11, 11, 10.4, 11.4, -5, 0, GRAFITE)
	f:letreiroGrande("SHOPPING VOXEL", 0, 13.6, -0.05, 24, 3.6, PAREDE, GRAFITE)
	f:enfeite("Friso", -75, 75, TETO + 0.8, A2 + 1.4, -0.2, 0, GRAFITE)
	f:letreiroGrande("CINE VOXEL", 0, 26, -0.1, 34, 8, World.vermelho, World.amarelo)
	for i, x in { -50, -36, 36, 50 } do
		C.filme(em(f, x, 0, 0), i, 20, 11)
	end
	for _, x in { -46, 46 } do
		f:enfeite("CortinaDeAco", x - 6, x + 6, 0, 10, -0.25, 0, World.cinzaClaro)
		for i = 1, 9 do
			f:enfeite("Regua", x - 6, x + 6, i - 0.05, i + 0.05, -0.32, -0.25, World.cinza)
		end
	end
	-- máquinas de ar no telhado
	for i, x in { -58, 0, 58 } do
		local a = em(g, x, COB + 1, if i == 2 then 30 else 20)
		a:caixa("Ar", -5, 5, 0, 4, -3, 3, World.cinzaClaro)
		for _, dx in { -2.5, 2.5 } do
			a:coluna("Helice", dx, 0, 4, 4.3, 3.6, World.cinza)
		end
	end
	-- painéis solares
	for i = 0, 8 do
		for _, z in { -38, 40 } do
			local s = em(g, -56 + i * 14, COB + 1, z)
			s:enfeite("PainelSolar", -5.4, 5.4, 0.8, 1, -3.4, 3.4, World.azul:Lerp(World.preto, 0.4))
			s:enfeite("Suporte", -4.6, 4.6, 0, 0.8, -0.3, 0.3, World.cinza)
		end
	end
	-- paredes entre as lojas, e entre elas e os halls
	for _, s in { -1, 1 } do
		for _, x in { HALL, 44 } do
			g:parede("z", s * x, FRENTE + 0.5, -CORREDOR + 0.5, 0, TETO, 0.2, PAREDE)
			g:parede("z", s * x, CORREDOR - 0.5, FUNDOS, 0, TETO, 0.2, PAREDE)
		end
		local a, b = P.lados(s, HALL, X)
		g:parede("x", -53.6, a, b, 0, TETO, 0.4, PAREDE)
	end
end

---------------------------------------------------------------------------------------------
-- Fachada da Rua Leste

local function fachada(o: Kit.Obra)
	local g = o:grupo("Fachada")
	local z = FRENTE
	for _, s in { -1, 1 } do
		-- vitrines iluminadas das lojas
		local a, b = P.lados(s, 16, 74)
		g:caixa("Base", a, b, 0, 1, z - 0.3, z + 0.3, GRAFITE)
		vidraca(g, "x", z, { a, b, 1, 11 }, 5.8)
		g:caixa("Testeira", a, b, 11, A2 + 1, z - 0.6, z + 0.5, PAREDE)
		g:enfeite("Friso", a, b, 11, 11.5, z - 0.8, z - 0.6, DESTAQUE, Mat.light)
		g:caixa("Pilar", s * 15 - 1, s * 15 + 1, 0, COB + 3, z - 0.6, z + 0.5, PAREDE)
		for _, x in { 22, 36, 52, 67 } do
			g:luminaria(s * x, TETO, -55.4, 3, 1, 9, 0.35, true)
		end
	end
	for i = 0, 3 do
		Galeria.manequim(
			em(g, -21 - i * 5.4, 1, -55.3),
			World.cinza,
			({ World.vermelho, World.azul, World.verde, World.laranja })[i + 1]
		)
		local b = g:enfeite(
			"Bola",
			-50.5 - i * 6,
			-48 - i * 6,
			1,
			3.5,
			-56.5,
			-54,
			({ World.laranja, World.branco, World.amarelo, World.azulClaro })[i + 1]
		)
		b.Shape = Enum.PartType.Ball
		local t = em(g, 21 + i * 6, 0, -53.9)
		t:enfeite("TV", -2.4, 2.4, 3.6, 7, -0.4, 0, World.preto)
		t:enfeite(
			"Tela",
			-2.2,
			2.2,
			3.8,
			6.8,
			-0.46,
			-0.4,
			({ World.azulClaro, World.lima, World.roxo, World.laranja })[i + 1],
			Mat.light
		)
		local c = em(g, 49 + i * 6, 0, -55.2, i * 11)
		c:enfeite(
			"Bloco",
			-1.2,
			1.2,
			1,
			3.4,
			-1.2,
			1.2,
			({ World.vermelho, World.azul, World.amarelo, World.lima })[i + 1]
		)
		c:enfeite(
			"Bloco",
			-0.8,
			0.8,
			3.4,
			5,
			-0.8,
			0.8,
			({ World.amarelo, World.lima, World.azulClaro, World.rosa })[i + 1]
		)
	end
	for _, r in
		{ { -68, "ARENA ESPORTES" }, { -29, "ESTILO" }, { 29, "VOXEL TECH" }, { 59, "BLOCOLÂNDIA" } } :: { any }
	do
		g:letreiroGrande(r[2], math.clamp(r[1], -59, 59), 14.2, z - 0.6, 25, 4, PAREDE, GRAFITE)
	end
	-- 2º andar: vidro no fliperama e no meio; à direita, o telão
	g:parede("x", z, -74, -16, A2 + 1, COB + 3, 1, PAREDE, { { -72, -18, 19, 31 } })
	vidraca(g, "x", z, { -72, -18, 19, 31 }, 6)
	g:parede("x", z, 16, 74, A2 + 1, COB + 3, 1, PAREDE)
	g:caixa("Moldura", 23, 67, 18.4, 32.6, z - 1.2, z - 0.5, GRAFITE)
	g:enfeite("Telao", 24, 66, 19.2, 31.8, z - 1.4, z - 1.2, World.azulClaro, Mat.light)
	g:enfeite("Telao", 24, 66, 19.2, 23, z - 1.46, z - 1.4, World.lima)
	g:enfeite("Telao", 54, 60, 26, 30, z - 1.46, z - 1.4, World.amarelo)
	for i = 0, 5 do
		local h = 2.4 + i * 7 % 5
		g:enfeite(
			"Telao",
			26 + i * 4.4,
			29.2 + i * 4.4,
			23,
			23 + h,
			z - 1.5,
			z - 1.4,
			({ World.vermelho, World.branco, World.laranja })[i % 3 + 1]
		)
	end
	-- entrada: vidro de cima a baixo, dentro de um pórtico branco
	local portas = { vao(-7.6, -0.9, 0, 9.4), vao(0.9, 7.6, 0, 9.4) }
	vidraca(g, "x", z, { -14, 14, 0, TETO - 0.4 }, 5.6, portas)
	vidraca(g, "x", z, { -14, 14, A2 + 0.6, 32 }, 5.6)
	g:caixa("Testeira", -14, 14, 32, COB + 3, z - 0.5, z + 0.5, PAREDE)
	g:caixa("Testeira", -14, 14, TETO - 0.4, A2 + 0.6, z - 0.5, z + 0.5, GRAFITE)
	for _, p in portas do
		o:portaNoVao("x", z, p, GRAFITE, GRAFITE, true)
	end
	for _, s in { -1, 1 } do
		g:caixa("Portico", s * 17.5 - 1.5, s * 17.5 + 1.5, 0, COB + 3, z - 6, z - 0.6, World.branco)
	end
	g:caixa("Portico", -19, 19, COB + 3, COB + 6, z - 6, z + 0.5, World.branco)
	g:letreiroGrande("SHOPPING VOXEL", 0, COB + 0.2, z - 0.5, 31, 5.4, World.branco, GRAFITE)
	g:caixa("Marquise", -16, 16, 12, 12.8, z - 5.6, z - 0.4, MADEIRA, LENHO)
	-- de noite
	local n = o:grupo("LuzesDaFachada")
	for _, x in { -10, 0, 10 } do
		PatioPecas.luz(n:enfeite("Lampada", x - 1.5, x + 1.5, 11.8, 12, z - 3.4, z - 2.6, World.quartzo), 18, 0.3)
	end
	for _, x in { -60, -32, 32, 60 } do
		PatioPecas.luz(n:enfeite("Lampada", x - 2, x + 2, 11.6, 11.9, z - 1.6, z - 0.7, World.quartzo), 18, 0.25)
	end
	PatioPecas.noite(n)
	-- calçada da frente
	for _, s in { -1, 1 } do
		for _, x in { 26, 44, 62 } do
			M.jardineira(em(o, s * x, 0, -62.6), 3.4, 9, 4.6)
		end
		for _, x in { 35, 53 } do
			Moveis.bancoDePraca(em(o, s * x, 0, -62.4))
		end
	end
end

---------------------------------------------------------------------------------------------
-- Átrio

-- Escada rolante parada: sobe de (0, 0) para -Z, 16 de altura em 26 de comprimento.
local function escadaRolante(o: Kit.Obra)
	o:lance(-1.6, 1.6, 0, -26, 0, A2, nil, GRAFITE)
	for i = 0, 15 do
		o:enfeite("Faixa", -1.6, 1.6, i + 1, i + 1.03, -(i + 0.2) * 1.625, -(i + 0.05) * 1.625, World.amarelo)
	end
	for _, x in { -1.85, 1.85 } do
		local a, b = Vector3.new(x, 1.5, 0), Vector3.new(x, A2 + 1.5, -26)
		local vidro = Pecas.viga(
			o.pai,
			"Vidro",
			o.cf:PointToWorldSpace(a),
			o.cf:PointToWorldSpace(b),
			0.16,
			2.6,
			World.vidro,
			Mat.glass,
			true
		)
		if vidro then
			vidro.Transparency = 0.6
			vidro.CastShadow = false
		end
		o:barra("Corrimao", a + Vector3.new(0, 1.6, 0), b + Vector3.new(0, 1.6, 0), 0.5, 0.35, World.preto)
		o:barra("Lateral", a - Vector3.new(0, 1.9, 0), b - Vector3.new(0, 1.9, 0), 0.5, 1.3, World.cinzaClaro)
	end
end

local function atrio(o: Kit.Obra)
	local g = o:grupo("Atrio")
	local z0, z1 = VAZIO[3], VAZIO[4]
	for _, s in { -1, 1 } do
		for _, z in ESTEIRAS do
			escadaRolante(em(g, s * 34, 0, z, s * 90))
		end
		local a, b = P.lados(s, VAZIO[1], VAZIO[2])
		for _, z in { z0, z1 } do
			g:guarda("x", z, a, b, A2, GRAFITE)
			g:enfeite("Borda", a, b, TETO - 0.4, A2, z - 0.15, z + 0.15, MADEIRA, LENHO)
		end
		g:guarda("z", s * VAZIO[2], z0, z1, A2, GRAFITE)
		for _, t in { { z0, -7.9 }, { -4.1, -1.9 }, { 1.9, z1 } } do
			g:guarda("z", s * VAZIO[1], t[1], t[2], A2, GRAFITE)
		end
		-- árvore alta no vazio, com bancos em volta
		M.jardineira(em(g, s * 43, 0, -3), 5, 15, 5.6)
		for _, z in { -14.4, 8.6 } do
			Moveis.sofa(em(g, s * 24, 0, z, if z < 0 then 180 else 0), 8, World.cinza)
			Moveis.planta(em(g, s * 30, 0, z), 5)
			Moveis.sofa(em(g, s * 56, A2, if z < 0 then -11.6 else 3, if z < 0 then 180 else 0), 7, DESTAQUE)
		end
		for _, x in { 12, 30, 48, 66 } do
			for _, z in { -15, 9 } do
				g:luminaria(s * x, TETO, z, 5, 1.2, 24, 0.26, true)
				g:luminaria(s * x, COB, z, 5, 1.2, 28, 0.3, true)
			end
		end
	end
	-- balcão redondo de informações, embaixo da passarela
	local i = em(g, 0, 0, -3)
	i:coluna("Balcao", 0, 0, 0, 3.4, 9, World.branco)
	i:coluna("Tampo", 0, 0, 3.4, 3.7, 9.6, MADEIRA)
	i:coluna("Coluna", 0, 0, 3.7, TETO, 2.4, PAREDE)
	i:letreiro("INFORMAÇÕES", 0, 8.4, -1.1, 8, 1.8, DESTAQUE, World.branco)
	i:ponto("informacoes", 0, 3, -7.4, 180)
	-- elevador na ponta norte
	Elevador.construir(em(g, 70.4, 0, -3, 90), "Shopping", {
		{ nome = "Lojas", sigla = "1", y = 0, teto = TETO },
		{ nome = "Cinema e comida", sigla = "2", y = A2, teto = COB },
	}, PAREDE)
	-- café na ponta sul
	local c = em(g, -66, 0, -3, -90)
	M.balcaoDeBar(c, 12, 5, MADEIRA, World.quartzo)
	M.garrafas(em(c, 0, 0, 6.6), 12, 9)
	c:caixa("Cafeteira", -4.6, -2.2, 3.95, 5.6, -0.4, 0.7, World.cinza)
	c:ponto("cafe", 5.2, 3, -4.6, 180)
	c:letreiro("CAFÉ DO ÁTRIO", 0, 11, 5.6, 12, 2, MADEIRA, World.branco)
	Moveis.planta(em(g, -71, A2, -3), 7)
	Moveis.sofa(em(g, -66, A2, -3, -90), 8, World.cinza)
end

local function halls(o: Kit.Obra)
	local g = o:grupo("Halls")
	-- entrada da rua: caixas eletrônicos de um lado, diretório das lojas do outro
	for i = 0, 3 do
		Moveis.caixaEletronico(em(g, -13.8, 0, -48 + i * 5, -90))
	end
	local d = em(g, 13.8, 0, -40, 90)
	d:enfeite("Diretorio", -9, 9, 2, 12, -0.3, 0, GRAFITE)
	d:letreiro("LOJAS", 0, 10.8, -0.3, 8, 1.8, GRAFITE, World.branco)
	for i, l in Shopping.TERREO do
		local loja = Lojas.LISTA[l.id]
		local x = if i <= 4 then 4.4 else -4.4
		d:letreiro(loja.nome, x, 8.8 - ((i - 1) % 4) * 1.7, -0.3, 8, 1.4, loja.cor, World.branco)
	end
	for _, z in { -50, -38, -26 } do
		g:luminaria(0, TETO, z, 10, 1.4, 24, 0.28, true)
	end
	-- banheiros, dos dois lados do corredor do estacionamento
	for _, s in { -1, 1 } do
		local v = vao(33, 37, 0, 8.6)
		g:parede("z", s * 5.5, 28, FUNDOS, 0, TETO, 0.5, PAREDE, { v })
		M.porta(g, "z", s * 5.5, v, s < 0)
		local a, b = P.lados(s, 5.25, HALL)
		g:parede("x", 28, a, b, 0, TETO, 0.5, PAREDE)
		M.placa(g, if s < 0 then "Masculino" else "Feminino", s * 5.2, 10, 35, s * 90, 6)
		D.cabines(em(g, s * 9.8, 0, 50.4), 2)
		local l = em(g, s * 13.8, 0, 36, s * 90)
		l:caixa("Pia", -5, 5, 2.4, 3, -1.8, 0, World.quartzo, MARMORE)
		for _, x in { -3, 0, 3 } do
			l:coluna("Cuba", x, -1, 3, 3.1, 1.2, World.cinzaClaro, false)
			l:enfeite("Torneira", x - 0.1, x + 0.1, 3, 3.8, -0.4, -0.2, World.cinza)
		end
		local e = l:enfeite("Espelho", -5, 5, 4, 8, -0.12, 0, World.vidro, Mat.glass)
		e.Reflectance = 0.45
		g:luminaria(s * 10, TETO, 38, 4, 1, 18, 0.26, true)
		Moveis.planta(em(g, s * 11, 0, 25), 6)
	end
	for _, z in { 24, 36, 48 } do
		g:luminaria(0, TETO, z, 6, 1.2, 18, 0.24, true)
	end
end

---------------------------------------------------------------------------------------------
-- 2º andar, na frente: praça de alimentação e fliperama

local function comida(o: Kit.Obra)
	local g = o:grupo("PracaDeAlimentacao")
	local q = em(g, 0, A2, 0)
	q:enfeite("Piso", -13.8, X, 0, 0.07, FRENTE + 0.5, -CORREDOR, World.betula, Enum.Material.WoodPlanks)
	for i, k in Lojas.QUIOSQUES do
		Lojas.quiosque(em(q, 81.5 - i * 15, 0, -43.4, 180), k, COB - A2)
	end
	for i = 0, 4 do
		for k = 0, 1 do
			M.mesaPosta(em(q, 21 + i * 11.4, 0, -34 + k * 9.6), if (i + k) % 2 == 0 then DESTAQUE else World.quartzo)
		end
	end
	for _, x in { -7.6, 7.6 } do
		for k = 0, 2 do
			M.mesaPosta(em(q, x, 0, -50.6 + k * 11), if k % 2 == 0 then World.quartzo else DESTAQUE)
		end
	end
	for _, z in { -45, -34 } do
		M.jardineira(em(q, 0, 0, z), 2.6, 9, 4)
	end
	for _, x in { 0, 24, 46, 66 } do
		for _, z in { -36, -25 } do
			q:luminaria(x, COB - A2, z, 6, 1.4, 28, 0.3)
		end
	end
	q:luminaria(0, COB - A2, -49, 6, 1.4, 28, 0.3)
	for _, x in { 15.4, 72.4 } do
		-- lixeiras com bandejas
		local l = em(q, x, 0, -22)
		l:caixa("Lixeira", -1.2, 1.2, 0, 4, -0.9, 0.9, MADEIRA, LENHO)
		l:enfeite("Bandejas", -1, 1, 4, 4.5, -0.7, 0.7, DESTAQUE)
	end
end

local function fliperama(o: Kit.Obra)
	local g = o:grupo("Fliperama")
	local q = em(g, 0, A2, 0)
	local alto = COB - A2
	local escuro = World.azul:Lerp(World.preto, 0.6)
	q:enfeite("Carpete", -X, -14, 0, 0.07, FRENTE + 0.5, -CORREDOR, escuro, TECIDO)
	q:enfeite("Forro", -X, -14.3, alto - 0.12, alto - 0.02, FRENTE + 0.5, -CORREDOR - 0.3, escuro)
	for i = 0, 17 do
		local x, z = -71 + i * 7 % 55, -54 + i * 11 % 32
		q:enfeite("Desenho", x, x + 1.4, 0.07, 0.1, z, z + 1.4, ({ World.roxo, World.ciano, World.magenta })[i % 3 + 1])
	end
	q:parede("x", -CORREDOR, -X, -14, 0, alto, 0.6, escuro, { { -52, -36, 0, 11 } }, PAREDE)
	q:parede("z", -14, FRENTE + 0.5, -CORREDOR + 0.3, 0, alto, 0.6, escuro, nil, PAREDE)
	local f = em(q, -44, 0, -CORREDOR + 0.3, 180)
	f:letreiro("FLIPERAMA", 0, 13.6, 0, 22, 3.6, World.roxo, World.amarelo)
	for _, x in { -8.4, 8.4 } do
		f:enfeite("Neon", x - 0.2, x + 0.2, 0, 11.4, -0.2, 0, World.magenta, Mat.light)
	end
	f:enfeite("Neon", -8.6, 8.6, 11.2, 11.6, -0.2, 0, World.magenta, Mat.light)
	local nomes = { "INVASORES", "CORRIDA", "BLOCOS", "DRAGÃO", "NAVE", "LUTA", "LABIRINTO", "SAPO" }
	local cores = {
		World.vermelho,
		World.azulClaro,
		World.amarelo,
		World.lima,
		World.roxo,
		World.laranja,
		World.ciano,
		World.rosa,
	}
	for i = 1, 8 do
		local x = if i <= 4 then -72.4 + i * 4.2 else -36.6 + (i - 4) * 4.2
		HotelJogos.fliperama(em(q, x, 0, -22.4), cores[i], nomes[i])
	end
	HotelJogos.hoquei(em(q, -58, 0, -38, 90))
	HotelJogos.hoquei(em(q, -58, 0, -48, 90))
	HotelJogos.danca(em(q, -40, 0, -53, 180))
	HotelJogos.danca(em(q, -30, 0, -53, 180))
	for _, z in { -32, -40 } do
		HotelJogos.basquete(em(q, -18.6, 0, z, 90))
	end
	local b = em(q, -70.4, 0, -36, -90)
	Galeria.balcao(b, 9, World.roxo, "fichas")
	b:enfeite("Premios", -4.4, 4.4, 5, 9.6, 3, 3.3, World.magenta)
	for i = 0, 3 do
		b:enfeite("Premio", -3.9 + i * 2.1, -2.5 + i * 2.1, 5.8, 7.4, 2.2, 3, cores[i * 2 + 1], TECIDO)
	end
	for i, x in { -64, -46, -28 } do
		for k, z in { -30, -48 } do
			q:luminaria(x, alto - 0.1, z, 5, 1.2, 26, 0.3)
			q:enfeite("Neon", x - 6, x + 6, alto - 0.4, alto - 0.1, z + 5, z + 5.3, cores[i + k * 2 + 1], Mat.light)
		end
	end
end

function Shopping.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * Shopping.ORIGEM)
	estrutura(o)
	fachada(o)
	atrio(o)
	halls(o)
	for _, l in Shopping.TERREO do
		Lojas.montar(em(o, l.x, 0, l.s * CORREDOR, if l.s < 0 then 180 else 0), l.id, TETO)
	end
	comida(o)
	fliperama(o)
	C.construir(em(o:grupo("Cinema"), 0, A2, 0), COB - A2)
end

return Shopping
