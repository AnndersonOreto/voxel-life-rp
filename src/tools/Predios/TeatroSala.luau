--!strict
-- Sala do Teatro (VOX-29): plateia que desce até o palco, dois balcões, doze camarotes em
-- dois andares, corredores laterais com escada, cabine de luz, boca de cena, cortina e coxias.
-- O palco fica vazio (pedido do dono em 23/12): o cenário entra pela doca em cada peça.
-- Coordenadas do Teatro.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local D = require(script.Parent.TeatroMedidas)
local E = require(script.Parent.EstudiosPecas)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light
local TECIDO = Enum.Material.Fabric
local TABUA = Enum.Material.WoodPlanks
local LENHO = Enum.Material.Wood

local em, cx, lados, vx = P.em, P.cx, P.lados, P.vx

local Sala = {}

local PISO, ANDAR, ANDAR2, TETO = D.PISO, D.ANDAR, D.ANDAR2, D.TETO
local ZS, ZC, ZA, ZP, ZB = D.ZS, D.ZC, D.ZA, D.ZP, D.ZB
local FILAS, PASSO = D.FILAS, D.PASSO
local MX, HX = D.MX - 1, D.HX
local OURO, VINHO, VELUDO, MADEIRA, DENTRO = D.OURO, D.VINHO, D.VELUDO, D.MADEIRA, D.DENTRO
local ESCURO = E.ESCURO
local BOCA = { 24, 27 } -- meia largura e altura (a partir do chão) da boca de cena
Sala.BALCOES = { { ANDAR, 4, 0.8 }, { ANDAR2, 3, 1.3 } } -- piso, filas e descida por fila
Sala.CAMAROTES = { { -5, 3 }, { 3, 11 }, { 11, 19 } }

-- fila i conta do palco para o fundo
function Sala.altura(i: number): number
	return PISO * (i - 1) / FILAS
end

-- lugares de uma fila: um bloco no meio e um de cada lado, com dois corredores
local function fila(o: Kit.Obra, y: number, z: number)
	for k = -4, 4 do
		E.assento(em(o, k * 2.6, y, z, 180), VELUDO, true)
	end
	for _, s in { -1, 1 } do
		for k = 0, 6 do
			E.assento(em(o, s * (17.3 + k * 2.6), y, z, 180), VELUDO, true)
		end
	end
end

local function plateia(o: Kit.Obra)
	local g = o:grupo("Plateia")
	g:caixa("Fosso", -HX, HX, -1.4, 0, ZC + FILAS * PASSO, ZA, MADEIRA, TABUA)
	for i = 1, FILAS do
		local z1 = ZC + (FILAS - i + 1) * PASSO
		local y = Sala.altura(i)
		g:caixa("Degrau", -HX, HX, -1.4, y, z1 - PASSO, z1, VINHO, TECIDO)
		for _, x in { -13.8, 13.8 } do
			g:enfeite("LuzDoDegrau", x - 1.6, x + 1.6, y - 0.12, y - 0.02, z1, z1 + 0.06, World.betula, LUZ)
		end
		fila(g, y, z1 - 1.5)
	end
	g:enfeite("Carpete", -HX + 0.5, HX - 0.5, PISO, PISO + 0.06, ZS + 0.5, ZC, VINHO, TECIDO)
	g:ponto("plateia", 13.8, 3.4, 17.4, 180)
	-- escadinhas da plateia ao palco
	for _, s in { -1, 1 } do
		local a, b = lados(s, 27, 32)
		g:lance(a, b, ZA - 4.4, ZA, 0, PISO, 0, MADEIRA)
	end
	M.piano(em(g, -16, 0, 23.2, 90))
	-- cabine de luz e som, embaixo do balcão
	local c = g:grupo("CabineDeLuz")
	c:parede("x", ZC - 0.6, -7, 7, PISO, PISO + 9, 0.5, MADEIRA, { { -6, 6, PISO + 3.4, PISO + 7.6 } })
	for _, s in { -1, 1 } do
		local v = if s > 0 then { { ZS + 0.9, ZC - 1, PISO, PISO + 8 } } else {}
		c:parede("z", s * 7, ZS + 0.5, ZC - 0.35, PISO, PISO + 9, 0.5, MADEIRA, v)
	end
	c:caixa("Teto", -7.3, 7.3, PISO + 9, PISO + 9.4, ZS + 0.5, ZC - 0.3, MADEIRA)
	c:caixa("Mesa", -6, 6, PISO + 2.6, PISO + 2.9, ZC - 1.9, ZC - 0.9, World.preto)
	for i = 0, 11 do
		local cor = ({ World.vermelho, World.amarelo, World.lima })[i % 3 + 1]
		c:enfeite("Botao", -4.6 + i * 0.8, -4.2 + i * 0.8, PISO + 2.9, PISO + 3, ZC - 1.6, ZC - 1.3, cor, LUZ)
	end
	c:ponto("cabine_de_luz", 0, PISO + 3, ZC - 3.2, 180)
end

local function balcao(o: Kit.Obra, n: number)
	local b = Sala.BALCOES[n]
	local topo, filas, desce = b[1], b[2], b[3]
	local g = o:grupo("Balcao" .. n)
	g:caixa("Laje", -HX, HX, topo - 0.9, topo, ZS + 0.5, ZC, VINHO, TECIDO)
	for i = 1, filas do
		local z0 = ZC + (i - 1) * PASSO
		local y = topo - i * desce
		g:caixa("Degrau", -HX, HX, y - 1.4, y, z0, z0 + PASSO, VINHO, TECIDO)
		fila(g, y, z0 + PASSO - 1.5)
	end
	local z, y = ZC + filas * PASSO, topo - filas * desce
	g:caixa("Parapeito", -HX, HX, y - 2, y + 2.6, z, z + 0.6, MADEIRA, LENHO)
	g:enfeite("Friso", -HX, HX, y + 2.6, y + 3, z - 0.2, z + 0.8, OURO)
	g:enfeite("Friso", -HX, HX, y - 2, y - 1.6, z + 0.6, z + 0.8, OURO)
	for i = 0, 10 do
		local x = -35 + i * 7
		g:enfeite("Ornamento", x - 2.6, x + 2.6, y - 0.9, y + 1.9, z + 0.6, z + 0.72, OURO)
		g:enfeite("Ornamento", x - 2.3, x + 2.3, y - 0.6, y + 1.6, z + 0.72, z + 0.8, MADEIRA, LENHO)
	end
	-- luz embaixo do balcão
	for _, x in { -25, 0, 25 } do
		g:luminaria(x, y - 1.4, z - 2.4, 3, 1, 24, 0.24)
		g:luminaria(x * 0.84, topo - 0.9, ZC - 2.6, 3, 1, 20, 0.24)
	end
end

-- Um camarote: piso, parapeito, dossel e duas poltronas. `y`: piso; `numero`: 1 a 12.
local function camarote(g: Kit.Obra, s: number, c: { number }, y: number, numero: number)
	local a, b = HX - 6, HX
	cx(g, s, "Camarote", a, b, y - 1, y, c[1], c[2], VINHO, TECIDO)
	cx(g, s, "Parapeito", a - 0.4, a + 0.2, y - 1.6, y + 2.8, c[1], c[2], MADEIRA, LENHO)
	cx(g, s, "Friso", a - 0.6, a + 0.4, y + 2.8, y + 3.1, c[1], c[2], OURO)
	cx(g, s, "Friso", a - 0.6, a - 0.4, y - 1.6, y - 1.2, c[1], c[2], OURO, nil, false)
	cx(g, s, "Ornamento", a - 0.52, a - 0.4, y - 0.7, y + 2, c[1] + 1, c[2] - 1, OURO, nil, false)
	cx(g, s, "Ornamento", a - 0.6, a - 0.52, y - 0.4, y + 1.7, c[1] + 1.3, c[2] - 1.3, MADEIRA, LENHO, false)
	for _, z in { c[1] + 0.15, c[2] - 0.15 } do
		cx(g, s, "Divisoria", a + 0.2, b, y, y + 9.4, z - 0.15, z + 0.15, VINHO)
		cx(g, s, "Coluna", a - 0.35, a + 0.35, y + 3.1, y + 9.4, z - 0.3, z + 0.3, DENTRO, nil, false)
	end
	cx(g, s, "Dossel", a - 0.6, b, y + 9.4, y + 10.6, c[1], c[2], DENTRO)
	cx(g, s, "Friso", a - 0.75, a - 0.6, y + 9.4, y + 9.7, c[1], c[2], OURO, nil, false)
	cx(g, s, "Cortina", a - 0.3, a, y + 7.8, y + 9.4, c[1] + 0.3, c[2] - 0.3, VELUDO, TECIDO, false)
	local m = (c[1] + c[2]) / 2
	for _, z in { m - 1.9, m + 1.9 } do
		E.assento(em(g, s * (a + 2), y, z, s * 130), VELUDO, true)
	end
	g:luminaria(s * (a + 3.4), y + 9.4, m, 1.4, 1.4, 12, 0.3)
	g:ponto("camarote", s * (a + 4.6), y + 3, m, s * 90):SetAttribute("numero", numero)
end

-- Corredor de um lado, nos três andares, com a escada do 1º para o 2º balcão.
local function corredor(g: Kit.Obra, s: number)
	local x0, x1 = lados(s, HX + 0.6, MX)
	local z0, z1 = ZS + 0.5, ZP - 0.5
	local xe, de, ate = D.ESCADA[1], D.ESCADA[2], D.ESCADA[3]
	local a, b = lados(s, xe, MX)
	local furo = { a, b, -24, ate }
	g:enfeite("Carpete", x0, x1, PISO, PISO + 0.06, z0, z1, VINHO, TECIDO)
	g:caixa("Laje", x0, x1, ANDAR - 0.8, ANDAR, z0, z1, DENTRO)
	g:enfeite("Carpete", x0, x1, ANDAR, ANDAR + 0.06, z0, z1, VINHO, TECIDO)
	g:laje("Laje", x0, x1, z0, z1, ANDAR2 - 0.8, ANDAR2, DENTRO, { furo })
	for _, r in Kit.recortar(x0, x1, z0, z1, { furo }) do
		g:enfeite("Carpete", r[1], r[2], ANDAR2, ANDAR2 + 0.06, r[3], r[4], VINHO, TECIDO)
	end
	g:caixa("Forro", x0, x1, ANDAR2 + 11, ANDAR2 + 11.4, z0, z1, DENTRO)
	g:lance(a, b, de, ate, ANDAR, ANDAR2, nil, D.PEDRA, VINHO)
	g:barra(
		"Corrimao",
		Vector3.new(s * (xe + 0.2), ANDAR + 3.4, de),
		Vector3.new(s * (xe + 0.2), ANDAR2 + 3.4, ate),
		0.35,
		0.35,
		OURO
	)
	g:guarda("z", s * (xe - 0.2), -24, ate, ANDAR2, OURO)
	g:guarda("x", -24.2, a, b, ANDAR2, OURO)
	for i, z in { -15, 0, 14 } do
		for _, y in { ANDAR - 0.8, ANDAR2 - 0.8, ANDAR2 + 11 } do
			g:luminaria(s * 41.8, y, z, 1.4, 3, 20, 0.28)
		end
		-- entre as janelas
		D.cartaz(em(g, s * MX, PISO, z - (if i == 1 then 0 else 3), s * 90), i + (if s > 0 then 0 else 1), 2.4, 6)
	end
end

local function lateral(o: Kit.Obra, s: number)
	local g = o:grupo(if s > 0 then "LadoNorte" else "LadoSul")
	-- parede da sala: uma porta para cada camarote e a do 2º balcão
	local vaos = { { ZS + 1, ZC - 1.2, ANDAR2, ANDAR2 + 8 } }
	for _, c in Sala.CAMAROTES do
		local m = (c[1] + c[2]) / 2
		for _, y in { ANDAR, ANDAR2 } do
			table.insert(vaos, { m - 1.8, m + 1.8, y, y + 8 })
		end
	end
	local a, b = if s > 0 then VINHO else DENTRO, if s > 0 then DENTRO else VINHO
	g:parede("z", s * (HX + 0.3), ZS + 0.5, ZP - 0.5, 0, TETO, 0.6, a, vaos, b)
	for i, v in vaos do
		-- a do 2º balcão (a primeira) abre para a sala, para não fechar a volta da escada
		g:portaNoVao("z", s * (HX + 0.3), v, MADEIRA, OURO, false, (s < 0) ~= (i == 1))
	end
	D.placa(em(g, s * (HX + 0.6), 0, (ZS + ZC) / 2, -s * 90), "2º balcão", 0, ANDAR2 + 9.4, 0, 0, 5)
	for i, c in Sala.CAMAROTES do
		local lado = if s > 0 then 3 else 0
		camarote(g, s, c, ANDAR, i + lado)
		camarote(g, s, c, ANDAR2, i + lado + 6)
	end
	-- parede forrada de madeira, com pilastras e arandelas, embaixo dos camarotes
	cx(g, s, "Lambri", HX - 0.2, HX, 0, 9, ZC, ZP - 0.5, MADEIRA, LENHO, false)
	cx(g, s, "Friso", HX - 0.4, HX, 9, 9.4, ZC, ZP - 0.5, OURO, nil, false)
	for _, z in { -14, -5, 3, 11, 19 } do
		cx(g, s, "Pilastra", HX - 0.7, HX, 0, ANDAR - 1, z - 0.7, z + 0.7, MADEIRA, LENHO, false)
		cx(g, s, "Capitel", HX - 0.9, HX, ANDAR - 2.6, ANDAR - 1.6, z - 0.9, z + 0.9, OURO, nil, false)
		D.arandela(em(g, s * (HX - 0.7), 0, z, s * 90), 11)
	end
	corredor(g, s)
end

local function forro(o: Kit.Obra)
	local g = o:grupo("Forro")
	g:enfeite("Forro", -HX, HX, TETO - 0.3, TETO - 0.05, ZS + 0.5, ZP - 0.5, DENTRO)
	-- caixotões de madeira em volta do medalhão
	for _, x in { -38.4, -26, 26, 38.4 } do
		g:enfeite("Viga", x - 0.6, x + 0.6, TETO - 1.6, TETO - 0.3, ZS + 0.5, ZP - 0.5, MADEIRA, LENHO)
	end
	for _, z in { ZS + 1.1, -25, 21, ZP - 1.1 } do
		g:enfeite("Viga", -HX, HX, TETO - 1.5, TETO - 0.3, z - 0.6, z + 0.6, MADEIRA, LENHO)
	end
	for _, s in { -1, 1 } do
		for _, z in { -9.6, 5.6 } do
			cx(g, s, "Viga", 26, HX, TETO - 1.5, TETO - 0.3, z - 0.5, z + 0.5, MADEIRA, LENHO, false)
		end
	end
	local c = em(g, 0, 0, -2)
	c:coluna("Medalhao", 0, 0, TETO - 0.5, TETO - 0.3, 40, VINHO, false)
	c:coluna("Medalhao", 0, 0, TETO - 0.7, TETO - 0.5, 26, DENTRO, false)
	P.anel(c, 20, TETO - 1.1, 0.8, 1, 32, OURO)
	P.anel(c, 13, TETO - 1.1, 0.6, 0.7, 28, OURO)
	Moveis.lustre(c, TETO - 8, TETO - 0.7, 16, 60)
	for i = 0, 7 do
		local a = i * math.pi / 4 + 0.39
		g:luminaria(math.cos(a) * 31, TETO - 0.3, -2 + math.sin(a) * 19, 1.6, 1.6, 40, 0.24)
	end
	-- vara de luz da frente, virada para o palco
	E.trelica(em(g, 0, 0, 12, 180), -24, 24, TETO - 9, 10)
end

local function bocaDeCena(g: Kit.Obra)
	local m, alto = BOCA[1], BOCA[2]
	local c = D.CORREDOR
	local coxias = { vx(-1, c[1], c[2], PISO, PISO + 8.6), vx(1, c[1], c[2], PISO, PISO + 8.6) }
	g:parede("x", ZP, -MX, MX, PISO, TETO, 1, VINHO, { { -m, m, PISO, alto }, coxias[1], coxias[2] }, ESCURO)
	for _, v in coxias do
		g:portaNoVao("x", ZP, v, MADEIRA, OURO)
	end
	-- moldura funda de pedra e madeira com frisos de bronze
	local f = em(g, 0, 0, ZP - 0.5)
	for _, s in { -1, 1 } do
		cx(f, s, "Moldura", m, m + 5, PISO, alto + 5, -1, 0, DENTRO)
		cx(f, s, "Moldura", m + 1.2, m + 3.8, PISO + 2, alto - 1, -1.2, -1, MADEIRA, LENHO, false)
		cx(f, s, "Friso", m, m + 0.6, PISO, alto + 0.6, -1.4, 0, OURO, nil, false)
		cx(f, s, "Friso", m + 4.4, m + 5, PISO, alto + 5, -1.3, 0, OURO, nil, false)
	end
	f:caixa("Moldura", -m, m, alto, alto + 5, -1, 0, DENTRO)
	f:enfeite("Moldura", -m + 1, m - 1, alto + 1.4, alto + 3.8, -1.2, -1, MADEIRA, LENHO)
	f:enfeite("Friso", -m, m, alto, alto + 0.6, -1.4, 0, OURO)
	f:enfeite("Friso", -m - 5, m + 5, alto + 5, alto + 5.8, -1.8, 0, OURO)
	f:enfeite("Brasao", -3, 3, alto + 0.4, alto + 7, -1.7, -0.5, DENTRO)
	f:enfeite("Brasao", -2.4, 2.4, alto + 1, alto + 6.4, -1.85, -1.7, VINHO)
	f:letreiroGrande("T", 0, alto + 3.7, -1.85, 4.4, 5, VINHO, OURO)
end

local function palco(o: Kit.Obra)
	local g = o:grupo("Palco")
	local m, alto = BOCA[1], BOCA[2]
	g:enfeite("Tablado", -MX, MX, PISO, PISO + 0.08, ZA, ZB, World.carvalho:Lerp(World.marrom, 0.35), TABUA)
	g:enfeite("Beira", -HX, HX, PISO - 0.7, PISO + 0.1, ZA - 0.15, ZA, MADEIRA, LENHO)
	g:enfeite("Beira", -HX, HX, 0, PISO - 0.7, ZA - 0.1, ZA, MADEIRA, LENHO)
	g:enfeite("Friso", -HX, HX, PISO - 0.9, PISO - 0.7, ZA - 0.2, ZA, OURO)
	bocaDeCena(g)
	-- sanefa em cima, com franja
	for i = 0, 14 do
		local x = -m + (i + 0.5) * m * 2 / 15
		local desce = 3.6 + math.abs(i - 7) * 0.3
		local z = ZP + 0.6 + i % 2 * 0.25
		g:enfeite("Sanefa", x - 1.75, x + 1.75, alto - desce, alto, z, z + 0.5, VELUDO, TECIDO)
		g:enfeite("Franja", x - 1.75, x + 1.75, alto - desce - 0.35, alto - desce, z, z + 0.5, OURO)
	end
	for _, s in { -1, 1 } do
		-- cortina aberta: pregas de cada lado (o módulo do teatro fecha pelo atributo `lado`)
		local c = g:grupo("Cortina")
		c.pai:SetAttribute("lado", s)
		for i = 0, 6 do
			local a, z = m - 6.4 + i * 1.1, ZP + 1.5 + i % 2 * 0.4
			cx(c, s, "Prega", a, a + 0.95, PISO + 0.1, alto, z, z + 0.7, VELUDO, TECIDO, false)
		end
		-- pernas pretas das coxias
		for _, z in { 35, 41, 47 } do
			for i = 0, 5 do
				local a, z0 = 23 + i * 1.5, z + i % 2 * 0.3
				cx(g, s, "Perna", a, a + 1.35, PISO + 0.1, 32, z0, z0 + 0.4, World.preto, TECIDO, false)
			end
		end
		g:ponto("coxia", s * 36, PISO + 3, 38, s * 90)
	end
	-- varas de luz escondidas atrás das bambolinas pretas
	for _, z in { 36, 42, 48 } do
		g:enfeite("Bambolina", -32, 32, 25.4, 34, z, z + 0.3, World.preto, TECIDO)
		E.trelica(em(g, 0, 0, z - 2.6), -24, 24, 31, 8)
	end
	-- rotunda: pano preto liso no fundo, com passagem por trás
	for i = 0, 21 do
		local x, z = -31.5 + i * 3, 51 + i % 2 * 0.2
		g:enfeite("Rotunda", x - 1.6, x + 1.6, PISO + 0.1, 34, z, z + 0.3, ESCURO, TECIDO)
	end
	for _, x in { -12, 12 } do
		g:luminaria(x, 30, 34, 2, 1, 38, 0.5)
		g:luminaria(x, 30, 45, 2, 1, 38, 0.42)
	end
	for _, x in { -39, 39 } do
		g:luminaria(x, 26, 41, 2, 1, 32, 0.24)
	end
	g:ponto("palco_do_teatro", 0, PISO + 3, 34, 0)
end

function Sala.construir(o: Kit.Obra)
	plateia(o)
	for n = 1, #Sala.BALCOES do
		balcao(o, n)
	end
	for _, s in { -1, 1 } do
		lateral(o, s)
	end
	forro(o)
	palco(o)
end

return Sala
