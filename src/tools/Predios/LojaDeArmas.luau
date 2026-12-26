--!strict
-- Loja de Armas (VOX-29): grafite, madeira e verde-oliva, na esquina da Rua do Hotel com a Rua
-- do Comércio.
--
--   Térreo     loja com vitrines, balcão, munição e o guichê do porte de armas; estande de
--              tiro com 4 pistas nos fundos, com porta para o estacionamento.
--   2º andar   curso e prova do porte, psicotécnico, oficina do armeiro, depósito gradeado e
--              gerência.
--
-- Coordenadas: o meio do lote "loja-de-armas" (44 x 60) em (0, 0); z negativo = Rua do Hotel;
-- x positivo = Rua do Comércio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local D = require(script.Parent.DelegaciaMoveis)
local F = require(script.Parent.FaculdadeMoveis)
local H = require(script.Parent.HospitalMoveis)
local J = require(script.Parent.JornalMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light
local TABUA = Enum.Material.WoodPlanks
local LENHO = Enum.Material.Wood

local Loja = {}

Loja.LARGURA = 44
Loja.FUNDO = 60
-- até a calçada das duas ruas
Loja.ALEM = { { -23, 28, -35, 31 } }

local PISO, A2, COB = 0.3, 13.3, 26.3
local LAJE = 1
Loja.NIVEIS = { terreo = PISO, a2 = A2 }

local X, ZF, ZT = 21, -25, 28
local ZD = 2.3 -- parede entre a loja e o estande
local ESCADA = { -20.5, -15.7, -14.5, 2 } -- encostada no oeste
local TIRO = { mesa = 9.4, atirador = 12.6, alvo = -16 }
Loja.ATIRADOR = TIRO.atirador

local em = P.em
local vao, porta, vidraca = M.vao, M.porta, M.vidraca
local GRAFITE = World.preto:Lerp(World.cinza, 0.45)
local OLIVA = World.folha:Lerp(World.marrom, 0.42)
local PAREDE = World.cinzaClaro:Lerp(World.arenito, 0.3)
local MADEIRA = World.carvalho:Lerp(World.abeto, 0.5)

local function placa(o: Kit.Obra, texto: string, x: number, y: number, z: number, graus: number, largura: number)
	em(o, x, y, z, graus):letreiro(texto, 0, 0, 0, largura, 1.4, OLIVA, World.quartzo)
end

---------------------------------------------------------------------------------------------
-- Casca

-- Mira: aro, cruz e centro (símbolo da loja), de frente para -Z.
local function mira(o: Kit.Obra, diametro: number, cor: Color3)
	local r = diametro / 2
	for i = 0, 15 do
		local a = o:em(CFrame.Angles(0, 0, i * math.pi / 8))
		local m = r * math.tan(math.pi / 16) + 0.05
		a:enfeite("Mira", -m, m, r - 0.45, r, -0.3, 0, cor)
	end
	for i = 0, 3 do
		local a = o:em(CFrame.Angles(0, 0, i * math.pi / 2))
		a:enfeite("Mira", -0.18, 0.18, r * 0.35, r * 1.25, -0.3, 0, cor)
	end
	o:disco("Mira", 0, 0, -0.15, diametro * 0.16, 0.3, World.vermelho)
end

local function casca(o: Kit.Obra)
	o:laje("Base", -X - 0.5, X + 0.5, ZF - 0.5, ZT + 0.5, -1, PISO, World.cinzaClaro)
	o:laje("Laje", -X + 0.5, X - 0.5, ZF + 0.5, ZT - 0.5, A2 - LAJE, A2, World.quartzo, { ESCADA })
	o:laje("Telhado", -X - 0.5, X + 0.5, ZF - 0.5, ZT + 0.5, COB - LAJE, COB, World.quartzo)
	-- térreo: vitrines na frente e na esquina; os fundos do estande são cegos
	local a, b, meio = vao(-18.6, -5.6, PISO + 1, 9), vao(5.6, 18.6, PISO + 1, 9), vao(-3.4, 3.4, PISO, 8.8)
	o:parede("x", ZF, -X - 0.5, X + 0.5, PISO, A2, 1, GRAFITE, { a, b, meio }, PAREDE)
	vidraca(o, "x", ZF, a, 4.4)
	vidraca(o, "x", ZF, b, 4.4)
	M.portaDeVidro(o, "x", ZF, meio)
	local leste = { vao(-22.6, -14.4, PISO + 1, 9), vao(-11, -3, PISO + 1, 9) }
	o:parede("z", X, ZF + 0.5, ZT - 0.5, PISO, A2, 1, PAREDE, leste, GRAFITE)
	for _, v in leste do
		vidraca(o, "z", X, v, 4.2)
	end
	o:parede("z", -X, ZF + 0.5, ZT - 0.5, PISO, A2, 1, GRAFITE, {}, PAREDE)
	local servico = vao(15.4, 19, PISO)
	o:parede("x", ZT, -X - 0.5, X + 0.5, PISO, A2, 1, PAREDE, { servico }, GRAFITE)
	porta(o:comPortas({ Acesso = "funcionarios" }), "x", ZT, servico, true)
	-- 2º andar, revestido de madeira, com janelas em fita
	local y1 = COB - LAJE
	local f2 = { vao(-19, -8, A2 + 3, 6.4), vao(-4.4, 18.6, A2 + 3, 6.4) }
	o:parede("x", ZF, -X - 0.5, X + 0.5, A2, y1, 1, GRAFITE, f2, PAREDE)
	local l2 = { vao(-22, -2, A2 + 3, 6.4), vao(11, 25, A2 + 3, 6.4) }
	o:parede("z", X, ZF + 0.5, ZT - 0.5, A2, y1, 1, PAREDE, l2, GRAFITE)
	o:parede("z", -X, ZF + 0.5, ZT - 0.5, A2, y1, 1, GRAFITE, {}, PAREDE)
	local t2 = { vao(-3, 6.6, A2 + 4, 5), vao(10.4, 19, A2 + 4, 5) }
	o:parede("x", ZT, -X - 0.5, X + 0.5, A2, y1, 1, PAREDE, t2, GRAFITE)
	for _, v in f2 do
		vidraca(o, "x", ZF, v, 4)
	end
	for _, v in l2 do
		vidraca(o, "z", X, v, 4)
	end
	for _, v in t2 do
		vidraca(o, "x", ZT, v, 4)
	end
	-- ripas de madeira entre as janelas do 2º andar
	local function ripas(q: Kit.Obra, x0: number, x1: number)
		local n = math.floor((x1 - x0) / 1.1)
		for i = 0, n - 1 do
			local x = x0 + (i + 0.5) * (x1 - x0) / n
			q:enfeite("Ripa", x - 0.32, x + 0.32, A2 + 1.4, y1 - 0.6, -0.45, 0, MADEIRA, LENHO)
		end
	end
	ripas(em(o, 0, 0, ZF - 0.5), -7.6, -4.8)
	ripas(em(o, X + 0.5, 0, 4.4, -90), -5.8, 5.8)
	-- moldura saliente em volta do 2º andar, que dobra a esquina
	for _, r in { { A2 + 0.2, A2 + 1.2 }, { y1 - 0.6, y1 + 0.4 } } do
		o:enfeite("Moldura", -X - 0.5, X + 1.7, r[1], r[2], ZF - 1.7, ZF - 0.5, OLIVA)
		o:enfeite("Moldura", X + 0.5, X + 1.7, r[1], r[2], ZF - 0.5, ZT + 0.5, OLIVA)
	end

	-- letreiro, marquise e a mira na esquina
	o:caixa("Marquise", -X - 0.5, X + 1.7, 10.4, 11, ZF - 4.4, ZF - 0.5, GRAFITE)
	o:letreiro("ARSENAL VOXEL", 0, 12.2, ZF - 0.5, 25, 2, GRAFITE, World.quartzo)
	em(o, X + 0.5, 12.2, -8, -90):letreiro("LOJA DE ARMAS", 0, 0, 0, 16, 1.8, GRAFITE, World.quartzo)
	local e = em(o, X + 0.5, 6.6, 14, -90)
	e:enfeite("Painel", -9, 9, -5.4, 4.6, -0.3, 0, OLIVA)
	mira(em(e, 0, -0.4, -0.3), 6.6, World.quartzo)
	-- barras de segurança finas atrás das vitrines
	for _, v in { a, b } do
		for i = 1, 3 do
			local yy = v[3] + i * (v[4] - v[3]) / 4
			o:enfeite("Grade", v[1], v[2], yy - 0.06, yy + 0.06, ZF + 0.55, ZF + 0.67, World.pedra)
		end
	end
	local g = o:grupo("LuzDaEntrada")
	for _, x in { -14, 0, 14 } do
		PatioPecas.luz(g:enfeite("Lampada", x - 1.2, x + 1.2, 10.2, 10.4, ZF - 3, ZF - 2.5, World.betula), 16, 0.35)
	end
	PatioPecas.noite(g)
	-- quinas: cobrem a ponta clara das paredes da frente e do fundo
	for _, s in { -1, 1 } do
		local x0, x1 = P.lados(s, X + 0.5, X + 0.56)
		o:enfeite("Quina", x0, x1, PISO, COB, ZF - 0.5, ZF + 0.56, GRAFITE)
		o:enfeite("Quina", x0, x1, PISO, COB, ZT - 0.56, ZT + 0.5, GRAFITE)
	end
	-- cobertura
	for _, r in
		{
			{ -X - 0.5, X + 0.5, ZF - 0.5, ZF + 0.3 },
			{ -X - 0.5, X + 0.5, ZT - 0.3, ZT + 0.5 },
			{ -X - 0.5, -X + 0.3, ZF + 0.3, ZT - 0.3 },
			{ X - 0.3, X + 0.5, ZF + 0.3, ZT - 0.3 },
		}
	do
		o:caixa("Platibanda", r[1], r[2], COB, COB + 2, r[3], r[4], GRAFITE)
	end
	for i = 0, 1 do
		o:caixa("Ar", -14 + i * 8, -9 + i * 8, COB, COB + 3.4, 15, 20, World.pedra)
		o:coluna("Helice", -11.5 + i * 8, 17.5, COB + 3.4, COB + 3.6, 3.6, World.preto, false)
	end
	o:caixa("Exaustor", 8, 13, COB, COB + 5, 12, 22, World.cinzaClaro)
	o:enfeite("Grelha", 7.9, 8, COB + 1, COB + 4, 13, 21, World.preto)
end

---------------------------------------------------------------------------------------------
-- Térreo: loja

-- Vitrine baixa de vidro com pistolas, para andar em volta.
local function mostruario(o: Kit.Obra)
	o:caixa("Mostruario", -3, 3, 0, 1.8, -1.3, 1.3, MADEIRA, LENHO)
	o:enfeite("Forro", -2.8, 2.8, 1.8, 1.86, -1.1, 1.1, OLIVA, Enum.Material.Fabric)
	local v = o:caixa("Vidro", -3, 3, 1.8, 3.2, -1.3, 1.3, World.vidro, Mat.glass)
	v.Transparency = 0.75
	v.CastShadow = false
	for _, x in { -2.95, 2.95 } do
		for _, z in { -1.25, 1.25 } do
			o:enfeite("Quina", x - 0.08, x + 0.08, 1.8, 3.25, z - 0.08, z + 0.08, GRAFITE)
		end
	end
	for i = 0, 2 do
		local x = -1.8 + i * 1.8
		o:enfeite("Pistola", x - 0.6, x + 0.6, 1.9, 2.05, -0.5, -0.2, World.preto)
		o:enfeite("Pistola", x + 0.25, x + 0.6, 1.9, 2.05, -0.2, 0.4, if i == 1 then MADEIRA else World.cinza)
		o:enfeite("Preco", x - 0.4, x + 0.4, 1.9, 2.1, 0.7, 0.8, World.quartzo)
	end
end

-- Armas compridas deitadas em ganchos na parede (+Z).
local function parede(o: Kit.Obra, largura: number, n: number)
	local m = largura / 2
	o:enfeite("Painel", -m, m, 2.4, 9.6, -0.25, 0, MADEIRA, LENHO)
	o:enfeite("LuzDoPainel", -m + 0.3, m - 0.3, 9.6, 9.8, -0.8, -0.4, World.betula, LUZ)
	local w = largura / 2
	for i = 0, n - 1 do
		for k = 0, 1 do
			local x, y = -w / 2 + k * w, 3.2 + i * 1.5
			local corpo = if (i + k) % 2 == 0 then World.preto else World.cinza
			o:enfeite("Fuzil", x - 2, x + 0.2, y + 0.24, y + 0.4, -0.55, -0.4, corpo)
			o:enfeite("Fuzil", x - 0.4, x + 1.1, y + 0.1, y + 0.5, -0.62, -0.32, corpo)
			o:enfeite("Fuzil", x + 1.1, x + 2.2, y - 0.1, y + 0.36, -0.6, -0.34, if k == 0 then MADEIRA else corpo)
			o:enfeite("Fuzil", x - 0.1, x + 0.3, y - 0.4, y + 0.1, -0.58, -0.36, corpo)
			o:enfeite("Luneta", x - 0.3, x + 0.7, y + 0.56, y + 0.76, -0.55, -0.39, World.preto)
			for _, s in { -1, 1 } do
				o:enfeite("Gancho", x + s * 1.4 - 0.05, x + s * 1.4 + 0.05, y, y + 0.24, -0.6, -0.25, World.latao)
			end
		end
	end
end

local function loja(o: Kit.Obra)
	local y, teto = PISO, A2 - LAJE
	P.piso(o, -X + 0.5, X - 0.5, ZF + 0.5, ZD, y, World.carvalho:Lerp(World.cinzaClaro, 0.35), TABUA)
	o:enfeite("Tapete", -3, 3, y + 0.06, y + 0.12, -24, -20.4, GRAFITE, Enum.Material.Fabric)
	-- balcão em frente ao painel de armas
	local b = em(o, -3, y, -4.6)
	b:caixa("Balcao", -8.4, 8.4, 0, 2.2, -1, 1, MADEIRA, LENHO)
	b:enfeite("Friso", -8.4, 8.4, 0.3, 0.6, -1.06, -1, World.latao)
	local v = b:caixa("Vidro", -8.4, 8.4, 2.2, 3.4, -1, 1, World.vidro, Mat.glass)
	v.Transparency = 0.7
	v.CastShadow = false
	b:caixa("Tampo", -8.6, 8.6, 3.4, 3.65, -1.15, 1.15, GRAFITE)
	for i = 0, 6 do
		local x = -7 + i * 2.35
		b:enfeite("Pistola", x - 0.55, x + 0.55, 2.25, 2.4, -0.5, -0.2, World.preto)
		b:enfeite("Pistola", x + 0.2, x + 0.55, 2.25, 2.4, -0.2, 0.35, if i % 2 == 0 then World.cinza else MADEIRA)
	end
	b:enfeite("Caixa", 5.4, 7, 3.65, 4.8, -0.2, 0.7, World.preto)
	b:enfeite("Tela", 5.55, 6.85, 4.8, 5.8, 0.2, 0.35, World.azulClaro, LUZ)
	b:ponto("loja_de_armas", -2, 3, -3.4, 180)
	parede(em(o, -3, y, ZD - 0.35), 17, 4)
	-- munição na ponta do balcão, em prateleiras
	local m = em(o, -20.2, y, -20, -90)
	m:caixa("Estante", -3.8, 3.8, 0, 8.6, -0.2, 0, GRAFITE)
	for k = 0, 4 do
		local yy = 0.6 + k * 1.55
		m:caixa("Prateleira", -3.8, 3.8, yy - 0.15, yy, -1.4, -0.2, MADEIRA, LENHO)
		for i = 0, 5 do
			local x = -3.1 + i * 1.24
			local cor = ({ OLIVA, World.vermelho, World.latao, GRAFITE })[(i + k * 2) % 4 + 1]
			m:enfeite("Municao", x - 0.5, x + 0.5, yy, yy + 0.7 + (i + k) % 2 * 0.25, -1.2, -0.3, cor)
		end
	end
	placa(m, "Munição", 0, 9.4, -0.1, 0, 5)
	m:ponto("municao", 0, 3, -3.6, 180)
	-- mostruários no meio da loja
	mostruario(em(o, -8.6, y, -14.2))
	mostruario(em(o, 5.6, y, -14.2))
	-- roupa tática: coletes num cabide e manequim na vitrine
	for _, x in { -15.6, -9 } do
		local q = em(o, x, y, -22.4)
		q:coluna("Base", 0, 0, 0, 0.3, 2, GRAFITE, false)
		q:enfeite("Manequim", -0.15, 0.15, 0.3, 2.4, -0.15, 0.15, World.pedra)
		q:caixa("Manequim", -0.9, 0.9, 2.4, 4.8, -0.5, 0.5, if x < -12 then OLIVA else World.preto)
		q:enfeite("Bolso", -0.7, -0.1, 2.8, 3.5, -0.7, -0.5, GRAFITE)
		q:enfeite("Bolso", 0.1, 0.7, 2.8, 3.5, -0.7, -0.5, GRAFITE)
		q:enfeite("Manequim", -0.4, 0.4, 5, 5.9, -0.4, 0.4, World.pedra)
		q:enfeite("Capacete", -0.55, 0.55, 5.6, 6.3, -0.55, 0.55, if x < -12 then OLIVA else World.preto)
	end
	-- guichê do porte, na esquina, com cadeiras de espera
	local p = em(o, 15.6, y, -8.4, 90)
	p:caixa("Balcao", -4, 4, 0, 3.2, -0.8, 0.8, OLIVA)
	p:caixa("Tampo", -4.2, 4.2, 3.2, 3.5, -1.1, 1.1, World.quartzo, Enum.Material.Marble)
	p:enfeite("Tela", 0.8, 2.8, 4, 5.3, 0.1, 0.3, World.preto)
	p:enfeite("Tela", 1.7, 1.9, 3.5, 4.1, 0.1, 0.3, World.cinza)
	for i = 0, 1 do
		p:enfeite("Formulario", -2.8 + i * 1.6, -1.8 + i * 1.6, 3.5, 3.6, -0.6, 0.4, World.quartzo)
	end
	Moveis.cadeira(em(p, 0, 0, 2.7), World.preto)
	p:ponto("porte", 0, 3, -3.4, 180)
	em(o, 15.2, y + 9.4, -8.4, 90):letreiro("PORTE DE ARMAS", 0, 0, 0, 8.4, 1.4, OLIVA, World.quartzo)
	for _, z in { -11.4, -5.4 } do
		o:enfeite("Cabo", 14.95, 15.05, y + 10.1, teto, z - 0.05, z + 0.05, GRAFITE)
	end
	H.longarina(em(o, 13.6, y, -22.6, 180), 4, OLIVA)
	Moveis.planta(em(o, 5, y, -23.2), 5.6)
	-- regras da loja na parede do fundo, ao lado da porta do estande
	local r = em(o, 9.2, y, ZD - 0.35)
	r:enfeite("Quadro", -2, 2, 3.2, 8.8, -0.15, 0, World.quartzo)
	r:letreiro("REGRAS", 0, 8, -0.1, 3.2, 0.9, World.quartzo, World.vermelho)
	for i = 0, 4 do
		r:enfeite("Texto", -1.6, 1.6 - i % 2 * 0.7, 6.8 - i * 0.7, 7 - i * 0.7, -0.2, -0.15, World.cinza)
	end
	for _, q in { { -10, -18 }, { 4, -18 }, { -8, -8 }, { 6, -8 }, { 16, -16 }, { 15, -2.6 } } do
		o:luminaria(q[1], teto, q[2], 4, 0.8, 18, 0.36)
	end
	-- escada
	o:lance(ESCADA[1], ESCADA[2], ESCADA[3], ESCADA[4], y, A2, y, World.cinza, OLIVA)
	o:barra(
		"Corrimao",
		Vector3.new(ESCADA[2] - 0.2, y + 3.6, ESCADA[3]),
		Vector3.new(ESCADA[2] - 0.2, A2 + 3.6, ESCADA[4]),
		0.25,
		0.25,
		World.latao
	)
	for i = 0, 4 do
		local t = i / 5
		local pz, py = ESCADA[3] + 0.8 + t * 15.6, y + t * (A2 - y) + 0.6
		o:enfeite("Balaustre", ESCADA[2] - 0.28, ESCADA[2] - 0.12, py, py + 3.4, pz - 0.08, pz + 0.08, GRAFITE)
	end
	placa(o, "Curso e porte", ESCADA[2] + 0.1, y + 7, -1.6, -90, 6)
end

---------------------------------------------------------------------------------------------
-- Térreo: estande de tiro

local function estande(o: Kit.Obra)
	local y, teto = PISO, A2 - LAJE
	local entra = vao(13.4, 17, y)
	o:parede("x", ZD, -X + 0.5, X - 0.5, y, teto, 0.6, PAREDE, { entra }, World.cinza)
	porta(o, "x", ZD, entra, true)
	placa(o, "Estande de tiro", 15.2, y + 10, ZD - 0.35, 0, 7.4)
	P.piso(o, -X + 0.5, X - 0.5, ZD + 0.3, ZT - 0.5, y, World.cinza, Mat.sidewalk)
	-- barreira de areia no fundo das pistas
	o:caixa("Barreira", -20.5, -19.4, y, teto, ZD + 0.3, ZT - 0.5, World.preto)
	for i = 0, 7 do
		local z = 4.2 + i * 3.1
		o:enfeite("Borracha", -19.4, -19.1, y + 0.4, y + 9, z - 1.4, z + 1.4, GRAFITE)
	end
	local z0, passo, n = 4, 5.7, 4
	for i = 0, n do
		local z = z0 + i * passo
		o:caixa("Divisoria", TIRO.mesa - 0.6, TIRO.mesa + 4.4, y, y + 7.6, z - 0.15, z + 0.15, OLIVA)
		o:enfeite("Vidro", TIRO.mesa + 1, TIRO.mesa + 4, y + 3.6, y + 6.8, z - 0.18, z + 0.18, World.vidroEscuro)
		o:enfeite("Pista", -19, TIRO.mesa, y + 0.06, y + 0.1, z - 0.1, z + 0.1, World.amarelo)
		if i < n then
			local zm = z + passo / 2
			o:caixa("Bancada", TIRO.mesa - 0.6, TIRO.mesa + 0.8, y + 2.9, y + 3.2, z + 0.15, z + passo - 0.15, MADEIRA)
			o:enfeite("Pistola", TIRO.mesa - 0.4, TIRO.mesa + 0.6, y + 3.2, y + 3.4, zm + 0.8, zm + 1.1, World.preto)
			o:enfeite("Fone", TIRO.mesa, TIRO.mesa + 0.6, y + 3.2, y + 3.8, zm - 1.6, zm - 1, World.amarelo)
			o:enfeite("TrilhoDoAlvo", TIRO.alvo, TIRO.mesa, y + 9.8, y + 10, zm - 0.1, zm + 0.1, World.pedra)
			D.alvo(em(o, TIRO.alvo + i % 2 * 9, y, zm, -90))
			em(o, TIRO.mesa - 0.6, y + 9, zm, -90):letreiro(tostring(i + 1), 0, 0, 0, 1.8, 1.6, GRAFITE, World.amarelo)
			o:ponto("tiro", TIRO.atirador, y + 3, zm, 90):SetAttribute("pista", i + 1)
			o:luminaria(-9, teto, zm, 5, 0.6, 17, 0.3, true)
			if i % 2 == 0 then
				o:luminaria(2, teto, zm + 2.8, 5, 0.6, 16, 0.18, true)
			end
		end
	end
	-- atrás das pistas: óculos e fones, banco e a porta dos fundos
	H.longarina(em(o, 19.2, y, 12, 90), 3, OLIVA)
	local c = em(o, 20.3, y, 21, 90)
	c:enfeite("Painel", -2.2, 2.2, 3, 7.4, -0.15, 0, MADEIRA, LENHO)
	for i = 0, 2 do
		c:enfeite("Fone", -1.7 + i * 1.3, -0.9 + i * 1.3, 5.4, 6.4, -0.5, -0.15, World.amarelo)
		c:enfeite("Oculos", -1.7 + i * 1.3, -0.9 + i * 1.3, 4, 4.3, -0.4, -0.15, World.preto)
	end
	o:ponto("entrega_de_mercadoria", 17.2, y + 3, 24.2, 180)
	for _, z in { 7, 16, 24 } do
		o:luminaria(17, teto, z, 3, 0.7, 14, 0.3, true)
	end
end

---------------------------------------------------------------------------------------------
-- 2º andar

local CORREDOR = 6.6 -- parede sul do corredor (o norte é a parede em z = ZD)

local function segundo(o: Kit.Obra)
	local y, teto = A2, COB - LAJE
	-- corredor, na chegada da escada
	P.piso(o, -X + 0.5, X - 0.5, ESCADA[4], CORREDOR - 0.3, y, World.carvalho, TABUA)
	local curso, psico = vao(1, 4.6, y), vao(-13.6, -10, y)
	o:parede("x", ZD - 0.6, ESCADA[2] + 0.3, X - 0.5, y, teto, 0.6, PAREDE, { curso, psico })
	porta(o, "x", ZD - 0.6, curso, true)
	porta(o, "x", ZD - 0.6, psico, true)
	placa(o, "Curso e prova do porte", 2.8, y + 9.8, ZD - 0.25, 180, 9)
	placa(o, "Psicotécnico", -11.8, y + 9.8, ZD - 0.25, 180, 6)
	-- paredes em volta do vão da escada
	o:parede("z", ESCADA[2] + 0.3, ESCADA[3] - 0.6, ZD - 0.3, y, teto, 0.6, PAREDE)
	o:parede("x", ESCADA[3] - 0.3, -X + 0.5, ESCADA[2], y, teto, 0.6, PAREDE)

	-- curso e prova: seis carteiras numeradas, lousa e armas de instrução
	local px = -5.6
	o:parede("z", px, ZF + 0.5, ZD - 0.9, y, teto, 0.6, PAREDE)
	P.piso(o, px + 0.3, X - 0.5, ZF + 0.5, ZD - 0.9, y, World.cinzaClaro:Lerp(World.azul, 0.12), Enum.Material.Fabric)
	F.lousa(em(o, px + 0.35, y, -12, -90), 10, "PORTE DE ARMAS")
	Moveis.escrivaninha(em(o, 0.4, y, -19.6, -90), 6, World.abeto)
	o:ponto("curso_de_tiro", 0.4, y + 3, -13.4, 90)
	local lugar = 0
	for i = 0, 1 do
		for k = 0, 2 do
			lugar += 1
			local x, z = 7.4 + k * 5, -18 + i * 9
			F.carteira(em(o, x, y, z, 90), OLIVA)
			o:ponto("prova_de_porte", x + 0.4, y + 3, z + 3.2, 90):SetAttribute("lugar", lugar)
		end
	end
	for _, x in { 1.5, 13.6 } do
		for _, z in { -18, -6 } do
			o:luminaria(x, teto, z, 5, 0.8, 18, 0.18, true)
		end
	end
	-- psicotécnico, em volta da escada
	P.piso(o, -X + 0.5, px - 0.3, ZF + 0.5, ESCADA[3] - 0.6, y, World.carvalho, TABUA)
	P.piso(o, ESCADA[2] + 0.6, px - 0.3, ESCADA[3] - 0.6, ZD - 0.9, y, World.carvalho, TABUA)
	Moveis.tapete(em(o, -13, y, -19.6), 9, 7, OLIVA)
	M.poltrona(em(o, -17.4, y, -19.6, -90), OLIVA)
	M.poltrona(em(o, -9, y, -19.6, 90), GRAFITE)
	Moveis.mesaDeCentro(em(o, -13.2, y, -19.6), 2.6, 2.2)
	o:ponto("psicotecnico", -13, y + 3, -15.6, 0)
	Moveis.estante(em(o, -6.7, y, -9, 90), 6, 8, MADEIRA)
	Moveis.planta(em(o, -7.4, y, -23), 5.4)
	o:luminaria(-13, teto, -19, 4, 0.8, 17, 0.34)
	o:luminaria(-10.6, teto, -6, 3, 0.8, 14, 0.32)

	-- fundos: depósito, oficina e gerência
	local dep, ofi, ger = vao(-12, -8.4, y), vao(-0.2, 3.4, y), vao(12, 15.6, y)
	o:parede("x", CORREDOR, -X + 0.5, X - 0.5, y, teto, 0.6, PAREDE, { dep, ofi, ger })
	porta(o, "x", CORREDOR, ofi)
	porta(o, "x", CORREDOR, ger)
	o:comPortas({ Acesso = "funcionarios" }):portaNoVao("x", CORREDOR, dep, World.pedra, GRAFITE, false)
	placa(o, "Depósito", -10.2, y + 9.8, CORREDOR - 0.35, 0, 5)
	placa(o, "Oficina", 1.6, y + 9.8, CORREDOR - 0.35, 0, 5)
	placa(o, "Gerência", 13.8, y + 9.8, CORREDOR - 0.35, 0, 5)
	for _, x in { -4.8, 8.4 } do
		o:parede("z", x, CORREDOR + 0.3, ZT - 0.5, y, teto, 0.6, PAREDE)
	end
	-- depósito: antessala e grade com as armas atrás
	P.piso(o, -X + 0.5, -5.1, CORREDOR + 0.3, ZT - 0.5, y, World.cinza, Mat.sidewalk)
	local grade = vao(-14.4, -10.8, y, 8)
	for _, r in { { -20.5, grade[1] }, { grade[2], -5.1 } } do
		for i = 0, math.floor((r[2] - r[1]) / 0.8) do
			o:enfeite("Barra", r[1] + i * 0.8, r[1] + i * 0.8 + 0.18, y, teto, 13.9, 14.1, World.pedra)
		end
		local b = o:caixa("Grade", r[1], r[2], y, teto, 13.9, 14.1, World.pedra)
		b.Transparency = 1
		b.CastShadow = false
	end
	o:enfeite("Verga", grade[1], grade[2], y + 8, y + 8.4, 13.8, 14.2, World.pedra)
	D.armeiro(em(o, -13, y, ZT - 0.6), 13)
	J.prateleira(em(o, -19.2, y, 20, -90), 9)
	o:ponto("deposito_de_armas", -11.6, y + 3, 22, 0)
	for i = 0, 1 do
		o:caixa("Caixote", -8.4, -5.6, y + i * 1.9, y + 1.8 + i * 1.9, 16 + i * 0.3, 20 - i * 0.3, OLIVA)
	end
	o:luminaria(-13, teto, 20.6, 5, 0.8, 17, 0.2, true)
	o:luminaria(-13, teto, 10.4, 4, 0.8, 13, 0.18, true)
	-- oficina do armeiro
	P.piso(o, -4.5, 8.1, CORREDOR + 0.3, ZT - 0.5, y, World.cinzaClaro, Mat.sidewalk)
	o:caixa("Bancada", -4.3, 6, y, y + 3, 24.6, 27.3, MADEIRA, LENHO)
	o:enfeite("Fuzil", -2.6, 1.4, y + 3, y + 3.3, 25.6, 26, World.preto)
	o:enfeite("Morsa", 3, 4.2, y + 3, y + 4, 25, 26.2, World.pedra)
	local f = em(o, -4.45, y, 16, -90)
	f:enfeite("Painel", -4, 4, 3.4, 8.4, -0.15, 0, World.pedra)
	for i = 0, 5 do
		local x = -3.3 + i * 1.3
		f:enfeite("Ferramenta", x - 0.1, x + 0.1, 4.6, 6.6, -0.35, -0.15, World.laranja)
		f:enfeite("Ferramenta", x - 0.3, x + 0.3, 6.6, 7.2, -0.35, -0.15, World.cinza)
	end
	o:ponto("armeiro", 0.8, y + 3, 21.4, 0)
	o:luminaria(1.6, teto, 21, 4, 0.8, 16, 0.22, true)
	o:luminaria(1.6, teto, 11, 4, 0.8, 14, 0.18, true)
	-- gerência
	P.piso(o, 8.7, X - 0.5, CORREDOR + 0.3, ZT - 0.5, y, World.abeto, TABUA)
	Moveis.tapete(em(o, 14.6, y, 18.6), 9, 8, OLIVA)
	Moveis.escrivaninha(em(o, 14.6, y, 20.6), 7, World.abeto)
	Moveis.cadeira(em(o, 14.6, y, 23.6), World.preto)
	for _, x in { 12.6, 16.6 } do
		Moveis.cadeira(em(o, x, y, 16.4, 180), GRAFITE)
	end
	o:caixa("Cofre", 9, 11.4, y, y + 3.6, 24.6, 27.2, GRAFITE)
	o:disco("Cofre", 10.2, y + 1.9, 24.5, 1.2, 0.2, World.latao)
	Moveis.planta(em(o, 19, y, 26), 5.4)
	o:ponto("gerencia", 14.6, y + 3, 12.6, 180)
	o:luminaria(14.6, teto, 18, 5, 0.8, 18, 0.22)
	for _, x in { -6, 9 } do
		o:luminaria(x, teto, 4.4, 5, 0.7, 14, 0.18, true)
	end
end

---------------------------------------------------------------------------------------------
-- Lado de fora

local function fora(o: Kit.Obra)
	o:laje("Chao", -22, 27.4, -34, 30, -1, -0.04, World.cinzaClaro, { { -21.5, 21.5, -25.5, 28.5 } }, Mat.sidewalk)
	o:caixa("Piso", -22, 26.8, -0.9, 0.06, -33.6, -25.5, World.cinzaClaro, Mat.plaza)
	-- canteiros na Rua do Comércio, com arbustos baixos
	for _, r in { { -23, -4 }, { 0, 27 } } do
		o:caixa("Floreira", 22.4, 25, 0, 1.1, r[1], r[2], GRAFITE)
		local n = math.floor((r[2] - r[1]) / 2.5)
		for i = 0, n - 1 do
			local z = r[1] + 0.3 + i * (r[2] - r[1] - 0.6) / n
			local h = 1.9 + i * 3 % 4 * 0.25
			o:enfeite("Folhagem", 22.7, 24.7, 1.1, h, z, z + 2.2, M.VERDES[i % 3 + 1], Enum.Material.Grass)
		end
	end
	for _, x in { -14, 14 } do
		M.jardineira(em(o, x, 0.06, -31), 3.4, 10, 5.2)
	end
	Moveis.bancoDePraca(em(o, -7.6, 0.06, -31.6, 0))
	Moveis.poste(em(o, 7.6, 0.06, -31.8), 10)
	Moveis.poste(em(o, 25.4, 0.06, -32), 10)
end

function Loja.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	casca(o:grupo("Casca"))
	loja(o:grupo("Loja"))
	estande(o:grupo("Estande"))
	segundo(o:grupo("SegundoAndar"))
	fora(o:grupo("Fora"))
end

return Loja
