--!strict
-- Loja de conveniência do posto (VOX-29): salão com gôndolas, geladeiras, café e caixa;
-- atrás, dois banheiros e o estoque com porta para a rua de serviço.
-- Coordenadas: o meio da loja em (0, 0), 44 x 30; z negativo = as bombas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.MercadoMoveis)
local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LENHO = Enum.Material.Wood

local Loja = {}

local X, Z = 21.5, 14.5 -- meio das paredes
local PISO, TETO, COB = 0.06, 11.4, 12.4
local ZD = 6.5 -- parede entre o salão e os fundos

Loja.VERMELHO = World.vermelho:Lerp(World.preto, 0.08)
local VERMELHO = Loja.VERMELHO
local ESCURO = World.preto:Lerp(World.cinza, 0.45)

local em = P.em
local vao, porta, vidraca = M.vao, M.porta, M.vidraca

local function placa(o: Kit.Obra, texto: string, x: number, y: number, z: number, graus: number, largura: number)
	em(o, x, y, z, graus):letreiro(texto, 0, 0, 0, largura, 1.3, VERMELHO, World.quartzo)
end

local function casca(o: Kit.Obra)
	o:caixa("Base", -X - 0.5, X + 0.5, -1, PISO, -Z - 0.5, Z + 0.5, World.cinzaClaro)
	o:caixa("Telhado", -X - 0.5, X + 0.5, TETO, COB, -Z - 0.5, Z + 0.5, World.quartzo)
	local a, b, meio = vao(-20, -5, PISO + 0.8, 8.4), vao(5, 20, PISO + 0.8, 8.4), vao(-3.6, 3.6, PISO, 8.6)
	o:parede("x", -Z, -X - 0.5, X + 0.5, PISO, TETO, 1, World.branco, { a, b, meio }, World.quartzo)
	vidraca(o, "x", -Z, a, 5)
	vidraca(o, "x", -Z, b, 5)
	M.portaDeVidro(o, "x", -Z, meio)
	for _, s in { -1, 1 } do
		local v = vao(-11, -1, PISO + 0.8, 8.4)
		local fora, dentro = World.branco, World.quartzo
		if s > 0 then
			fora, dentro = dentro, fora
		end
		o:parede("z", s * X, -Z + 0.5, Z - 0.5, PISO, TETO, 1, fora, { v }, dentro)
		vidraca(o, "z", s * X, v, 5)
	end
	-- fundos, virados para a Rua Norte: janelas altas e a porta do estoque
	local tras =
		{ vao(-13, -9.6, PISO), vao(-6, 0, PISO + 6, 2.6), vao(6, 9, PISO + 6, 2.6), vao(15, 18, PISO + 6, 2.6) }
	o:parede("x", Z, -X - 0.5, X + 0.5, PISO, TETO, 1, World.quartzo, tras, World.branco)
	porta(o, "x", Z, tras[1], true)
	for i = 2, 4 do
		vidraca(o, "x", Z, tras[i], 3)
	end
	-- rodapé de pedra e a faixa vermelha que dá a volta
	for _, r in
		{
			{ -X - 1, X + 1, -Z - 1, -Z - 0.5 },
			{ -X - 1, X + 1, Z + 0.5, Z + 1 },
			{ -X - 1, -X - 0.5, -Z - 0.5, Z + 0.5 },
			{ X + 0.5, X + 1, -Z - 0.5, Z + 0.5 },
		}
	do
		o:caixa("Faixa", r[1], r[2], TETO - 0.8, COB + 1.6, r[3], r[4], VERMELHO)
		o:enfeite("Filete", r[1] - 0.06, r[2] + 0.06, TETO - 1.2, TETO - 0.8, r[3] - 0.06, r[4] + 0.06, World.amarelo)
	end
	o:letreiro("CONVENIÊNCIA", 0, COB + 0.2, -Z - 1, 24, 2, VERMELHO, World.branco)
	em(o, 0, COB + 0.2, Z + 1, 180):letreiro("CONVENIÊNCIA", 0, 0, 0, 20, 1.8, VERMELHO, World.branco)
	for i = 0, 1 do
		o:caixa("Ar", -14 + i * 7, -9 + i * 7, COB, COB + 3, 5, 10, World.pedra)
		o:coluna("Helice", -11.5 + i * 7, 7.5, COB + 3, COB + 3.2, 3.4, World.preto, false)
	end
	local g = o:grupo("LuzDaFrente")
	for _, x in { -14, 0, 14 } do
		PatioPecas.luz(
			g:enfeite("Lampada", x - 1.4, x + 1.4, TETO - 1.5, TETO - 1.2, -Z - 1, -Z - 0.5, World.betula),
			16,
			0.4
		)
	end
	PatioPecas.noite(g)
end

-- Balcão do café: máquina, copos e estufa de salgados; costas em +Z.
local function cafe(o: Kit.Obra)
	o:caixa("Balcao", -4.5, 4.5, 0, 3.3, -1, 0.9, World.carvalho, LENHO)
	o:caixa("Tampo", -4.7, 4.7, 3.3, 3.6, -1.2, 0.9, ESCURO)
	o:enfeite("Cafeteira", -4, -1.8, 3.6, 5.8, -0.4, 0.7, World.cinza)
	o:enfeite("Cafeteira", -3.8, -2, 5, 5.5, -0.5, -0.4, VERMELHO)
	o:enfeite("Xicara", -3.2, -2.6, 3.6, 4.2, -0.9, -0.4, World.branco)
	for i = 0, 2 do
		o:enfeite("Copos", -1.3 + i * 0.6, -0.9 + i * 0.6, 3.6, 4.6 + i * 0.3, 0, 0.4, World.quartzo)
	end
	o:enfeite("Estufa", 1, 4.2, 3.6, 4, -0.7, 0.7, ESCURO)
	for i = 0, 3 do
		o:enfeite(
			"Salgado",
			1.3 + i * 0.7,
			1.75 + i * 0.7,
			4,
			4.4,
			-0.3,
			0.2,
			if i % 2 == 0 then World.laranja else World.carvalho
		)
	end
	o:enfeite("Estufa", 1, 4.2, 5.6, 5.9, -0.7, 0.7, ESCURO)
	o:vidro(1, 4.2, 4, 5.6, -0.7, -0.6)
end

Loja.cafe = cafe

local function salao(o: Kit.Obra)
	o:enfeite(
		"Piso",
		-X + 0.5,
		X - 0.5,
		PISO,
		PISO + 0.05,
		-Z + 0.5,
		ZD - 0.4,
		World.quartzo:Lerp(World.cinzaClaro, 0.35)
	)
	for i, x in { -14.5, -7 } do
		C.gondola(
			em(o, x, PISO, -2.6),
			10,
			if i == 1 then "doces" else "bebidas",
			if i == 1 then "mercearia" else "doces",
			i
		)
	end
	-- os fundos: geladeiras, estoque e banheiros
	local estoque, b1, b2 = vao(-1.8, 1.6, PISO), vao(4.6, 7.8, PISO), vao(13.4, 16.6, PISO)
	o:parede("x", ZD, -X + 0.5, X - 0.5, PISO, TETO, 0.8, World.quartzo, { estoque, b1, b2 })
	porta(o, "x", ZD, estoque)
	porta(o, "x", ZD, b1)
	porta(o, "x", ZD, b2)
	C.geladeira(em(o, -15.6, PISO, ZD - 0.4), 10, "bebidas", 1)
	C.geladeira(em(o, -6.4, PISO, ZD - 0.4), 8, "frios", 2)
	placa(o, "BANHEIROS", 10.6, 9.8, ZD - 0.4, 0, 8)
	-- caixa: balcão em L no canto direito, com a entrada pelo fundo
	o:caixa("Balcao", 11.4, 13, 0, 3.4, -12.4, -2.6, VERMELHO)
	o:caixa("Tampo", 11, 13.3, 3.4, 3.7, -12.6, -2.4, World.quartzo)
	for i, z in { -9.6, -5 } do
		local k = em(o, 12.2, 3.7, z, 90)
		k:enfeite("Registradora", -0.9, 0.9, 0, 0.5, -0.5, 0.8, ESCURO)
		k:enfeite("Tela", -0.8, 0.8, 0.7, 1.9, 0.2, 0.4, if i == 1 then World.ciano else World.azulClaro, Mat.light)
	end
	for i = 0, 4 do
		o:enfeite(
			"Doces",
			11.2,
			11.9,
			3.7,
			4.3,
			-8.2 + i * 0.42,
			-7.9 + i * 0.42,
			({ World.rosa, World.amarelo, World.lima, World.vermelho, World.azul })[i + 1]
		)
	end
	C.prateleira(em(o, X - 0.5, PISO, 1.8, 90), 5, 4, "mercearia", 3)
	Moveis.caixaEletronico(em(o, 9.4, PISO, -Z + 2, 180))
	cafe(em(o, -12.5, PISO, -Z + 1.6, 180))
	for _, x in { -14, 0, 14 } do
		for _, z in { -8.6, 0.6 } do
			o:luminaria(x, TETO, z, 6, 1.2, 22, 0.3, true)
		end
	end
	o:ponto("conveniencia", 7.6, PISO + 3, -5, -90)
	o:ponto("cafe", -12.5, PISO + 3, -Z + 5.4, 0)
end

local function fundos(o: Kit.Obra)
	o:caixa("Parede", 3, 3.6, PISO, TETO, ZD + 0.4, Z - 0.5, World.quartzo)
	o:caixa("Parede", 11.9, 12.5, PISO, TETO, ZD + 0.4, Z - 0.5, World.quartzo)
	for i, x0 in { 3.6, 12.5 } do
		local x1 = if i == 1 then 11.9 else X - 0.5
		o:enfeite("Piso", x0, x1, PISO, PISO + 0.05, ZD + 0.4, Z - 0.5, World.azulClaro:Lerp(World.quartzo, 0.55))
		M.vaso(em(o, x1 - 1.8, PISO, Z - 2))
		H.pia(em(o, x0 + 2.6, PISO, Z - 1.6))
		o:luminaria((x0 + x1) / 2, TETO, 10.4, 3, 1, 12, 0.3, true)
	end
	o:enfeite("Piso", -X + 0.5, 3, PISO, PISO + 0.05, ZD + 0.4, Z - 0.5, World.cinza, Mat.sidewalk)
	C.palete(em(o, -17.6, PISO, 11.6), 2, 1)
	for i = 0, 1 do
		C.prateleira(em(o, -4.4 + i * 4.6, PISO, Z - 0.6), 4.2, 4, if i == 0 then "limpeza" else "mercearia", 5 + i)
	end
	o:luminaria(-8, TETO, 10.4, 4, 1, 20, 0.34, true)
	o:ponto("estoque", -7, PISO + 3, 10, 0)
end

function Loja.construir(o: Kit.Obra)
	local g = o:grupo("Conveniencia")
	casca(g)
	salao(g)
	fundos(g)
end

return Loja
