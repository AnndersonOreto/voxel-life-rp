--!strict
-- Cinema do Shopping (VOX-29), no 2º andar: saguão com bilheteria e bombonière e duas salas
-- com arquibancada. Coordenadas do Shopping, com y = 0 no piso do 2º andar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local TECIDO = Enum.Material.Fabric

local em = P.em
local vao = M.vao

local Cinema = {}

Cinema.FILAS = 8
Cinema.POLTRONAS = 9 -- por fila
Cinema.PASSO = 4.6
local PRIMEIRA = 30 -- x do começo da primeira fila
local PORTA = { 18, 24 }

local ESCURO = World.preto:Lerp(World.cinza, 0.5)
local VINHO = World.vermelho:Lerp(World.preto, 0.35)

-- Cartaz de filme na parede (+Z): título e um desenho simples de blocos.
function Cinema.cartaz(o: Kit.Obra, y: number, altura: number, titulo: string, ceu: Color3, chao: Color3, heroi: Color3)
	local l = altura * 0.68
	local m = l / 2
	o:enfeite("Moldura", -m - 0.3, m + 0.3, y - 0.3, y + altura + 0.3, -0.2, 0, World.latao)
	o:enfeite("Cartaz", -m, m, y, y + altura, -0.3, -0.2, ceu)
	o:enfeite("Cartaz", -m, m, y, y + altura * 0.3, -0.36, -0.3, chao)
	o:enfeite("Cartaz", -l * 0.13, l * 0.13, y + altura * 0.2, y + altura * 0.48, -0.42, -0.36, heroi)
	o:enfeite("Cartaz", -l * 0.1, l * 0.1, y + altura * 0.48, y + altura * 0.6, -0.42, -0.36, World.betula)
	o:enfeite("Cartaz", l * 0.18, l * 0.36, y + altura * 0.62, y + altura * 0.75, -0.42, -0.36, World.amarelo)
	o:letreiro(titulo, 0, y + altura * 0.88, -0.3, l - 0.3, altura * 0.16, ceu, World.branco)
end

local FILMES = {
	{ "A ILHA", World.azul, World.verde, World.vermelho },
	{ "TREM FANTASMA", World.roxo, World.preto, World.cinza },
	{ "O ÚLTIMO BLOCO", World.laranja, World.marrom, World.azulClaro },
	{ "CORRIDA 2", World.ciano, World.cinza, World.amarelo },
}

function Cinema.filme(o: Kit.Obra, i: number, y: number, altura: number)
	local f = FILMES[(i - 1) % #FILMES + 1] :: any
	Cinema.cartaz(o, y, altura, f[1], f[2], f[3], f[4])
end

-- Sala: s = -1 (x negativo) ou 1. A tela fica do lado do saguão e as filas sobem para longe.
local function sala(o: Kit.Obra, s: number, teto: number)
	local g = o:grupo(`Sala{if s < 0 then 1 else 2}`)
	local cx = P.cx
	cx(g, s, "Carpete", 14.5, PRIMEIRA, 0, 0.08, 15, 53.5, VINHO, TECIDO, false)
	for i = 1, Cinema.FILAS do
		local x0 = PRIMEIRA + (i - 1) * Cinema.PASSO
		local x1 = if i == Cinema.FILAS then 73.5 else x0 + Cinema.PASSO
		cx(g, s, "Degrau", x0, x1, 0, i, 14.5, 53.5, ESCURO)
		cx(g, s, "Carpete", x0, x1, i, i + 0.06, 14.5, 53.5, VINHO, TECIDO, false)
		cx(g, s, "LuzDoDegrau", x0 - 0.05, x0, i - 0.35, i - 0.2, 15, 21, World.amarelo, Mat.light, false)
		for k = 0, Cinema.POLTRONAS - 1 do
			local z = 24.4 + k * 3.2
			local p = em(g, s * (x0 + 2.9), i, z, s * 90)
			p:caixa("Poltrona", -1.15, 1.15, 0.5, 1.6, -1, 0.9, World.vermelho, TECIDO)
			p:caixa("Poltrona", -1.15, 1.15, 1.6, 4.4, 0.6, 1.2, World.vermelho, TECIDO)
			p:enfeite("Braco", 1.15, 1.45, 0, 2.4, -0.9, 1.1, World.preto)
		end
	end
	-- tela com moldura e cortinas
	local t = em(g, s * 14.55, 0, 38, -s * 90)
	t:enfeite("Moldura", -13.6, 13.6, 3, 17.2, -0.4, 0, World.preto)
	t:enfeite("Tela", -13, 13, 3.6, 16.6, -0.5, -0.4, World.branco, Mat.light)
	local f = if s < 0
		then { World.azulClaro, World.lima, World.vermelho }
		else { World.laranja, World.marrom, World.azul }
	t:enfeite("Filme", -13, 13, 7.5, 16.6, -0.54, -0.5, f[1])
	t:enfeite("Filme", -13, 13, 3.6, 7.5, -0.54, -0.5, f[2])
	t:enfeite("Filme", -1.5, 1.5, 6, 10, -0.6, -0.54, f[3])
	t:enfeite("Filme", -1.1, 1.1, 10, 12, -0.6, -0.54, World.betula)
	t:enfeite("Filme", 6, 9, 12.4, 15, -0.6, -0.54, World.amarelo)
	for _, x in { -14.4, 14.4 } do
		for k = 0, 2 do
			t:enfeite(
				"Cortina",
				x - 0.9 + k * 0.6,
				x - 0.4 + k * 0.6,
				0.4,
				18,
				-0.9 + k % 2 * 0.25,
				0,
				World.vermelho,
				TECIDO
			)
		end
	end
	-- forro e paredes escuras: a sala é um cinema, não um salão
	cx(g, s, "Forro", 14.5, 73.9, teto - 0.12, teto - 0.02, 14.5, 53.5, ESCURO, TECIDO, false)
	cx(g, s, "Tecido", 14.5, 73.9, 0, teto, 53.38, 53.5, ESCURO, TECIDO, false)
	cx(g, s, "Tecido", 73.86, 73.98, 0, teto, 14.5, 53.5, ESCURO, TECIDO, false)
	-- caixas de som e luz baixa
	for i = 0, 2 do
		local x = s * (36 + i * 13)
		em(g, x, 0, 53.4):enfeite("Som", -1, 1, 12, 14.6, -1, 0, World.preto)
		em(g, x, 0, 14.6, 180):enfeite("Som", -1, 1, 12, 14.6, -1, 0, World.preto)
	end
	for _, x in { 24, 42, 60 } do
		g:luminaria(s * x, teto - 0.1, 34, 3, 3, 26, 0.28)
	end
	g:ponto("sala_de_cinema", s * 24, 3, 38, s * 90):SetAttribute("sala", if s < 0 then 1 else 2)
end

local function saguao(o: Kit.Obra, teto: number)
	local g = o:grupo("Saguao")
	g:enfeite("Carpete", -13.5, 13.5, 0, 0.06, 14.5, 53.5, VINHO, TECIDO)
	for i = 0, 5 do
		local z = 17 + i * 6
		g:enfeite("Estrela", -9 + i % 2 * 14, -8 + i % 2 * 14, 0.06, 0.1, z, z + 1, World.amarelo)
	end
	-- bombonière no fundo
	local b = em(g, 0, 0, 44)
	b:caixa("Balcao", -9, 9, 0, 3.6, -1, 1, World.vermelho)
	b:caixa("Tampo", -9.2, 9.2, 3.6, 3.9, -1.3, 1.2, World.quartzo, Enum.Material.Marble)
	for i = 0, 8 do
		b:enfeite("Listra", -8.6 + i * 2, -7.8 + i * 2, 0.4, 3.4, -1.06, -1, World.branco)
	end
	-- pipoqueira
	b:enfeite("Pipoqueira", -7.4, -3.6, 3.9, 4.3, -0.8, 0.8, World.latao)
	b:enfeite("Pipoca", -7.1, -3.9, 4.3, 5.7, -0.6, 0.6, World.amarelo:Lerp(World.branco, 0.5))
	b:vidro(-7.4, -3.6, 4.3, 7, -0.8, 0.8)
	b:enfeite("Pipoqueira", -7.6, -3.4, 7, 7.6, -1, 1, World.vermelho)
	for i = 0, 3 do
		b:enfeite("Refrigerante", 0.4 + i * 0.9, 0.9 + i * 0.9, 3.9, 5, -0.4, 0.1, World.vermelho)
		b:enfeite("Canudo", 0.6 + i * 0.9, 0.7 + i * 0.9, 5, 5.6, -0.2, -0.1, World.branco)
	end
	b:enfeite("Registradora", 6, 7.6, 3.9, 5, -0.4, 0.4, World.cinza)
	b:ponto("bomboniere", 0, 3, -3.6, 180)
	em(g, 0, 0, 53.4):letreiro("PIPOCA · DOCES · BEBIDAS", 0, 10, 0, 20, 2, World.vermelho, World.amarelo)
	M.garrafas(em(g, 0, 0, 52.6), 18, 8)
	-- totens de ingresso, entre as portas das salas e a entrada
	for i, x in { -4, 0, 4 } do
		local t = em(g, x, 0, 33)
		t:caixa("Totem", -1, 1, 0, 6, -0.4, 0.4, World.preto)
		t:enfeite("Tela", -0.8, 0.8, 3, 5.6, -0.46, -0.4, World.azulClaro, Mat.light)
		t:ponto("ingressos", 0, 3, -3, 180):SetAttribute("totem", i)
	end
	for _, s in { -1, 1 } do
		-- placa de cada sala, sobre a porta, e cartazes
		em(g, s * 13.4, 11, (PORTA[1] + PORTA[2]) / 2, s * 90):letreiro(
			`SALA {if s < 0 then 1 else 2}`,
			0,
			0,
			0,
			7,
			2,
			World.preto,
			World.amarelo
		)
		for k = 0, 1 do
			Cinema.filme(em(g, s * 13.45, 0, 31 + k * 7.4, s * 90), (if s < 0 then 1 else 3) + k, 3, 7.6)
		end
		for _, z in { PORTA[1] - 1.4, PORTA[2] + 1.4 } do
			g:coluna("Balizador", s * 11.6, z, 0, 3, 0.35, World.latao)
		end
		Moveis.planta(em(g, s * 12, 0, 41.4), 5)
	end
	for _, z in { 20, 30, 40 } do
		g:luminaria(0, teto, z, 8, 2, 26, 0.3)
	end
end

-- teto: altura do forro, a partir do piso do 2º andar.
function Cinema.construir(o: Kit.Obra, teto: number)
	-- parede do corredor, com a boca do saguão, e as das salas
	o:parede("x", 14, -73.5, 73.5, 0, teto, 1, World.quartzo, { { -13.5, 13.5, 0, 12 } }, ESCURO)
	for _, s in { -1, 1 } do
		local v = vao(PORTA[1], PORTA[2], 0, 9)
		local a, b = ESCURO, World.quartzo
		if s > 0 then
			a, b = b, a
		end
		o:parede("z", s * 14, 14.5, 53.5, 0, teto, 1, a, { v }, b)
		o:portaNoVao("z", s * 14, v, VINHO, World.latao, false, s < 0)
		sala(o, s, teto)
	end
	saguao(o, teto)
	-- marquise com lâmpadas, virada para o corredor
	local f = em(o, 0, 0, 13.5)
	f:caixa("Marquise", -14.5, 14.5, 9.2, 12.6, -1.6, 0, World.vermelho)
	f:letreiroGrande("CINE VOXEL", 0, 10.9, -1.6, 24, 2.6, World.preto, World.amarelo)
	for i = 0, 14 do
		for _, y in { 9.35, 12.3 } do
			f:enfeite("Lampadinha", -14.2 + i * 2, -13.8 + i * 2, y, y + 0.3, -1.75, -1.6, World.betula, Mat.light)
		end
	end
	for _, s in { -1, 1 } do
		for k = 0, 2 do
			Cinema.filme(em(o, s * (24 + k * 12), 0, 13.45), k + (if s < 0 then 1 else 2), 2.6, 8)
		end
	end
end

return Cinema
