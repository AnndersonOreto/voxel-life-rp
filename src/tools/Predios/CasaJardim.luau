--!strict
-- Jardim da casa vigiada (VOX-29): piscina, hidromassagem, academia, telefone vermelho, roda
-- de conversa com fogueira, palco de festa, varanda e a porta que leva à arena das provas.
-- Coordenadas da casa (CasaDoReality), com y = 0 na calçada.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local A = require(script.Parent.AcademiaMoveis)
local E = require(script.Parent.EstudiosPecas)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light
local GRAMA = Enum.Material.Grass
local TABUA = Enum.Material.WoodPlanks

local em, cx = P.em, P.cx

local Jardim = {}

-- a água: { x0, x1, z0, z1 } (EstudiosTerreno.PISCINA, nas coordenadas da casa)
Jardim.PISCINA = { -8, 20, 32, 52 }
Jardim.PORTA = { 25, 31 } -- z da porta para a arena, no muro sul

local MX, Z0, Z1 = 57.5, 22, 65
local MURO = 16
local FUNDURA = -5.5
local BRANCO = World.quartzo
local AZULEJO = World.azulClaro:Lerp(BRANCO, 0.4)
local MADEIRA = World.carvalho

local function chao(o: Kit.Obra)
	local a = Jardim.PISCINA
	local furo = { a[1], a[2], a[3], a[4] }
	o:laje("Gramado", -MX, MX, Z0, Z1, -1.4, 0.1, World.lima, { { -14, 26, 28, 57 } }, GRAMA)
	o:laje("Deck", -14, 26, 28, 57, -1.4, 0.2, MADEIRA, { furo }, TABUA)
	o:laje("Varanda", -MX + 1, MX - 1, Z0, 28.4, 0.1, 0.3, World.arenito, {}, Mat.plaza)
	-- casco da piscina
	o:caixa("FundoDaPiscina", a[1] - 1, a[2] + 1, FUNDURA - 1, FUNDURA, a[3] - 1, a[4] + 1, AZULEJO)
	for _, z in { a[3] - 1, a[4] } do
		o:caixa("Casco", a[1] - 1, a[2] + 1, FUNDURA, 0.1, z, z + 1, AZULEJO)
		o:enfeite("Borda", a[1] - 1, a[2] + 1, 0.2, 0.36, z, z + 1, BRANCO)
	end
	for _, x in { a[1] - 1, a[2] } do
		o:caixa("Casco", x, x + 1, FUNDURA, 0.1, a[3], a[4], AZULEJO)
		o:enfeite("Borda", x, x + 1, 0.2, 0.36, a[3], a[4], BRANCO)
	end
	for i = 0, 3 do
		o:caixa("Degrau", a[2] - 1.6 - i * 1.6, a[2] - i * 1.6, FUNDURA, -1 - i, a[3], a[4], AZULEJO)
	end
	-- olho no fundo da piscina
	for i, c in { World.azul, World.quartzo, World.lima, World.amarelo, World.magenta, World.preto } do
		local d = 14 - i * 2
		o:coluna("Olho", 2, 42, FUNDURA, FUNDURA + 0.03 * i, d, c, false)
	end
	local g = o:grupo("LuzDaPiscina")
	for _, x in { -3, 6, 13 } do
		for _, z in { { a[3], a[3] + 0.12 }, { a[4] - 0.12, a[4] } } do
			PatioPecas.luz(g:enfeite("Lampada", x - 0.7, x + 0.7, -3, -2, z[1], z[2], BRANCO), 18, 0.8)
		end
	end
	PatioPecas.noite(g)
end

local function muros(o: Kit.Obra)
	local cores = { World.azulClaro, World.magenta, World.amarelo, World.lima, World.laranja, World.roxo }
	-- muro pintado: morros e sol coloridos
	local function mural(f: Kit.Obra, m: number)
		f:enfeite("Mural", -m, m, 0.2, MURO, -0.15, 0, World.azulClaro:Lerp(BRANCO, 0.35))
		local n = math.floor(m * 2 / 13)
		local w = m * 2 / n
		for i = 0, n - 1 do
			local x0 = -m + i * w
			local h = 5 + i * 5 % 4 * 1.3
			f:enfeite("Mural", x0, x0 + w, 0.2, h, -0.25, -0.15, cores[i % #cores + 1])
			f:enfeite("Mural", x0 + w * 0.2, x0 + w * 0.8, h, h + 2.2, -0.25, -0.15, cores[i % #cores + 1])
			f:enfeite("Mural", x0 + w * 0.35, x0 + w * 0.65, 1.4, h - 1.2, -0.35, -0.25, cores[(i + 2) % #cores + 1])
		end
	end
	local porta = { Jardim.PORTA[1], Jardim.PORTA[2], 0.1, 9 }
	o:parede("z", -MX + 0.5, Z0, Z1, -1, MURO, 1, E.GRAFITE, { porta }, BRANCO)
	M.porta(o, "z", -MX + 0.5, porta)
	o:parede("z", MX - 0.5, Z0, Z1, -1, MURO, 1, BRANCO, {}, E.GRAFITE)
	o:parede("x", Z1 - 0.5, -MX + 1, MX - 1, -1, MURO, 1, BRANCO, {}, E.GRAFITE)
	mural(em(o, 0, 0, Z1 - 1), MX - 1)
	mural(em(o, MX - 1, 0, 47.4, 90), 16)
	mural(em(o, -MX + 1, 0, 48.4, -90), 15.4)
	M.placa(o, "Arena das provas", -MX + 1, 10.4, 28, -90, 8)
	-- topo verde, para ninguém ver a rua
	o:enfeite("CercaViva", -MX, MX, MURO, MURO + 1.6, Z1 - 1.4, Z1 + 0.4, World.folha, GRAMA)
	for _, s in { -1, 1 } do
		cx(o, s, "CercaViva", MX - 1.4, MX + 0.4, MURO, MURO + 1.6, Z0, Z1 - 1.4, World.folha, GRAMA, false)
		-- câmeras da casa nos cantos
		for _, z in { 30, 62 } do
			local c = em(o, s * (MX - 1.2), 12.6, z, s * 60)
			c:enfeite("Camera", -0.4, 0.4, 0, 0.8, -1.6, 0.4, World.preto)
			c:enfeite("Rec", -0.1, 0.1, 0.3, 0.5, -1.65, -1.6, World.vermelho, LUZ)
		end
	end
end

local function varanda(o: Kit.Obra)
	for _, x in { -54, -36, -18, 18, 31, 54 } do
		o:coluna("Pilar", x, 27.4, 0.2, 11.6, 0.9, BRANCO)
	end
	-- pergolado na frente da sala e, no lado norte, a sacada do quarto do líder
	o:caixa("Viga", -MX + 1, 26, 11.2, 12, 27, 27.8, BRANCO)
	for i = 0, 16 do
		local x = -54 + i * 4.9
		o:enfeite("Ripa", x - 0.25, x + 0.25, 12, 12.5, 21.6, 29, MADEIRA)
	end
	o:caixa("Sacada", 26, MX - 1, 11.6, 12.4, Z0, 28.4, BRANCO)
	o:guarda("x", 28.2, 26.2, MX - 1.2, 12.4, World.latao)
	o:guarda("z", 26.2, Z0, 28.2, 12.4, World.latao)
	for _, x in { 44, 52 } do
		M.espreguicadeira(em(o, x, 12.4, 25, 180), World.amarelo)
	end
	local g = o:grupo("LuzDaVaranda")
	for _, x in { -44, -24, -8, 8, 36, 50 } do
		PatioPecas.luz(g:enfeite("Lampada", x - 1.4, x + 1.4, 11, 11.2, 25, 25.6, World.betula), 20, 0.35)
	end
	PatioPecas.noite(g)
	Moveis.sofa(em(o, -29, 0.3, 24.2, 180), 8, World.ciano)
	Moveis.sofa(em(o, 34, 0.3, 24.2, 180), 8, World.laranja)
	-- o telefone vermelho
	local t = em(o, 22.6, 0.3, 25, 180)
	t:caixa("Cabine", -1.6, 1.6, 0, 0.4, -1.4, 1.4, World.vermelho)
	t:caixa("Cabine", -1.6, 1.6, 0.4, 8.4, 1.1, 1.4, World.vermelho)
	for _, s in { -1, 1 } do
		cx(t, s, "Cabine", 1.4, 1.6, 0.4, 8.4, 0.2, 1.1, World.vermelho)
	end
	t:caixa("Cabine", -1.8, 1.8, 8.4, 9.2, -1.6, 1.6, World.vermelho)
	t:letreiro("BIG FONE", 0, 8.8, -1.6, 3, 0.7, World.quartzo, World.vermelho)
	t:enfeite("Telefone", -0.9, 0.9, 3.4, 6, 0.5, 1.1, World.preto)
	t:enfeite("Telefone", -0.7, -0.2, 3.6, 5.8, 0.1, 0.5, World.vermelho)
	for i = 0, 8 do
		local x, y = 0.05 + i % 3 * 0.28, 4.2 + i // 3 * 0.34
		t:enfeite("Tecla", x, x + 0.2, y, y + 0.24, 0.42, 0.5, World.quartzo)
	end
	t:ponto("big_fone", 0, 3, -3.4, 180)
end

local function lazer(o: Kit.Obra)
	-- academia coberta
	local g = em(o:grupo("Academia"), -46.4, 0.1, 43)
	g:caixa("Piso", -9.6, 9.6, -0.4, 0.2, -8, 8, World.cinza)
	for _, x in { -9, 9 } do
		for _, z in { -7.4, 7.4 } do
			g:caixa("Pilar", x - 0.3, x + 0.3, 0.2, 10, z - 0.3, z + 0.3, E.GRAFITE)
		end
	end
	g:caixa("Cobertura", -10.2, 10.2, 10, 10.8, -8.6, 8.6, World.lima)
	A.esteira(em(g, -6.4, 0.2, -3.4, -90))
	A.bicicleta(em(g, -5.4, 0.2, 2.4, 90))
	A.supino(em(g, 5, 0.2, -2))
	A.halteres(em(g, 0, 0.2, 7), 9)
	-- hidromassagem
	local h = em(o, -23, 0.1, 40)
	h:caixa("Hidro", -5.4, 5.4, 0, 1.5, -5.4, 5.4, MADEIRA, TABUA)
	for _, k in { -1, 1 } do
		cx(h, k, "Borda", 4.4, 5.4, 1.5, 2.1, -5.4, 5.4, BRANCO, nil, false)
		local a, b = P.lados(k, 4.4, 5.4)
		h:enfeite("Borda", -4.4, 4.4, 1.5, 2.1, a, b, BRANCO)
	end
	local agua = h:enfeite("Agua", -4.4, 4.4, 1.5, 1.95, -4.4, 4.4, World.azulClaro, Mat.glass)
	agua.Transparency = 0.35
	for i = 0, 5 do
		local t = i * math.pi / 3
		h:coluna("Bolhas", math.cos(t) * 2.6, math.sin(t) * 2.6, 1.95, 2.05, 1.2, World.branco, false)
	end
	h:caixa("Degrau", -2.6, 2.6, 0, 0.8, 5.4, 7.2, MADEIRA, TABUA)
	h:ponto("hidromassagem", 0, 3.2, 8.5, 0)
	-- roda de conversa com a fogueira
	local r = em(o, -24, 0.1, 57)
	r:coluna("Fogueira", 0, 0, 0, 0.9, 3.4, World.pedra)
	r:enfeite("Fogo", -0.7, 0.7, 0.9, 2, -0.7, 0.7, World.laranja, LUZ)
	r:enfeite("Fogo", -0.4, 0.4, 2, 2.8, -0.4, 0.4, World.amarelo, LUZ)
	for _, i in { 0, 1, 2, 4, 5 } do -- o lugar do 3 é a entrada da roda
		local f = r:em(CFrame.Angles(0, i * math.pi / 3, 0))
		f:coluna("Pufe", 0, 5.4, 0, 1.6, 2.8, ({ World.magenta, World.ciano, World.amarelo })[i % 3 + 1])
	end
	r:ponto("roda_de_conversa", 0, 3, -5.2, 180)
	-- espreguiçadeiras e guarda-sóis na beira da piscina
	for i = 0, 3 do
		M.espreguicadeira(em(o, -4 + i * 7, 0.2, 54.6), ({ World.magenta, World.lima })[i % 2 + 1])
	end
	M.guardaSol(em(o, -0.5, 0.2, 55), World.amarelo, BRANCO)
	M.guardaSol(em(o, 13.5, 0.2, 55), World.azulClaro, BRANCO)
	o:ponto("piscina", 24, 3.2, 42, 90)

	-- palco de festa com cabine de som e pista de luzes
	local f = em(o, 52.4, 0.1, 48, 90)
	f:caixa("Palco", -10, 10, 0, 1.2, -4, 3.6, World.preto)
	f:enfeite("Luz", -10, 10, 0.5, 0.7, -4.1, -4, World.magenta, LUZ)
	f:enfeite("Painel", -9, 9, 1.2, 11, 3, 3.5, World.preto)
	for i = 0, 5 do
		for k = 0, 2 do
			local cor = ({ World.magenta, World.azulClaro, World.roxo, World.amarelo })[(i + k * 2) % 4 + 1]
			local x, y = -8.4 + i * 2.85, 1.8 + k * 3
			f:enfeite("Led", x, x + 2.5, y, y + 2.6, 2.9, 3, cor, LUZ)
		end
	end
	f:caixa("Mesa", -3, 3, 1.2, 4.4, -1.6, 0.2, E.GRAFITE)
	for _, x in { -1.8, 1.8 } do
		f:coluna("Disco", x, -0.7, 4.4, 4.6, 1.7, World.preto, false)
		f:coluna("Disco", x, -0.7, 4.6, 4.66, 0.6, World.magenta, false)
	end
	f:ponto("dj", 0, 4.2, 1.8, 0)
	for _, x in { -8, 8 } do
		f:caixa("Som", x - 1.4, x + 1.4, 1.2, 7, -1.4, 1, World.preto)
		f:disco("Som", x, 3, -1.45, 2, 0.1, World.cinza)
		f:disco("Som", x, 5.4, -1.45, 1.4, 0.1, World.cinza)
	end
	local pista = f:grupo("Pista")
	pista:enfeite("Pista", -7.6, 7.6, 0, 0.14, -19.6, -5, World.preto)
	for i = 0, 5 do
		for k = 0, 5 do
			local cor = ({ World.magenta, World.azulClaro, World.amarelo, World.lima })[(i * 3 + k) % 4 + 1]
			local x, z = -7.3 + i * 2.45, -19.3 + k * 2.4
			pista:enfeite("Pista", x, x + 2.2, 0.14, 0.18, z, z + 2.15, cor):SetAttribute("Lampada", true)
		end
	end
	PatioPecas.noite(pista)
	-- verde nos cantos
	for _, p in
		{ { -53, 60 }, { -36, 61 }, { -10, 61.4 }, { 8, 61.4 }, { 24, 61.4 }, { 40, 61.4 }, { 53, 33.6 }, { 30, 32 } }
	do
		M.jardineira(em(o, p[1], 0.1, p[2], p[1] * 7), 4.4, 10, 5.6)
	end
	for _, p in { { -32, 32 }, { -16, 48 }, { 28.6, 58.6 }, { -34, 52 } } do
		Moveis.poste(em(o, p[1], 0.1, p[2]), 10)
	end
end

function Jardim.construir(o: Kit.Obra)
	chao(o:grupo("Chao"))
	muros(o:grupo("Muros"))
	varanda(o:grupo("Varanda"))
	lazer(o:grupo("Lazer"))
end

return Jardim
