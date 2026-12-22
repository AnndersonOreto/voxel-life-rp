--!strict
-- Subsolo da Prefeitura (VOX-29), pedido de 22/12: o Congresso fica debaixo da quadra, com
-- espaço para os dois plenários terem o peso que a casa pede.
--
--   Escadaria     dois lances ao lado da escada principal do térreo, patamar e um lance largo
--                 no meio, que chega de frente ao saguão.
--   Salão Negro   saguão de pé-direito alto, com as portas da Câmara (oeste) e do Senado (leste).
--   Plenários     anfiteatros: entra-se por cima, atrás da última fila, e o chão desce em
--                 degraus até a Mesa Diretora. A cadeira do presidente da casa fica no ponto
--                 mais alto da Mesa. Imprensa e público num mezanino, por cima das últimas filas.
--
-- Coordenadas da obra da Prefeitura. Dentro de cada plenário: z = 0 na parede da entrada,
-- +z até a parede da Mesa, x para os lados e y = 0 na altura do saguão.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Praca = require(script.Parent.PrefeituraPraca)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local MARMORE = Enum.Material.Marble
local LENHO = Enum.Material.Wood
local CARPETE = Enum.Material.Carpet
local COURO = Enum.Material.Leather

local BRANCO, INTERNA, MADEIRA, MADEIRA2, OURO = P.BRANCO, P.INTERNA, P.MADEIRA, P.MADEIRA2, P.OURO
local em, lados, setor = P.em, P.lados, P.setor
local NOITE = World.preto:Lerp(World.cinza, 0.45) -- granito escuro do Salão Negro

local Plenarios = {}

local SUB = -24 -- piso do saguão
local FORRO = -5
local TERREO = 4.2
local PATAMAR = -9.8

Plenarios.PISO = SUB
Plenarios.FORRO = FORRO
-- Furos dos dois lances no piso do térreo: { x0, x1, z0, z1 }.
Plenarios.FUROS = { { -15, -8, 1, 24 }, { 8, 15, 1, 24 } }

-- Plenário: onde começa, meio e medidas.
local X0, ZC = 30, -12
local MEIA, FUNDO = 39, 87
local FOCO = 76 -- meio dos arcos, atrás da Mesa
local BAIXO = -12 -- chão da frente, em relação ao saguão
local ALTO = FORRO - SUB
local DEGRAU_R, DEGRAU_Y, R0, FILAS = 7, 2, 20, 6
local MEZANINO = 11
local R_MEZ = 57 -- a frente do mezanino passa por cima da última fila
local CORREDORES = { -24, 0, 24 } -- graus

Plenarios.CHAO_DA_MESA = SUB + BAIXO
Plenarios.MEZANINO = SUB + MEZANINO

-- Terreno que sai: caixas { x0, x1, y0, y1, z0, z1 }. O terreno trabalha em blocos de 4
-- studs: a folga em volta e embaixo evita que a rocha apareça dentro das salas.
Plenarios.SUBSOLO = {
	{ -X0 - FUNDO - 6, -X0 + 4, SUB + BAIXO - 7, -1.6, ZC - MEIA - 6, ZC + MEIA + 6 },
	{ X0 - 4, X0 + FUNDO + 6, SUB + BAIXO - 7, -1.6, ZC - MEIA - 6, ZC + MEIA + 6 },
	{ -X0 - 4, X0 + 4, SUB - 7, -1, -45, 40 },
}

-- Do sistema do plenário (lado s) para o da obra.
function Plenarios.lugar(s: number, x: number, y: number, z: number): Vector3
	return Vector3.new(s * (X0 + z), SUB + y, ZC - s * x)
end

---------------------------------------------------------------------------------------------
-- Escadaria e saguão

local function escadaria(o: Kit.Obra)
	-- corrimão cheio, que segura quem anda, acompanhando o lance
	local function parapeito(x: number, a: Vector3, b: Vector3)
		local sobe = Vector3.new(x, 1.3, 0)
		Pecas.viga(
			o.pai,
			"Parapeito",
			o.cf:PointToWorldSpace(a + sobe),
			o.cf:PointToWorldSpace(b + sobe),
			0.6,
			4.4,
			BRANCO,
			Mat.built,
			true
		)
		sobe = Vector3.new(x, 3.7, 0)
		o:barra("Corrimao", a + sobe, b + sobe, 0.9, 0.35, OURO)
	end
	for _, s in { -1, 1 } do
		local a, b = lados(s, 8, 15)
		o:lance(a, b, 1, 24, TERREO, PATAMAR, nil, BRANCO, World.vermelho)
		local cima, baixo = Vector3.new(0, TERREO, 1), Vector3.new(0, PATAMAR, 24)
		parapeito(s * 15.3, cima, baixo)
		parapeito(s * 7.7, cima, baixo)
		-- guarda-corpo do furo, no térreo
		o:guarda("z", s * 15.4, 1, 24.4, TERREO, OURO)
		o:guarda("z", s * 7.6, 1, 24.4, TERREO, OURO)
		o:guarda("x", 24.4, a - 0.4, b + 0.4, TERREO, OURO)
		-- paredes do poço, entre o piso do térreo e o forro do saguão
		P.cx(o, s, "Parede", 15.6, 16.4, FORRO - 2, -1, 1, 32.8, INTERNA)
		P.cx(o, s, "Parede", 15.6, 16.4, PATAMAR, FORRO - 2, 24, 32.8, INTERNA)
		-- lustre baixo de parede no patamar
		o:luminaria(s * 11.5, -1, 28.4, 4, 1.4, 24, 0.45)
	end
	-- patamar cheio, até o piso do saguão
	o:caixa("Patamar", -16.4, 16.4, SUB, PATAMAR, 24, 32.8, BRANCO)
	P.piso(o, -15.6, 15.6, 24, 32, PATAMAR, World.branco, MARMORE)
	o:enfeite("Passadeira", -13, 13, PATAMAR + 0.07, PATAMAR + 0.12, 25.6, 30.4, World.vermelho, CARPETE)
	o:caixa("Parede", -16.4, 16.4, PATAMAR, -1, 32, 32.8, INTERNA)
	o:caixa("Parede", -16.4, 16.4, FORRO, -1, 0.2, 1, INTERNA)
	P.lambri(o, "x", 32, -1, -15.6, 15.6, PATAMAR, 5)
	o:disco("Brasao", 0, -4.4, 31.8, 4.6, 0.4, OURO)
	o:disco("Brasao", 0, -4.4, 31.6, 3.6, 0.4, World.azul)
	-- lance do meio, largo, de frente para o saguão
	o:lance(-7, 7, 24, 1, PATAMAR, SUB, SUB, BRANCO, World.vermelho)
	for _, s in { -1, 1 } do
		parapeito(s * 7.3, Vector3.new(0, PATAMAR, 24), Vector3.new(0, SUB, 1))
		o:coluna("Pinha", s * 7.3, 0, SUB, SUB + 4.6, 1.8, BRANCO)
		o:coluna("Pinha", s * 7.3, 0, SUB + 4.6, SUB + 5.1, 2.2, OURO, false)
	end
end

local function saguao(o: Kit.Obra)
	local X = 29
	-- piso de granito escuro com faixas claras, paredes de mármore
	o:caixa("Piso", -X - 1, X + 1, SUB - 2, SUB, -39, 34, NOITE)
	for _, r in { { -28.4, 28.4, -37.4, 0.4 } } do
		local p = o:enfeite("PisoClaro", r[1], r[2], SUB, SUB + 0.03, r[3], r[4], World.cinza, MARMORE)
		p.Reflectance = 0.06
		o:enfeite("Faixa", r[1], r[2], SUB, SUB + 0.06, r[3], r[3] + 0.6, OURO)
		o:enfeite("Faixa", r[1], r[2], SUB, SUB + 0.06, r[4] - 0.6, r[4], OURO)
		o:enfeite("Faixa", r[1], r[1] + 0.6, SUB, SUB + 0.06, r[3], r[4], OURO)
		o:enfeite("Faixa", r[2] - 0.6, r[2], SUB, SUB + 0.06, r[3], r[4], OURO)
	end
	o:laje("Forro", -X - 1, X + 1, -39, 34, FORRO, FORRO + 2, BRANCO, { { -16.4, 16.4, 0.2, 32.8 } })
	o:caixa("Parede", -X - 1, X + 1, SUB, FORRO, -39, -38, INTERNA)
	o:caixa("Parede", -X - 1, X + 1, SUB, FORRO, 33, 34, INTERNA)
	P.lambri(o, "x", 33, -1, 16.4, X, SUB, 8)
	P.lambri(o, "x", 33, -1, -X, -16.4, SUB, 8)
	for _, s in { -1, 1 } do
		local a, b = lados(s, X, X + 1)
		o:caixa("Parede", a, b, SUB, FORRO, ZC + MEIA, 33, INTERNA)
		local cor = if s > 0 then World.azul else World.verde
		-- passadeira do pé da escada até a porta de cada casa
		a, b = lados(s, 3, X)
		o:enfeite("Carpete", a, b, SUB + 0.06, SUB + 0.14, ZC - 4, ZC + 4, cor, CARPETE)
		for _, z in { ZC - 4, ZC + 3.7 } do
			o:enfeite("Carpete", a, b, SUB + 0.06, SUB + 0.16, z, z + 0.3, OURO)
		end
		-- pórtico de mármore com o nome da casa
		local q = em(o, s * X, SUB, ZC, s * 90) -- -Z olha para o saguão
		for _, x in { -1, 1 } do
			local p0, p1 = lados(x, 5.2, 7.4)
			q:caixa("Pilastra", p0, p1, 0, 13, -1, 0, BRANCO, MARMORE)
			q:enfeite("Filete", p0 - 0.1, p1 + 0.1, 0, 0.9, -1.2, 0, OURO)
			q:enfeite("Filete", p0 - 0.1, p1 + 0.1, 12.2, 12.6, -1.2, 0, OURO)
			Praca.bandeira(em(q, x * 9.4 - (if x > 0 then 0 else 1.6), 0, -2.2), 11)
			-- bustos dos fundadores nos dois lados da porta
			local busto = em(q, x * 14, 0, -2)
			busto:caixa("Pedestal", -1.2, 1.2, 0, 4, -1.2, 1.2, World.preto, MARMORE)
			busto:enfeite("Busto", -1.1, 1.1, 4, 5.3, -0.6, 0.6, OURO)
			busto:enfeite("Busto", -0.6, 0.6, 5.4, 7, -0.6, 0.6, OURO)
		end
		q:caixa("Verga", -7.4, 7.4, 13, 16.4, -1, 0, BRANCO, MARMORE)
		q:caixa("Bandeira", -5.2, 5.2, 9.6, 13, -0.4, 0, MADEIRA, LENHO)
		q:enfeite("Filete", -4.8, 4.8, 10, 12.6, -0.5, -0.3, OURO)
		q:enfeite("Bandeira", -4.6, 4.6, 10.2, 12.4, -0.6, -0.4, MADEIRA2, LENHO)
		q:letreiro(if s > 0 then "SENADO" else "CÂMARA DOS DEPUTADOS", 0, 14.7, -1, 13.4, 2, cor, World.branco)
		q:frontao(-7.8, 7.8, 16.4, 18.6, -1.2, 0, BRANCO)
		-- quadros nas pontas da parede
		for i, z in { -20.6, 20.6 } do
			Moveis.quadro(em(q, z, 0, -0.1), 8, 8, 5.6, i + s + 1)
		end
		-- colunas redondas, lustre e bancos
		for _, z in { -30, -1.6 } do
			o:coluna("Coluna", s * 15, z - 2, SUB, FORRO, 2.8, BRANCO)
			o:coluna("Coluna", s * 15, z - 2, SUB, SUB + 1, 3.6, OURO, false)
			o:coluna("Coluna", s * 15, z - 2, FORRO - 1, FORRO, 3.6, OURO, false)
		end
		Moveis.sofa(em(o, s * 8, SUB, -34.6, 180), 9, World.preto)
		o:luminaria(s * 22, FORRO, -26, 8, 2, 30, 0.45)
		o:luminaria(s * 22, FORRO, 2.6, 8, 2, 28, 0.4)
		-- espera do elevador
		o:luminaria(s * 22, FORRO, 20, 6, 2, 30, 0.45)
		Moveis.sofa(em(o, s * 22.6, SUB, 30.6), 9, World.preto)
		Moveis.planta(em(o, s * 27.2, SUB, 30.6), 8)
		Moveis.planta(em(o, s * 26.8, SUB, -35.6), 9)
	end
	Moveis.lustre(em(o, 0, 0, ZC - 6), FORRO - 3.4, FORRO, 11, 46)
	-- rosa dos ventos no meio do piso
	local meio = em(o, 0, 0, ZC)
	P.anel(meio, 5.4, SUB + 0.02, 0.1, 0.5, 20, OURO)
	for i = 0, 3 do
		local f = meio:em(CFrame.new(0, SUB + 0.1, 0) * CFrame.Angles(0, i * math.pi / 4, 0))
		f:enfeite(
			"Rosa",
			-0.5,
			0.5,
			-0.02 - i * 0.004,
			0.02 - i * 0.004,
			-4.8,
			4.8,
			if i % 2 == 0 then OURO else BRANCO
		)
	end
	-- parede do fundo: painel de azulejos azuis e brancos
	local g = o:grupo("Azulejos")
	g:caixa("Moldura", -14.6, 14.6, SUB + 5, SUB + 16, -38, -37.7, OURO)
	for i = 0, 13 do
		for k = 0, 4 do
			local giro = (i * 3 + k * 5 + i * k) % 4
			local t =
				g:em(CFrame.new(-13 + i * 2, SUB + 6.5 + k * 2, -37.7) * CFrame.Angles(0, math.pi, giro * math.pi / 2))
			t:enfeite("Azulejo", -1, 1, -1, 1, -0.06, 0, World.branco)
			t:enfeite(
				"Azulejo",
				-0.95,
				0.95,
				-0.95,
				0,
				-0.12,
				0,
				if (i + k) % 3 == 0 then World.azulClaro else World.azul
			)
			t:enfeite("Azulejo", 0, 0.95, 0, 0.95, -0.12, 0, World.azulClaro)
		end
	end
	o:ponto("congresso", 0, SUB + 3, -8, 180)
end

---------------------------------------------------------------------------------------------
-- Plenário

type Casa = {
	nome: string, -- na parede
	tipo: string, -- nos pontos
	carpete: Color3,
	couro: Color3,
	senado: boolean,
}

-- Altura do chão da fila i (1 = a da frente).
local function altura(i: number): number
	return BAIXO + (i - 1) * DEGRAU_Y
end

-- Lugar de parlamentar: bancada contínua com as dos vizinhos, microfone, tela e poltrona de
-- couro. A frente (-Z) olha para a Mesa.
local function lugar(o: Kit.Obra, meia: number, couro: Color3)
	o:caixa("Bancada", -meia, meia, 0, 3, -2.8, -2.5, MADEIRA, LENHO)
	o:caixa("Bancada", -meia, meia, 3, 3.25, -2.9, -1.4, MADEIRA2, LENHO)
	o:enfeite("Tela", -0.7, 0.7, 3.25, 4, -2.4, -2.3, World.preto)
	o:enfeite("Microfone", 1.05, 1.13, 3.25, 4.4, -2, -1.92, World.preto)
	o:caixa("Poltrona", -1.15, 1.15, 1.2, 1.9, -1, 0.9, couro, COURO)
	o:caixa("Poltrona", -1.15, 1.15, 1.9, 4.9, 0.6, 1, couro, COURO)
	o:enfeite("Pe", -0.3, 0.3, 0, 1.2, -0.3, 0.3, World.preto)
end

-- Poltrona de presidente: espaldar alto, com moldura dourada.
local function trono(o: Kit.Obra, couro: Color3)
	o:caixa("Trono", -1.6, 1.6, 0.9, 1.9, -1.4, 1.2, couro, COURO)
	o:caixa("Trono", -1.6, 1.6, 1.9, 8, 0.8, 1.3, couro, COURO)
	o:enfeite("Moldura", -1.9, 1.9, 0, 8.6, 1.3, 1.6, MADEIRA, LENHO)
	o:enfeite("Moldura", -1.9, 1.9, 8, 8.5, 0.7, 1.4, OURO)
	for _, x in { -1.75, 1.75 } do
		o:enfeite("Moldura", x - 0.15, x + 0.15, 0, 8.3, 0.7, 1.4, OURO)
		o:caixa("Braco", x - 0.25, x + 0.25, 1.9, 3, -1.3, 0.8, MADEIRA, LENHO)
	end
	o:disco("Brasao", 0, 7, 0.75, 1.3, 0.15, OURO)
end

-- Degraus do anfiteatro, em arcos em volta da Mesa.
local function arquibancada(o: Kit.Obra, c: Casa)
	local da = math.rad(8)
	o:caixa("Chao", -MEIA, MEIA, BAIXO - 2, BAIXO, 45, FUNDO, c.carpete, CARPETE)
	for i = 2, FILAS + 1 do
		local r0 = R0 + (i - 1) * DEGRAU_R
		local r1 = if i > FILAS then r0 + 4 else r0 + DEGRAU_R
		local limite = math.min(math.rad(84), math.asin(math.min(1, (MEIA + 2) / r0)))
		local n = math.ceil(limite / da)
		local y = altura(i)
		for k = -n, n do
			setor(o, "Degrau", FOCO, k * da, da, r0, r1, BAIXO - 2, y - (k % 2) * 0.01, c.carpete, CARPETE)
			setor(o, "Testeira", FOCO, k * da, da, r0 - 0.12, r0 + 0.1, y - 0.45, y + 0.02, MADEIRA2, LENHO, false)
		end
		-- meio degrau em cada corredor: sobe-se de um em um
		for _, g in CORREDORES do
			local f = o:em(CFrame.new(0, 0, FOCO) * CFrame.Angles(0, math.rad(g), 0))
			f:caixa("Degrau", -2.6, 2.6, BAIXO - 2, y - 1, -r0, -r0 + 1.7, c.carpete, CARPETE)
			f:enfeite("Filete", -2.6, 2.6, y - 1.12, y - 0.98, -r0 + 1.6, -r0 + 1.8, OURO)
			f:enfeite("Filete", -2.6, 2.6, y - 0.12, y + 0.03, -r0 - 0.1, -r0 + 0.16, OURO)
		end
	end
	-- fundo, na altura do saguão, até a beira do último arco
	local rf = R0 + FILAS * DEGRAU_R + 2
	for i = 0, 25 do
		local x0 = -MEIA + i * 3
		local longe = math.min(math.abs(x0), math.abs(x0 + 3))
		o:caixa("Chao", x0, x0 + 3, -2, -0.02, 0, FOCO - math.sqrt(rf * rf - longe * longe) + 1.4, c.carpete, CARPETE)
	end
end

-- Os lugares, sem encostar nos corredores, nas paredes nem na Mesa.
local function filas(o: Kit.Obra, c: Casa): number
	local total = 0
	local vao = if c.senado then 4.6 else 3.7
	for i = 1, FILAS do
		local r = R0 + (i - 1) * DEGRAU_R + 3.7
		local passo = vao / (r - 2.6)
		local folga = (2.9 + vao / 2) / (r - 2.6)
		local fim = math.asin(math.min(1, (MEIA - 4) / r))
		if i <= 2 then
			fim = math.min(fim, math.acos(math.min(1, (FOCO - 57) / r)))
		end
		-- trechos entre um corredor e outro (e do último até a parede); a primeira fila só tem o
		-- corredor do meio, e os dos lados terminam atrás dela
		local a1 = math.rad(CORREDORES[3])
		local trechos = if i == 1 then { { folga, fim } } else { { folga, a1 - folga }, { a1 + folga, fim } }
		for _, trecho in trechos do
			local n = math.max(0, math.floor((trecho[2] - trecho[1]) / passo + 1e-6) + 1)
			local meio = (trecho[1] + trecho[2]) / 2
			for k = 1, n do
				local a = meio + (k - (n + 1) / 2) * passo
				for _, s in { -1, 1 } do
					local f = o:em(CFrame.new(0, altura(i), FOCO) * CFrame.Angles(0, s * a, 0))
					lugar(f:em(CFrame.new(0, 0, -r) * CFrame.Angles(0, math.pi, 0)), vao / 2 + 0.05, c.couro)
					total += 1
				end
			end
		end
	end
	return total
end

-- Mesa Diretora: três níveis, com o presidente da casa no mais alto.
local function mesaDiretora(o: Kit.Obra, c: Casa)
	local n1, n2, n3 = BAIXO + 2, BAIXO + 4, BAIXO + 6
	local function tablado(m: number, z0: number, y0: number, y1: number)
		o:caixa("Tablado", -m, m, y0, y1, z0, FUNDO, MADEIRA, LENHO)
		o:enfeite("Carpete", -m + 0.5, m - 0.5, y1, y1 + 0.05, z0 + 0.5, FUNDO, c.carpete, CARPETE)
		o:enfeite("Filete", -m, m, y1 - 0.3, y1 + 0.06, z0 - 0.12, z0 + 0.1, OURO)
	end
	tablado(23.8, 63, BAIXO, n1)
	tablado(20, 69, n1, n2)
	tablado(5.8, 74.6, n2, n3)
	for _, s in { -1, 1 } do
		P.cx(o, s, "Degrau", 11, 18, BAIXO, n1 - 1, 61.4, 63, MADEIRA, LENHO)
		P.cx(o, s, "Degrau", 14.6, 19.6, n1, n2 - 1, 67.4, 69, MADEIRA, LENHO)
		P.cx(o, s, "Degrau", 5.8, 7.4, n2, n3 - 1, 79, 84, MADEIRA, LENHO)
		-- mesa dos secretários
		P.cx(o, s, "MesaDiretora", 5.2, 14, n2, n2 + 3.2, 71, 71.4, MADEIRA2, LENHO)
		P.cx(o, s, "MesaDiretora", 5.2, 14.2, n2 + 3.2, n2 + 3.6, 70.8, 73, MADEIRA, LENHO)
		P.cx(o, s, "Filete", 5.2, 14, n2 + 2.6, n2 + 2.8, 70.9, 71, OURO, nil, false)
		for _, x in { 7.8, 11.6 } do
			local a = em(o, s * x, n2, 75)
			a:caixa("Poltrona", -1.2, 1.2, 1.2, 1.9, -1, 0.9, c.couro, COURO)
			a:caixa("Poltrona", -1.2, 1.2, 1.9, 5.4, 0.6, 1, c.couro, COURO)
			a:enfeite("Pe", -0.3, 0.3, 0, 1.2, -0.3, 0.3, World.preto)
			o:enfeite("Microfone", s * x - 0.05, s * x + 0.05, n2 + 3.6, n2 + 4.8, 71.6, 71.7, World.preto)
		end
		-- tribunas dos oradores, no primeiro nível
		Praca.tribuna(em(o, s * 7, n1, 64.6))
		o:ponto(`tribuna_{c.tipo}`, s * 7, n1 + 3, 66.6, 0)
		Praca.bandeira(em(o, if s > 0 then 12.6 else -15.2, n2, 84.8), 13, 1.3)
	end
	-- bancada do presidente, mais alta que as outras, com o brasão na frente
	o:caixa("MesaDoPresidente", -5.2, 5.2, n2, n3 + 3.2, 72.2, 72.8, MADEIRA, LENHO)
	o:caixa("MesaDoPresidente", -5.6, 5.6, n3 + 3.2, n3 + 3.7, 71.9, 75.2, MADEIRA2, LENHO)
	o:enfeite("Filete", -5.3, 5.3, n3 + 2.5, n3 + 2.8, 72, 72.2, OURO)
	for i = -4, 4 do
		o:enfeite("Ripa", i * 1.1 - 0.15, i * 1.1 + 0.15, n2 + 0.4, n3 + 2.4, 72.05, 72.2, MADEIRA2, LENHO)
	end
	o:disco("Brasao", 0, n2 + 2.6, 72, 3, 0.3, OURO)
	o:disco("Brasao", 0, n2 + 2.6, 71.85, 2.2, 0.3, c.carpete)
	for _, x in { -1, 1 } do
		o:enfeite("Microfone", x - 0.05, x + 0.05, n3 + 3.7, n3 + 5, 72.8, 72.9, World.preto)
	end
	trono(em(o, 0, n3, 78.4), if c.senado then World.azul else World.vermelho)
	o:ponto(`mesa_{c.tipo}`, 0, n3 + 3, 77, 0)
	o:ponto(`plenario_{c.tipo}`, 0, BAIXO + 3, 58, 180)
end

-- Parede da Mesa: mármore no meio, brasão e nome; dos lados, os corpos de madeira com os
-- painéis de votação.
local function fundoDaMesa(o: Kit.Obra, c: Casa)
	o:caixa("Parede", -MEIA - 1, MEIA + 1, BAIXO - 2, ALTO + 2, FUNDO, FUNDO + 1, INTERNA)
	o:enfeite("Marmore", -13, 13, BAIXO, ALTO, FUNDO - 0.4, FUNDO, World.branco, MARMORE)
	for i = 0, 10 do
		for _, s in { -1, 1 } do
			local x = s * (13.6 + i * 1)
			o:enfeite(
				"Ripa",
				x - 0.3,
				x + 0.3,
				BAIXO,
				ALTO,
				FUNDO - 0.7,
				FUNDO,
				if i % 2 == 0 then MADEIRA else MADEIRA2,
				LENHO
			)
		end
	end
	o:disco("Brasao", 0, 11, FUNDO - 0.6, 9, 0.5, OURO)
	o:disco("Brasao", 0, 11, FUNDO - 0.8, 7.4, 0.5, c.carpete)
	local estrela = o:em(CFrame.new(0, 11, FUNDO - 1.1))
	for i = 0, 3 do
		estrela
			:em(CFrame.Angles(0, 0, i * math.pi / 4))
			:enfeite("Brasao", -0.4, 0.4, -2.9, 2.9, -0.05 - i * 0.01, 0.1, OURO)
	end
	o:letreiro(c.nome, 0, 4.4, FUNDO - 0.4, 24, 2.4, World.quartzo, World.preto)
	for _, s in { -1, 1 } do
		P.cx(o, s, "Corpo", 24, MEIA, BAIXO, ALTO, 66, FUNDO, MADEIRA, LENHO)
		for i = 0, 7 do
			P.cx(o, s, "Ripa", 24.3 + i * 1.95, 25 + i * 1.95, BAIXO, ALTO, 65.7, 66, MADEIRA2, LENHO, false)
		end
		P.cx(o, s, "Filete", 23.8, 24.3, BAIXO, ALTO, 65.6, FUNDO, OURO, nil, false)
		local q = em(o, s * 31.5, 5, 65.7)
		q:enfeite("Moldura", -7, 7, -6.6, 6.6, -0.4, 0, OURO)
		q:enfeite("Painel", -6.7, 6.7, -6.3, 6.3, -0.6, 0, World.preto)
		local linhas = if s < 0
			then {
				{ "VOTAÇÃO", World.amarelo },
				{ "SIM  0", World.lima },
				{ "NÃO  0", World.laranja },
				{ "ABSTENÇÃO  0", World.branco },
			}
			else {
				{ c.nome, World.amarelo },
				{ "PRESENTES  0", World.lima },
				{ "ORADOR  —", World.branco },
				{ "SESSÃO ENCERRADA", World.laranja },
			}
		for i, l in linhas :: { any } do
			q:letreiro(l[1], 0, 7.8 - i * 3, -0.6, 12.4, if i == 1 then 2.2 else 1.9, World.preto, l[2])
		end
	end
end

-- Mezanino da imprensa e do público, por cima das últimas filas, com a escada dos dois lados.
local function mezanino(o: Kit.Obra, c: Casa)
	local y = MEZANINO
	local da = math.rad(6)
	local furos = { { -32, -16, 0.8, 7 }, { 16, 32, 0.8, 7 } }
	o:laje("Mezanino", -MEIA, MEIA, 0, 7, y - 1, y, c.carpete, furos, CARPETE)
	for i = 0, 25 do
		local x0 = -MEIA + i * 3
		local longe = math.min(math.abs(x0), math.abs(x0 + 3))
		local z1 = FOCO - math.sqrt((R_MEZ + 2) ^ 2 - longe * longe) + 1.2
		o:caixa("Mezanino", x0, x0 + 3, y - 1, y, 7, z1, c.carpete, CARPETE)
	end
	local n = math.ceil(math.asin((MEIA + 1) / R_MEZ) / da)
	for k = -n, n do
		-- só até a parede: a ponta que passa dela fica escondida na terra
		setor(
			o,
			"Mezanino",
			FOCO,
			k * da,
			da,
			R_MEZ,
			R_MEZ + 4,
			y - 1.02,
			y - 0.01 - (k % 2) * 0.01,
			c.carpete,
			CARPETE
		)
		setor(o, "Peitoril", FOCO, k * da, da, R_MEZ - 0.6, R_MEZ, y - 2.4, y + 3, BRANCO)
		setor(o, "Peitoril", FOCO, k * da, da, R_MEZ - 0.8, R_MEZ + 0.2, y + 3, y + 3.35, OURO, nil, false)
		setor(o, "Peitoril", FOCO, k * da, da, R_MEZ - 0.75, R_MEZ - 0.6, y - 2.4, y - 1.6, MADEIRA, LENHO, false)
		setor(o, "FitaDeLuz", FOCO, k * da, da, R_MEZ - 0.3, R_MEZ, y - 2.55, y - 2.4, World.betula, Mat.light, false)
	end
	em(o, 0, y + 0.3, FOCO - R_MEZ + 0.6, 180):letreiro("IMPRENSA", 0, 0, 0, 11, 2, c.carpete, World.branco)
	for _, s in { -1, 1 } do
		-- escada encostada na parede da entrada
		local f = o:em(CFrame.Angles(0, s * math.pi / 2, 0)) -- +z daqui vai para s*x
		local a, b = -7, -0.8
		if s < 0 then
			a, b = 0.8, 7
		end
		f:lance(a, b, 14, 32, 0, y, nil, BRANCO, c.carpete)
		P.cx(o, s, "Parapeito", 16, 32, y, y + 3, 7, 7.4, BRANCO)
		P.cx(o, s, "Parapeito", 16, 32, y + 3, y + 3.3, 6.9, 7.5, OURO, nil, false)
		P.cx(o, s, "Parapeito", 15.6, 16, y, y + 3, 0, 7.4, BRANCO)
		-- colunas que seguram o mezanino
		for _, g in { 12, 35 } do
			local p = CFrame.new(0, 0, FOCO) * CFrame.Angles(0, math.rad(s * g), 0) * Vector3.new(0, 0, -64.2)
			if math.abs(p.X) < MEIA - 1 then
				o:coluna("Coluna", p.X, p.Z, 0, y - 1, 1.8, BRANCO)
				o:coluna("Coluna", p.X, p.Z, 0, 0.7, 2.4, OURO, false)
			end
		end
		o:luminaria(s * 24, y - 1, 13, 6, 1.4, 26, 0.4)
		o:luminaria(s * 22, ALTO, 12, 6, 1.4, 24, 0.35)
	end
	o:luminaria(0, y - 1, 7, 8, 1.4, 26, 0.4)
	-- imprensa: câmeras no tripé e mesas com notebook; atrás, poltronas do público
	for i = -4, 4 do
		local g = math.rad(i * 9.4)
		local f = o:em(CFrame.new(0, y, FOCO) * CFrame.Angles(0, g, 0))
		if i % 2 == 0 then
			local cam = f:em(CFrame.new(0, 0, -(R_MEZ + 1.8)) * CFrame.Angles(0, math.pi, 0))
			for _, t in { { -0.9, -0.7 }, { 0.9, -0.7 }, { 0, 1 } } do
				cam:barra("Tripe", Vector3.new(t[1], 0, t[2]), Vector3.new(0, 4, 0), 0.16, 0.16, World.preto)
			end
			cam:enfeite("Camera", -0.45, 0.45, 4, 5.1, -0.9, 1, World.preto)
			cam:enfeite("Camera", -0.3, 0.3, 4.2, 4.8, -1.5, -0.9, World.cinza)
			cam:enfeite("Camera", -0.12, 0.12, 5.1, 5.3, 0.5, 0.75, World.vermelho, Mat.light)
		else
			local m = f:em(CFrame.new(0, 0, -(R_MEZ + 4)) * CFrame.Angles(0, math.pi, 0))
			m:caixa("Mesa", -2.4, 2.4, 2.6, 2.9, -2.4, -1, MADEIRA, LENHO)
			m:caixa("Mesa", -2.4, 2.4, 0, 2.6, -2.4, -2.2, MADEIRA2, LENHO)
			for _, x in { -1.2, 1.2 } do
				m:enfeite("Notebook", x - 0.6, x + 0.6, 2.9, 3.7, -2, -1.9, World.cinza)
				Moveis.cadeira(em(m, x, 0, 0.4), World.preto)
			end
		end
	end
	for i = -5, 5 do
		local a = math.rad(i * 5.4)
		local p = CFrame.new(0, y, FOCO) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -66.5)
		if i ~= 0 and math.abs(p.X) < 32 and p.Z > 9.4 then
			local m = o:em(p * CFrame.Angles(0, math.pi, 0))
			m:caixa("Poltrona", -2.6, 2.6, 1.1, 1.7, -0.9, 0.8, c.couro, COURO)
			m:caixa("Poltrona", -2.6, 2.6, 1.7, 4.2, 0.5, 0.9, c.couro, COURO)
			m:enfeite("Pe", -2.2, 2.2, 0, 1.1, -0.4, 0.4, World.preto)
		end
	end
	o:ponto(`imprensa_{c.tipo}`, 0, y + 3, FOCO - R_MEZ - 3, 180)
	o:ponto(`galeria_{c.tipo}`, 0, y + 3, 7, 180)
end

-- Paredes dos lados, com pilastras, painéis altos e luz de baixo para cima.
local function paredes(o: Kit.Obra, c: Casa)
	-- parede da entrada: de um lado o plenário, do outro o saguão
	local porta = { -4.4, 4.4, 0, 9 }
	o:parede("x", -0.5, -MEIA - 1, MEIA + 1, BAIXO - 2, ALTO + 2, 1, INTERNA, { porta })
	o:portaNoVao("x", -0.5, porta, MADEIRA, OURO, false, false)
	P.lambri(o, "x", 0, 1, -MEIA, MEIA, 0, 9.6, { { -5, 5, 0, 9.6 } })
	for _, s in { -1, 1 } do
		P.cx(o, s, "Parede", MEIA, MEIA + 1, BAIXO - 2, ALTO + 2, 0, FUNDO, INTERNA)
		local f = o:naParede("z", s * MEIA, 0) -- x daqui = -z do plenário
		local z0, z1 = lados(-s, 0, 0.35)
		for i = 0, 7 do
			local z = 1 + i * 8.1
			local a, b = -z - 6.6, -z - 1.6
			if i > 2 or not c.senado then
				f:enfeite(
					"PainelAlto",
					a,
					b,
					BAIXO,
					ALTO - 1.4,
					z0,
					z1,
					if c.senado then World.branco else MADEIRA,
					if c.senado then MARMORE else LENHO
				)
			end
			local p0, p1 = lados(-s, 0, 0.8)
			f:caixa(
				"Pilastra",
				-z - 1.4,
				-z,
				BAIXO,
				ALTO,
				p0,
				p1,
				if c.senado then BRANCO else MADEIRA2,
				if c.senado then nil else LENHO
			)
			p0, p1 = lados(-s, 0.35, 0.6)
			f:enfeite("FitaDeLuz", a + 0.2, b - 0.2, ALTO - 1.4, ALTO - 1.1, p0, p1, World.betula, Mat.light)
		end
	end
end

local function forroDaCamara(o: Kit.Obra)
	-- caixotão de madeira em anéis, com três fitas de luz
	local f = em(o, 0, 0, 44)
	for i, r in { 34, 27.5, 21, 14.5, 8 } do
		P.anel(f, r, ALTO - 1 - i * 0.35, 1 + i * 0.35, 4.6, 28, if i % 2 == 0 then MADEIRA2 else MADEIRA, LENHO)
		P.anel(f, r - 3, ALTO - 0.5, 0.3, 0.7, 28, World.betula, Mat.light)
	end
	Moveis.lustre(f, ALTO - 5, ALTO, 9, 50)
end

local function forroDoSenado(o: Kit.Obra)
	-- placas claras penduradas em círculos, subindo para o meio, como uma cúpula de luz
	local f = em(o, 0, 0, 44)
	P.anel(f, 35, ALTO - 3.2, 3.2, 1.4, 32, OURO)
	P.anel(f, 34, ALTO - 0.6, 0.4, 0.8, 32, World.betula, Mat.light)
	for i, r in { 30, 25, 20, 15, 10, 5 } do
		local n = math.floor(r * 1.25)
		local y = ALTO - 3.4 + i * 0.48
		for k = 1, n do
			local g = f:em(
				CFrame.Angles(0, (k + i * 0.5) * 2 * math.pi / n, 0) * CFrame.new(0, y, -r) * CFrame.Angles(0.22, 0, 0)
			)
			g:enfeite(
				"Placa",
				-1.7,
				1.7,
				0,
				0.12,
				-1.7,
				1.7,
				if (k + i) % 3 == 0 then World.betula else World.branco,
				if (k + i) % 3 == 0 then Mat.light else nil
			)
		end
	end
end

local function luzes(o: Kit.Obra)
	local function luz(x: number, y: number, z: number, alcance: number, brilho: number)
		local p = o:enfeite("Luz", x - 0.2, x + 0.2, y - 0.2, y + 0.2, z - 0.2, z + 0.2, World.betula)
		p.Transparency = 1
		local l = Instance.new("PointLight")
		l.Range = alcance
		l.Brightness = brilho
		l.Color = Color3.fromRGB(255, 238, 214)
		l.Parent = p
	end
	luz(0, 10, 44, 60, 0.55)
	for _, s in { -1, 1 } do
		luz(s * 24, 8, 36, 44, 0.4)
		luz(s * 14, 3, 62, 36, 0.45)
	end
	-- a Mesa é o ponto mais claro da sala
	local p = o:enfeite("Refletor", -3, 3, ALTO - 0.6, ALTO, 62, 63, World.betula, Mat.light)
	p.CFrame = p.CFrame * CFrame.Angles(math.rad(-26), 0, 0)
	local l = Instance.new("SpotLight")
	l.Face = Enum.NormalId.Bottom
	l.Angle = 70
	l.Range = 50
	l.Brightness = 1.1
	l.Color = Color3.fromRGB(255, 240, 220)
	l.Parent = p
end

local function plenario(o: Kit.Obra, s: number, c: Casa)
	local q = em(o, s * X0, SUB, ZC, s * 90)
	q:caixa("Forro", -MEIA - 1, MEIA + 1, ALTO, ALTO + 2, 0, FUNDO + 1, BRANCO)
	paredes(q:grupo("Paredes"), c)
	arquibancada(q:grupo("Arquibancada"), c)
	local g = q:grupo("Lugares")
	local n = filas(g, c)
	g.pai:SetAttribute("Lugares", n)
	mesaDiretora(q:grupo("Mesa"), c)
	fundoDaMesa(q:grupo("ParedeDaMesa"), c)
	mezanino(q:grupo("Mezanino"), c)
	if c.senado then
		forroDoSenado(q:grupo("Cupula"))
	else
		forroDaCamara(q:grupo("Forro"))
	end
	luzes(q:grupo("Luzes"))
end

function Plenarios.construir(o: Kit.Obra)
	escadaria(o:grupo("Escadaria"))
	saguao(o:grupo("SalaoNegro"))
	plenario(o:grupo("CamaraDosDeputados"), -1, {
		nome = "CÂMARA DOS DEPUTADOS",
		tipo = "camara",
		carpete = World.verde,
		couro = World.preto:Lerp(World.cinza, 0.4),
		senado = false,
	})
	plenario(o:grupo("Senado"), 1, {
		nome = "SENADO",
		tipo = "senado",
		carpete = World.azul:Lerp(World.preto, 0.25),
		couro = World.marrom:Lerp(World.terracota, 0.35),
		senado = true,
	})
end

return Plenarios
