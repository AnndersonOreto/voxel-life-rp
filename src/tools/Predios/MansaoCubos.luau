--!strict
-- Mansão "Cubos" (VOX-30): moderna de teto reto. Um bloco claro em balanço por cima da
-- garagem, sala de vidro com pé-direito duplo na escada, cozinha integrada, três quartos em
-- cima e um terraço que dá a volta. Garagem do lado de -x, frente em -Z.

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

local Cubos = {}
local F = 12 -- piso de cima

Cubos.PLANTA = {
	porta = { 11, -20 },
	portao = 11,
	carros = -18,
	patioDeCarros = { -36, 0, -32, -18 },
	duros = {
		{ -36, 34, -20, 18 },
		{ -27, -9, -40, -32 },
		{ -36, 1, -32, -18 },
		{ 8, 14, -40, -20 },
		{ -30, 38, 18, 37 },
	},
	caminhos = { { 8, 14, -36, -20.5 } },
	deck = { -2, 38, 18.5, 38.5 },
	piscina = { 4, 33, 24, 32.6 },
	arvores = { { 30, -31, 15, 9 }, { -35, 31, 16, 10 }, { -20, 33, 13, 8 }, { 21, -33, 12, 7 } },
	moitas = {
		{ 18, -24 },
		{ 23, -23.5 },
		{ 28, -24 },
		{ 33, -25 },
		{ 5, -34 },
		{ 17, -35 },
		{ 38, -20 },
		{ 38, -8 },
		{ 38, 6 },
		{ -27, 23 },
		{ -14, 22 },
		{ -38, 20 },
		{ -8, 36 },
	},
	luzes = { { 6.6, -30 }, { 15.4, -26 }, { -6, 28 }, { 36, -30 } },
	arandelas = { { 15.6, 6.8, -20.5 }, { 6.8, 6.8, -20.5 } },
}

local PORTOES = { V(-35, -24.6, 0, 9.5), V(-23.2, -12.8, 0, 9.5), V(-11.4, -1, 0, 9.5) }

local function terreo(o: Kit.Obra, c: Q.Cores)
	local g = o:grupo("Terreo")
	g:caixa("Piso", -36, 34, -1.4, 0, -20, 18, World.quartzo)
	P.piso(g, 0.5, 33.5, -19.5, 17.5, 0, World.branco, MARMORE)
	P.piso(g, -29.5, 0.5, 6.5, 17.5, 0, World.branco, MARMORE)
	-- garagem
	Q.fora(g, "x", -18, -1, -36, 0, 0, 11, c.base, PORTOES)
	local alta = V(-14, -2, 7, 9.5)
	Q.fora(g, "z", -36, -1, -18, 6, 0, 11, c.base, { alta })
	Q.vidracas(g, "z", -36, { alta })
	Q.fora(g, "x", 6, 1, -36, 0, 0, 11, c.base)
	Q.garagem(o, -35.5, -0.5, -18.5, 5.5, PORTOES)
	-- parede entre a garagem e a sala, com a porta de serviço
	local servico = V(-17, -13, 0, 8.4)
	Q.fora(g, "z", 0, -1, -20, 6, 0, 11, Q.INTERNA, { servico })
	g:enfeite("Fachada", -0.6, -0.5, 0, 11, -20.5, -18.5, c.parede)
	Q.portas(g, "z", 0, { servico }, true)
	-- frente da sala: porta de madeira, vidro da escada e da sala
	local porta = V(8, 14, 0, 8.8)
	local frente = { V(1.2, 6, 0.5, 11), V(18, 33, 0.4, 10) }
	Q.fora(g, "x", -20, -1, 0, 34, 0, 11, c.parede, { porta, frente[1], frente[2] })
	Q.vidracas(g, "x", -20, frente)
	g:portaNoVao("x", -20, porta, c.madeira, M.METAL)
	Q.ripado(g, 14.7, 17.6, 0, 11, -20.5, c.madeira)
	Q.ripado(g, 6.2, 7.4, 0, 11, -20.5, c.madeira)
	-- lado e fundos
	local lado = { V(-16, -5, 0.4, 10), V(3, 13, 0.4, 10) }
	Q.fora(g, "z", 34, 1, -20, 18, 0, 11, c.parede, lado)
	Q.vidracas(g, "z", 34, lado)
	local fundos = { V(6, 33, 0, 10), V(-15.5, -4, 4.1, 8.6), V(-26, -22, 6.5, 9) }
	Q.fora(g, "x", 18, 1, -30, 34, 0, 11, c.parede, fundos)
	Q.vidraca(g, "x", 18, fundos[1], V(16, 23, 0, 8.6), true)
	Q.vidracas(g, "x", 18, { fundos[2], fundos[3] })
	Q.fora(g, "z", -30, -1, 6, 18, 0, 11, c.parede)
	-- banheiro de baixo e cozinha
	local banho = V(7.4, 11.4, 0, 8.4)
	Q.dentro(g, "z", -18, 6.5, 17.5, 0, 11, { banho })
	Q.portas(g, "z", -18, { banho }, true)
	Q.banheiro(em(o, -24, 0, 17.5), { pia = 3.4, vaso = 0, box = -3.4 }, c.madeira)
	Q.cozinha(em(o, -9, 0, 16.5), 16.6, c.madeira, true)
	Q.ilha(em(o, -8, 0, 10.5), 9, c.madeira)
	Q.pendentes(em(o, -8, 0, 10.5), 8, 11, 3)
	o:ponto("cozinha", -11, 3, 13.4, 180)
	-- luzes
	for _, p in { { 12, -12 }, { 25, -12 }, { 12, 4 }, { 25, 4 }, { 14, 14 } } do
		g:luminaria(p[1], 11, p[2], 4, 0.6, 22, 0.35)
	end
	g:luminaria(-24, 11, 12, 1.4, 1.4, 14, 0.35, true)
	g:luminaria(-9, 11, 15, 5, 0.6, 16, 0.3)
	o:ponto("casa", 11, 3, -23.5, 180)
end

local function escada(o: Kit.Obra, c: Q.Cores)
	local g = o:grupo("Escada")
	g:lance(0.7, 6, -12, 2.4, 0, F, 0, c.madeira)
	g:barra("Corrimao", Vector3.new(6.1, 3.4, -12), Vector3.new(6.1, F + 3.4, 2.4), 0.25, 0.35, M.METAL)
	for i = 0, 6 do
		local z, y = -12 + i * 2.4, i * 2
		g:enfeite("Balaustre", 6, 6.2, y, y + 3.4, z - 0.1, z + 0.1, M.METAL)
	end
end

local function superior(o: Kit.Obra, c: Q.Cores)
	local g = o:grupo("Superior")
	local vazio = { 0.5, 6.5, -19.5, 2.4 }
	-- lajes: a de cima da garagem e da sala, e a borda em balanço
	g:laje("Laje", -36, 34, -18, 6, 11, F, World.quartzo, { vazio })
	g:caixa("Laje", -30, 34, 11, F, 6, 18, World.quartzo)
	g:laje("Laje", 0, 34, -20, -18, 11, F, World.quartzo, { vazio })
	g:caixa("Laje", -28, 0, 11, F, -24, -18, c.parede)
	g:caixa("Laje", 0, 20, 11, F, -24, -20, c.parede)
	g:enfeite("Forro", -27.5, 19.5, 10.86, 11, -23.6, -20.5, c.madeira, TABUA)
	g:enfeite("Forro", -27.5, -0.7, 10.86, 11, -20.5, -18.6, c.madeira, TABUA)
	-- caixa clara, com a moldura saindo na frente
	local t = 22.4
	for _, x in { -28, 20 } do
		g:caixa("Moldura", x - 0.5, x + 0.5, F, t, -24, -22.3, c.parede)
	end
	local frente =
		{ V(-26.5, -13, F + 0.6, 21.6), V(-9, -2.5, F + 0.6, 21.6), V(1.2, 6, F, 21.6), V(8.5, 18.5, F + 0.6, 21.6) }
	Q.fora(g, "x", -22.3, -1, -27.5, 19.5, F, t, c.base, frente)
	Q.vidracas(g, "x", -22.3, frente)
	local tras = { V(-25, -12, 14.4, 20.4), V(-8, 5, 14.4, 20.4) }
	Q.fora(g, "x", 8, 1, -28.5, 20.5, F, t, c.parede, tras)
	Q.vidracas(g, "x", 8, tras)
	local oeste = { V(-18, -8, 14.6, 20.4) }
	Q.fora(g, "z", -28, -1, -22.3, 7.5, F, t, c.parede, oeste)
	Q.vidracas(g, "z", -28, oeste)
	local janela, saida = V(-18, -5, 14.6, 20.4), V(3.4, 7.4, F, F + 8.4)
	Q.fora(g, "z", 20, 1, -22.3, 7.5, F, t, c.parede, { janela, saida })
	Q.vidracas(g, "z", 20, { janela })
	M.portaDeVidro(g, "z", 20, saida)
	-- quartos, banheiro e corredor
	local pq, pb, p2 = V(-24, -20, F, F + 8.4), V(-10, -6, F, F + 8.4), V(9, 13, F, F + 8.4)
	Q.dentro(g, "x", 3, -27.5, 0.5, F, t, { pq, pb })
	Q.dentro(g, "x", 3, 6.8, 19.5, F, t, { p2 })
	Q.portas(g, "x", 3, { pq, pb, p2 }, true)
	Q.dentro(g, "z", 0.2, -21.8, 2.7, F, t)
	Q.dentro(g, "z", 7, -21.8, 2.7, F, t)
	local closet = V(-19, -15, F, F + 8.4)
	Q.dentro(g, "z", -11.6, -21.8, 2.7, F, t, { closet })
	Q.portas(g, "z", -11.6, { closet })
	Q.dentro(g, "x", -12, -11.3, -0.1, F, t)
	Q.tabua(g, -27.5, 19.5, 3.3, 7.5, F, c.madeira)
	Q.tabua(g, -27.5, -11.9, -21.8, 2.7, F, c.madeira)
	Q.tabua(g, -11.3, -0.1, -21.8, -12.3, F, c.madeira)
	Q.tabua(g, 7.3, 19.5, -21.8, 2.7, F, c.madeira)
	P.piso(g, -11.3, -0.1, -11.7, 2.7, F, World.branco, MARMORE)
	local b = em(o, -5.7, F, -11.7, 180)
	Q.banheiro(
		b,
		{ pia = 2.6, larguraDaPia = 4.6, vaso = -1.2, box = -3.5, banheira = { -3.2, -7, 4.4, 5.6 } },
		c.madeira
	)
	-- teto e terraço
	g:caixa("Teto", -29.5, 21.5, t, t + 1.1, -25, 9.5, c.parede)
	g:enfeite("Rufo", -29.6, 21.6, t + 1.1, t + 1.3, -25.1, 9.6, M.METAL)
	for _, a in { { 20.6, 33.3, -19.3, 17.3 }, { -29.3, 20.6, 8.6, 17.3 } } do
		g:enfeite("Deck", a[1], a[2], F, F + 0.12, a[3], a[4], c.madeira, TABUA)
	end
	g:guarda("z", 33.6, -19.6, 17.6, F, M.METAL)
	g:guarda("x", 17.6, -29.6, 33.6, F, M.METAL)
	g:guarda("x", -19.6, 20.6, 33.6, F, M.METAL)
	g:guarda("z", -29.6, 8.6, 17.6, F, M.METAL)
	g:enfeite("Rufo", -36.1, -28.5, F, F + 0.25, -18.1, 6.1, M.METAL)
	for _, p in { { -20, -10 }, { 13, -10 }, { -5.7, -17 }, { -20, 5.5 }, { 10, 5.5 } } do
		g:luminaria(p[1], t, p[2], 4, 0.6, 20, 0.35)
	end
	g:luminaria(-5.7, t, -4, 1.4, 1.4, 15, 0.35, true)
end

function Cubos.construir(o: Kit.Obra, c: Q.Cores)
	terreo(o, c)
	escada(o, c)
	superior(o, c)
end

-- Onde uma pessoa precisa caber (para os testes).
Cubos.LIVRES = {
	porta = Vector3.new(11, 3, -20),
	sala = Vector3.new(20, 3, 0),
	porta_da_garagem = Vector3.new(0, 3, -15),
	banheiro = Vector3.new(-18, 3, 9.4),
	dentro_do_banheiro = Vector3.new(-22, 3, 10.5),
	cozinha = Vector3.new(-9, 3, 13.4),
	quintal = Vector3.new(19.5, 3, 18),
	alto_da_escada = Vector3.new(3.4, F + 3, 5),
	quarto_1 = Vector3.new(-22, F + 3, 3),
	quarto_2 = Vector3.new(11, F + 3, 3),
	banheiro_de_cima = Vector3.new(-8, F + 3, 3),
	dentro_do_de_cima = Vector3.new(-9, F + 3, -4),
	closet = Vector3.new(-11.6, F + 3, -17),
	terraco = Vector3.new(20, F + 3, 5.4),
}

return Cubos
