--!strict
-- Ícones flat da HUD e do celular, desenhados em linhas (Path2D) e formas simples: ficam nítidos em
-- qualquer tamanho e não precisam de imagem enviada ao Roblox. O desenho é numa grade de
-- 24 x 24. A arte final (VOX-105) pode trocar tudo por imagens só aqui.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Style = require(ReplicatedStorage.Shared.Style)

local Icons = {}

local GRID = 24

-- Ponto: x, y e, nas curvas, os braços de entrada e de saída (dx, dy, dx, dy).
type Point = { number }
type Shape = {
	-- "rect": x, y, largura, altura, canto (e giro). "line": traço aberto. "fill": forma cheia.
	kind: "rect" | "line" | "fill",
	points: { Point }?,
	rect: { number }?,
	width: number?, -- grossura do traço
	round: number?, -- arredonda os cantos dos pontos sem curva
	ink: boolean?, -- na cor escura do fundo (recorte)
}

local function star(): { Point }
	local points = {}
	for index = 0, 9 do
		local angle = math.rad(-90 + index * 36)
		local radius = if index % 2 == 0 then 10.4 else 4.9
		table.insert(points, { 12 + math.cos(angle) * radius, 12.8 + math.sin(angle) * radius })
	end
	return points
end

-- Volta (ou parte dela) em curvas: centro, raio, do ângulo a ao ângulo b (graus).
local function arc(x: number, y: number, radius: number, from: number, to: number): { Point }
	local steps = math.max(2, math.ceil(math.abs(to - from) / 45))
	local arm = 4 / 3 * math.tan(math.rad((to - from) / steps) / 4) * radius
	local points = {}
	for index = 0, steps do
		local angle = math.rad(from + (to - from) * index / steps)
		local c, s = math.cos(angle), math.sin(angle)
		table.insert(points, { x + c * radius, y + s * radius, s * arm, -c * arm, -s * arm, c * arm })
	end
	return points
end

local DRAWINGS: { [string]: { Shape } } = {
	vida = {
		{ kind = "line", width = 5, points = { { 12, 9 }, { 12, 17.5 } } },
		{
			kind = "fill",
			round = 1.4,
			points = {
				{ 12, 20.6 },
				{ 3.7, 12.4, 1.4, 1.4, -2.1, -2.2 },
				{ 7.3, 3.5, -2.9, 0, 1.6, 0 },
				{ 12, 5.9 },
				{ 16.7, 3.5, -1.6, 0, 2.9, 0 },
				{ 20.3, 12.4, 2.1, -2.2, -1.4, 1.4 },
			},
		},
	},
	fome = {
		{ kind = "line", width = 3, points = { { 12, 12 }, { 5.6, 18.4 } } },
		{ kind = "rect", rect = { 2.4, 16, 4.6, 4.6, 2.3 } },
		{ kind = "rect", rect = { 4.4, 18, 4.6, 4.6, 2.3 } },
		{ kind = "rect", rect = { 9, 2.4, 12.6, 12.6, 6.3 } },
		{ kind = "line", width = 6, points = { { 14, 10 }, { 11, 13 } } },
	},
	sede = {
		{ kind = "rect", rect = { 5.4, 8.2, 13.2, 13.2, 6.6 } },
		{ kind = "fill", round = 0.8, points = { { 12, 2.6 }, { 18, 12.6 }, { 6, 12.6 } } },
	},
	sprint = {
		{
			kind = "fill",
			round = 0.6,
			points = { { 13.6, 2 }, { 4.6, 13.6 }, { 10.6, 13.6 }, { 9.6, 22 }, { 19, 10 }, { 12.8, 10 } },
		},
		{ kind = "line", width = 4, points = { { 7.5, 12 }, { 16, 11.6 } } },
	},
	-- Uma lata com um raio.
	energetico = {
		{ kind = "rect", rect = { 7, 1.4, 10, 21.2, 2 } },
		{ kind = "rect", rect = { 5.4, 3.6, 13.2, 16.8, 1.8 } },
		{
			kind = "line",
			width = 2.2,
			ink = true,
			points = { { 13.4, 6.4 }, { 9.8, 12.4 }, { 14.2, 11.8 }, { 10.6, 17.8 } },
		},
	},
	-- Um halter: o descanso do treino.
	treino = {
		{ kind = "rect", rect = { 1.4, 10.4, 21.2, 3.2, 1.6 } },
		{ kind = "rect", rect = { 3.2, 6.8, 3.6, 10.4, 1.4 } },
		{ kind = "rect", rect = { 6.8, 4.2, 4, 15.6, 1.6 } },
		{ kind = "rect", rect = { 13.2, 4.2, 4, 15.6, 1.6 } },
		{ kind = "rect", rect = { 17.2, 6.8, 3.6, 10.4, 1.4 } },
	},
	estrela = { { kind = "fill", round = 0.9, points = star() } },
	cash = {
		{ kind = "rect", rect = { 2.6, 2.6, 18.8, 18.8, 9.4 } },
		{ kind = "line", width = 2.6, ink = true, points = arc(12, 12, 4.6, -45, -315) },
	},
	dinheiro = {
		{ kind = "rect", rect = { 2, 5.4, 18.4, 13.4, 2.4 } },
		{ kind = "rect", ink = true, rect = { 12.6, 9.2, 10, 5.8, 2.9 } },
		{ kind = "rect", rect = { 14, 10.5, 8.2, 3.2, 1.6 } },
	},
	-- O cartão do banco: a tarja e o número.
	banco = {
		{ kind = "rect", rect = { 1.8, 4.6, 20.4, 14.8, 2.4 } },
		{ kind = "rect", ink = true, rect = { 1.8, 8.2, 20.4, 3.2, 0 } },
		{ kind = "rect", ink = true, rect = { 4.8, 14.4, 6, 2, 1 } },
	},
	pc = {
		{ kind = "rect", rect = { 1.6, 3, 20.8, 2.4, 1.2 } },
		{ kind = "rect", rect = { 1.6, 14.4, 20.8, 2.4, 1.2 } },
		{ kind = "rect", rect = { 1.6, 3, 2.4, 13.8, 1.2 } },
		{ kind = "rect", rect = { 20, 3, 2.4, 13.8, 1.2 } },
		{ kind = "rect", rect = { 10.8, 16, 2.4, 4, 0 } },
		{ kind = "rect", rect = { 6.6, 19, 10.8, 2.4, 1.2 } },
	},
	telefone = {
		{ kind = "rect", rect = { 5.6, 1.6, 12.8, 2.4, 1.2 } },
		{ kind = "rect", rect = { 5.6, 18, 12.8, 4.4, 2 } },
		{ kind = "rect", rect = { 5.6, 1.6, 2.4, 20.8, 1.2 } },
		{ kind = "rect", rect = { 16, 1.6, 2.4, 20.8, 1.2 } },
	},
	celular = {
		{ kind = "rect", rect = { 5.6, 1.6, 12.8, 20.8, 2.6 } },
		{ kind = "rect", ink = true, rect = { 7.6, 4.6, 8.8, 12.6, 0.6 } },
		{ kind = "rect", ink = true, rect = { 11, 18.7, 2, 2, 1 } },
	},
	gasolina = {
		{ kind = "rect", rect = { 3.4, 2.6, 10.4, 18.8, 1.6 } },
		{ kind = "rect", ink = true, rect = { 5.6, 4.8, 6, 5, 0.6 } },
		{
			kind = "line",
			width = 2,
			round = 1.6,
			points = { { 13.6, 12.4 }, { 16.2, 12.4 }, { 16.2, 18.6 }, { 19.8, 18.6 }, { 19.8, 8.4 }, { 16.6, 5.2 } },
		},
	},
	chave = {
		{ kind = "line", width = 4.6, points = { { 13, 11 }, { 5.4, 18.6 } } },
		{ kind = "rect", rect = { 3, 16.4, 4.6, 4.6, 2.3 } },
		{ kind = "line", width = 3.8, points = arc(16, 8, 4, -20, 250) },
	},
	pular = {
		{ kind = "fill", round = 0.8, points = { { 12, 3 }, { 20, 12.4 }, { 4, 12.4 } } },
		{ kind = "rect", rect = { 8.8, 11, 6.4, 9.6, 1 } },
	},
	bolsa = {
		{ kind = "line", width = 2, points = arc(12, 7.4, 3.2, 180, 360) },
		{ kind = "rect", rect = { 4, 7, 16, 14, 2.4 } },
		{ kind = "rect", ink = true, rect = { 8, 13, 8, 2, 1 } },
	},
	pistola = {
		{ kind = "rect", rect = { 1.6, 5.6, 20.8, 6, 1.2 } },
		{ kind = "line", width = 5.2, points = { { 7.4, 11 }, { 5.2, 19.4 } } },
		{ kind = "line", width = 1.6, round = 1.6, points = { { 9.4, 15.4 }, { 13.4, 15.4 }, { 14, 11 } } },
	},
	-- As letras X e P.
	xp = {
		{ kind = "line", width = 3.2, points = { { 1.6, 6 }, { 10.4, 18 } } },
		{ kind = "line", width = 3.2, points = { { 10.4, 6 }, { 1.6, 18 } } },
		{ kind = "line", width = 3.2, points = { { 15, 18.6 }, { 15, 5.4 } } },
		{ kind = "line", width = 3.2, points = arc(17.6, 9.6, 3.6, -90, 90) },
		{ kind = "line", width = 3.2, points = { { 14.4, 6 }, { 17.8, 6 } } },
		{ kind = "line", width = 3.2, points = { { 14.4, 13.2 }, { 17.8, 13.2 } } },
	},
	-- Duas setas para cima, como uma patente.
	nivel = {
		{ kind = "line", width = 4, round = 0.8, points = { { 3.4, 12.4 }, { 12, 4.4 }, { 20.6, 12.4 } } },
		{ kind = "line", width = 4, round = 0.8, points = { { 3.4, 20.2 }, { 12, 12.2 }, { 20.6, 20.2 } } },
	},
	-- O arco colorido em volta da bolinha do dinheiro.
	arco = { { kind = "line", width = 1.9, points = arc(12, 12, 11, -90, 0) } },
	-- Os apps e as linhas do celular.
	perfil = {
		{ kind = "rect", rect = { 7.5, 3, 9, 9, 4.5 } },
		{ kind = "rect", rect = { 3, 13.5, 18, 7.5, 7 } },
		{ kind = "rect", rect = { 3, 17.5, 18, 3.5, 0.6 } },
	},
	ajustes = {
		{ kind = "line", width = 4.6, points = { { 12, 1.6 }, { 12, 22.4 } } },
		{ kind = "line", width = 4.6, points = { { 1.6, 12 }, { 22.4, 12 } } },
		{ kind = "line", width = 4.6, points = { { 4.65, 4.65 }, { 19.35, 19.35 } } },
		{ kind = "line", width = 4.6, points = { { 19.35, 4.65 }, { 4.65, 19.35 } } },
		{ kind = "rect", rect = { 4.4, 4.4, 15.2, 15.2, 7.6 } },
		{ kind = "rect", ink = true, rect = { 8.2, 8.2, 7.6, 7.6, 3.8 } },
	},
	pino = {
		{ kind = "rect", rect = { 4.5, 1.5, 15, 15, 7.5 } },
		{ kind = "fill", round = 0.6, points = { { 6, 13 }, { 18, 13 }, { 12, 22.5 } } },
		{ kind = "rect", ink = true, rect = { 9, 6, 6, 6, 3 } },
	},
	sinal = {
		{ kind = "rect", rect = { 2, 16, 3.5, 5, 0.6 } },
		{ kind = "rect", rect = { 7.5, 12, 3.5, 9, 0.6 } },
		{ kind = "rect", rect = { 13, 8, 3.5, 13, 0.6 } },
		{ kind = "rect", rect = { 18.5, 3, 3.5, 18, 0.6 } },
	},
	sino = {
		{ kind = "rect", rect = { 5.4, 3, 13.2, 14, 6 } },
		{ kind = "rect", rect = { 3, 14.4, 18, 3.6, 1.6 } },
		{ kind = "rect", rect = { 9.4, 19, 5.2, 3, 1.4 } },
	},
	apagar = {
		{ kind = "fill", round = 1.2, points = { { 1.5, 12 }, { 8, 4.5 }, { 22, 4.5 }, { 22, 19.5 }, { 8, 19.5 } } },
		{ kind = "line", ink = true, width = 1.9, points = { { 11.5, 9 }, { 17.5, 15 } } },
		{ kind = "line", ink = true, width = 1.9, points = { { 17.5, 9 }, { 11.5, 15 } } },
	},
	certo = { { kind = "line", width = 3.4, points = { { 4, 12.6 }, { 9.6, 18.2 }, { 20, 6.4 } } } },
	contatos = {
		{ kind = "rect", rect = { 3, 2, 15.6, 20, 2.6 } },
		{ kind = "rect", rect = { 19.6, 4.6, 2, 4, 1 } },
		{ kind = "rect", rect = { 19.6, 10, 2, 4, 1 } },
		{ kind = "rect", rect = { 19.6, 15.4, 2, 4, 1 } },
		{ kind = "rect", ink = true, rect = { 8, 6, 5.6, 5.6, 2.8 } },
		{ kind = "rect", ink = true, rect = { 5.8, 13.2, 10, 4.6, 2.3 } },
	},
	mensagem = {
		{ kind = "rect", rect = { 1.6, 2.6, 20.8, 15.8, 7.9 } },
		{ kind = "fill", round = 0.8, points = { { 4.4, 13 }, { 11, 17.4 }, { 3.4, 21.6 } } },
	},
	camera = {
		{ kind = "rect", rect = { 7.4, 3, 9.2, 6, 1.8 } },
		{ kind = "rect", rect = { 1.6, 5.8, 20.8, 14.8, 2.8 } },
		{ kind = "rect", ink = true, rect = { 7.2, 8.4, 9.6, 9.6, 4.8 } },
		{ kind = "rect", rect = { 9.3, 10.5, 5.4, 5.4, 2.7 } },
	},
	mais = {
		{ kind = "rect", rect = { 10.2, 3, 3.6, 18, 1.8 } },
		{ kind = "rect", rect = { 3, 10.2, 18, 3.6, 1.8 } },
	},
	enviar = {
		{ kind = "fill", round = 0.8, points = { { 2.4, 3.4 }, { 22, 12 }, { 2.4, 20.6 }, { 5.4, 12 } } },
		{ kind = "line", width = 1.7, ink = true, points = { { 5.6, 12 }, { 13, 12 } } },
	},
	lupa = {
		{ kind = "line", width = 2.8, points = arc(10, 10, 6.4, -90, 270) },
		{ kind = "line", width = 3.4, points = { { 15, 15 }, { 20.6, 20.6 } } },
	},
	fechar = {
		{ kind = "line", width = 3, points = { { 5, 5 }, { 19, 19 } } },
		{ kind = "line", width = 3, points = { { 19, 5 }, { 5, 19 } } },
	},
	pontos = {
		{ kind = "rect", rect = { 2, 9.8, 4.4, 4.4, 2.2 } },
		{ kind = "rect", rect = { 9.8, 9.8, 4.4, 4.4, 2.2 } },
		{ kind = "rect", rect = { 17.6, 9.8, 4.4, 4.4, 2.2 } },
	},
	-- O contorno do coração; cheio é o "vida".
	curtir = {
		{
			kind = "line",
			width = 2.2,
			points = {
				{ 12, 20 },
				{ 4, 12, 1.4, 1.4, -2, -2.1 },
				{ 7.4, 4.4, -2.7, 0, 1.6, 0 },
				{ 12, 6.9 },
				{ 16.6, 4.4, -1.6, 0, 2.7, 0 },
				{ 20, 12, 2, -2.1, -1.4, 1.4 },
				{ 12, 20 },
			},
		},
	},
	virar = {
		{ kind = "line", width = 2.4, points = arc(12, 12, 7.6, 200, 340) },
		{ kind = "line", width = 2.4, points = arc(12, 12, 7.6, 20, 160) },
		{ kind = "fill", round = 0.3, points = { { 22.4, 6.4 }, { 21, 13 }, { 15.6, 9 } } },
		{ kind = "fill", round = 0.3, points = { { 1.6, 17.6 }, { 3, 11 }, { 8.4, 15 } } },
	},
	seta = {
		{ kind = "fill", round = 0.5, points = { { 12, 4 }, { 18, 19 }, { 12, 15.6 }, { 6, 19 } } },
		{ kind = "line", width = 4, points = { { 12, 9 }, { 12, 15 } } },
	},
	-- As ferramentas de mover pontos (só staff).
	mover = {
		{ kind = "line", width = 2.2, points = { { 12, 3 }, { 12, 21 } } },
		{ kind = "line", width = 2.2, points = { { 3, 12 }, { 21, 12 } } },
		{ kind = "line", width = 2.2, points = { { 9, 5.6 }, { 12, 2.6 }, { 15, 5.6 } } },
		{ kind = "line", width = 2.2, points = { { 9, 18.4 }, { 12, 21.4 }, { 15, 18.4 } } },
		{ kind = "line", width = 2.2, points = { { 5.6, 9 }, { 2.6, 12 }, { 5.6, 15 } } },
		{ kind = "line", width = 2.2, points = { { 18.4, 9 }, { 21.4, 12 }, { 18.4, 15 } } },
	},
	girar = {
		{ kind = "line", width = 2.4, points = arc(12, 12.6, 8, -30, 285) },
		{ kind = "line", width = 2.4, points = { { 20.4, 3 }, { 20.4, 8.6 }, { 14.8, 8.6 } } },
	},
	jogadores = {
		{ kind = "rect", rect = { 14.2, 4.6, 6.4, 6.4, 3.2 } },
		{ kind = "rect", rect = { 12, 12.6, 11.2, 7.4, 3.6 } },
		{ kind = "rect", ink = true, rect = { -0.2, 11.2, 17.6, 11.6, 5 } },
		{ kind = "rect", rect = { 4.4, 2.8, 7.8, 7.8, 3.9 } },
		{ kind = "rect", rect = { 1.2, 12.6, 14.6, 8.8, 4.2 } },
	},
	pessoa = {
		{ kind = "line", width = 2.2, points = arc(12, 5.4, 2.8, -90, 270) },
		{ kind = "line", width = 2.2, points = { { 12, 8.4 }, { 12, 15 } } },
		{ kind = "line", width = 2.2, points = { { 7.4, 11 }, { 16.6, 11 } } },
		{ kind = "line", width = 2.2, points = { { 7.6, 21.4 }, { 12, 15 }, { 16.4, 21.4 } } },
	},
	desfazer = {
		{ kind = "line", width = 2.4, points = { { 4, 9 }, { 14, 9 }, { 14, 9 } } },
		{ kind = "line", width = 2.4, points = arc(14, 14.6, 5.6, -90, 90) },
		{ kind = "line", width = 2.4, points = { { 14, 20.2 }, { 8, 20.2 } } },
		{ kind = "line", width = 2.4, points = { { 9, 4 }, { 4, 9 }, { 9, 14 } } },
	},
	casa = {
		{ kind = "line", width = 2.4, points = { { 3, 12 }, { 12, 4 }, { 21, 12 } } },
		{ kind = "line", width = 2.4, points = { { 5.6, 10.4 }, { 5.6, 20.4 }, { 18.4, 20.4 }, { 18.4, 10.4 } } },
	},
	lixeira = {
		{ kind = "line", width = 2.2, points = { { 4, 7 }, { 20, 7 } } },
		{ kind = "line", width = 2.2, points = { { 9, 6.6 }, { 9, 3.6 }, { 15, 3.6 }, { 15, 6.6 } } },
		{ kind = "line", width = 2.2, points = { { 6.4, 7.4 }, { 7.4, 20.6 }, { 16.6, 20.6 }, { 17.6, 7.4 } } },
	},
	alerta = {
		{ kind = "line", width = 2.2, points = { { 12, 3.6 }, { 21.6, 20.4 }, { 2.4, 20.4 }, { 12, 3.6 } } },
		{ kind = "line", width = 2.4, points = { { 12, 9.8 }, { 12, 14.4 } } },
		{ kind = "rect", rect = { 10.8, 16, 2.4, 2.4, 1.2 } },
	},
	-- Os do carro.
	carro = {
		{
			kind = "fill",
			round = 1,
			points = {
				{ 3, 18 },
				{ 3, 12.4 },
				{ 5.2, 10 },
				{ 7.2, 4.4 },
				{ 16.8, 4.4 },
				{ 18.8, 10 },
				{ 21, 12.4 },
				{ 21, 18 },
			},
		},
		{ kind = "rect", rect = { 4, 16, 4, 4.6, 1 } },
		{ kind = "rect", rect = { 16, 16, 4, 4.6, 1 } },
		{ kind = "fill", ink = true, points = { { 7.4, 10 }, { 8.7, 6.4 }, { 15.3, 6.4 }, { 16.6, 10 } } },
		{ kind = "rect", ink = true, rect = { 5.2, 12.2, 2.8, 2.6, 1.3 } },
		{ kind = "rect", ink = true, rect = { 16, 12.2, 2.8, 2.6, 1.3 } },
	},
	cadeado = {
		{
			kind = "line",
			width = 2.8,
			points = { { 7.4, 11 }, { 7.4, 8 }, { 7.4, 8, 0, 0, 0, -6 }, { 16.6, 8, 0, -6, 0, 0 }, { 16.6, 11 } },
		},
		{ kind = "rect", rect = { 4.2, 10.4, 15.6, 11.2, 2 } },
		{ kind = "line", width = 2.4, ink = true, points = { { 12, 14.4 }, { 12, 17.6 } } },
	},
	cadeadoAberto = {
		{
			kind = "line",
			width = 2.8,
			points = {
				{ 7.4, 11 },
				{ 7.4, 6.4 },
				{ 7.4, 6.4, 0, 0, 0, -5.6 },
				{ 16.6, 6.4, 0, -5.6, 0, 0 },
				{ 16.6, 7.4 },
			},
		},
		{ kind = "rect", rect = { 4.2, 10.4, 15.6, 11.2, 2 } },
		{ kind = "line", width = 2.4, ink = true, points = { { 12, 14.4 }, { 12, 17.6 } } },
	},
	bota = {
		{ kind = "rect", rect = { 5.6, 2.6, 8, 10.4, 1 } },
		{ kind = "rect", rect = { 5.6, 11, 8, 8, 1 } },
		{ kind = "rect", rect = { 7, 13.4, 13.6, 5.6, 2.6 } },
		{ kind = "rect", rect = { 5.6, 19.6, 15, 2.2, 0.8 } },
	},
	ajuda = {
		{
			kind = "line",
			width = 3.6,
			points = {
				{ 7.4, 8.2, 0, 0, 0, -3 },
				{ 12, 4.2, -2.8, 0, 2.8, 0 },
				{ 16.6, 8.4, 0, -2.6, 0, 3 },
				{ 12, 14.6, 0, -3, 0, 0 },
			},
		},
		{ kind = "rect", rect = { 9.9, 17.2, 4.2, 4.2, 2.1 } },
	},
	farol = {
		{ kind = "fill", round = 1, points = { { 13, 5 }, { 13, 19 }, { 21.6, 12, 0, 6, 0, -6 } } },
		{ kind = "line", width = 1.9, points = { { 2.4, 6 }, { 10.4, 6 } } },
		{ kind = "line", width = 1.9, points = { { 2.4, 10 }, { 10.4, 10 } } },
		{ kind = "line", width = 1.9, points = { { 2.4, 14 }, { 10.4, 14 } } },
		{ kind = "line", width = 1.9, points = { { 2.4, 18 }, { 10.4, 18 } } },
	},
	buzina = {
		{ kind = "rect", rect = { 2.6, 9, 6, 6, 1 } },
		{ kind = "fill", round = 0.8, points = { { 6, 11 }, { 14, 4.6 }, { 14, 19.4 }, { 6, 13 } } },
		{ kind = "line", width = 2, points = { { 17, 9, 0, 0, 1.6, 1.8 }, { 17, 15, 1.6, -1.8, 0, 0 } } },
		{ kind = "line", width = 2, points = { { 19.4, 6, 0, 0, 3, 3.6 }, { 19.4, 18, 3, -3.6, 0, 0 } } },
	},
	sirene = {
		{ kind = "rect", rect = { 6, 8, 12, 12, 6 } },
		{ kind = "rect", rect = { 6, 13, 12, 5.4, 0.4 } },
		{ kind = "rect", rect = { 3.8, 18.6, 16.4, 3, 1 } },
		{ kind = "line", width = 2, points = { { 12, 2 }, { 12, 5 } } },
		{ kind = "line", width = 2, points = { { 4, 5 }, { 6, 7 } } },
		{ kind = "line", width = 2, points = { { 20, 5 }, { 18, 7 } } },
	},
	sair = {
		{ kind = "rect", rect = { 3.6, 3, 9.6, 18, 1 } },
		{ kind = "rect", rect = { 9.8, 11, 2, 2, 1 }, ink = true },
		{ kind = "line", width = 2.4, points = { { 15, 12 }, { 21.4, 12 } } },
		{ kind = "line", width = 2.4, points = { { 18.4, 8.6 }, { 21.8, 12 }, { 18.4, 15.4 } } },
	},
	freioDeMao = {
		{ kind = "line", width = 2, points = arc(12, 12, 7, 0, 360) },
		{ kind = "line", width = 2, points = { { 3, 6, 0, 0, -2, 3.6 }, { 3, 18, -2, -3.6, 0, 0 } } },
		{ kind = "line", width = 2, points = { { 21, 6, 0, 0, 2, 3.6 }, { 21, 18, 2, -3.6, 0, 0 } } },
		{
			kind = "line",
			width = 2,
			points = {
				{ 10.2, 15.6 },
				{ 10.2, 8.8 },
				{ 12.4, 8.8, 0, 0, 2.6, 0 },
				{ 12.4, 12.8, 2.6, 0, 0, 0 },
				{ 10.2, 12.8 },
			},
		},
	},
}

function Icons.has(name: any): boolean
	return type(name) == "string" and DRAWINGS[name] ~= nil
end

-- Troca cada canto por uma curva curtinha (o Path2D não emenda cantos vivos).
local function rounded(points: { Point }, radius: number, closed: boolean): { Point }
	local result = {}
	for index, point in points do
		local isEnd = not closed and (index == 1 or index == #points)
		if #point > 2 or isEnd or radius <= 0 then
			table.insert(result, point)
			continue
		end
		local before = points[(index - 2) % #points + 1]
		local after = points[index % #points + 1]
		local here = Vector2.new(point[1], point[2])
		-- Vizinho com curva: o canto chega pela direção do braço dele.
		local from = Vector2.new(before[1] + (before[5] or 0), before[2] + (before[6] or 0)) - here
		local to = Vector2.new(after[1] + (after[3] or 0), after[2] + (after[4] or 0)) - here
		local a = here + from.Unit * math.min(radius, from.Magnitude / 2)
		local b = here + to.Unit * math.min(radius, to.Magnitude / 2)
		local pullA, pullB = (here - a) * 0.6, (here - b) * 0.6
		table.insert(result, { a.X, a.Y, 0, 0, pullA.X, pullA.Y })
		table.insert(result, { b.X, b.Y, pullB.X, pullB.Y, 0, 0 })
	end
	return result
end

local function controls(points: { Point }, scale: number, center: Vector2): { Path2DControlPoint }
	local list = {}
	for _, point in points do
		local x = center.X + (point[1] - center.X) * scale
		local y = center.Y + (point[2] - center.Y) * scale
		local function arm(dx: number?, dy: number?): UDim2
			return UDim2.fromScale((dx or 0) * scale / GRID, (dy or 0) * scale / GRID)
		end
		table.insert(
			list,
			Path2DControlPoint.new(
				UDim2.fromScale(x / GRID, y / GRID),
				arm(point[3], point[4]),
				arm(point[5], point[6])
			)
		)
	end
	return list
end

export type Icon = { frame: Frame, color: (Color3) -> () }

-- Desenha um ícone que ocupa a peça toda. color troca a cor depois.
-- hole: a cor dos recortes (o que está atrás do ícone).
function Icons.draw(parent: Instance, name: string, color: Color3, hole: Color3?): Icon
	local inkColor = hole or Style.Colors.hud
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.fromScale(0.5, 0.5)
	frame.Size = UDim2.fromScale(1, 1)
	local painted: { { item: any, property: string } } = {}
	local strokes: { { path: Path2D, width: number } } = {}

	local function line(points: { Point }, width: number, closed: boolean, scale: number, ink: boolean, order: number)
		local center = Vector2.zero
		for _, point in points do
			center += Vector2.new(point[1], point[2]) / #points
		end
		local path = Instance.new("Path2D")
		path.Closed = closed
		path.ZIndex = order
		path.Color3 = if ink then inkColor else color
		path:SetControlPoints(controls(points, scale, center))
		path.Parent = frame
		table.insert(strokes, { path = path, width = width })
		if not ink then
			table.insert(painted, { item = path, property = "Color3" })
		end
	end

	for order, shape in DRAWINGS[name] do
		local ink = shape.ink == true
		if shape.kind == "rect" and shape.rect then
			local x, y, w, h, corner = table.unpack(shape.rect)
			local piece = Instance.new("Frame")
			piece.BorderSizePixel = 0
			piece.ZIndex = order
			piece.BackgroundColor3 = if ink then inkColor else color
			piece.Position = UDim2.fromScale(x / GRID, y / GRID)
			piece.Size = UDim2.fromScale(w / GRID, h / GRID)
			piece.Parent = frame
			Style.corner(piece, UDim.new(corner / math.min(w, h), 0))
			if not ink then
				table.insert(painted, { item = piece, property = "BackgroundColor3" })
			end
		elseif shape.kind == "line" and shape.points then
			line(rounded(shape.points, shape.round or 0, false), shape.width or 2, false, 1, ink, order)
		elseif shape.points then
			-- Forma cheia: o contorno e cópias menores dele, até o meio.
			local points = rounded(shape.points, shape.round or 0, true)
			for _, scale in { 0.92, 0.72, 0.5, 0.28, 0.1 } do
				line(points, 3, true, scale, ink, order)
			end
		end
	end

	-- A grossura do traço é em pixels: acompanha o tamanho do ícone na tela.
	local function fit()
		local size = frame.AbsoluteSize.Y
		for _, stroke in strokes do
			stroke.path.Thickness = math.max(1, stroke.width * size / GRID)
		end
	end
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	frame.Parent = parent
	fit()

	return {
		frame = frame,
		color = function(value: Color3)
			for _, piece in painted do
				piece.item[piece.property] = value
			end
		end,
	}
end

-- Um ícone de módulo: nome de um desenho daqui, imagem do Roblox ou emoji.
function Icons.show(parent: Instance, icon: string, color: Color3): GuiObject
	if Icons.has(icon) then
		return Icons.draw(parent, icon, color).frame
	end
	local image = string.match(icon, "^rbx")
	local item: any = Instance.new(if image then "ImageLabel" else "TextLabel")
	item.Name = "Icone"
	item.BackgroundTransparency = 1
	item.AnchorPoint = Vector2.new(0.5, 0.5)
	item.Position = UDim2.fromScale(0.5, 0.5)
	item.Size = UDim2.fromScale(1, 1)
	if image then
		item.Image = icon
		item.ScaleType = Enum.ScaleType.Fit
	else
		item.Text = icon
		item.TextScaled = true
		item.FontFace = Style.Font
		item.TextColor3 = color
	end
	item.Parent = parent
	return item
end

return Icons
