--!strict
-- Mansão "Telhado" (VOX-30): moderna com telhado de quatro águas de telha cinza-escura, base
-- e chaminé de pedra, pórtico na entrada, sala grande, cozinha aberta, três quartos em cima e
-- varanda para o quintal. Garagem do lado de -x, frente em -Z.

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

local Telhado = {}
local F = 12
local T = 22.6 -- alto das paredes de cima

Telhado.PLANTA = {
	porta = { 14, -18 },
	portao = 14,
	carros = -22,
	patioDeCarros = { -39, -5, -32, -14 },
	duros = {
		{ -39, 36, -18, 16 },
		{ -31, -13, -40, -32 },
		{ -39, -5, -32, -14 },
		{ 7, 21, -27, -18 },
		{ 11, 17, -40, -18 },
		{ -4, 38, 16, 37 },
	},
	caminhos = { { 11, 17, -36, -26.5 } },
	deck = { -2, 38, 16.5, 38.5 },
	piscina = { 2, 31, 22, 30.4 },
	arvores = { { 32, -31, 16, 10 }, { -34, 32, 17, 11 }, { -18, 32, 14, 9 }, { 1, -32, 13, 7 } },
	moitas = {
		{ 23, -21 },
		{ 27, -21 },
		{ 31, -21.5 },
		{ 4, -21 },
		{ -1, -21 },
		{ 22, -32 },
		{ 37.5, -14 },
		{ 38, -2 },
		{ -36, 14 },
		{ -28, 14 },
		{ -18, 14 },
		{ -10, 22 },
		{ -26, 24 },
	},
	luzes = { { 9.6, -31 }, { 18.4, -31 }, { -8, 30 }, { 36, -24 } },
	arandelas = { { 9.4, 6.8, -18.5 }, { 18.6, 6.8, -18.5 }, { -27.5, 7, -14.5 }, { -16.5, 7, -14.5 } },
}

local PORTOES = { V(-38, -28.2, 0, 9.4), V(-26.8, -17.2, 0, 9.4), V(-15.8, -6, 0, 9.4) }

local function terreo(o: Kit.Obra, c: Q.Cores)
	local g = o:grupo("Terreo")
	g:caixa("Piso", -5, 33.5, -1.4, 0, -18.5, 16.5, World.quartzo)
	g:caixa("Piso", -39, -5, -1.4, 0, -14, 10, World.quartzo)
	P.piso(g, -4.5, 32.5, -17.5, 15.5, 0, World.branco, MARMORE)
	-- garagem
	Q.fora(g, "x", -14, -1, -39.5, -5.5, 0, 11, c.parede, PORTOES)
	local alta = { V(-9, 5, 6.6, 9.4) }
	Q.fora(g, "z", -39, -1, -13.5, 9.5, 0, 11, c.parede, alta)
	Q.vidracas(g, "z", -39, alta)
	local atras = { V(-30, -14, 6.6, 9.4) }
	Q.fora(g, "x", 10, 1, -39.5, -5.5, 0, 11, c.parede, atras)
	Q.vidracas(g, "x", 10, atras)
	Q.garagem(o, -38.5, -5.5, -14.5, 9.5, PORTOES)
	for _, x in { -39.25, -27.5, -16.5 } do
		Q.pedras(g, x - 0.7, x + 0.7, 0, 9.4, -14.5, c.base)
	end
	g:caixa("Teto", -39.5, -5.5, 11, 11.6, -14.5, 10.5, World.quartzo)
	-- frente
	local porta = V(11, 17, 0, 8.8)
	local frente = { V(-3, 7, 1.6, 9.6), V(21, 31, 1.6, 9.6) }
	Q.fora(g, "x", -18, -1, -5.5, 33.5, 0, F, c.parede, { porta, frente[1], frente[2] })
	Q.vidracas(g, "x", -18, frente)
	g:portaNoVao("x", -18, porta, c.madeira, M.METAL)
	Q.pedras(g, 7.8, 10.4, 0, 11, -18.5, c.base)
	Q.pedras(g, 17.6, 20.2, 0, 11, -18.5, c.base)
	for _, a in { { -5.5, 7.8 }, { 20.2, 33.5 } } do
		Q.pedras(g, a[1], a[2], 0, 1.3, -18.5, c.base)
	end
	-- lados
	local servico = V(-10, -6, 0, 8.4)
	Q.fora(g, "z", -5, -1, -17.5, 15.5, 0, F, c.parede, { servico })
	Q.portas(g, "z", -5, { servico }, true)
	local leste = { V(-14, -4, 1.6, 9.6), V(3, 5.5, 1.6, 9.6) }
	Q.fora(g, "z", 33, 1, -17.5, 15.5, 0, F, c.parede, leste)
	Q.vidracas(g, "z", 33, leste)
	-- fundos
	local fundos = { V(6.5, 17.5, 0, 10), V(20.4, 31, 4.1, 8.8), V(-2, 2, 6.5, 9) }
	Q.fora(g, "x", 16, 1, -5.5, 33.5, 0, F, c.parede, fundos)
	Q.vidraca(g, "x", 16, fundos[1], V(8.5, 15.5, 0, 8.6), true)
	Q.vidracas(g, "x", 16, { fundos[2], fundos[3] })
	-- banheiro, cozinha
	local banho = V(7.4, 11.4, 0, 8.4)
	Q.dentro(g, "x", 6, -4.5, 5.3, 0, 11)
	Q.dentro(g, "z", 5, 6, 15.5, 0, 11, { banho })
	Q.portas(g, "z", 5, { banho }, true)
	Q.banheiro(em(o, 0, 0, 15.5), { pia = 2.8, larguraDaPia = 3, vaso = -0.2, box = -2.5 }, c.madeira)
	Q.cozinha(em(o, 25.4, 0, 14.5), 14, c.madeira, true)
	Q.ilha(em(o, 25.4, 0, 8), 10, c.madeira)
	Q.pendentes(em(o, 25.4, 0, 8), 9, 11, 3)
	o:ponto("cozinha", 24, 3, 11.4, 180)
	for _, p in { { 3, -10 }, { 14, -12 }, { 3, 0 }, { 14, 0 }, { 12, 10 }, { 22, -10 } } do
		g:luminaria(p[1], 11, p[2], 1.6, 1.6, 20, 0.35)
	end
	g:luminaria(0, 11, 10.5, 1.4, 1.4, 14, 0.35, true)
	g:luminaria(25.4, 11, 13, 6, 0.6, 16, 0.3)
	o:ponto("casa", 14, 3, -21.5, 180)
	-- pórtico
	for _, x in { 8.4, 19.6 } do
		g:caixa("Coluna", x - 1.1, x + 1.1, -1, 4, -26.1, -23.9, c.base)
		g:caixa("Coluna", x - 0.7, x + 0.7, 4, 10.4, -25.7, -24.3, c.madeira, Enum.Material.Wood)
	end
	g:caixa("Portico", 6.6, 21.4, 10.4, 11.4, -27, -18.5, c.parede)
	g:enfeite("Rufo", 6.4, 21.6, 11.4, 11.7, -27.2, -18.5, M.METAL)
	g:enfeite("Forro", 7, 21, 10.26, 10.4, -26.6, -18.6, c.madeira, TABUA)
	g:luminaria(14, 10.26, -22.5, 1.2, 1.2, 12, 0.2)
	g:caixa("Soleira", 7, 21, -1.4, 0.06, -26.5, -18.5, World.quartzo)
end

local function escada(o: Kit.Obra, c: Q.Cores)
	local g = o:grupo("Escada")
	g:lance(27.2, 32.4, -15, -0.6, 0, F, 0, c.madeira)
	g:barra("Corrimao", Vector3.new(27.1, 3.4, -15), Vector3.new(27.1, F + 3.4, -0.6), 0.25, 0.35, M.METAL)
	for i = 0, 6 do
		local z, y = -15 + i * 2.4, i * 2
		g:enfeite("Balaustre", 27, 27.2, y, y + 3.4, z - 0.1, z + 0.1, M.METAL)
	end
end

local function superior(o: Kit.Obra, c: Q.Cores)
	local g = o:grupo("Superior")
	g:laje("Laje", -4.5, 32.5, -17.5, 15.5, 11, F, World.quartzo, { { 26.9, 32.5, -15.4, -0.6 } })
	g:enfeite("Faixa", -5.6, 33.6, 11.2, F, -18.65, -18.5, c.madeira, TABUA)
	g:enfeite("Faixa", 33.5, 33.65, 11.2, F, -18.5, 16.5, c.madeira, TABUA)
	g:enfeite("Faixa", -5.6, 33.6, 11.2, F, 16.5, 16.65, c.madeira, TABUA)
	local frente = { V(-2.5, 6.5, 14.4, 21), V(12, 16.5, 14.4, 21), V(19.5, 24.5, 14.4, 21), V(28, 32, 14.4, 21) }
	Q.fora(g, "x", -18, -1, -5.5, 33.5, F, T, c.parede, frente)
	Q.vidracas(g, "x", -18, frente)
	Q.fora(g, "z", -5, -1, -17.5, 15.5, F, T, c.parede)
	local leste = { V(-12, -4, 14.4, 21), V(6, 13, 14.4, 21) }
	Q.fora(g, "z", 33, 1, -17.5, 15.5, F, T, c.parede, leste)
	Q.vidracas(g, "z", 33, leste)
	local fundos = { V(-2.5, 9, 14.4, 21), V(15, 19, 17.6, 20.6), V(23.5, 31.5, F, 21) }
	Q.fora(g, "x", 16, 1, -5.5, 33.5, F, T, c.parede, fundos)
	Q.vidracas(g, "x", 16, { fundos[1], fundos[2] })
	Q.vidraca(g, "x", 16, fundos[3], V(24.4, 30.6, F, F + 8.4), true)
	-- corredor entre z = -0.6 e 4
	local pa, pb, pc = V(4, 8, F, F + 8.4), V(12, 16, F, F + 8.4), V(1, 5, F, F + 8.4)
	Q.dentro(g, "x", -1, -4.5, 26.9, F, T, { pa, pb })
	Q.portas(g, "x", -1, { pa, pb }, true)
	Q.dentro(g, "z", 26.6, -17.5, -0.7, F, T)
	Q.dentro(g, "z", 10, -17.5, -1.3, F, T)
	Q.dentro(g, "x", 4.3, -4.5, 22, F, T, { pc })
	Q.portas(g, "x", 4.3, { pc })
	local suite = V(5.4, 9.4, F, F + 8.4)
	Q.dentro(g, "z", 12, 4.6, 15.5, F, T, { suite })
	Q.portas(g, "z", 12, { suite }, true) -- abre para o quarto: do outro lado fica a banheira
	Q.dentro(g, "z", 22, 4.6, 15.5, F, T)
	Q.banheiro(
		em(o, 17, F, 15.5),
		{ pia = 2.7, larguraDaPia = 3.6, vaso = -0.2, box = -2.6, banheira = { 2.2, -8.2, 5, 4 } },
		c.madeira
	)
	Q.tabua(g, -4.5, 26.3, -17.5, -1.3, F, c.madeira)
	Q.tabua(g, -4.5, 32.5, -0.6, 4, F, c.madeira)
	Q.tabua(g, -4.5, 11.7, 4.6, 15.5, F, c.madeira)
	Q.tabua(g, 22.3, 32.5, 4, 15.5, F, c.madeira)
	P.piso(g, 12.3, 21.7, 4.6, 15.5, F, World.branco, MARMORE)
	-- varanda para o quintal, em duas colunas
	g:caixa("Varanda", 21, 34, 11, F, 16.5, 21.5, c.parede)
	g:enfeite("Deck", 21.2, 33.8, F, F + 0.1, 16.6, 21.3, c.madeira, TABUA)
	g:guarda("x", 21.2, 21.2, 33.8, F, M.METAL)
	g:guarda("z", 21.3, 16.6, 21.2, F, M.METAL)
	g:guarda("z", 33.7, 16.6, 21.2, F, M.METAL)
	for _, x in { 22, 33 } do
		g:caixa("Coluna", x - 0.5, x + 0.5, 0, 11, 20.2, 21.2, c.base)
	end
	-- forro e telhados
	g:caixa("Teto", -5.5, 33.5, T, 23.2, -18.5, 16.5, World.quartzo)
	g:enfeite("Beiral", -7.4, 35.4, 22.7, 23.1, -20.4, 18.4, World.quartzo)
	Q.telhado(o:grupo("TelhadoDaCasa"), -7.4, 35.4, -20.4, 18.4, 23.2, 0.46, true, true)
	g:enfeite("Beiral", -41, -5.5, 11.2, 11.5, -16, 12, World.quartzo)
	Q.telhado(o:grupo("TelhadoDaGaragem"), -41, -5.5, -16, 12, 11.6, 0.5, true, false)
	-- chaminé de pedra
	g:caixa("Chamine", 33.5, 36, -1, 32, 7, 12, c.base)
	Q.pedras(em(g, 36, 0, 9.5, -90), -2.5, 2.5, 0, 32, 0, c.base)
	g:caixa("Chapeu", 33, 36.6, 32, 32.7, 6.5, 12.5, World.quartzo)
	for _, p in { { 3, -9 }, { 18, -9 }, { 3, 10 }, { 27, 10 }, { 10, 1.7 }, { 22, 1.7 } } do
		g:luminaria(p[1], T, p[2], 1.6, 1.6, 20, 0.35)
	end
	g:luminaria(17, T, 10, 1.4, 1.4, 15, 0.35, true)
end

function Telhado.construir(o: Kit.Obra, c: Q.Cores)
	terreo(o, c)
	escada(o, c)
	superior(o, c)
end

Telhado.LIVRES = {
	portico = Vector3.new(14, 3, -23),
	porta = Vector3.new(14, 3, -18),
	porta_da_garagem = Vector3.new(-5, 3, -8),
	banheiro = Vector3.new(5, 3, 9.4),
	dentro_do_banheiro = Vector3.new(1.5, 3, 9.5),
	cozinha = Vector3.new(25.4, 3, 11.4),
	quintal = Vector3.new(12, 3, 16),
	alto_da_escada = Vector3.new(29.8, F + 3, 2),
	quarto_1 = Vector3.new(6, F + 3, -1),
	quarto_2 = Vector3.new(14, F + 3, -1),
	quarto_3 = Vector3.new(3, F + 3, 4.3),
	banheiro_de_cima = Vector3.new(12, F + 3, 7.4),
	dentro_do_de_cima = Vector3.new(14.5, F + 3, 10),
	varanda = Vector3.new(27.5, F + 3, 16),
}

return Telhado
