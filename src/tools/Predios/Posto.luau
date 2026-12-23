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
local ALTO = 15.6 -- por baixo da cobertura: o caminhão passa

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

---------------------------------------------------------------------------------------------
-- Bombas

-- Bomba de dois lados (-Z e +Z), com tela, bicos e mangueiras.
local function bomba(o: Kit.Obra, numero: number)
	o:caixa("Bomba", -1.7, 1.7, 0, 6.4, -0.9, 0.9, World.branco)
	o:enfeite("Bomba", -1.75, 1.75, 0, 0.8, -0.95, 0.95, ESCURO)
	o:enfeite("Bomba", -1.75, 1.75, 5.5, 6.45, -0.95, 0.95, VERMELHO)
	for lado = 0, 1 do
		local f = em(o, 0, 0, 0, lado * 180)
		f:enfeite("Tela", -1.1, 1.1, 4, 5.2, -1.02, -0.9, ESCURO)
		f:enfeite("Tela", -0.9, 0.9, 4.2, 5, -1.06, -1.02, World.ciano, Mat.light)
		for i, cor in { World.verde, World.amarelo, World.preto } do
			local x = -1.8 + i * 0.9
			f:enfeite("Suporte", x - 0.3, x + 0.3, 2.2, 3.6, -1.1, -0.9, cor)
			f:enfeite("Bico", x - 0.12, x + 0.12, 2.7, 3.3, -1.5, -1.1, World.cinza)
			f:barra("Mangueira", Vector3.new(x, 2.8, -1.3), Vector3.new(x + 0.25, 1.1, -1.5), 0.14, 0.14, World.preto)
		end
		f:letreiro(tostring(numero + lado), 0, 6, -0.95, 1.4, 0.9, VERMELHO, World.branco)
		f:ponto("bomba", 0, 3, -3.6, 180):SetAttribute("numero", numero + lado)
	end
end

local function ilha(o: Kit.Obra, numero: number)
	o:caixa("Ilha", -17, 17, 0, 0.5, -1.7, 1.7, World.cinzaClaro)
	for _, s in { -1, 1 } do
		o:enfeite("Ilha", s * 17 - 0.1, s * 17 + 0.1, 0, 0.55, -1.75, 1.75, World.amarelo)
		bomba(em(o, s * 6, 0.5, 0), numero + (if s < 0 then 0 else 2))
		-- coluna, protetor e lixeira
		o:caixa("Coluna", s * 13.4 - 0.7, s * 13.4 + 0.7, 0.5, ALTO, -0.7, 0.7, World.branco)
		o:enfeite("Coluna", s * 13.4 - 0.75, s * 13.4 + 0.75, 0.5, 3.4, -0.75, 0.75, VERMELHO)
		local b0, b1 = P.lados(s, 15.6, 16)
		o:caixa("Protetor", b0, b1, 0.5, 3, -1.2, 1.2, World.amarelo)
	end
	o:caixa("Lixeira", -0.8, 0.8, 0.5, 3.4, -0.7, 0.7, ESCURO)
	o:enfeite("Balde", 1.6, 2.4, 0.5, 1.6, -0.4, 0.4, World.azul)
end

local function cobertura(o: Kit.Obra)
	local c = COBERTURA
	local g = o:grupo("Cobertura")
	g:caixa("Telhado", c[1], c[2], ALTO, ALTO + 0.8, c[3], c[4], World.branco)
	for _, r in
		{
			{ c[1] - 0.5, c[2] + 0.5, c[3] - 0.5, c[3] },
			{ c[1] - 0.5, c[2] + 0.5, c[4], c[4] + 0.5 },
			{ c[1] - 0.5, c[1], c[3], c[4] },
			{ c[2], c[2] + 0.5, c[3], c[4] },
		}
	do
		g:caixa("Testeira", r[1], r[2], ALTO - 0.4, ALTO + 2.6, r[3], r[4], VERMELHO)
		g:enfeite("Filete", r[1] - 0.06, r[2] + 0.06, ALTO - 0.4, ALTO, r[3] - 0.06, r[4] + 0.06, World.amarelo)
	end
	local mx, mz = (c[1] + c[2]) / 2, (c[3] + c[4]) / 2
	g:letreiro("POSTO VOXEL", mx, ALTO + 1.3, c[3] - 0.5, 20, 2.1, VERMELHO, World.branco)
	em(g, c[1] - 0.5, ALTO + 1.3, mz, 90):letreiro("POSTO VOXEL", 0, 0, 0, 20, 2.1, VERMELHO, World.branco)
	-- painéis solares no telhado
	for i = 0, 3 do
		for k = 0, 2 do
			local p = g:em(CFrame.new(c[1] + 6 + i * 10.6, ALTO + 1.5, c[3] + 8 + k * 11.5) * CFrame.Angles(0.16, 0, 0))
			p:enfeite("PainelSolar", -4.6, 4.6, 0, 0.2, -4, 4, World.azul:Lerp(World.preto, 0.6))
			p:enfeite("PainelSolar", -0.1, 0.1, 0.2, 0.25, -4, 4, World.cinzaClaro)
			p:enfeite("PainelSolar", -4.6, 4.6, 0.2, 0.25, -0.1, 0.1, World.cinzaClaro)
		end
	end
	local luzes = o:grupo("LuzDasBombas")
	for _, x in { mx - 12, mx, mx + 12 } do
		for _, z in { -34, -23, -12 } do
			PatioPecas.luz(
				luzes:enfeite("Lampada", x - 1.6, x + 1.6, ALTO - 0.15, ALTO, z - 1.6, z + 1.6, World.branco),
				24,
				0.32
			)
		end
	end
	PatioPecas.noite(luzes)
	ilha(em(o, mx, 0.03, -33), 1)
	ilha(em(o, mx, 0.03, -14), 5)
end

-- Totem alto da esquina, lido das duas ruas.
local function totem(o: Kit.Obra)
	local g = o:grupo("Totem")
	g:caixa("Base", -3.4, 3.4, 0, 1, -1.2, 1.2, World.pedra)
	for _, s in { -1, 1 } do
		g:caixa("Poste", s * 2.6 - 0.35, s * 2.6 + 0.35, 1, 20, -0.35, 0.35, World.cinza)
	end
	g:caixa("Painel", -3.4, 3.4, 8, 20.6, -0.6, 0.6, World.branco)
	g:enfeite("Painel", -3.5, 3.5, 17, 20.7, -0.7, 0.7, VERMELHO)
	for lado = 0, 1 do
		local f = em(g, 0, 0, 0, lado * 180)
		f:letreiro("POSTO", 0, 19.6, -0.5, 6, 1.6, VERMELHO, World.branco)
		f:letreiro("VOXEL", 0, 18, -0.5, 6, 1.6, VERMELHO, World.amarelo)
		for i, nome in { "GASOLINA", "ETANOL", "DIESEL" } do
			local y = 17.4 - i * 2.6
			f:enfeite("Cor", -3, -2.2, y - 0.8, y + 0.8, -0.8, -0.6, ({ World.verde, World.amarelo, World.preto })[i])
			f:letreiro(nome, 0.6, y, -0.5, 5, 1.6, ESCURO, World.lima)
		end
	end
	local l = g:enfeite("Lampada", -3, 3, 20.7, 20.9, -0.3, 0.3, World.branco)
	PatioPecas.luz(l, 14, 0.3)
	PatioPecas.noite(g)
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

local function calibrador(o: Kit.Obra)
	o:caixa("Calibrador", -0.8, 0.8, 0, 4.6, -0.6, 0.6, World.azul)
	o:enfeite("Tela", -0.5, 0.5, 3.4, 4.2, -0.7, -0.6, World.ciano, Mat.light)
	o:coluna("Mangueira", 0, -0.8, 1.6, 1.9, 1.5, World.preto, false)
	o:letreiro("AR", 0, 5.2, 0, 1.6, 1.1, World.azul, World.branco)
	o:ponto("calibrador", 0, 3, -3.4, 180)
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
		local s = em(g, p[1], 0, p[2], p[3])
		linha(s, -0.3, 0.3, -2, 2.4)
		for _, k in { -1, 1 } do
			local t = s:enfeite("Linha", -0.3, 0.3, 0.03, 0.07, -1.1, 1.1, World.branco)
			t.CFrame = s.cf * CFrame.new(k * 0.75, 0.05, -1.4) * CFrame.Angles(0, math.rad(k * 45), 0)
		end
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
	cobertura(o)
	Loja.construir(em(o, -10, 0, 29))
	lavaRapido(em(o, 27, 0, 27))
	calibrador(em(o, 13, 0.03, 7.4))
	totem(em(o, -48.6, 0.3, -46, 52))
	verdes(o)
	largo(o)
end

return Posto
