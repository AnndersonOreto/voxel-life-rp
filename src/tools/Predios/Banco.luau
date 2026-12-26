--!strict
-- Banco Central (VOX-29), pedido de 22/12: ocupa a frente e o meio da quadra. Jardim com
-- caminho de mármore até a escadaria; prédio de dois andares; cofre no subsolo.
--
--   Térreo   saguão com átrio, informações, 5 caixas, 2 caixas eletrônicos no canto, duas
--            salas de espera e o hall dos fundos (entrada pelo estacionamento). Só para
--            funcionários: área atrás dos caixas (portas pelo saguão e pelo hall), copa,
--            tesouraria e a escada do cofre.
--   2º andar gerência, reuniões, investimentos, crédito, contabilidade e diretoria.
--   Subsolo  escada -> corredor -> grade -> sala da segurança -> porta redonda -> cofre;
--            ao lado, os cofres particulares.
--
-- Lote de 131 x 112 studs; o prédio tem 108 x 60, mais o pórtico. Medidas em coordenadas da
-- obra (Kit): z = -60 é a beira da calçada e z = 48 é a parede dos fundos.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local MARMORE = Enum.Material.Marble

local Banco = {}

Banco.LARGURA = 131
Banco.FUNDO = 112

local PAREDE = World.arenito
local INTERNA = World.quartzo:Lerp(World.arenito, 0.45)
local PEDRA = World.quartzo
local MADEIRA = World.abeto
local OURO = World.latao
local ACO = World.pedra
local MARCA = World.azul
local EQUIPE: Kit.Portas = { Acesso = "funcionarios" }
local COFRE: Kit.Portas = { Acesso = "cofre" }

local PISO = 4.2 -- térreo, acima da calçada
local TETO = PISO + 14
local PISO2 = PISO + 15
local TETO2 = PISO2 + 12
local TOPO = TETO2 + 4.5 -- alto da platibanda
local SUB = -15 -- piso do subsolo
local TETO_SUB = -3

-- Escada do cofre: furo no térreo (x, z). Desce de x = 24 até x = -6.
local FURO_COFRE = { -6, 24, 39, 47 }
local FURO_ATRIO = { -16, 16, -7, 15 }
local FURO_ESCADA = { 43, 53, -11.5, 22 }

-- Terreno que sai para o subsolo: x0, x1, y0, y1, z0, z1.
Banco.SUBSOLO = { -33, 31, SUB - 3, -0.6, -13, 50 }

local function em(o: Kit.Obra, x: number, y: number, z: number, graus: number?): Kit.Obra
	return o:em(CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(graus or 0), 0))
end

-- Placa pequena virada para `graus` (0 = para a rua).
local function placa(o: Kit.Obra, texto: string, x: number, y: number, z: number, graus: number, largura: number)
	em(o, x, y, z, graus):letreiro(texto, 0, 0, 0, largura, 1.5, MARCA, World.branco)
end

---------------------------------------------------------------------------------------------
-- Fora

local function jardim(o: Kit.Obra)
	-- caminho de mármore da calçada até a escadaria
	o:caixa("Caminho", -10, 10, -0.6, 0.08, -60, -32, PEDRA, MARMORE)
	for _, s in { -1, 1 } do
		o:enfeite("Faixa", s * 8.6 - 0.5, s * 8.6 + 0.5, 0.05, 0.12, -60, -32, World.cinza, MARMORE)
	end
	for i = 0, 3 do
		local z = -56 + i * 7
		o:enfeite("Faixa", -8.1, 8.1, 0.05, 0.12, z - 0.25, z + 0.25, World.cinza, MARMORE)
	end
	local grama = Enum.Material.Grass
	local folhas = Enum.Material.Grass
	local flores = { World.vermelho, World.amarelo, World.branco }
	for _, s in { -1, 1 } do
		local function caixa(
			nome: string,
			a: number,
			b: number,
			y0: number,
			y1: number,
			z0: number,
			z1: number,
			cor,
			mat
		)
			return o:caixa(nome, math.min(s * a, s * b), math.max(s * a, s * b), y0, y1, z0, z1, cor, mat)
		end
		-- gramados: na frente e ao lado da escadaria
		caixa("Gramado", 11, 65.5, -0.6, 0.35, -58.5, -35, World.lima, grama)
		caixa("Gramado", 35, 65.5, -0.6, 0.35, -35, -15, World.lima, grama)
		-- cercas-vivas
		caixa("CercaViva", 11.2, 12.6, 0.3, 2.4, -57, -35.4, World.folha, folhas)
		caixa("CercaViva", 11.2, 65.3, 0.3, 2.4, -58.3, -57, World.folha, folhas)
		caixa("CercaViva", 64, 65.3, 0.3, 2.4, -57, -15.2, World.folha, folhas)
		-- fonte com canteiros em volta
		local fonte = em(o, s * 38, 0.35, -46)
		Moveis.fonte(fonte, 11)
		for _, d in { -1, 1 } do
			Moveis.canteiro(em(o, s * 38 + d * 10.5, 0.35, -46), 3.6, 11, flores)
		end
		Moveis.canteiro(em(o, s * 38, 0.35, -36.8), 12, 2.6, flores)
		Moveis.canteiro(em(o, s * 38, 0.35, -55), 12, 2.6, flores)
		-- árvores em pares iguais dos dois lados
		for i, p in { { 19, -52 }, { 19, -41 }, { 57.5, -52 }, { 57.5, -39 }, { 48, -24 } } do
			Moveis.arvore(em(o, s * p[1], 0.35, p[2], i * 40), if i <= 2 then 12 else 16, if i <= 2 then 6.5 else 9)
		end
		-- bancos e postes na beira do caminho
		for _, z in { -53, -39 } do
			Moveis.bancoDePraca(em(o, s * 9.2, 0.1, z, s * 90))
		end
		Moveis.poste(em(o, s * 9.6, 0.1, -46), 9)
		Moveis.poste(em(o, s * 27, 0, -33.6), 9)
		-- corredor lateral até o estacionamento
		caixa("Gramado", 55, 58.6, -0.6, 0.35, -14, 47, World.lima, grama)
		caixa("CercaViva", 57.2, 58.4, 0.3, 2.2, -13.6, 46.6, World.folha, folhas)
		Moveis.poste(em(o, s * 66, -0.2, 2), 9)
		Moveis.poste(em(o, s * 66, -0.2, 36), 9)
	end
	-- fundos: gramado entre o prédio e a empresa da esquina
	o:caixa("Gramado", -30, 65, -0.6, 0.35, 52, 58, World.lima, grama)
	o:caixa("CercaViva", -30, 65, 0.3, 3, 57, 58, World.folha, folhas)
end

local function portico(o: Kit.Obra)
	o:lance(-24, 24, -32, -20, 0, PISO, -1, PEDRA)
	for _, s in { -1, 1 } do
		local a, b = math.min(s * 24, s * 32), math.max(s * 24, s * 32)
		o:caixa("Muro", a, b, -1, PISO + 0.6, -32, -20, PEDRA)
		o:enfeite("Friso", a - 0.3, b + 0.3, PISO + 0.6, PISO + 1.1, -32.4, -20, World.cinzaClaro)
		o:coluna("Urna", s * 28, -28.5, PISO + 1.1, PISO + 3.6, 3.4, World.cinzaClaro)
		o:enfeite(
			"Planta",
			s * 28 - 1.5,
			s * 28 + 1.5,
			PISO + 3.3,
			PISO + 6,
			-30,
			-27,
			World.folha,
			Enum.Material.Grass
		)
	end
	o:caixa("Portico", -32, 32, -0.2, PISO, -20, -12, PEDRA, MARMORE)
	-- seis colunas da altura dos dois andares
	for _, x in { -28, -17, -7, 7, 17, 28 } do
		o:caixa("BaseDaColuna", x - 2.1, x + 2.1, PISO, PISO + 1, -19.8, -15.6, PEDRA)
		o:coluna("BaseDaColuna", x, -17.7, PISO + 1, PISO + 1.7, 4, OURO)
		o:coluna("Coluna", x, -17.7, PISO + 1.7, TETO2 - 3, 3.1, World.branco)
		o:coluna("Capitel", x, -17.7, TETO2 - 3, TETO2 - 2.3, 3.8, OURO, false)
		o:caixa("Capitel", x - 2.2, x + 2.2, TETO2 - 2.3, TETO2 - 1, -19.9, -15.5, PEDRA)
	end
	o:caixa("Viga", -32, 32, TETO2 - 1, TOPO, -20, -12, PAREDE)
	o:enfeite("Friso", -32.4, 32.4, TETO2 - 1, TETO2 - 0.4, -20.4, -12, PEDRA)
	o:enfeite("Friso", -33, 33, TOPO, TOPO + 0.8, -21, -12, PEDRA)
	o:letreiro("BANCO CENTRAL", 0, TETO2 + 2, -20, 38, 3.4, PAREDE, MARCA)
	o:frontao(-32, 32, TOPO + 0.8, TOPO + 10.6, -20.2, -13, PAREDE)
	o:frontao(-33.4, 33.4, TOPO + 0.8, TOPO + 11.6, -21.2, -20.2, PEDRA)
	o:frontao(-28, 28, TOPO + 1.8, TOPO + 9.8, -21.4, -21.2, World.azulClaro)
	o:disco("Brasao", 0, TOPO + 4.8, -21.6, 6, 0.4, OURO)
	o:letreiro("$", 0, TOPO + 4.8, -21.8, 3.4, 4.2, OURO, MARCA)
	-- lanternas do pórtico (acendem à noite)
	local g = o:grupo("LuzDoPortico")
	for _, x in { -12, 12 } do
		local l = g:enfeite("Lampada", x - 0.8, x + 0.8, TETO2 - 5, TETO2 - 3, -16.8, -15.2, World.betula)
		g:enfeite("Corrente", x - 0.1, x + 0.1, TETO2 - 3, TETO2 - 1, -16.1, -15.9, OURO)
		l:SetAttribute("Lampada", true)
		local luz = Instance.new("PointLight")
		luz.Range = 34
		luz.Brightness = 0.8
		luz.Color = Color3.fromRGB(255, 226, 180)
		luz.Enabled = false
		luz.Parent = l
	end
	CollectionService:AddTag(g.pai, Kit.TAG_LUZ)
end

-- Parede de fora, com as janelas dos dois andares. `dentro`: 1 se o lado de dentro é +pos.
local function paredeDeFora(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	a0: number,
	a1: number,
	dentro: number,
	terreo: { { number } },
	segundo: { { number } },
	portas: { Kit.Vao }?
)
	local vaos: { Kit.Vao } = {}
	local janelas: { Kit.Vao } = {}
	for _, j in terreo do
		table.insert(janelas, { j[1], j[2], PISO + 3, PISO + 11.5 })
	end
	for _, j in segundo do
		table.insert(janelas, { j[1], j[2], PISO2 + 2.6, PISO2 + 9.4 })
	end
	for _, v in janelas do
		table.insert(vaos, v)
		o:janela(eixo, pos, v, OURO, PEDRA)
	end
	for _, v in portas or {} do
		table.insert(vaos, v)
	end
	if dentro > 0 then
		o:parede(eixo, pos, a0, a1, PISO, TOPO, 1, PAREDE, vaos, INTERNA)
	else
		o:parede(eixo, pos, a0, a1, PISO, TOPO, 1, INTERNA, vaos, PAREDE)
	end
end

local function casca(o: Kit.Obra)
	-- chão da quadra toda (com o furo da escada) e base do prédio
	o:laje("Calcamento", -75, 71, -62, 119, TETO_SUB, -0.2, World.cinzaClaro, { FURO_COFRE }, Mat.sidewalk)
	o:laje("Base", -54, 54, -12, 48, -0.2, PISO, PEDRA, { FURO_COFRE })
	o:enfeite("Embasamento", -54.4, -32, 0, PISO, -12.4, -12, World.cinzaClaro)
	o:enfeite("Embasamento", 32, 54.4, 0, PISO, -12.4, -12, World.cinzaClaro)

	local entrada = { -5, 5, PISO, PISO + 10 }
	local fundos = { -46, -38, PISO, PISO + 9 }
	paredeDeFora(
		o,
		"x",
		-11.5,
		-54,
		54,
		1,
		{ { -50, -45 }, { -40, -35 }, { -25, -20 }, { -14, -9 }, { 9, 14 }, { 20, 25 }, { 35, 40 }, { 45, 50 } },
		{
			{ -50, -45 },
			{ -40, -35 },
			{ -25, -20 },
			{ -14, -9 },
			{ -2.5, 2.5 },
			{ 9, 14 },
			{ 20, 25 },
			{ 35, 40 },
			{ 45, 50 },
		},
		{ entrada }
	)
	paredeDeFora(
		o,
		"x",
		47.5,
		-54,
		54,
		-1,
		{ { 34, 39 }, { 44, 49 } },
		{ { -49, -44 }, { -37, -32 }, { -18, -13 }, { -6, -1 }, { 6, 11 }, { 19, 24 }, { 31, 36 }, { 43, 48 } },
		{ fundos }
	)
	paredeDeFora(
		o,
		"z",
		-53.5,
		-11,
		47,
		1,
		{ { 5, 10 }, { 14, 19 }, { 27, 32 }, { 38, 43 } },
		{ { -8, -3 }, { 4, 9 }, { 19, 24 }, { 33, 38 }, { 40, 45 } }
	)
	paredeDeFora(
		o,
		"z",
		53.5,
		-11,
		47,
		-1,
		{ { 27, 32 }, { 38, 43 } },
		{ { -8, -3 }, { 3, 8 }, { 14, 19 }, { 31, 36 }, { 40, 45 } }
	)
	o:portaNoVao("x", -11.5, entrada, MARCA, OURO, true)
	o:portaNoVao("x", 47.5, fundos, MARCA, OURO, true, true)

	-- frisos e pilastras em volta
	for _, y in { TETO - 0.4, TOPO - 1.2 } do
		local alto = if y > TETO then 1.8 else 1
		o:enfeite("Friso", -54.7, -32, y, y + alto, -12.7, -12, PEDRA)
		o:enfeite("Friso", 32, 54.7, y, y + alto, -12.7, -12, PEDRA)
		o:enfeite("Friso", -54.7, 54.7, y, y + alto, 48, 48.7, PEDRA)
		o:enfeite("Friso", -54.7, -54, y, y + alto, -12, 48, PEDRA)
		o:enfeite("Friso", 54, 54.7, y, y + alto, -12, 48, PEDRA)
	end
	for _, s in { -1, 1 } do
		for _, x in { 33.2, 42.5, 52.6 } do
			o:enfeite("Pilastra", s * x - 1, s * x + 1, PISO, TOPO - 1.2, -12.5, -12, PEDRA)
		end
		for _, z in { -10.8, 11.7, 25.5, 46.6 } do
			local a, b = math.min(s * 54, s * 54.5), math.max(s * 54, s * 54.5)
			o:enfeite("Pilastra", a, b, PISO, TOPO - 1.2, z - 1, z + 1, PEDRA)
		end
	end

	-- escadinha e marquise da entrada dos fundos
	o:caixa("Patamar", -48, -36, -0.2, PISO, 48, 51, PEDRA)
	o:lance(-48, -36, 58, 51, 0, PISO, -0.5, PEDRA)
	o:caixa("Marquise", -48.5, -35.5, PISO + 10.2, PISO + 11, 48, 53, PEDRA)
	placa(o, "BANCO CENTRAL", -42, PISO + 12, 48.1, 180, 12)

	-- laje do 2º andar e telhado com claraboia sobre o átrio
	o:laje("Laje", -53, 53, -11, 47, TETO, PISO2, INTERNA, { FURO_ATRIO, FURO_ESCADA })
	local claraboia = { -12, 12, -4, 12 }
	o:laje("Telhado", -53, 53, -11, 47, TETO2, TETO2 + 1, INTERNA, { claraboia })
	o:laje("Manta", -53, 53, -11, 47, TETO2 + 1, TETO2 + 1.2, World.cinza, { claraboia })
	o:vidro(-12, 12, TETO2 + 0.6, TETO2 + 0.9, -4, 12)
	for i = 0, 4 do
		o:enfeite("Caixilho", -12 + i * 6 - 0.2, -12 + i * 6 + 0.2, TETO2 + 0.3, TETO2 + 1.4, -4, 12, OURO)
	end
	for i = 0, 2 do
		o:enfeite("Caixilho", -12, 12, TETO2 + 0.3, TETO2 + 1.4, -4 + i * 8 - 0.2, -4 + i * 8 + 0.2, OURO)
	end
	for _, x in { -38, 38 } do
		for _, z in { 18, 36 } do
			o:enfeite("ArCondicionado", x - 3, x + 3, TETO2 + 1.2, TETO2 + 4.2, z - 2, z + 2, World.branco)
			o:coluna("Ventilador", x, z, TETO2 + 4.2, TETO2 + 4.4, 3, World.cinza, false)
		end
	end
	-- bandeiras no alto
	for _, s in { -1, 1 } do
		o:coluna("Mastro", s * 43, -8, TETO2 + 1, TOPO + 13, 0.4, World.cinzaClaro, false)
		o:enfeite("Bandeira", s * 43 + 0.2, s * 43 + 7, TOPO + 8.4, TOPO + 12.4, -8.05, -7.95, MARCA)
		o:enfeite("Bandeira", s * 43 + 2.6, s * 43 + 4.6, TOPO + 9.4, TOPO + 11.4, -8.1, -7.9, OURO)
	end
end

---------------------------------------------------------------------------------------------
-- Térreo

local function pisoDeMarmore(o: Kit.Obra)
	local y = PISO
	o:enfeite("Marmore", -53, 53, y, y + 0.05, -11, 22, PEDRA, MARMORE)
	-- moldura escura com filete dourado em volta do átrio, e medalhão na entrada
	local function moldura(x0: number, x1: number, z0: number, z1: number, w: number, cor: Color3, h: number)
		o:enfeite("Faixa", x0, x1, y, y + h, z0, z0 + w, cor, MARMORE)
		o:enfeite("Faixa", x0, x1, y, y + h, z1 - w, z1, cor, MARMORE)
		o:enfeite("Faixa", x0, x0 + w, y, y + h, z0 + w, z1 - w, cor, MARMORE)
		o:enfeite("Faixa", x1 - w, x1, y, y + h, z0 + w, z1 - w, cor, MARMORE)
	end
	moldura(-20, 20, -10, 19, 1.4, World.cinza, 0.08)
	moldura(-18.4, 18.4, -8.4, 17.4, 0.3, OURO, 0.09)
	for _, s in { -1, 1 } do
		moldura(s * 42 - 10.5, s * 42 + 10.5, 2, 21, 0.8, World.cinza, 0.08)
	end
	o:coluna("Medalhao", 0, -3.4, y, y + 0.1, 9.6, OURO, false)
	o:coluna("Medalhao", 0, -3.4, y, y + 0.12, 9, World.cinza, false).Material = MARMORE
	o:coluna("Medalhao", 0, -3.4, y, y + 0.14, 6.6, OURO, false)
	o:coluna("Medalhao", 0, -3.4, y, y + 0.16, 6, PEDRA, false).Material = MARMORE
	o:enfeite("Medalhao", -1.4, 1.4, y, y + 0.18, -4.8, -2, MARCA).CFrame *= CFrame.Angles(0, math.pi / 4, 0)
end

local function coluna(o: Kit.Obra, x: number, z: number, y1: number)
	o:caixa("BaseDaColuna", x - 1.4, x + 1.4, PISO, PISO + 1.2, z - 1.4, z + 1.4, World.cinza, MARMORE)
	o:coluna("BaseDaColuna", x, z, PISO + 1.2, PISO + 1.6, 2.5, OURO, false)
	o:coluna("Coluna", x, z, PISO + 1.2, y1, 1.9, PEDRA).Material = MARMORE
	o:coluna("Capitel", x, z, y1 - 1.4, y1 - 0.8, 2.5, OURO, false)
	o:enfeite("Capitel", x - 1.4, x + 1.4, y1 - 0.8, y1, z - 1.4, z + 1.4, PEDRA)
end

local function informacoes(o: Kit.Obra)
	local y = PISO
	-- balcão em U aberto para os fundos
	o:caixa("Balcao", -6, 6, y, y + 3.3, 4, 5.4, MADEIRA)
	o:caixa("Balcao", -6, -4.6, y, y + 3.3, 5.4, 9, MADEIRA)
	o:caixa("Balcao", 4.6, 6, y, y + 3.3, 5.4, 9, MADEIRA)
	o:caixa("Tampo", -6.4, 6.4, y + 3.3, y + 3.7, 3.6, 5.6, PEDRA, MARMORE)
	o:caixa("Tampo", -6.4, -4.4, y + 3.3, y + 3.7, 5.6, 9.2, PEDRA, MARMORE)
	o:caixa("Tampo", 4.4, 6.4, y + 3.3, y + 3.7, 5.6, 9.2, PEDRA, MARMORE)
	o:enfeite("Filete", -6.06, 6.06, y + 0.4, y + 0.6, 3.94, 5.4, OURO)
	o:enfeite("Filete", -6.06, 6.06, y + 2.8, y + 3, 3.94, 5.4, OURO)
	o:letreiro("Informações", 0, y + 1.7, 3.95, 7, 1.5, MARCA, World.branco)
	o:enfeite("Tela", 1.6, 3.8, y + 4.2, y + 5.5, 4.6, 4.8, World.preto)
	o:enfeite("Tela", 2.55, 2.85, y + 3.7, y + 4.3, 4.6, 4.8, World.cinza)
	Moveis.cadeira(em(o, 0, y, 7), MARCA)
	o:ponto("informacoes", 0, y + 3, 1.8, 180)
end

local function caixas(o: Kit.Obra)
	local y = PISO
	-- parede dos fundos do saguão: vão dos caixas e as portas dos funcionários
	local portaE, portaD = { -28, -24, y, y + 8.5 }, { 24, 28, y, y + 8.5 }
	o:parede("x", 22.5, -30, 30, y, TETO, 1, INTERNA, { { -21.5, 21.5, y, y + 10.5 }, portaE, portaD })
	for _, v in { portaE, portaD } do
		o:comPortas(EQUIPE):portaNoVao("x", 22.5, v, MADEIRA, OURO)
		placa(o, "Funcionários", (v[1] + v[2]) / 2, y + 10, 22, 0, 5.6)
	end
	o:caixa("Balcao", -21.5, 21.5, y, y + 3.4, 21.6, 23.4, MADEIRA)
	o:caixa("Tampo", -21.5, 21.5, y + 3.4, y + 3.8, 21, 24, PEDRA, MARMORE)
	o:enfeite("Filete", -21.5, 21.5, y + 0.3, y + 0.5, 21.5, 21.6, OURO)
	o:enfeite("Viga", -21.5, 21.5, y + 10.1, y + 10.7, 21.8, 23.2, OURO)
	o:enfeite("Viga", -21.5, 21.5, y + 10.7, y + 13, 21.8, 22, MARCA)
	for i = 0, 5 do
		local x = -21.5 + i * 8.6
		o:caixa("Montante", x - 0.3, x + 0.3, y + 3.8, y + 10.1, 22.2, 22.8, OURO)
	end
	for i = 1, 5 do
		local x = -21.5 + (i - 0.5) * 8.6
		o:enfeite("Almofada", x - 3.4, x + 3.4, y + 0.8, y + 3, 21.45, 21.6, World.marrom)
		o:enfeite("Almofada", x - 3, x + 3, y + 1.1, y + 2.7, 21.4, 21.5, MADEIRA)
		o:vidro(x - 4, x - 1.1, y + 3.8, y + 8.6, 22.4, 22.6)
		o:vidro(x + 1.1, x + 4, y + 3.8, y + 8.6, 22.4, 22.6)
		o:vidro(x - 1.1, x + 1.1, y + 5.2, y + 8.6, 22.4, 22.6)
		-- quem está no saguão olha para +Z: o caixa 1 fica à esquerda dele (+X)
		o:letreiro(`Caixa {6 - i}`, x, y + 9.3, 22.4, 4.6, 1.3, MARCA, World.branco)
		o:enfeite("Tela", x + 1.6, x + 3.6, y + 4.3, y + 5.5, 23.2, 23.4, World.preto)
		Moveis.cadeira(em(o, x, y, 26), MARCA)
		o:ponto("caixa", x, y + 3, 19, 180)
	end
	-- fila com cordas
	for _, z in { 13, 16.5 } do
		for _, x in { -12, -6, 6, 12 } do
			o:coluna("Fila", x, z, y, y + 0.25, 1.2, OURO, false)
			o:coluna("Fila", x, z, y, y + 3.2, 0.3, OURO, false)
		end
		o:enfeite("Corda", -12, -6, y + 2.7, y + 2.95, z - 0.12, z + 0.12, World.vermelho)
		o:enfeite("Corda", 6, 12, y + 2.7, y + 2.95, z - 0.12, z + 0.12, World.vermelho)
	end
end

local function espera(o: Kit.Obra, x: number, z: number)
	Moveis.tapete(em(o, x, PISO, z), 11, 14, MARCA)
	Moveis.sofa(em(o, x, PISO, z - 5.4, 180), 9, MARCA)
	Moveis.sofa(em(o, x, PISO, z + 5.4, 0), 9, MARCA)
	Moveis.mesaDeCentro(em(o, x, PISO, z), 5, 2.6)
end

local function saguao(o: Kit.Obra)
	local y = PISO
	pisoDeMarmore(o)
	for _, s in { -1, 1 } do
		for _, z in { -8, 4, 16 } do
			coluna(o, s * 17.5, z, TETO)
		end
		for _, z in { -8, 6, 20 } do
			coluna(o, s * 31, z, TETO)
		end
		-- lambri e rodateto
		local a, b = math.min(s * 53, s * 52.8), math.max(s * 53, s * 52.8)
		if s < 0 then
			o:enfeite("Lambri", a, b, y, y + 2.4, -11, 22, World.cinza, MARMORE)
		end
		o:enfeite("Rodateto", a - 0.2, b + 0.2, TETO - 1, TETO, -11, 22, OURO)
	end
	o:enfeite("Rodateto", -53, 53, TETO - 1, TETO, -11, -10.6, OURO)
	o:enfeite("Rodateto", -30, 30, TETO - 1, TETO, 21.6, 22, OURO)
	-- borda dourada do átrio
	local f = FURO_ATRIO
	o:enfeite("Borda", f[1], f[2], TETO - 0.3, PISO2, f[3], f[3] + 0.15, OURO)
	o:enfeite("Borda", f[1], f[2], TETO - 0.3, PISO2, f[4] - 0.15, f[4], OURO)
	o:enfeite("Borda", f[1], f[1] + 0.15, TETO - 0.3, PISO2, f[3], f[4], OURO)
	o:enfeite("Borda", f[2] - 0.15, f[2], TETO - 0.3, PISO2, f[3], f[4], OURO)
	Moveis.lustre(em(o, 0, 0, 5), TETO + 3, TETO2, 10, 40)

	informacoes(o)
	caixas(o)

	-- canto dos caixas eletrônicos, à direita de quem sai (parede oeste)
	for _, z in { -7.6, -2.4 } do
		Moveis.caixaEletronico(em(o, -51.4, y, z, -90))
	end
	placa(o, "Caixas eletrônicos", -52.8, y + 9.2, -5, -90, 10)
	o:caixa("Mureta", -53, -44, y, y + 3.4, 0.8, 1.6, World.cinza, MARMORE)
	o:enfeite("Tampo", -53, -43.8, y + 3.4, y + 3.7, 0.6, 1.8, OURO)
	o:coluna("Fila", -45, -5, y, y + 3.2, 0.3, OURO, false)

	-- salas de espera dos dois lados
	espera(o, -42, 11.5)
	espera(o, 37.4, 6)
	for _, p in
		{
			{ -51, 20 },
			{ -33.5, 20 },
			{ 33.6, 17 },
			{ 41, 17 },
			{ 33.6, -9 },
			{ -33.6, -9 },
			{ -22, 19.5 },
			{ 22, 19.5 },
		}
	do
		Moveis.planta(em(o, p[1], y, p[2]), 7)
	end
	-- escadaria para o 2º andar, encostada na parede leste
	o:lance(43.6, 52.8, -4, 22, y, PISO2, y, PEDRA, MARCA)
	for _, x in { 43.8 } do
		o:barra("Corrimao", Vector3.new(x, y + 4.2, -4.5), Vector3.new(x, PISO2 + 3.6, 21), 0.35, 0.35, OURO)
		for i = 0, 5 do
			local z = -4 + i * 5
			local alto = y + (z + 5) * 15 / 26
			o:enfeite("Balaustre", x - 0.15, x + 0.15, alto - 0.6, alto + 3.2, z - 0.15, z + 0.15, OURO)
		end
	end
	placa(o, "Escritórios: 2º andar", 48.2, y + 11.8, -11, 180, 9)

	for _, x in { -42, -24, 24, 37 } do
		for _, z in { -4, 12 } do
			o:luminaria(x, TETO, z, 5, 3, 26, 0.35)
		end
	end
end

-- Divide a frente (z = 22) dos fundos, nas pontas, e fecha os lados da área dos funcionários.
local function fundosDoTerreo(o: Kit.Obra)
	local y = PISO
	local passagem = { -48, -35, y, y + 10.5 }
	o:parede("x", 22.5, -53, -30, y, TETO, 1, INTERNA, { passagem })
	o:parede("x", 22.5, 30, 53, y, TETO, 1, INTERNA)
	o:enfeite("Batente", -48.6, -48, y, y + 11.1, 21.7, 23.3, OURO)
	o:enfeite("Batente", -35, -34.4, y, y + 11.1, 21.7, 23.3, OURO)
	o:enfeite("Batente", -48, -35, y + 10.5, y + 11.1, 21.7, 23.3, OURO)
	placa(o, "Estacionamento", -41.5, y + 12, 21.9, 0, 9)
	placa(o, "Saguão", -41.5, y + 12, 23.1, 180, 6)

	local ladoE, ladoD = { 27, 31, y, y + 8.5 }, { 27, 31, y, y + 8.5 }
	o:parede("z", -30.5, 23, 47, y, TETO, 1, INTERNA, { ladoE })
	o:parede("z", 30.5, 23, 47, y, TETO, 1, INTERNA, { ladoD })
	o:comPortas(EQUIPE):portaNoVao("z", -30.5, ladoE, MADEIRA, OURO)
	o:comPortas(EQUIPE):portaNoVao("z", 30.5, ladoD, MADEIRA, OURO, false, false)
	placa(o, "Funcionários", -31.1, y + 10, 29, 90, 5.6)

	-- hall dos fundos
	o:enfeite("Marmore", -53, -31, y, y + 0.05, 23, 47, PEDRA, MARMORE)
	Moveis.tapete(em(o, -42, y, 34.6), 7, 21, MARCA)
	Moveis.quadro(em(o, -31, y, 40, 90), 6.4, 8, 5, 0)
	Moveis.sofa(em(o, -33.2, y, 40, 90), 8, MARCA)
	for _, p in { { -51, 25 }, { -51, 45 }, { -33, 45 } } do
		Moveis.planta(em(o, p[1], y, p[2]), 7)
	end
	o:luminaria(-42, TETO, 29, 5, 3, 26, 0.35)
	o:luminaria(-42, TETO, 41, 5, 3, 26, 0.35)

	-- atrás dos caixas
	o:enfeite("Carpete", -30, 30, y, y + 0.05, 24, 38, World.cinza, Enum.Material.Fabric)
	for _, x in { -12, 0, 12 } do
		Moveis.escrivaninha(em(o, x, y, 33.4), 8, MADEIRA)
		Moveis.cadeira(em(o, x, y, 35.9), World.preto)
	end
	Moveis.arquivo(em(o, -25.4, y, 36.4), 3)
	for _, x in { -20, 0, 20 } do
		o:luminaria(x, TETO, 30, 5, 3, 26, 0.35)
	end

	-- parede de trás: tesouraria e escada do cofre
	local tesouraria = { -19, -15, y, y + 8.5 }
	local cofre = { 24.6, 28.6, y, y + 8.5 }
	o:parede("x", 38.4, -30, 30, y, TETO, 1, INTERNA, { tesouraria, cofre })
	o:comPortas(EQUIPE):portaNoVao("x", 38.4, tesouraria, MADEIRA, OURO)
	o:comPortas(COFRE):portaNoVao("x", 38.4, cofre, ACO, World.cinza, false, true)
	placa(o, "Tesouraria", -17, y + 10, 37.8, 0, 5)
	placa(o, "Cofre: acesso restrito", 24.4, y + 10, 37.8, 0, 9)
	o:parede("z", -6.5, 38.9, 47, y, TETO, 1, INTERNA)
	Moveis.mesaDoCofre(em(o, -24.6, y, 43.6), false)
	Moveis.arquivo(em(o, -11.8, y, 45.6), 3)
	o:luminaria(-18, TETO, 43, 5, 3, 24, 0.35)
	-- escada do cofre: corre em x, de 24 até -6
	local e = em(o, 0, 0, 0, -90)
	e:lance(FURO_COFRE[3] + 0.1, FURO_COFRE[4] - 0.1, -FURO_COFRE[2], -FURO_COFRE[1], y, SUB, SUB, World.cinzaClaro)
	for _, z in { 39.3, 46.7 } do
		o:barra("Corrimao", Vector3.new(24, y + 3.4, z), Vector3.new(-6, SUB + 3.4, z), 0.3, 0.3, World.cinza)
	end
	o:luminaria(20, TETO, 43, 5, 3, 28, 0.4)
	o:luminaria(3, TETO, 43, 5, 3, 28, 0.4)

	-- copa dos funcionários
	o:enfeite("Piso", 31, 53, y, y + 0.05, 23, 47, World.betula)
	o:caixa("Pia", 33, 45, y, y + 3.4, 23, 25.4, World.cinzaClaro)
	o:caixa("Tampo", 32.8, 45.2, y + 3.4, y + 3.7, 23, 25.7, World.cinza)
	o:enfeite("Armario", 33, 45, y + 6.4, y + 9.6, 23, 24.4, MADEIRA)
	o:enfeite("Cafeteira", 41, 42.6, y + 3.7, y + 5.4, 23.4, 24.8, World.preto)
	o:caixa("Geladeira", 46, 49.4, y, y + 7.4, 23, 25.8, World.branco)
	o:enfeite("Puxador", 46.4, 46.6, y + 3, y + 5.4, 25.8, 26, World.cinza)
	o:coluna("Mesa", 43, 36, y + 2.7, y + 3.1, 6, MADEIRA)
	o:coluna("Mesa", 43, 36, y, y + 2.7, 0.8, World.cinza)
	for i = 0, 3 do
		local g = i * 90
		local c = em(o, 43, y, 36, g):em(CFrame.new(0, 0, 4))
		Moveis.cadeira(c, World.vermelho)
	end
	o:luminaria(42, TETO, 30, 5, 3, 26, 0.35)
	o:luminaria(42, TETO, 41, 5, 3, 26, 0.35)
end

---------------------------------------------------------------------------------------------
-- 2º andar

-- Divisória de vidro com rodapé de madeira e a parte de cima fechada; `portas` = { a0, a1 }.
local function divisoria(o: Kit.Obra, eixo: string, pos: number, a0: number, a1: number, portas: { { number } })
	local y = PISO2
	local vaos: { Kit.Vao } = {}
	for _, p in portas do
		table.insert(vaos, { p[1], p[2], y, y + 8.5 })
	end
	o:parede(eixo, pos, a0, a1, y, y + 1.4, 0.5, MADEIRA, vaos)
	o:parede(eixo, pos, a0, a1, y + 9, TETO2, 0.5, INTERNA)
	for _, r in Kit.recortar(a0, a1, y + 1.4, y + 9, vaos) do
		if eixo == "x" then
			o:vidro(r[1], r[2], r[3], r[4], pos - 0.1, pos + 0.1)
		else
			o:vidro(pos - 0.1, pos + 0.1, r[3], r[4], r[1], r[2])
		end
	end
	local f = o:naParede(eixo, pos, (a0 + a1) / 2)
	local m = (a1 - a0) / 2
	f:enfeite("Travessa", -m, m, y + 8.8, y + 9.2, -0.35, 0.35, OURO)
	local n = math.max(1, math.floor((a1 - a0) / 8))
	for i = 0, n do
		local a = a0 + (a1 - a0) * i / n
		local livre = true
		for _, p in portas do
			if a > p[1] - 0.6 and a < p[2] + 0.6 then
				livre = false
			end
		end
		if livre then
			local g = o:naParede(eixo, pos, a)
			g:enfeite("Montante", -0.2, 0.2, y, y + 9, -0.3, 0.3, OURO)
		end
	end
	for _, v in vaos do
		o:portaNoVao(eixo, pos, v, MADEIRA, OURO, false, eixo == "z" and pos < 0)
	end
end

local function segundoAndar(o: Kit.Obra)
	local y = PISO2
	-- galeria e corredor em mármore; salas com carpete
	o:laje("Marmore", -22.5, 22.5, -11, 28, y, y + 0.05, PEDRA, { FURO_ATRIO }, MARMORE)
	o:laje("Marmore", 22.5, 53, 21.5, 28, y, y + 0.05, PEDRA, {}, MARMORE)
	local carpete = Enum.Material.Fabric
	o:enfeite("Carpete", -53, -22.7, y, y + 0.05, -11, 47, World.cinza, carpete)
	o:enfeite("Carpete", 22.7, 42.4, y, y + 0.05, -11, 21.3, World.cinza, carpete)
	o:enfeite("Carpete", -22.3, 53, y, y + 0.05, 28.4, 47, World.cinza, carpete)
	local f = FURO_ATRIO
	o:guarda("z", f[1] - 0.3, f[3] - 0.3, f[4] + 0.3, y, OURO)
	o:guarda("z", f[2] + 0.3, f[3] - 0.3, f[4] + 0.3, y, OURO)
	o:guarda("x", f[3] - 0.3, f[1] - 0.3, f[2] + 0.3, y, OURO)
	o:guarda("x", f[4] + 0.3, f[1] - 0.3, f[2] + 0.3, y, OURO)

	divisoria(o, "z", -22.5, -11, 47, { { 2.5, 7.5 }, { 22.3, 27.3 }, { 34.5, 39.5 } })
	divisoria(o, "x", 28.2, -22.2, 53, { { -6.5, -1.5 }, { 26, 32 } })
	divisoria(o, "z", 22.5, -11, 21.8, { { 2.5, 7.5 } })
	divisoria(o, "x", 21.5, 22.8, 42.6, {})
	-- paredes cheias entre as salas e junto da escada
	o:parede("x", 13.5, -53, -22.8, y, TETO2, 0.5, INTERNA)
	o:parede("x", 30, -53, -22.8, y, TETO2, 0.5, INTERNA)
	o:parede("z", 14.5, 28.5, 47, y, TETO2, 0.5, INTERNA)
	o:parede("z", 42.7, -11, 21.8, y, TETO2, 0.5, INTERNA)
	placa(o, "Gerência", -22.1, y + 10.2, 5, -90, 5.6)
	placa(o, "Reuniões", -22.1, y + 10.2, 24.8, -90, 5.6)
	placa(o, "Contabilidade", -22.1, y + 10.2, 37, -90, 6.4)
	placa(o, "Investimentos", 22.1, y + 10.2, 5, 90, 6.8)
	placa(o, "Crédito", -4, y + 10.2, 27.9, 0, 5)
	placa(o, "Diretoria", 29, y + 10.2, 27.9, 0, 5.6)

	-- gerência
	Moveis.tapete(em(o, -39, y, 1), 16, 12, World.vermelho)
	Moveis.escrivaninha(em(o, -44, y, 1, -90), 9, World.marrom)
	Moveis.cadeira(em(o, -46.8, y, 1, -90), World.preto)
	Moveis.cadeira(em(o, -40, y, -1.4, 90), MARCA)
	Moveis.cadeira(em(o, -40, y, 3.4, 90), MARCA)
	Moveis.estante(em(o, -38, y, 12.4), 20, 8, World.marrom)
	Moveis.sofa(em(o, -27, y, -8.6, 180), 7, World.marrom)
	Moveis.planta(em(o, -51, y, -9), 7)
	Moveis.planta(em(o, -24.4, y, 11.4), 6)
	o:caixa("CofreDaGerencia", -52.8, -50, y, y + 3.4, 9.6, 12.8, ACO)
	o:ponto("gerencia", -40, y + 3, 1, 90)

	-- reuniões
	Moveis.mesaDeReuniao(em(o, -38, y, 21.8), 18, 5, World.marrom, MARCA)
	Moveis.tv(em(o, -38, y, 14, 180), 6, 9)
	Moveis.planta(em(o, -51, y, 28), 6)
	-- contabilidade
	for _, x in { -47, -35 } do
		Moveis.escrivaninha(em(o, x, y, 38), 8, MADEIRA)
		Moveis.cadeira(em(o, x, y, 40.6), World.preto)
	end
	Moveis.arquivo(em(o, -41, y, 31.6, 180), 7)
	Moveis.planta(em(o, -51, y, 45), 6)

	-- investimentos
	Moveis.tapete(em(o, 32.5, y, -1), 15, 12, MARCA)
	Moveis.escrivaninha(em(o, 36, y, -1, 90), 9, World.marrom)
	Moveis.cadeira(em(o, 38.8, y, -1, 90), World.preto)
	Moveis.cadeira(em(o, 32, y, -3.2, -90), MARCA)
	Moveis.cadeira(em(o, 32, y, 1.2, -90), MARCA)
	Moveis.sofa(em(o, 32.5, y, 19, 0), 9, MARCA)
	Moveis.mesaDeCentro(em(o, 32.5, y, 14.6), 5, 2.4)
	-- painel de cotações: linhas subindo e descendo
	local painel = em(o, 42.4, y, 12, 90)
	Moveis.tv(painel, 6.4, 11)
	for i, h in { 0.6, 1.4, 1, 2, 2.6, 2.2, 3.4 } do
		local x = -4.4 + i * 1.1
		painel:enfeite(
			"Cotacao",
			x - 0.35,
			x + 0.35,
			4.2,
			4.2 + h,
			-0.42,
			-0.34,
			if i % 3 == 0 then World.vermelho else World.lima,
			Mat.light
		)
	end
	Moveis.planta(em(o, 24.6, y, -9), 6)
	o:ponto("investimentos", 32, y + 3, -1, -90)

	-- crédito: mesas abertas, com folga para a porta e para a passagem até a contabilidade
	for _, x in { -14, -3.5, 7 } do
		Moveis.escrivaninha(em(o, x, y, 40), 7.4, MADEIRA)
		Moveis.cadeira(em(o, x, y, 42.6), MARCA)
		Moveis.cadeira(em(o, x, y, 37.2, 180), World.cinza)
	end
	Moveis.estante(em(o, 13.6, y, 38, 90), 12, 7.4, MADEIRA)
	Moveis.planta(em(o, 12, y, 45), 6)
	Moveis.planta(em(o, -20.4, y, 45), 6)

	-- diretoria
	Moveis.tapete(em(o, 34, y, 38.4), 28, 13, World.vermelho)
	Moveis.mesaDeReuniao(em(o, 33, y, 38.4), 22, 6, World.marrom, World.preto)
	Moveis.quadro(em(o, 52.9, y, 38, 90), 6.4, 2.6, 4.4, 1)
	Moveis.quadro(em(o, 14.8, y, 38, -90), 6.4, 9, 5, 2)
	Moveis.planta(em(o, 50.6, y, 45), 7)
	Moveis.planta(em(o, 17, y, 45), 7)

	-- plantas na galeria
	for _, p in { { -20.4, -9 }, { 20.4, -9 }, { 20.4, 26 } } do
		Moveis.planta(em(o, p[1], y, p[2]), 6)
	end
	for _, p in
		{
			{ -38, 1 },
			{ -38, 22 },
			{ -38, 39 },
			{ 32.5, -1 },
			{ 32.5, 13 },
			{ -8, 38 },
			{ 8, 38 },
			{ 26, 38 },
			{ 42, 38 },
			{ -19, 5 },
			{ 19, 5 },
			{ 0, 22 },
			{ 47, 25 },
		}
	do
		o:luminaria(p[1], TETO2, p[2], 5, 3, 25, 0.2)
	end
end

---------------------------------------------------------------------------------------------
-- Subsolo

-- Grade de barras de aço num vão da parede (eixo x), com a porta em `porta`.
local function grade(o: Kit.Obra, z: number, x0: number, x1: number, y1: number, porta: { number })
	local topo = SUB + 8.5
	local x = x0
	while x <= x1 + 0.01 do
		if x < porta[1] or x > porta[2] then
			o:caixa("Barra", x - 0.15, x + 0.15, SUB, y1, z - 0.15, z + 0.15, World.cinza)
		else
			o:enfeite("Barra", x - 0.15, x + 0.15, topo, y1, z - 0.15, z + 0.15, World.cinza)
		end
		x += 1
	end
	o:enfeite("Travessa", x0, x1, topo + 0.2, topo + 0.7, z - 0.3, z + 0.3, World.cinza)
	o:comPortas(COFRE):portaNoVao("x", z, { porta[1], porta[2], SUB, topo }, World.cinza, ACO, true)
end

-- Porta redonda de cofre, aberta para quem chega (de -Z). O vão fica em x = -5 a 5, y = 0 a 9,6.
function Banco.portaRedonda(v: Kit.Obra)
	v:enfeite("MolduraDoCofre", -6.4, -5, 0, 11, -1.5, -1, World.cinza)
	v:enfeite("MolduraDoCofre", 5, 6.4, 0, 11, -1.5, -1, World.cinza)
	v:enfeite("MolduraDoCofre", -5, 5, 9.6, 11, -1.5, -1, World.cinza)
	local g = v:grupo("PortaDoCofre")
	local fechada = v.cf * CFrame.new(-5.4, 4.9, -2.2)
	v:marcarPorta(g.pai :: Model, fechada, 1, -100, "cofre")
	local p = Kit.nova(g.pai, fechada * CFrame.Angles(0, math.rad(100), 0) * CFrame.new(5, 0, 0))
	-- a chapa cobre os cantos do vão quadrado
	p:caixa("Chapa", -4.9, 6, -4.85, 5.1, 0.3, 0.65, World.cinza)
	p:disco("Porta", 0, 0, 0, 9.4, 1.4, ACO, true)
	p:disco("Porta", 0, 0, -0.8, 7.6, 0.4, World.cinzaClaro)
	p:disco("Porta", 0, 0, 0.9, 8, 0.5, World.cinza)
	p:disco("Volante", 0, 0, -1.5, 3.4, 0.3, OURO)
	p:disco("Volante", 0, 0, -1.6, 2.6, 0.32, World.cinzaClaro)
	for i = 0, 2 do
		local a = i * math.pi / 3
		local d = Vector3.new(math.cos(a), math.sin(a), 0) * 1.5
		p:barra("Volante", d + Vector3.new(0, 0, -1.7), -d + Vector3.new(0, 0, -1.7), 0.3, 0.3, OURO)
	end
	for i = 0, 7 do
		local a = i * math.pi / 4
		p:disco("Trava", math.cos(a) * 3.1, math.sin(a) * 3.1, -1.1, 0.8, 0.4, World.cinza)
	end
end

local function subsolo(o: Kit.Obra)
	local s, t = SUB, TETO_SUB
	local concreto = World.cinzaClaro
	o:caixa("Piso", -31, 29, s - 1, s, -11, 48, concreto, Mat.sidewalk)
	o:caixa("Parede", -31, -30, s, t, -11, 48, concreto)
	o:caixa("Parede", 28, 29, s, t, -11, 48, concreto)
	o:caixa("Parede", -30, 28, s, t, -11, -10, concreto)
	o:caixa("Parede", -30, 28, s, t, 47, 48, concreto)
	-- corredor da escada e grade
	o:parede("x", 38.4, -30, 28, s, t, 1, concreto, { { -27, -18, s, s + 10 } })
	grade(o, 38.4, -27, -18, s + 10, { -25, -20.5 })
	placa(o, "Área restrita", -22.5, s + 11, 39, 180, 6)
	o:enfeite("FaixaAmarela", -30, -6, s, s + 0.05, 42.4, 43, World.amarelo)
	-- sala da segurança
	o:enfeite("Piso", -30, 28, s, s + 0.05, 22.5, 37.9, World.cinza)
	Moveis.escrivaninha(em(o, 21, s, 30, 90), 10, ACO)
	Moveis.cadeira(em(o, 23.8, s, 30, 90), World.preto)
	for i = 0, 5 do
		local tela = em(o, 27.9, s, 25.6 + (i % 3) * 4.4, 90)
		Moveis.tv(tela, 5 + math.floor(i / 3) * 2.8, 4)
	end
	Moveis.arquivo(em(o, -3, s, 36.6), 4)
	o:ponto("seguranca", 17.6, s + 3, 30, -90)
	-- parede de aço com a porta redonda e a grade dos cofres particulares
	o:parede("x", 21.5, -30, 28, s, t, 2, ACO, { { 2, 12, s, s + 9.6 }, { -27, -18, s, s + 10 } })
	Banco.portaRedonda(em(o:comPortas(COFRE), 7, SUB, 21.5, 180))
	grade(o, 21.5, -27, -18, s + 10, { -25, -20.5 })
	placa(o, "Cofres particulares", -22.5, s + 11, 22.6, 180, 8)
	-- cofre
	o:parede("z", -14.5, -10, 20.5, s, t, 1, ACO)
	o:enfeite("Piso", -14, 28, s, s + 0.05, -10, 20.5, World.cinza)
	Moveis.gavetas(em(o, 7, s, -10, 180), 42, 9)
	Moveis.gavetas(em(o, 28, s, 5, 90), 27, 9)
	Moveis.gavetas(em(o, -14, s, 5, -90), 27, 9)
	Moveis.mesaDoCofre(em(o, -3, s, 12), false)
	Moveis.mesaDoCofre(em(o, 17, s, 12), true)
	Moveis.mesaDoCofre(em(o, -3, s, 0), true)
	Moveis.mesaDoCofre(em(o, 17, s, 0), false)
	o:ponto("cofre", 7, s + 3, 5, 0)
	-- cofres particulares
	Moveis.gavetas(em(o, -30, s, 5, -90), 29, 9)
	Moveis.gavetas(em(o, -15, s, 5, 90), 29, 9)
	Moveis.gavetas(em(o, -22.5, s, -10, 180), 12, 9)
	o:caixa("Mesa", -24.5, -20.5, s + 2.6, s + 3, 2, 9, ACO)
	o:enfeite("Pe", -23, -22, s, s + 2.6, 3, 8, World.cinza)
	o:ponto("cofres_particulares", -22.5, s + 3, 13, 0)
	for _, p in { { -18, 43 }, { -20, 30 }, { 2, 30 }, { 18, 30 }, { -22.5, 12 }, { -22.5, -2 }, { -3, 6 }, { 17, 6 } } do
		o:luminaria(p[1], t, p[2], 5, 2, 26, 0.5)
	end
end

function Banco.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	jardim(o:grupo("Jardim"))
	portico(o:grupo("Portico"))
	casca(o:grupo("Casca"))
	saguao(o:grupo("Saguao"))
	fundosDoTerreo(o:grupo("FundosDoTerreo"))
	segundoAndar(o:grupo("SegundoAndar"))
	subsolo(o:grupo("Subsolo"))
	-- o modelo não leva a etiqueta LuzNoturna: ela apagaria de dia as luzes de dentro
end

return Banco
