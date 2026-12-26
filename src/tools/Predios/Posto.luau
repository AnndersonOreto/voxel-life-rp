--!strict
-- Posto 1 (VOX-29): a ponta leste da quadra da Faculdade, entre a Avenida Central e a Rua
-- Norte. Cobertura com 4 bombas (8 lados), loja de conveniência, lava-rápido, calibrador e
-- totem. O posto também faz o chão do resto da quadra: o estacionamento que serve a
-- lanchonete e a galeria (lotes próprios) e o largo arborizado.
--
-- Coordenadas: o meio do lote "posto-1" (84 x 100) em (0, 0); z negativo = Avenida Central;
-- z positivo = Rua Norte; x positivo = Faculdade. A lanchonete fica em x de 52 a 100 e z de
-- -44 a -16; a galeria, em x de 44 a 140 e z de 25 a 50.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Estacionamento = require(script.Parent.Estacionamento)
local Kit = require(script.Parent.Kit)
local Loja = require(script.Parent.PostoLoja)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local PostoPecas = require(script.Parent.PostoPecas)
local PracaPecas = require(script.Parent.PracaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local Posto = {}

Posto.LARGURA = 76
Posto.FUNDO = 100
Posto.VAGAS = 9
-- a quadra inteira perde a grama do terreno (tufos furariam o piso)
Posto.ALEM = { { -56, 50, -56, 52 }, { 50, 128, -74, 52 }, { 128, 214, -48, 52 } }

local em = P.em
local gramado, asfalto, linha = PatioPecas.gramado, PatioPecas.asfalto, PatioPecas.linha
local VERMELHO = Loja.VERMELHO
local ESCURO = World.preto:Lerp(World.cinza, 0.45)
local COBERTURA = { -40, 4, -43, -4 }

---------------------------------------------------------------------------------------------
-- Beiras tortas da quadra

-- Rua curta do leste (reta, em diagonal).
function Posto.leste(z: number): number
	return -47.75 + 0.172 * z
end

-- Divisa com o campus da Faculdade.
function Posto.oeste(z: number): number
	return 172.6 + 0.8696 * z
end

-- Avenida Central, que faz curva a partir de x = 50.
local CURVA = {
	{ 50, -51 },
	{ 62, -52.5 },
	{ 74, -55 },
	{ 80, -57.5 },
	{ 86, -59.5 },
	{ 92, -63 },
	{ 98, -66.5 },
	{ 104, -70.5 },
	{ 110, -72 },
}
function Posto.sul(x: number): number
	for i = 1, #CURVA - 1 do
		local a, b = CURVA[i], CURVA[i + 1]
		if x <= b[1] then
			return a[2] + (b[2] - a[2]) * math.clamp((x - a[1]) / (b[1] - a[1]), 0, 1)
		end
	end
	return CURVA[#CURVA][2]
end

-- Gramado entre duas beiras, em tiras ao longo de z.
local function verde(o: Kit.Obra, z0: number, z1: number, de: (number) -> number, ate: (number) -> number)
	local z = z0
	while z < z1 - 0.01 do
		local f = math.min(z + 4, z1)
		local a, b = math.max(de(z), de(f)), math.min(ate(z), ate(f))
		if b - a > 1.5 then
			o:caixa("Meio-fio", a, b, -0.6, 0.3, z, f, World.cinzaClaro)
			o:enfeite("Gramado", a + 0.4, b - 0.4, 0, 0.42, z, f, World.lima, Enum.Material.Grass)
		end
		z = f
	end
end

local function fixo(v: number): (number) -> number
	return function()
		return v
	end
end

-- Placas de base: as pontas entram por baixo da calçada das ruas (e do campus).
local function base(o: Kit.Obra)
	local cor, mat = World.cinzaClaro, Mat.sidewalk
	for _, r in
		{
			{ -57, 46, -51, -17 },
			{ -51.5, 46, -17, 17 },
			{ -46, 46, 17, 54 },
			{ 46, 76, -57, 54 },
			{ 76, 96, -64, 54 },
			{ 96, 124, -74, 54 },
			{ 124, 136, -44, 54 },
			{ 136, 158, -30, 54 },
			{ 158, 180, -6, 54 },
			{ 180, 200, 20, 54 },
			{ 200, 214, 38, 54 },
		}
	do
		o:caixa("Chao", r[1], r[2], -1, -0.05, r[3], r[4], cor, mat)
	end
end

-- Lava-rápido: túnel aberto com arco de escovas; o carro entra de frente e sai de ré.
local function lavaRapido(o: Kit.Obra)
	local g = o:grupo("LavaRapido")
	local AZUL = World.azul:Lerp(World.preto, 0.3)
	g:caixa("Piso", -9, 9, -0.6, 0.04, -17, 17, World.cinzaClaro, Mat.sidewalk)
	g:enfeite("Ralo", -0.6, 0.6, 0.04, 0.08, -15, 14, ESCURO)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 8, 9)
		g:caixa("Parede", a, b, 0, 4, -14, 17, World.branco)
		g:caixa("Parede", a, b, 10.6, 13, -14, 17, World.branco)
		local v = g:vidro(s * 8.5 - 0.1, s * 8.5 + 0.1, 4, 10.6, -14, 17)
		v.CanCollide = true
		for _, z in { -13.5, 1.5, 16.5 } do
			g:caixa("Coluna", a, b, 4, 10.6, z - 0.5, z + 0.5, World.branco)
		end
		-- escovas em pé e trilho das rodas
		for _, z in { -4, 6 } do
			local e = g:coluna("Escova", s * 6.6, z, 0.4, 9, 2.2, if z < 0 then AZUL else VERMELHO, false)
			e.Material = Enum.Material.Fabric
			g:coluna("Eixo", s * 6.6, z, 9, 10.6, 0.4, World.cinza, false)
		end
		local c, d = P.lados(s, 4.4, 4.8)
		g:enfeite("Guia", c, d, 0.04, 0.35, -15, 12, World.amarelo)
	end
	g:caixa("Fundo", -8, 8, 0, 13, 16, 17, World.quartzo)
	g:caixa("Telhado", -9, 9, 13, 14, -14, 17, AZUL)
	g:letreiro("LAVA-RÁPIDO", 0, 11.8, -14, 14, 2, AZUL, World.branco)
	g:caixa("Verga", -8, 8, 10.6, 13, -14, -13, AZUL)
	-- arco de água
	for _, s in { -1, 1 } do
		g:enfeite("Arco", s * 7.6 - 0.25, s * 7.6 + 0.25, 0, 10, -10.4, -9.8, World.ciano)
	end
	g:enfeite("Arco", -7.6, 7.6, 9.6, 10.1, -10.4, -9.8, World.ciano)
	-- rolo de cima
	g:barra("Escova", Vector3.new(-5.4, 9.2, 1), Vector3.new(5.4, 9.2, 1), 1.8, 1.8, World.ciano)
	for _, z in { -8, 9 } do
		g:luminaria(0, 13, z, 5, 1.2, 20, 0.35, true)
	end
	g:ponto("lava_rapido", 0, 3, -11.5, 180)
end

---------------------------------------------------------------------------------------------
-- O resto da quadra

local function patio(o: Kit.Obra)
	local g = o:grupo("Patio")
	-- pista do posto e ruas de entrada
	asfalto(g, -44, 44, -49, 9)
	asfalto(g, -29, -11, -51, -49)
	asfalto(g, 28, 44, -51, -49)
	PatioPecas.entrada(em(g, -20, 0, -51), 9, 10)
	PatioPecas.entrada(em(g, 36, 0, -51), 8, 10)
	local lado = em(g, Posto.leste(-2), 0, -2, 99.76)
	PatioPecas.entrada(lado, 9, 8.4)
	lado:caixa("Asfalto", -9, 9, -1, 0.02, 0, 6.5, World.cinza, Mat.street)
	linha(g, 35.8, 36.2, -47, -30, World.amarelo)
	-- setas no chão: entra pela avenida, sai pela rua curta
	for _, p in { { 36, -40, 180 }, { 20, -23, 90 }, { -20, -46, 180 } } do
		PostoPecas.seta(em(g, p[1], 0, p[2], p[3]))
	end
	-- calçada da loja
	g:caixa("Calcada", -34, 14, -0.6, 0.06, 9, 13.5, World.cinzaClaro, Mat.plaza)

	-- estacionamento: corredor e uma fileira encostada na galeria
	asfalto(g, 44, 142, -10, 23)
	for i = 0, Posto.VAGAS do
		local x = 47 + i * 10
		linha(g, x - 0.2, x + 0.2, 5, 23)
		if i < Posto.VAGAS then
			Estacionamento.vaga(g, x + 5, 14, 1)
		end
	end
	for _, x in { 60, 95, 126 } do
		linha(g, x - 3, x + 3, -2.7, -2.3)
	end
	g:caixa("Calcada", 44, 142, -0.6, 0.06, 23, 25, World.cinzaClaro, Mat.plaza)
	g:caixa("Calcada", 48, 104, -0.6, 0.06, -16, -10, World.cinzaClaro, Mat.plaza)
	-- faixa de pedestres da lanchonete até a galeria, entre o fim das vagas e o largo
	for i = 0, 7 do
		linha(g, 138, 142, -9 + i * 4, -7 + i * 4)
	end
end

local function verdes(o: Kit.Obra)
	local g = o:grupo("Jardins")
	-- esquina do totem e beira da rua curta
	local function ate(_: number): number
		return -44.4
	end
	local function lesteDe(z: number): number
		return Posto.leste(z) + 0.6
	end
	verde(g, -48, -14, lesteDe, ate)
	verde(g, 13, 50, lesteDe, fixo(-34.6))
	gramado(g, -10.6, 27.6, -50.6, -45.4)
	gramado(g, 44.6, 51, -50.6, -14)
	for i, x in { -5, 5, 15, 24 } do
		PracaPecas.hortensia(em(g, x, 0.3, -48, i * 50), i)
	end
	for i, z in { -36, -22 } do
		Moveis.arvore(em(g, -49 + i * 0.6, 0.3, z, i * 40), 13, 6)
	end
	for i, z in { 20, 32, 44 } do
		Moveis.arvore(em(g, -40, 0.3, z, i * 30), 14, 6)
	end
	for i, z in { -42, -28, -19 } do
		Moveis.arvore(em(g, 47.8, 0.3, z, i * 60), 12, 5)
	end
	-- atrás da loja e do lava-rápido, na Rua Norte
	gramado(g, -34, -21, 45.4, 50.6)
	gramado(g, -18, 43, 45.4, 50.6)
	PatioPecas.cerca(g, -17, 42, 45.8, 47.2)
	for i, x in { -28, -10, 6, 22, 36 } do
		Moveis.arvore(em(g, x, 0.3, 48.8, i * 35), 13, 5)
	end
	Moveis.poste(em(g, 14.6, 0, 11.4), 10)
	Moveis.poste(em(g, -35.4, 0, 11.4), 10)
	for _, x in { 62, 88, 114 } do
		Moveis.poste(em(g, x, 0.06, -11), 10)
	end
end

-- Largo entre a avenida e a Rua Norte: caminho, canteiros, mesas e árvores.
local function largo(o: Kit.Obra)
	local g = o:grupo("Largo")
	-- caminho de tijolo de uma rua à outra
	g:enfeite("Caminho", 104, 111, -0.05, 0.04, -71, -10, PracaPecas.TIJOLO, Enum.Material.Brick)
	g:enfeite("Caminho", 142, 150, -0.05, 0.04, -16, 51, PracaPecas.TIJOLO, Enum.Material.Brick)
	g:enfeite("Caminho", 111, 150, -0.05, 0.04, -24, -16, PracaPecas.TIJOLO, Enum.Material.Brick)
	local function divisa(z: number): number
		return Posto.oeste(z) - 0.8
	end
	verde(g, -66, -24.6, fixo(111.6), divisa)
	verde(g, -24, 50, fixo(150.6), divisa)
	gramado(g, 111.6, 137, -15.4, -10.6)
	-- bosque
	for i, p in
		{
			{ 156, -8, 24 },
			{ 160, 8, 27 },
			{ 158, 24, 23 },
			{ 172, 18, 26 },
			{ 170, 36, 28 },
			{ 184, 34, 25 },
			{ 196, 44, 23 },
			{ 120, -34, 25 },
			{ 134, -30, 22 },
		}
	do
		PracaPecas.pinheiro(em(g, p[1], 0.3, p[2], i * 47), p[3], 4.6 + i % 3 * 0.5, i % 3 + 1)
	end
	for i, p in { { 156, 42, 14 }, { 118, -48, 13 }, { 182, 45, 13 } } do
		PracaPecas.frondosa(
			em(g, p[1], 0.3, p[2], i * 70),
			p[3],
			9,
			if i == 2 then PracaPecas.OUTONO[1] else World.folha
		)
	end
	for i, p in { { 153, 2 }, { 153, 16 }, { 153, 33 }, { 116, -27 }, { 128, -13 }, { 118, -13 } } do
		PracaPecas.hortensia(em(g, p[1], 0.3, p[2], i * 61), i)
	end
	for _, p in { { 151.8, -8, 90 }, { 151.8, 9, 90 }, { 151.8, 26, 90 }, { 113.6, -40, 90 } } do
		g:caixa("Base", p[1] - 1.2, p[1] + 2, 0, 0.44, p[2] - 3.4, p[2] + 3.4, World.cinzaClaro)
		Moveis.bancoDePraca(em(g, p[1], 0.44, p[2], p[3]))
	end
	for _, p in { { 151.6, -15 }, { 151.6, 18 }, { 151.6, 44 }, { 112.4, -52 }, { 130, -25.4 } } do
		PracaPecas.poste(em(g, p[1], 0.3, p[2]))
	end
end

function Posto.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	base(o)
	patio(o)
	local mx = (COBERTURA[1] + COBERTURA[2]) / 2
	PostoPecas.cobertura(o, COBERTURA, PostoPecas.ALTO)
	PostoPecas.luzDasBombas(o, { mx - 12, mx, mx + 12 }, { -34, -23, -12 }, PostoPecas.ALTO)
	PostoPecas.ilha(em(o, mx, 0.03, -33), 1)
	PostoPecas.ilha(em(o, mx, 0.03, -14), 5)
	Loja.construir(em(o, -10, 0, 29))
	lavaRapido(em(o, 27, 0, 27))
	PostoPecas.calibrador(em(o, 13, 0.03, 7.4))
	PostoPecas.totem(em(o, -48.6, 0.3, -46, 52))
	verdes(o)
	largo(o)
end

return Posto
