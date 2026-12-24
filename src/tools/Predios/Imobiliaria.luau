--!strict
-- Novo Lar, a imobiliária (VOX-31), na Avenida do Residencial, ao lado da loja de móveis: um
-- andar só, de teto alto e fachada de vidro, com uma cobertura fina que avança sobre a entrada.
-- No meio, a maquete da cidade; em volta, 8 maquetes de casas; na parede, o mapa dos 15 terrenos
-- (ImobiliariaMaquetes). No fundo, três mesas de atendimento e a sala de contratos.
--
-- Coordenadas: z = 0 na beira do lote (a rua em -Z), +z para os fundos; x = 0 no meio do lote.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Maquetes = require(script.Parent.ImobiliariaMaquetes)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Praca = require(script.Parent.PracaPecas)
local Relevo = require(script.Parent.Relevo)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LENHO = Enum.Material.Wood
local MARMORE = Enum.Material.Marble
local em = P.em

local I = {}

I.NOME = "NOVO LAR"
I.LARGURA, I.FUNDO = 68, 50 -- do lote
I.PISO = 0.1
I.X = 30
I.Z0, I.Z1 = 10, 48
I.ALTO = 17
I.ALEM = { { -34, 34, 50, 52 } } -- o jardim dos fundos

local PISO, X, Z0, Z1, ALTO = I.PISO, I.X, I.Z0, I.Z1, I.ALTO
local CLARO = World.quartzo:Lerp(World.branco, 0.35)
local PEDRA = World.cinza:Lerp(World.preto, 0.12)
local BRONZE = World.marrom:Lerp(World.latao, 0.35)
local NOGUEIRA = World.abeto:Lerp(World.marrom, 0.35)
local VERDE = World.verde:Lerp(World.cinza, 0.4)
local LED = World.betula:Lerp(World.branco, 0.5)

-- Mesas das maquetes de casa: x, z.
I.MESAS =
	{ { 17, 16.6 }, { 17, 24 }, { 25, 21 }, { 25, 28.4 }, { -14, 16.6 }, { -14, 24 }, { -14, 31.4 }, { 17, 31.4 } }
I.ATENDIMENTO = { -23, -11.5, 0 } -- x das mesas do fundo

local function casco(o: Kit.Obra)
	local g = o:grupo("Casco")
	local entrada = { -4.4, 4.4, PISO, PISO + 10 }
	g:caixa("Piso", -X, X, -2, PISO, Z0, Z1, CLARO, MARMORE)
	local v = g:grupo("Vidros")
	M.vidraca(v, "x", Z0 + 0.5, { -X + 0.6, X - 0.6, PISO, ALTO }, 7.4, { entrada })
	M.portaDeVidro(v, "x", Z0 + 0.5, entrada)
	for _, s in { -1, 1 } do
		M.vidraca(v, "z", s * (X - 0.4), { Z0 + 0.8, 20, PISO, ALTO }, 7)
	end
	-- paredes de pedra escura dos lados e do fundo, claras por dentro
	g:parede("z", -X + 0.5, 20, Z1 - 1, PISO, ALTO, 1, PEDRA, nil, CLARO)
	g:parede("z", X - 0.5, 20, Z1 - 1, PISO, ALTO, 1, CLARO, nil, PEDRA)
	local altas = { { -26, -4, 11.6, 15.4 } }
	g:parede("x", Z1 - 0.5, -X, X, PISO, ALTO, 1, CLARO, altas, PEDRA)
	M.vidraca(v, "x", Z1 - 0.5, altas[1], 5.5)
	M.clarear(v, 0.76)
	-- cobertura fina, com forro de madeira e a beira de bronze
	g:caixa("Cobertura", -X - 3, X + 3, ALTO + 0.4, ALTO + 1.6, Z0 - 9, Z1 + 1, CLARO)
	g:caixa("Forro", -X - 2.6, X + 2.6, ALTO, ALTO + 0.4, Z0 - 8.6, Z1 + 0.6, World.carvalho, Mat.boardwalk)
	g:enfeite("Beira", -X - 3.2, X + 3.2, ALTO + 0.7, ALTO + 1.3, Z0 - 9.2, Z0 - 9, BRONZE)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, X + 3, X + 3.2)
		g:enfeite("Beira", a, b, ALTO + 0.7, ALTO + 1.3, Z0 - 9, Z1 + 1, BRONZE)
	end
	for _, x in { -28, -9.5, 9.5, 28 } do
		g:coluna("Coluna", x, Z0 - 6.4, -0.6, ALTO, 0.9, BRONZE)
	end
	-- parede de pedra que sai do prédio e segura o letreiro
	g:caixa("Empena", -X - 1.4, -X + 1.4, -1, ALTO + 6, Z0 - 6, Z0 + 10.4, PEDRA)
end

local function letreiro(o: Kit.Obra)
	local g = o:grupo("Letreiro")
	Relevo.escrever(g, I.NOME, 6, ALTO + 2, Z0 - 7.4, 3.6, 0.7, BRONZE)
	g:enfeite("Trilho", -10, 22, ALTO + 1.6, ALTO + 2, Z0 - 8.1, Z0 - 7.4, PEDRA)
	g:letreiro("IMOBILIÁRIA", -17.4, ALTO + 2.8, Z0 - 7.4, 12, 1.7, CLARO, World.preto)
	for _, x in { -4, 6, 16 } do
		PatioPecas.luz(
			g:enfeite("Refletor", x - 0.6, x + 0.6, ALTO + 1.6, ALTO + 1.85, Z0 - 8.8, Z0 - 8.3, World.betula),
			14,
			0.8
		)
	end
	PatioPecas.noite(g)
end

local function maquetes(o: Kit.Obra)
	local g = o:grupo("Maquetes")
	-- a cidade, numa mesa de mármore com a beira de bronze
	local c = em(g, 1.5, PISO, 27)
	c:caixa("Pedestal", -8, 8, 0, 2.3, -4.8, 4.8, PEDRA)
	c:caixa("Tampo", -10.4, 10.4, 2.3, 2.8, -7, 7, CLARO, MARMORE)
	c:enfeite("Beira", -10.6, 10.6, 2.45, 2.65, -7.2, 7.2, BRONZE)
	c:enfeite("Filete", -8.2, 8.2, 0.1, 0.25, -5, 5, LED, Mat.light)
	Maquetes.cidade(em(c, 0, 2.8, 0), 20, 13.2)
	c:ponto("maquete_da_cidade", 0, 3, -9, 180)
	-- as casas
	for i, q in I.MESAS do
		local m = em(g, q[1], PISO, q[2])
		m:caixa("Pedestal", -1.5, 1.5, 0, 2.5, -1.5, 1.5, if i % 2 == 0 then NOGUEIRA else PEDRA)
		m:caixa("Tampo", -2.3, 2.3, 2.5, 2.8, -2.3, 2.3, CLARO, MARMORE)
		Maquetes.casa(em(m, 0, 2.8, 0), i, 4.4)
		local p = m:ponto("maquete_de_casa", 0, 3, -3.7, 180)
		p:SetAttribute("numero", i)
		p:SetAttribute("casa", Maquetes.CASAS[i][1])
		-- um pendente em cima de cada maquete
		m:enfeite("Fio", -0.04, 0.04, 9.4, ALTO - PISO, -0.04, 0.04, BRONZE)
		m:coluna("Pendente", 0, 0, 8.6, 9.4, 1.4, BRONZE, false)
		m:coluna("Lampada", 0, 0, 8.5, 8.6, 1.1, LED, false).Material = Mat.light
	end
	-- o mapa dos terrenos, na parede da direita de quem entra
	local w = em(g, -X + 1, PISO, 29.4, -90)
	w:enfeite("Painel", -8.6, 8.6, 1.2, 14.4, -0.2, 0, NOGUEIRA, LENHO)
	Maquetes.terrenos(em(w, 0, 8.4, -0.2), 15, 9)
	Maquetes.legenda(em(w, 0, 2.6, -0.2))
	w:ponto("mapa_de_terrenos", 0, 3, -6, 180)
end

local function atendimento(o: Kit.Obra)
	local g = o:grupo("Atendimento")
	for i, x in I.ATENDIMENTO do
		Moveis.escrivaninha(em(g, x, PISO, 42), 7, NOGUEIRA)
		Moveis.cadeira(em(g, x, PISO, 44.9, 0), VERDE)
		for _, s in { -1.6, 1.6 } do
			Moveis.cadeira(em(g, x + s, PISO, 38.6, 180), World.arenito)
		end
		g:ponto("atendimento_da_imobiliaria", x, PISO + 3, 36.6, 180):SetAttribute("numero", i)
	end
	g:enfeite("Painel", -28.8, 5, PISO, 10.8, Z1 - 1.3, Z1 - 1, NOGUEIRA, LENHO)
	for _, x in { -17.2, -5.8 } do
		Moveis.quadro(em(g, x, PISO, Z1 - 1.3), 6.4, 4.4, 3, if x < -10 then 3 else 0)
	end
	M.jardineira(em(g, 6.6, PISO, 45), 3, 9, 4)
	-- sala de contratos, de vidro
	local porta = { 12.4, 16.8, PISO, PISO + 8.8 }
	local alto = PISO + 11
	M.vidraca(g, "x", 39.4, { 9, X - 1, PISO, alto }, 5, { porta })
	M.portaDeVidro(g, "x", 39.4, porta)
	M.vidraca(g, "z", 9, { 39.4, Z1 - 1, PISO, alto }, 4)
	M.clarear(g, 0.8)
	g:caixa("Teto", 8.7, X - 1, alto, alto + 0.5, 39, Z1 - 1, CLARO)
	Moveis.tapete(em(g, 22, PISO, 43.4), 11, 6.4, VERDE)
	g:coluna("Mesa", 23, 43.6, PISO + 2.7, PISO + 3, 4.8, CLARO)
	g:coluna("Pe", 23, 43.6, PISO, PISO + 2.7, 0.8, BRONZE)
	Moveis.cadeira(em(g, 26.3, PISO, 43.6, 90), VERDE)
	Moveis.cadeira(em(g, 19.7, PISO, 43.6, -90), World.arenito)
	Moveis.planta(em(g, 11.4, PISO, 45), 6)
	g:enfeite("Contrato", 22.4, 23.6, PISO + 3, PISO + 3.05, 43, 44.4, World.branco)
	g:ponto("contrato_de_imovel", 16.6, PISO + 3, 43.4, -90)
	g:luminaria(20, alto, 43.6, 10, 0.6, 20, 0.36)
	-- espera, junto do vidro
	Moveis.tapete(em(g, -23.4, PISO, 17.6), 9, 7, VERDE)
	Moveis.sofa(em(g, -26.8, PISO, 17.6, -90), 6.6, World.arenito)
	Moveis.mesaDeCentro(em(g, -22.6, PISO, 17.6), 2.4, 3.4)
	M.jardineira(em(g, 27, PISO, 13.4), 3, 10, 4.4)
end

local function forro(o: Kit.Obra)
	local g = o:grupo("Iluminacao")
	-- aro grande em cima da maquete da cidade
	local t = em(g, 1.5, 0, 27)
	P.anel(t, 7.4, 12.6, 0.5, 0.5, 24, BRONZE)
	P.anel(t, 7.4, 12.48, 0.12, 0.36, 24, LED, Mat.light)
	for k = 0, 3 do
		local a = k * math.pi / 2 + 0.5
		local x, z = math.cos(a) * 7.4, math.sin(a) * 7.4
		t:enfeite("Cabo", x - 0.05, x + 0.05, 13, ALTO, z - 0.05, z + 0.05, BRONZE)
	end
	t:luminaria(0, ALTO, 0, 4, 4, 32, 0.45)
	for _, q in { { -21, 20 }, { -21, 32 }, { 21, 20 }, { 21, 32 }, { -12, 41 } } do
		g:luminaria(q[1], ALTO, q[2], 7, 0.6, 26, 0.36)
	end
	g:luminaria(0, ALTO, Z0 - 4, 10, 0.6, 24, 0.32)
end

local function fora(o: Kit.Obra)
	local g = o:grupo("Fora")
	g:caixa("Calcada", -42, 34, -1.4, -0.04, -6.5, 0.4, World.cinzaClaro, Mat.sidewalk)
	g:caixa("Passeio", -34, 34, -1.4, 0.03, 0, Z0, World.cinzaClaro:Lerp(World.branco, 0.25), Mat.sidewalk)
	-- espelhos d'água dos dois lados do caminho
	for _, s in { -1, 1 } do
		local x0, x1 = P.lados(s, 7.6, 26.4)
		g:caixa("Borda", x0, x1, 0, 0.8, 1.4, 7.8, PEDRA)
		g:enfeite("Agua", x0 + 0.5, x1 - 0.5, 0.76, 0.86, 1.9, 7.3, World.ciano:Lerp(World.azulClaro, 0.6), Mat.glass)
		for i = 0, 1 do
			local x = s * (13 + i * 8)
			g:caixa("Ilha", x - 1.5, x + 1.5, 0.8, 1.2, 5.2, 7.2, CLARO)
			g:enfeite("Folhagem", x - 1.1, x + 1.1, 1.2, 2.8 + i * 0.6, 5.5, 6.9, M.VERDES[i + 1], Enum.Material.Grass)
		end
	end
	PatioPecas.gramado(g, 31, 34, 0.4, I.FUNDO)
	PatioPecas.gramado(g, -35, -31.4, 0.4, I.FUNDO)
	PatioPecas.gramado(g, -31, 31, Z1 + 0.4, I.FUNDO + 2)
	Praca.frondosa(em(g, 30.8, 0.2, 5, 30), 12, 5, World.folha)
end

-- Aonde se chega a pé (Andar.perdidos), nas coordenadas do lote.
function I.alvos(): { [string]: Vector3 }
	local lista = {
		cidade_frente = Vector3.new(1.5, PISO, 17.4),
		cidade_fundos = Vector3.new(1.5, PISO, 35.8),
		mapa = Vector3.new(-23, PISO, 29.4),
		contrato = Vector3.new(15, PISO, 43.4),
		atras_das_mesas = Vector3.new(-5.8, PISO, 44),
		espera = Vector3.new(-20, PISO, 20),
	}
	for i, x in I.ATENDIMENTO do
		lista[`mesa_{i}`] = Vector3.new(x, PISO, 36)
	end
	for i, q in I.MESAS do
		lista[`casa_{i}`] = Vector3.new(q[1], PISO, q[2] - 3.7)
	end
	return lista
end

function I.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -I.FUNDO / 2))
	casco(o)
	letreiro(o)
	maquetes(o)
	atendimento(o)
	forro(o)
	fora(o)
end

return I
