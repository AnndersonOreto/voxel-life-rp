--!strict
-- O campus em volta da Faculdade (VOX-29): gramado da frente, pátio com fonte e mesas de
-- estudo, palco de formatura, quadra de esportes e estacionamento. Coordenadas do lote
-- "faculdade": x positivo = norte (Rua Norte da Praça), z negativo = oeste (Rua Leste da
-- Praça); o chão fica em y = 0. O Jornal ocupa a esquina: x < -64,5 com z < 55.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local D = require(script.Parent.DelegaciaMoveis)
local Estacionamento = require(script.Parent.Estacionamento)
local F = require(script.Parent.FaculdadeMoveis)
local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local Patio = {}

local em, lados = P.em, P.lados
local gramado, asfalto = PatioPecas.gramado, PatioPecas.asfalto
local linha, entrada = PatioPecas.linha, PatioPecas.entrada
local PEDRA, AZUL, METAL = F.PEDRA, F.AZUL, F.METAL

local SUL, OESTE, LESTE = -128.5, -54, 150.5
-- partes do campus fora do lote de 120 x 100 (perdem a grama do terreno)
Patio.ALEM = { { -66, 66, -56, 122 }, { -130, 56, 54, 134 }, { -130, 44, 134, 152 } }

-- Meio-fio da rua do norte: quase reto até z = 120 e depois em diagonal.
local function norte(z: number): number
	if z < 120 then
		return 64.5 - (z + 54) * 0.029
	end
	return 59.5 - (z - 120) * 0.8
end

local function piso(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number, alto: number?)
	o:caixa("Piso", x0, x1, -0.9, alto or 0.08, z0, z1, World.arenito:Lerp(World.cinzaClaro, 0.5), Mat.plaza)
end

local function poste(o: Kit.Obra, x: number, z: number)
	Moveis.poste(em(o, x, 0.08, z), 10)
end

local function chao(o: Kit.Obra)
	local cor = World.cinzaClaro
	o:laje("Chao", -64.5, 62, OESTE, 55, -1, -0.04, cor, { { -53.7, 53.7, -22.7, 46.7 } }, Mat.sidewalk)
	o:caixa("Chao", 62, 64.5, -1, -0.04, OESTE, 40, cor, Mat.sidewalk)
	o:caixa("Chao", SUL, 60.5, -1, -0.04, 55, 120, cor, Mat.sidewalk)
	local z = 120
	while z < LESTE do
		local z1 = math.min(z + 3, LESTE)
		o:caixa("Chao", SUL, norte(z) + 1.4, -1, -0.04, z, z1, cor, Mat.sidewalk)
		z = z1
	end
end

local function cercas(o: Kit.Obra)
	local x0, z0, z1 = -62.6, OESTE + 1.4, LESTE - 1.4
	local function n(z: number): number
		return norte(z) - 1.8
	end
	-- frente, com a entrada no meio
	F.cercaBaixa(o, x0, z0, -10, z0)
	F.cercaBaixa(o, 10, z0, n(z0), z0)
	-- norte: rua e diagonal, com um portão para o pátio
	F.cercaBaixa(o, n(z0), z0, n(52), 52)
	F.cercaBaixa(o, n(60), 60, n(120), 120)
	F.cercaBaixa(o, n(120), 120, n(z1), z1)
	-- leste e sul, com a entrada de carros
	F.cercaBaixa(o, SUL + 1.4, z1, n(z1), z1)
	F.cercaBaixa(o, SUL + 1.4, 57, SUL + 1.4, 70)
	F.cercaBaixa(o, SUL + 1.4, 87, SUL + 1.4, z1)
	-- divisa com o Jornal
	F.cercaBaixa(o, x0, z0, x0, 57)
	F.cercaBaixa(o, SUL + 1.4, 57, x0, 57)
	for _, p in
		{
			{ x0, z0 },
			{ -10, z0 },
			{ 10, z0 },
			{ n(z0), z0 },
			{ n(52), 52 },
			{ n(60), 60 },
			{ n(120), 120 },
			{ n(z1), z1 },
			{ SUL + 1.4, z1 },
			{ SUL + 1.4, 57 },
			{ SUL + 1.4, 70 },
			{ SUL + 1.4, 87 },
			{ x0, 57 },
		}
	do
		F.pilar(o, p[1], p[2], if p[1] == -10 or p[1] == 10 then 6 else 4)
	end
	local g = o:grupo("LuzDosPilares")
	for _, x in { -10, 10 } do
		PatioPecas.luz(g:enfeite("Lampada", x - 0.7, x + 0.7, 6.5, 8, z0 - 0.7, z0 + 0.7, World.betula), 16, 0.5)
	end
	PatioPecas.noite(g)
end

local function frente(o: Kit.Obra)
	piso(o, -8, 8, OESTE, -34)
	piso(o, -61, 61, -34, -23.4)
	for _, s in { -1, 1 } do
		local a, b = lados(s, 8.4, 61)
		gramado(o, a, b, -51.4, -34.4)
		-- canteiro de flores na beira do caminho e árvores altas nas pontas
		Moveis.canteiro(em(o, s * 10.6, 0.3, -43, 90), 13, 2.6, { World.azul, World.amarelo, World.branco })
		for _, x in { 38, 55 } do
			Moveis.arvore(em(o, s * x, 0.3, -43.6, x * 5), 17, 9.4)
		end
		poste(o, s * 6.8, -47)
		poste(o, s * 18.6, -28)
		poste(o, s * 48, -30)
		Moveis.bancoDePraca(em(o, s * 24, 0.08, -32.4, 180))
		Moveis.bancoDePraca(em(o, s * 38, 0.08, -32.4, 180))
		-- arbustos encostados no prédio
		for i = 0, 4 do
			local x = s * (22.5 + i * 7.2)
			o:enfeite(
				"Arbusto",
				x - 2.6,
				x + 2.6,
				0,
				2 + i % 2 * 0.5,
				-25.6,
				-23.4,
				M.VERDES[i % 3 + 1],
				Enum.Material.Grass
			)
		end
	end
	-- placa de um lado, bandeiras do outro
	local m = em(o, -24.5, 0.3, -46.6)
	m:caixa("Muro", -9.6, 9.6, 0, 5, -0.7, 0.7, F.TIJOLO)
	m:caixa("Base", -10.2, 10.2, 0, 0.7, -1.2, 1.2, PEDRA)
	m:enfeite("Friso", -10, 10, 5, 5.5, -1, 1, PEDRA)
	m:letreiro("FACULDADE VOXEL LIFE", 0, 3.4, -0.65, 17, 1.7, AZUL, World.quartzo)
	m:letreiro(
		"Medicina  •  Direito  •  Pedagogia  •  Ciência Política",
		0,
		1.6,
		-0.65,
		17,
		1,
		AZUL,
		World.quartzo
	)
	for i, b in { { World.verde, World.amarelo }, { AZUL, World.latao }, { World.branco, World.vermelho } } do
		D.mastro(em(o, 12 + i * 5.4, 0.3, -46.6), if i == 1 then 24 else 20, b[1], b[2])
	end
	-- bicicletário
	local b = em(o, -56, 0.08, -28.4)
	for i = 0, 4 do
		local x = -4 + i * 2
		b:enfeite("Arco", x - 0.08, x + 0.08, 0, 2.6, -1.2, -1, METAL)
		b:enfeite("Arco", x - 0.08, x + 0.08, 0, 2.6, 1, 1.2, METAL)
		b:enfeite("Arco", x - 0.08, x + 0.08, 2.5, 2.7, -1.2, 1.2, METAL)
	end
	for i, cor in { World.vermelho, World.azul, World.lima } do
		local q = b:em(CFrame.new(-5 + i * 2, 0, 0))
		for _, z in { -1.7, 1.7 } do
			Pecas.cilindro(q.pai, "Pneu", 2, 0.16, q.cf * CFrame.new(0, 1, z), World.preto, Mat.built, false)
		end
		q:barra("Quadro", Vector3.new(0, 1, 1.7), Vector3.new(0, 2.2, -1.2), 0.18, 0.18, cor)
		q:barra("Quadro", Vector3.new(0, 1, 1.7), Vector3.new(0, 2.5, 0.8), 0.18, 0.18, cor)
		q:barra("Quadro", Vector3.new(0, 2.2, -1.2), Vector3.new(0, 2.3, 0.8), 0.18, 0.18, cor)
		q:enfeite("Selim", -0.25, 0.25, 2.5, 2.7, 0.4, 1.3, World.preto)
		q:enfeite("Guidao", -0.8, 0.8, 2.6, 2.75, -1.5, -1.3, World.preto)
	end
end

-- Saídas dos lados do prédio: patamar e escadinha para os fundos.
local function saidas(o: Kit.Obra)
	for _, s in { -1, 1 } do
		local a, b = lados(s, 53.8, 58)
		o:caixa("Patamar", a, b, -1, 2, 8.4, 15.6, PEDRA)
		o:lance(a, b, 19, 15.6, 0, 2, -1, PEDRA, nil)
		o:guarda("z", s * 57.8, 8.6, 19, 2, METAL)
		o:guarda("x", 8.6, a, b, 2, METAL)
		local w0, w1 = lados(s, 54, 61.4)
		piso(o, w0, w1, -23.4, 8.4)
		piso(o, w0, w1, 15.6, 58)
		poste(o, s * 59.6, -10)
		poste(o, s * 59.6, 34)
	end
	-- cantina: varanda com mesas, escada até o pátio
	o:caixa("Varanda", 18, 50, -1, 2, 46.8, 57, PEDRA, Mat.plaza)
	o:lance(29, 39.2, 60.4, 57, 0, 2, -1, PEDRA, nil)
	o:guarda("x", 56.8, 18, 29, 2, METAL)
	o:guarda("x", 56.8, 39.2, 50, 2, METAL)
	o:guarda("z", 18.2, 47.4, 56.6, 2, METAL)
	o:guarda("z", 49.8, 47.4, 56.6, 2, METAL)
	for _, x in { 23.4, 44.8 } do
		H.mesaRedonda(em(o, x, 2, 52, x * 3), AZUL)
		M.guardaSol(em(o, x, 2, 52), AZUL, World.branco)
	end
	em(o, 34.1, 13.2, 46.9, 180):letreiro("CANTINA", 0, 0, 0, 9, 1.6, AZUL, World.quartzo)
end

local function patio(o: Kit.Obra)
	piso(o, -61, 18, 47, 66)
	piso(o, 18, 60.4, 57, 66)
	-- fonte no cruzamento dos caminhos; gramados com mesas de estudo na sombra
	piso(o, -16, 16, 66, 104)
	Moveis.fonte(em(o, 0, 0.08, 84), 13)
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		local x, z = math.sin(a) * 12.4, math.cos(a) * 12.4
		Moveis.bancoDePraca(em(o, x, 0.08, 84 + z, math.deg(a)))
	end
	for _, s in { -1, 1 } do
		poste(o, s * 14, 68)
		poste(o, s * 14, 100.6)
	end
	gramado(o, -61, -16.4, 66.4, 103.6)
	for _, p in { { -52, 74 }, { -26, 72 }, { -39, 85 }, { -54, 96 }, { -24, 97 } } do
		Moveis.arvore(em(o, p[1], 0.3, p[2], p[1] * 7), 16 + p[2] % 3, 9.6)
	end
	for _, p in { { -39, 73 }, { -52, 85 }, { -26, 85 }, { -39, 97 } } do
		H.mesaRedonda(em(o, p[1], 0.4, p[2], p[1] * 5), World.verde)
	end
	o:ponto("estudo", -33, 3.4, 90, 0)
	-- atrás do prédio, embaixo das janelas
	for i = 0, 7 do
		local x = -50 + i * 8
		o:enfeite("Arbusto", x - 2.8, x + 2.8, 0, 2 + i % 2 * 0.5, 47, 49, M.VERDES[i % 3 + 1], Enum.Material.Grass)
	end
	for _, x in { -46, -30, -14 } do
		Moveis.bancoDePraca(em(o, x, 0.08, 52.4, 180))
	end
end

-- Formatura: palco com cobertura e cadeiras no gramado.
local function formatura(o: Kit.Obra)
	gramado(o, 16.4, 60, 66.4, 105)
	local p = em(o, 38, 0.3, 99.6)
	p:caixa("Palco", -14, 14, 0, 2.6, -5, 5, F.MADEIRA, Enum.Material.WoodPlanks)
	p:enfeite("Friso", -14.2, 14.2, 2.2, 2.6, -5.2, -5, PEDRA)
	for _, s in { -1, 1 } do
		p:lance(s * 10.5 - 2, s * 10.5 + 2, -8.4, -5, 0.1, 2.6, 0, PEDRA, nil)
		p:caixa("Coluna", s * 13.2 - 0.5, s * 13.2 + 0.5, 2.6, 14, 3.6, 4.6, PEDRA)
		p:caixa("Coluna", s * 13.2 - 0.5, s * 13.2 + 0.5, 2.6, 14, -4.6, -3.6, PEDRA)
	end
	p:caixa("Fundo", -12.7, 12.7, 2.6, 14, 4, 4.4, AZUL)
	p:caixa("Cobertura", -15, 15, 14, 15, -6, 5.4, PEDRA)
	p:letreiro("FORMATURA", 0, 10.6, 4, 15, 2.6, AZUL, World.latao)
	F.pulpito(em(p, 0, 2.6, -2.4))
	p:ponto("formatura", 0, 5.6, 0.6, 180)
	local mesa = em(p, 7.4, 2.6, 0.6)
	mesa:caixa("Mesa", -2.6, 2.6, 0, 2.8, -1, 1, World.azul, Enum.Material.Fabric)
	for i = 0, 2 do
		mesa:enfeite("Canudo", -1.6 + i * 1.2, -0.9 + i * 1.2, 2.8, 3.1, -0.8, 0.8, World.betula)
	end
	local g = p:grupo("LuzDoPalco")
	for _, x in { -8, 0, 8 } do
		PatioPecas.luz(g:enfeite("Lampada", x - 1.4, x + 1.4, 13.8, 14, -1, 0, World.betula), 20, 0.4)
	end
	PatioPecas.noite(g)
	-- cadeiras: dois blocos com o corredor no meio
	for k = 0, 3 do
		for _, s in { -1, 1 } do
			for i = 0, 3 do
				local c = em(o, 38 + s * (3.4 + i * 3), 0.4, 85.4 - k * 4.6, 180)
				c:caixa("Cadeira", -0.95, 0.95, 1.4, 1.7, -0.9, 0.9, World.branco)
				c:caixa("Cadeira", -0.95, 0.95, 1.7, 3.8, -0.9, -0.7, World.branco)
				c:enfeite("Pe", -0.8, 0.8, 0, 1.4, -0.7, -0.5, METAL)
			end
		end
	end
	for _, q in { { 55.6, 72 }, { 55.6, 88 } } do
		Moveis.arvore(em(o, q[1], 0.3, q[2], q[2] * 3), 15, 7)
	end
end

local QUADRA = { -56, 12, 108, 146 }

local function quadra(o: Kit.Obra)
	local x0, x1, z0, z1 = QUADRA[1], QUADRA[2], QUADRA[3], QUADRA[4]
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	piso(o, -61, 60, 104, 108)
	o:caixa("Quadra", x0, x1, -0.9, 0.1, z0, z1, World.verde:Lerp(World.folha, 0.5))
	local C, L = 30, 16
	o:enfeite("PisoDaQuadra", cx - C, cx + C, 0.1, 0.13, cz - L, cz + L, World.terracota)
	local function risco(a: number, b: number, c: number, d: number)
		o:enfeite("Linha", cx + a, cx + b, 0.17, 0.2, cz + c, cz + d, World.branco)
	end
	risco(-0.15, 0.15, -L, L)
	for _, s in { -1, 1 } do
		local a, b = lados(s, C - 0.3, C)
		risco(a, b, -L, L)
		a, b = lados(s, L - 0.3, L)
		risco(-C, C, a, b)
		-- garrafão azul com linha de lance livre
		a, b = lados(s, C - 11, C - 0.3)
		o:enfeite("Garrafao", cx + a, cx + b, 0.13, 0.17, cz - 4.6, cz + 4.6, World.azul)
		a, b = lados(s, C - 11.3, C - 11)
		risco(a, b, -4.6, 4.6)
		for _, z in { -4.6, 4.4 } do
			a, b = lados(s, C - 11, C)
			risco(a, b, z, z + 0.2)
		end
		-- cesta no poste, atrás da linha, e a trave de futsal
		local g = em(o, cx + s * (C + 0.6), 0.1, cz, s * 90)
		g:caixa("PosteDaCesta", -0.35, 0.35, 0, 9, 0.6, 1.3, AZUL)
		D.cesta(g)
		for _, z in { -4.6, 4.6 } do
			g:caixa("Trave", z - 0.2, z + 0.2, 0, 6, 0, 0.4, World.branco)
		end
		g:caixa("Trave", -4.8, 4.8, 6, 6.4, 0, 0.4, World.branco)
		o:ponto("quadra", cx + s * 16, 3.1, cz + 8, -90 * s)
	end
	-- círculo do meio: segmentos
	for i = 0, 15 do
		local a, b = i * math.pi / 8, (i + 1) * math.pi / 8
		o:barra(
			"Linha",
			Vector3.new(cx + math.cos(a) * 5, 0.18, cz + math.sin(a) * 5),
			Vector3.new(cx + math.cos(b) * 5, 0.18, cz + math.sin(b) * 5),
			0.3,
			0.04,
			World.branco
		)
	end
	-- alambrado, com portão no lado do pátio
	local porta = { cx - 3, cx + 3 }
	local function tela(xa: number, xb: number, za: number, zb: number)
		local t = o:caixa("Tela", xa - 0.05, xb + 0.05, 0.1, 10, za - 0.05, zb + 0.05, World.preto)
		t.Transparency = 0.75
		for _, y in { 0.2, 5, 9.8 } do
			o:enfeite("Trilho", xa - 0.12, xb + 0.12, y, y + 0.25, za - 0.12, zb + 0.12, AZUL)
		end
	end
	tela(x0, porta[1], z0, z0)
	tela(porta[2], x1, z0, z0)
	tela(x0, x1, z1, z1)
	tela(x0, x0, z0, z1)
	tela(x1, x1, z0, z1)
	for _, z in { z0, z1 } do
		for _, x in { x0, x0 + 15.5, porta[1], porta[2], x1 - 15.5, x1 } do
			o:caixa("Mourao", x - 0.2, x + 0.2, 0, 10.2, z - 0.2, z + 0.2, AZUL)
		end
	end
	-- arquibancada do lado de dentro, ao longo da tela do leste
	for i = 0, 1 do
		o:caixa(
			"Arquibancada",
			cx - 22,
			cx + 22,
			0.1,
			1.4 + i * 1.3,
			z1 - 2.4 + i * 1.1,
			z1 - 1.3 + i * 1.1,
			World.cinzaClaro
		)
	end
	local g = o:grupo("Refletores")
	for _, x in { cx - 20, cx + 20 } do
		for _, z in { z0 + 0.8, z1 - 0.4 } do
			g:caixa("PosteDaQuadra", x - 0.25, x + 0.25, 0, 17, z - 0.25, z + 0.25, World.preto)
			local s = if z < cz then 1 else -1
			local a, b = lados(s, math.abs(z), math.abs(z) + 0.6)
			if s == -1 then
				a, b = z - 0.6, z
			end
			PatioPecas.luz(g:enfeite("Lampada", x - 1.4, x + 1.4, 16, 17, a, b, World.betula), 32, 0.7)
		end
	end
	PatioPecas.noite(g)
end

-- Gramado da ponta, que acompanha a rua em diagonal.
local function bosque(o: Kit.Obra)
	local z = 108.4
	while z < 146 do
		local z1 = math.min(z + 6, 147)
		o:caixa("Meio-fio", 16, norte(z1) - 3.4, -0.6, 0.3, z, z1, World.cinzaClaro)
		o:enfeite("Gramado", 16.4, norte(z1) - 3.6, 0, 0.42, z, z1, World.lima, Enum.Material.Grass)
		z = z1
	end
	for _, p in { { 24, 116 }, { 39, 114 }, { 50, 120 }, { 30, 129 }, { 42, 128 }, { 24, 141 }, { 34, 138 } } do
		Moveis.arvore(em(o, p[1], 0.3, p[2], p[1] * 11), 15 + p[2] % 4, 8.6)
	end
	for _, p in { { 32, 121.6 }, { 22, 129 } } do
		Moveis.bancoDePraca(em(o, p[1], 0.4, p[2], p[1] * 4))
	end
	poste(o, 14, 114)
	poste(o, 14, 140)
end

local function vagas(o: Kit.Obra)
	local x0, x1, z0, z1 = -125.4, -66, 58.6, 147.4
	asfalto(o, x0, x1, z0, z1)
	entrada(em(o, x0, 0, 78.5, 90), 7.4, 13.2)
	local function fileira(x: number, graus: number, de: number, ate: number)
		for i = 0, ate - de do
			local z = 61 + (de + i) * 10
			local a, b = x - 9, x + 9
			linha(o, a, b, z - 0.2, z + 0.2)
			if i < ate - de then
				Estacionamento.vaga(em(o, x, 0, z + 5, graus), 0, 0, 1)
			end
		end
	end
	fileira(-115.8, -90, 0, 1)
	fileira(-115.8, -90, 3, 8)
	fileira(-75.4, 90, 0, 4)
	fileira(-75.4, 90, 5, 8)
	for _, z in { 64, 90, 138 } do
		linha(o, -95.9, -95.5, z - 4, z + 4)
	end
	-- faixa de pedestres até o pátio
	for i = 0, 5 do
		linha(o, -105 + i * 3.4, -103.2 + i * 3.4, 101.6, 110.4)
	end
	o:caixa("Calcadinha", -84.4, -61, -0.6, 0.12, 102.4, 109.6, World.quartzo, Mat.sidewalk)
	-- faixa verde entre as vagas e o campus
	for _, r in { { 60, 102 }, { 110, 147 } } do
		gramado(o, -66, -61.4, r[1], r[2])
		local n = math.floor((r[2] - r[1]) / 12)
		for i = 1, n do
			Moveis.arvore(em(o, -63.7, 0.3, r[1] + (i - 0.5) * (r[2] - r[1]) / n, i * 31), 13, 6)
		end
	end
	for _, z in { 72, 100, 134 } do
		poste(o, -86.4 + 20, z)
	end
	for _, z in { 60, 118, 146.6 } do
		Moveis.poste(em(o, -125, 0, z), 11)
	end
	local p = em(o, -126, 0, 90.4, 90)
	p:caixa("Totem", -2, 2, 0, 8, -0.3, 0.3, World.azul)
	p:letreiro("P", 0, 5.8, -0.3, 3.4, 3.4, World.azul, World.branco)
	p:letreiro("Faculdade", 0, 2.8, -0.3, 3.6, 1.4, World.azul, World.branco)
end

function Patio.construir(lote: Kit.Obra)
	local o = lote:grupo("Campus")
	chao(o)
	cercas(o:grupo("Cercas"))
	frente(o:grupo("Frente"))
	saidas(o:grupo("Saidas"))
	patio(o:grupo("Patio"))
	formatura(o:grupo("Formatura"))
	quadra(o:grupo("Quadra"))
	bosque(o:grupo("Bosque"))
	vagas(o:grupo("Estacionamento"))
end

return Patio
