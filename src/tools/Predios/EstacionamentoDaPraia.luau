--!strict
-- Estacionamento da praia (VOX-27): duas fileiras de vagas com coqueiros no meio delas, bicicletas
-- e pranchas na entrada. Coordenadas: z = 0 na beira do lote (a rua em -Z), +z para os fundos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local B = require(script.Parent.PraiaPecas)
local Estacionamento = require(script.Parent.Estacionamento)
local Kit = require(script.Parent.Kit)
local MataPecas = require(script.Parent.MataPecas)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local U = require(script.Parent.UrbanoPecas)

local World = Style.World
local em = P.em

local Patio = {}

Patio.LARGURA = 176
Patio.FUNDO = 66
Patio.CALCADA = 12

local MEIA = 9 -- meia largura da entrada
local VAGA = 10

local function ilha(o: Kit.Obra, x: number, z0: number, z1: number, s: Random)
	o:caixa("Meio-fio", x - 4.6, x + 4.6, -1, 0.5, z0, z1, World.cinzaClaro)
	o:enfeite("Areia", x - 4.2, x + 4.2, 0.4, 0.6, z0 + 0.4, z1 - 0.4, World.arenito, Enum.Material.Sand)
	local m = (z0 + z1) / 2
	B.coqueiro(em(o, x, 0.4, m), s:NextNumber(17, 23), s:NextNumber(-3, 3))
	for _, k in { -5, 5 } do
		MataPecas.capim(em(o, x + s:NextNumber(-2, 2), 0.5, m + k), s:NextNumber(1.6, 2.6), s)
	end
	B.concha(em(o, x + 2.4, 0.6, m + 3), s:NextInteger(1, 4))
end

function Patio.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -Patio.FUNDO / 2))
	local s = Random.new(66)
	local m = Patio.LARGURA / 2
	o:caixa("Asfalto", -m, m, -4, 0.03, 0, Patio.FUNDO, World.cinza, Style.Material.street)
	PatioPecas.entrada(o, MEIA, Patio.CALCADA)
	for _, k in { -1, 1 } do
		local a, b = P.lados(k, MEIA, m)
		o:caixa("Calcada", a, b, -3, 0, -6.5, 0, World.cinzaClaro, Style.Material.sidewalk)
	end
	-- fileira do fundo: 15 vagas e duas ilhas
	for i = 0, 16 do
		local x = -80 + i * VAGA
		if i == 5 or i == 11 then
			ilha(o, x, 47, 64, s)
		else
			Estacionamento.vaga(o, x, 55, 1)
		end
		PatioPecas.linha(o, x - 5.2, x - 4.8, 46, 64)
	end
	PatioPecas.linha(o, 84.8, 85.2, 46, 64)
	-- fileira da frente: 6 de cada lado da entrada
	for _, k in { -1, 1 } do
		for i = 0, 6 do
			local x = k * (MEIA + 5.8 + i * VAGA)
			if i == 3 then
				ilha(o, x, 2, 19, s)
			else
				Estacionamento.vaga(o, x, 11, -1)
			end
			PatioPecas.linha(o, x - 5.2, x - 4.8, 2, 20)
			PatioPecas.linha(o, x + 4.8, x + 5.2, 2, 20)
		end
		B.lampiao(em(o, k * 44.8, 0.3, 20.4, 180), 12)
		-- canto da frente: bicicletas de um lado, pranchas do outro
		local c = em(o, k * 82.4, 0, 11)
		c:caixa("Meio-fio", -5, 5, -1, 0.4, -9, 9, World.cinzaClaro)
		c:enfeite("Deque", -4.7, 4.7, 0.4, 0.46, -8.7, 8.7, B.DEQUE, Style.Material.boardwalk)
		if k == 1 then
			U.bicicletario(em(c, 0, 0.46, 0, 90), 6, { World.vermelho, World.azul, World.amarelo, World.lima })
		else
			B.pranchas(em(c, 0, 0.46, 2), 4, 2)
		end
	end
	-- setas do corredor
	for _, x in { -50, 50 } do
		PatioPecas.linha(o, x - 4, x + 4, 32.7, 33.3)
		local g = em(o, x + (if x > 0 then 4 else -4), 0, 33, if x > 0 then -90 else 90)
		for _, k in { -1, 1 } do
			g:barra("Linha", Vector3.new(0, 0.05, -0.6), Vector3.new(k * 1.6, 0.05, 1.4), 0.5, 0.04, World.branco)
		end
	end
	for _, x in { -30, 30 } do
		B.lampiao(em(o, x, 0, 64.6), 12)
	end
	-- cerca baixa de madeira nos fundos e dos lados
	for _, q in
		{
			{ Vector3.new(-m + 0.5, 0, 65.5), Vector3.new(m - 0.5, 0, 65.5) },
			{ Vector3.new(-m + 0.5, 0, 1), Vector3.new(-m + 0.5, 0, 65.5) },
			{ Vector3.new(m - 0.5, 0, 1), Vector3.new(m - 0.5, 0, 65.5) },
		}
	do
		B.cerca(o, q[1], q[2])
	end
end

return Patio
