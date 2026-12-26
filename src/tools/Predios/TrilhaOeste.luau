--!strict
-- O caminho a pé da Estação Oeste até a Rua das Mansões (VOX-33): da ponta norte da plataforma,
-- uma passarela de madeira passa por cima do trilho e sobe a encosta; dali uma trilha de terra,
-- com lampiões e um banco, chega à calçada entre a mansao-9 e a mansao-10.
--
-- A passarela fica em coordenadas da estação (EstacaoOeste); a trilha, do mundo.

local B = require(script.Parent.PraiaPecas)
local G = require(script.Parent.MontanhaPecas)
local Kit = require(script.Parent.Kit)
local Mansoes = require(script.Parent.Mansoes)
local MataPecas = require(script.Parent.MataPecas)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local TrilhaPecas = require(script.Parent.TrilhaPecas)
local em = P.em

local T = {}

T.LARGURA = 6
T.LIVRE = 20 -- altura livre em cima do trilho
-- Patamares da passarela, na estação: { x, y, z }.
T.NOS = {
	Vector3.new(57, 1.8, -14),
	Vector3.new(76, 10.4, -14),
	Vector3.new(95, T.LIVRE - 1, -14),
	Vector3.new(95, T.LIVRE - 1, 70),
	Vector3.new(95, 27, 89),
	Vector3.new(95, 34.8, 108),
}
-- A trilha no mundo, do alto da encosta à calçada.
T.PONTOS = {
	{ -1081, -681.6 },
	{ -1064, -673 },
	{ -1036, -646 },
	{ -1000, -611 },
	{ -960, -589 },
	{ -920, -570.5 },
	{ -890, -555.5 },
	{ -875, -549 },
}

function T.caminho(): { Vector3 }
	return TrilhaPecas.caminho(T.PONTOS)
end

-- Distância no plano até a trilha.
T.longe = TrilhaPecas.longe

-- `o` é a obra da estação.
function T.construir(o: Kit.Obra)
	local g = o:grupo("Passarela")
	G.escadaria(g, T.NOS, { metal = false, largura = T.LARGURA }, function(x: number, z: number): number
		local p = o.cf * Vector3.new(x, 0, z)
		return Mansoes.solo(p.X, p.Z) - o.cf.Position.Y
	end)
	local alto = T.LIVRE - 1
	for _, z in { 16, 42 } do
		B.lampiao(em(g, 95 + T.LARGURA / 2 + 0.4, alto, z, 90), 9)
	end
	B.lampiao(em(g, 76, 10.4, -14 - T.LARGURA / 2 - 0.4, 180), 9)

	local m = Kit.nova(o.pai, CFrame.identity):grupo("Trilha")
	local s = Random.new(1406)
	local pontos = T.caminho()
	for i = 6, #pontos - 5 do
		local p = pontos[i]
		local d = (pontos[i + 1] - pontos[i - 1]).Unit
		local n = Vector3.new(d.Z, 0, -d.X)
		local graus = math.deg(math.atan2(-n.X, -n.Z))
		local function ao(lado: number, longe: number, giro: number): Kit.Obra
			local q = p + n * lado * longe
			return em(m, q.X, Mansoes.solo(q.X, q.Z) - 0.15, q.Z, giro)
		end
		local lado = if i // 12 % 2 == 0 then 1 else -1
		if i % 12 == 6 then
			-- o braço do lampião fica por cima da trilha
			B.lampiao(ao(lado, 5, if lado > 0 then graus + 180 else graus), 10)
		elseif i == 32 then
			Moveis.bancoDePraca(ao(1, 5.6, graus + 180))
		elseif i % 5 == 0 then
			MataPecas.pedrinha(ao(-lado, s:NextNumber(4.4, 6), i * 40), s:NextNumber(0.6, 1.3), s)
		elseif i % 5 == 3 then
			MataPecas.flores(ao(-lado, s:NextNumber(5, 7), i * 40), s)
		end
	end
end

-- Pinta a trilha na grama; a altura do chão não muda.
function T.esculpir(terrain: Terrain)
	TrilhaPecas.pintar(terrain, T.caminho(), 3.7, 24, 64)
end

return T
