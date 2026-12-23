--!strict
-- O lado de fora do Hotel (VOX-29): embarque coberto e jardim na frente, estacionamento de
-- visitantes e rampa da garagem a leste, varanda do restaurante a oeste e, nos fundos,
-- piscina, jardim de cerimônias e vôlei de areia. Coordenadas da obra do Hotel (ver
-- Hotel.luau); o chão fica em y = 0.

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
local AZULEJO = World.azulClaro:Lerp(World.branco, 0.45)
local FLORES = { World.branco, World.vermelho, World.amarelo }

local Patio = {}

local em, lados = P.em, P.lados
local gramado, cerca, asfalto = PatioPecas.gramado, PatioPecas.cerca, PatioPecas.asfalto
local linha, entrada = PatioPecas.linha, PatioPecas.entrada
local OURO, VINHO, BRANCO, CREME = M.OURO, M.VINHO, M.BRANCO, M.CREME

-- Piscina: { x0, x1, z0, z1 } da água. BURACO e AGUA vão para o terreno (Predios.gerar): a
-- água de verdade passa por baixo do deck, que esconde a borda dela.
local PISCINA = { -44, 20, 36, 60 }
local FUNDURA = -6
Patio.BURACO = { PISCINA[1] - 7, PISCINA[2] + 7, FUNDURA - 4, -0.6, PISCINA[3] - 7, PISCINA[4] + 7 }
Patio.AGUA = { PISCINA[1] - 3, PISCINA[2] + 3, FUNDURA - 2, -1.2, PISCINA[3] - 3, PISCINA[4] + 3 }

local RAMPA = { 64.5, 109, -14, 4 } -- x da boca da garagem até o alto; z da pista

local function seta(o: Kit.Obra, x: number, z: number, graus: number)
	local s = em(o, x, 0.05, z, graus)
	s:enfeite("Seta", -0.2, 0.2, 0, 0.04, -2.2, 2.2, World.branco)
	for _, d in { -1, 1 } do
		s:barra("Seta", Vector3.new(0, 0.02, -2.4), Vector3.new(d * 1.5, 0.02, -0.6), 0.4, 0.05, World.branco)
	end
end

-- Calçada entre o lote e a calçada da rua, em volta de tudo (menos os fundos).
local function beiradas(o: Kit.Obra)
	local function lado(x0: number, x1: number, z0: number, z1: number)
		o:caixa("Calcada", x0, x1, -1, 0, z0, z1, World.cinzaClaro, Mat.sidewalk)
	end
	lado(-120.5, 118, -75, -71)
	lado(-120.5, -115, -71, 71)
	lado(115, 118, -71, 71)
end

-- Vaga pintada no chão. Com um carro parado (só enfeite), ela não vira ponto do jogo.
local function vagaDeCarro(o: Kit.Obra, x: number, z0: number, z1: number, tipo: string, graus: number, carro: Color3?)
	linha(o, x - 5.1, x - 4.9, z0, z1)
	linha(o, x + 4.9, x + 5.1, z0, z1)
	if carro then
		M.carro(em(o, x, 0.03, (z0 + z1) / 2, graus), carro)
	else
		o:ponto(tipo, x, 1, (z0 + z1) / 2, graus)
	end
end

local function frente(o: Kit.Obra, nome: string)
	-- pista do embarque: entra a leste ou a oeste e passa na porta
	for _, s in { -1, 1 } do
		local a, b = lados(s, 33.5, 46.5)
		asfalto(o, a, b, -71, -55)
		entrada(em(o, s * 40, 0, -71), 6.5, 12.5)
	end
	asfalto(o, -46.5, 112, -55, -41)
	seta(o, -26, -48, 90)
	seta(o, 26, -48, 90)
	seta(o, 56, -48, 90)
	for i = 0, 5 do
		linha(o, -4.6 + i * 1.7, -3.7 + i * 1.7, -54.4, -41.6)
	end

	-- calçada da porta
	o:caixa("Calcada", -64.5, 66, -1, 0.25, -41, -31.5, World.cinzaClaro, Mat.sidewalk)
	o:caixa("Patamar", -18, 18, -1, 1, -37.4, -31.5, BRANCO, MARMORE)
	Pecas.cunha(o.pai, "Rampa", Vector3.new(36, 1, 3.4), o.cf * CFrame.new(0, 0.51, -39.1), BRANCO, Mat.sidewalk, true)
	o:enfeite("Tapete", -4.4, 4.4, 1, 1.08, -37.2, -31.6, VINHO, Enum.Material.Fabric)

	-- cobertura do embarque
	local c = o:grupo("Embarque")
	c:caixa("Cobertura", -20, 20, 13, 14.6, -58, -31.5, CREME)
	c:enfeite("Forro", -19.6, 19.6, 12.8, 13, -57.6, -31.6, World.carvalho, TABUA)
	c:enfeite("Friso", -20.3, 20.3, 14.2, 14.8, -58.3, -31.5, OURO)
	c:enfeite("Friso", -20.3, 20.3, 12.8, 13.1, -58.3, -58, OURO)
	for _, s in { -1, 1 } do
		for _, z in { -57, -39.4 } do
			c:caixa("Coluna", s * 18 - 0.9, s * 18 + 0.9, 0, 12.8, z - 0.9, z + 0.9, BRANCO, MARMORE)
			c:enfeite("Base", s * 18 - 1.2, s * 18 + 1.2, 0, 1.2, z - 1.2, z + 1.2, OURO)
		end
		Moveis.planta(em(c, s * 14.6, 1, -33.4), 7)
	end
	local letras = c:letreiro(nome, 0, 16.6, -57.6, 30, 3.4, VINHO, World.betula)
	for _, g in letras:GetChildren() do
		if g:IsA("SurfaceGui") then
			g.PixelsPerStud = 24
		end
	end
	local g = c:grupo("LuzDoEmbarque")
	for _, x in { -12, 0, 12 } do
		for _, z in { -52, -43 } do
			PatioPecas.luz(g:enfeite("Lampada", x - 1.6, x + 1.6, 12.6, 12.8, z - 0.6, z + 0.6, World.betula), 18, 0.3)
		end
	end
	PatioPecas.noite(g)

	-- manobrista
	local m = em(o, 24, 0.25, -37.4)
	m:caixa("Pulpito", -1.2, 1.2, 0, 3.6, -0.7, 0.7, M.MADEIRA)
	m:enfeite("Pulpito", -1.4, 1.4, 3.6, 3.8, -0.9, 0.9, OURO)
	m:letreiro("MANOBRISTA", 0, 2.4, -0.7, 2.2, 0.8, VINHO, World.quartzo)
	m:ponto("manobrista", 0, 3, -2.4, 180)
	M.carrinhoDeMalas(em(o, 29, 0.25, -34.2, 90))
	for _, x in { -52, -32, 36, 52 } do
		Moveis.canteiro(em(o, x, 0.25, -33.2), 9, 2.4, FLORES)
	end

	-- jardim: praça com fonte no meio e palmeiras dos lados
	o:caixa("Praca", -13, 13, -1, 0.06, -71, -55, BRANCO, Mat.plaza)
	Moveis.fonte(em(o, 0, 0.06, -63.6), 10)
	for _, s in { -1, 1 } do
		local a, b = lados(s, 13.2, 33.3)
		gramado(o, a, b, -70.8, -55.2)
		a, b = lados(s, 14, 32.6)
		cerca(o, a, b, -70.2, -69)
		M.palmeira(em(o, s * 18, 0.3, -62.4), 17, s * 40)
		M.palmeira(em(o, s * 28.6, 0.3, -63.4), 20, s * 130)
		Moveis.canteiro(em(o, s * 23, 0.3, -58), 12, 2.6, FLORES)
		Moveis.poste(em(o, s * 14.8, 0.3, -56.6), 10)
	end
	-- totem na esquina oeste
	local t = em(o, -56, 0.3, -64)
	t:caixa("Totem", -4, 4, 0, 13, -0.6, 0.6, CREME)
	t:enfeite("Totem", -4.3, 4.3, 13, 13.5, -0.9, 0.9, OURO)
	t:enfeite("Totem", -4.3, 4.3, 0, 1, -0.9, 0.9, OURO)
	for i, l in { { nome, VINHO }, { "◀ RECEPÇÃO", World.cinza }, { "◀ GARAGEM", World.cinza } } :: { { any } } do
		t:letreiro(l[1], 0, 12.6 - i * 2.4, -0.4, 7.2, 1.8, l[2], World.quartzo)
	end
end

local function estacionamento(o: Kit.Obra)
	-- vagas de visitantes, dos dois lados da pista
	asfalto(o, 50, 112, -71, -55)
	asfalto(o, 68, 112, -41, -24)
	local naFrente = { [1] = World.branco, [4] = World.azul } :: { [number]: Color3 }
	for i = 0, 5 do
		vagaDeCarro(o, 56 + i * 10, -70, -55.6, "vaga", 0, naFrente[i])
		o:caixa("Batente", 53.4 + i * 10, 58.6 + i * 10, 0, 0.5, -69.8, -69.2, World.amarelo)
	end
	for i = 0, 3 do
		local x = 74 + i * 10
		vagaDeCarro(
			o,
			x,
			-40.4,
			-25.4,
			if i == 0 then "vaga_reservada" else "vaga",
			180,
			if i == 2 then World.vermelho else nil
		)
		o:caixa("Batente", x - 2.6, x + 2.6, 0, 0.5, -26.2, -25.6, World.amarelo)
	end
	o:enfeite("Reservada", 69.2, 78.8, 0.03, 0.05, -40.4, -25.4, World.azulClaro)
	gramado(o, 47, 49.8, -70.8, -55.2)
	Moveis.poste(em(o, 48.4, 0.3, -58), 11)
	gramado(o, 112.2, 114.8, -70.8, -17)
	cerca(o, 113, 114.2, -70, -18)
	-- faixa verde entre as vagas e a rampa
	gramado(o, 66.2, 112, -23.8, -16.6)
	for i = 0, 3 do
		M.palmeira(em(o, 71 + i * 12, 0.3, -20.4), 14 + i % 2 * 2, i * 75)
	end
end

local function rampa(o: Kit.Obra)
	local x0, x1, z0, z1 = RAMPA[1], RAMPA[2], RAMPA[3], RAMPA[4]
	local fundo = -12
	local cinza = World.pedra:Lerp(World.branco, 0.4)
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
		o:caixa("Muro", x0, x1 + 2, fundo - 1, 1.1, z, z + 1.3, cinza)
		o:enfeite("Muro", x0, x1 + 2, 1.1, 1.4, z - 0.1, z + 1.4, BRANCO)
		o:guarda("x", z + 0.65, x0 + 0.4, x1 + 1.6, 1.4, OURO)
	end
	-- faixa do meio, na inclinação da rampa
	for i = 0, 5 do
		local a, b = 0.06 + i * 0.16, 0.14 + i * 0.16
		local function p(t: number): Vector3
			return Vector3.new(x0 + (x1 - x0) * t, fundo * (1 - t) + 0.06, (z0 + z1) / 2)
		end
		o:barra("Linha", p(a), p(b), 0.35, 0.06, World.amarelo)
	end
	-- pórtico com a altura máxima e a cancela aberta
	local g = em(o, 112.4, 0, -5, -90)
	for _, s in { -1, 1 } do
		g:caixa("Portico", s * 9.8 - 0.5, s * 9.8 + 0.5, 0, 12, -0.5, 0.5, CREME)
	end
	g:caixa("Portico", -10.3, 10.3, 11, 13.4, -0.6, 0.6, VINHO)
	g:letreiro("GARAGEM DO HOTEL", 0, 12.2, -0.6, 17, 1.9, VINHO, World.quartzo)
	g:caixa("Cancela", 8, 9.2, 0, 3.6, 1, 2.2, World.amarelo)
	g:barra("Haste", Vector3.new(8.6, 3.2, 1.6), Vector3.new(8, 11, 1.6), 0.4, 0.4, World.branco)
	g:ponto("entrada_da_garagem", 0, 3, 3.6, 0)
	-- luz da boca
	local l = o:grupo("LuzDaRampa")
	for _, x in { 74, 90, 106 } do
		for _, z in { z0 - 0.05, z1 + 0.05 } do
			local y = fundo * (1 - (x - x0) / (x1 - x0)) + 4
			if y < 0.8 then
				local p = l:enfeite("Lampada", x - 0.8, x + 0.8, y, y + 0.5, z - 0.12, z + 0.12, World.betula)
				PatioPecas.luz(p, 16, 0.5)
			end
		end
	end
	PatioPecas.noite(l)
end

local function oeste(o: Kit.Obra)
	-- varanda do restaurante
	o:caixa("Varanda", -84, -64.5, -1, 1, -28, 18, World.carvalho, TABUA)
	for _, z in { -28, 18 } do
		o:guarda("x", z + (if z < 0 then 0.4 else -0.4), -83.6, -64.9, 1, OURO)
	end
	o:guarda("z", -83.6, -27.6, -9, 1, OURO)
	o:guarda("z", -83.6, -1, 17.6, 1, OURO)
	Pecas.cunha(
		o.pai,
		"Rampa",
		Vector3.new(8, 1, 4),
		o.cf * CFrame.new(-86, 0.5, -5) * CFrame.Angles(0, math.pi / 2, 0),
		World.cinzaClaro,
		Mat.sidewalk,
		true
	)
	for i, z in { -21, -13.4, 4.4, 12 } do
		local x = if i % 2 == 0 then -70.6 else -77.4
		M.mesaPosta(em(o, x, 1, z, 45), CREME)
		M.guardaSol(em(o, x, 3.6, z), VINHO, World.quartzo)
	end
	-- caminho da rua até a varanda e jardim em volta
	o:caixa("Caminho", -115, -87.9, -1, 0.06, -8.4, -1.6, BRANCO, Mat.plaza)
	gramado(o, -114.8, -47, -70.8, -41.2)
	gramado(o, -114.8, -64.8, -41, -28.2)
	gramado(o, -114.8, -84.2, -28, -8.6)
	gramado(o, -114.8, -84.2, -1.4, 18.2)
	cerca(o, -114.2, -113, -70, -9.4)
	cerca(o, -114.2, -113, -0.6, 17.4)
	cerca(o, -112.6, -47.8, -70.2, -69)
	for i, p in
		{
			{ -104, -60 },
			{ -88, -50 },
			{ -72, -60 },
			{ -104, -38 },
			{ -76, -36 },
			{ -104, -18 },
			{ -94, 10 },
			{ -106, 6 },
		}
	do
		if i % 3 == 0 then
			Moveis.arvore(em(o, p[1], 0.3, p[2], i * 40), 15, 9)
		else
			M.palmeira(em(o, p[1], 0.3, p[2]), 15 + i % 3 * 2.5, i * 65)
		end
	end
	Moveis.canteiro(em(o, -90, 0.3, -11.4), 11, 3, FLORES)
	Moveis.canteiro(em(o, -90, 0.3, 1.4), 11, 3, FLORES)
	Moveis.bancoDePraca(em(o, -100, 0.3, -11))
	for _, z in { -10.4, 0.4 } do
		Moveis.poste(em(o, -108, 0.3, z), 10)
	end
end

local function piscina(o: Kit.Obra)
	local x0, x1, z0, z1 = PISCINA[1], PISCINA[2], PISCINA[3], PISCINA[4]
	-- deck em volta, com o furo da piscina
	o:laje("Deck", -64.5, 64.5, 21.5, 70, -0.9, 0.1, World.carvalho, { { x0, x1, z0, z1 } }, TABUA)
	-- casco e borda de pedra clara
	o:caixa("FundoDaPiscina", x0 - 1, x1 + 1, FUNDURA - 1, FUNDURA, z0 - 1, z1 + 1, AZULEJO)
	for _, z in { z0 - 1, z1 } do
		o:caixa("Casco", x0 - 1, x1 + 1, FUNDURA, -0.9, z, z + 1, AZULEJO)
	end
	for _, x in { x0 - 1, x1 } do
		o:caixa("Casco", x, x + 1, FUNDURA, -0.9, z0, z1, AZULEJO)
	end
	for _, z in { { z0 - 1.8, z0 }, { z1, z1 + 1.8 } } do
		o:enfeite("Borda", x0 - 1.8, x1 + 1.8, 0.1, 0.26, z[1], z[2], BRANCO)
	end
	for _, x in { { x0 - 1.8, x0 }, { x1, x1 + 1.8 } } do
		o:enfeite("Borda", x[1], x[2], 0.1, 0.26, z0, z1, BRANCO)
	end
	-- azulejo até a borda, na frente da madeira do deck
	for _, z in { { z0, z0 + 0.1 }, { z1 - 0.1, z1 } } do
		o:enfeite("Azulejo", x0, x1, -1.4, 0.24, z[1], z[2], AZULEJO)
	end
	for _, x in { { x0, x0 + 0.1 }, { x1 - 0.1, x1 } } do
		o:enfeite("Azulejo", x[1], x[2], -1.4, 0.24, z0 + 0.1, z1 - 0.1, AZULEJO)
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

	-- espreguiçadeiras e guarda-sóis
	for i = 0, 6 do
		local x = -41 + i * 9.4
		local toalha = if i % 2 == 0 then VINHO else World.ciano
		M.espreguicadeira(em(o, x - 1.9, 0.1, 65.4), toalha)
		M.espreguicadeira(em(o, x + 1.9, 0.1, 65.4), toalha)
		if i % 2 == 0 then
			M.guardaSol(em(o, x + 4.7, 0.1, 66), VINHO, World.quartzo)
		end
	end
	for i = 0, 2 do
		local x = -38 + i * 12
		M.espreguicadeira(em(o, x, 0.1, 30.4, 180), World.quartzo)
		M.espreguicadeira(em(o, x + 3.8, 0.1, 30.4, 180), World.quartzo)
	end
	for _, p in { { -58, 26 }, { -58, 66 }, { 27, 66 }, { 61, 66 }, { 61, 26 } } do
		M.vasoDePalmeira(em(o, p[1], 0.1, p[2]), p[1] * 7)
	end
	-- cadeira do salva-vidas
	local s = em(o, -50.6, 0.1, 48, -90)
	for _, x in { -1.4, 1.4 } do
		for _, z in { -1.2, 1.2 } do
			s:caixa("Pe", x - 0.15, x + 0.15, 0, 5.6, z - 0.15, z + 0.15, World.branco)
		end
	end
	s:caixa("Assento", -1.6, 1.6, 5.6, 5.9, -1.4, 1.4, World.branco)
	s:caixa("Assento", -1.6, 1.6, 5.9, 8.6, 1.1, 1.4, World.vermelho)
	s:enfeite("Boia", -1, 1, 3, 4.6, -1.5, -1.35, World.vermelho)
	s:ponto("piscina", 0, 3, -3.2, 0)

	-- banheira de hidromassagem, num degrau
	local h = em(o, 34, 0.1, 33)
	h:coluna("Hidro", 0, 0, 0, 1.6, 13, World.carvalho)
	P.anel(h, 4.9, 1.6, 0.9, 1.1, 16, BRANCO)
	local agua = h:coluna("Agua", 0, 0, 1.6, 2.2, 9, World.azulClaro, false)
	agua.Material = Mat.glass
	agua.Transparency = 0.35
	for i = 0, 5 do
		local t = i * math.pi / 3
		h:coluna("Bolhas", math.cos(t) * 2.6, math.sin(t) * 2.6, 2.2, 2.3, 1.2, World.branco, false)
	end
	h:caixa("Degrau", -2.4, 2.4, 0, 0.8, 6, 8, World.carvalho)

	-- bar da piscina: quiosque com telhado de palha
	local b = em(o, 46, 0.1, 54, 90)
	M.balcaoDeBar(b, 14, 5, World.carvalho, World.betula)
	M.garrafas(em(b, 0, 0, 6.6), 11, 6.8)
	for _, x in { -7.6, 7.6 } do
		for _, z in { -1.6, 7.6 } do
			b:caixa("Pilar", x - 0.35, x + 0.35, 0, 9, z - 0.35, z + 0.35, World.abeto)
		end
	end
	for _, l in { { 180, -1.1 }, { 0, 7.1 } } do
		-- duas águas, encontrando no meio
		Pecas.cunha(
			b.pai,
			"Telhado",
			Vector3.new(20, 4, 7),
			b.cf * CFrame.new(0, 11, 3 + (if l[1] == 0 then 3.5 else -3.5)) * CFrame.Angles(0, math.rad(l[1] + 180), 0),
			World.betula:Lerp(World.carvalho, 0.3),
			Enum.Material.WoodPlanks,
			true
		)
	end
	b:letreiro("BAR DA PISCINA", 0, 8.1, -1.9, 11, 1.4, VINHO, World.quartzo)
	b:ponto("bar_da_piscina", 0, 3, -5, 180)
	local q = b:grupo("LuzDoQuiosque")
	PatioPecas.luz(q:enfeite("Lampada", -3, 3, 8.7, 8.95, 2, 2.6, World.betula), 20, 0.6)
	PatioPecas.noite(q)

	for _, p in { { -58, 36 }, { -58, 56 }, { 25.4, 40 }, { 25.4, 58 }, { 0, 25 }, { -30, 25 }, { 56, 38 } } do
		Moveis.poste(em(o, p[1], 0.1, p[2]), 10)
	end
end

-- Jardim de cerimônias (casamentos e festas): caramanchão, corredor e bancos.
local function cerimonias(o: Kit.Obra)
	gramado(o, -114.8, -64.7, 18.4, 70)
	local c = em(o, -90, 0.42, 59)
	c:caixa("Palco", -7, 7, 0, 0.8, -6, 5, BRANCO, MARMORE)
	c:caixa("Degrau", -3.5, 3.5, 0, 0.4, -7.2, -6, BRANCO, MARMORE)
	for _, x in { -5.8, 5.8 } do
		for _, z in { -4.8, 3.8 } do
			c:caixa("Coluna", x - 0.45, x + 0.45, 0.8, 11, z - 0.45, z + 0.45, World.branco)
			for i = 0, 3 do
				local cor = if i % 2 == 0 then World.rosa else World.branco
				c:enfeite("Flores", x - 0.75, x + 0.75, 2.4 + i * 2.3, 3.5 + i * 2.3, z - 0.75, z + 0.75, cor)
			end
		end
	end
	for _, z in { -4.8, 3.8 } do
		c:caixa("Viga", -7, 7, 11, 11.7, z - 0.4, z + 0.4, World.branco)
	end
	for i = 0, 6 do
		local x = -6.3 + i * 2.1
		c:enfeite("Ripa", x - 0.2, x + 0.2, 11.7, 12.2, -6.4, 5.4, World.branco)
		c:enfeite("Folhagem", x - 0.8, x + 0.8, 12.1, 12.8, -5, 4, World.folha, Enum.Material.Grass)
	end
	c:ponto("cerimonia", 0, 3.8, -1.4, 0)
	o:enfeite("Corredor", -92, -88, 0.42, 0.5, 22, 51.6, World.quartzo, Enum.Material.Fabric)
	for i = 0, 3 do
		local z = 28 + i * 5.6
		for _, s in { -1, 1 } do
			for _, d in { 5.6, 12 } do
				Moveis.bancoDePraca(em(o, -90 + s * d, 0.42, z, 180))
			end
			o:enfeite("Laco", -90 + s * 2.4 - 0.3, -90 + s * 2.4 + 0.3, 0.42, 2.4, z - 0.3, z + 0.3, World.rosa)
		end
	end
	for i, p in { { -110, 24 }, { -110, 44 }, { -110, 64 }, { -69, 26 }, { -69, 46 }, { -69, 64 } } do
		Moveis.arvore(em(o, p[1], 0.3, p[2], i * 53), 14 + i % 2 * 2, 8)
	end
	local g = o:grupo("LuzDoJardim")
	for _, s in { -1, 1 } do
		for _, z in { 25, 47 } do
			g:enfeite(
				"Balizador",
				-90 + s * 16.6 - 0.25,
				-90 + s * 16.6 + 0.25,
				0.4,
				3,
				z - 0.25,
				z + 0.25,
				World.preto
			)
			local l =
				g:enfeite("Lampada", -90 + s * 16.6 - 0.3, -90 + s * 16.6 + 0.3, 3, 3.6, z - 0.3, z + 0.3, World.betula)
			PatioPecas.luz(l, 18, 0.7)
		end
	end
	PatioPecas.luz(g:enfeite("Lampada", -91.6, -88.4, 11, 11.3, 58, 58.6, World.betula), 20, 0.7)
	PatioPecas.noite(g)
end

local function volei(o: Kit.Obra)
	gramado(o, 64.7, 114.8, 5.6, 70)
	local a = World.arenito
	o:caixa("Areia", 74, 106, -0.5, 0.5, 14, 64, a, Enum.Material.Sand)
	for _, r in { { 73.4, 74, 13.4, 64.6 }, { 106, 106.6, 13.4, 64.6 }, { 74, 106, 13.4, 14 }, { 74, 106, 64, 64.6 } } do
		o:caixa("Moldura", r[1], r[2], 0, 0.7, r[3], r[4], World.abeto)
	end
	for _, r in { { 78, 78.3, 19, 59 }, { 101.7, 102, 19, 59 }, { 78, 102, 19, 19.3 }, { 78, 102, 58.7, 59 } } do
		o:enfeite("Linha", r[1], r[2], 0.5, 0.56, r[3], r[4], World.azul)
	end
	for _, x in { 77, 103 } do
		o:coluna("Poste", x, 39, 0, 8.4, 0.6, World.amarelo)
	end
	o:enfeite("Fita", 77, 103, 7.9, 8.2, 38.93, 39.07, World.branco)
	o:enfeite("Fita", 77, 103, 4.6, 4.8, 38.95, 39.05, World.branco)
	local rede = o:enfeite("Rede", 77, 103, 4.8, 7.9, 38.98, 39.02, World.branco)
	rede.Transparency = 0.65
	o:ponto("volei", 90, 3.5, 27, 180)
	o:ponto("volei", 90, 3.5, 51, 0)
	local bola =
		Pecas.nova(o.pai, "Bola", Vector3.one * 1.5, o.cf * CFrame.new(84, 1.25, 30), World.amarelo, Mat.built, false)
	bola.Shape = Enum.PartType.Ball
	for _, z in { 24, 39, 54 } do
		Moveis.bancoDePraca(em(o, 70, 0.42, z, -90))
	end
	for i, p in { { 110.6, 12 }, { 110.6, 30 }, { 110.6, 48 }, { 110.6, 66 }, { 70, 10 }, { 69.4, 66.6 } } do
		M.palmeira(em(o, p[1], 0.3, p[2]), 14 + i % 3 * 2, i * 60)
	end
	for _, z in { 31, 47 } do
		Moveis.poste(em(o, 70, 0.42, z), 12)
	end
end

-- Muro baixo com cerca-viva nos fundos: separa dos prédios da Rua do Comércio.
local function fundos(o: Kit.Obra)
	o:caixa("Muro", -115, 115, -1, 6, 70, 71, CREME)
	o:enfeite("Muro", -115, 115, 6, 6.4, 69.8, 71, BRANCO)
	for i = 0, 11 do
		local x = -115 + i * 230 / 11
		local a, b = math.max(-115, x - 0.8), math.min(115, x + 0.8)
		o:caixa("Pilar", a, b, -1, 6.8, 69.6, 71, BRANCO)
	end
	cerca(o, -64, 64, 68.6, 69.6)
end

function Patio.construir(o: Kit.Obra, nome: string)
	beiradas(o:grupo("Beiradas"))
	frente(o:grupo("Frente"), nome)
	estacionamento(o:grupo("Estacionamento"))
	rampa(o:grupo("Rampa"))
	oeste(o:grupo("Oeste"))
	piscina(o:grupo("Piscina"))
	cerimonias(o:grupo("Cerimonias"))
	volei(o:grupo("Volei"))
	fundos(o:grupo("Fundos"))
end

return Patio
