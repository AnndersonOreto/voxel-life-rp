--!strict
-- Estacionamento do canto do spawn (VOX-29): na diagonal, virado para as ruas. Os carros
-- entram pela rua da Agência, passam entre duas fileiras e saem pela Rua Norte.
--
-- A obra vem com a origem no meio da diagonal: x corre da rua da Agência (negativo) para a
-- Rua Norte (positivo); -Z aponta para a esquina e +Z para o calçadão do spawn.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.PracaPecas)
local Estacionamento = require(script.Parent.Estacionamento)
local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em

local Patio = {}

-- Pontas da diagonal, em coordenadas da praça (x, z).
Patio.A = Vector3.new(119.25, 0, 16.3) -- na rua da Agência
Patio.B = Vector3.new(10, 0, 96.2) -- na Rua Norte
local MEIO = (Patio.A + Patio.B) / 2
Patio.GRAUS = math.deg(math.atan2(-(Patio.A.Z - Patio.B.Z), Patio.A.X - Patio.B.X)) + 180
Patio.MEIO = MEIO

local FILEIRA_A = { x = -53, n = 9, reservada = 6 } -- de costas para o calçadão
local FILEIRA_B = { x = -27.2, n = 2 } -- na esquina
local FAIXA = { 19, 37 } -- corredor dos carros (distância da diagonal)

-- Beira das ruas em volta da esquina arredondada (x, z da praça).
local BEIRA = {
	{ 119.25, 84 },
	{ 118.3, 87.4 },
	{ 116.4, 91 },
	{ 113.8, 93.5 },
	{ 110.4, 95.4 },
	{ 106.2, 96.2 },
	{ 10, 96.2 },
}

-- Jardim em pontas (lista de triângulos): guia de granito e forração baixa, para não tapar a
-- vista da Agência e da estação.
local function jardim(o: Kit.Obra, pontos: { { number } })
	local cx, cz = 0, 0
	for _, p in pontos do
		cx += p[1] / #pontos
		cz += p[2] / #pontos
	end
	local function leque(nome: string, encolhe: number, y: number, cor: Color3, mat: Enum.Material)
		local function v(p: { number }): Vector3
			local d = Vector3.new(cx - p[1], 0, cz - p[2])
			return o.cf:PointToWorldSpace(Vector3.new(p[1], y, p[2]) + d.Unit * math.min(encolhe, d.Magnitude / 2))
		end
		for i = 2, #pontos - 1 do
			Pecas.triangulo(o.pai, nome, v(pontos[1]), v(pontos[i]), v(pontos[i + 1]), 0.9, cor, mat)
		end
	end
	leque("Meio-fio", 0, 0.3, C.GRANITO, Mat.built)
	leque("Gramado", 0.9, 0.42, World.lima, Enum.Material.Grass)
	C.hortensia(em(o, cx, 0.8, cz, 20), 5)
	C.hortensia(em(o, cx + 2.6, 0.8, cz + 0.8, 50), 9)
end

function Patio.construir(praca: Kit.Obra)
	-- asfalto, em leque a partir da ponta A
	local function v(x: number, z: number): Vector3
		return praca.cf:PointToWorldSpace(Vector3.new(x, 0.03, z))
	end
	local asfalto = praca:grupo("Asfalto")
	for i = 1, #BEIRA - 1 do
		local a, b = BEIRA[i], BEIRA[i + 1]
		Pecas.triangulo(
			asfalto.pai,
			"Asfalto",
			v(Patio.A.X, Patio.A.Z),
			v(a[1], a[2]),
			v(b[1], b[2]),
			1,
			World.cinza,
			Mat.street
		)
	end
	PatioPecas.entrada(em(praca, 115.4, 0, 50.7, -90), 10, 12.3)
	PatioPecas.entrada(em(praca, 49.4, 0, 92.4, 180), 6.2, 12.3)

	local o = em(praca, MEIO.X, 0, MEIO.Z, Patio.GRAUS)
	local linha = PatioPecas.linha
	for i = 0, FILEIRA_A.n do
		local x = FILEIRA_A.x + i * 10
		linha(o, x - 0.2, x + 0.2, -FAIXA[1], -1)
		if i < FILEIRA_A.n then
			if i == FILEIRA_A.reservada then
				o:enfeite("Reservada", x + 0.2, x + 9.8, 0.03, 0.06, -FAIXA[1], -1, World.azul)
				o:caixa("Batente", x + 2, x + 8, 0, 0.5, -3, -2.3, World.amarelo)
				o:ponto("vaga_reservada", x + 5, 1, -10, 180)
			else
				Estacionamento.vaga(o, x + 5, -10, 1)
			end
		end
	end
	for i = 0, FILEIRA_B.n do
		local x = FILEIRA_B.x + i * 10
		linha(o, x - 0.2, x + 0.2, -FAIXA[2] - 16.5, -FAIXA[2])
		if i < FILEIRA_B.n then
			Estacionamento.vaga(o, x + 5, -FAIXA[2] - 8, -1)
		end
	end
	-- setas do corredor, no sentido da Rua Norte
	for _, x in { -30, 0 } do
		linha(o, x - 3, x + 2, -28.2, -27.8)
		for _, s in { -1, 1 } do
			local p = o:enfeite("Linha", -1.6, 1.6, 0.03, 0.07, -0.2, 0.2, World.branco)
			p.CFrame = o.cf * CFrame.new(x + 1, 0.05, -28 + s * 0.95) * CFrame.Angles(0, math.rad(s * 40), 0)
		end
	end

	-- jardins nas pontas
	local j = o:grupo("Jardins")
	jardim(j, { { -53.8, -1 }, { -65.8, -1 }, { -53.8, -18 } })
	jardim(j, { { 37.8, -1 }, { 64.8, -1 }, { 41.6, -18 }, { 37.8, -18 } })
	jardim(j, { { -28, -38 }, { -38.8, -38 }, { -28, -52.4 } })
	jardim(j, { { -6.4, -38 }, { 13.8, -38 }, { -6.4, -52.6 } })

	-- beira do calçadão: guia baixa e balizadores
	local x = -52
	while x <= 38 do
		C.balizador(em(o, x, 0, 0.9))
		x += 6
	end
	C.totem(em(o, 26, 0, 3.2, 180))
	C.totem(em(o, 32, 0, 3.2, 180))
end

return Patio
