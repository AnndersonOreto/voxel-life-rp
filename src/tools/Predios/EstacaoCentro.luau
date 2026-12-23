--!strict
-- Estação Centro (VOX-29): a estação principal da cidade. Junta o prédio da rua e o do norte
-- (EstacaoPredio), a gare em arco com as plataformas (EstacaoGare), a mata e o jardim
-- (EstacaoNatureza) e as duas travessias da Rua Norte até o parque.
--
-- Coordenadas do desenho: x = mundo - 49, z = mundo + 662,5: o eixo do trilho fica em z = 0,
-- z positivo = Rua Norte e x positivo = leste. y = 0 é a calçada. O lote tem a frente na
-- calçada; `ORIGEM` leva de um ao outro. O trilho reto é desenhado em Ruas/Tracado.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local E = require(script.Parent.EstacaoPecas)
local Gare = require(script.Parent.EstacaoGare)
local Kit = require(script.Parent.Kit)
local Natureza = require(script.Parent.EstacaoNatureza)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local PracaPecas = require(script.Parent.PracaPecas)
local Predio = require(script.Parent.EstacaoPredio)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em

local Estacao = {}

Estacao.LARGURA = 284
Estacao.FUNDO = 100
Estacao.FAIXAS = { 0, 59 } -- meio de cada faixa de pedestres
Estacao.ORIGEM = CFrame.Angles(0, math.pi, 0)

-- O lote é girado 180 graus: as áreas de Natureza trocam de sinal.
Estacao.ALEM = {} :: { { number } }
for _, a in Natureza.ALEM do
	table.insert(Estacao.ALEM, { -a[2], -a[1], -a[4], -a[3] })
end

function Estacao.terreno(x: number, z: number): (number, Enum.Material, number?)
	return Natureza.terreno(-x, -z)
end

local GUIA, RUA_SUL = 58.5, 86.5 -- meios-fios da Rua Norte

local function travessia(o: Kit.Obra, x: number)
	local g = em(o, x, 0, 0):grupo("Travessia")
	for i = 0, 6 do
		local z = 63.7 + i * 2.7
		g:enfeite("FaixaDePedestre", -4, 4, -0.62, -0.5, z, z + 1.6, World.branco)
	end
	for _, r in { { GUIA, 180 }, { RUA_SUL, 0 } } do
		local c = em(g, 0, 0, r[1], r[2])
		Pecas.cunha(
			c.pai,
			"GuiaRebaixada",
			Vector3.new(8, 0.7, 3),
			c.cf * CFrame.new(0, -0.33, -1.5),
			World.cinzaClaro,
			Mat.sidewalk,
			true
		)
		c:enfeite("PisoTatil", -4, 4, 0, 0.05, 0.6, 2, World.amarelo)
	end
end

-- Faixa entre o prédio e a calçada: piso, canteiros baixos e postes; e a grade da extensão.
local function frente(o: Kit.Obra)
	local g = o:grupo("Frente")
	g:caixa("Calcada", -112, 142, -2.6, -0.03, 44.5, 50.6, World.cinzaClaro, Mat.sidewalk)
	for _, r in { { -110, -72 }, { -66, -31 }, { 70, 100 }, { 106, 140 } } do
		g:caixa("Canteiro", r[1], r[2], -0.6, 0.5, 45.2, 48.6, E.PEDRA)
		g:caixa("CercaViva", r[1] + 0.4, r[2] - 0.4, 0.3, 2.6, 45.6, 46.9, World.folha, Enum.Material.Grass)
		local n = math.floor((r[2] - r[1]) / 4)
		for i = 0, n - 1 do
			PracaPecas.hortensia(em(g, r[1] + 2.4 + i * (r[2] - r[1] - 4) / (n - 1), 0.3, 47.6, i * 40), i)
		end
	end
	for _, x in { -69, 67, 103 } do
		PracaPecas.poste(em(g, x, 0, 47))
	end
	-- muro com grade, da quina do prédio ao fim da extensão (a calçada abre um pouco)
	local de, ate = Vector3.new(142, 0, 50), Vector3.new(300.7, 0, 53)
	local graus = -math.deg(math.atan2(ate.Z - de.Z, ate.X - de.X))
	E.grade(em(g, de.X, 0, de.Z, graus), (ate - de).Magnitude, -2.6, 2.4, 9)
	E.grade(em(g, 142, 0, 50, 90), 5, -2.6, 2.4, 9)
	-- a oeste, o muro fecha a passagem entre o prédio e a Agência
	E.grade(em(g, -142, 0, 60, 90), 15.6, -2.6, 2.4, 9)
	E.grade(em(g, -142, 0, -22.6, 90), 30, -2.6, 2.4, 9)
end

function Estacao.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * Estacao.ORIGEM)
	Predio.construir(o)
	Gare.construir(o)
	Natureza.construir(o, Gare.DESCIDA)
	frente(o)
	for _, x in Estacao.FAIXAS do
		travessia(o, x)
	end
end

return Estacao
