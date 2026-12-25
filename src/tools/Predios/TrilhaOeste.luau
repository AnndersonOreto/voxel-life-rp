--!strict
-- O caminho a pé da Estação Oeste até a Rua das Mansões (VOX-33): da ponta norte da plataforma,
-- uma passarela de madeira passa por cima do trilho e sobe a encosta; dali uma trilha de terra,
-- com lampiões e um banco, chega à calçada entre a mansao-9 e a mansao-10.
--
-- A passarela fica em coordenadas da estação (EstacaoOeste); a trilha, do mundo.

local B = require(script.Parent.PraiaPecas)
local G = require(script.Parent.MontanhaPecas)
local Ilha = require(script.Parent.Parent.Ilha)
local Kit = require(script.Parent.Kit)
local Mansoes = require(script.Parent.Mansoes)
local MataPecas = require(script.Parent.MataPecas)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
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

-- O meio da trilha, a cada ~3 studs, em curva pelos pontos.
function T.caminho(): { Vector3 }
	local lista = {}
	local q = T.PONTOS
	for i = 1, #q - 1 do
		local a, b, c, d = q[math.max(i - 1, 1)], q[i], q[i + 1], q[math.min(i + 2, #q)]
		local n = math.max(1, math.round(math.sqrt((c[1] - b[1]) ^ 2 + (c[2] - b[2]) ^ 2) / 3))
		for k = 0, n - 1 do
			local t = k / n
			local function eixo(e: number): number
				return 0.5
					* (
						2 * b[e]
						+ (c[e] - a[e]) * t
						+ (2 * a[e] - 5 * b[e] + 4 * c[e] - d[e]) * t ^ 2
						+ (3 * b[e] - a[e] - 3 * c[e] + d[e]) * t ^ 3
					)
			end
			table.insert(lista, Vector3.new(eixo(1), 0, eixo(2)))
		end
	end
	local fim = q[#q]
	table.insert(lista, Vector3.new(fim[1], 0, fim[2]))
	return lista
end

-- Distância no plano até a trilha.
function T.longe(pontos: { Vector3 }, x: number, z: number): number
	local melhor = math.huge
	for _, p in pontos do
		melhor = math.min(melhor, (p.X - x) ^ 2 + (p.Z - z) ^ 2)
	end
	return math.sqrt(melhor)
end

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
	local terra = Ilha.MATERIAIS.trilha.material
	local pontos = T.caminho()
	local regiao = Region3.new(Vector3.new(-1096, 24, -700), Vector3.new(-856, 64, -532)):ExpandToGrid(4)
	local mats, occ = terrain:ReadVoxels(regiao, 4)
	local canto = regiao.CFrame.Position - regiao.Size / 2
	for i = 1, mats.Size.X do
		for k = 1, mats.Size.Z do
			local p = canto + Vector3.new(i - 0.5, 0, k - 0.5) * 4
			if T.longe(pontos, p.X, p.Z) > 3.7 + math.noise(p.X / 11, p.Z / 11, 4.2) then
				continue
			end
			for n = mats.Size.Y, 1, -1 do
				if occ[i][n][k] > 0 then
					if mats[i][n][k] == Enum.Material.Grass or mats[i][n][k] == Enum.Material.LeafyGrass then
						mats[i][n][k] = terra
						if n > 1 then
							mats[i][n - 1][k] = terra
						end
					end
					break
				end
			end
		end
	end
	terrain:WriteVoxels(regiao, 4, mats, occ)
end

return T
