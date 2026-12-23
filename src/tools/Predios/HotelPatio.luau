--!strict
-- O lado de fora do Hotel (VOX-29), na quadra inteira: muro verde em volta, praça com
-- espelhos d'água e embarque coberto na frente, terraço do restaurante a oeste, rampa da
-- garagem a leste e, nos fundos, piscina, jardim e quadra de tênis. Coordenadas da obra do
-- Hotel (ver Hotel.luau); o chão fica em y = 0. O centro de eventos fica em HotelEventos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local TABUA = Enum.Material.WoodPlanks
local MARMORE = Enum.Material.Marble
local GRAMA = Enum.Material.Grass
local AZULEJO = World.azulClaro:Lerp(World.branco, 0.45)

local Patio = {}

local em, lados = P.em, P.lados
local gramado, asfalto = PatioPecas.gramado, PatioPecas.asfalto
local linha, entrada = PatioPecas.linha, PatioPecas.entrada
local METAL, DESTAQUE, BRANCO, CLARO = M.METAL, M.DESTAQUE, M.BRANCO, M.CLARO
local GRAFITE, MADEIRA = M.GRAFITE, M.MADEIRA

-- A quadra: beira de dentro da calçada das ruas. Os cantos de trás são arcos.
local OESTE, LESTE, NORTE, SUL = -120.5, 118, -75, 131
local ARCO_OESTE = { x = -71, z = 82, r = 49.5 }
local ARCO_LESTE = { x = 68.5, z = 82.5, r = 49.5 }

-- Piscina: { x0, x1, z0, z1 } da água. BURACO e AGUA vão para o terreno (Predios.gerar): a
-- água de verdade passa por baixo do deck, que esconde a borda dela.
local PISCINA = { -44, 20, 36, 60 }
local FUNDURA = -6
Patio.BURACO = { PISCINA[1] - 7, PISCINA[2] + 7, FUNDURA - 4, -0.6, PISCINA[3] - 7, PISCINA[4] + 7 }
Patio.AGUA = { PISCINA[1] - 3, PISCINA[2] + 3, FUNDURA - 2, -1.2, PISCINA[3] - 3, PISCINA[4] + 3 }

local RAMPA = { 64.5, 109, -14, 4 } -- x da boca da garagem até o alto; z da pista
Patio.BURACO_DA_RAMPA = { 60, 113, -19, 3, -17, 7 }

---------------------------------------------------------------------------------------------
-- Peças

-- Poste moderno: haste fina com a lâmpada na ponta do braço (para -Z).
local function poste(o: Kit.Obra, x: number, y: number, z: number, graus: number?, altura: number?)
	local h = altura or 11
	local p = em(o, x, y, z, graus or 0)
	p:caixa("Poste", -0.25, 0.25, 0, h, -0.25, 0.25, GRAFITE)
	p:enfeite("Braco", -0.2, 0.2, h - 0.3, h, -2.6, -0.25, GRAFITE)
	local g = p:grupo("LuzDoPoste")
	PatioPecas.luz(g:enfeite("Lampada", -0.4, 0.4, h - 0.5, h - 0.3, -2.7, -1, World.betula), 24, 0.7)
	PatioPecas.noite(g)
end

-- Trecho reto de muro verde: mureta clara, parede de folhagem e tufos desencontrados.
local function muroVerde(o: Kit.Obra, ax: number, az: number, bx: number, bz: number)
	local a, b = Vector3.new(ax, 0, az), Vector3.new(bx, 0, bz)
	local n = (b - a).Magnitude
	local c = o:em(CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0))
	local m = n / 2
	c:caixa("Mureta", -m, m, -0.6, 1.1, -1.1, 1.1, CLARO)
	c:caixa("MuroVerde", -m, m, 1.1, 6.6, -0.9, 0.9, M.VERDES[1], GRAMA)
	local k = math.max(1, math.floor(n / 4.6 + 0.5))
	for i = 1, k do
		local t = (i * 7 + math.floor(math.abs(ax + az))) % 5
		local x0, x1 = -m + (i - 1) * n / k + 0.15, -m + i * n / k - 0.15
		local e = 1.05 + t * 0.09
		c:enfeite("Folhagem", x0, x1, 1.3 + t * 0.2, 6.7 + t * 0.16, -e, e, M.VERDES[(i + t) % 3 + 1], GRAMA)
	end
end

-- Pilar que fecha o muro verde em cada abertura, com luz no alto.
local function pilar(o: Kit.Obra, x: number, z: number)
	o:caixa("Pilar", x - 1.3, x + 1.3, -0.6, 7.6, z - 1.3, z + 1.3, GRAFITE)
	local g = o:grupo("LuzDoPilar")
	PatioPecas.luz(g:enfeite("Lampada", x - 1, x + 1, 7.6, 8, z - 1, z + 1, World.betula), 14, 0.5)
	PatioPecas.noite(g)
end

local function piso(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number, alto: number?)
	o:caixa("Piso", x0, x1, -0.9, alto or 0.08, z0, z1, World.cinzaClaro, Mat.plaza)
end

---------------------------------------------------------------------------------------------
-- Chão e muro em volta de tudo

local function chao(o: Kit.Obra)
	local cor = World.cinzaClaro
	-- laje de base: nada da quadra fica sem piso (o prédio, a piscina e a rampa ficam de fora)
	o:laje("Chao", OESTE, LESTE, NORTE, 71, -1, -0.04, cor, {
		{ -100.5, 64.5, -31.5, 21.5 },
		{ PISCINA[1], PISCINA[2], PISCINA[3], PISCINA[4] },
		{ RAMPA[1], LESTE, RAMPA[3], RAMPA[4] },
	}, Mat.sidewalk)
	-- fundos: faixas que acompanham os cantos redondos e somem embaixo da calçada
	local z = 71
	while z < SUL do
		local z1 = math.min(z + 4, SUL)
		local function meia(a: any): number
			local d = math.max(0, z - a.z)
			return math.sqrt(math.max(0, a.r * a.r - d * d))
		end
		o:caixa(
			"Chao",
			ARCO_OESTE.x - meia(ARCO_OESTE),
			ARCO_LESTE.x + meia(ARCO_LESTE),
			-1,
			-0.04,
			z,
			z1,
			cor,
			Mat.sidewalk
		)
		z = z1
	end
end

local function muro(o: Kit.Obra)
	local r = 47.5
	local x0, x1, z0, z1 = ARCO_OESTE.x - r, ARCO_LESTE.x + r - 0.5, NORTE + 1.5, ARCO_OESTE.z + r
	-- { de, até } de cada trecho reto; onde param, há uma abertura com dois pilares
	local norte = { { x0, -48 }, { -32, -6.4 }, { 6.4, 32 }, { 48, x1 } }
	for _, t in norte do
		muroVerde(o, t[1], z0, t[2], z0)
	end
	local oeste = { { z0, -10 }, { 0, 36 }, { 47, ARCO_OESTE.z } }
	for _, t in oeste do
		muroVerde(o, x0, t[1], x0, t[2])
	end
	local leste = { { z0, -17 }, { 7, 40 }, { 48, ARCO_LESTE.z } }
	for _, t in leste do
		muroVerde(o, x1, t[1], x1, t[2])
	end
	muroVerde(o, ARCO_OESTE.x, z1, -35, z1)
	muroVerde(o, -25, z1, ARCO_LESTE.x, z1)
	for i, a in { ARCO_OESTE, ARCO_LESTE } do
		local s = if i == 1 then -1 else 1
		local raio = if i == 1 then r else r - 0.5
		local function p(k: number): (number, number)
			local t = k / 9 * math.pi / 2
			return a.x + s * math.cos(t) * raio, a.z + math.sin(t) * raio
		end
		for k = 0, 8 do
			local ax, az = p(k)
			local bx, bz = p(k + 1)
			muroVerde(o, ax, az, bx, bz)
		end
	end
	for _, p in
		{
			{ -48, z0 },
			{ -32, z0 },
			{ -6.4, z0 },
			{ 6.4, z0 },
			{ 32, z0 },
			{ 48, z0 },
			{ x0, -10 },
			{ x0, 0 },
			{ x0, 36 },
			{ x0, 47 },
			{ x1, -17 },
			{ x1, 7 },
			{ x1, 40 },
			{ x1, 48 },
			{ -35, z1 },
			{ -25, z1 },
		}
	do
		pilar(o, p[1], p[2])
	end
	for _, p in { { x0, z0 }, { x1, z0 } } do
		pilar(o, p[1], p[2])
	end
end

---------------------------------------------------------------------------------------------
-- Frente

local function espelhoDagua(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number)
	o:caixa("Espelho", x0, x1, 0, 0.9, z0, z1, GRAFITE, MARMORE)
	local a = o:enfeite("Agua", x0 + 0.7, x1 - 0.7, 0.9, 0.96, z0 + 0.7, z1 - 0.7, World.azulClaro, Mat.glass)
	a.Transparency = 0.25
	a.Reflectance = 0.2
	for _, z in { z0, z1 - 0.7 } do
		o:enfeite("Borda", x0, x1, 0.9, 1.15, z, z + 0.7, GRAFITE, MARMORE)
	end
	for _, x in { x0, x1 - 0.7 } do
		o:enfeite("Borda", x, x + 0.7, 0.9, 1.15, z0 + 0.7, z1 - 0.7, GRAFITE, MARMORE)
	end
end

local function frente(o: Kit.Obra, nome: string)
	-- pista do embarque: entra a leste, passa na porta e sai a oeste
	for _, s in { -1, 1 } do
		local a, b = lados(s, 33.5, 46.5)
		asfalto(o, a, b, -71, -55)
		entrada(em(o, s * 40, 0, -71), 6.5, 12.5)
	end
	asfalto(o, -46.5, 46.5, -55, -41)
	for _, x in { -26, 26 } do
		local s = em(o, x, 0.05, -48, 90)
		s:enfeite("Seta", -0.2, 0.2, 0, 0.04, -2.2, 2.2, World.branco)
		for _, d in { -1, 1 } do
			s:barra("Seta", Vector3.new(0, 0.02, -2.4), Vector3.new(d * 1.5, 0.02, -0.6), 0.4, 0.05, World.branco)
		end
	end
	for i = 0, 5 do
		linha(o, -4.6 + i * 1.7, -3.7 + i * 1.7, -54.4, -41.6)
	end

	-- calçada da porta, com o patamar de mármore na altura do saguão
	piso(o, -116, 66, -41, -31.5, 0.12)
	o:caixa("Patamar", -20, 20, -1, 1, -37.4, -31.5, BRANCO, MARMORE)
	Pecas.cunha(o.pai, "Rampa", Vector3.new(40, 1, 3.4), o.cf * CFrame.new(0, 0.51, -39.1), BRANCO, Mat.sidewalk, true)
	o:enfeite("Capacho", -4.6, 4.6, 1, 1.08, -36.4, -31.8, GRAFITE, Enum.Material.Fabric)

	-- cobertura fina, com o forro de madeira iluminado
	local c = o:grupo("Embarque")
	c:caixa("Cobertura", -24, 24, 12.6, 13.6, -58, -31.5, BRANCO)
	c:enfeite("Forro", -23.4, 23.4, 12.4, 12.6, -57.4, -31.6, MADEIRA, TABUA)
	c:enfeite("Friso", -24.2, 24.2, 12.5, 12.9, -58.2, -58, GRAFITE)
	for _, s in { -1, 1 } do
		c:caixa("Coluna", s * 21 - 0.6, s * 21 + 0.6, 0, 12.4, -57, -55.4, GRAFITE)
		c:caixa("Coluna", s * 21 - 0.6, s * 21 + 0.6, 0, 12.4, -40.4, -38.8, GRAFITE)
		M.jardineira(em(c, s * 14.6, 1, -34), 4, 8.6, 4.6)
	end
	local letras = c:letreiro(nome, 0, 15.2, -57.4, 26, 3, GRAFITE, World.quartzo)
	for _, g in letras:GetChildren() do
		if g:IsA("SurfaceGui") then
			g.PixelsPerStud = 24
		end
	end
	local g = c:grupo("LuzDoEmbarque")
	for _, x in { -14, 0, 14 } do
		for _, z in { -52, -43 } do
			PatioPecas.luz(g:enfeite("Lampada", x - 3, x + 3, 12.2, 12.4, z - 0.25, z + 0.25, World.betula), 18, 0.3)
		end
	end
	PatioPecas.noite(g)

	-- manobrista
	local m = em(o, 27.6, 0.12, -37.6)
	m:caixa("Pulpito", -1.2, 1.2, 0, 3.6, -0.7, 0.7, MADEIRA)
	m:enfeite("Pulpito", -1.4, 1.4, 3.6, 3.8, -0.9, 0.9, GRAFITE)
	m:letreiro("MANOBRISTA", 0, 2.4, -0.7, 2.2, 0.8, DESTAQUE, World.quartzo)
	m:ponto("manobrista", 0, 3, -2.4, 180)
	M.carrinhoDeMalas(em(o, 32.6, 0.12, -34.4, 90))

	-- praça: caminho reto da rua até a porta, entre dois espelhos d'água
	piso(o, -33.3, 33.3, -72, -55.1, 0.06)
	for _, s in { -1, 1 } do
		local a, b = lados(s, 8, 27)
		espelhoDagua(o, a, b, -69.6, -58.6)
		for i = 0, 2 do
			M.jardineira(em(o, s * (11 + i * 6.5), 0.06, -64.1, i * 30), 3.6, 10, 5.4)
		end
		poste(o, s * 30.4, 0.06, -64, s * -90)
		Moveis.bancoDePraca(em(o, s * 6.2, 0.06, -64, s * 90))
	end

	-- floreiras retas na frente das vidraças
	for _, r in { { -98, -80 }, { -76, -58 }, { -54, -34 }, { 47, 62 } } do
		o:caixa("Floreira", r[1], r[2], 0, 1.5, -35.4, -32.4, BRANCO)
		local n = math.floor((r[2] - r[1]) / 2.5)
		for i = 0, n - 1 do
			local x = r[1] + 0.3 + i * (r[2] - r[1] - 0.6) / n
			o:enfeite("Folhagem", x, x + 2.2, 1.5, 2.4 + (i * 5) % 4 * 0.3, -35.1, -32.7, M.VERDES[i % 3 + 1], GRAMA)
		end
	end
end

-- Jardins das duas pontas da frente: canteiros retos, árvores em linha e caminhos.
local function jardins(o: Kit.Obra)
	for _, r in { { -116, -84, -70, -44 }, { -78, -49, -70, -44 }, { 49, 78, -70, -44 }, { 84, 113, -70, -44 } } do
		gramado(o, r[1], r[2], r[3], r[4])
		for i = 0, 1 do
			for k = 0, 1 do
				local x = r[1] + (r[2] - r[1]) * (0.27 + i * 0.46)
				Moveis.arvore(em(o, x, 0.3, r[3] + 7 + k * 12, (i * 3 + k) * 37), 15 + (i + k) % 2 * 2, 8.4)
			end
		end
	end
	piso(o, -84, -78, -71.6, -41)
	piso(o, 78, 84, -71.6, -41)
	for _, x in { -81, 81 } do
		poste(o, x, 0.08, -69, 180)
		for _, z in { -60, -52 } do
			Moveis.bancoDePraca(em(o, x + (if x < 0 then -1.8 else 1.8), 0.08, z, if x < 0 then -90 else 90))
		end
	end
	-- a leste, entre a frente e a rampa: praça com escultura
	piso(o, 66, 114, -44, -16)
	gramado(o, 66.4, 76, -40, -16.6)
	gramado(o, 104, 114, -40, -17.4)
	for _, p in { { 71, -34 }, { 71, -22 }, { 109, -34 }, { 109, -23 } } do
		Moveis.arvore(em(o, p[1], 0.3, p[2], p[1] * 9), 14, 7.4)
	end
	local e = em(o, 90, 0.08, -29)
	e:caixa("Base", -4, 4, 0, 1, -4, 4, GRAFITE, MARMORE)
	for i = 0, 5 do
		local cor = ({ BRANCO, DESTAQUE, World.latao })[i % 3 + 1]
		local q = e:em(CFrame.new(0, 2.2 + i * 2.1, 0) * CFrame.Angles(0, math.rad(i * 18), 0))
		local t = 2.6 - i * 0.28
		q:caixa("Escultura", -t, t, -1, 0.9, -t, t, cor)
	end
	for _, p in { { 80, -29, -90 }, { 100, -29, 90 } } do
		Moveis.bancoDePraca(em(o, p[1], 0.08, p[2], p[3]))
	end
	poste(o, 79, 0.08, -18, 0)
	poste(o, 101, 0.08, -18, 0)
end

---------------------------------------------------------------------------------------------
-- Leste: rampa da garagem

local function rampa(o: Kit.Obra)
	local x0, x1, z0, z1 = RAMPA[1], RAMPA[2], RAMPA[3], RAMPA[4]
	local fundo = -12
	-- cunha: sobe para o +Z dela, que aponta para +x
	Pecas.cunha(
		o.pai,
		"RampaDaGaragem",
		Vector3.new(z1 - z0, -fundo, x1 - x0),
		o.cf * CFrame.new((x0 + x1) / 2, fundo / 2 + 0.03, (z0 + z1) / 2) * CFrame.Angles(0, math.pi / 2, 0),
		World.cinza,
		Mat.street,
		true
	)
	o:caixa("Fundacao", x0, x1, fundo - 2, fundo, z0, z1, World.cinza)
	asfalto(o, x1, 115, z0, z1)
	entrada(em(o, 115, 0, -5, -90), 9, 11.5)
	for _, z in { z0 - 1.3, z1 } do
		o:caixa("Muro", x0, x1 + 2, fundo - 1, 1.1, z, z + 1.3, CLARO)
		o:enfeite("Muro", x0, x1 + 2, 1.1, 1.4, z - 0.1, z + 1.4, GRAFITE)
		o:guarda("x", z + 0.65, x0 + 0.4, x1 + 1.6, 1.4, METAL)
	end
	-- faixa do meio e setas de sobe e desce, na inclinação da rampa
	local function p(t: number, z: number): Vector3
		return Vector3.new(x0 + (x1 - x0) * t, fundo * (1 - t) + 0.06, z)
	end
	local meio = (z0 + z1) / 2
	for i = 0, 5 do
		o:barra("Linha", p(0.06 + i * 0.16, meio), p(0.14 + i * 0.16, meio), 0.35, 0.06, World.amarelo)
	end
	for _, r in { { 0.3, 0.42, -9.6 }, { 0.7, 0.58, -0.4 } } do
		local a, b, z = r[1], r[2], r[3]
		o:barra("Seta", p(a, z), p(b, z), 0.45, 0.07, World.branco)
		for _, d in { -1.5, 1.5 } do
			o:barra("Seta", p(b, z), p(b + (a - b) * 0.4, z + d), 0.45, 0.07, World.branco)
		end
	end
	-- pórtico com a altura máxima e a cancela aberta
	local g = em(o, 112.4, 0, -5, -90)
	for _, s in { -1, 1 } do
		g:caixa("Portico", s * 9.8 - 0.5, s * 9.8 + 0.5, 0, 12, -0.5, 0.5, GRAFITE)
	end
	g:caixa("Portico", -10.3, 10.3, 11, 13.4, -0.6, 0.6, GRAFITE)
	g:letreiro("GARAGEM DO HOTEL", 0, 12.2, -0.6, 17, 1.9, DESTAQUE, World.quartzo)
	g:caixa("Cancela", 8, 9.2, 0, 3.6, 1, 2.2, World.amarelo)
	g:barra("Haste", Vector3.new(8.6, 3.2, 1.6), Vector3.new(8, 11, 1.6), 0.4, 0.4, World.branco)
	g:ponto("entrada_da_garagem", 0, 3, 3.6, 0)
	-- luz da boca
	local l = o:grupo("LuzDaRampa")
	for _, x in { 74, 90, 106 } do
		for _, z in { z0 - 0.05, z1 + 0.05 } do
			local y = fundo * (1 - (x - x0) / (x1 - x0)) + 4
			if y < 0.8 then
				local q = l:enfeite("Lampada", x - 0.8, x + 0.8, y, y + 0.5, z - 0.12, z + 0.12, World.betula)
				PatioPecas.luz(q, 16, 0.5)
			end
		end
	end
	PatioPecas.noite(l)
end

-- Jardim de leste, entre a rampa e o tênis, com um portão para a Rua Leste.
local function leste(o: Kit.Obra)
	piso(o, 64.5, 116, 40.6, 47.4)
	for _, r in { { 65, 113, 6, 40 }, { 65, 113, 48, 71 } } do
		gramado(o, r[1], r[2], r[3], r[4])
	end
	for i, p in { { 72, 13 }, { 88, 13 }, { 104, 13 }, { 80, 26 }, { 96, 26 }, { 73, 62 }, { 90, 62 }, { 106, 62 } } do
		Moveis.arvore(em(o, p[1], 0.3, p[2], i * 53), 14 + i % 3 * 1.5, 8)
	end
	for _, x in { 76, 92, 106 } do
		Moveis.bancoDePraca(em(o, x, 0.42, 38.4))
		poste(o, x - 7, 0.08, 49.4, 0)
	end
end

---------------------------------------------------------------------------------------------
-- Oeste: terraço do restaurante

local function oeste(o: Kit.Obra)
	o:caixa("Terraco", -112.4, -100.5, -1, 1, -28, 18, MADEIRA, TABUA)
	for _, z in { -27.7, 17.7 } do
		o:guarda("x", z, -112, -100.8, 1, METAL)
	end
	o:guarda("z", -112.1, -27.4, -9.2, 1, METAL)
	o:guarda("z", -112.1, -0.8, 17.4, 1, METAL)
	Pecas.cunha(
		o.pai,
		"Rampa",
		Vector3.new(8.4, 1, 4),
		o.cf * CFrame.new(-114.4, 0.5, -5) * CFrame.Angles(0, math.pi / 2, 0),
		World.cinzaClaro,
		Mat.sidewalk,
		true
	)
	for _, z in { -22, -14, 4.8, 12.8 } do
		M.mesaPosta(em(o, -106.4, 1, z, 45), CLARO)
		M.guardaSol(em(o, -106.4, 3.6, z), DESTAQUE, World.quartzo)
	end
	gramado(o, -117, -101, 19, 35)
	gramado(o, -99.6, -86, 22, 33)
	gramado(o, -74, -54, 22, 33)
	gramado(o, -117, -107, 48, 82)
	gramado(o, -80, -54.4, 109, 127)
	for i, p in { { -109, 27 }, { -93, 27.5 }, { -64, 27.5 }, { -112, 56 }, { -112, 74 }, { -73, 118 }, { -61, 118 } } do
		Moveis.arvore(em(o, p[1], 0.3, p[2], i * 61), 14 + i % 2 * 2, 7.4)
	end
	poste(o, -115, 0, 34, -90)
end

---------------------------------------------------------------------------------------------
-- Fundos: piscina, jardim e tênis

local function piscina(o: Kit.Obra)
	local x0, x1, z0, z1 = PISCINA[1], PISCINA[2], PISCINA[3], PISCINA[4]
	-- deck em volta, com o furo da piscina: pedra clara perto da água, madeira em volta
	o:laje("Deck", -53, 64.5, 21.5, 71, -0.9, 0.1, MADEIRA, { { x0, x1, z0, z1 } }, TABUA)
	o:laje("Pedra", x0 - 5, x1 + 5, z0 - 3, z1 + 3, 0, 0.16, BRANCO, { { x0, x1, z0, z1 } }, Mat.plaza)
	-- casco e borda
	o:caixa("FundoDaPiscina", x0 - 1, x1 + 1, FUNDURA - 1, FUNDURA, z0 - 1, z1 + 1, AZULEJO)
	for _, z in { z0 - 1, z1 } do
		o:caixa("Casco", x0 - 1, x1 + 1, FUNDURA, -0.9, z, z + 1, AZULEJO)
	end
	for _, x in { x0 - 1, x1 } do
		o:caixa("Casco", x, x + 1, FUNDURA, -0.9, z0, z1, AZULEJO)
	end
	for _, z in { { z0 - 1, z0 }, { z1, z1 + 1 } } do
		o:enfeite("Borda", x0 - 1, x1 + 1, 0.1, 0.28, z[1], z[2], GRAFITE)
	end
	for _, x in { { x0 - 1, x0 }, { x1, x1 + 1 } } do
		o:enfeite("Borda", x[1], x[2], 0.1, 0.28, z0, z1, GRAFITE)
	end
	-- azulejo até a borda, na frente da madeira do deck
	for _, z in { { z0, z0 + 0.1 }, { z1 - 0.1, z1 } } do
		o:enfeite("Azulejo", x0, x1, -1.4, 0.26, z[1], z[2], AZULEJO)
	end
	for _, x in { { x0, x0 + 0.1 }, { x1 - 0.1, x1 } } do
		o:enfeite("Azulejo", x[1], x[2], -1.4, 0.26, z0 + 0.1, z1 - 0.1, AZULEJO)
	end
	-- raias no fundo e escada larga na ponta leste
	for _, z in { 42, 48, 54 } do
		o:enfeite("Raia", x0 + 4, x1 - 10, FUNDURA, FUNDURA + 0.05, z - 0.3, z + 0.3, World.azul)
	end
	for i = 0, 4 do
		o:caixa("Degrau", x1 - 1.6 - i * 1.6, x1 - i * 1.6, FUNDURA, -1.1 - i, z0, z1, AZULEJO)
	end
	-- luz de dentro da água, à noite
	local g = o:grupo("LuzDaPiscina")
	for _, x in { -36, -22, -8, 6 } do
		for _, z in { { z0, z0 + 0.12 }, { z1 - 0.12, z1 } } do
			local l = g:enfeite("Lampada", x - 0.7, x + 0.7, -3.4, -2.4, z[1], z[2], World.quartzo)
			PatioPecas.luz(l, 18, 0.8)
		end
	end
	PatioPecas.noite(g)

	-- espreguiçadeiras em pares, com guarda-sóis
	for i = 0, 5 do
		local x = -39 + i * 10.4
		M.espreguicadeira(em(o, x - 1.9, 0.1, 66.6), World.quartzo)
		M.espreguicadeira(em(o, x + 1.9, 0.1, 66.6), World.quartzo)
		if i % 2 == 0 then
			M.guardaSol(em(o, x + 5.2, 0.1, 67), DESTAQUE, World.quartzo)
		end
	end
	for i = 0, 2 do
		local x = -40 + i * 11
		M.espreguicadeira(em(o, x, 0.1, 29.4, 180), World.quartzo)
		M.espreguicadeira(em(o, x + 3.8, 0.1, 29.4, 180), World.quartzo)
	end
	for _, p in { { -49.6, 25 }, { 31, 67 }, { 60.6, 67 }, { 60.6, 25.4 }, { 31, 26 } } do
		M.jardineira(em(o, p[1], 0.1, p[2], p[1]), 5, 11, 6.4)
	end
	-- cadeira do salva-vidas
	local s = em(o, -49.6, 0.16, 48, -90)
	for _, x in { -1.4, 1.4 } do
		for _, z in { -1.2, 1.2 } do
			s:caixa("Pe", x - 0.15, x + 0.15, 0, 5.6, z - 0.15, z + 0.15, GRAFITE)
		end
	end
	s:caixa("Assento", -1.6, 1.6, 5.6, 5.9, -1.4, 1.4, World.branco)
	s:caixa("Assento", -1.6, 1.6, 5.9, 8.6, 1.1, 1.4, World.vermelho)
	s:enfeite("Boia", -1, 1, 3, 4.6, -1.5, -1.35, World.vermelho)
	s:ponto("piscina", 0, 3, -3.2, 0)

	-- banheira de hidromassagem quadrada, num degrau
	local h = em(o, 40.6, 0.1, 35)
	h:caixa("Hidro", -6, 6, 0, 1.6, -6, 6, GRAFITE, MARMORE)
	for _, k in { -1, 1 } do
		local a, b = lados(k, 4.8, 6)
		h:enfeite("Borda", a, b, 1.6, 2.3, -6, 6, BRANCO)
		h:enfeite("Borda", -4.8, 4.8, 1.6, 2.3, a, b, BRANCO)
	end
	local agua = h:enfeite("Agua", -4.8, 4.8, 1.6, 2.1, -4.8, 4.8, World.azulClaro, Mat.glass)
	agua.Transparency = 0.35
	for i = 0, 5 do
		local t = i * math.pi / 3
		h:coluna("Bolhas", math.cos(t) * 2.8, math.sin(t) * 2.8, 2.1, 2.2, 1.2, World.branco, false)
	end
	h:caixa("Degrau", -3, 3, 0, 0.8, 6, 8, GRAFITE)

	-- bar da piscina: pavilhão reto de grafite e madeira
	local b = em(o, 48, 0.1, 55, 90)
	M.balcaoDeBar(b, 14, 5, MADEIRA, BRANCO)
	M.garrafas(em(b, 0, 0, 6.6), 11, 6.8)
	for _, x in { -8.4, 8.4 } do
		for _, z in { -3.4, 7.6 } do
			b:caixa("Pilar", x - 0.3, x + 0.3, 0, 10, z - 0.3, z + 0.3, GRAFITE)
		end
	end
	b:caixa("Cobertura", -9.4, 9.4, 10, 10.9, -5.4, 8.6, BRANCO)
	b:enfeite("Forro", -9, 9, 9.85, 10, -5, 8.2, MADEIRA, TABUA)
	b:letreiro("BAR DA PISCINA", 0, 9, -3.6, 11, 1.4, GRAFITE, World.quartzo)
	b:ponto("bar_da_piscina", 0, 3, -5.2, 180)
	local q = b:grupo("LuzDoBar")
	PatioPecas.luz(q:enfeite("Lampada", -4, 4, 9.6, 9.85, 1.8, 2.2, World.betula), 20, 0.6)
	PatioPecas.noite(q)

	for _, p in
		{ { -51, 36, -90 }, { -51, 60, -90 }, { 27, 36, 90 }, { 27, 62, 90 }, { 2, 23.4, 180 }, { -34, 23.4, 180 } }
	do
		poste(o, p[1], 0.1, p[2], p[3])
	end
end

-- Jardim dos fundos: caminhos do portão da Rua do Comércio até a piscina, os eventos e o tênis.
local function jardimDosFundos(o: Kit.Obra)
	piso(o, -53, -4.4, 71, 79)
	piso(o, -33, -27, 79, 130.8)
	piso(o, -27, -4.2, 93, 99, 0.07)
	gramado(o, -53.2, -33.2, 79.2, 127.6)
	gramado(o, -26.8, -5, 79.2, 92.8)
	gramado(o, -26.8, -5, 99.2, 127.6)
	for i, p in { { -46, 87 }, { -46, 103 }, { -46, 119 }, { -20, 86 }, { -11, 86 }, { -18, 107 }, { -18, 119 } } do
		Moveis.arvore(em(o, p[1], 0.3, p[2], i * 47), 15 + i % 2 * 2, 8.6)
	end
	-- fontes baixas ao longo do caminho e bancos
	for i = 0, 2 do
		local z = 87 + i * 16
		Moveis.bancoDePraca(em(o, -35.4, 0.42, z, -90))
		poste(o, -34.4, 0.42, z + 7, -90)
	end
	for i, z in { 104, 111, 118 } do
		local h = 2 + i % 2 * 0.5
		o:caixa("Canteiro", -25.4, -22.4, 0.3, 1.5, z - 2.6, z + 2.6, BRANCO)
		o:enfeite("Folhagem", -25.1, -22.7, 1.5, 1.5 + h * 0.6, z - 2.3, z + 2.3, M.VERDES[i], GRAMA)
	end
	o:ponto("jardim_do_hotel", -30, 3.2, 110, 0)
end

-- Quadra de tênis de piso duro, cercada por tela, com as medidas de verdade na escala do jogo.
local function tenis(o: Kit.Obra)
	local x0, x1, z0, z1 = -4, 92, 73, 119
	local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
	local fora = World.verde:Lerp(World.folha, 0.5)
	local dentro = World.azul:Lerp(World.ciano, 0.25)
	o:caixa("Quadra", x0, x1, -0.9, 0.1, z0, z1, fora)
	local C, D, S, Q = 35, 16, 12, 18.9 -- meia quadra, meia largura (duplas), simples e saque
	o:enfeite("Piso", cx - C, cx + C, 0.1, 0.13, cz - D, cz + D, dentro)
	local function risco(a: number, b: number, c: number, d: number)
		o:enfeite("Linha", cx + a, cx + b, 0.13, 0.17, cz + c, cz + d, World.branco)
	end
	for _, s in { -1, 1 } do
		local a, b = lados(s, C - 0.35, C)
		risco(a, b, -D, D) -- linha de base
		a, b = lados(s, D - 0.3, D)
		risco(-C, C, a, b) -- duplas
		a, b = lados(s, S - 0.3, S)
		risco(-C, C, a, b) -- simples
		a, b = lados(s, Q - 0.3, Q)
		risco(a, b, -S + 0.3, S - 0.3) -- saque
		a, b = lados(s, C - 1.6, C - 0.35)
		risco(a, b, -0.15, 0.15) -- marca do meio
	end
	risco(-Q + 0.3, Q - 0.3, -0.15, 0.15)

	-- rede
	for _, s in { -1, 1 } do
		o:coluna("Poste", cx, cz + s * (D + 1.6), 0.1, 3.5, 0.5, GRAFITE)
	end
	local rede = o:caixa("Rede", cx - 0.06, cx + 0.06, 0.2, 3, cz - D - 1.6, cz + D + 1.6, World.preto)
	rede.Transparency = 0.55
	o:enfeite("Fita", cx - 0.12, cx + 0.12, 2.9, 3.25, cz - D - 1.6, cz + D + 1.6, World.branco)
	o:enfeite("Fita", cx - 0.12, cx + 0.12, 0.15, 3, cz - 0.2, cz + 0.2, World.branco)

	-- tela de 10 studs em volta, com portão no lado do jardim
	local porta = { 94, 98 }
	local function tela(xa: number, xb: number, za: number, zb: number)
		local t = o:caixa("Tela", xa - 0.05, xb + 0.05, 0.1, 10, za - 0.05, zb + 0.05, GRAFITE)
		t.Transparency = 0.72
		for _, y in { 0.2, 5, 9.8 } do
			o:enfeite("Trilho", xa - 0.12, xb + 0.12, y, y + 0.25, za - 0.12, zb + 0.12, GRAFITE)
		end
	end
	tela(x0, x1, z0, z0)
	tela(x0, x1, z1, z1)
	tela(x1, x1, z0, z1)
	tela(x0, x0, z0, porta[1])
	tela(x0, x0, porta[2], z1)
	o:enfeite("Trilho", x0 - 0.12, x0 + 0.12, 8.6, 8.9, porta[1], porta[2], GRAFITE)
	for i = 0, 8 do
		local x = x0 + (x1 - x0) * i / 8
		for _, z in { z0, z1 } do
			o:caixa("Mourao", x - 0.2, x + 0.2, 0, 10.2, z - 0.2, z + 0.2, GRAFITE)
		end
	end
	for _, z in { 83, porta[1], porta[2], 109 } do
		o:caixa("Mourao", x0 - 0.2, x0 + 0.2, 0, 10.2, z - 0.2, z + 0.2, GRAFITE)
		o:caixa("Mourao", x1 - 0.2, x1 + 0.2, 0, 10.2, z - 0.2, z + 0.2, GRAFITE)
	end
	em(o, x0, 7.4, 88.6, 90):letreiro("TÊNIS", 0, 0, -0.2, 6, 1.6, DESTAQUE, World.quartzo)

	-- cadeira do juiz, bancos dos jogadores e bolas
	local j = em(o, cx, 0.1, cz - D - 4.4, 180)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			j:caixa("Pe", x - 0.12, x + 0.12, 0, 5, z - 0.12, z + 0.12, World.branco)
		end
	end
	j:caixa("Assento", -1.3, 1.3, 5, 5.3, -1.2, 1.2, World.verde)
	j:caixa("Assento", -1.3, 1.3, 5.3, 7.8, 1, 1.2, World.verde)
	for i = 1, 3 do
		j:enfeite("Degrau", -1, 1, i * 1.3 - 0.1, i * 1.3 + 0.1, -1.3, -1, World.branco)
	end
	for _, s in { -1, 1 } do
		Moveis.bancoDePraca(em(o, cx + s * 9, 0.1, z0 + 2.2, 180))
		o:caixa("CestoDeBolas", cx + s * 14 - 0.6, cx + s * 14 + 0.6, 0.1, 2.2, z0 + 1.6, z0 + 2.8, METAL)
		for i = 0, 2 do
			local bola = Pecas.nova(
				o.pai,
				"Bola",
				Vector3.one * 0.5,
				o.cf * CFrame.new(cx + s * (22 + i * 3.1), 0.38, cz + s * (6 - i * 5)),
				World.lima,
				Mat.built,
				false
			)
			bola.Shape = Enum.PartType.Ball
		end
		o:ponto("tenis", cx + s * 30, 3.1, cz, -90 * s)
	end
	-- refletores
	for _, x in { cx - 24, cx + 24 } do
		for _, z in { z0 + 0.9, z1 - 0.9 } do
			poste(o, x, 0.1, z, if z < cz then 180 else 0, 16)
		end
	end

	-- gramado em volta da quadra, dentro da curva do muro
	gramado(o, -4, 74, 120, 127.6)
	gramado(o, 93, 112.4, 73, 92)
	gramado(o, 93, 103, 92.4, 107)
	Moveis.arvore(em(o, 104, 0.3, 82, 20), 15, 8)
	Moveis.arvore(em(o, 98, 0.3, 100, 70), 14, 7)
end

function Patio.construir(o: Kit.Obra, nome: string)
	chao(o:grupo("Chao"))
	muro(o:grupo("MuroVerde"))
	frente(o:grupo("Frente"), nome)
	jardins(o:grupo("Jardins"))
	rampa(o:grupo("Rampa"))
	leste(o:grupo("Leste"))
	oeste(o:grupo("Oeste"))
	piscina(o:grupo("Piscina"))
	jardimDosFundos(o:grupo("JardimDosFundos"))
	tenis(o:grupo("Tenis"))
end

return Patio
