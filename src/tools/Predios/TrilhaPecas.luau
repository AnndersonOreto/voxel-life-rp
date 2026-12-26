--!strict
-- Trilhas de terra no meio do mato: a curva suave pelos pontos, a distância até ela e a pintura
-- do terreno (a altura do chão não muda). Coordenadas do mundo; cada ponto é { x, z }.

local Ilha = require(script.Parent.Parent.Ilha)

-- o que vira trilha: a grama, a areia e o chão batido das beiras de rua
local TROCA = {
	[Enum.Material.Grass] = true,
	[Enum.Material.LeafyGrass] = true,
	[Enum.Material.Sand] = true,
	[Enum.Material.Ground] = true,
}

local TrilhaPecas = {}

TrilhaPecas.PASSO = 3 -- studs entre os pontos do caminho

-- O meio da trilha, a cada ~3 studs, em curva pelos pontos.
function TrilhaPecas.caminho(q: { { number } }): { Vector3 }
	local lista = {}
	for i = 1, #q - 1 do
		local a, b, c, d = q[math.max(i - 1, 1)], q[i], q[i + 1], q[math.min(i + 2, #q)]
		local longo = math.sqrt((c[1] - b[1]) ^ 2 + (c[2] - b[2]) ^ 2)
		local n = math.max(1, math.round(longo / TrilhaPecas.PASSO))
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
function TrilhaPecas.longe(pontos: { Vector3 }, x: number, z: number): number
	local melhor = math.huge
	for _, p in pontos do
		melhor = math.min(melhor, (p.X - x) ^ 2 + (p.Z - z) ^ 2)
	end
	return math.sqrt(melhor)
end

-- Troca a grama, a areia e o chão batido por terra até `meia` studs do meio da trilha, com a beira irregular. `y0` e
-- `y1`: entre que alturas fica o chão.
function TrilhaPecas.pintar(terrain: Terrain, pontos: { Vector3 }, meia: number, y0: number, y1: number)
	local terra = Ilha.MATERIAIS.trilha.material
	-- em pedaços, para a região não ficar grande demais
	for de = 1, #pontos, 40 do
		local trecho = table.move(pontos, de, math.min(de + 40, #pontos), 1, {})
		local menor, maior = Vector3.one * math.huge, -Vector3.one * math.huge
		for _, p in trecho do
			menor, maior = menor:Min(p), maior:Max(p)
		end
		local folga = Vector3.new(meia + 6, 0, meia + 6)
		local regiao = Region3.new(menor - folga + Vector3.yAxis * y0, maior + folga + Vector3.yAxis * y1)
			:ExpandToGrid(4)
		local mats, occ = terrain:ReadVoxels(regiao, 4)
		local canto = regiao.CFrame.Position - regiao.Size / 2
		for i = 1, mats.Size.X do
			for k = 1, mats.Size.Z do
				local p = canto + Vector3.new(i - 0.5, 0, k - 0.5) * 4
				if TrilhaPecas.longe(trecho, p.X, p.Z) > meia + math.noise(p.X / 11, p.Z / 11, 4.2) then
					continue
				end
				for n = mats.Size.Y, 1, -1 do
					if occ[i][n][k] > 0 then
						local mat = mats[i][n][k]
						if TROCA[mat] or mat == terra then
							-- alguns voxels para baixo: no barranco a lateral também aparece
							for baixo = n, math.max(1, n - 3), -1 do
								mats[i][baixo][k] = terra
							end
						end
						break
					end
				end
			end
		end
		terrain:WriteVoxels(regiao, 4, mats, occ)
	end
end

return TrilhaPecas
