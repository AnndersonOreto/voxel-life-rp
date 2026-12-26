--!strict
-- A natureza da montanha (VOX-119): mata irregular nos terraços que eram só grama, as cachoeiras
-- entre os três lagos, a beira deles, pedras que rolaram, árvores partidas e um arco de pedra
-- por onde a trilha passa. Sem construção e sem texto.
--
-- Tudo em coordenadas do mundo. O relevo, os lagos e a trilha são da planta da ilha
-- (Ilha/Serra.luau). As plantas só entram onde não há peça de outra construção por perto: este
-- modelo é sempre o último da montanha a ser gerado.

local C = require(script.Parent.PracaPecas)
local G = require(script.Parent.MontanhaPecas)
local Kit = require(script.Parent.Kit)
local Mapa = require(script.Parent.MontanhaMapa)
local MataPecas = require(script.Parent.MataPecas)
local N = require(script.Parent.SerraPecas)
local Ruas = require(script.Parent.Parent.Ruas)
local SerraDaIlha = require(script.Parent.Parent.Ilha.Serra)

local S = {}

S.ID = "natureza-da-serra"

-- x0, x1, z0, z1, passo da grade, quanto de árvore frondosa (0 = só pinheiro)
S.REGIOES = {
	{ -960, 250, -1312, -872, 13, 0.25 }, -- o corpo da montanha
	{ 250, 700, -1300, -870, 17, 0.2 }, -- entre as estradas das Minas e do Pico
	{ -560, 860, -835, -540, 16, 0.55 }, -- entre a Favela, a Estação Centro e as Casas da Encosta
	{ -1330, -560, -872, -60, 18, 0.7 }, -- a encosta do oeste, das mansões até o mar
	{ -720, 420, -1440, -1312, 16, 0.35 }, -- a costa do norte, entre o trilho e o mar
	{ 420, 700, -1440, -1300, 16, 0.35 }, -- a mesma costa, até o mirante do trilho
	{ 700, 960, -1330, -835, 16, 0.35 }, -- a encosta que desce da estrada até o trilho
	{ 960, 1200, -1130, -870, 15, 0.45 }, -- atrás da Favela, até o mar
}
S.POUSO = 44 -- raio livre em volta do alvo do base jump

-- O arco fica sobre a trilha do alto: x, z, giro, vão e altura.
S.ARCO = { 108, -1089, 100, 17, 13 }

local BAIXAS = { "capim", "arbusto", "samambaia", "galhos", "arbusto", "flores", "pedrinha", "capim", "cogumelos" }

-- O chão de verdade, com as pontas do voxel; sem terreno, a altura da planta.
local function chaoReal(x: number, z: number): number
	local solo = Mapa.solo(x, z)
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Include
	p.FilterDescendantsInstances = { workspace.Terrain }
	p.IgnoreWater = true
	local r = workspace:Raycast(Vector3.new(x, solo + 30, z), Vector3.new(0, -70, 0), p)
	return if r then r.Position.Y else solo
end

-- Os pontos por onde a água desce de um lago até o de baixo.
function S.queda(lago: SerraDaIlha.Lago, baixo: SerraDaIlha.Lago): { Vector3 }
	local x = lago.saida :: number
	local z = lago.z
	while SerraDaIlha.margem(lago, x, z) < -1 do
		z += 1
	end
	local pontos = { Vector3.new(x, lago.nivel - 0.35, z) }
	local y = lago.nivel
	while y > baixo.nivel and z < baixo.z - 2 do
		z += 3
		-- a água nunca sobe: acompanha a pedra ou salta dela
		local alto = -math.huge
		for dx = -4, 4, 2 do
			for dz = -1.5, 1.5, 1.5 do
				alto = math.max(alto, chaoReal(x + dx, z + dz))
			end
		end
		y = math.max(math.min(y - 0.2, alto + 0.9), baixo.nivel)
		table.insert(pontos, Vector3.new(x, y, z))
	end
	-- tira os pontos do meio dos trechos retos
	local saida = { pontos[1] }
	for i = 2, #pontos - 1 do
		local a, p, b = saida[#saida], pontos[i], pontos[i + 1]
		local reta = a.Y + (b.Y - a.Y) * (p.Z - a.Z) / (b.Z - a.Z)
		if math.abs(reta - p.Y) > 1.1 then
			table.insert(saida, p)
		end
	end
	local fim = pontos[#pontos]
	table.insert(saida, Vector3.new(x, baixo.nivel, fim.Z))
	return saida
end

local function beiraDosLagos(o: Kit.Obra, s: Random)
	local g = o:grupo("Beira")
	for _, lago in SerraDaIlha.LAGOS do
		local n = math.floor((lago.rx + lago.rz) / 2.2)
		for i = 1, n do
			local a = i / n * math.pi * 2 + s:NextNumber(-0.1, 0.1)
			-- caminha do meio até a margem
			local d = 4
			while SerraDaIlha.margem(lago, lago.x + math.cos(a) * d, lago.z + math.sin(a) * d) < 0 do
				d += 1
			end
			local function em(fora: number): (Vector3, boolean)
				local x, z = lago.x + math.cos(a) * (d + fora), lago.z + math.sin(a) * (d + fora)
				local _, _, trilha = SerraDaIlha.trilha(x, z)
				local queda = lago.saida ~= nil and z > lago.z and math.abs(x - (lago.saida :: number)) < 9
				return Vector3.new(x, chaoReal(x, z), z), trilha > 5 and not queda
			end
			local sorte = s:NextNumber()
			local p, pode = em(if sorte < 0.4 then -0.5 else 2.2)
			if pode then
				local c = g:em(CFrame.new(p - Vector3.yAxis * 0.2) * CFrame.Angles(0, s:NextNumber(0, 6), 0))
				if sorte < 0.4 and math.abs(p.Y - lago.nivel) < 2.5 then
					MataPecas.taboa(c, s)
				elseif sorte < 0.62 then
					N.rochedo(c, s:NextNumber(1, 2.4), s)
				elseif sorte < 0.8 then
					N.samambaia(c, s)
				else
					MataPecas.flores(c, s)
				end
			end
			if i % 5 == 0 then
				local q =
					Vector3.new(lago.x + math.cos(a) * d * 0.72, lago.nivel - 0.25, lago.z + math.sin(a) * d * 0.72)
				N.ninfeia(g:em(CFrame.new(q)), s)
			end
		end
	end
	-- um tronco que caiu com a ponta dentro de cada lago grande
	for i = 1, 3 do
		local lago = SerraDaIlha.LAGOS[i]
		local x = lago.x - lago.rx * 0.86
		local c = g:em(CFrame.new(x, lago.nivel + 0.5, lago.z + 2) * CFrame.Angles(0, 0.5 - i * 0.35, -0.08))
		MataPecas.tombada(c, 17, s)
	end
end

local function planta(g: Kit.Obra, tipo: string, s: Random)
	if tipo == "capim" then
		MataPecas.capim(g, s:NextNumber(1.6, 3.2), s)
	elseif tipo == "arbusto" then
		MataPecas.arbusto(g, s:NextNumber(1.3, 2.6), s)
	elseif tipo == "samambaia" then
		N.samambaia(g, s)
	elseif tipo == "galhos" then
		N.galhos(g, s)
	elseif tipo == "flores" then
		MataPecas.flores(g, s)
	elseif tipo == "pedrinha" then
		MataPecas.pedrinha(g, s:NextNumber(0.5, 1.2), s)
	else
		N.cogumelos(g, s)
	end
end

function S.construir(modelo: Model, _cf: CFrame)
	local o = Kit.nova(modelo, CFrame.identity)
	local s = Random.new(1191)
	local agua = o:grupo("Aguas")
	local lagos = SerraDaIlha.LAGOS
	N.cachoeira(agua, S.queda(lagos[3], lagos[2]), 9, s)
	N.cachoeira(agua, S.queda(lagos[2], lagos[1]), 8, s)
	beiraDosLagos(o, s)
	local arco = S.ARCO
	N.arco(
		o:em(CFrame.new(arco[1], chaoReal(arco[1], arco[2]) - 1, arco[2]) * CFrame.Angles(0, math.rad(arco[3]), 0)),
		arco[4],
		arco[5],
		s
	)

	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.FilterDescendantsInstances = { workspace.Terrain, modelo, workspace:FindFirstChild("Lotes") or modelo }
	op.MaxParts = 1
	local chao = Ruas.chaoDaIlha()
	local function livre(x: number, z: number, r: number): boolean
		if chao.altura(x, z) < 7 or chao.agua(x, z) or not Mapa.livre(x, z, r) then
			return false
		end
		if (x - Mapa.POUSO.X) ^ 2 + (z - Mapa.POUSO.Z) ^ 2 < (S.POUSO + r) ^ 2 then
			return false
		end
		if (x - arco[1]) ^ 2 + (z - arco[2]) ^ 2 < (13 + r) ^ 2 then
			return false
		end
		for i = 2, 3 do -- a água que cai
			local a, b = lagos[i], lagos[i - 1]
			if math.abs(x - (a.saida :: number)) < 8 + r and z > a.z and z < b.z then
				return false
			end
		end
		local caixa = Vector3.new(r * 2 + 2, 60, r * 2 + 2)
		return #workspace:GetPartBoundsInBox(CFrame.new(x, chao.altura(x, z) + 26, z), caixa, op) == 0
	end

	for k, r in S.REGIOES do
		local g = o:grupo("Mata" .. k)
		local passo = r[5]
		local contagem = 0
		for x = r[1] + passo / 2, r[2], passo do
			for z = r[3] + passo / 2, r[4], passo do
				local px = x + s:NextNumber(-0.46, 0.46) * passo
				local pz = z + s:NextNumber(-0.46, 0.46) * passo
				local sorte, giro = s:NextNumber(), s:NextNumber(0, 6.2)
				if not livre(px, pz, 1.6) then
					continue
				end
				local queda = Mapa.desnivel(px, pz, 5)
				local y = chaoReal(px, pz)
				local c = g:em(CFrame.new(px, y - 0.35, pz) * CFrame.Angles(0, giro, 0))
				local mancha = math.noise(px / 46, pz / 46, 11.3)
				local tipo = math.noise(px / 78, pz / 78, 4.9)
				if queda > 11 then
					-- barranco: pedra solta e pinheiro agarrado nela
					if sorte < 0.16 then
						N.rochedo(c, s:NextNumber(1.6, 3.4), s)
					elseif sorte < 0.26 then
						G.pinheiro(c, s:NextNumber(12, 18), s)
					end
				elseif mancha > -0.05 and sorte < 0.72 and livre(px, pz, 3.6) then
					-- bosque: pinheiros em cima, frondosas onde o tempo é mais ameno
					if tipo + r[6] > 0.42 then
						MataPecas.arvore(c, s:NextNumber(12, 21), s:NextNumber(9, 14), s)
					elseif sorte < 0.05 then
						N.partida(c, s:NextNumber(14, 20), s)
					elseif sorte < 0.1 then
						MataPecas.seca(c, s:NextNumber(10, 17), s)
					else
						G.pinheiro(c, s:NextNumber(17, 34), s)
					end
				elseif mancha < -0.3 and sorte < 0.3 then
					-- clareira de pedra
					if sorte < 0.12 and queda < 7 and livre(px, pz, 6) then
						N.desmoronado(c, s:NextNumber(4, 7), s, function(a, b)
							local w = c.cf * Vector3.new(a, 0, b)
							return chaoReal(w.X, w.Z) - c.cf.Y
						end)
					else
						N.rochedo(c, s:NextNumber(1.4, 4.2), s)
					end
				elseif sorte < 0.8 then
					planta(c, BAIXAS[s:NextInteger(1, #BAIXAS)], s)
				elseif sorte < 0.83 and queda < 6 and livre(px, pz, 5) then
					MataPecas.tombada(c, s:NextNumber(11, 18), s)
				elseif sorte < 0.86 then
					MataPecas.toco(c, s:NextNumber(1.3, 2.2), s)
				else
					continue
				end
				contagem += 1
				if contagem % 250 == 0 then
					task.wait()
				end
			end
		end
	end
	-- uma copa redonda sozinha, no alto, de referência para quem sobe
	local x, z = 176, -1062
	C.frondosa(o:grupo("CopaDoAlto"):em(CFrame.new(x, chaoReal(x, z) - 0.3, z)), 22, 17, MataPecas.VERDES[1])
end

function S.planta(): { [string]: any }
	return { construir = S.construir, semChao = true, natural = true, altura = 130 }
end

return S
