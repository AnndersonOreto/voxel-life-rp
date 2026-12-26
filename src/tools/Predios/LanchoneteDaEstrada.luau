--!strict
-- Lanchonete do Posto 2 (VOX-34): parada de caminhoneiro, de tijolo e madeira, com o telhado à
-- vista por dentro, mesas compridas, balcão, cozinha, dois banheiros e o chuveiro.
-- Coordenadas: o meio do prédio (64 x 26) em (0, 0); z negativo = as bombas; x negativo = o
-- pátio dos caminhões. A varanda passa 4,4 studs da frente.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.MercadoMoveis)
local H = require(script.Parent.HospitalMoveis)
local I = require(script.Parent.IndustriaPecas)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local PraiaPecas = require(script.Parent.PraiaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local L = {}

local X, Z = 31.5, 12.5 -- meio das paredes
local PISO, ALTO, FORRO = 0.06, 12, 10.6
local XC = 9 -- parede entre o salão e os fundos
local ZC, ZH = 1.2, 5.5 -- paredes do corredor dos banheiros
local VARANDA = -17.4

local TIJOLO = World.tijolo:Lerp(World.marrom, 0.28)
local MADEIRA = World.abeto
local CLARA = World.betula:Lerp(World.quartzo, 0.55)
local TELHA = World.cinza:Lerp(World.pedra, 0.2)
local VERMELHO = World.vermelho:Lerp(World.preto, 0.08)
local ACO = World.cinzaClaro
local ESCURO = World.preto:Lerp(World.cinza, 0.45)

local em = P.em
local vao, porta, vidraca = M.vao, M.porta, M.vidraca

local function casca(o: Kit.Obra)
	o:caixa("Base", -X - 0.5, X + 0.5, -1, PISO, -Z - 0.5, Z + 0.5, World.cinzaClaro)
	local frente = {
		vao(-29, -19.5, PISO + 2.4, 6.6),
		vao(-17.1, -10.9, PISO, 8.8),
		vao(-8.5, 2.5, PISO + 2.4, 6.6),
		vao(12, 20, PISO + 4.6, 4.2),
		vao(25, 28.6, PISO),
	}
	o:parede("x", -Z, -X - 0.5, X + 0.5, PISO, ALTO, 1, TIJOLO, frente, CLARA)
	for _, i in { 1, 3, 4 } do
		vidraca(o, "x", -Z, frente[i], 4)
	end
	M.portaDeVidro(o, "x", -Z, frente[2])
	porta(o, "x", -Z, frente[5])
	local tras = {
		vao(-29, -20, PISO + 2.4, 6.6),
		vao(-17.5, -8.5, PISO + 2.4, 6.6),
		vao(12, 14, PISO + 6.6, 2),
		vao(19, 21, PISO + 6.6, 2),
	}
	o:parede("x", Z, -X - 0.5, X + 0.5, PISO, ALTO, 1, CLARA, tras, TIJOLO)
	for _, v in tras do
		vidraca(o, "x", Z, v, 4.5)
	end
	-- lado do pátio dos caminhões: porta larga entre duas janelas
	local oeste = { vao(-11, -4.6, PISO + 2.4, 6.6), vao(-3.1, 3.1, PISO, 8.8), vao(4.6, 11, PISO + 2.4, 6.6) }
	o:parede("z", -X, -Z + 0.5, Z - 0.5, PISO, ALTO, 1, TIJOLO, oeste, CLARA)
	vidraca(o, "z", -X, oeste[1], 3.2)
	vidraca(o, "z", -X, oeste[3], 3.2)
	M.portaDeVidro(o, "z", -X, oeste[2])
	local leste = vao(2, 5, PISO + 4, 4)
	o:parede("z", X, -Z + 0.5, Z - 0.5, PISO, ALTO, 1, CLARA, { leste }, TIJOLO)
	vidraca(o, "z", X, leste, 3)
	-- embasamento de pedra
	I.faixa(o, "x", -Z, -1, { -X - 0.5, X + 0.5, PISO, PISO + 2 }, frente, World.pedra)
	I.faixa(o, "x", Z, 1, { -X - 0.5, X + 0.5, PISO, PISO + 2 }, tras, World.pedra)
	I.faixa(o, "z", -X, -1, { -Z - 0.5, Z + 0.5, PISO, PISO + 2 }, oeste, World.pedra)
	I.faixa(o, "z", X, 1, { -Z - 0.5, Z + 0.5, PISO, PISO + 2 }, { leste }, World.pedra)
	-- cantos de madeira
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local a, b = P.lados(sx, X - 0.4, X + 0.8)
			local c, d = P.lados(sz, Z - 0.4, Z + 0.8)
			o:enfeite("Canto", a, b, PISO, ALTO, c, d, MADEIRA)
		end
	end
	PraiaPecas.duasAguas(o, { -X - 0.5, X + 0.5, -Z - 0.5, Z + 0.5 }, ALTO, 6.4, 1, TELHA, TIJOLO)
	-- tesouras do telhado, à vista no salão
	for _, x in { -24, -15.5, -7, 1.5 } do
		o:enfeite("Tesoura", x - 0.35, x + 0.35, ALTO - 0.7, ALTO, -Z + 0.5, Z - 0.5, MADEIRA)
		o:enfeite("Tesoura", x - 0.3, x + 0.3, ALTO, ALTO + 5.8, -0.35, 0.35, MADEIRA)
		for _, s in { -1, 1 } do
			o:barra("Tesoura", Vector3.new(x, ALTO + 0.1, s * 7), Vector3.new(x, ALTO + 4, 0), 0.5, 0.5, MADEIRA)
		end
	end
	-- chaminé da cozinha
	o:caixa("Chamine", 14.6, 17.6, FORRO + 0.4, 21, -8, -5, TIJOLO)
	o:enfeite("Chamine", 14.3, 17.9, 20.4, 21.2, -8.3, -4.7, World.pedra)
end

-- Varanda de madeira na frente, com o letreiro em cima e bancos para esperar.
local function varanda(o: Kit.Obra)
	local g = o:grupo("Varanda")
	g:caixa("Deque", -X - 0.5, X + 0.5, -1, PISO, VARANDA + 0.4, -Z - 0.5, World.carvalho, Mat.boardwalk)
	g:caixa("Telhado", -X - 1, X + 1, 10.4, 10.9, VARANDA, -Z - 0.5, TELHA)
	g:enfeite("Testeira", -X - 1.1, X + 1.1, 9.8, 11, VARANDA - 0.3, VARANDA, MADEIRA)
	for _, x in { -31, -19, -9, 1, 11, 21, 31 } do
		g:caixa("Coluna", x - 0.4, x + 0.4, PISO, 10.4, VARANDA + 0.6, VARANDA + 1.4, MADEIRA)
		if math.abs(x) < 30 then
			for _, s in { -1, 1 } do
				g:barra(
					"MaoFrancesa",
					Vector3.new(x, 8.4, VARANDA + 1),
					Vector3.new(x + s * 1.9, 10.3, VARANDA + 1),
					0.4,
					0.4,
					MADEIRA
				)
			end
		end
	end
	g:caixa("Painel", -25.4, -2.6, 10.9, 15, VARANDA - 0.2, VARANDA + 0.4, VERMELHO)
	g:enfeite("Moldura", -25.8, -2.2, 15, 15.5, VARANDA - 0.4, VARANDA + 0.6, World.amarelo)
	g:letreiro("LANCHONETE", -14, 13, VARANDA - 0.2, 21, 3, VERMELHO, World.branco)
	I.banco(em(g, -24.4, PISO, -Z - 1.5), 7)
	I.banco(em(g, -3, PISO, -Z - 1.5), 7)
	-- freezer de gelo e gaiola de botijões
	g:caixa("Gelo", 5, 10, PISO, 6, -Z - 2.9, -Z - 0.5, World.branco)
	g:enfeite("Gelo", 5.2, 7.4, 1, 5.2, -Z - 3, -Z - 2.9, World.azulClaro)
	g:enfeite("Gelo", 7.6, 9.8, 1, 5.2, -Z - 3, -Z - 2.9, World.azulClaro)
	for i = 0, 2 do
		for k = 0, 1 do
			g:coluna(
				"Botijao",
				13.4 + i * 1.7,
				-Z - 1.6,
				PISO + 0.2 + k * 2.8,
				PISO + 2.5 + k * 2.8,
				1.4,
				World.azul,
				false
			)
		end
		g:enfeite("Gaiola", 12.5 + i * 1.7, 12.6 + i * 1.7, PISO, 6, -Z - 2.6, -Z - 2.5, ACO)
	end
	g:caixa("Gaiola", 12.3, 18, 6, 6.2, -Z - 2.7, -Z - 0.5, ACO)
	local grade = g:caixa("Gaiola", 12.3, 18, PISO, 6, -Z - 2.65, -Z - 2.5, ACO)
	grade.Transparency = 0.75
	local luz = g:grupo("LuzDaVaranda")
	for _, x in { -25, -14, -3, 8, 19, 28 } do
		PatioPecas.luz(luz:enfeite("Lampada", x - 0.7, x + 0.7, 9.9, 10.4, -Z - 3, -Z - 1.6, World.betula), 16, 0.32)
	end
	PatioPecas.noite(luz)
end

-- Mesa comprida de madeira com dois bancos.
local function mesa(o: Kit.Obra)
	o:caixa("Mesa", -3.8, 3.8, 2.8, 3.15, -1.5, 1.5, World.carvalho, Mat.boardwalk)
	for _, x in { -2.8, 2.8 } do
		o:caixa("Pe", x - 0.25, x + 0.25, 0, 2.8, -1.1, 1.1, MADEIRA)
	end
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 2.1, 3.5)
		local p = o:caixa("Banco", -3.8, 3.8, 1.5, 1.85, a, b, World.carvalho, Mat.boardwalk)
		CollectionService:AddTag(p, "Assento")
		for _, x in { -3, 3 } do
			o:caixa("Pe", x - 0.2, x + 0.2, 0, 1.5, a + 0.2, b - 0.2, MADEIRA)
		end
	end
	o:enfeite("Ketchup", -0.7, -0.4, 3.15, 4, -0.15, 0.15, World.vermelho)
	o:enfeite("Mostarda", -0.2, 0.1, 3.15, 4, -0.15, 0.15, World.amarelo)
	o:enfeite("Guardanapos", 0.4, 1, 3.15, 3.9, -0.25, 0.25, ACO)
end

local function salao(o: Kit.Obra)
	o:enfeite("Piso", -X + 0.5, XC - 0.4, PISO, PISO + 0.05, -Z + 0.5, Z - 0.5, World.carvalho, Mat.boardwalk)
	for _, p in { { -25, -7.4 }, { -5.4, -7.4 }, { -25, 7.6 }, { -13.4, 7.6 }, { -1.8, 7.6 } } do
		mesa(em(o, p[1], PISO + 0.05, p[2]))
	end
	-- parede dos fundos: passa-prato, porta da cozinha e a boca do corredor
	local passa, serve, corredor = vao(-11, -5, PISO + 3.7, 3.6), vao(-3.4, -0.2, PISO), vao(1.6, 5.1, PISO)
	o:parede("z", XC, -Z + 0.5, Z - 0.5, PISO, ALTO, 0.8, CLARA, { passa, serve, corredor }, World.quartzo)
	o:enfeite("Lambri", XC - 0.5, XC - 0.4, PISO, PISO + 3.4, -Z + 0.5, -3.6, MADEIRA)
	porta(o, "z", XC, serve)
	o:enfeite("Passa-prato", XC - 0.9, XC + 0.9, PISO + 3.5, PISO + 3.75, -11.2, -4.8, ACO)
	for i = 0, 2 do
		local z = -10 + i * 2
		o:coluna("Prato", XC, z, PISO + 3.75, PISO + 3.85, 1.3, World.branco, false)
		o:coluna("Lanche", XC, z, PISO + 3.85, PISO + 4.4, 0.8, World.laranja:Lerp(World.marrom, 0.3), false)
	end
	M.balcaoDeBar(em(o, 4.2, PISO, -6.4, 90), 10.4, 4, MADEIRA, World.quartzo)
	local caixa = em(o, 4.2, PISO + 3.95, -2.2, 90)
	caixa:enfeite("Registradora", -0.8, 0.8, 0, 0.6, -0.5, 0.7, ESCURO)
	caixa:enfeite("Tela", -0.7, 0.7, 0.8, 1.9, 0.2, 0.4, World.ciano, Mat.light)
	for i = 0, 2 do
		local q = em(o, XC - 0.4, 9.3, -10.2 + i * 2.9, 90)
		q:enfeite("Cardapio", -1.3, 1.3, -1.2, 1.2, -0.15, 0, ESCURO)
		for k = 0, 2 do
			q:enfeite("Cardapio", -1, 0.3 + k % 2 * 0.4, 0.5 - k * 0.6, 0.7 - k * 0.6, -0.2, -0.15, World.quartzo)
		end
	end
	C.geladeira(em(o, XC - 0.4, PISO, 8.8, 90), 6, "bebidas", 2)
	Moveis.tv(em(o, 3, 0, Z - 0.5), 8.8, 7)
	-- rodas de carroça penduradas: os lustres
	for _, x in { -20, -4 } do
		local g = em(o, x, 0, 0)
		P.aro(g, 2.6, ALTO - 1.6, 0.5, 10, MADEIRA)
		for k = 0, 1 do
			local a = k * math.pi / 2
			local d = Vector3.new(math.cos(a), 0, math.sin(a)) * 2.6
			local y = Vector3.new(0, ALTO - 1.6, 0)
			g:barra("Raio", y - d, y + d, 0.3, 0.3, MADEIRA)
		end
		g:enfeite("Corrente", -0.08, 0.08, ALTO - 1.4, ALTO + 5.6, -0.08, 0.08, ESCURO)
		g:luminaria(0, ALTO - 1.8, 0, 1, 1, 26, 0.3)
	end
	for _, x in { -26, -12, 2 } do
		for _, z in { -7.4, 7.6 } do
			o:enfeite("Fio", x - 0.05, x + 0.05, 10, ALTO + 2.6, z - 0.05, z + 0.05, ESCURO)
			o:luminaria(x, 10, z, 1.4, 1.4, 16, 0.16)
		end
	end
	o:ponto("lanchonete", 0.6, PISO + 3, 0.6, -45)
	o:ponto("conveniencia", 3.4, PISO + 3, 8.8, -90)
end

local function cozinha(o: Kit.Obra)
	local x0, x1 = XC + 0.4, X - 0.5
	o:caixa("Forro", x0, x1, FORRO, FORRO + 0.4, -Z + 0.5, Z - 0.5, World.quartzo)
	o:enfeite("Piso", x0, x1, PISO, PISO + 0.05, -Z + 0.5, ZC - 0.3, World.cinzaClaro)
	o:parede("x", ZC, x0, x1, PISO, FORRO, 0.6, World.quartzo, {})
	local f = em(o, 0, PISO, -Z + 1.7)
	f:caixa("Chapa", 12, 16.4, 0, 3.3, -1.1, 1.1, ACO)
	f:enfeite("Chapa", 12.2, 16.2, 3.3, 3.42, -0.9, 0.9, ESCURO)
	for i = 0, 2 do
		f:coluna("Carne", 13 + i * 1.2, 0, 3.42, 3.6, 0.8, World.marrom, false)
	end
	f:caixa("Fritadeira", 16.8, 20, 0, 3.3, -1.1, 1.1, ACO)
	for i = 0, 1 do
		f:enfeite("Oleo", 17 + i * 1.5, 18.3 + i * 1.5, 3.3, 3.36, -0.8, 0.8, World.amarelo:Lerp(World.laranja, 0.4))
	end
	f:caixa("Coifa", 12, 20, 9.2, FORRO - PISO, -1.1, 1.6, ACO)
	o:caixa("Bancada", 14, 22, PISO, 3.3, -5.8, -3.6, ACO)
	for i, cor in { World.lima, World.vermelho, World.amarelo, World.betula } do
		o:enfeite("Ingrediente", 13.4 + i * 1.6, 14.6 + i * 1.6, 3.3, 3.7, -5.2, -4.2, cor)
	end
	C.geladeira(em(o, 26.6, PISO, ZC - 0.3), 7, "frios", 4)
	H.pia(em(o, 13, PISO, ZC - 1.3))
	o:luminaria(14, FORRO, -5, 4, 1.2, 18, 0.3, true)
	o:luminaria(25, FORRO, -5, 4, 1.2, 18, 0.3, true)
	o:ponto("cozinha", 16, PISO + 3, -7.6, 0)
	o:ponto("entrega_de_mercadoria", 26.8, PISO + 3, -7, 0)
end

local function fundos(o: Kit.Obra)
	local x0, x1 = XC + 0.4, X - 0.5
	o:enfeite("Piso", x0, x1, PISO, PISO + 0.05, ZC + 0.3, ZH - 0.3, World.carvalho, Mat.boardwalk)
	local portas = { vao(11.2, 14.4, PISO), vao(18.2, 21.4, PISO), vao(25.6, 28.8, PISO) }
	o:parede("x", ZH, x0, x1, PISO, FORRO, 0.6, CLARA, portas, World.quartzo)
	local salas = { { x0, 16.25 }, { 16.75, 23.45 }, { 23.95, x1 } }
	for i, s in salas do
		porta(o, "x", ZH, portas[i])
		o:enfeite("Piso", s[1], s[2], PISO, PISO + 0.05, ZH + 0.3, Z - 0.5, World.azulClaro:Lerp(World.quartzo, 0.6))
		if i > 1 then
			o:caixa("Parede", s[1] - 0.5, s[1], PISO, FORRO, ZH + 0.3, Z - 0.5, World.quartzo)
		end
		o:luminaria((s[1] + s[2]) / 2, FORRO, 9, 3, 1, 12, 0.3, true)
	end
	for i = 1, 2 do
		M.vaso(em(o, salas[i][2] - 1.7, PISO, Z - 2))
		H.pia(em(o, salas[i][1] + 2.3, PISO, Z - 1.6))
	end
	M.box(em(o, x1 - 2.1, PISO, Z - 2.6))
	o:enfeite("Toalheiro", 24.2, 26.6, 5.4, 5.6, Z - 0.8, Z - 0.5, ACO)
	o:enfeite("Toalha", 24.6, 26, 3, 5.5, Z - 0.75, Z - 0.6, World.vermelho)
	o:ponto("chuveiro", 26.2, PISO + 3, 8.4, -135)
	em(o, XC - 0.4, 9.4, 3.3, 90):letreiro("BANHEIROS", 0, 0, 0, 5, 1.1, VERMELHO, World.branco)
	o:luminaria(20, FORRO, (ZC + ZH) / 2, 5, 1, 16, 0.26)
end

function L.construir(o: Kit.Obra)
	local g = o:grupo("Lanchonete")
	casca(g)
	varanda(g)
	salao(g)
	cozinha(g)
	fundos(g)
end

return L
