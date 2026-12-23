--!strict
-- O lado de fora do Mercado (VOX-29): calçada da frente, passagem verde até a Loja de Armas,
-- doca com o caminhão e o estacionamento da quadra, dividido com a Loja de Armas e a Academia.
-- Coordenadas do lote "mercado": z negativo = Rua do Hotel, x negativo = Rua do Sul; a Loja
-- de Armas fica em x de 44 a 88 (z até 27) e a Academia, em x de 29 a 89 e z de 67 a 131.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.MercadoMoveis)
local Estacionamento = require(script.Parent.Estacionamento)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local GRAMA = Enum.Material.Grass

local Patio = {}

local em = P.em
local gramado, asfalto = PatioPecas.gramado, PatioPecas.asfalto
local linha, entrada, cerca = PatioPecas.linha, PatioPecas.entrada, PatioPecas.cerca
local VERDE, ESCURO = C.VERDE, C.ESCURO

local SUL = 131 -- fim do estacionamento; depois vem a praça da Academia
local PISTA = { 48, 62 } -- rua de dentro, da Rua do Sul à Rua do Comércio
-- partes da quadra fora do lote (perdem a grama do terreno)
Patio.ALEM = { { -48, 46, -38, 34 }, { -44, 32, 30, 134 }, { 28, 94, 26, 68 } }

-- Beira da calçada da Rua do Sul, que faz curva.
local CURVA = {
	{ -40, -45 },
	{ -29, -44.6 },
	{ 1, -43 },
	{ 21, -42 },
	{ 41, -40.6 },
	{ 61, -39.5 },
	{ 81, -39 },
	{ 91, -38.5 },
	{ 121, -38.5 },
	{ 131, -39 },
	{ 141, -40 },
	{ 151, -41 },
	{ 161, -42 },
	{ 171, -44 },
	{ 181, -46 },
	{ 191, -48.5 },
	{ 201, -51 },
	{ 221, -57 },
}
function Patio.oeste(z: number): number
	for i = 1, #CURVA - 1 do
		local a, b = CURVA[i], CURVA[i + 1]
		if z <= b[1] then
			return a[2] + (b[2] - a[2]) * math.clamp((z - a[1]) / (b[1] - a[1]), 0, 1)
		end
	end
	return CURVA[#CURVA][2]
end

-- Faixa de chão (ou de grama) entre a calçada da Rua do Sul e x = x1.
function Patio.beira(o: Kit.Obra, x1: number, z0: number, z1: number, verde: boolean)
	local z = z0
	while z < z1 - 0.01 do
		local fim = math.min(z + 5, z1)
		local x0 = math.max(Patio.oeste(z), Patio.oeste(fim))
		if verde then
			o:caixa("Meio-fio", x0 + 0.1, x1, -0.6, 0.3, z, fim, World.cinzaClaro)
			o:enfeite("Gramado", x0 + 0.5, x1 - 0.4, 0, 0.42, z, fim, World.lima, GRAMA)
		else
			o:caixa("Chao", x0 - 0.6, x1, -1, -0.04, z, fim, World.cinzaClaro, Mat.sidewalk)
		end
		z = fim
	end
end

local function chao(o: Kit.Obra)
	local cor = World.cinzaClaro
	Patio.beira(o, -34.5, -37, SUL + 2, false)
	o:laje("Chao", -34.5, 44, -37, 34, -1, -0.04, cor, { { -34.5, 34.5, -26.5, 30.5 } }, Mat.sidewalk)
	o:caixa("Chao", -34.5, 29, -1, -0.04, 34, SUL + 2, cor, Mat.sidewalk)
	o:caixa("Chao", 29, 93, -1, -0.04, 27, 67, cor, Mat.sidewalk)
	o:caixa("Chao", 44, 45, -1, -0.04, 25, 27, cor, Mat.sidewalk)
end

-- Fileira de arbustos encostada numa parede, ao longo de x ou z.
local function arbustos(o: Kit.Obra, comprimento: number)
	local n = math.max(1, math.floor(comprimento / 2.4))
	for i = 0, n - 1 do
		local x = -comprimento / 2 + (i + 0.5) * comprimento / n
		local h = 1.7 + i * 3 % 4 * 0.28
		o:enfeite("Arbusto", x - 1.1, x + 1.1, 0.3, h, -0.8, 0.8, M.VERDES[i % 3 + 1], GRAMA)
	end
end

local function frente(o: Kit.Obra)
	o:caixa("Piso", -34.5, 44, -0.9, 0.06, -36.6, -26.5, World.cinzaClaro, Mat.plaza)
	-- da calçada ao piso do mercado, sem degrau
	for _, x in { -27, -14.6, 14.6, 27 } do
		M.jardineira(em(o, x, 0.06, -34.4), 3.4, 10, 5.4)
	end
	Moveis.bancoDePraca(em(o, -20.8, 0.06, -34.4, 0))
	Moveis.bancoDePraca(em(o, 20.8, 0.06, -34.4, 0))
	-- hortaliças e flores à venda na calçada
	for i, x in { -26, -12 } do
		C.hortifruti(em(o, x, 0.06, -28.8), 7, i)
	end
	C.baiaDeCarrinhos(em(o, 24, 0.06, -28.6, -90), 8)
	-- lateral da Rua do Sul
	Patio.beira(o, -36.4, -26, 30, true)
	for i, z in { -20, -6, 8, 24 } do
		Moveis.arvore(em(o, -39.4, 0.3, z, i * 40), 13, 5.6)
	end
	Moveis.poste(em(o, -38.6, 0.3, -13), 10)
	Moveis.poste(em(o, -38.4, 0.3, 16), 10)
	Moveis.poste(em(o, -36.4, 0.06, -34.6), 10)
end

-- Passagem verde entre o Mercado e a Loja de Armas, da rua ao estacionamento.
local function passagem(o: Kit.Obra)
	o:caixa("Piso", 34.5, 44, -0.9, 0.06, -26.5, 34, World.arenito:Lerp(World.cinzaClaro, 0.5), Mat.plaza)
	M.jardimVertical(em(o, 34.5, 0, -12, -90), 24, 1, 11)
	for i = 0, 6 do
		local z = -22 + i * 7.4
		for _, x in { 35.4, 43 } do
			o:caixa("Pergolado", x - 0.25, x + 0.25, 0, 9.6, z - 0.25, z + 0.25, ESCURO)
		end
		o:enfeite("Pergolado", 34.8, 43.6, 9.6, 10.1, z - 0.3, z + 0.3, C.MADEIRA, Enum.Material.Wood)
	end
	for _, x in { 36.6, 39.2, 41.8 } do
		o:enfeite("Pergolado", x - 0.15, x + 0.15, 10.1, 10.4, -23, 23.4, C.MADEIRA, Enum.Material.Wood)
	end
	for i = 0, 5 do
		local z = -18.3 + i * 7.4
		local x = 36 + i % 2 * 3.4
		o:enfeite("Trepadeira", x, x + 3.6, 10.2, 10.7, z - 2, z + 2, M.VERDES[i % 3 + 1], GRAMA)
	end
	for _, z in { 0, 14.8 } do
		o:caixa("Floreira", 34.7, 36.4, 0, 1.4, z + 4.6, z + 10.4, ESCURO)
		arbustos(em(o, 35.55, 0.9, z + 7.5, 90), 5.6)
	end
	local g = o:grupo("LuzDaPassagem")
	for _, z in { -14.6, 0.2, 15 } do
		PatioPecas.luz(g:enfeite("Lampada", 38.6, 39.8, 9.2, 9.5, z - 0.6, z + 0.6, World.betula), 16, 0.45)
	end
	PatioPecas.noite(g)
	em(o, 39.2, 8.6, -22.4):letreiro("ESTACIONAMENTO", 0, 0, 0, 6.6, 1.1, VERDE, World.quartzo)
end

local function doca(o: Kit.Obra)
	o:caixa("Doca", 14.6, 31.4, -1, 0.3, 30.5, 34, World.cinzaClaro)
	for _, x in { 19.6, 30.6 } do
		o:caixa("Batente", x - 0.4, x + 0.4, 0.3, 2.4, 33.2, 34, World.amarelo)
		o:enfeite("Batente", x - 0.42, x + 0.42, 1, 1.7, 33.1, 34.1, World.preto)
	end
	C.caminhao(em(o, 25, 0.03, 41.8, 180))
	C.palete(em(o, 16.8, 0.3, 32.3), 1, 2)
	-- faixa zebrada da carga
	for i = 0, 4 do
		local z = 35 + i * 2.6
		linha(o, 14.8, 19.4, z, z + 0.7, World.amarelo)
	end
	-- caçambas de lixo e bicicletário, atrás do mercado
	for i, cor in { VERDE, World.azul } do
		local x = -31.6 + (i - 1) * 5.4
		o:caixa("Cacamba", x - 2.2, x + 2.2, 0, 3.4, 31.4, 34.4, cor)
		o:enfeite("Cacamba", x - 2.3, x + 2.3, 3.4, 3.7, 31.2, 34.6, cor:Lerp(World.preto, 0.4))
	end
	gramado(o, -36, 13.6, 36, 47.4)
	for i, x in { -30, -19, -8, 4 } do
		Moveis.arvore(em(o, x, 0.3, 42.6, i * 50), 14 + i % 2 * 2, 7.6)
	end
	for _, x in { -24.5, -2 } do
		Moveis.canteiro(em(o, x, 0.3, 44.4), 6, 2.6, { World.amarelo, World.laranja, World.vermelho })
	end
	for i = 0, 5 do
		local x = -14 + i * 2.2
		o:enfeite("Bicicletario", x - 0.1, x + 0.1, 0, 2.6, 31.6, 31.8, World.pedra)
		o:enfeite("Bicicletario", x - 0.1, x + 0.1, 0, 2.6, 34, 34.2, World.pedra)
		o:enfeite("Bicicletario", x - 0.1, x + 0.1, 2.4, 2.6, 31.8, 34, World.pedra)
	end
end

local function carros(o: Kit.Obra)
	local a, b = PISTA[1], PISTA[2]
	-- pista de dentro, de uma rua à outra, e o corredor das vagas
	asfalto(o, -37, 89, a, b)
	asfalto(o, 14.6, 31, 34, a)
	asfalto(o, -36, 24.4, b, 128.4)
	asfalto(o, 45.4, 88, 29.6, a)
	entrada(em(o, -37, 0, (a + b) / 2, 90), 7, 9.4)
	entrada(em(o, 89, 0, (a + b) / 2, -90), 7, 12.4)
	for x = -26, 80, 12 do
		if math.abs(x + 6) > 12 and (x < 30 or x > 46) then
			linha(o, x - 2, x + 2, 54.8, 55.2, World.amarelo)
		end
	end
	for _, s in { { -31, 90 }, { 84, 90 } } do
		-- parada antes da calçada
		linha(o, s[1] - 0.4, s[1] + 0.4, a + 0.6, 54.4)
	end
	-- fileiras dos lados do corredor: frente das vagas para a cerca
	local function fileira(x: number, graus: number, n: number)
		for i = 0, n do
			local z = 65 + i * 10
			linha(o, x - 9, x + 9, z - 0.2, z + 0.2)
			if i < n then
				Estacionamento.vaga(em(o, x, 0, z + 5, graus), 0, 0, 1)
			end
		end
	end
	fileira(-26.6, -90, 6)
	fileira(15, 90, 6)
	for _, z in { 72, 92, 112 } do
		linha(o, -6, -5.6, z - 3, z + 3)
	end
	-- vagas da pista, atrás da Loja de Armas
	for i = 0, 4 do
		local x = 46 + i * 10
		linha(o, x - 0.2, x + 0.2, 30, 47.6)
		if i < 4 then
			Estacionamento.vaga(em(o, x + 5, 0, 39, 0), 0, 0, -1)
		end
	end
	-- vaga reservada, pintada de azul, ao lado da passagem
	o:enfeite("Reservada", 46.3, 55.7, 0.03, 0.06, 30, 47.6, World.azul)
	M.pintar(o, "PCD", 51, 0.07, 43, 6, 3, 180, World.azul, World.branco)
	-- faixa de pedestres da passagem ao caminho da Academia
	for i = 0, 5 do
		linha(o, 35.4 + i * 1.7, 36.3 + i * 1.7, a + 0.6, b - 0.6)
	end
end

local function verdes(o: Kit.Obra)
	-- caminho do lado da Academia até a praça de treino
	o:caixa("Piso", 24.4, 46, -0.9, 0.08, 62, 67, World.arenito:Lerp(World.cinzaClaro, 0.5), Mat.plaza)
	o:caixa("Piso", 24.4, 29, -0.9, 0.08, 67, SUL + 2, World.arenito:Lerp(World.cinzaClaro, 0.5), Mat.plaza)
	o:caixa("Piso", 34.5, 45.4, -0.9, 0.06, 34, PISTA[1], World.arenito:Lerp(World.cinzaClaro, 0.5), Mat.plaza)
	o:caixa("Piso", 44, 88, -0.9, 0.06, 27, 29.6, World.cinzaClaro, Mat.plaza)
	gramado(o, 31.2, 34.4, 34.4, 47.6)
	Moveis.arvore(em(o, 32.8, 0.3, 41, 20), 12, 4.6)
	gramado(o, 46.4, 88, 62.4, 66.8)
	for i, x in { 52, 64, 76, 85.6 } do
		Moveis.arvore(em(o, x, 0.3, 64.6, i * 33), 13, 5.4)
	end
	-- cerca-viva da Rua do Sul e do fundo
	Patio.beira(o, -36.4, 30.6, 47.4, true)
	Patio.beira(o, -36.4, 62.6, SUL, true)
	cerca(o, -37.9, -36.8, 63.4, SUL)
	cerca(o, -36.8, 23.6, SUL - 1.4, SUL)
	gramado(o, -36, 24.2, 128.6, SUL)
	for _, z in { 78, 100, 122 } do
		Moveis.poste(em(o, 24.9, 0.08, z), 11)
	end
	for _, z in { 66, 94, 120 } do
		Moveis.poste(em(o, -36.9, 0.3, z), 11)
	end
	for _, x in { 45.6, 66, 87.4 } do
		Moveis.poste(em(o, x, 0.06, 29), 11)
	end
	Moveis.poste(em(o, -14.4, 0.3, 46.4), 11)
	Moveis.poste(em(o, 14, 0, 47), 11)
	-- totens com o P, nas duas entradas
	for _, t in { { -37.6, 65.4, 90 }, { 89.6, 45.4, -90 } } do
		local p = em(o, t[1], 0, t[2], t[3])
		p:caixa("Totem", -2, 2, 0, 8, -0.3, 0.3, World.azul)
		p:letreiro("P", 0, 5.8, -0.3, 3.4, 3.4, World.azul, World.branco)
		p:letreiro("Clientes", 0, 2.8, -0.3, 3.6, 1.4, World.azul, World.branco)
	end
end

function Patio.construir(o: Kit.Obra)
	chao(o:grupo("Chao"))
	frente(o:grupo("Frente"))
	passagem(o:grupo("Passagem"))
	doca(o:grupo("Doca"))
	carros(o:grupo("Estacionamento"))
	verdes(o:grupo("Verdes"))
end

return Patio
