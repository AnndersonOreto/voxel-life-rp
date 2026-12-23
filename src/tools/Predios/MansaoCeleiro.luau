--!strict
-- Mansão "Celeiro" (VOX-30): moderna de telha cinza-escura em duas águas, como um celeiro de
-- luxo. A sala tem pé-direito duplo e um oitão inteiro de vidro para a rua; a suíte fica no
-- mezanino. Garagem com telhado próprio do lado de -x, ligada por uma entrada de teto reto.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local P = require(script.Parent.PrefeituraPecas)
local Q = require(script.Parent.MansaoPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local TABUA = Enum.Material.WoodPlanks
local MARMORE = Enum.Material.Marble
local em, V = P.em, Q.vao

local Celeiro = {}
local F = 12
local INCLINA = 0.75
local BEIRAL = 19.6 -- altura do telhado na beira (1,6 stud para fora da parede)
local T = BEIRAL + 1.6 * INCLINA - 0.4 -- alto das paredes compridas
local CUME = BEIRAL + 13.6 * INCLINA - 0.4

Celeiro.PLANTA = {
	porta = { -1, -12 },
	portao = -1,
	carros = -22,
	patioDeCarros = { -38, -6, -32, -16 },
	duros = {
		{ -38, 28, -12, 18 },
		{ 4, 28, -20, 18 },
		{ -31, -13, -40, -32 },
		{ -38, -6, -32, -12 },
		{ -4, 2, -40, -12 },
		{ -14, 38, 18, 37 },
	},
	caminhos = { { -4, 2, -36, -12.5 } },
	deck = { -14, 38, 18.5, 38.5 },
	piscina = { -6, 23, 23, 31.2 },
	arvores = { { 34, -30, 16, 10 }, { -33, 31, 16, 11 }, { 35, 6, 13, 8 }, { 12, -34, 12, 7 } },
	moitas = {
		{ 7, -24 },
		{ 12, -24.5 },
		{ 18, -24 },
		{ 24, -24.5 },
		{ 31.5, -16 },
		{ 32, -5 },
		{ 5, -34 },
		{ 22, -35 },
		{ -36, 22 },
		{ -26, 22 },
		{ -19, 27 },
		{ 33, 14 },
	},
	luzes = { { -5.4, -30 }, { 3.4, -24 }, { 30, -26 }, { -20, 33 } },
	arandelas = { { -4.9, 6.8, -12.5 }, { 2.9, 6.8, -12.5 }, { -27, 7, -16.5 }, { -16.9, 7, -16.5 } },
}

local PORTOES = { V(-37, -27.6, 0, 9.4), V(-26.4, -17.6, 0, 9.4), V(-16.2, -7, 0, 9.4) }

local function garagem(o: Kit.Obra, c: Q.Cores)
	local g = o:grupo("AlaDaGaragem")
	g:caixa("Piso", -38.5, -6, -1.4, 0, -16.5, 6, World.quartzo)
	Q.fora(g, "x", -16, -1, -38.5, -5.5, 0, 11.4, c.madeira, PORTOES)
	local alta = { V(-9, 2, 6.6, 9.4) }
	Q.fora(g, "z", -38, -1, -15.5, 5.5, 0, 11.4, c.madeira, alta)
	Q.vidracas(g, "z", -38, alta)
	Q.fora(g, "x", 6, 1, -38.5, -5.5, 0, 11.4, c.parede)
	Q.fora(g, "z", -6, 1, -15.5, -12, 0, 11.4, c.madeira)
	local servico = V(-6, -2, 0, 8.4)
	Q.fora(g, "z", -6, 1, -12, 5.5, 0, 11.4, Q.INTERNA, { servico })
	Q.portas(g, "z", -6, { servico }, true)
	Q.garagem(o, -37.5, -6.5, -16.5, 5.5, PORTOES)
	g:caixa("Teto", -37.5, -6.5, 11, 11.4, -15.5, 5.5, World.quartzo)
	-- telhado de duas águas com oitão nas duas pontas
	local y0, y1 = 11.4, 10.6 + 12.6 * INCLINA - 0.4
	for _, x in { { -38.5, -37.5 }, { -6.5, -5.5 } } do
		local f = em(g, 0, 0, 0, -90)
		-- visto da ponta: o x novo é o z do lote e o z novo é -x
		Q.oitao(f, -16.5, 6.5, y0, y1, -x[2], -x[1], c.madeira)
	end
	Q.telhado(o:grupo("TelhadoDaGaragem"), -39.6, -4.6, -17.6, 7.6, 10.6, INCLINA, false, false)
end

local function ligacao(o: Kit.Obra, c: Q.Cores)
	local g = o:grupo("Entrada")
	g:caixa("Piso", -6, 4, -1.4, 0, -12.5, 6, World.quartzo)
	g:caixa("Piso", -34.5, 4, -1.4, 0, 6, 18.5, World.quartzo)
	P.piso(g, -5.5, 4, -11.5, 6, 0, World.branco, MARMORE)
	P.piso(g, -13.7, 4, 6.5, 17.5, 0, World.branco, MARMORE)
	Q.tabua(g, -33.5, -14.3, 6.5, 17.5, 0, c.madeira)
	-- porta da frente
	local porta = V(-4, 2, 0, 8.8)
	Q.fora(g, "x", -12, -1, -5.5, 3.5, 0, 11, c.base, { porta })
	g:portaNoVao("x", -12, porta, c.madeira, M.METAL)
	-- fundos: cozinha e quarto de baixo
	local fundos = { V(-12, -1, 4.1, 8.8), V(-31, -19, 2.6, 9) }
	Q.fora(g, "x", 18, 1, -34.5, 3.5, 0, 11, c.parede, fundos)
	Q.vidracas(g, "x", 18, fundos)
	local oeste = { V(9, 15, 2.6, 9) }
	Q.fora(g, "z", -34, -1, 6.5, 17.5, 0, 11, c.parede, oeste)
	Q.vidracas(g, "z", -34, oeste)
	local quarto = V(7.4, 11.4, 0, 8.4)
	Q.dentro(g, "z", -14, 6.5, 17.5, 0, 11, { quarto })
	Q.portas(g, "z", -14, { quarto }, true)
	Q.cozinha(em(o, -5.4, 0, 16.5), 16.4, c.madeira, true)
	Q.ilha(em(o, -4, 0, 10.4), 8, c.madeira)
	Q.pendentes(em(o, -4, 0, 10.4), 7, 11, 3)
	o:ponto("cozinha", -7, 3, 13.4, 180)
	-- teto reto, com beiral por cima da porta
	g:caixa("Teto", -5.4, 3.4, 11, F, -12.5, 6, c.parede)
	g:caixa("Teto", -34.6, 3.4, 11, F, 7.4, 18.6, c.parede)
	g:caixa("Teto", -34.6, 3.4, 11, 11.6, 6, 7.4, c.parede)
	g:enfeite("Rufo", -34.8, 3.4, F, F + 0.25, 7.8, 18.8, M.METAL)
	g:caixa("Marquise", -5.4, 3.4, 9.7, 10.5, -17.5, -12.5, c.base)
	g:enfeite("Forro", -5, 3, 9.58, 9.7, -17.1, -12.6, c.madeira, TABUA)
	g:luminaria(-1, 9.58, -15, 1.2, 1.2, 12, 0.2)
	g:luminaria(-1, 11, -4, 1.6, 1.6, 18, 0.35)
	g:luminaria(-24, 11, 12, 4, 0.6, 20, 0.35)
	g:luminaria(-6, 11, 14.6, 6, 0.6, 16, 0.3)
	o:ponto("casa", -1, 3, -15.5, 180)
end

local function celeiro(o: Kit.Obra, c: Q.Cores)
	local g = o:grupo("Sala")
	g:caixa("Piso", 4, 28.5, -1.4, 0, -20.5, 18.5, World.quartzo)
	Q.tabua(g, 4, 27.5, -19.5, 17.5, 0, c.madeira)
	-- oitão de vidro para a rua
	local grande = V(5.4, 26.6, 0.4, T - 0.4)
	Q.fora(g, "x", -20, -1, 3.5, 28.5, 0, T, c.parede, { grande })
	Q.vidracas(g, "x", -20, { grande })
	g:enfeite("Montante", 5.4, 26.6, 10.4, 10.9, -20.4, -19.6, M.METAL)
	Q.oitao(g, 3.5, 28.5, T, CUME, -20.3, -19.7, c.parede, true)
	-- parede do lado da entrada: passagens para o hall e para a cozinha
	Q.fora(g, "z", 4, -1, -19.5, -12, 0, T, c.parede)
	Q.fora(g, "z", 4, -1, -12, 17.5, 0, F, Q.INTERNA, { V(-10, 3, 0, 9.4), V(7.4, 16, 0, 9.4) })
	Q.fora(g, "z", 4, -1, -12, 17.5, F, T, c.parede)
	-- lado de fora e fundos
	local leste = { V(-17, -6, 1.6, 10), V(1, 7, 1.6, 9.4), V(6.6, 13, 14.4, T - 0.8) }
	Q.fora(g, "z", 28, 1, -19.5, 17.5, 0, T, c.parede, leste)
	Q.vidracas(g, "z", 28, leste)
	local fundos = { V(5.4, 15.6, 0, 9.8), V(20, 25, 6.5, 9), V(6, 15, F + 0.6, T - 0.4), V(20, 25, 17, T - 0.4) }
	Q.fora(g, "x", 18, 1, 3.5, 28.5, 0, T, c.parede, fundos)
	Q.vidraca(g, "x", 18, fundos[1], V(7.2, 13.8, 0, 8.6), true)
	Q.vidracas(g, "x", 18, { fundos[2], fundos[3], fundos[4] })
	Q.oitao(g, 3.5, 28.5, T, CUME, 17.5, 18.5, c.madeira)
	-- banheiro de baixo
	local banho = V(10.4, 14.4, 0, 8.4)
	Q.dentro(g, "x", 9, 16.7, 27.5, 0, 11)
	Q.dentro(g, "z", 17, 9.3, 17.5, 0, 11, { banho })
	Q.portas(g, "z", 17, { banho })
	Q.banheiro(em(o, 22.4, 0, 17.5), { pia = -3.2, larguraDaPia = 3, vaso = 0, box = 2.8 }, c.madeira)
	P.piso(g, 17.3, 27.5, 9.3, 17.5, 0.02, World.branco, MARMORE)
	-- escada e mezanino
	g:lance(22.3, 27.4, -16, -1.6, 0, F, 0, c.madeira)
	g:barra("Corrimao", Vector3.new(22.2, 3.4, -16), Vector3.new(22.2, F + 3.4, -1.6), 0.25, 0.35, M.METAL)
	g:caixa("Mezanino", 4.5, 27.5, 11, F, -1.6, 17.5, World.quartzo)
	g:enfeite("Faixa", 4.5, 22.2, 10.9, F + 0.05, -1.8, -1.6, c.madeira, TABUA)
	g:guarda("x", -1.3, 4.6, 22.1, F, M.METAL)
	local ps, pb = V(7, 11, F, F + 8), V(18.4, 22.4, F, F + 8)
	Q.dentro(g, "x", 4.3, 4.5, 27.5, F, T, { ps, pb })
	Q.portas(g, "x", 4.3, { ps, pb })
	Q.oitao(g, 4.5, 27.5, T, CUME - 0.8, 4, 4.6, Q.INTERNA)
	Q.dentro(g, "z", 17, 4.6, 17.5, F, T)
	Q.banheiro(
		em(o, 22.4, F, 17.5),
		{ pia = -2.9, larguraDaPia = 3.8, vaso = 0.2, box = 2.9, banheira = { 2.4, -7.4, 5, 3.6 } },
		c.madeira
	)
	Q.tabua(g, 4.5, 27.5, -1.6, 4, F, c.madeira)
	Q.tabua(g, 4.5, 16.7, 4.6, 17.5, F, c.madeira)
	P.piso(g, 17.3, 27.5, 4.6, 17.5, F, World.branco, MARMORE)
	g:caixa("Teto", 4.5, 27.5, T, T + 0.4, 4.6, 17.5, World.quartzo)
	-- vigas de madeira aparentes na sala
	for _, z in { -14, -8, -2 } do
		g:enfeite("Viga", 4.5, 27.5, T - 0.9, T, z - 0.4, z + 0.4, c.madeira, Enum.Material.Wood)
	end
	for _, p in { { 11, -12 }, { 19, -8 } } do
		g:enfeite("Fio", p[1] - 0.05, p[1] + 0.05, 13, T - 0.4, p[2] - 0.05, p[2] + 0.05, M.METAL)
		g:luminaria(p[1], 13, p[2], 2.4, 2.4, 26, 0.45)
	end
	g:luminaria(10, 11, 8, 4, 0.6, 20, 0.35)
	g:luminaria(22.4, 11, 13.4, 1.4, 1.4, 14, 0.35, true)
	g:luminaria(10.5, T, 11, 4, 0.6, 20, 0.35)
	g:luminaria(22.4, T, 11, 1.4, 1.4, 15, 0.35, true)
	-- telhado: a cumeeira aponta para a rua (visto de lado, o x novo é o z do lote)
	Q.telhado(em(o:grupo("TelhadoDaSala"), 0, 0, 0, -90), -21.6, 19.6, -29.6, -2.4, BEIRAL, INCLINA, false, false)
end

function Celeiro.construir(o: Kit.Obra, c: Q.Cores)
	garagem(o, c)
	ligacao(o, c)
	celeiro(o, c)
end

Celeiro.LIVRES = {
	porta = Vector3.new(-1, 3, -12),
	porta_da_garagem = Vector3.new(-6, 3, -4),
	passagem_para_a_sala = Vector3.new(4, 3, -3),
	passagem_para_a_cozinha = Vector3.new(4, 3, 13.4),
	cozinha = Vector3.new(-7, 3, 13.4),
	quarto_de_baixo = Vector3.new(-14, 3, 9.4),
	banheiro = Vector3.new(17, 3, 12.4),
	dentro_do_banheiro = Vector3.new(20, 3, 12),
	quintal = Vector3.new(10.5, 3, 18),
	alto_da_escada = Vector3.new(24.8, F + 3, 1),
	suite = Vector3.new(9, F + 3, 4.3),
	banheiro_de_cima = Vector3.new(20.4, F + 3, 4.3),
	dentro_do_de_cima = Vector3.new(19.5, F + 3, 10),
}

return Celeiro
