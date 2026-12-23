--!strict
-- Galeria da Rua Norte (VOX-29): quatro lojas de rua que atravessam o prédio, da calçada ao
-- estacionamento, e uma passagem no meio com a escada do terraço.
--
--   x de -47 a -27   floricultura        x de 6 a 26    roupas
--   x de -26 a -6    barbearia           x de 27 a 47   lavanderia
--
-- Coordenadas: o meio do lote (96 x 25) em (0, 0); z negativo = Rua Norte.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local PracaPecas = require(script.Parent.PracaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local TABUA = Enum.Material.WoodPlanks
local LENHO = Enum.Material.Wood
local TECIDO = Enum.Material.Fabric

local Galeria = {}

Galeria.LARGURA = 96
Galeria.FUNDO = 25

local X, Z = 47.5, 12
local PISO, TETO, COB = 0.06, 11.4, 12.4
Galeria.TERRACO = COB
local ESCADA = { 0.8, 5, -9, 11 }

local GRAFITE = World.preto:Lerp(World.cinza, 0.45)
local ACO = World.cinzaClaro

local em = P.em
local vao, vidraca = M.vao, M.vidraca

type Loja = { nome: string, x: number, cor: Color3, parede: Color3, piso: Color3, dentro: (Kit.Obra) -> () }

---------------------------------------------------------------------------------------------
-- Interiores: origem no meio da loja (20 x 23); portas em x de -3 a 3, nos dois lados

-- Balcão com registradora; o cliente fica em -Z.
local function balcao(o: Kit.Obra, comprimento: number, cor: Color3, tipo: string)
	local m = comprimento / 2
	o:caixa("Balcao", -m, m, 0, 3.4, -0.9, 0.9, cor, LENHO)
	o:caixa("Tampo", -m - 0.2, m + 0.2, 3.4, 3.7, -1.1, 1.1, World.quartzo)
	o:enfeite("Registradora", m - 2.2, m - 0.6, 3.7, 4.2, -0.4, 0.7, GRAFITE)
	o:enfeite("Tela", m - 2.1, m - 0.7, 4.4, 5.5, 0.1, 0.3, World.ciano, Mat.light)
	o:ponto(tipo, 0, 3, -3.4, 180)
end

-- Balde de flores à venda: uma cor no meio e outra em volta.
local function balde(o: Kit.Obra, cores: { Color3 })
	o:coluna("Balde", 0, 0, 0, 1.2, 1.5, ACO, false)
	o:enfeite("Folhagem", -0.75, 0.75, 1.2, 2, -0.75, 0.75, World.folha, Enum.Material.Grass)
	for i = 0, 4 do
		local a = i * math.pi / 2
		local x, z = if i < 4 then math.cos(a) * 0.55 else 0, if i < 4 then math.sin(a) * 0.55 else 0
		local y = if i < 4 then 2 else 2.4
		o:enfeite("Flor", x - 0.3, x + 0.3, y - 0.1, y + 0.45, z - 0.3, z + 0.3, cores[i % 3 + 1])
	end
end

local function floricultura(o: Kit.Obra)
	local rosas = { World.vermelho, World.rosa, World.quartzo }
	local campo = { World.amarelo, World.laranja, World.branco }
	local frias = { World.roxo, World.azulClaro, World.magenta }
	-- degraus de flores na parede da esquerda
	o:caixa("Degrau", -10, -7.4, 0, 1.8, -9.5, 9.5, World.carvalho, TABUA)
	o:caixa("Degrau", -7.4, -5, 0, 0.8, -9.5, 9.5, World.carvalho, TABUA)
	local tons = { rosas, campo, frias }
	for i = 0, 7 do
		local z = -8.4 + i * 2.4
		balde(em(o, -8.8, 1.8, z, i * 20), tons[i % 3 + 1])
		balde(em(o, -6.2, 0.8, z, i * 35), tons[(i + 1) % 3 + 1])
	end
	M.jardimVertical(em(o, 10, 0, 0, 90), 14, 4.4, 10.4)
	balcao(em(o, 6.4, 0, 0, 90), 7, World.carvalho, "floricultura")
	for i, cor in { World.rosa, World.amarelo, World.vermelho } do
		local b = em(o, 6.4, 3.7, -1.6 + i * 1.1)
		b:enfeite("Buque", -0.3, 0.3, 0, 0.9, -0.3, 0.3, World.quartzo)
		b:enfeite("Buque", -0.45, 0.45, 0.9, 1.5, -0.45, 0.45, cor)
	end
	for i, z in { -8.6, 8.4 } do
		Moveis.planta(em(o, 7, 0, z, i * 40), 5)
	end
end

local function cadeiraDeBarbeiro(o: Kit.Obra, cor: Color3)
	o:coluna("Base", 0, 0, 0, 0.3, 2, ACO)
	o:coluna("Pistao", 0, 0, 0.3, 1.6, 0.6, ACO)
	o:caixa("Assento", -1.1, 1.1, 1.6, 2.2, -1.1, 1.1, cor)
	o:caixa("Encosto", -1.1, 1.1, 2.2, 5, 0.8, 1.2, cor)
	o:enfeite("Apoio", -0.5, 0.5, 5, 5.9, 0.85, 1.15, cor)
	for _, x in { -1.35, 1.1 } do
		o:enfeite("Braco", x, x + 0.25, 2.9, 3.2, -0.9, 0.9, ACO)
	end
	o:enfeite("Pedal", -0.7, 0.7, 0.7, 0.9, -2, -1.2, ACO)
end

local function barbearia(o: Kit.Obra)
	for i, z in { -7, 0, 7 } do
		-- de frente para a parede da esquerda
		local c = em(o, -5.9, 0, z, 90)
		cadeiraDeBarbeiro(c, if i == 2 then World.preto else World.vermelho:Lerp(World.preto, 0.3))
		c:caixa("Bancada", -2, 2, 2.6, 2.9, -4.1, -3, World.abeto, LENHO)
		local e = c:enfeite("Espelho", -1.6, 1.6, 4, 8.4, -4.1, -3.95, World.vidro, Mat.glass)
		e.Reflectance = 0.45
		c:enfeite("Moldura", -1.8, 1.8, 3.8, 8.6, -4.1, -4, GRAFITE)
		for k, cor in { World.azul, World.lima, World.quartzo } do
			c:enfeite("Frasco", -1.8 + k * 0.6, -1.45 + k * 0.6, 2.9, 3.8, -3.8, -3.5, cor)
		end
		c:ponto("cadeira_de_barbeiro", 0, 3, 3, 0)
	end
	balcao(em(o, 6.8, 0, -5, 90), 6, World.abeto, "barbearia")
	Moveis.sofa(em(o, 8.3, 0, 5, 90), 9, World.preto:Lerp(World.marrom, 0.4))
	for i, z in { 2.6, 7.4 } do
		Moveis.quadro(em(o, 10, 0, z, 90), 7, 3, 2.4, i + 2)
	end
end

local function arara(o: Kit.Obra, comprimento: number, semente: number)
	local m = comprimento / 2
	for _, x in { -m, m } do
		o:caixa("Arara", x - 0.12, x + 0.12, 0, 5.8, -0.12, 0.12, GRAFITE)
		o:enfeite("Arara", x - 0.12, x + 0.12, 0, 0.2, -1, 1, GRAFITE)
	end
	o:enfeite("Arara", -m, m, 5.6, 5.8, -0.1, 0.1, GRAFITE)
	local cores = { World.vermelho, World.azul, World.quartzo, World.preto, World.verde, World.amarelo, World.rosa }
	local n = math.floor(comprimento / 0.75)
	for i = 1, n do
		local x = -m + (i - 0.5) * comprimento / n
		local cor = cores[(i * 3 + semente) % #cores + 1]
		o:enfeite("Roupa", x - 0.2, x + 0.2, 2.4 + i % 3 * 0.3, 5.3, -0.85, 0.85, cor, TECIDO)
	end
end

local function manequim(o: Kit.Obra, camisa: Color3, calca: Color3)
	o:coluna("Base", 0, 0, 0, 0.25, 1.8, ACO)
	for _, x in { -0.35, 0.35 } do
		o:enfeite("Perna", x - 0.28, x + 0.28, 0.25, 2.4, -0.28, 0.28, calca, TECIDO)
	end
	o:caixa("Tronco", -0.8, 0.8, 2.4, 4.4, -0.4, 0.4, camisa, TECIDO)
	for _, x in { -1.05, 1.05 } do
		o:enfeite("Braco", x - 0.25, x + 0.25, 2.5, 4.3, -0.28, 0.28, camisa, TECIDO)
	end
	o:enfeite("Cabeca", -0.42, 0.42, 4.5, 5.4, -0.42, 0.42, World.betula)
end

local function roupas(o: Kit.Obra)
	for i, z in { -4.6, 5 } do
		arara(em(o, -5.4, 0, z, 90), 7, i * 2)
	end
	-- roupas dobradas na parede da esquerda
	for k = 0, 2 do
		local y = 2 + k * 2.2
		o:caixa("Prateleira", -10, -8.4, y, y + 0.2, -9, 9, World.carvalho, LENHO)
		for i = 0, 7 do
			local z = -8 + i * 2.2
			local cor = ({ World.azul, World.quartzo, World.vermelho, World.cinza, World.verde })[(i + k * 2) % 5 + 1]
			o:enfeite("Dobrada", -9.7, -8.6, y + 0.2, y + 0.9 + i % 2 * 0.3, z - 0.7, z + 0.7, cor, TECIDO)
		end
	end
	manequim(em(o, -6.4, 0, -9.9), World.vermelho, World.azul)
	manequim(em(o, 5.4, 0, -9.9), World.quartzo, World.preto)
	manequim(em(o, 8.2, 0, -9.7, 15), World.amarelo, World.azul)
	balcao(em(o, 6.8, 0, -4.2, 90), 6, World.carvalho, "loja_de_roupas")
	-- provadores
	for i = 0, 2 do
		o:caixa("Divisoria", 4.6, 10, 0, 8, 1 + i * 4 - 0.15, 1 + i * 4 + 0.15, World.quartzo)
	end
	for i = 0, 1 do
		local z = 3 + i * 4
		o:enfeite("Varao", 4.6, 4.8, 7.6, 7.8, z - 1.85, z + 1.85, GRAFITE)
		o:enfeite("Cortina", 4.55, 4.85, 0.5, 7.6, z - 1.85, z - 0.6, World.vermelho, TECIDO)
		local e = o:enfeite("Espelho", 9.85, 10, 1, 7, z - 1.2, z + 1.2, World.vidro, Mat.glass)
		e.Reflectance = 0.45
		o:ponto("provador", 7.4, 3, z, -90)
	end
end

-- Máquina de porta redonda; a frente é -Z.
local function maquina(o: Kit.Obra, y: number, cor: Color3)
	o:caixa("Maquina", -1.5, 1.5, y, y + 3.8, -1.3, 1.3, World.branco)
	o:enfeite("Painel", -1.4, 1.4, y + 3.1, y + 3.7, -1.38, -1.3, GRAFITE)
	o:enfeite("Visor", 0.4, 1.2, y + 3.25, y + 3.55, -1.42, -1.38, World.lima, Mat.light)
	o:disco("Porta", 0, y + 1.6, -1.36, 2.3, 0.14, ACO, false)
	o:disco("Porta", 0, y + 1.6, -1.44, 1.7, 0.12, cor, false)
end

local function lavanderia(o: Kit.Obra)
	for i = 0, 5 do
		maquina(em(o, -8.6, 0, -8.2 + i * 3.1, -90), 0, World.azulClaro)
	end
	o:caixa("Prateleira", -10, -8, 4.6, 4.8, -9.8, 9, World.carvalho, LENHO)
	for i = 0, 4 do
		local z = -8 + i * 3.6
		o:enfeite("Sabao", -9.4, -8.6, 4.8, 6, z, z + 1, ({ World.azul, World.laranja, World.verde })[i % 3 + 1])
	end
	for i = 0, 2 do
		local e = em(o, 8.6, 0, -8 + i * 3.1, 90)
		maquina(e, 0, World.vidroEscuro)
		maquina(e, 3.9, World.vidroEscuro)
	end
	o:caixa("Mesa", 5.6, 9.8, 2.9, 3.2, 1.6, 6.4, World.quartzo)
	o:caixa("Pe", 7.2, 8.2, 0, 2.9, 2.6, 5.4, ACO)
	for i, cor in { World.azul, World.quartzo, World.rosa } do
		o:enfeite("Dobrada", 6.2, 7.6, 3.2, 3.9, 0.8 + i * 1.5, 1.9 + i * 1.5, cor, TECIDO)
	end
	o:caixa("Banco", 6, 9.8, 1.4, 1.7, 8.4, 10.4, World.carvalho, TABUA)
	o:caixa("Pe", 6.4, 9.4, 0, 1.4, 9, 9.8, GRAFITE)
	o:ponto("lavadora", -4.6, 3, 0, 90)
	o:ponto("secadora", 4.6, 3, -5, -90)
end

-- móveis de loja, usados também no Teatro, nos estúdios e no Fórum
Galeria.balcao = balcao
Galeria.arara = arara
Galeria.manequim = manequim

local LOJAS: { Loja } = {
	{
		nome = "FLORICULTURA",
		x = -37,
		cor = World.folha:Lerp(World.verde, 0.4),
		parede = World.quartzo,
		piso = World.arenito,
		dentro = floricultura,
	},
	{
		nome = "BARBEARIA",
		x = -16,
		cor = World.azul:Lerp(World.preto, 0.35),
		parede = World.quartzo:Lerp(World.arenito, 0.4),
		piso = World.abeto,
		dentro = barbearia,
	},
	{
		nome = "MODA VOXEL",
		x = 16,
		cor = World.magenta:Lerp(World.preto, 0.4),
		parede = World.quartzo,
		piso = World.carvalho,
		dentro = roupas,
	},
	{
		nome = "LAVANDERIA",
		x = 37,
		cor = World.ciano:Lerp(World.preto, 0.4),
		parede = World.azulClaro:Lerp(World.quartzo, 0.6),
		piso = World.cinzaClaro,
		dentro = lavanderia,
	},
}

---------------------------------------------------------------------------------------------
-- Casca

local function casca(o: Kit.Obra)
	o:caixa("Base", -X - 0.5, X + 0.5, -1, PISO, -Z - 0.5, Z + 0.5, World.cinzaClaro)
	o:laje("Telhado", -X - 0.5, X + 0.5, -Z - 0.5, Z + 0.5, TETO, COB, World.quartzo, { ESCADA })
	for _, s in { -1, 1 } do
		local frente = { vao(-5, 5, PISO, 9.6) }
		for _, l in LOJAS do
			table.insert(frente, vao(l.x - 9, l.x - 3.6, PISO + 1.2, 7.8))
			table.insert(frente, vao(l.x - 3, l.x + 3, PISO, 8.8))
			table.insert(frente, vao(l.x + 3.6, l.x + 9, PISO + 1.2, 7.8))
		end
		local fora, dentro = World.tijolo, World.quartzo
		if s > 0 then
			fora, dentro = dentro, fora
		end
		o:parede("x", s * Z, -X - 0.5, X + 0.5, PISO, TETO, 1, fora, frente, dentro)
		for i, v in frente do
			if i > 1 then
				if i % 3 == 0 then
					M.portaDeVidro(o, "x", s * Z, v, s > 0)
				else
					vidraca(o, "x", s * Z, v, 2.7)
				end
			end
		end
		-- pilastras, cornija e, em cada loja, toldo e letreiro
		local f = em(o, 0, 0, s * (Z + 0.5), if s > 0 then 180 else 0)
		for _, x in { -47.4, -26.5, -5.9, 5.9, 26.5, 47.4 } do
			f:enfeite("Pilastra", x - 0.6, x + 0.6, 0, COB + 1.4, -0.35, 0, World.quartzo)
		end
		f:enfeite("Cornija", -X - 0.5, X + 0.5, COB - 0.4, COB + 0.2, -0.5, 0, World.quartzo)
		for _, l in LOJAS do
			local x = l.x * (if s > 0 then -1 else 1)
			f:letreiro(l.nome, x, 11.5, -0.3, 14, 1.6, l.cor, World.branco)
			f:toldo(x - 9.4, x + 9.4, 10.6, if s > 0 then 2 else 4, l.cor, World.quartzo)
		end
		local g = f:grupo("LuzDaFrente")
		for _, x in { -37, -16, 0, 16, 37 } do
			PatioPecas.luz(g:enfeite("Lampada", x - 1, x + 1, 12.7, 12.9, -1.1, -0.5, World.betula), 14, 0.35)
		end
		PatioPecas.noite(g)
	end
	for _, s in { -1, 1 } do
		local v = vao(-6, 6, PISO + 3, 5.6)
		local fora, dentro = World.tijolo, World.quartzo
		if s > 0 then
			fora, dentro = dentro, fora
		end
		o:parede("z", s * X, -Z + 0.5, Z - 0.5, PISO, TETO, 1, fora, { v }, dentro)
		vidraca(o, "z", s * X, v, 3)
		o:parede("z", s * 26.5, -Z + 0.5, Z - 0.5, PISO, TETO, 1, World.quartzo)
		o:parede("z", s * 5.5, -Z + 0.5, Z - 0.5, PISO, TETO, 1, World.tijolo)
	end
	-- poste de barbeiro
	local b = em(o, -8.2, 0, -Z - 1.2)
	b:coluna("PosteDeBarbeiro", 0, 0, 3, 7, 0.8, World.branco, false)
	for i = 0, 3 do
		b:coluna(
			"PosteDeBarbeiro",
			0,
			0,
			3.4 + i * 0.95,
			3.8 + i * 0.95,
			0.86,
			if i % 2 == 0 then World.vermelho else World.azul,
			false
		)
	end
	b:enfeite("PosteDeBarbeiro", -0.5, 0.5, 7, 7.4, -0.5, 0.7, ACO)
	b:enfeite("PosteDeBarbeiro", -0.5, 0.5, 2.6, 3, -0.5, 0.7, ACO)
end

local function passagem(o: Kit.Obra)
	o:enfeite("Piso", -5, 5, PISO, PISO + 0.05, -Z - 0.5, Z + 0.5, PracaPecas.TIJOLO, Enum.Material.Brick)
	o:lance(ESCADA[1], ESCADA[2], ESCADA[4], ESCADA[3], PISO, COB, PISO, ACO)
	o:caixa("Guarda", ESCADA[1] - 0.3, ESCADA[1], PISO, 3.4, 3, ESCADA[4], GRAFITE)
	for i, z in { -6, 4 } do
		Moveis.quadro(em(o, -5, 0, z, -90), 6, 4, 3, i + 4)
	end
	o:luminaria(-2.4, TETO, -7, 3, 1, 16, 0.3)
	o:luminaria(-2.4, TETO, 5, 3, 1, 16, 0.3)
end

-- Terraço: pérgula com mesas de um lado, jardim com sofás do outro.
local function terraco(o: Kit.Obra)
	local t = em(o, 0, COB, 0)
	for _, r in
		{
			{ -X - 0.5, X + 0.5, -Z - 0.5, -Z + 0.3 },
			{ -X - 0.5, X + 0.5, Z - 0.3, Z + 0.5 },
			{ -X - 0.5, -X + 0.3, -Z + 0.3, Z - 0.3 },
			{ X - 0.3, X + 0.5, -Z + 0.3, Z - 0.3 },
		}
	do
		t:caixa("Platibanda", r[1], r[2], 0, 1.2, r[3], r[4], World.tijolo)
	end
	for _, s in { -1, 1 } do
		t:guarda("x", s * Z, -X, X, 1.2, GRAFITE)
		t:guarda("z", s * X, -Z, Z, 1.2, GRAFITE)
	end
	t:guarda("z", ESCADA[1] - 0.3, ESCADA[3], ESCADA[4], 0, GRAFITE)
	t:guarda("z", ESCADA[2] + 0.3, ESCADA[3], ESCADA[4], 0, GRAFITE)
	t:guarda("x", ESCADA[4] + 0.2, ESCADA[1] - 0.3, ESCADA[2] + 0.3, 0, GRAFITE)
	-- guarda-corpo de verdade em volta do vão da escada
	for _, x in { ESCADA[1] - 0.3, ESCADA[2] + 0.3 } do
		local p = t:caixa("Barreira", x - 0.1, x + 0.1, 0, 3.4, ESCADA[3], ESCADA[4], GRAFITE)
		p.Transparency = 1
	end
	t:enfeite("Deque", -44, -6, 0, 0.08, -10.6, 10.6, World.carvalho, TABUA)
	-- pérgula
	for _, x in { -42, -29, -16 } do
		for _, z in { -8.6, 8.6 } do
			t:caixa("Pilar", x - 0.4, x + 0.4, 0, 9, z - 0.4, z + 0.4, World.abeto, LENHO)
		end
		t:enfeite("Viga", x - 0.3, x + 0.3, 9, 9.7, -10, 10, World.abeto, LENHO)
	end
	for i = 0, 9 do
		local z = -9 + i * 2
		t:enfeite("Ripa", -43.6, -14.4, 9.7, 10.1, z - 0.2, z + 0.2, World.carvalho, LENHO)
	end
	for i, p in { { -35.5, -4.6 }, { -22.5, -4.6 }, { -29, 4.8 } } do
		M.mesaPosta(em(t, p[1], 0.08, p[2], i * 45), World.folha)
	end
	local g = t:grupo("LuzDaPergula")
	for _, x in { -35.5, -22.5 } do
		PatioPecas.luz(g:enfeite("Lampada", x - 0.6, x + 0.6, 8.4, 9.4, -0.6, 0.6, World.betula), 22, 0.45)
	end
	PatioPecas.noite(g)
	-- jardim
	t:enfeite("Gramado", 12, 44, 0, 0.1, -10.6, 10.6, World.lima, Enum.Material.Grass)
	Moveis.sofa(em(t, 28, 0.1, 5.4), 9, World.quartzo)
	Moveis.sofa(em(t, 28, 0.1, -5.4, 180), 9, World.quartzo)
	Moveis.mesaDeCentro(em(t, 28, 0.1, 0), 5, 2.6)
	for i, p in { { 15, -8 }, { 15, 8 }, { 41, -8 }, { 41, 8 }, { -9, -8.6 } } do
		M.jardineira(em(t, p[1], 0, p[2], i * 20), 3.2, 7, 4)
	end
	Moveis.poste(em(t, 21, 0.1, 9), 9)
	Moveis.poste(em(t, 35, 0.1, -9), 9)
end

function Galeria.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	casca(o)
	passagem(o)
	terraco(o)
	for _, l in LOJAS do
		local g = em(o, l.x, PISO, 0):grupo(l.nome)
		g:enfeite("Piso", -10, 10, 0, 0.05, -Z + 0.5, Z - 0.5, l.piso, if l.x == 37 then nil else TABUA)
		-- a parede das lojas leva a cor de dentro
		for _, s in { -1, 1 } do
			local a, b = P.lados(s, 9.95, 10)
			g:enfeite(
				"Tinta",
				a,
				b,
				0,
				if math.abs(l.x) == 37 and s * l.x > 0 then 3 else TETO - PISO,
				-Z + 0.5,
				Z - 0.5,
				l.parede
			)
		end
		l.dentro(g)
		for _, z in { -6, 6 } do
			g:luminaria(0, TETO - PISO, z, 8, 1.2, 20, 0.34, true)
		end
	end
end

return Galeria
