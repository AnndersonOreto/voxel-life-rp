--!strict
-- Central de Táxi (VOX-29): saguão com guichê e despacho, sala dos motoristas, ponto coberto
-- para passageiros e o pátio com as vagas dos táxis. É a casa da profissão de Taxista (VOX-62).
--
-- Coordenadas: x corre pela Avenida Central, z = 0 é a beira do terreno na avenida e z positivo
-- vai para dentro da quadra. A entrada de carros da quadra fica em x de 42 a 58.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local D = require(script.Parent.DelegaciaMoveis)
local Galeria = require(script.Parent.Galeria)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local Central = {}

Central.VAGAS = 5
Central.PORTAS = { -31, -10.5 } -- x das portas da frente e do pátio

local X0, X1, Z0, Z1 = -46, -2, 9, 33
local TETO = 13
local PISO = 0.06
local AMARELO = World.amarelo
local ESCURO = World.preto:Lerp(World.cinza, 0.5)
local PAREDE = World.quartzo:Lerp(World.branco, 0.4)

local em = P.em
local vao, vidraca = M.vao, M.vidraca
local asfalto, linha = PatioPecas.asfalto, PatioPecas.linha

-- Faixa quadriculada de táxi, de x0 a x1, encostada em z (+Z é a parede).
local function xadrez(o: Kit.Obra, x0: number, x1: number, y: number, lado: number)
	o:enfeite("Faixa", x0, x1, y, y + lado * 2, -0.1, 0, AMARELO)
	local n = math.floor((x1 - x0) / lado + 0.5)
	for i = 0, n - 1 do
		local k = i % 2
		local x = x0 + i * (x1 - x0) / n
		o:enfeite("Faixa", x, x + (x1 - x0) / n, y + k * lado, y + (k + 1) * lado, -0.16, -0.1, World.preto)
	end
end

-- Táxi amarelo de enfeite; a frente fica em -Z.
function Central.taxi(o: Kit.Obra)
	o:caixa("Taxi", -3.2, 3.2, 1, 3.1, -7, 7, AMARELO)
	o:caixa("Taxi", -2.8, 2.8, 3.1, 5.4, -3, 4.6, AMARELO)
	o:enfeite("Vidro", -2.86, 2.86, 3.4, 5, -2.5, 4.1, World.vidroEscuro)
	o:enfeite("Vidro", -2.5, 2.5, 3.4, 5, -3.08, 4.68, World.vidroEscuro)
	o:enfeite("Coluna", -2.9, 2.9, 3.1, 5.4, 0.5, 0.9, AMARELO)
	o:enfeite("Parachoque", -3.3, 3.3, 1, 1.6, -7.2, 7.2, ESCURO)
	for _, s in { -1, 1 } do
		xadrez(em(o, s * 3.2, 0, 0, -s * 90), -5, 5, 2, 0.4)
		for _, z in { -4.3, 4.3 } do
			em(o, s * 2.9, 1.2, z, 90):disco("Roda", 0, 0, 0, 2.4, 0.8, World.preto)
			em(o, s * 3.32, 1.2, z, 90):disco("Calota", 0, 0, 0, 1.3, 0.1, World.cinzaClaro)
		end
		o:enfeite("Farol", s * 2.4 - 0.5, s * 2.4 + 0.5, 2.1, 2.7, -7.08, -7, World.quartzo)
		o:enfeite("Lanterna", s * 2.4 - 0.5, s * 2.4 + 0.5, 2.1, 2.7, 7, 7.08, World.vermelho)
	end
	local l = em(o, 0, 5.4, 0.4)
	l:enfeite("Luminoso", -1.5, 1.5, 0, 0.9, -0.4, 0.4, World.quartzo)
	l:letreiro("TÁXI", 0, 0.45, -0.4, 2.8, 0.8, World.quartzo, World.preto)
end

local function predio(o: Kit.Obra)
	local g = o:grupo("Central")
	local cx = (X0 + X1) / 2
	g:caixa("Piso", X0, X1, -1, PISO, Z0, Z1, World.cinzaClaro)
	g:laje("Calcada", X0 - 3, 41, -4, 36.2, -1, 0.02, World.cinzaClaro, { { X0, X1, Z0, Z1 } }, Mat.sidewalk)
	local frente = vao(Central.PORTAS[1] - 3.5, Central.PORTAS[1] + 3.5, PISO, 9)
	local tras = vao(Central.PORTAS[2] - 3, Central.PORTAS[2] + 3, PISO, 9)
	local vitrine = { X0 + 1.5, -18, 1, 10 }
	g:parede("x", Z0, X0, X1, PISO, TETO + 2, 1, PAREDE, { { vitrine[1], vitrine[2], PISO, 10 }, { -14, -5, 4, 10 } })
	g:caixa("Base", vitrine[1], frente[1], PISO, 1, Z0 - 0.3, Z0 + 0.3, ESCURO)
	g:caixa("Base", frente[2], vitrine[2], PISO, 1, Z0 - 0.3, Z0 + 0.3, ESCURO)
	vidraca(g, "x", Z0, { vitrine[1], vitrine[2], 1, 10 }, 5, { frente })
	vidraca(g, "x", Z0, { -14, -5, 4, 10 }, 4.5)
	M.portaDeVidro(g, "x", Z0, frente)
	local saguao = vao(-24, -18, PISO, 9)
	g:parede("x", Z1, X0, X1, PISO, TETO + 2, 1, PAREDE, { tras, saguao, { -40, -30, 4, 10 } })
	M.portaDeVidro(g, "x", Z1, tras, true)
	M.portaDeVidro(g, "x", Z1, saguao, true)
	vidraca(g, "x", Z1, { -40, -30, 4, 10 }, 5)
	g:parede("z", X0 + 0.5, Z0 + 0.5, Z1 - 0.5, PISO, TETO + 2, 1, PAREDE)
	g:parede("z", X1 - 0.5, Z0 + 0.5, Z1 - 0.5, PISO, TETO + 2, 1, PAREDE, { { 14, 28, 4, 10 } })
	vidraca(g, "z", X1 - 0.5, { 14, 28, 4, 10 }, 4.7)
	g:caixa("Cobertura", X0, X1, TETO, TETO + 1, Z0, Z1, World.quartzo)
	-- faixa quadriculada em volta e o letreiro no telhado
	xadrez(em(g, 0, 0, Z0 - 0.5), X0, X1, TETO - 1.4, 1)
	xadrez(em(g, 0, 0, Z1 + 0.5, 180), -X1, -X0, TETO - 1.4, 1)
	xadrez(em(g, X1, 0, 0, -90), Z0, Z1, TETO - 1.4, 1)
	xadrez(em(g, X0, 0, 0, 90), -Z1, -Z0, TETO - 1.4, 1)
	g:caixa("Marquise", X0 + 1, -17, 10.4, 11, Z0 - 6, Z0 - 0.5, ESCURO)
	for _, x in { X0 + 2, -18 } do
		g:coluna("Pilar", x, Z0 - 5.2, 0, 10.4, 0.6, ESCURO)
	end
	g:caixa("Suporte", cx - 13, cx + 13, TETO + 1, TETO + 7, 20.6, 21.4, ESCURO)
	for _, s in { 0, 180 } do
		em(g, cx, 0, if s == 0 then 20.6 else 21.4, s):letreiroGrande(
			"CENTRAL DE TÁXI",
			0,
			TETO + 4.4,
			0,
			25,
			4.6,
			ESCURO,
			AMARELO
		)
	end

	-- saguão (oeste) | despacho e motoristas (leste)
	local porta = vao(20, 24, PISO)
	g:parede("z", -16, Z0 + 0.5, Z1 - 0.5, PISO, TETO, 0.6, PAREDE, { porta })
	M.porta(g, "z", -16, porta)
	-- da porta dos fundos do saguão até as vagas
	g:caixa("Calcada", -27, -20, -1, 0.02, 36.2, 54, World.cinzaClaro, Mat.sidewalk)
	local q = em(g, 0, PISO, 0)
	P.piso(q, X0 + 1, -16.3, Z0 + 0.5, Z1 - 0.5, 0, World.quartzo, Enum.Material.Marble)
	q:enfeite("Tapete", -34, -21, 0.07, 0.12, 18, 24, ESCURO, Enum.Material.Fabric)
	-- parede dos guichês, amarela com a faixa quadriculada
	q:enfeite("Painel", X0 + 1, X0 + 1.1, 0, TETO - PISO, Z0 + 0.5, Z1 - 0.5, AMARELO)
	xadrez(em(q, X0 + 1.1, 0, 0, -90), Z0 + 0.5, Z1 - 0.5, 5.4, 0.8)
	Galeria.balcao(em(q, -40, 0, 26, -90), 9, AMARELO, "central_de_taxi")
	M.placa(q, "Seja taxista", X0 + 1.15, 9, 26, -90, 9)
	Galeria.balcao(em(q, -40, 0, 15.6, -90), 6, World.quartzo, "chamar_taxi")
	M.placa(q, "Chame um táxi", X0 + 1.15, 9, 15.6, -90, 9)
	for _, z in { 13.6, 28.4 } do
		Moveis.sofa(em(q, -18.2, 0, z, 90), 5.6, ESCURO)
	end
	Moveis.planta(em(q, -18, 0, 17.8), 5)
	Moveis.tv(em(q, -16.4, 0, 13.6, 90), 8, 6)
	for _, z in { 15, 27 } do
		q:luminaria(-31, TETO - PISO, z, 8, 1.4, 26, 0.3, true)
	end
	-- despacho: rádio e mapa das corridas
	D.console(em(q, -9.4, 0, 14))
	local t = em(q, -15.6, 0, 14.4, -90)
	t:enfeite("Mapa", -3.6, 3.6, 4, 9.6, -0.2, 0, World.azulClaro)
	t:enfeite("Mapa", -2.6, 2.4, 4.8, 8.8, -0.26, -0.2, World.lima)
	t:enfeite("Mapa", -2.2, 2, 6.6, 6.8, -0.3, -0.26, World.cinza)
	t:enfeite("Mapa", -0.4, -0.2, 5, 8.6, -0.3, -0.26, World.cinza)
	for i = 0, 3 do
		t:enfeite(
			"Taxi",
			-1.9 + i * 1.1,
			-1.5 + i * 1.1,
			5.6 + i * 7 % 4 * 0.6,
			6 + i * 7 % 4 * 0.6,
			-0.34,
			-0.3,
			AMARELO,
			Mat.light
		)
	end
	q:ponto("despacho", -9.4, 3, 18.4, 180)
	Moveis.sofa(em(q, -4.4, 0, 25, 90), 6, World.azul)
	M.garrafas(em(q, -13.4, 0, 31.4), 3.4, 6)
	q:luminaria(-9, TETO - PISO, 20, 6, 1.4, 26, 0.32, true)
end

local function passageiros(o: Kit.Obra)
	-- ponto coberto, entre o prédio e a entrada de carros
	local g = o:grupo("Ponto")
	g:caixa("Cobertura", 6, 34, 11, 11.8, 12, 26, ESCURO)
	xadrez(em(g, 0, 0, 12), 6, 34, 10.2, 0.8)
	xadrez(em(g, 0, 0, 26, 180), -34, -6, 10.2, 0.8)
	for _, x in { 8, 20, 32 } do
		g:coluna("Pilar", x, 24.4, 0, 11, 0.7, ESCURO)
	end
	for _, x in { 13.4, 26.6 } do
		Moveis.bancoDePraca(em(g, x, 0.02, 22.6))
	end
	local t = em(g, 20, 0, 15)
	t:caixa("Totem", -1.4, 1.4, 0, 7.4, -0.4, 0.4, AMARELO)
	t:letreiro("TÁXI", 0, 6.2, -0.4, 2.6, 1.4, World.preto, AMARELO)
	t:enfeite("Tela", -1, 1, 3, 5.2, -0.5, -0.4, World.azulClaro, Mat.light)
	t:ponto("ponto_de_taxi", 0, 3, -3.4, 180)
	local n = o:grupo("LuzesDoPonto")
	for _, x in { 13, 27 } do
		PatioPecas.luz(n:enfeite("Lampada", x - 2, x + 2, 10.8, 11, 18, 19, World.quartzo), 20, 0.3)
	end
	for _, x in { -40, -24 } do
		PatioPecas.luz(n:enfeite("Lampada", x - 2, x + 2, 10.2, 10.4, 5, 6, World.quartzo), 18, 0.25)
	end
	PatioPecas.noite(n)
	for _, x in { -40, -14, 8, 22, 34 } do
		M.jardineira(em(o, x, 0.02, if x < 0 then 1.4 else 4), 3.4, 10, 5)
	end
	Moveis.poste(em(o, -2, 0.02, 4), 11)
end

local function patio(o: Kit.Obra)
	asfalto(o, -20, 42, 36, 72)
	for i = 0, Central.VAGAS do
		local x = -18 + i * 10
		linha(o, x - 0.2, x + 0.2, 54, 72, AMARELO)
		if i < Central.VAGAS then
			local v = em(o, x + 5, 0, 63)
			v:caixa("Batente", -3, 3, 0, 0.5, 7, 7.7, AMARELO)
			v:ponto("vaga_de_taxi", 0, 1, 0, 0)
			M.pintar(v, "TÁXI", 0, 0.05, -4, 5, 2.4, 180, World.cinza, AMARELO)
		end
	end
	-- um táxi da frota parado na ponta do pátio, fora das vagas
	Central.taxi(em(o, 36.4, 0.03, 62))
	-- faixa de pedestres da porta dos fundos às vagas
	for i = 0, 6 do
		linha(o, -13.6, -7.4, 37 + i * 2.4, 38.2 + i * 2.4)
	end
end

function Central.construir(o: Kit.Obra)
	predio(o)
	passageiros(o)
	patio(o)
end

return Central
