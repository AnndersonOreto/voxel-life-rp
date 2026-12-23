--!strict
-- Mansão "Mirante" (VOX-30): fica no alto do morro, com a rua lá embaixo. A garagem é cavada
-- na encosta, no nível da rua, e uma escada sobe por dentro até a casa; de fora, a escada de
-- pedra sobe do portão até o jardim. Casa comprida de teto reto, toda de vidro para a vista,
-- com piscina na beira e uma suíte no andar de cima, no meio de um terraço.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local P = require(script.Parent.PrefeituraPecas)
local Q = require(script.Parent.MansaoPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local TABUA = Enum.Material.WoodPlanks
local MARMORE = Enum.Material.Marble
local em, V = P.em, Q.vao

local Mirante = {}
local F = 12 -- piso de cima
local G = -11 -- piso da garagem
local T = 22 -- alto das paredes de cima

Mirante.PLANTA = {
	porta = { -12, -12 },
	portao = -38,
	boca = { -19, -11, -30 },
	duros = { { -42, 14, -36, -12 }, { 12, 42, -36, -12 }, { -34, 34, -12, 18 }, { -2, 36, 18, 27 } },
	caminhos = {
		{ -34.4, 11.5, -39.3, -17 },
		{ -41.5, -34.4, -34, -17 },
		{ -36, 36, -17, -12.5 },
		{ -2, 14, 18.5, 27 },
	},
	deck = { 11.5, 40.5, -39.3, -17 },
	piscina = { 14, 36, -31, -22.6 },
	arvores = { { -30, 30, 15, 10 }, { -12, 33, 17, 11 }, { 22, 32, 14, 9 }, { 37, 27, 12, 7 } },
	moitas = {
		{ -39, 4 },
		{ -39, -6 },
		{ -37, 16 },
		{ -20, 24 },
		{ -4, 34 },
		{ 8, 32 },
		{ 30, 24 },
		{ 38.5, 4 },
		{ 38.5, -7 },
		{ 38.5, 15 },
		{ 16, 25 },
	},
	luzes = { { -33, -30 }, { -6, -36 }, { 6, 30 }, { -18, -36 } },
	arandelas = { { -16.6, 6.8, -12.5 }, { -7.4, 6.8, -12.5 } },
}

-- Garagem: x de -34 a 11, z de -36 a -5; a boca fica em x = -19. O vão da escada segue para
-- dentro da casa. (Buracos no terreno.)
local BOCA = V(-27, -11, G, -2.2)
Mirante.SUBSOLO =
	{ { -42, -34, -13, 0.5, -45, -32 }, { -38, 15, G - 6, -1, -41, -2 }, { -8.5, 0.5, G - 6, 0, -4, 6.5 } }
Mirante.BOCA = -19
local VAGAS = { -28.5, -17.5, 5.5 }

local function garagem(o: Kit.Obra, c: Q.Cores)
	local g = o:grupo("Garagem")
	g:caixa("PisoDaGaragem", -35, 12, G - 1, G, -31, -4, World.pedra, Mat.sidewalk)
	g:caixa("PisoDaGaragem", -8, 0, G - 1, G, -4, 6, World.pedra, Mat.sidewalk)
	-- muro da encosta e a boca
	g:parede("x", -36, -35, 12, G, -1, 1, c.base, { BOCA })
	for _, x in { -27.6, -10.4 } do
		g:caixa("Lateral", x - 0.6, x + 0.6, G - 3, 0.4, -40.9, -36.5, c.base)
	end
	g:caixa("Verga", -28.2, -9.8, -2.2, 0.4, -40.9, -39.6, c.base)
	g:enfeite("Verga", -27, -11, -2.6, -2.2, -40.6, -36, M.METAL)
	g:enfeite("Portao", -27, -11, -2.6, -2.35, -35.4, -27, World.cinzaClaro)
	g:parede("z", -34.6, -36, -4, G, -1, 1, Q.INTERNA)
	g:parede("z", 11.6, -36, -4, G, -1, 1, Q.INTERNA)
	g:parede("x", -4.6, -34.1, -7.1, G, -1, 1, Q.INTERNA)
	g:parede("x", -4.6, -0.9, 11.1, G, -1, 1, Q.INTERNA)
	g:caixa("Teto", -35, 12, -2, -1, -36.5, -4, World.quartzo)
	for i, x in VAGAS do
		for _, s in { x - 4.9, x + 4.9 } do
			g:enfeite("Linha", s - 0.15, s + 0.15, G, G + 0.05, -23, -5.2, World.quartzo)
		end
		local p = o:ponto("garagem", x, G + 3, -14.5, 0)
		p:SetAttribute("vaga", i)
	end
	for _, x in { -28, -17, -4, 6 } do
		g:luminaria(x, -2, -18, 1, 8, 24, 0.4, true)
	end
	-- escada para a casa, entre duas paredes
	for _, x in { -7.1, -0.9 } do
		g:parede("z", x, -4.1, 5.6, G, -1, 0.6, Q.INTERNA)
	end
	g:parede("x", 5.4, -7.1, -0.9, G, -1, 0.6, Q.INTERNA)
	g:lance(-6.6, -1.4, -10, 4.4, G, 0, G, c.madeira)
end

local function terreo(o: Kit.Obra, c: Q.Cores)
	local g = o:grupo("Terreo")
	local poco = { -6.8, -1.2, -10, 4.4 }
	g:laje("Piso", -34, 34, -12.5, 18.5, -1, 0, World.quartzo, { poco })
	g:caixa("Base", -36, 36, -3, -1, 16, 18.5, c.base)
	for _, x in { -33.5, 33.5 } do
		g:caixa("Base", x - 0.5, x + 0.5, -3, -1, -12.5, 16, c.base)
	end
	-- frente de vidro
	local porta = V(-15, -9, 0, 8.8)
	local vidros = { V(-33, -19, 0.4, 10), V(-5.6, -2.4, 2.4, 10), V(6, 33, 0, 10) }
	Q.fora(g, "x", -12, -1, -34.5, 34.5, 0, 11, c.parede, { porta, vidros[1], vidros[2], vidros[3] })
	Q.vidracas(g, "x", -12, { vidros[1], vidros[2] })
	Q.vidraca(g, "x", -12, vidros[3], V(15.5, 22.5, 0, 8.6))
	g:portaNoVao("x", -12, porta, c.madeira, M.METAL)
	Q.ripado(g, -18.6, -15.6, 0, 11, -12.5, c.madeira)
	Q.ripado(g, -8.4, -6, 0, 11, -12.5, c.madeira)
	-- lados e fundos
	local oeste = { V(-9, -1, 2, 9.4), V(7, 15, 2, 9.4) }
	Q.fora(g, "z", -34, -1, -11.5, 17.5, 0, 11, c.base, oeste)
	Q.vidracas(g, "z", -34, oeste)
	local leste = { V(-10, 10, 0.4, 10) }
	Q.fora(g, "z", 34, 1, -11.5, 17.5, 0, 11, c.base, leste)
	Q.vidracas(g, "z", 34, leste)
	local fundos = { V(-31, -21, 3, 9.4), V(-14, -10, 6.5, 9), V(0, 12, 0, 10), V(17, 28, 4.1, 8.8) }
	Q.fora(g, "x", 18, 1, -34.5, 34.5, 0, 11, c.parede, fundos)
	Q.vidracas(g, "x", 18, { fundos[1], fundos[2], fundos[4] })
	Q.vidraca(g, "x", 18, fundos[3], V(2.5, 9.5, 0, 8.6), true)
	-- quartos e banheiro
	local p1, p2, pb = V(-4, 0, 0, 8.4), V(4.6, 8.6, 0, 8.4), V(-14, -10, 0, 8.4)
	Q.dentro(g, "z", -17, -11.5, 17.5, 0, 11, { p1, p2 })
	Q.portas(g, "z", -17, { p1, p2 }, true)
	Q.dentro(g, "x", 3.4, -33.5, -17.3, 0, 11)
	Q.dentro(g, "x", 9.6, -16.7, -7, 0, 11, { pb })
	Q.portas(g, "x", 9.6, { pb })
	Q.dentro(g, "z", -6.7, 9.3, 17.5, 0, 11)
	Q.banheiro(em(o, -11.8, 0, 17.5), { pia = 3, larguraDaPia = 3, vaso = -0.2, box = -2.7 }, c.madeira)
	Q.tabua(g, -33.5, -17.3, -11.5, 17.5, 0, c.madeira)
	P.piso(g, -16.7, -7.2, -11.5, 17.5, 0, World.branco, MARMORE)
	P.piso(g, -7.2, -0.8, 4.6, 17.5, 0, World.branco, MARMORE)
	P.piso(g, -0.8, 33.5, -11.5, 17.5, 0, World.branco, MARMORE)
	-- poço da escada da garagem
	Q.dentro(g, "z", -7.1, -11.5, 4.4, 0, 11)
	Q.dentro(g, "z", -0.9, -11.5, 5.4, 0, 11)
	-- cozinha
	Q.cozinha(em(o, 23.4, 0, 16.5), 18, c.madeira, true)
	Q.ilha(em(o, 22, 0, 10), 11, c.madeira)
	Q.pendentes(em(o, 22, 0, 10), 10, 11, 3)
	o:ponto("cozinha", 21, 3, 13.2, 180)
	for _, p in { { 12, -6 }, { 26, -6 }, { 12, 6 }, { -25.5, -4 }, { -25.5, 10 }, { -12, -4 }, { -4, 12 } } do
		g:luminaria(p[1], 11, p[2], 4, 0.6, 21, 0.35)
	end
	g:luminaria(-12, 11, 13.6, 1.4, 1.4, 14, 0.35, true)
	g:luminaria(23.4, 11, 14.5, 7, 0.6, 16, 0.3)
	o:ponto("casa", -12, 3, -15.5, 180)
	-- colunas finas da varanda
	for _, x in { -35, -18, -4, 11, 25, 35 } do
		g:caixa("Coluna", x - 0.35, x + 0.35, 0, 11, -16.6, -15.9, M.METAL)
	end
end

local function superior(o: Kit.Obra, c: Q.Cores)
	local g = o:grupo("Superior")
	g:lance(-0.5, 4.4, -9, 5.4, 0, F, 0, c.madeira)
	g:barra("Corrimao", Vector3.new(4.5, 3.4, -9), Vector3.new(4.5, F + 3.4, 5.4), 0.25, 0.35, M.METAL)
	g:laje("Laje", -36.5, 36.5, -17.5, 20, 11, F, c.parede, { { -0.6, 4.6, -5.4, 5.4 } })
	g:enfeite("Forro", -36, 36, 10.86, 11, -17, -12.6, c.madeira, TABUA)
	g:enfeite("Rufo", -36.7, 36.7, 11.1, 11.5, -17.7, -17.5, M.METAL)
	-- suíte no meio do terraço
	local sala = V(6.5, 15, F, 21)
	local quarto = V(-13, -2.5, F, 21)
	Q.fora(g, "x", -6, -1, -14.5, 16.5, F, T, c.base, { quarto, sala, V(0, 4, F + 2.6, 21) })
	Q.vidracas(g, "x", -6, { V(0, 4, F + 2.6, 21) })
	Q.vidraca(g, "x", -6, quarto, V(-11, -4.6, F, F + 8.4), true)
	Q.vidraca(g, "x", -6, sala, V(7.6, 13.8, F, F + 8.4), true)
	local tras = { V(-12, -3, F + 2.6, 20.6), V(0, 4, F + 2.6, 20.6), V(8.5, 12.5, F + 6, 20.6) }
	Q.fora(g, "x", 16, 1, -14.5, 16.5, F, T, c.base, tras)
	Q.vidracas(g, "x", 16, tras)
	local lado = { V(-3, 9, F + 0.5, 21) }
	Q.fora(g, "z", -14, -1, -5.5, 15.5, F, T, c.base, lado)
	Q.vidracas(g, "z", -14, lado)
	local leste = { V(-3, 7, F + 0.5, 21) }
	Q.fora(g, "z", 16, 1, -5.5, 15.5, F, T, c.base, leste)
	Q.vidracas(g, "z", 16, leste)
	local p1, p2, pb = V(7, 11, F, F + 8.4), V(5.6, 9.4, F, F + 8.4), V(10.8, 14.8, F, F + 8.4)
	Q.dentro(g, "z", -1, -5.5, 15.5, F, T, { p1 })
	Q.portas(g, "z", -1, { p1 }, true)
	Q.dentro(g, "z", 5, -5.5, 15.5, F, T, { p2, pb })
	Q.portas(g, "z", 5, { p2, pb })
	Q.dentro(g, "x", 10, 5.3, 15.5, F, T)
	Q.banheiro(em(o, 11, F, 15.5), { pia = -3, larguraDaPia = 2.6, vaso = -0.2, box = 2.5 }, c.madeira)
	Q.tabua(g, -13.5, -1.3, -5.5, 15.5, F, c.madeira)
	Q.tabua(g, -0.7, 4.7, 5.5, 15.5, F, c.madeira)
	Q.tabua(g, 5.3, 15.5, -5.5, 9.7, F, c.madeira)
	P.piso(g, 5.3, 15.5, 10.3, 15.5, F, World.branco, MARMORE)
	g:caixa("Teto", -17, 19, T, T + 1.1, -11, 18.5, c.parede)
	g:enfeite("Forro", -16.6, 18.6, T - 0.14, T, -10.6, -6.6, c.madeira, TABUA)
	g:enfeite("Rufo", -17.1, 19.1, T + 1.1, T + 1.3, -11.1, 18.6, M.METAL)
	-- terraço
	g:enfeite("Deck", -35.8, 35.8, F, F + 0.12, -16.9, -6.6, c.madeira, TABUA)
	g:guarda("x", -17, -36, 36, F, M.METAL)
	g:guarda("x", 19.4, -36, 36, F, M.METAL)
	g:guarda("z", -36, -17, 19.4, F, M.METAL)
	g:guarda("z", 36, -17, 19.4, F, M.METAL)
	for _, p in { { -8, 4 }, { 10.5, 1 }, { 2, 11 } } do
		g:luminaria(p[1], T, p[2], 3, 0.6, 20, 0.35)
	end
	g:luminaria(10.5, T, 13, 1.4, 1.4, 14, 0.35, true)
end

function Mirante.construir(o: Kit.Obra, c: Q.Cores)
	garagem(o, c)
	terreo(o, c)
	superior(o, c)
end

Mirante.LIVRES = {
	boca_da_garagem = Vector3.new(-19, G + 3, -38),
	garagem = Vector3.new(-4, G + 3, -20),
	saida_da_escada = Vector3.new(-4, 3, 7),
	porta = Vector3.new(-12, 3, -12),
	quarto_1 = Vector3.new(-17, 3, -2),
	quarto_2 = Vector3.new(-17, 3, 6.6),
	banheiro = Vector3.new(-12, 3, 9.6),
	dentro_do_banheiro = Vector3.new(-11.4, 3, 12),
	cozinha = Vector3.new(21, 3, 13.2),
	deck = Vector3.new(19, 3, -12),
	quintal = Vector3.new(6, 3, 18),
	alto_da_escada = Vector3.new(2, F + 3, 8),
	suite = Vector3.new(-1, F + 3, 9),
	sala_de_cima = Vector3.new(5, F + 3, 7.5),
	banheiro_de_cima = Vector3.new(5, F + 3, 12.8),
	terraco = Vector3.new(-7.8, F + 3, -6),
}

return Mirante
