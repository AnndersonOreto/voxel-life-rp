--!strict
-- Chão irregular e plantas soltas nas sobras da cidade (VOX-119): onde não há rua, prédio nem
-- terreno à venda. Mexe só na camada de cima do terreno e parte sempre da altura da planta da
-- ilha, então gerar de novo não soma relevo em cima de relevo.
--
-- Tudo em coordenadas do mundo.

local Kit = require(script.Parent.Kit)
local Lotes = require(script.Parent.Parent.Lotes)
local Ruas = require(script.Parent.Parent.Ruas)

local S = {}

export type Area = { number } -- x0, x1, z0, z1
export type Mundo = {
	livre: (x: number, z: number, r: number) -> boolean,
	altura: (x: number, z: number) -> number,
	planta: (x: number, z: number) -> number,
	base: Model,
}

-- `livre`: sem peça de outra construção por perto e fora dos lotes com dono. O modelo antigo
-- com o mesmo nome não conta (vai ser trocado por este).
function S.mundo(modelo: Model): Mundo
	local fora: { Instance } = { workspace.Terrain, modelo }
	local pasta = workspace:FindFirstChild("Lotes")
	if pasta then
		table.insert(fora, pasta)
	end
	local predios = workspace:FindFirstChild("Predios")
	if predios then
		for _, distrito in predios:GetChildren() do
			local velho = distrito:FindFirstChild(modelo.Name)
			if velho then
				table.insert(fora, velho)
			end
		end
	end
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = fora
	op.MaxParts = 1
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Terrain }
	rp.IgnoreWater = true
	local chao = Ruas.chaoDaIlha()
	local lotes = {}
	for _, l in Lotes.ler() do
		if l.tipo ~= "fachada" and (not l.area or l.tipo == "terreno") then
			table.insert(lotes, l)
		end
	end
	return {
		base = modelo,
		planta = chao.altura,
		livre = function(x, z, r)
			for _, l in lotes do
				if Lotes.distancia(l, x, z) < 2 + r then
					return false
				end
			end
			local caixa = Vector3.new(r * 2, 44, r * 2)
			return #workspace:GetPartBoundsInBox(CFrame.new(x, chao.altura(x, z) + 18, z), caixa, op) == 0
		end,
		altura = function(x, z)
			local y = chao.altura(x, z)
			local r = workspace:Raycast(Vector3.new(x, y + 30, z), Vector3.new(0, -70, 0), rp)
			return if r then r.Position.Y else y
		end,
	}
end

local CELULA = 8
local LONGE = 3 -- células até o relevo valer por inteiro

-- Quanto o chão pode mudar em (x, z): 0 junto das construções, 1 longe delas.
function S.mascara(mundo: Mundo, area: Area): (number, number) -> number
	local x0, z0 = area[1] - CELULA, area[3] - CELULA
	local nx = math.ceil((area[2] - area[1]) / CELULA) + 2
	local nz = math.ceil((area[4] - area[3]) / CELULA) + 2
	local v = table.create(nx * nz, 0)
	for i = 1, nx do
		for k = 1, nz do
			local x, z = x0 + (i - 0.5) * CELULA, z0 + (k - 0.5) * CELULA
			local dentro = i > 1 and k > 1 and i < nx and k < nz
			if dentro and mundo.planta(x, z) > 10 and mundo.livre(x, z, CELULA / 2 + 1) then
				v[i + (k - 1) * nx] = LONGE
			end
		end
		if i % 30 == 0 then
			task.wait()
		end
	end
	for _ = 1, LONGE do
		local novo = table.clone(v)
		for i = 1, nx do
			for k = 1, nz do
				local n = i + (k - 1) * nx
				if v[n] > 0 then
					for a = math.max(i - 1, 1), math.min(i + 1, nx) do
						for b = math.max(k - 1, 1), math.min(k + 1, nz) do
							novo[n] = math.min(novo[n], v[a + (b - 1) * nx] + 1)
						end
					end
				end
			end
		end
		v = novo
	end
	return function(x: number, z: number): number
		local fx, fz = (x - x0) / CELULA + 0.5, (z - z0) / CELULA + 0.5
		local i, k = math.floor(fx), math.floor(fz)
		if i < 1 or k < 1 or i >= nx or k >= nz then
			return 0
		end
		local tx, tz = fx - i, fz - k
		local a = v[i + (k - 1) * nx] * (1 - tx) + v[i + 1 + (k - 1) * nx] * tx
		local b = v[i + k * nx] * (1 - tx) + v[i + 1 + k * nx] * tx
		return (a * (1 - tz) + b * tz) / LONGE
	end
end

local V = 4
local TILE = 32
local TROCAVEIS = {
	[Enum.Material.Grass] = true,
	[Enum.Material.LeafyGrass] = true,
	[Enum.Material.Ground] = true,
	[Enum.Material.Mud] = true,
	[Enum.Material.Basalt] = true,
	[Enum.Material.Limestone] = true,
}

-- Redesenha a camada de cima. `como`: quanto a altura muda, o material (nil: o que está lá) e o
-- nível da água, se houver (altura no mundo). Só mexe em grama e terra: pedra, areia e concreto
-- ficam como estão.
function S.modelar(
	mundo: Mundo,
	area: Area,
	mascara: (number, number) -> number,
	como: (x: number, z: number) -> (number, Enum.Material?, number?)
): number
	local terreno = workspace.Terrain
	local feitas = 0
	for x0 = math.floor(area[1] / V) * V, area[2], TILE * V do
		for z0 = math.floor(area[3] / V) * V, area[4], TILE * V do
			local baixo, alto = math.huge, -math.huge
			for a = 0, TILE, 4 do
				for b = 0, TILE, 4 do
					local h = mundo.planta(x0 + a * V, z0 + b * V)
					baixo, alto = math.min(baixo, h), math.max(alto, h)
				end
			end
			if alto < 9 then
				continue
			end
			baixo = math.floor((math.max(baixo, 0) - 16) / V) * V
			local ny = math.ceil((alto + 16 - baixo) / V)
			local r = Region3.new(Vector3.new(x0, baixo, z0), Vector3.new(x0 + TILE * V, baixo + ny * V, z0 + TILE * V))
			local mats, occ = terreno:ReadVoxels(r, V)
			local molhadas: { Vector3 } = {}
			for a = 1, TILE do
				for b = 1, TILE do
					local x, z = x0 + (a - 0.5) * V, z0 + (b - 0.5) * V
					local m = mascara(x, z)
					if x > area[2] or z > area[4] or m <= 0.02 then
						continue
					end
					local topo = 0
					for j = ny, 1, -1 do
						local q = mats[a][j][b]
						if q ~= Enum.Material.Air and q ~= Enum.Material.Water then
							topo = j
							break
						end
					end
					if topo < 3 or topo >= ny - 1 or not TROCAVEIS[mats[a][topo][b]] then
						continue
					end
					local dh, material, agua = como(x, z)
					local mat = material or mats[a][topo][b]
					local plano = mundo.planta(x, z)
					local era = baixo + (topo - 1 + occ[a][topo][b]) * V
					if math.abs(era - plano) > 7 then
						mats[a][topo][b] = mat -- outro gerador esculpiu aqui: só a cor
						continue
					end
					local h = plano + dh * m
					if agua and h < agua then
						table.insert(molhadas, Vector3.new(x, baixo + ny * V / 2, z))
					end
					for j = 2, ny do
						local base = baixo + (j - 1) * V
						local o = (h - base) / V
						if o >= 1 then
							if o < 3 or mats[a][j][b] == Enum.Material.Air then
								mats[a][j][b] = mat
							end
							occ[a][j][b] = 1
						elseif o > 0 and not (agua and h < agua and o < 0.5) then
							mats[a][j][b], occ[a][j][b] = mat, math.max(o, 0.05)
						elseif agua and base < agua then
							mats[a][j][b] = Enum.Material.Water
							occ[a][j][b] = math.clamp((agua - base) / V, 0.05, 1)
						else
							mats[a][j][b], occ[a][j][b] = Enum.Material.Air, 0
						end
					end
					feitas += 1
				end
			end
			for _, p in molhadas do -- senão a terra velha fica por baixo da água
				terreno:FillBlock(CFrame.new(p), Vector3.new(V, ny * V, V), Enum.Material.Air)
			end
			terreno:WriteVoxels(r, V, mats, occ)
			task.wait()
		end
	end
	return feitas
end

export type Ocupados = { { number } } -- x, z e raio do que já foi posto

function S.vago(ocupados: Ocupados, x: number, z: number, r: number): boolean
	for _, q in ocupados do
		if (q[1] - x) ^ 2 + (q[2] - z) ^ 2 < (q[3] + r) ^ 2 then
			return false
		end
	end
	return true
end

-- Uma obra apoiada no chão em (x, z), virada `graus` (0: a frente, -Z, para o norte).
function S.pousar(o: Kit.Obra, mundo: Mundo, x: number, z: number, graus: number, afunda: number?): Kit.Obra
	return o:em(CFrame.new(x, mundo.altura(x, z) - (afunda or 0), z) * CFrame.Angles(0, -math.rad(graus), 0))
end

-- Grade embaralhada numa área: chama `por` em cada lugar livre.
function S.espalhar(
	mundo: Mundo,
	area: Area,
	passo: number,
	s: Random,
	ocupados: Ocupados,
	por: (x: number, z: number) -> ()
)
	local n = 0
	for x = area[1] + passo / 2, area[2], passo do
		for z = area[3] + passo / 2, area[4], passo do
			local px = x + s:NextNumber(-0.46, 0.46) * passo
			local pz = z + s:NextNumber(-0.46, 0.46) * passo
			if mundo.planta(px, pz) < 9.5 or not S.vago(ocupados, px, pz, 1.4) or not mundo.livre(px, pz, 2.2) then
				continue
			end
			por(px, pz)
			n += 1
			if n % 150 == 0 then
				task.wait()
			end
		end
	end
end

return S
