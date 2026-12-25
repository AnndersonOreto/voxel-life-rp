--!strict
-- Estacionamento do Aeroporto (VOX-33), ao lado do Terminal: 19 vagas em duas fileiras, com
-- árvores entre elas e calçada coberta até a porta do saguão.
-- Coordenadas: z = 0 na beira do lote (a avenida em -Z); y = 0 na calçada; o Terminal fica em +x.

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
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em

local S = {}

S.LARGURA = 128
S.FUNDO = 66
S.CENTRO = Vector3.new(-72, 13.2, 977)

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
	PatioPecas.asfalto(g, -62, 56, 1, 59)
	PatioPecas.asfalto(g, -14, 14, 0, 1)
	PatioPecas.entrada(em(g, 0, 0, 0), 14, 16.5)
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
	for _, x in { -51, -41, -31, -21, 21, 31, 41 } do
		vaga(x, 21, 180)
	end
	for i = 0, 10 do
		if i ~= 5 then
			vaga(-53 + i * 10, 40, 0)
		end
	end
	-- ilhas com árvores
	local s = Random.new(8)
	local function ilha(x0: number, x1: number, z0: number, z1: number)
		PatioPecas.gramado(g, x0, x1, z0, z1)
	end
	ilha(-62, -56.4, 1, 21)
	ilha(46.4, 56, 1, 21)
	ilha(-7.6, 1.6, 40, 58)
	ilha(-62, 56, 59, 65.4)
	-- a frente, até a calçada
	ilha(-64, -14.4, -2.4, 1)
	ilha(14.4, 56, -2.4, 1)
	for i, q in { { -59, 11 }, { 51, 8 }, { 51, 16 }, { -3, 45 }, { -3, 53 } } do
		B.coqueiro(em(g, q[1], 0.4, q[2], i * 70), 14 + i % 3 * 2, 1.6)
	end
	for i = 0, 10 do
		MataPecas.arbusto(em(g, -57 + i * 11, 0.3, 62, i * 40), s:NextNumber(1.4, 2.4), s)
	end
	-- setas e faixa de pedestres
	for _, q in { { -34, -1 }, { 30, 1 } } do
		local x, d = q[1], q[2]
		PatioPecas.linha(g, x - 3, x + 3, 30.6, 31.2)
		for k = 0, 3 do
			PatioPecas.linha(
				g,
				x + d * (3.2 + k * 0.5) - 0.25,
				x + d * (3.2 + k * 0.5) + 0.25,
				30.9 - 1.2 + k * 0.4,
				30.9 + 1.2 - k * 0.4
			)
		end
	end
	-- calçada coberta até a frente do Terminal
	local k = o:grupo("Passagem")
	k:caixa("Calcada", 56, 64, -1.4, 0.3, -2.4, 59, World.cinzaClaro:Lerp(World.quartzo, 0.5), Mat.sidewalk)
	k:caixa("Calcada", 64, 68, -1.4, 0.3, 6.6, 16, World.cinzaClaro:Lerp(World.quartzo, 0.5), Mat.sidewalk)
	k:caixa("Cobertura", 57, 64.6, 10, 10.4, 8, 58, A.BRANCO)
	k:enfeite("Testeira", 56.8, 57.2, 9.8, 10.6, 8, 58, A.AZUL)
	for z = 10, 56, 11.5 do
		k:caixa("Pilar", 62.6, 63.2, 0.3, 10, z - 0.3, z + 0.3, A.METAL)
		k:barra("Braco", Vector3.new(62.9, 7, z), Vector3.new(58, 9.9, z), 0.3, 0.3, A.METAL)
		local l = k:enfeite("Lampada", 59.4, 61, 9.85, 10, z + 4.6, z + 6.6, World.quartzo)
		PatioPecas.luz(l, 18, 0.35)
	end
	for i = 0, 2 do
		M.carrinhoDeMalas(em(k, 62, 0.3, 30 + i * 3, 90))
	end
	PatioPecas.noite(k)
	for _, q in { { -40, 60.4 }, { 14, 60.4 } } do
		I.poste(em(g, q[1], 0.3, q[2]), 17, false)
	end
	I.poste(em(g, -59, 0.3, 4, 180), 17, false)
	-- cerca entre as vagas e o gramado da pista
	I.alambrado(o, Vector3.new(-64, 0, 0), Vector3.new(-64, 0, 65.6), 9)
	I.alambrado(o, Vector3.new(-64, 0, 65.6), Vector3.new(64, 0, 65.6), 9)
end

S.INICIO = Vector3.new(0, 0, 3)
S.LIMITES = { -64, 68, 0, 65 }
function S.alvos(): { [string]: Vector3 }
	return {
		vagas_do_fundo = Vector3.new(27, 0, 38),
		vagas_da_ponta = Vector3.new(-51, 0, 31),
		passagem = Vector3.new(60, 0.3, 40),
		terminal = Vector3.new(66, 0.3, 12),
	}
end

function S.planta(): any
	return { construir = S.construir, altura = S.CENTRO.Y }
end

return S
