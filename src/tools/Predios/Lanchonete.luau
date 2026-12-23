--!strict
-- Lanchonete (VOX-29), no estilo dos "diners" americanos: vidro na frente, faixas de aço e
-- vermelho, cabines, balcão com banquetas e cozinha aberta. Entra-se pela Avenida Central ou
-- pelo estacionamento, nos fundos.
-- Coordenadas: o meio do lote (48 x 28) em (0, 0); z negativo = Avenida Central.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.MercadoMoveis)
local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local Lanchonete = {}

Lanchonete.LARGURA = 48
Lanchonete.FUNDO = 28

local X, Z = 23.5, 13.5 -- meio das paredes
local PISO, TETO, COB = 0.06, 11.6, 12.6
local XC = 8 -- parede entre o salão e a cozinha
local ZB = 4.8 -- parede entre a cozinha e os banheiros

local VERMELHO = World.vermelho:Lerp(World.preto, 0.12)
local ACO = World.cinzaClaro
local ESCURO = World.preto:Lerp(World.cinza, 0.4)
local TURQUESA = World.ciano:Lerp(World.quartzo, 0.35)

local em = P.em
local vao, porta, vidraca = M.vao, M.porta, M.vidraca

local function casca(o: Kit.Obra)
	o:caixa("Base", -X - 0.5, X + 0.5, -1, PISO, -Z - 0.5, Z + 0.5, World.cinzaClaro)
	o:caixa("Telhado", -X - 0.5, X + 0.5, TETO, COB, -Z - 0.5, Z + 0.5, World.quartzo)
	local a, entrada, b = vao(-22, -8.6, PISO + 2.4, 6.6), vao(-7.2, -1, PISO, 8.8), vao(0.6, 6.6, PISO + 2.4, 6.6)
	local cozinha = vao(11, 20, PISO + 4.6, 4.4)
	o:parede("x", -Z, -X - 0.5, X + 0.5, PISO, TETO, 1, World.branco, { a, entrada, b, cozinha }, World.quartzo)
	vidraca(o, "x", -Z, a, 4.5)
	vidraca(o, "x", -Z, b, 3)
	vidraca(o, "x", -Z, cozinha, 3)
	M.portaDeVidro(o, "x", -Z, entrada)
	local c, fundos = vao(-22, -4.6, PISO + 2.4, 6.6), vao(-3, 3.2, PISO, 8.8)
	o:parede("x", Z, -X - 0.5, X + 0.5, PISO, TETO, 1, World.quartzo, { c, fundos }, World.branco)
	vidraca(o, "x", Z, c, 4.35)
	M.portaDeVidro(o, "x", Z, fundos, true)
	local oeste = { vao(-11.6, -2, PISO + 2.4, 6.6), vao(2, 11.6, PISO + 2.4, 6.6) }
	o:parede("z", -X, -Z + 0.5, Z - 0.5, PISO, TETO, 1, World.branco, oeste, World.quartzo)
	for _, v in oeste do
		vidraca(o, "z", -X, v, 4.8)
	end
	local servico = vao(-0.6, 2.8, PISO)
	o:parede("z", X, -Z + 0.5, Z - 0.5, PISO, TETO, 1, World.quartzo, { servico }, World.branco)
	porta(o, "z", X, servico, true)

	-- faixas que dão a volta: aço, vermelho e a testeira do telhado
	for _, r in
		{
			{ 0.3, 0.9, 0.12, ESCURO, 2 },
			{ 1, 1.7, 0.1, VERMELHO, 2 },
			{ 1.8, 2.1, 0.1, ACO, 2 },
			{ 9.6, 9.9, 0.14, ACO, 1 },
			{ 10, 11, 0.14, VERMELHO, 1 },
			{ 11.1, 11.4, 0.14, ACO, 1 },
		} :: { any }
	do
		local y0, y1, e, cor = r[1], r[2], r[3], r[4]
		local frente = if r[5] == 2 then { { -X - 0.5, -7.8 }, { -0.4, X + 0.5 } } else { { -X - 0.5, X + 0.5 } }
		local tras = if r[5] == 2 then { { -X - 0.5, -3.6 }, { 3.8, X + 0.5 } } else { { -X - 0.5, X + 0.5 } }
		for _, f in frente do
			o:enfeite("Friso", f[1], f[2], y0, y1, -Z - 0.5 - e, -Z - 0.5, cor)
		end
		for _, f in tras do
			o:enfeite("Friso", f[1], f[2], y0, y1, Z + 0.5, Z + 0.5 + e, cor)
		end
		o:enfeite("Friso", -X - 0.5 - e, -X - 0.5, y0, y1, -Z - 0.5, Z + 0.5, cor)
		if r[5] == 1 then
			o:enfeite("Friso", X + 0.5, X + 0.5 + e, y0, y1, -Z - 0.5, Z + 0.5, cor)
		end
	end
	for _, r in
		{
			{ -X - 1.6, X + 1.6, -Z - 1.6, -Z + 0.3 },
			{ -X - 1.6, X + 1.6, Z - 0.3, Z + 1.6 },
			{ -X - 1.6, -X + 0.3, -Z + 0.3, Z - 0.3 },
			{ X - 0.3, X + 1.6, -Z + 0.3, Z - 0.3 },
		}
	do
		o:caixa("Testeira", r[1], r[2], COB - 1, COB + 1, r[3], r[4], ACO)
	end
	-- letreiro em pé no telhado, em cima da porta
	o:caixa("Torre", -9.4, 1.2, COB, COB + 6, -Z - 1.2, -Z + 0.4, VERMELHO)
	for _, x in { -9.7, 1.2 } do
		o:enfeite("Torre", x, x + 0.3, COB, COB + 6.4, -Z - 1.4, -Z + 0.6, ACO)
	end
	o:letreiro("LANCHONETE", -4.1, COB + 3.4, -Z - 1.2, 10, 2.4, VERMELHO, World.branco)
	em(o, -4.1, COB + 3.4, -Z + 0.4, 180):letreiro("LANCHONETE", 0, 0, 0, 10, 2.4, VERMELHO, World.branco)
	em(o, 0, COB, Z + 1.6, 180):letreiro("LANCHONETE", 0, 0, 0, 14, 1.5, VERMELHO, World.branco)
	local g = o:grupo("LuzDaFrente")
	for _, x in { -16, -4.1, 8, 18 } do
		PatioPecas.luz(
			g:enfeite("Lampada", x - 1.4, x + 1.4, COB - 1.12, COB - 1, -Z - 1.4, -Z - 0.9, World.betula),
			16,
			0.35
		)
		PatioPecas.luz(
			g:enfeite("Lampada", x - 1.4, x + 1.4, COB - 1.12, COB - 1, Z + 0.9, Z + 1.4, World.betula),
			14,
			0.3
		)
	end
	PatioPecas.noite(g)
	o:caixa("Exaustor", 13, 17, COB, COB + 4, -9, -5, ACO)
	o:caixa("Ar", 11, 17, COB, COB + 3, 3, 8, World.pedra)
	o:coluna("Helice", 14, 5.5, COB + 3, COB + 3.2, 3.6, World.preto, false)
end

-- Cabine: mesa entre dois bancos estofados, encostada na parede em +Z.
local function cabine(o: Kit.Obra)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 1.7, 3.5)
		o:caixa("Banco", a, b, 0, 1.7, -2.4, 2.4, VERMELHO)
		local c, d = P.lados(s, 2.9, 3.5)
		o:caixa("Encosto", c, d, 1.7, 4.4, -2.4, 2.4, VERMELHO)
		o:enfeite("Friso", c, d, 4.4, 4.55, -2.45, 2.45, ACO)
		o:enfeite("Rodape", a, b, 0, 0.4, -2.45, 2.45, ESCURO)
	end
	o:caixa("Mesa", -1.4, 1.4, 2.8, 3.05, -2.2, 2.4, World.quartzo)
	o:enfeite("Friso", -1.45, 1.45, 2.84, 3, -2.25, 2.4, ACO)
	o:caixa("Pe", -0.25, 0.25, 0, 2.8, -0.25, 0.25, ACO)
	o:enfeite("Ketchup", -0.7, -0.4, 3.05, 3.95, 1.5, 1.8, World.vermelho)
	o:enfeite("Mostarda", -0.2, 0.1, 3.05, 3.95, 1.5, 1.8, World.amarelo)
	o:enfeite("Guardanapos", 0.4, 1, 3.05, 3.8, 1.4, 1.9, ACO)
end

local function jukebox(o: Kit.Obra)
	o:caixa("Jukebox", -1.7, 1.7, 0, 5.6, -1, 1, World.abeto, Enum.Material.Wood)
	o:enfeite("Jukebox", -1.4, 1.4, 5.6, 6.4, -0.9, 1, World.abeto, Enum.Material.Wood)
	o:enfeite("Luz", -1.5, -1.1, 0.6, 5.6, -1.1, -1, World.laranja, Mat.light)
	o:enfeite("Luz", 1.1, 1.5, 0.6, 5.6, -1.1, -1, World.laranja, Mat.light)
	o:enfeite("Luz", -1.1, 1.1, 5.2, 5.6, -1.1, -1, World.amarelo, Mat.light)
	o:enfeite("Discos", -1, 1, 3.4, 5, -1.08, -1, World.azulClaro)
	o:enfeite("Grade", -1, 1, 0.6, 2.6, -1.08, -1, ACO)
	o:ponto("jukebox", 0, 3, -3.4, 180)
end

local function salao(o: Kit.Obra)
	-- piso xadrez
	o:enfeite("Piso", -X + 0.5, XC - 0.4, PISO, PISO + 0.04, -Z + 0.5, Z - 0.5, World.quartzo)
	for i = 0, 9 do
		for k = 0, 8 do
			if (i + k) % 2 == 0 then
				local x, z = -X + 0.5 + i * 3.06, -Z + 0.5 + k * 2.88
				o:enfeite("Xadrez", x, x + 3.06, PISO + 0.02, PISO + 0.06, z, z + 2.88, ESCURO)
			end
		end
	end
	for _, x in { -19.2, -11.8 } do
		cabine(em(o, x, PISO, -Z + 2.9, 180))
		cabine(em(o, x + 0.2, PISO, Z - 2.9))
	end
	M.mesaPosta(em(o, -11.6, PISO, 0, 45), VERMELHO)
	-- parede da cozinha, com a passagem dos pratos
	local passa, serve = vao(-10.6, -4.4, PISO + 3.7, 3.6), vao(0.2, 3.6, PISO)
	local w1, w2 = vao(5.6, 8.6, PISO), vao(9.8, 12.8, PISO)
	o:parede("z", XC, -Z + 0.5, Z - 0.5, PISO, TETO, 0.8, TURQUESA, { passa, serve, w1, w2 }, World.quartzo)
	porta(o, "z", XC, serve)
	porta(o, "z", XC, w1)
	porta(o, "z", XC, w2)
	o:enfeite("Passa-prato", XC - 0.9, XC + 0.9, PISO + 3.5, PISO + 3.75, -10.8, -4.2, ACO)
	for i = 0, 2 do
		local z = -9.6 + i * 2
		o:coluna("Prato", XC, z, PISO + 3.75, PISO + 3.85, 1.3, World.branco, false)
		o:coluna("Hamburguer", XC, z, PISO + 3.85, PISO + 4.4, 0.8, World.laranja:Lerp(World.marrom, 0.3), false)
	end
	M.balcaoDeBar(em(o, 4, PISO, -6.6, 90), 11, 4, VERMELHO, World.quartzo)
	local caixa = em(o, 4, PISO + 3.95, -2, 90)
	caixa:enfeite("Registradora", -0.8, 0.8, 0, 0.6, -0.5, 0.7, ESCURO)
	caixa:enfeite("Tela", -0.7, 0.7, 0.8, 1.9, 0.2, 0.4, World.ciano, Mat.light)
	-- cardápio em cima da passagem
	for i = 0, 2 do
		local q = em(o, XC - 0.4, 9.2, -10.4 + i * 3.3, 90)
		q:enfeite("Cardapio", -1.5, 1.5, -1.2, 1.2, -0.15, 0, ESCURO)
		for k = 0, 2 do
			q:enfeite("Cardapio", -1.2, 0.4 + k % 2 * 0.4, 0.5 - k * 0.6, 0.7 - k * 0.6, -0.2, -0.15, World.quartzo)
		end
		q:enfeite("Cardapio", 1, 1.3, -0.7, 0.9, -0.2, -0.15, World.amarelo)
	end
	jukebox(em(o, -X + 1.6, PISO, 0, -90))
	em(o, XC - 0.4, 9.6, 9.2, 90):letreiro("BANHEIROS", 0, 0, 0, 6, 1.2, VERMELHO, World.branco)
	for _, x in { -17.6, -8, 1 } do
		for _, z in { -7.6, 0, 7.6 } do
			o:luminaria(x, TETO, z, 3.2, 1, 18, 0.21)
		end
	end
	o:ponto("lanchonete", 0.8, PISO + 3, 1.4, -45)
end

local function cozinha(o: Kit.Obra)
	local x0, x1 = XC + 0.4, X - 0.5
	o:enfeite("Piso", x0, x1, PISO, PISO + 0.05, -Z + 0.5, ZB, World.cinzaClaro)
	o:caixa("Parede", x0, x1, PISO, TETO, ZB, ZB + 0.6, World.quartzo)
	-- chapa, fritadeira e fogão na parede da rua
	local f = em(o, 0, PISO, -Z + 1.7)
	f:caixa("Chapa", 10, 14.4, 0, 3.3, -1.1, 1.1, ACO)
	f:enfeite("Chapa", 10.2, 14.2, 3.3, 3.42, -0.9, 0.9, ESCURO)
	for i = 0, 2 do
		f:coluna("Carne", 11 + i * 1.2, 0, 3.42, 3.6, 0.8, World.marrom, false)
	end
	f:caixa("Fritadeira", 14.8, 18, 0, 3.3, -1.1, 1.1, ACO)
	for i = 0, 1 do
		f:enfeite("Oleo", 15 + i * 1.5, 16.3 + i * 1.5, 3.3, 3.36, -0.8, 0.8, World.amarelo:Lerp(World.laranja, 0.4))
	end
	f:caixa("Bancada", 18.4, x1, 0, 3.3, -1.1, 1.1, ACO)
	f:caixa("Coifa", 10, 18, 9.2, 10.6, -1.1, 1.4, ACO)
	-- bancada do meio e geladeira
	o:caixa("Bancada", 13, 19.6, PISO, 3.3, -6.6, -4.4, ACO)
	for i, cor in { World.lima, World.vermelho, World.amarelo, World.betula } do
		o:enfeite("Ingrediente", 12.2 + i * 1.6, 13.4 + i * 1.6, 3.3, 3.7, -6, -5, cor)
	end
	C.geladeira(em(o, 19.6, PISO, ZB), 6, "frios", 4)
	H.pia(em(o, 14, PISO, ZB - 1))
	o:luminaria(12.6, TETO, -4, 4, 1.2, 20, 0.35, true)
	o:luminaria(19, TETO, -4, 4, 1.2, 20, 0.35, true)
	o:ponto("cozinha", 12.4, PISO + 3, -9, 0)
	o:ponto("entrega_de_mercadoria", 20.4, PISO + 3, -1.4, 90)
end

local function banheiros(o: Kit.Obra)
	local x0, x1 = XC + 0.4, X - 0.5
	o:caixa("Parede", x0, x1, PISO, TETO, 9, 9.4, World.quartzo)
	for i, z in { 7.2, 11.2 } do
		local a, b = if i == 1 then ZB + 0.6 else 9.4, if i == 1 then 9 else Z - 0.5
		o:enfeite("Piso", x0, x1, PISO, PISO + 0.05, a, b, TURQUESA)
		M.vaso(em(o, x1 - 1.6, PISO, z, 90))
		H.pia(em(o, 16.6, PISO, b - 1))
		o:luminaria(14, TETO, z, 4, 1, 14, 0.3, true)
	end
end

-- Mesas na calçada da avenida.
local function terraco(o: Kit.Obra)
	for i, p in { { 6.4, -20.4 }, { 17.4, -21 } } do
		local g = em(o, p[1], 0, p[2], i * 25)
		g:coluna("Pe", 0, 0, 0, 2.7, 0.7, ESCURO)
		g:coluna("Mesa", 0, 0, 2.7, 3, 4.4, World.quartzo)
		M.guardaSol(g, VERMELHO, World.quartzo)
		for k = 0, 2 do
			local c = em(em(g, 0, 0, 0, k * 120), 0, 0, 3.6)
			c:caixa("Cadeira", -0.95, 0.95, 1.5, 1.8, -0.95, 0.95, ACO)
			c:caixa("Cadeira", -0.95, 0.95, 1.8, 4.2, 0.7, 0.95, ACO)
			for _, x in { -0.75, 0.75 } do
				c:enfeite("Pe", x - 0.1, x + 0.1, 0, 1.5, -0.8, -0.6, ESCURO)
				c:enfeite("Pe", x - 0.1, x + 0.1, 0, 1.5, 0.65, 0.85, ESCURO)
			end
		end
	end
	for _, x in { -20, -11, 1.4 } do
		M.jardineira(em(o, x, 0, -Z - 3.4), 2.6, 5, 3)
	end
end

function Lanchonete.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	casca(o)
	salao(o)
	cozinha(o)
	banheiros(o)
	terraco(o)
end

return Lanchonete
