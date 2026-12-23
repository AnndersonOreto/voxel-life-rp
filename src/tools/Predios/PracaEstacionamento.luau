--!strict
-- Estacionamento da praça central (VOX-29): dois pátios iguais ao norte da praça, com entrada
-- pela Rua Norte, ilhas com árvores, caminho de pedestres no meio e as cabines de retirada de
-- veículos. Coordenadas da praça: z positivo = norte, x positivo = oeste.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.PracaPecas)
local Estacionamento = require(script.Parent.Estacionamento)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em, lados = P.em, P.lados

local Patio = {}

Patio.Z0, Patio.Z1 = 38, 96.2 -- da calçada de trás do palco até a calçada da Rua Norte
Patio.ENTRADA = 44 -- |x| do meio das entradas

local MEIO = 7 -- meia largura do caminho de pedestres
local FORA = 117.5
local CORREDOR = { 56, 77 }
local FIM_B = 95 -- fim da fileira do norte
local CANTO = { 106, 84 } -- a esquina arredondada fica com um jardim daqui para fora
local BLOCOS_A = { { 18, 3 }, { 52, 3 }, { 86, 3 } } -- x da primeira linha, vagas
local BLOCOS_B = { { 14, 2 }, { 55, 5 } }

-- Beira do lote por z. Só a esquina noroeste (Rua Oeste) é arredondada; a nordeste é reta.
local function beira(s: number, z: number): number
	if s < 0 then
		return 119.7
	end
	local curva = { { 84, 119.3 }, { 88.2, 118.4 }, { 91.2, 116.4 }, { 93.2, 114.4 }, { 95.2, 111 }, { 96.6, 107.4 } }
	for i = 1, #curva - 1 do
		local a, b = curva[i], curva[i + 1]
		if z <= b[1] then
			return a[2] + (b[2] - a[2]) * math.max(0, z - a[1]) / (b[1] - a[1])
		end
	end
	return curva[#curva][2]
end

-- Ilha plantada: meio-fio, terra e forração.
local function ilha(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number, i: number)
	local a, b = math.min(x0, x1), math.max(x0, x1)
	PatioPecas.gramado(o, a, b, z0, z1)
	Moveis.arvore(em(o, (a + b) / 2, 0.3, (z0 + z1) / 2, i * 37), 13 + i % 3 * 1.2, 6.4)
end

-- Cabine de retirada de veículos (7 x 7), de frente para -Z.
local function cabine(o: Kit.Obra)
	o:caixa("Piso", -4, 4, -0.6, 0.12, -4, 4, World.cinzaClaro)
	for _, s in { -1, 1 } do
		local a, b = lados(s, 3.1, 3.5)
		o:caixa("Parede", a, b, 0.12, 9, -3.5, 3.5, World.quartzo)
	end
	o:caixa("Parede", -3.1, 3.1, 0.12, 9, 3.1, 3.5, World.quartzo)
	o:caixa("Parede", -3.1, 3.1, 0.12, 3.4, -3.5, -3.1, World.azul)
	o:vidro(-3.1, 3.1, 3.7, 9, -3.4, -3.2)
	o:caixa("Tampo", -3.5, 3.5, 3.4, 3.7, -4.1, -3, World.quartzo)
	o:caixa("Cobertura", -4.6, 4.6, 9, 9.6, -5.4, 4.2, C.GRAFITE)
	o:letreiro("GARAGEM", 0, 10.7, -4.4, 7.4, 1.8, World.azul, World.branco)
	-- painel de chaves e tela
	o:enfeite("PainelDeChaves", -2.6, 2.6, 4.4, 7.6, 2.95, 3.1, World.abeto)
	for i = 0, 11 do
		local x, y = -2.2 + i % 6 * 0.88, 6.6 - math.floor(i / 6) * 1.3
		o:enfeite("Chave", x - 0.1, x + 0.1, y - 0.5, y, 2.85, 2.95, if i % 3 == 0 then World.latao else World.cinza)
	end
	o:enfeite("Tela", 0.8, 2.6, 3.7, 5, -3.05, -2.9, World.ciano, Mat.light)
	o:luminaria(0, 9, 0, 3, 0.5, 12, 0.3)
	o:ponto("retirada_de_veiculo", 0, 3, -6.2, 180)
end

local function patio(o: Kit.Obra, s: number)
	local linha = PatioPecas.linha
	local function L(a: number, b: number, z0: number, z1: number, cor: Color3?)
		local x0, x1 = lados(s, a, b)
		linha(o, x0, x1, z0, z1, cor)
	end
	-- asfalto, sem passar por cima da calçada na esquina
	local a, b = lados(s, MEIO, FORA)
	PatioPecas.asfalto(o, a, b, Patio.Z0, CANTO[2])
	a, b = lados(s, MEIO, CANTO[1])
	PatioPecas.asfalto(o, a, b, CANTO[2], Patio.Z1)

	-- fileira A, de costas para a praça
	for bloco, t in BLOCOS_A do
		for i = 0, t[2] do
			local xl = t[1] + i * 10
			L(xl - 0.2, xl + 0.2, Patio.Z0 + 0.6, CORREDOR[1])
			if i < t[2] then
				local x = s * (xl + 5)
				if bloco == 1 and i == 0 then
					o:enfeite("Reservada", x - 4.8, x + 4.8, 0.03, 0.05, Patio.Z0 + 0.6, CORREDOR[1], World.azul)
					M.pintar(o, "PCD", x, 0.06, 47, 6, 3.4, 180, World.azul, World.branco)
					o:caixa("Batente", x - 3, x + 3, 0, 0.5, 40, 40.7, World.amarelo)
					o:ponto("vaga_reservada", x, 1, 47, 0)
				else
					Estacionamento.vaga(o, x, 47, -1)
				end
			end
		end
	end
	for i, x in { 48.2, 82.2 } do
		ilha(o, s * x, s * (x + 3.6), Patio.Z0 + 0.4, CORREDOR[1], i + 2 + s)
	end
	-- fileira B, de costas para a Rua Norte
	for _, t in BLOCOS_B do
		for i = 0, t[2] do
			local xl = t[1] + i * 10
			L(xl - 0.2, xl + 0.2, CORREDOR[2], FIM_B)
			if i < t[2] then
				Estacionamento.vaga(o, s * (xl + 5), 86, 1)
			end
		end
	end
	ilha(o, s * (MEIO + 0.4), s * 13.6, CORREDOR[2], FIM_B, 4 + s)
	-- jardim da esquina, em tiras que seguem a curva
	local z = CANTO[2]
	while z < Patio.Z1 - 0.1 do
		local fim = math.min(z + 1, Patio.Z1)
		local x0, x1 = lados(s, CANTO[1], beira(s, fim))
		o:caixa("Meio-fio", x0, x1, -0.6, 0.3, z, fim, World.cinzaClaro)
		x0, x1 = lados(s, CANTO[1] + 0.4, beira(s, fim) - 0.5)
		o:enfeite("Gramado", x0, x1, 0, 0.42, z, fim, World.lima, Enum.Material.Grass)
		z = fim
	end
	Moveis.arvore(em(o, s * 110.6, 0.3, 88.4, 20), 14, 7)

	-- cabine e o jardim atrás dela
	cabine(em(o, s * 12.6, 0, 43.6))
	ilha(o, s * (MEIO + 0.4), s * 17.6, 48.6, CORREDOR[1], 6 + s)

	-- corredor: linha do meio, setas pintadas e a entrada
	for i = 0, 8 do
		local x = 18 + i * 11
		if math.abs(x + 2.5 - Patio.ENTRADA) > 11 then
			L(x, x + 5, 66.35, 66.65)
		end
	end
	local e = s * Patio.ENTRADA
	linha(o, e - 0.2, e + 0.2, 79, 94, World.amarelo)
	M.pintar(o, "SAÍDA", e - 4.4, 0.05, 84, 6.4, 2.6, 180, World.cinza, World.branco)
	M.pintar(o, "ENTRADA", e + 4.4, 0.05, 88, 7.4, 2.4, 0, World.cinza, World.branco)
	PatioPecas.entrada(em(o, e, 0, 92.4, 180), 8, 12.3)
	-- placa da entrada
	local t = em(o, s * 54.4, 0, 95.6, 180)
	t:caixa("Totem", -1.2, 1.2, 0, 8, -0.3, 0.3, World.azul)
	t:letreiro("P", 0, 5.9, -0.3, 2.3, 2.6, World.azul, World.branco)
	t:letreiro("Praça", 0, 3.4, -0.3, 2.3, 1.2, World.azul, World.branco)

	-- cerca-viva para a Rua Norte e nas divisas
	for _, r in { { 14, 34.4 }, { 56.2, 105.6 } } do
		a, b = lados(s, r[1], r[2])
		PatioPecas.cerca(o, a, b, FIM_B, Patio.Z1 - 0.1)
	end
	a, b = lados(s, FORA, 119.7)
	o:caixa("Meio-fio", a, b, -1, 0.25, Patio.Z0, CANTO[2], World.cinzaClaro)
	a, b = lados(s, FORA + 0.3, 119.3)
	PatioPecas.cerca(o, a, b, Patio.Z0 + 0.6, CANTO[2])
	for _, p in { { 50, 41.4 }, { 84, 41.4 }, { 10.4, 79.4 }, { 105.6, 78.4 } } do
		Moveis.poste(em(o, s * p[1], 0.2, p[2]), 12)
	end
end

function Patio.construir(o: Kit.Obra)
	for _, s in { -1, 1 } do
		patio(o:grupo(if s == 1 then "PatioOeste" else "PatioLeste"), s)
	end
	-- caminho do meio, com a faixa no corredor dos carros
	local c = o:grupo("CaminhoDoMeio")
	for _, r in { { Patio.Z0, CORREDOR[1] }, { CORREDOR[2], Patio.Z1 } } do
		c:caixa("Piso", -MEIO, MEIO, -0.9, 0.06, r[1], r[2], World.quartzo, Mat.plaza)
	end
	PatioPecas.asfalto(c, -MEIO, MEIO, CORREDOR[1], CORREDOR[2])
	for i = 0, 6 do
		local z = CORREDOR[1] + 0.8 + i * 2.9
		PatioPecas.linha(c, -4.5, 4.5, z, z + 1.6)
	end
end

return Patio
