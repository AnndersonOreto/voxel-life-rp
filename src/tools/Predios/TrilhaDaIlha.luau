--!strict
-- A trilha de terra da ilha do aeroporto (VOX-33, pedido de 25/12): como um caminho que os
-- motoqueiros abriram por fora da cerca. Sai da ponte de madeira que vem do Residencial, dá a
-- volta pelo norte da ilha e entra na rua do aeroporto. É estreita e sinuosa de propósito, para
-- ninguém fugir por ela em alta velocidade.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local B = require(script.Parent.PraiaPecas)
local C = require(script.Parent.PracaPecas)
local Kit = require(script.Parent.Kit)
local MataPecas = require(script.Parent.MataPecas)
local P = require(script.Parent.PrefeituraPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local TrilhaPecas = require(script.Parent.TrilhaPecas)

local World = Style.World
local em = P.em

local T = {}

T.MEIA = 4.2 -- meia largura da terra batida
T.LIVRE = 5 -- nada sólido mais perto do meio do que isso
-- Da ponta da ponte de madeira até a calçada da Saída do Aeroporto.
T.PONTOS = {
	{ 783, 788 },
	{ 768, 790 },
	{ 750, 776 },
	{ 741, 757 },
	{ 725, 747 },
	{ 712, 731 },
	{ 703, 713 },
	{ 686, 706 },
	{ 666, 713 },
	{ 647, 705 },
	{ 631, 690 },
	{ 610, 697 },
	{ 590, 692 },
	{ 577, 674 },
	{ 556, 670 },
	{ 541, 653 },
	{ 520, 653 },
	{ 502, 637 },
	{ 479, 645 },
	{ 456, 631 },
	{ 433, 639 },
	{ 410, 626 },
	{ 389, 641 },
	{ 366, 639 },
	{ 352, 656 },
	{ 329, 656 },
	{ 312, 673 },
	{ 288, 672 },
	{ 270, 691 },
	{ 247, 691 },
	{ 228, 708 },
	{ 205, 708 },
	{ 184, 719 },
	{ 158, 715 },
	{ 134, 720 },
	{ 108, 715 },
	{ 82, 720 },
	{ 55, 712 },
	{ 30, 718 },
	{ 5, 709 },
	{ -20, 714 },
	{ -42, 701 },
	{ -66, 704 },
	{ -84, 716 },
	{ -101, 713 },
	{ -112, 716 },
	{ -114, 722 },
}

function T.caminho(): { Vector3 }
	return TrilhaPecas.caminho(T.PONTOS)
end

-- `livre(x, z, r)`: dá para plantar ali? `solo(x, z)`: altura do chão no mundo.
function T.construir(modelo: Instance, livre: (number, number, number) -> boolean, solo: (number, number) -> number)
	local raiz = Kit.nova(modelo, CFrame.identity)
	local s = Random.new(2512)
	local pontos = T.caminho()
	local g = raiz
	for i = 4, #pontos - 4 do
		if i % 40 == 4 then
			g = raiz:grupo("Trilha") -- em pedaços, para o mapa carregar aos poucos
		end
		local p = pontos[i]
		local d = (pontos[i + 1] - pontos[i - 1]).Unit
		local n = Vector3.new(d.Z, 0, -d.X)
		local function planta(lado: number, longe: number, raio: number, f: (Kit.Obra) -> ())
			local q = p + n * lado * longe
			if TrilhaPecas.longe(pontos, q.X, q.Z) > T.LIVRE + raio * 0.5 and livre(q.X, q.Z, raio) then
				f(em(g, q.X, solo(q.X, q.Z) - 0.15, q.Z, i * 53))
			end
		end
		local lado = if i % 2 == 0 then 1 else -1
		-- moitas e mato fecham a beira; as árvores ficam logo atrás
		if i % 3 == 0 then
			planta(lado, s:NextNumber(6, 8), 1.6, function(o)
				MataPecas.arbusto(o, s:NextNumber(1.3, 2.4), s)
			end)
		elseif i % 3 == 1 then
			planta(lado, s:NextNumber(5, 7), 0.6, function(o)
				MataPecas.capim(o, s:NextNumber(1.6, 3), s)
			end)
		end
		if i % 7 == 2 then
			planta(-lado, s:NextNumber(5, 6.4), 0.6, function(o)
				MataPecas.flores(o, s)
			end)
		elseif i % 7 == 5 then
			planta(-lado, s:NextNumber(5, 6), 0.6, function(o)
				MataPecas.pedrinha(o, s:NextNumber(0.6, 1.4), s)
			end)
		end
		if i % 5 == 0 then
			planta(if i % 10 == 0 then 1 else -1, s:NextNumber(8, 11), 2.4, function(o)
				local sorte = s:NextNumber()
				if sorte < 0.45 then
					MataPecas.arvore(o, s:NextNumber(12, 18), s:NextNumber(7, 10), s)
				elseif sorte < 0.8 then
					C.frondosa(
						o,
						s:NextNumber(10, 15),
						s:NextNumber(7, 10),
						World.folha:Lerp(World.verde, s:NextNumber())
					)
				else
					B.coqueiro(o, s:NextNumber(12, 18), s:NextNumber(1, 4))
				end
			end)
		elseif i % 31 == 0 then
			planta(-lado, 7.4, 2, function(o)
				C.pedra(o, s:NextInteger(1, 3))
			end)
		end
	end
	-- rampinha de terra até a calçada, onde a trilha entra na rua
	local fim = T.PONTOS[#T.PONTOS]
	local terra = World.marrom:Lerp(World.arenito, 0.45)
	raiz:barra("Rampa", Vector3.new(fim[1], 11.8, fim[2] - 6), Vector3.new(fim[1], 13.02, fim[2] + 0.2), 6, 0.4, terra)
end

function T.esculpir(terrain: Terrain)
	TrilhaPecas.pintar(terrain, T.caminho(), T.MEIA, 0, 24)
end

return T
