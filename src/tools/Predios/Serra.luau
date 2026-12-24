--!strict
-- Mata da Serra (VOX-26): o que há em volta da Estrada das Minas e da Estrada do Pico:
-- pinheiros e pedras, defensas onde a beira da estrada cai, e as trilhas a pé: da estrada da
-- floresta e do Pico até o topo, e da Estação Montanha até a Madeireira. Sem texto.
-- Tudo em coordenadas do mundo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.PracaPecas)
local G = require(script.Parent.MontanhaPecas)
local J = require(script.Parent.MansaoJardim)
local Kit = require(script.Parent.Kit)
local Mapa = require(script.Parent.MontanhaMapa)
local MataPecas = require(script.Parent.MataPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local ROCHA = Enum.Material.Rock

local S = {}

S.QUEDA = 7 -- a partir deste desnível ao lado da estrada, tem defensa

local function rochedo(o: Kit.Obra, r: number, s: Random)
	for i = 1, s:NextInteger(2, 3) do
		local a, h, b = r * s:NextNumber(0.6, 1), r * s:NextNumber(0.5, 1.1), r * s:NextNumber(0.6, 1)
		local x, z = if i == 1 then 0 else s:NextNumber(-r, r), if i == 1 then 0 else s:NextNumber(-r, r)
		local g = o:em(CFrame.new(x, 0, z) * CFrame.Angles(s:NextNumber(-0.3, 0.3), i * 2, s:NextNumber(-0.3, 0.3)))
		g:caixa("Rochedo", -a, a, -r, h / i, -b, b, World.pedra:Lerp(World.cinzaClaro, s:NextNumber(0, 0.4)), ROCHA)
	end
end

-- Os trechos de defensa: listas de pontos na beira da estrada.
function S.defensas(): { { Vector3 } }
	local lista: { { Vector3 } } = {}
	for _, nome in { Mapa.MINAS, Mapa.PICO } do
		local via = Mapa.via(nome)
		for _, lado in { -1, 1 } do
			local trecho: { Vector3 } = {}
			local function fecha()
				if #trecho >= 3 then
					table.insert(lista, trecho)
				end
				trecho = {}
			end
			for s = 4, via.comprimento - 26, 7 do
				local beira = via.total / 2 + 1.2
				local p = Mapa.sobre(via, s, lado * beira)
				local cai = math.max(
					p.Y - Mapa.solo(Mapa.sobre(via, s, lado * (beira + 8)).X, Mapa.sobre(via, s, lado * (beira + 8)).Z),
					p.Y
						- Mapa.solo(
							Mapa.sobre(via, s, lado * (beira + 13)).X,
							Mapa.sobre(via, s, lado * (beira + 13)).Z
						)
				)
				local cruza = Mapa.noPatio(p.X, p.Z, 3) or Mapa.daTrilha(p.X, p.Z) < 5
				for _, v in Mapa.vias() do
					if v ~= via then
						cruza = cruza or Mapa.pertoDaVia(v, p.X, p.Z, v.total / 2 + 4)
					end
				end
				if cai >= S.QUEDA and not cruza then
					table.insert(trecho, p)
				else
					fecha()
				end
			end
			fecha()
		end
	end
	return lista
end

local function mata(o: Kit.Obra, s: Random)
	local verde = o:grupo("Verde")
	local baixas = { "capim", "arbusto", "pedra", "capim", "flores", "arbusto" }
	local postas: { Vector3 } = {}
	for k, nome in { Mapa.MINAS, Mapa.PICO } do
		local via = Mapa.via(nome)
		for q = 6, via.comprimento, 11 do
			for _, lado in { -1, 1 } do
				for longe = 21, 60, 11 do
					local p = Mapa.sobre(via, q + s:NextNumber(-4, 4), lado * (longe + s:NextNumber(-4, 4)))
					-- a Floresta dos Lenhadores tem as árvores dela
					if (p.X < 452 and p.Z < -1156) or not Mapa.livre(p.X, p.Z, 2) then
						continue
					end
					local perto = false
					for _, outra in postas do
						perto = perto or (outra.X - p.X) ^ 2 + (outra.Z - p.Z) ^ 2 < 56
					end
					if perto then
						continue
					end
					local y = Mapa.solo(p.X, p.Z)
					local desnivel = Mapa.desnivel(p.X, p.Z, 5)
					local g = verde:em(CFrame.new(p.X, y - 0.3, p.Z) * CFrame.Angles(0, s:NextNumber(0, 6), 0))
					local mancha = math.noise(p.X / 34, p.Z / 34, 3.5 + k)
					local sorte = s:NextNumber()
					if desnivel < 8 and mancha > -0.1 and sorte < 0.7 and Mapa.livre(p.X, p.Z, 5) then
						G.pinheiro(g, s:NextNumber(18, 32), s)
					elseif sorte < 0.25 and Mapa.livre(p.X, p.Z, 4) then
						rochedo(g, s:NextNumber(1.8, 4), s)
					elseif desnivel < 6 and sorte < 0.75 then
						J.PLANTAS[baixas[s:NextInteger(1, #baixas)]](g, s)
					elseif desnivel < 6 and sorte < 0.8 then
						MataPecas.seca(g, s:NextNumber(10, 15), s)
					else
						continue
					end
					table.insert(postas, p)
				end
			end
		end
	end
	-- o topo: pedras e poucos pinheiros baixos, com a vista aberta
	for x = 206, 330, 15 do
		for z = -1098, -1034, 13 do
			local px, pz = x + s:NextNumber(-5, 5), z + s:NextNumber(-5, 5)
			if Mapa.livre(px, pz, 4) and Mapa.desnivel(px, pz, 5) < 6 and s:NextNumber() < 0.55 then
				local g = verde:em(CFrame.new(px, Mapa.solo(px, pz) - 0.3, pz))
				local sorte = s:NextNumber()
				if sorte < 0.3 then
					G.pinheiro(g, s:NextNumber(13, 19), s)
				elseif sorte < 0.6 then
					rochedo(g, s:NextNumber(1.4, 2.8), s)
				else
					J.PLANTAS[baixas[s:NextInteger(1, #baixas)]](g, s)
				end
			end
		end
	end
end

function S.construir(modelo: Model, _cf: CFrame)
	local o = Kit.nova(modelo, CFrame.identity)
	local s = Random.new(2619)
	for _, trecho in S.defensas() do
		G.defensa(o, trecho)
	end
	local trilhas = o:grupo("Trilhas")
	for _, nos in Mapa.ESCADAS do
		G.escadaria(trilhas:grupo("Escadaria"), nos, { metal = false, largura = 5 }, Mapa.solo)
	end
	-- pranchas na travessia dos trilhos, na altura do lastro
	local w = trilhas:em(CFrame.new(-204, 17.35, -1352.6))
	for i = -4, 4 do
		w:caixa("Prancha", -3, 3, -0.7, 0.22, i * 1.2 - 0.56, i * 1.2 + 0.56, G.TORA, Enum.Material.WoodPlanks)
	end
	-- postes de luz nas trilhas
	for _, p in
		{
			{ 252, -1172 },
			{ 263, -1100 },
			{ 232, -1066 },
			{ -210, -1366 },
			{ -258, -1306 },
			{ -258, -1251 },
			{ -196, -1255 },
		}
	do
		C.poste(trilhas:em(CFrame.new(p[1], Mapa.solo(p[1], p[2]) - 0.1, p[2])))
	end
	mata(o, s)
end

---------------------------------------------------------------------------------------------
-- Terreno

local V = 4

-- Acerta o chão das escadas (corte e aterro) e põe terra batida nos caminhos.
function S.esculpir(_cf: CFrame, terrain: Terrain)
	for _, c in Mapa.CORTES do
		local x0, x1, z0, z1, h = c[1] :: number, c[2] :: number, c[3] :: number, c[4] :: number, c[5] :: number
		local regiao = Region3.new(Vector3.new(x0, h - 20, z0), Vector3.new(x1, h + 48, z1)):ExpandToGrid(V)
		local mats, occ = terrain:ReadVoxels(regiao, V)
		local canto = regiao.CFrame.Position - regiao.Size / 2
		for i = 1, mats.Size.X do
			for m = 1, mats.Size.Z do
				for k = 1, mats.Size.Y do
					local base = canto.Y + (k - 1) * V
					local cheio = math.clamp((h - base) / V - 0.5, 0, 1)
					if c[6] and occ[i][k][m] > cheio then
						occ[i][k][m] = cheio
						if cheio <= 0 then
							mats[i][k][m] = Enum.Material.Air
						end
					elseif c[7] and occ[i][k][m] < cheio then
						occ[i][k][m] = cheio
						mats[i][k][m] = Enum.Material.Ground
					end
				end
			end
		end
		terrain:WriteVoxels(regiao, V, mats, occ)
	end
	for _, nos in Mapa.CAMINHOS do
		for i = 1, #nos - 1 do
			local a, b = nos[i], nos[i + 1]
			local d = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
			for t = 0, d, 3 do
				local x, z = a[1] + (b[1] - a[1]) * t / d, a[2] + (b[2] - a[2]) * t / d
				local y = Mapa.solo(x, z)
				local regiao = Region3.new(Vector3.new(x - 2.5, y - 10, z - 2.5), Vector3.new(x + 2.5, y + 8, z + 2.5))
				for _, verde in { Enum.Material.Grass, Enum.Material.LeafyGrass } do
					terrain:ReplaceMaterial(regiao:ExpandToGrid(V), V, verde, Enum.Material.Ground)
				end
			end
		end
	end
end

-- Lugares a que se chega a pé, do pé ao alto de cada escadaria.
function S.rotas(): { { Vector3 } }
	local lista = {}
	for _, nos in Mapa.ESCADAS do
		table.insert(lista, { nos[1], nos[#nos] })
	end
	return lista
end

function S.planta(): { [string]: any }
	return { construir = S.construir, semChao = true, natural = true, esculpir = S.esculpir }
end

return S
