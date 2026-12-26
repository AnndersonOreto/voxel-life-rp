--!strict
-- Estacionamento do Aeroporto (VOX-33), dentro da volta de mão única: 20 vagas em duas fileiras,
-- com árvores nas pontas, calçada coberta e a faixa de pedestres até a porta do Terminal.
-- Coordenadas: z = 0 na beira do lote (a rua em -Z, ao sul); y = 0 na calçada; o Terminal fica
-- em -x, do outro lado da rua.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local A = require(script.Parent.AeroportoPecas)
local B = require(script.Parent.PraiaPecas)
local Carros = require(script.Parent.CarrosPecas)
local I = require(script.Parent.IndustriaPecas)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local MataPecas = require(script.Parent.MataPecas)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em

local S = {}

S.LARGURA = 140
S.FUNDO = 66
S.CENTRO = Vector3.new(-170, 13.2, 841)
S.RUA = { -105, -81 } -- x do asfalto entre o estacionamento e o Terminal

-- vagas com carro parado: número -> modelo e cor
local CARROS: { [number]: { any } } = {
	[2] = { "pixel", World.azulClaro },
	[5] = { "serrano", World.branco },
	[8] = { "aurora", World.vermelho },
	[12] = { "rancho", World.cinza },
	[13] = { "imperador", World.preto },
	[17] = { "pixel", World.amarelo },
}

function S.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -S.FUNDO / 2))
	local g = o:grupo("Estacionamento")
	PatioPecas.asfalto(g, -61, 64, 1, 59)
	PatioPecas.asfalto(g, -14, 14, 0, 1)
	PatioPecas.entrada(em(g, 0, 0, 0), 14, 14.5)
	local n, livre = 0, 0
	local function vaga(x: number, z: number, graus: number)
		n += 1
		local q = em(g, x, 0, z, graus)
		I.vaga(q, 5, 18, World.branco)
		local c = CARROS[n]
		if c then
			Carros.carro(em(q, 0, 0.03, 8, 180), c[1], c[2])
		else
			livre += 1
			q:ponto("vaga", 0, 3, 8, 180):SetAttribute("numero", livre)
		end
	end
	for _, x in { -52, -42, -32, -22, 22, 32, 42, 52 } do
		vaga(x, 21, 180)
	end
	for i = 0, 11 do
		vaga(-55 + i * 10, 40, 0)
	end
	-- canteiros com árvores
	local s = Random.new(8)
	local function ilha(x0: number, x1: number, z0: number, z1: number)
		PatioPecas.gramado(g, x0, x1, z0, z1)
	end
	ilha(-61, -57.4, 1, 21)
	ilha(57.4, 64, 1, 21)
	ilha(60.4, 64, 40, 59)
	ilha(-61, 69, 59, 65.4)
	ilha(64, 69, 1, 59)
	-- a frente, até a calçada
	ilha(-70, -14.4, -5.6, 1)
	ilha(14.4, 69, -5.6, 1)
	for i, q in { { 66.5, 8 }, { 66.5, 24 }, { 66.5, 44 }, { 61, 14 }, { -40, -2.6 }, { 36, -2.6 } } do
		B.coqueiro(em(g, q[1], 0.4, q[2], i * 70), 14 + i % 3 * 2, 1.6)
	end
	for i = 0, 11 do
		MataPecas.arbusto(em(g, -57 + i * 11, 0.3, 62, i * 40), s:NextNumber(1.4, 2.4), s)
	end
	-- setas
	for _, q in { { -34, -1 }, { 34, 1 } } do
		local x, d = q[1], q[2]
		PatioPecas.linha(g, x - 3, x + 3, 30.6, 31.2)
		for k = 0, 3 do
			local xk = x + d * (3.2 + k * 0.5)
			PatioPecas.linha(g, xk - 0.25, xk + 0.25, 29.7 + k * 0.4, 32.1 - k * 0.4)
		end
	end
	-- calçada coberta e, no meio dela, a saída para a faixa de pedestres
	local k = o:grupo("Passagem")
	local piso = World.cinzaClaro:Lerp(World.quartzo, 0.5)
	k:caixa("Calcada", -69, -61, -1.4, 0.3, 1, 59, piso, Mat.sidewalk)
	k:caixa("Calcada", -73.2, -69, -1.4, 0.15, 25, 35, piso, Mat.sidewalk)
	for _, q in { { 1, 25 }, { 35, 65.4 } } do
		ilha(-73, -69.2, q[1], q[2])
	end
	k:caixa("Cobertura", -69.6, -62, 10, 10.4, 4, 58, A.BRANCO)
	k:enfeite("Testeira", -62.2, -61.8, 9.8, 10.6, 4, 58, A.AZUL)
	for i = 0, 4 do
		local z = 7 + i * 12
		k:caixa("Pilar", -68.2, -67.6, 0.3, 10, z - 0.3, z + 0.3, A.METAL)
		k:barra("Braco", Vector3.new(-67.9, 7, z), Vector3.new(-63, 9.9, z), 0.3, 0.3, A.METAL)
		if i < 4 then
			local l = k:enfeite("Lampada", -66, -64.4, 9.85, 10, z + 5, z + 7, World.quartzo)
			PatioPecas.luz(l, 18, 0.35)
		end
	end
	for i = 0, 2 do
		M.carrinhoDeMalas(em(k, -66.4, 0.3, 42 + i * 3, 90))
	end
	PatioPecas.noite(k)
	-- as listras no asfalto da rua (mais baixo que a calçada), até a porta do Terminal
	for x = S.RUA[1] + 0.8, S.RUA[2] - 2, 3.2 do
		o:enfeite("FaixaDePedestre", x, x + 1.6, -0.62, -0.5, 25.6, 34.4, World.branco)
	end
	for _, q in { { S.RUA[1], 180 }, { S.RUA[2], 0 } } do -- guias rebaixadas
		local f = em(o, q[1], -0.3, 30, q[2])
		Pecas.cunha(
			f.pai,
			"GuiaRebaixada",
			Vector3.new(8.8, 0.6, 2),
			f.cf * CFrame.Angles(0, math.pi / 2, 0) * CFrame.new(0, 0, -1),
			piso,
			Mat.sidewalk,
			true
		)
	end
	for _, q in { { -40, 60.4 }, { 14, 60.4 } } do
		I.poste(em(g, q[1], 0.3, q[2]), 17, false)
	end
	I.poste(em(g, 61, 0.3, 4, 180), 17, false)
end

S.INICIO = Vector3.new(0, 0, 3)
S.LIMITES = { -73, 64, 0, 65 }
function S.alvos(): { [string]: Vector3 }
	return {
		vagas_do_fundo = Vector3.new(-30, 0, 38),
		vagas_da_ponta = Vector3.new(50, 0, 31),
		passagem = Vector3.new(-66, 0.3, 38),
		faixa_de_pedestres = Vector3.new(-71, 0.15, 30),
	}
end

function S.planta(): any
	return { construir = S.construir, altura = S.CENTRO.Y }
end

return S
