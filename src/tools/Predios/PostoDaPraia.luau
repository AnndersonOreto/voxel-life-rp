--!strict
-- Posto 3 (VOX-34), na Avenida da Praia: pequeno, com uma ilha de 2 bombas (4 lados), a loja
-- de conveniência e um deque com mesas. As cores são as da marca, iguais às dos outros postos
-- (pedido do dono em 25/12: nada colorido); da praia vêm só os coqueiros e o deque de madeira.
--
-- Coordenadas: o meio do lote (66 x 56) em (0, 0); z negativo = a avenida; x positivo = norte
-- (o viaduto); x negativo = a rua da ponte levadiça.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.MercadoMoveis)
local Estacionamento = require(script.Parent.Estacionamento)
local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local Loja = require(script.Parent.PostoLoja)
local M = require(script.Parent.HotelMoveis)
local MataPecas = require(script.Parent.MataPecas)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local PostoPecas = require(script.Parent.PostoPecas)
local PraiaPecas = require(script.Parent.PraiaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local U = require(script.Parent.UrbanoPecas)

local World = Style.World
local Mat = Style.Material

local Posto = {}

Posto.LARGURA = 66
Posto.FUNDO = 56
Posto.CALCADA = 14
Posto.VAGAS = 2
Posto.ENTRADAS = { -16, 22 } -- x; 7 studs para cada lado
Posto.ALEM = { { -33, 33, -32, -28 } }

local COBERTURA = { -18, 22, -20, 1 }
local X, Z = 13.5, 9.5 -- meio das paredes da loja
local PISO, TETO = 0.06, 11.4
local ZD = 3.6 -- parede dos fundos da loja

local em = P.em
local asfalto, gramado = PatioPecas.asfalto, PatioPecas.gramado
local vao, porta, vidraca = M.vao, M.porta, M.vidraca
local VERMELHO, ESCURO = PostoPecas.VERMELHO, PostoPecas.ESCURO

local function patio(o: Kit.Obra)
	local g = o:grupo("Patio")
	g:caixa("Chao", -33, 33, -1.2, -0.05, -32, 28, World.cinzaClaro, Mat.sidewalk)
	asfalto(g, -27, 29.4, -21, 3)
	asfalto(g, -27, -7.6, 3, 28)
	for _, x in Posto.ENTRADAS do
		asfalto(g, x - 7, x + 7, -28, -21)
		PatioPecas.entrada(em(g, x, 0, -28), 7, Posto.CALCADA)
	end
	for _, q in { { -16, -24, 180 }, { -22.4, -5, 180 }, { 22, -24, 0 } } do
		PostoPecas.seta(em(g, q[1], 0, q[2], q[3]))
	end
	for i = 0, Posto.VAGAS do
		PatioPecas.linha(g, -27 + i * 9.6 - 0.2, -27 + i * 9.6 + 0.2, 8, 26)
		if i < Posto.VAGAS then
			Estacionamento.vaga(g, -22.2 + i * 9.6, 17, 1)
		end
	end
	g:caixa("Calcada", -7.4, 29.4, -0.6, 0.06, 3, 7, World.cinzaClaro, Mat.plaza)
	for i, q in { { -6, -5, 3 }, { 9, -14, 4 }, { -17, 14, 3 } } do
		g:coluna("Oleo", q[1], q[2], 0.03, 0.05 + i * 0.002, q[3], ESCURO, false)
	end
end

local function beiras(o: Kit.Obra)
	local g = o:grupo("Beiras")
	local s = Random.new(3403)
	gramado(g, -8.6, 14.6, -27.6, -21.4)
	PostoPecas.totem(em(g, 2.6, 0.3, -24.6, 90))
	gramado(g, -33, -27.4, -21, 28)
	gramado(g, -33, -23.4, -27.6, -21)
	gramado(g, 29.8, 33, -27.6, 28)
	for i, q in { { -28.6, -24.6, 17 }, { 12, -24.8, 14 }, { -30.4, -16, 18 }, { -30, 6, 15 }, { -30.4, 23, 19 } } do
		PraiaPecas.coqueiro(em(g, q[1], 0.3, q[2], i * 73), q[3], 2.4)
	end
	for i, q in { { -4.6, -25 }, { 7.6, -24 }, { -30.4, -4 }, { -30, 15 }, { 31.4, -10 }, { 31.4, 8 } } do
		MataPecas.arbusto(em(g, q[1], 0.4, q[2], i * 50), 1.4, s)
	end
	PostoPecas.calibrador(em(g, -4.6, 0.06, 4.6))
	U.bicicletario(em(g, 24.6, 0.06, 4.9), 3, { World.vermelho, World.branco })
end

local function casca(o: Kit.Obra)
	o:caixa("Base", -X - 0.5, X + 0.5, -1, PISO, -Z - 0.5, Z + 0.5, World.cinzaClaro)
	o:caixa("Telhado", -X - 0.5, X + 0.5, TETO, TETO + 1, -Z - 0.5, Z + 0.5, World.quartzo)
	local a, entrada, b = vao(-12.4, -2.2, PISO + 0.8, 8.4), vao(-1, 5.2, PISO, 8.6), vao(6.6, 12.4, PISO + 0.8, 8.4)
	o:parede("x", -Z, -X - 0.5, X + 0.5, PISO, TETO, 1, World.branco, { a, entrada, b }, World.quartzo)
	vidraca(o, "x", -Z, a, 5)
	vidraca(o, "x", -Z, b, 3)
	M.portaDeVidro(o, "x", -Z, entrada)
	local tras = { vao(-9, -5, PISO + 6.4, 2.4), vao(7, 9, PISO + 6.4, 2.4) }
	o:parede("x", Z, -X - 0.5, X + 0.5, PISO, TETO, 1, World.quartzo, tras, World.branco)
	for _, v in tras do
		vidraca(o, "x", Z, v, 3)
	end
	local lado = vao(-8, 2.4, PISO + 3.8, 5.4)
	o:parede("z", -X, -Z + 0.5, Z - 0.5, PISO, TETO, 1, World.branco, { lado }, World.quartzo)
	vidraca(o, "z", -X, lado, 3.4)
	o:parede("z", X, -Z + 0.5, Z - 0.5, PISO, TETO, 1, World.quartzo, { lado }, World.branco)
	vidraca(o, "z", X, lado, 3.4)
	-- faixa da marca, na volta toda, e a marquise da porta
	for _, r in
		{
			{ -X - 1, X + 1, -Z - 1, -Z - 0.5 },
			{ -X - 1, X + 1, Z + 0.5, Z + 1 },
			{ -X - 1, -X - 0.5, -Z - 0.5, Z + 0.5 },
			{ X + 0.5, X + 1, -Z - 0.5, Z + 0.5 },
		}
	do
		o:caixa("Faixa", r[1], r[2], TETO - 0.8, TETO + 2.6, r[3], r[4], VERMELHO)
		o:enfeite("Filete", r[1] - 0.06, r[2] + 0.06, TETO - 1.2, TETO - 0.8, r[3] - 0.06, r[4] + 0.06, World.amarelo)
	end
	o:letreiro("CONVENIÊNCIA", 0, TETO + 1, -Z - 1, 20, 2, VERMELHO, World.branco)
	o:caixa("Marquise", -X - 0.5, X + 0.5, 9.7, 10.1, -Z - 4.2, -Z - 0.5, World.branco)
	o:caixa("Ar", 3, 8, TETO + 1, TETO + 3.6, 2, 6.6, World.pedra)
	o:coluna("Helice", 5.5, 4.3, TETO + 3.6, TETO + 3.8, 3.2, World.preto, false)
	local g = o:grupo("LuzDaFrente")
	for _, x in { -9, 2, 11 } do
		PatioPecas.luz(g:enfeite("Lampada", x - 1.4, x + 1.4, 9.55, 9.7, -Z - 3, -Z - 2, World.betula), 16, 0.36)
	end
	PatioPecas.noite(g)
end

local function interior(o: Kit.Obra)
	local claro = World.quartzo:Lerp(World.cinzaClaro, 0.35)
	o:enfeite("Piso", -X + 0.5, X - 0.5, PISO, PISO + 0.05, -Z + 0.5, ZD - 0.4, claro)
	C.gondola(em(o, -5.5, PISO, -3.4), 5, "doces", "mercearia", 3)
	C.freezer(em(o, 2.4, PISO, -1.4), 3)
	Loja.cafe(em(o, -X + 1.4, PISO, -4.2, -90))
	-- caixa no canto, com a passagem pelo fundo
	o:caixa("Balcao", 8.6, 10, PISO, 3.4, -Z + 0.5, -0.2, VERMELHO)
	o:caixa("Tampo", 8.2, 10.3, 3.4, 3.7, -Z + 0.5, 0, World.quartzo)
	local k = em(o, 9.4, 3.7, -4, 90)
	k:enfeite("Registradora", -0.9, 0.9, 0, 0.5, -0.5, 0.8, ESCURO)
	k:enfeite("Tela", -0.8, 0.8, 0.7, 1.9, 0.2, 0.4, World.ciano, Mat.light)
	-- fundos: geladeira, estoque e banheiro
	local estoque, wc = vao(-0.6, 2.6, PISO), vao(7.6, 10.8, PISO)
	o:parede("x", ZD, -X + 0.5, X - 0.5, PISO, TETO, 0.8, World.quartzo, { estoque, wc })
	porta(o, "x", ZD, estoque)
	porta(o, "x", ZD, wc)
	C.geladeira(em(o, -5.8, PISO, ZD - 0.4), 8, "bebidas", 4)
	em(o, 9.2, 9.8, ZD - 0.4, 0):letreiro("BANHEIRO", 0, 0, 0, 5, 1.1, VERMELHO, World.branco)
	o:caixa("Parede", 4.6, 5.2, PISO, TETO, ZD + 0.4, Z - 0.5, World.quartzo)
	local azulejo = World.azulClaro:Lerp(World.quartzo, 0.55)
	o:enfeite("Piso", 5.2, X - 0.5, PISO, PISO + 0.05, ZD + 0.4, Z - 0.5, azulejo)
	M.vaso(em(o, X - 2.2, PISO, Z - 2))
	H.pia(em(o, 7.4, PISO, Z - 1.6))
	o:enfeite("Piso", -X + 0.5, 4.6, PISO, PISO + 0.05, ZD + 0.4, Z - 0.5, World.cinza, Mat.sidewalk)
	C.palete(em(o, -10.4, PISO, 6.6), 2, 2)
	C.prateleira(em(o, -4.6, PISO, Z - 0.5), 5, 4, "limpeza", 6)
	o:luminaria(-4, TETO, 6.4, 4, 1, 16, 0.32, true)
	o:luminaria(9, TETO, 6.4, 3, 1, 12, 0.3, true)
	for _, x in { -9, 0, 9 } do
		o:luminaria(x, TETO, -3.4, 5, 1.2, 20, 0.28, true)
	end
	o:ponto("conveniencia", 6.4, PISO + 3, -3.6, -90)
	o:ponto("cafe", -8.8, PISO + 3, -4.2, 90)
	o:ponto("estoque", 0.6, PISO + 3, 6.6, 0)
end

-- Deque ao lado da loja, com duas mesas à sombra.
local function deque(o: Kit.Obra)
	local g = o:grupo("Deque")
	g:caixa("Deque", -7.4, 0.6, -1, 0.1, 7, 27.4, PraiaPecas.DEQUE, Mat.boardwalk)
	for i, z in { 12, 21.4 } do
		local m = em(g, -3.4, 0.1, z, i * 40)
		m:coluna("Pe", 0, 0, 0, 2.7, 0.6, ESCURO)
		m:coluna("Mesa", 0, 0, 2.7, 3, 3.6, World.branco)
		M.guardaSol(m, VERMELHO, World.branco)
		for k = 0, 1 do
			local c = em(em(m, 0, 0, 0, k * 180), 0, 0, 2.8)
			local assento = c:caixa("Cadeira", -0.9, 0.9, 1.5, 1.8, -0.8, 0.8, World.branco)
			CollectionService:AddTag(assento, "Assento")
			c:caixa("Cadeira", -0.9, 0.9, 1.8, 4, 0.6, 0.8, World.branco)
			for _, x in { -0.75, 0.75 } do
				c:enfeite("Pe", x - 0.1, x + 0.1, 0, 1.5, -0.7, -0.5, ESCURO)
				c:enfeite("Pe", x - 0.1, x + 0.1, 0, 1.5, 0.5, 0.7, ESCURO)
			end
		end
	end
	for _, x in { -7.2, 0.4 } do
		g:caixa("Coluna", x - 0.25, x + 0.25, 0.1, 3.6, 27, 27.4, PraiaPecas.VIGA)
	end
	g:caixa("Corrimao", -7.4, 0.6, 3.4, 3.8, 26.9, 27.4, PraiaPecas.VIGA)
end

function Posto.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	patio(o)
	beiras(o)
	local c = COBERTURA
	PostoPecas.cobertura(o, c, PostoPecas.ALTO)
	PostoPecas.luzDasBombas(o, { -10, 2, 14 }, { -15, -4 }, PostoPecas.ALTO)
	PostoPecas.ilha(em(o, 2, 0.03, -9), 1)
	local loja = em(o:grupo("Conveniencia"), 15, 0, 17)
	casca(loja)
	interior(loja)
	deque(o)
end

function Posto.planta(): any
	return {
		construir = Posto.construir,
		semChao = true,
		altura = 13.2,
		chao = Enum.Material.Ground,
		alem = Posto.ALEM,
	}
end

return Posto
