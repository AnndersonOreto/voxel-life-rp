--!strict
-- Prédios da Estação Centro (VOX-29). Do lado da rua: saguão com bilheteria e informações,
-- torre do relógio, sala de espera, guarda-volumes, encomendas, chefia, sanitários e sala dos
-- maquinistas. Do outro lado dos trilhos: café e memorial da ferrovia.
-- Mesmas coordenadas de EstacaoCentro: trilhos em z = 0, rua em +z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local E = require(script.Parent.EstacaoPecas)
local HospitalMoveis = require(script.Parent.HospitalMoveis)
local HotelMoveis = require(script.Parent.HotelMoveis)
local Kit = require(script.Parent.Kit)
local MercadoMoveis = require(script.Parent.MercadoMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local MARMORE = Enum.Material.Marble
local TABUA = Enum.Material.WoodPlanks
local em = P.em

local Predio = {}

local F = E.PLATAFORMA
local MEIA = 142
local GARE, RUA, FRENTE = 22, 44, 46 -- meio das paredes: da gare, da rua (alas) e do saguão
local ALTO = 17 -- topo das paredes das alas
local FORRO = 15.6
local SAGUAO, TETO = 34, 28.4
local TIJ, PED, INT = E.TIJOLO, E.PEDRA, E.INTERNA

local function placa(o: Kit.Obra, texto: string, x: number, y: number, z: number, graus: number, largura: number)
	em(o, x, y, z, graus):letreiro(texto, 0, 0, 0, largura, 1.5, E.PLACA, World.quartzo)
end

-- Parede com portais e janelas em arco. portais: { centro, raio, altura do arco, porta };
-- janelas: { centro, raio, y0, y }.
local function paredeEmArco(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	a0: number,
	a1: number,
	y0: number,
	y1: number,
	cor: Color3,
	outra: Color3,
	portais: { { number } },
	janelas: { { number } }?,
	inverte: boolean?
)
	local vaos: { Kit.Vao } = {}
	for _, v in portais do
		table.insert(vaos, E.vaoEmArco(v[1], v[2], F, v[3]))
	end
	for _, v in janelas or {} do
		table.insert(vaos, E.vaoEmArco(v[1], v[2], v[3], v[4]))
	end
	o:parede(eixo, pos, a0, a1, y0, y1, 1, cor, vaos, outra)
	for _, v in portais do
		E.portal(o, eixo, pos, v[1], v[2], v[3], PED, v[4], inverte)
	end
	for _, v in janelas or {} do
		E.janela(o, eixo, pos, v[1], v[2], v[3], v[4], PED)
	end
end

local function porta(o: Kit.Obra, eixo: string, pos: number, a: number, inverte: boolean?)
	o:portaNoVao(eixo, pos, { a, a + 4, F, F + 8.2 }, E.MADEIRA, E.PEDRA2, false, inverte)
end

local function forro(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number)
	o:caixa("Forro", x0, x1, FORRO, FORRO + 0.4, z0, z1, World.quartzo)
end

local function luzes(o: Kit.Obra, pontos: { { number } }, y: number, alcance: number, brilho: number)
	for _, p in pontos do
		o:luminaria(p[1], y, p[2], 3, 3, alcance, brilho)
	end
end

---------------------------------------------------------------------------------------------
-- Casca do lado da rua

local function casca(o: Kit.Obra)
	local g = o:grupo("Casca")
	g:caixa("Base", -MEIA, MEIA, -2.6, F, 21.5, RUA + 0.5, E.PEDRA2)
	g:caixa("Base", -SAGUAO - 0.5, SAGUAO + 0.5, -2.6, F, RUA + 0.5, FRENTE + 0.5, E.PEDRA2)

	-- parede da gare
	paredeEmArco(g, "x", GARE, -MEIA, MEIA, F, 20.4, TIJ, INT, {
		{ -125, 4.5, 9, 0 },
		{ -95, 4, 11.2, 3 },
		{ -58, 4, 11.2, 3 },
		{ -16, 5, 12.2, 0 },
		{ 0, 5, 12.2, 0 },
		{ 16, 5, 12.2, 0 },
		{ 86, 4, 11.2, 3 },
		{ 125, 4, 11.2, 3 },
	}, { { -74, 3, 4.8, 10.4 }, { -42, 3, 4.8, 10.4 }, { 74, 3, 4.8, 10.4 }, { 100, 3, 4.8, 10.4 } })
	g:enfeite("Friso", -MEIA, MEIA, 17.6, 18.6, GARE - 0.9, GARE - 0.5, PED)
	g:enfeite("Rodape", -MEIA, -129.6, F, F + 1.4, GARE - 0.7, GARE - 0.5, E.PEDRA2)

	-- parede da rua, nas duas alas
	local janelas = {}
	for _, x in { -132, -118, -101, -89, -75, -58, -42 } do
		table.insert(janelas, { x, 3, 4.8, 10.4 })
	end
	paredeEmArco(g, "x", RUA, -MEIA, -SAGUAO, F, ALTO, INT, TIJ, {}, janelas)
	janelas = {}
	for _, x in { 55, 65, 81, 99, 116, 133 } do
		table.insert(janelas, { x, 3, 4.8, 10.4 })
	end
	paredeEmArco(g, "x", RUA, SAGUAO, MEIA, F, ALTO, INT, TIJ, {}, janelas)
	for _, s in { -1, 1 } do
		paredeEmArco(
			g,
			"z",
			s * (MEIA - 0.5),
			GARE + 0.5,
			RUA - 0.5,
			F,
			ALTO,
			if s < 0 then TIJ else INT,
			if s < 0 then INT else TIJ,
			{},
			{ { 33, 3, 4.8, 10.4 } }
		)
	end
	-- pedra: rodapé, pilastras e cornija
	for _, r in { { -MEIA, -SAGUAO - 0.5 }, { 48.6, MEIA } } do
		g:enfeite("Rodape", r[1], r[2], -1.4, 3.4, RUA + 0.5, RUA + 1, E.PEDRA2)
		g:enfeite("Cornija", r[1] - 0.4, r[2], ALTO - 1.6, ALTO, RUA + 0.5, RUA + 1.2, PED)
		g:enfeite("Cornija", r[1] - 0.4, r[2], ALTO, ALTO + 0.7, RUA - 0.5, RUA + 1.6, PED)
	end
	for _, x in { -141, -125, -109.5, -95, -82, -66.5, -50, 50, 73, 90, 107.5, 124.5, 141 } do
		g:enfeite("Pilastra", x - 0.9, x + 0.9, 3.4, ALTO - 1.6, RUA + 0.5, RUA + 1, PED)
	end
	E.telhado(g, -MEIA - 1.2, -SAGUAO - 0.6, GARE + 0.6, RUA + 1.6, ALTO + 0.9, 7.6)
	E.telhado(g, SAGUAO + 0.6, MEIA + 1.2, GARE + 0.6, RUA + 1.6, ALTO + 0.9, 7.6)
end

---------------------------------------------------------------------------------------------
-- Saguão

local function saguao(o: Kit.Obra)
	local g = o:grupo("Saguao")
	paredeEmArco(g, "x", FRENTE, -SAGUAO - 0.5, SAGUAO + 0.5, F, TETO, INT, TIJ, {
		{ -16, 6, 13, 4 },
		{ 0, 6, 13, 4 },
		{ 16, 6, 13, 4 },
	}, nil, true)
	paredeEmArco(g, "z", -SAGUAO, GARE + 0.5, FRENTE - 0.5, F, TETO, TIJ, INT, { { 27, 3.5, 9.5, 0 } })
	paredeEmArco(
		g,
		"z",
		SAGUAO,
		GARE + 0.5,
		FRENTE - 0.5,
		F,
		TETO,
		INT,
		TIJ,
		{ { 27, 3.5, 9.5, 0 }, { 38, 3, 9.5, 0 } }
	)
	g:parede("x", GARE, -SAGUAO - 0.5, SAGUAO + 0.5, 20.4, TETO, 1, TIJ, nil, INT)
	g:caixa("Forro", -SAGUAO + 0.5, SAGUAO - 0.5, 25, 25.4, GARE + 0.5, FRENTE - 0.5, World.quartzo)
	-- vigas do forro
	for _, x in { -24, -8, 8, 24 } do
		g:enfeite("Viga", x - 0.6, x + 0.6, 24, 25, GARE + 0.5, FRENTE - 0.5, E.MADEIRA)
	end
	for _, z in { GARE + 0.9, FRENTE - 0.9 } do
		g:enfeite("Viga", -SAGUAO + 0.5, SAGUAO - 0.5, 23.7, 25, z - 0.4, z + 0.4, PED)
	end

	-- fachada: pilastras, entablamento, nome, frontão e cornija
	for _, x in { -33, -24.4, -8, 8, 24.4, 33 } do
		g:enfeite("Pilastra", x - 1.1, x + 1.1, F, 22, FRENTE + 0.5, FRENTE + 1.3, PED)
		g:enfeite("Pilastra", x - 1.4, x + 1.4, F, F + 2.4, FRENTE + 0.5, FRENTE + 1.6, E.PEDRA2)
		g:enfeite("Capitel", x - 1.5, x + 1.5, 20.8, 22, FRENTE + 0.5, FRENTE + 1.7, PED)
	end
	g:enfeite("Entablamento", -34.6, 34.6, 22, 25, FRENTE + 0.5, FRENTE + 1.8, PED)
	em(g, 0, 23.5, FRENTE + 1.8, 180):letreiro("ESTAÇÃO CENTRO", 0, 0, 0, 34, 2.4, E.PLACA, World.quartzo)
	g:caixa("Cornija", -35.4, 35.4, TETO, TETO + 0.8, GARE - 1.2, FRENTE + 2, PED)
	E.telhado(g, -35, 35, GARE - 0.8, FRENTE + 1.6, TETO + 1.1, 9)
	g:frontao(-17, 17, TETO + 0.8, TETO + 8, FRENTE - 8, FRENTE + 1.2, PED)
	g:frontao(-14, 14, TETO + 1.6, TETO + 7, FRENTE + 1.2, FRENTE + 1.4, TIJ)
	E.mostrador(em(g, 0, TETO + 3.7, FRENTE + 1.5, 180), 3.8)
	-- degraus da rua
	for _, s in { -1, 1 } do
		P.cx(g, s, "Mureta", 25, 27, -2.6, F + 0.9, FRENTE + 0.5, 50, PED)
		P.cx(g, s, "Base", 27, SAGUAO + 0.5, -2.6, F, FRENTE + 0.5, FRENTE + 1.8, E.PEDRA2)
		local l = em(g, s * 26, F + 0.9, 48.8):grupo("LampiaoDaEntrada")
		l:coluna("Haste", 0, 0, 0, 5, 0.4, E.FERRO)
		local v = l:enfeite("Lampada", -0.7, 0.7, 5, 6.6, -0.7, 0.7, World.betula:Lerp(World.quartzo, 0.4))
		PatioPecas.luz(v, 24, 0.5)
		l:enfeite("Haste", -0.95, 0.95, 6.6, 7, -0.95, 0.95, E.FERRO)
		PatioPecas.noite(l)
	end
	g:lance(-25, 25, 50, FRENTE + 0.5, 0, F, -2.6, PED)
end

local function mobiliaDoSaguao(o: Kit.Obra)
	local g = o:grupo("MobiliaDoSaguao")
	P.piso(g, -33.5, 33.5, 22.5, 45.5, F, World.quartzo, MARMORE)
	-- xadrez discreto no meio e uma faixa em volta
	for i = -3, 3 do
		for k = 0, 1 do
			local x, z = i * 8.4, 28.4 + k * 11.2
			g:enfeite("Piso", x - 1.4, x + 1.4, F + 0.06, F + 0.1, z - 1.4, z + 1.4, E.PISO, MARMORE)
		end
	end
	for _, z in { 23, 44.4 } do
		g:enfeite("Piso", -33, 33, F + 0.06, F + 0.09, z, z + 0.6, E.TIJOLO, MARMORE)
	end
	-- quiosque de informações, com o relógio de quatro faces
	local q = em(g, 0, F, 34):grupo("Informacoes")
	for i = 0, 7 do
		if i ~= 0 then -- a entrada de quem atende fica do lado da plataforma
			local b = q:em(CFrame.Angles(0, i * math.pi / 4, 0))
			b:caixa("Balcao", -1.85, 1.85, 0, 3.2, -4.6, -4, E.MADEIRA)
			b:caixa("Tampo", -1.98, 1.98, 3.2, 3.5, -4.8, -3.8, World.quartzo, MARMORE)
		end
	end
	q:coluna("Coluna", 0, 0, 0, 9.6, 0.9, World.latao)
	q:caixa("Relogio", -1.6, 1.6, 9.6, 12.8, -1.6, 1.6, World.latao)
	for i = 0, 3 do
		E.mostrador(em(q, 0, 11.2, 0, i * 90):em(CFrame.new(0, 0, -1.6)), 2.7)
	end
	q:ponto("informacoes", 0, 3, 6.8, 0)
	-- bilheteria, na parede oeste
	local b = em(g, -26.6, F, 39.4, -90):grupo("Bilheteria")
	HospitalMoveis.balcao(b, 11.6, 3, E.MADEIRA)
	for i = -2, 2 do
		b:caixa("Montante", i * 2.9 - 0.15, i * 2.9 + 0.15, 3.5, 9, -0.2, 0.2, E.MADEIRA)
	end
	b:vidro(-5.8, 5.8, 5, 8, -0.06, 0.06)
	b:caixa("Montante", -5.95, 5.95, 8, 10, -0.4, 0.4, E.MADEIRA)
	b:letreiro("BILHETES", 0, 9, -0.4, 9, 1.5, E.PLACA, World.quartzo)
	b:caixa("Divisa", -6.1, -5.7, 0, 9, 0.4, 3.6, E.MADEIRA)
	for i = 1, 3 do
		local x = -5.8 + (i - 0.5) * 11.6 / 3
		b:ponto("bilheteria", x, 3, -4, 180):SetAttribute("lugar", i)
		Moveis.cadeira(em(b, x, 0, 3.2, 180), E.PLACA)
	end
	-- bancos, plantas e máquinas
	for _, x in { -9.4, 9.4 } do
		E.bancoDuplo(em(g, x, F, 34, 90), 9)
	end
	E.bancoDuplo(em(g, 26, F, 38, 90), 8)
	for _, p in { { -24, 24.6 }, { 24, 24.6 }, { -8, 43.6 }, { 8, 43.6 }, { 24, 43.6 } } do
		Moveis.planta(em(g, p[1], F, p[2]), 7)
	end
	HospitalMoveis.maquina(em(g, 32, F, 33.4, -90), World.vermelho)
	-- painel de partidas, por cima das passagens da plataforma
	local t = em(g, 0, 20.9, GARE + 0.5, 180):grupo("PainelDePartidas")
	t:enfeite("Painel", -13, 13, -2.4, 2.6, -0.5, 0, World.preto:Lerp(World.cinza, 0.3))
	t:enfeite("Moldura", -13.3, 13.3, 2.6, 3, -0.6, 0, World.latao)
	t:enfeite("Moldura", -13.3, 13.3, -2.8, -2.4, -0.6, 0, World.latao)
	t:letreiro("PARTIDAS", 0, 1.7, -0.5, 12, 1.2, E.PLACA, World.quartzo)
	for i, nome in { "INDUSTRIAL", "AEROPORTO", "MONTANHA", "LESTE" } do
		local x, y = if i % 2 == 1 then -6.3 else 6.3, if i <= 2 then 0.2 else -1.4
		t:letreiro(nome, x, y, -0.5, 10.4, 1.2, World.preto, World.amarelo)
	end
	for _, x in { -16, 16 } do
		Moveis.lustre(em(g, x, 0, 34), 17.5, 25, 6, 30)
	end
	-- caixas eletrônicos no pé da torre
	forro(g, 34.5, 47.5, 32, 44)
	for i, x in { 38.5, 43.5 } do
		Moveis.caixaEletronico(em(g, x, F, 42))
		if i == 1 then
			g:luminaria(41, FORRO, 38, 3, 3, 16, 0.3)
		end
	end
	Moveis.planta(em(g, 45.6, F, 33.8), 6)
	placa(g, "CAIXAS", 33.5, 13.6, 38, 90, 6)
	placa(g, "SANITÁRIOS", 33.5, 16.4, 27, 90, 8)
	placa(g, "SALA DE ESPERA", -33.5, 16.4, 27, -90, 9)
end

---------------------------------------------------------------------------------------------
-- Torre do relógio

local function torre(o: Kit.Obra)
	local g = o:grupo("Torre")
	local x0, x1, z0, z1 = 33.5, 48.5, 30.5, 45.5
	local xm, zm = (x0 + x1) / 2, (z0 + z1) / 2
	g:caixa("Base", x0, x1, -2.6, F, RUA + 0.5, z1, E.PEDRA2)
	g:parede("x", z1 - 0.5, x0, x1, F, 39, 1, INT, nil, TIJ)
	g:parede("x", z0 + 0.5, x0 + 1, x1, F, 39, 1, TIJ, nil, INT)
	g:parede("z", x1 - 0.5, z0 + 1, z1 - 1, F, 39, 1, INT, nil, TIJ)
	g:parede("z", x0 + 0.5, z0 + 1, z1 - 1, TETO, 39, 1, TIJ)
	g:enfeite("Rodape", x0, x1 + 0.4, -1.4, 4.6, z1, z1 + 0.5, E.PEDRA2)
	-- cunhais de pedra e frisos
	for _, x in { x0, x1 } do
		for i = 0, 11 do
			local y = 5 + i * 2.8
			local l = if i % 2 == 0 then 1.2 else 0.8
			g:enfeite("Cunhal", x - l, x + l, y, y + 1.7, z1 - l, z1 + 0.25, PED)
			if y > 24 then
				g:enfeite("Cunhal", x - l, x + l, y, y + 1.7, z0 - 0.25, z0 + l, PED)
			end
		end
	end
	for _, y in { 18.4, 29 } do
		g:enfeite("Friso", x0 - 0.4, x1 + 0.4, y, y + 0.9, z0 - 0.4, z1 + 0.4, PED)
	end
	-- frestas altas, na rua e a leste
	for _, y in { 8, 21.4, 31.6 } do
		for _, f in { em(g, xm, y, z1, 180), em(g, x1, y, zm, -90) } do
			if y > 26 or f.cf.LookVector:Dot(g.cf.LookVector) < -0.5 then
				f:enfeite("Moldura", -1.5, 1.5, -0.6, 5.4, -0.3, 0, PED)
				f:enfeite("Vidro", -0.9, 0.9, 0, 4.8, -0.4, -0.3, World.vidroEscuro, Mat.glass)
			end
		end
	end
	-- andar do relógio
	g:caixa("Cornija", x0 - 1, x1 + 1, 39, 40, z0 - 1, z1 + 1, PED)
	g:caixa("Relogio", x0 - 0.2, x1 + 0.2, 40, 50, z0 - 0.2, z1 + 0.2, TIJ)
	for _, x in { x0 + 0.4, x1 - 0.4 } do
		for _, z in { z0 + 0.4, z1 - 0.4 } do
			g:enfeite("Cunhal", x - 1.1, x + 1.1, 40, 50, z - 1.1, z + 1.1, PED)
		end
	end
	local rel = g:grupo("RelogioDaTorre")
	for i = 0, 3 do
		local f = em(rel, xm, 45, zm, i * 90)
		E.mostrador(f:em(CFrame.new(0, 0, -7.7)), 8.4)
		local l = f:enfeite("Lampada", -2, 2, -5, -4.6, -9.4, -9, World.betula)
		PatioPecas.luz(l, 14, 0.8)
	end
	PatioPecas.noite(rel)
	g:caixa("Cornija", x0 - 1.2, x1 + 1.2, 50, 51, z0 - 1.2, z1 + 1.2, PED)
	-- campanário aberto, com o sino
	for i = 0, 3 do
		local f = em(g, xm, 0, zm, i * 90)
		f:parede(
			"x",
			-6.4,
			-7,
			5.8,
			51,
			60,
			1.2,
			PED,
			{ E.vaoEmArco(-3.1, 2.1, 52, 56), E.vaoEmArco(3.1, 2.1, 52, 56) }
		)
		E.arco(f, "x", -6.4, -3.1, 2.1, 56, 1.2, PED, 6)
		E.arco(f, "x", -6.4, 3.1, 2.1, 56, 1.2, PED, 6)
	end
	g:coluna("Sino", xm, zm, 53.4, 54.2, 4.4, World.latao, false)
	g:coluna("Sino", xm, zm, 54.2, 56.6, 3.4, World.latao, false)
	g:coluna("Sino", xm, zm, 56.6, 57.4, 2, World.latao, false)
	g:enfeite("Viga", x0 + 1.6, x1 - 1.6, 57.4, 58, zm - 0.4, zm + 0.4, E.MADEIRA)
	g:caixa("Cornija", x0 - 0.8, x1 + 0.8, 60, 60.9, z0 - 0.8, z1 + 0.8, PED)
	E.telhado(g, x0 - 0.4, x1 + 0.4, z0 - 0.4, z1 + 0.4, 61.2, 13)
	g:coluna("Pinaculo", xm, zm, 73.6, 79, 0.45, World.latao, false)
	g:coluna("Pinaculo", xm, zm, 75, 76, 1.2, World.latao, false)
end

---------------------------------------------------------------------------------------------
-- Alas

local function sanitario(o: Kit.Obra, x0: number, feminino: boolean)
	-- 18 de largura (z de 29,5 a 43,5), porta no corredor
	local x1 = x0 + 17
	o:enfeite("Piso", x0, x1, F, F + 0.05, 29.5, 43.5, World.quartzo, MARMORE)
	for i = 0, 2 do
		local a = x0 + 1 + i * 5
		HotelMoveis.vaso(em(o, a + 2.5, F, 42.2))
		for _, x in { a, a + 5 } do
			o:caixa("Cabine", x - 0.12, x + 0.12, F + 0.6, F + 7, 37.6, 43.5, World.quartzo)
		end
		o:caixa("Cabine", a, a + 0.9, F + 0.6, F + 7, 37.4, 37.6, E.PLACA)
		o:porta(a + 4.9, 37.5, F + 0.6, 3.8, 6.3, -1, 80, E.PLACA)
	end
	for i = 0, 1 do
		-- pias na parede do corredor, ao lado da porta
		HospitalMoveis.pia(em(o, if feminino then x0 + 2.4 + i * 4 else x1 - 2.4 - i * 4, F, 30.6, 180))
	end
	o:luminaria(x0 + 8.5, FORRO, 34, 4, 2, 18, 0.28, true)
end

local function alaLeste(o: Kit.Obra)
	local g = o:grupo("AlaLeste")
	forro(g, 34.5, 48.5, 22.5, 30.5)
	forro(g, 48.5, 141, 22.5, 43.5)
	-- corredor até os sanitários e a sala dos maquinistas
	local portas = { 58, 83, 93 }
	local vaos = {}
	for _, a in portas do
		table.insert(vaos, { a, a + 4, F, F + 8.2 })
	end
	g:parede("x", 29, 34.5, 108.5, F, FORRO, 1, INT, vaos)
	for _, a in portas do
		porta(g, "x", 29, a)
	end
	for _, x in { 48.5, 72.5, 90.5 } do
		g:parede("z", x, 29.5, 43.5, F, FORRO, 0.8, INT)
	end
	g:parede("z", 108.5, 22.5, 43.5, F, FORRO, 1, INT, { { 24, 28, F, F + 8.2 } })
	porta(g, "z", 108.5, 24)
	g:enfeite("Piso", 34.5, 108, F, F + 0.05, 22.5, 28.5, E.PISO, MARMORE)
	luzes(g, { { 44, 25.6 }, { 62, 25.6 }, { 80, 25.6 }, { 98, 25.6 } }, FORRO, 18, 0.28)
	Moveis.quadro(em(g, 52, F, 28.5), 6, 4, 3, 0)
	Moveis.quadro(em(g, 74.5, F, 28.5), 6, 4, 3, 2)

	-- chefia da estação
	local c = em(g, 60.5, F, 36.5):grupo("Chefia")
	c:enfeite("Piso", -11.6, 11.6, 0, 0.05, -7, 7, E.MADEIRA, TABUA)
	Moveis.tapete(em(c, 3, 0, 0.6), 11, 8, World.vermelho:Lerp(World.preto, 0.3))
	Moveis.escrivaninha(em(c, 3, 0, 1.4, 0), 8, E.MADEIRA)
	Moveis.cadeira(em(c, 3, 0, 4.2), World.preto)
	Moveis.estante(em(c, 10.6, 0, 1.5, -90), 7, 8, E.MADEIRA)
	Moveis.arquivo(em(c, -10, 0, 3, 90), 3)
	Moveis.planta(em(c, -10, 0, -5), 6)
	c:ponto("chefia", 3, 3, -3, 180)
	placa(c, "CHEFIA DA ESTAÇÃO", -6.5, 11.2, -8, 0, 9)
	c:luminaria(0, FORRO - F, 0, 4, 4, 22, 0.32)

	sanitario(g, 73, true)
	sanitario(g, 91, false)
	placa(g, "FEMININO", 80, 12.4, 28.5, 0, 6)
	placa(g, "MASCULINO", 100.5, 12.4, 28.5, 0, 6)

	-- sala dos maquinistas
	local m = em(g, 125, F, 33):grupo("Maquinistas")
	m:enfeite("Piso", -16, 16, 0, 0.05, -10.5, 10.5, World.cinzaClaro, MARMORE)
	HospitalMoveis.vestiario(em(m, 14.9, 0, 5, -90), 4, E.PLACA, World.cinza)
	HospitalMoveis.bancada(em(m, -9, 0, 9.3), 12)
	HospitalMoveis.mesaRedonda(em(m, -8, 0, 1.5), E.PLACA)
	Moveis.sofa(em(m, 5.6, 0, 8), 7, E.PLACA)
	Moveis.tapete(em(m, 5.6, 0, 3), 9, 6, World.cinza)
	-- mapa da linha, na parede
	local l = em(m, -16, 6.6, 3.4, -90)
	l:enfeite("Mapa", -4, 4, -2.2, 2.2, -0.15, 0, World.quartzo)
	for i = 0, 11 do
		local a, b = i * math.pi / 6, (i + 1) * math.pi / 6
		l:barra(
			"Linha",
			Vector3.new(math.cos(a) * 3, math.sin(a) * 1.5, -0.2),
			Vector3.new(math.cos(b) * 3, math.sin(b) * 1.5, -0.2),
			0.1,
			0.22,
			World.vermelho
		)
	end
	for _, a in { 20, 75, 150, 205, 300 } do
		l:disco("Estacao", math.cos(math.rad(a)) * 3, math.sin(math.rad(a)) * 1.5, -0.3, 0.6, 0.1, World.azul)
	end
	m:ponto("maquinistas", 9, 3, 1.5, -90)
	luzes(m, { { -8, 1 }, { 7, 1 } }, FORRO - F, 22, 0.3)
	placa(g, "MAQUINISTAS", 108, 12.4, 26, 90, 6)
end

local function alaOeste(o: Kit.Obra)
	local g = o:grupo("AlaOeste")
	forro(g, -141, -34.5, 22.5, 43.5)
	for _, x in { -82, -108.5 } do
		g:parede("z", x, 22.5, 43.5, F, FORRO, 1, INT, { { 24, 28, F, F + 8.2 } })
		porta(g, "z", x, 24, true)
	end

	-- sala de espera
	local s = em(g, -58, F, 33):grupo("SalaDeEspera")
	s:enfeite("Piso", -23.5, 23.5, 0, 0.05, -10.5, 10.5, E.MADEIRA:Lerp(World.carvalho, 0.35), TABUA)
	P.lambri(s, "x", 10.5, -1, -23.5, 23.5, 0, 2.3)
	P.lambri(s, "z", -23.5, 1, -4.5, 10.5, 0, 4)
	P.lambri(s, "z", 23.5, -1, -1.5, 10.5, 0, 4)
	for _, x in { -17, -9, 9, 17 } do
		E.bancoDuplo(em(s, x, 0, 4, 90), 9)
	end
	Moveis.tapete(em(s, 0, 0, 4), 9, 10, World.verde:Lerp(World.preto, 0.2))
	Moveis.mesaDeCentro(em(s, 0, 0, 4), 4, 3)
	Moveis.planta(em(s, -21.6, 0, 8.8), 7)
	Moveis.planta(em(s, 21.6, 0, 8.8), 7)
	E.mostrador(em(s, -23.4, 9, 3, -90), 3.4)
	Moveis.quadro(em(s, 23.4, 0, 4, 90), 7.4, 6, 4, 1)
	luzes(s, { { -14, 0 }, { 0, 0 }, { 14, 0 } }, FORRO - F, 24, 0.3)

	-- guarda-volumes
	local v = em(g, -95.2, F, 33):grupo("GuardaVolumes")
	v:enfeite("Piso", -12.6, 12.6, 0, 0.05, -10.5, 10.5, World.cinzaClaro, MARMORE)
	HospitalMoveis.balcao(em(v, 1.4, 0, 1.6), 20, 2, E.MADEIRA)
	HospitalMoveis.vestiario(em(v, 0, 0, 9.4), 10, World.latao, World.cinza)
	for i, x in { -8, -3, 3.6, 8.4 } do
		local c = ({ World.vermelho, World.azul, World.marrom, World.verde } :: { Color3 })[i]
		v:caixa("Mala", x - 1.2, x + 1.2, 0.05, 2, 4.4, 5.6, c)
		v:enfeite("Alca", x - 0.4, x + 0.4, 2, 2.4, 4.9, 5.1, World.preto)
	end
	v:letreiro("GUARDA-VOLUMES", 1.4, 9.6, 1.6, 12, 1.5, E.PLACA, World.quartzo)
	for _, x in { -4.4, 7.2 } do
		v:enfeite("Haste", x - 0.1, x + 0.1, 10.3, FORRO - F, 1.3, 1.5, E.FERRO)
	end
	v:ponto("guarda_volumes", 0, 3, -3, 180)
	luzes(v, { { 0, -4 }, { 0, 6 } }, FORRO - F, 20, 0.28)

	-- encomendas
	local e = em(g, -125, F, 33):grupo("Encomendas")
	e:enfeite("Piso", -16, 16, 0, 0.05, -10.5, 10.5, World.cinza, Mat.sidewalk)
	for i, p in { { -13, 8 }, { -8.4, 8 }, { -13, 3.4 }, { 12, 8 }, { 7.4, 8 } } do
		MercadoMoveis.palete(em(e, p[1], 0, p[2]), 2 + i % 2, i)
	end
	HospitalMoveis.balcao(em(e, 9, 0, 0.5, 0), 10, 1, E.MADEIRA)
	HospitalMoveis.balanca(em(e, -1.6, 0, 8.4))
	e:ponto("encomendas", 9, 3, -3.4, 180)
	luzes(e, { { -8, 0 }, { 8, 0 } }, FORRO - F, 22, 0.3)
	-- placas, do lado da plataforma
	placa(g, "ENCOMENDAS", -130, 15.6, GARE - 0.6, 0, 9)
	placa(g, "GUARDA-VOLUMES", -95, 17, GARE - 0.6, 0, 9)
	placa(g, "SALA DE ESPERA", -59, 17, GARE - 0.6, 0, 9)
	for _, x in { -8.9, 8.9 } do
		placa(g, "SAÍDA", x, 14.6, GARE - 0.6, 0, 5.4)
	end
end

---------------------------------------------------------------------------------------------
-- Do outro lado dos trilhos

local FUNDO = -48
local LADO = 62

local function norte(o: Kit.Obra)
	local g = o:grupo("Norte")
	-- parede da gare: portais do café e do memorial, janelas para o jardim
	local portais = { { -46, 4.5, 11, 0 }, { -16, 4.5, 11, 0 }, { 10, 4.5, 11, 0 }, { 26, 4.5, 11, 0 } }
	local janelas = {}
	for _, x in { -130, -116, -102, -88, -74, 76, 90, 104, 118, 132 } do
		table.insert(janelas, { x, 3.5, 5, 10.6 })
	end
	paredeEmArco(g, "x", -GARE, -MEIA, MEIA, F, 20.4, TIJ, TIJ, portais, janelas)
	g:caixa("Base", -MEIA, MEIA, -2.6, F, -GARE - 0.5, -21.5, E.PEDRA2)
	g:enfeite("Friso", -MEIA, MEIA, 17.6, 18.6, -GARE + 0.5, -GARE + 0.9, PED)
	for _, x in { -95, -109, -123, -137, -81, 83, 97, 111, 125, 139 } do
		g:enfeite("Contraforte", x - 0.9, x + 0.9, -2.6, 19, -GARE - 1.4, -GARE - 0.5, PED)
	end

	g:caixa("Base", -LADO - 0.5, LADO + 0.5, -2.6, F, FUNDO - 0.5, -GARE - 0.5, E.PEDRA2)
	janelas = {}
	for _, x in { -54, -42, -30, -18, -7, 9, 21, 33, 45, 55 } do
		table.insert(janelas, { x, 3, 4.8, 10.4 })
	end
	paredeEmArco(g, "x", FUNDO, -LADO - 0.5, LADO + 0.5, F, ALTO, TIJ, INT, {}, janelas)
	for _, s in { -1, 1 } do
		paredeEmArco(
			g,
			"z",
			s * LADO,
			FUNDO + 0.5,
			-GARE - 0.5,
			F,
			ALTO,
			if s < 0 then TIJ else INT,
			if s < 0 then INT else TIJ,
			{},
			{ { -35, 3, 4.8, 10.4 } }
		)
	end
	paredeEmArco(g, "z", 0, FUNDO + 0.5, -GARE - 0.5, F, FORRO, INT, INT, { { -30, 3.5, 9.5, 0 } })
	forro(g, -LADO + 0.5, LADO - 0.5, FUNDO + 0.5, -GARE - 0.5)
	g:enfeite("Cornija", -LADO - 1, LADO + 1, ALTO - 0.8, ALTO + 0.4, FUNDO - 1.3, FUNDO - 0.5, PED)
	E.telhado(g, -LADO - 1.4, LADO + 1.4, FUNDO - 1.6, -GARE - 0.6, ALTO + 0.9, 8.4)
	placa(g, "CAFÉ DA ESTAÇÃO", -26.6, 17, -GARE + 0.6, 180, 12)
	placa(g, "MEMORIAL DA FERROVIA", 26.6, 17, -GARE + 0.6, 180, 13)

	-- café
	local c = em(g, -31, F, -35):grupo("Cafe")
	c:enfeite("Piso", -30.5, 30.5, 0, 0.05, -12.5, 12.5, E.MADEIRA:Lerp(World.carvalho, 0.35), TABUA)
	local b = em(c, 0, 0, -7.4, 180)
	HotelMoveis.balcaoDeBar(b, 26, 7, E.MADEIRA, World.quartzo)
	for _, x in { -9.6, 9.6 } do
		HotelMoveis.garrafas(em(b, x, 0, 4.2), 6, 8)
	end
	MercadoMoveis.vitrine(em(c, 18, 0, -7.4, 180), 8, "pao")
	b:ponto("restaurante", 0, 3, -5.4, 180)
	for i, p in { { -25, 3 }, { -6, 5 }, { 4, 5 }, { 25, 3 }, { -25, -6 }, { 26, -5.6 } } do
		HotelMoveis.mesaPosta(em(c, p[1], 0, p[2], i * 20), World.vermelho:Lerp(World.preto, 0.15))
	end
	luzes(c, { { -20, 0 }, { 0, 0 }, { 20, 0 } }, FORRO - F, 26, 0.3)

	-- memorial: a locomotiva no meio, com cordão em volta
	local m = em(g, 31, F, -35):grupo("Memorial")
	m:enfeite("Piso", -30.5, 30.5, 0, 0.05, -12.5, 12.5, World.quartzo, MARMORE)
	m:caixa("Estrado", -16, 21, 0, 0.5, -4, 4, World.pedra, Mat.ballast)
	for _, z in { -2.5, 2.5 } do
		m:enfeite("Trilho", -16, 21, 0.5, 0.95, z - 0.2, z + 0.2, World.cinza)
	end
	E.locomotiva(em(m, 4, 0.95, 0))
	for _, x in { -17.4, -4.4, 9, 22.4 } do
		for _, z in { -5.2, 5.2 } do
			m:coluna("Balizador", x, z, 0, 3, 0.4, World.latao)
			m:coluna("Balizador", x, z, 0, 0.2, 1.4, World.latao, false)
		end
	end
	for _, z in { -5.2, 5.2 } do
		m:enfeite("Cordao", -17.4, 22.4, 2.5, 2.75, z - 0.12, z + 0.12, World.vermelho)
	end
	for _, x in { -17.4, 22.4 } do
		m:enfeite("Cordao", x - 0.12, x + 0.12, 2.5, 2.75, -5.2, 5.2, World.vermelho)
	end
	Moveis.quadro(em(m, 30.4, 0, 5, 90), 7, 8, 5, 3)
	Moveis.quadro(em(m, 14, 0, 12.4), 7.4, 8, 5, 1)
	-- vitrines com o sino, a lanterna e o apito
	for i, z in { -8, 9 } do
		local v = em(m, -28.6, 0, z)
		v:caixa("Vitrine", -1.3, 1.3, 0, 3, -1.3, 1.3, E.MADEIRA)
		v:vidro(-1.2, 1.2, 3, 5.6, -1.2, 1.2)
		if i == 1 then
			v:coluna("Sino", 0, 0, 3.2, 4.6, 1.3, World.latao, false)
		else
			v:enfeite("Lanterna", -0.5, 0.5, 3.1, 4.4, -0.5, 0.5, World.vermelho)
			v:enfeite("Lanterna", -0.6, 0.6, 4.4, 4.6, -0.6, 0.6, World.preto)
		end
	end
	Moveis.bancoDePraca(em(m, 16, 0, -9.6, 180))
	Moveis.bancoDePraca(em(m, -2, 0, -9.6, 180))
	luzes(m, { { -18, 0 }, { 0, 8 }, { 0, -8 }, { 18, 8 }, { 18, -8 } }, FORRO - F, 22, 0.28)
end

function Predio.construir(o: Kit.Obra)
	casca(o)
	saguao(o)
	mobiliaDoSaguao(o)
	torre(o)
	alaLeste(o)
	alaOeste(o)
	norte(o)
end

return Predio
