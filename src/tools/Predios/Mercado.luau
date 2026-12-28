--!strict
-- Mercado (VOX-29): supermercado moderno de concreto claro, madeira e vidro, na esquina da
-- Rua do Hotel com a Rua do Sul.
--
--   Térreo     entrada com caixas (só cenário); salão de pé-direito alto com freezers de bebida no
--              fundo e duas ilhas de prateleiras; estoque com câmara fria e doca para o pátio.
--   Mezanino   lanchonete aberta para o salão, banheiro, gerência, segurança e copa.
--
-- Coordenadas: o meio do lote "mercado" (72 x 66) em (0, 0); z negativo = Rua do Hotel;
-- x negativo = Rua do Sul. O estacionamento, a doca e a passagem até a Loja de Armas ficam
-- em MercadoPatio; caixas, placas e paletes em MercadoMoveis.
--
-- Regra do dono (VOX-48): tudo o que aparece no salão está à venda. Por isso as prateleiras não são
-- construídas aqui: cada ponto "prateleira" diz o produto, e o módulo Shop põe o móvel cheio dele.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.MercadoMoveis)
local D = require(script.Parent.DelegaciaMoveis)
local H = require(script.Parent.HospitalMoveis)
local J = require(script.Parent.JornalMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Patio = require(script.Parent.MercadoPatio)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local MARMORE = Enum.Material.Marble
local TABUA = Enum.Material.WoodPlanks
local LENHO = Enum.Material.Wood

local Mercado = {}

Mercado.LARGURA = 72
Mercado.FUNDO = 66
Mercado.ALEM = Patio.ALEM

local PISO, A2, COB = 0.3, 11.3, 21
local LAJE = 1
Mercado.NIVEIS = { terreo = PISO, a2 = A2 }

local X, ZF, ZT = 34, -26, 30 -- paredes de fora
local ZB = 15 -- beira do mezanino e parede do fundo do salão
local ESCADA = { 28.7, 33.5 } -- escada do salão ao mezanino, encostada no leste
Mercado.CAIXAS = { -24, -16, -8, 0, 8 }

-- Uma prateleira por linha: produto, x, z e o giro do ponto, que olha para a prateleira (0 = -Z,
-- 180 = +Z, -90 = +X, 90 = -X). O número de cada uma é o lugar dela na lista: junte as novas no fim.
local ILHAS = { -14, 4 } -- o meio de cada ilha, com prateleiras dos dois lados
Mercado.PRATELEIRAS = {
	{ "agua", -29.6, 11.6, 180 },
	{ "agua", -24.4, 11.6, 180 },
	{ "agua", -17.6, 11.6, 180 },
	{ "refrigerante", -12.4, 11.6, 180 },
	{ "refrigerante", -5.6, 11.6, 180 },
	{ "refrigerante", -0.4, 11.6, 180 },
	{ "biscoito", ILHAS[1] - 3.4, -2.1, -90 },
	{ "biscoito", ILHAS[1] - 3.4, 3.1, -90 },
	{ "pao", ILHAS[1] + 3.4, -2.1, 90 },
	{ "pao", ILHAS[1] + 3.4, 3.1, 90 },
	{ "bandagem", ILHAS[2] - 3.4, -2.1, -90 },
	{ "kit_medico", ILHAS[2] - 3.4, 3.1, -90 },
	{ "mochila", ILHAS[2] + 3.4, -2.1, 90 },
	{ "mochila", ILHAS[2] + 3.4, 3.1, 90 },
} :: { { any } }

local em = P.em
local vao, porta, vidraca = M.vao, M.porta, M.vidraca
local VERDE, ESCURO, CLARO, PAREDE, MADEIRA = C.VERDE, C.ESCURO, C.CLARO, C.PAREDE, C.MADEIRA

---------------------------------------------------------------------------------------------
-- Casca

-- Ripas de madeira em pé, encostadas em z = 0 (frente em -Z).
local function ripado(o: Kit.Obra, x0: number, x1: number, y0: number, y1: number)
	o:enfeite("Fundo", x0, x1, y0, y1, -0.3, 0, World.abeto, LENHO)
	local n = math.floor((x1 - x0) / 1.3)
	for i = 0, n - 1 do
		local x = x0 + (i + 0.5) * (x1 - x0) / n
		o:enfeite("Ripa", x - 0.35, x + 0.35, y0, y1, -0.7, -0.3, MADEIRA, LENHO)
	end
end

local function casca(o: Kit.Obra)
	local teto = COB - LAJE
	o:laje("Base", -X - 0.5, X + 0.5, ZF - 0.5, ZT + 0.5, -1, PISO, World.cinzaClaro)
	-- frente de vidro, com a porta no meio
	local a, b, meio = vao(-31, -7, PISO + 0.6, 10.6), vao(7, 31, PISO + 0.6, 10.6), vao(-4.4, 4.4, PISO, 9)
	o:parede("x", ZF, -X - 0.5, X + 0.5, PISO, teto, 1, CLARO, { a, b, meio }, PAREDE)
	vidraca(o, "x", ZF, a, 4.8)
	vidraca(o, "x", ZF, b, 4.8)
	M.portaDeVidro(o, "x", ZF, meio)
	-- lados: janelas altas no salão; embaixo ficam as geladeiras e a escada
	local alta = vao(-23.6, 13, 13, 5.4)
	for _, s in { -1, 1 } do
		local v = { alta, vao(18, 27.6, A2 + 2, 5) }
		if s == -1 then
			o:parede("z", -X, ZF + 0.5, ZT - 0.5, PISO, teto, 1, CLARO, v, PAREDE)
		else
			o:parede("z", X, ZF + 0.5, ZT - 0.5, PISO, teto, 1, PAREDE, v, CLARO)
		end
		for _, j in v do
			vidraca(o, "z", s * X, j, 4.8)
		end
	end
	-- fundos: doca, porta de serviço e janelas do mezanino
	local doca, servico = vao(20, 30, PISO, 9), vao(15.2, 18.8, PISO)
	local fundos = {
		vao(-31, -6, A2 + 1.4, 6),
		vao(6.4, 13.4, A2 + 2, 5),
		vao(25.4, 32, A2 + 2, 5),
	}
	local todos = table.clone(fundos)
	table.insert(todos, doca)
	table.insert(todos, servico)
	o:parede("x", ZT, -X - 0.5, X + 0.5, PISO, teto, 1, PAREDE, todos, CLARO)
	for _, j in fundos do
		vidraca(o, "x", ZT, j, 4.8)
	end
	porta(o:comPortas({ Acesso = "funcionarios" }), "x", ZT, servico, true)
	o:enfeite("Enrolar", 19.6, 30.4, PISO + 8.2, PISO + 10, ZT + 0.5, ZT + 1.6, World.pedra)
	for _, x in { 19.7, 30.3 } do
		o:enfeite("Trilho", x - 0.2, x + 0.2, PISO, PISO + 8.4, ZT + 0.5, ZT + 0.9, ESCURO)
	end
	em(o, 25, 12.6, ZT + 0.5, 180):letreiro("DOCA", 0, 0, 0, 6, 1.6, VERDE, World.quartzo)

	-- marquise de madeira e o letreiro na testeira
	o:caixa("Marquise", -X - 0.5, X + 0.5, 11.6, 12.4, ZF - 5.4, ZF - 0.5, ESCURO)
	o:enfeite("ForroDaMarquise", -X, X, 11.5, 11.6, ZF - 5.2, ZF - 0.6, MADEIRA, TABUA)
	for _, x in { -32, -11, 11, 32 } do
		o:coluna("Pilar", x, ZF - 4.6, -0.5, 11.6, 0.7, ESCURO)
	end
	ripado(em(o, 0, 0, ZF - 0.5), -X - 0.5, X + 0.5, 12.4, 22.4)
	o:letreiro("MERCADO VOXEL", 3.6, 17.4, ZF - 1.2, 42, 5.2, VERDE, World.quartzo)
	-- carrinho de compras, símbolo do mercado, ao lado do nome
	local e = em(o, -24.4, 14.4, ZF - 1.3)
	e:enfeite("Emblema", -3.2, 3.2, 0, 6, 0, 0.2, VERDE)
	for _, t in { { -2.4, -1.6, 4.6, 5 }, { -1.8, -1.4, 1.8, 5 }, { -1.4, 2, 1.8, 2.2 } } do
		e:enfeite("Emblema", t[1], t[2], t[3], t[4], -0.2, 0, World.quartzo)
	end
	e:enfeite("Emblema", -1.2, 2.4, 2.6, 4.4, -0.2, 0, World.amarelo)
	for _, x in { -0.8, 1.4 } do
		e:disco("Emblema", x, 1.1, -0.1, 0.9, 0.2, World.quartzo)
	end

	-- lateral da Rua do Sul: jardim vertical e as cores das seções
	M.jardimVertical(em(o, -X - 0.5, 0, 22, 90), 14, 1, 10)
	local mural = { World.vermelho, World.laranja, World.amarelo, World.lima, VERDE }
	for i, cor in mural do
		local z = ZF + 2 + (i - 1) * 8
		o:enfeite("Mural", -X - 0.7, -X - 0.5, 1.4, 10.6, z, z + 7.4, cor)
		local c = em(o, -X - 0.7, 6, z + 3.7, 90)
		if i == 1 then
			c:disco("Maca", 0, 0, -0.05, 4.6, 0.2, World.quartzo)
			c:enfeite("Cabo", -0.2, 0.2, 2.2, 3.4, -0.2, 0, World.quartzo)
			c:enfeite("Folha", 0.2, 1.4, 2.6, 3.2, -0.2, 0, World.quartzo)
		elseif i == 2 then
			for k = 0, 2 do
				c:enfeite(
					"Cenoura",
					-1.4 + k * 0.4,
					1.4 - k * 0.4,
					0.4 - k * 1.2,
					1.6 - k * 1.2,
					-0.2,
					0,
					World.quartzo
				)
			end
			for k = -1, 1 do
				c:enfeite("Rama", k * 0.8 - 0.2, k * 0.8 + 0.2, 1.6, 3.4, -0.2, 0, World.quartzo)
			end
		elseif i == 3 then
			c:enfeite("Pao", -2.4, 2.4, -1.2, 0.8, -0.2, 0, World.quartzo)
			c:enfeite("Pao", -1.8, 1.8, 0.8, 1.5, -0.2, 0, World.quartzo)
			for k = -1, 1 do
				c:enfeite("Corte", k * 1.3 - 0.15, k * 1.3 + 0.15, -0.4, 0.9, -0.24, -0.2, cor)
			end
		elseif i == 4 then
			c:enfeite("Garrafa", -1.1, 1.1, -2.6, 1, -0.2, 0, World.quartzo)
			c:enfeite("Garrafa", -0.5, 0.5, 1, 2.6, -0.2, 0, World.quartzo)
			c:enfeite("Rotulo", -1.1, 1.1, -1.4, -0.2, -0.24, -0.2, cor)
		else
			c:enfeite("Peixe", -1.8, 1.2, -1, 1, -0.2, 0, World.quartzo)
			c:enfeite("Peixe", 1.2, 1.8, -0.4, 0.4, -0.2, 0, World.quartzo)
			c:enfeite("Peixe", 1.8, 2.6, -1.4, 1.4, -0.2, 0, World.quartzo)
			c:enfeite("Olho", -1.3, -0.9, 0.2, 0.6, -0.24, -0.2, cor)
		end
	end
	local g = o:grupo("LuzDaEntrada")
	for _, x in { -24, -8, 8, 24 } do
		PatioPecas.luz(g:enfeite("Lampada", x - 1.6, x + 1.6, 11.3, 11.5, ZF - 3.4, ZF - 2.8, World.betula), 18, 0.3)
	end
	PatioPecas.noite(g)
end

-- Claraboias do salão: x0, x1, z0, z1.
local CLARABOIAS = { { -26, -20, -20, 10 }, { -6, 0, -20, 10 }, { 14, 20, -20, 10 } }

local function cobertura(o: Kit.Obra)
	o:laje("Telhado", -X - 0.5, X + 0.5, ZF - 0.5, ZT + 0.5, COB - LAJE, COB, World.cinzaClaro, CLARABOIAS)
	for _, c in CLARABOIAS do
		P.azulado(o, c[1], c[2], COB - 0.2, COB, c[3], c[4])
		for k = 0, 5 do
			local z = c[3] + k * (c[4] - c[3]) / 5
			o:enfeite("Caixilho", c[1], c[2], COB - 0.3, COB + 0.15, z - 0.15, z + 0.15, ESCURO)
		end
		for _, x in { c[1], c[2] } do
			o:caixa("Caixilho", x - 0.2, x + 0.2, COB, COB + 0.5, c[3], c[4], ESCURO)
		end
	end
	for _, r in
		{
			{ -X - 0.5, -X + 0.3, ZF - 0.5, ZT + 0.5 },
			{ X - 0.3, X + 0.5, ZF - 0.5, ZT + 0.5 },
			{ -X + 0.3, X - 0.3, ZT - 0.3, ZT + 0.5 },
			{ -X + 0.3, X - 0.3, ZF - 0.5, ZF + 0.3 },
		}
	do
		o:caixa("Platibanda", r[1], r[2], COB, COB + 1.4, r[3], r[4], CLARO)
	end
	for i = 0, 3 do
		local x = -26 + i * 9
		o:caixa("Ar", x, x + 6, COB, COB + 3.6, 17, 22, World.pedra)
		o:coluna("Helice", x + 3, 19.5, COB + 3.6, COB + 3.8, 4, World.preto, false)
	end
	-- painéis solares
	for i = 0, 2 do
		local p = o:em(CFrame.new(16 + i * 6, COB + 1.4, 21) * CFrame.Angles(math.rad(-18), 0, 0))
		p:enfeite("Painel", -2.7, 2.7, -0.1, 0.1, -4, 4, World.azul:Lerp(World.preto, 0.45))
		for k = 0, 2 do
			p:enfeite("Celula", -2.7, 2.7, 0.1, 0.14, -2.1 + k * 2 - 0.05, -2.1 + k * 2 + 0.05, World.cinzaClaro)
		end
	end
	-- tesouras de aço do salão
	for _, z in { -19.6, -10, -0.4, 9.4 } do
		o:enfeite("Tesoura", -X + 0.5, X - 0.5, 19.5, 20, z - 0.25, z + 0.25, ESCURO)
		o:enfeite("Tesoura", -X + 0.5, X - 0.5, 17.6, 17.9, z - 0.2, z + 0.2, ESCURO)
		for i = 0, 15 do
			local x = -33 + i * 4.125
			local alto = i % 2 == 0
			o:barra(
				"Tesoura",
				Vector3.new(x, if alto then 17.75 else 19.7, z),
				Vector3.new(x + 4.125, if alto then 19.7 else 17.75, z),
				0.2,
				0.2,
				ESCURO
			)
		end
	end
end

---------------------------------------------------------------------------------------------
-- Salão

local function entrada(o: Kit.Obra)
	local y = PISO
	P.piso(o, -33.5, 33.5, -25.5, ZB, y, World.quartzo, MARMORE)
	o:enfeite("Tapete", -4, 4, y + 0.06, y + 0.12, -25, -20.6, ESCURO, Enum.Material.Fabric)
	-- hall: carrinhos, cestas, caixas eletrônicos e bancos
	C.baiaDeCarrinhos(em(o, 11, y, -21.4, -90), 7)
	C.cestas(em(o, 17.8, y, -23.6))
	C.cestas(em(o, 20.4, y, -23.6))
	Moveis.caixaEletronico(em(o, -32, y, -20, -90))
	H.longarina(em(o, -13, y, -24, 180), 4, VERDE)
	Moveis.planta(em(o, -20.4, y, -23.6), 6.6)
	Moveis.planta(em(o, 31.6, y, -23.6), 6.6)
	for i, x in Mercado.CAIXAS do
		C.caixa(em(o, x, y, -12), i)
	end
	for i = 0, 2 do
		C.autoCaixa(em(o, -33.4, y, -14.6 + i * 3.4, -90))
	end
	o:ponto("autoatendimento", -30, y + 3, -11.2, 90)
	-- grade entre os caixas e a entrada dos corredores
	o:caixa("Grade", 11.2, 19, y, y + 3.2, -12.2, -12, ESCURO)
	o:enfeite("Grade", 11.2, 19, y + 2.6, y + 3.1, -12.3, -11.9, VERDE)
	for _, g in { 0, 180 } do
		em(o, 26, 11, -12, g):letreiro("ENTRADA DAS COMPRAS", 0, 0, 0, 12, 1.6, VERDE, World.quartzo)
	end
	for _, x in { 20.4, 31.6 } do
		o:enfeite("Cabo", x - 0.05, x + 0.05, 11.8, 17.6, -12.05, -11.95, ESCURO)
	end
end

local function salao(o: Kit.Obra)
	local y = PISO
	for i, p in Mercado.PRATELEIRAS do
		local ponto = o:ponto("prateleira", p[2], y + 3, p[3], p[4])
		ponto:SetAttribute("numero", i)
		ponto:SetAttribute("produto", p[1])
	end
	-- o que tem em cada corredor
	local meio = (ILHAS[1] + ILHAS[2]) / 2
	for i, c in { { ILHAS[1] - 6, "BISCOITOS" }, { meio, "PÃES E SAÚDE" }, { ILHAS[2] + 6, "MOCHILAS" } } do
		C.corredor(em(o, c[1] :: number, y + 10.4, -5.6), 0, 7, i, c[2] :: string)
	end
	o:letreiro("BEBIDAS GELADAS", -15, y + 8.7, ZB - 0.1, 14, 1.8, VERDE, World.quartzo)
	-- tábuas no chão marcam os corredores
	for _, x in ILHAS do
		P.piso(o, x - 6.4, x + 6.4, -6.4, 7.4, y + 0.02, World.carvalho, TABUA)
	end
	-- parede do oeste, de madeira
	ripado(em(o, -33.4, y, 3.4, -90), -8.6, 8.6, 0, 9.6)
	for _, z in { -3.8, 1.2, 6.2 } do
		Moveis.planta(em(o, -31.6, y, z), 6)
	end
	for _, x in { 7, 12.6 } do
		Moveis.planta(em(o, x, y, 13.4), 6)
	end

	-- luminárias compridas penduradas nas tesouras
	for _, z in { -19, -5, 9 } do
		for _, x in { -27, -11.5, 2.5, 22 } do
			o:luminaria(x, 17.5, z, 7, 0.7, 26, 0.2, true)
		end
	end
	-- escada do mezanino
	o:lance(ESCADA[1], ESCADA[2], -1, ZB, y, A2, y, World.quartzo, VERDE)
	local topo = Vector3.new(ESCADA[1] + 0.2, A2 + 3.4, ZB)
	o:barra("Corrimao", Vector3.new(ESCADA[1] + 0.2, y + 3.6, -1), topo, 0.25, 0.25, ESCURO)
	for i = 0, 4 do
		local t = i / 5
		local px, pz = ESCADA[1] + 0.2, -0.4 + t * 15.4
		local py = y + t * (A2 - y)
		o:enfeite("Balaustre", px - 0.08, px + 0.08, py, py + 3.6, pz - 0.08, pz + 0.08, ESCURO)
	end
	em(o, 31.1, y + 9.8, -2.4):letreiro("LANCHONETE", 0, 0, 0, 4.6, 1.1, ESCURO, World.quartzo)
end

---------------------------------------------------------------------------------------------
-- Fundo do térreo: o estoque, só para funcionários

local function fundo(o: Kit.Obra)
	local y, teto = PISO, A2 - LAJE
	local zp = ZB + 0.3
	local entra = vao(15.4, 19, y)
	o:parede("x", zp, -33.5, 33.5, y, teto, 0.6, PAREDE, { entra })
	porta(o:comPortas({ Acesso = "funcionarios" }), "x", zp, entra)
	C.placa(o, "Só funcionários", 17.2, y + 9, zp - 0.3, 0, 6)

	-- depósito: paletes em fila, com um corredor no meio
	P.piso(o, -33.5, 13.7, zp + 0.3, ZT - 0.5, y, World.cinza, Mat.sidewalk)
	for i = 0, 6 do
		C.palete(em(o, -30 + i * 6, y, 27), 1 + i % 3, i)
		if i % 2 == 0 then
			C.palete(em(o, -30 + i * 6, y, 18.2), 2, i + 1)
		end
	end
	J.carrinho(em(o, -21, y, 19, 90))
	for _, x in { -24, -8, 8 } do
		o:luminaria(x, teto, 22, 6, 1, 20, 0.22, true)
	end
	local v = vao(20.4, 24, y)
	o:parede("z", 14, zp + 0.3, ZT - 0.5, y, teto, 0.6, PAREDE, { v })
	porta(o:comPortas({ Acesso = "funcionarios" }), "z", 14, v)

	-- estoque: câmara fria, paletes e a doca
	P.piso(o, 14.3, 33.5, zp + 0.3, ZT - 0.5, y, World.cinza, Mat.sidewalk)
	local cam = vao(17.2, 20.6, y, 8)
	o:parede("z", 26, zp + 0.3, 22.4, y, teto, 0.6, World.branco, { cam })
	o:parede("x", 22.7, 25.7, 33.5, y, teto, 0.6, World.branco)
	o:portaNoVao("z", 26, cam, World.pedra, World.pedra, false)
	em(o, 25.7, y + 9.2, 18.9, 90):letreiro("CÂMARA FRIA", 0, 0, 0, 5, 1, World.azul, World.branco)
	J.prateleira(em(o, 32.2, y, 19, 90), 6)
	o:luminaria(30, teto, 19, 3, 0.8, 12, 0.3, true)
	C.palete(em(o, 23.2, y, 17.8), 2, 1)
	C.palete(em(o, 32, y - 0.02, 26.8), 3, 0)
	J.carrinho(em(o, 17.4, y, 21.4, 20))
	o:ponto("entrega_de_mercadoria", 25, y + 3, 26, 0)
	C.placa(o, "Estoque", 14.35, y + 9, 22.2, -90, 4)
	o:luminaria(20, teto, 24, 6, 1, 20, 0.22, true)
end

---------------------------------------------------------------------------------------------
-- Mezanino

local function mezanino(o: Kit.Obra)
	local y, teto = A2, COB - LAJE
	o:laje("Laje", -33.5, 33.5, ZB, ZT - 0.5, y - LAJE, y, World.branco)
	o:enfeite("Testeira", -33.5, ESCADA[1], y - LAJE, y + 0.1, ZB - 0.2, ZB, VERDE)
	o:guarda("x", ZB + 0.25, -33.5, ESCADA[1] - 0.2, y, ESCURO)
	-- lanchonete aberta para o salão
	P.piso(o, -33.5, -3, ZB, ZT - 0.5, y, World.carvalho, TABUA)
	local bar = em(o, -9.6, y, 25.4)
	bar:caixa("Balcao", -5.6, 5.6, 0, 3.4, -0.8, 0.8, MADEIRA, LENHO)
	bar:caixa("Tampo", -5.8, 5.8, 3.4, 3.75, -1.2, 1, World.quartzo, MARMORE)
	bar:enfeite("Cafeteira", 1.6, 4, 3.75, 5.8, -0.2, 0.9, World.vermelho)
	bar:ponto("lanchonete", 0, 3, -3.6, 180)
	-- cardápio aceso, pendurado sobre o balcão, sem tapar a janela
	for i, t in { "SUCOS  VITAMINAS", "LANCHES  SALGADOS" } do
		local x = -12.6 + (i - 1) * 6
		o:letreiro(t, x, y + 7.3, 24.6, 5.4, 1.4, ESCURO, World.amarelo)
		o:enfeite("Cabo", x - 0.05, x + 0.05, y + 8, teto, 24.35, 24.45, ESCURO)
	end
	for i = 0, 2 do
		C.mesinha(em(o, -29 + i * 8.4, y, 18.6))
		if i < 2 then
			C.mesinha(em(o, -29 + i * 8.4, y, 25.6))
		end
	end
	Moveis.planta(em(o, -32, y, 28), 6)
	for _, x in { -27, -17, -7 } do
		o:luminaria(x, teto, 21, 5, 0.8, 18, 0.18)
	end

	-- corredor e salas
	P.piso(o, -3, 33.5, ZB, 20, y, World.quartzo, MARMORE)
	o:parede("z", -2.7, 20, ZT - 0.5, y, teto, 0.6, PAREDE)
	local salas = {
		{ -2.4, 4.4, "Banheiro" },
		{ 5, 14.4, "Gerência" },
		{ 15, 23.6, "Segurança" },
		{ 24.2, 33.5, "Copa e vestiário" },
	}
	local vaos = {}
	for _, s in salas do
		local x = (s[1] :: number) + 0.8
		table.insert(vaos, vao(x, x + 3.6, y, 7.2))
	end
	o:parede("x", 20.3, -3, 33.5, y, teto, 0.6, PAREDE, vaos)
	for i, s in salas do
		local x0, x1 = s[1] :: number, s[2] :: number
		porta(o, "x", 20.3, vaos[i])
		C.placa(o, s[3] :: string, x0 + 2.6, y + 8.2, 20, 0, if i == 4 then 6 else 4.6)
		if i > 1 then
			o:parede("z", x0 - 0.3, 20.6, ZT - 0.5, y, teto, 0.6, PAREDE)
		end
		local mat = if i == 2 then TABUA else MARMORE
		P.piso(o, x0, x1, 20.6, ZT - 0.5, y, if i == 2 then World.abeto else World.cinzaClaro, mat)
		o:luminaria((x0 + x1) / 2, teto, 25.4, 3.6, 1, 14, 0.24, i ~= 2)
	end
	M.vaso(em(o, 2.8, y, 28))
	H.pia(em(o, -1.2, y, 27, -90))
	Moveis.escrivaninha(em(o, 10.2, y, 25.4), 5.6, World.abeto)
	Moveis.cadeira(em(o, 10.2, y, 27.8), World.preto)
	Moveis.arquivo(em(o, 13.2, y, 21.6, 180), 1)
	Moveis.planta(em(o, 6.2, y, 28.2), 5)
	o:ponto("gerencia", 10.2, y + 3, 22.4, 180)
	D.console(em(o, 20, y, 25.8, 180))
	for i = 0, 2 do
		Moveis.tv(em(o, 16.8 + i * 2.6, y, ZT - 0.55), 6, 2.4)
	end
	o:ponto("seguranca", 20, y + 3, 22.7, 180)
	H.vestiario(em(o, 32.4, y, 25, 90), 3, VERDE, World.quartzo)
	H.bancada(em(o, 27.2, y, 28), 5)
	o:ponto("copa", 28, y + 3, 24.6, 180)
	for _, x in { 6, 20 } do
		o:luminaria(x, teto, 17.6, 5, 0.7, 15, 0.18, true)
	end
end

function Mercado.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	casca(o:grupo("Casca"))
	cobertura(o:grupo("Cobertura"))
	entrada(o:grupo("Entrada"))
	salao(o:grupo("Salao"))
	fundo(o:grupo("Fundo"))
	mezanino(o:grupo("Mezanino"))
	Patio.construir(o:grupo("Patio"))
end

return Mercado
