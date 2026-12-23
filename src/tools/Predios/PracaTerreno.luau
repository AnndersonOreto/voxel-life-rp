--!strict
-- Terreno do parque (VOX-29): o lago, a trilha de terra em volta, os caminhos de tijolo e os
-- morros, em funções puras de (x, z) nas coordenadas da obra (veja Praca.luau). O gerador
-- (Predios.gerar) grava isto no terreno; as peças e as árvores usam as mesmas funções para
-- ficar no lugar certo.

local T = {}

T.MX, T.SUL, T.NORTE = 119.25, -96.25, 96.25 -- onde começam as calçadas das ruas
T.AGUA = -3.2 -- nível do lago
T.TRILHA = -0.9 -- altura da trilha em volta do lago

-- Canto do spawn (noroeste): x > CANTO.x e z > CANTO.z, com a quina de dentro cortada.
T.CANTO = { x = 10, z = 16, corte = 26 }

-- O lago: três círculos fundidos.
local CIRCULOS = { { -50, 30, 33 }, { -28, -12, 30 }, { 33, -36, 24 } }
local FUSAO = 40

-- Faixas { x0, z0, x1, z1, meia largura }.
T.TIJOLOS = {
	{ 23, 29, 13, 11, 5 }, -- do spawn ao lago
	{ -T.MX, 28, -94, 28, 4 }, -- Faculdade
	{ T.MX, -38, 68, -38, 4 }, -- rua da Agência
	{ -4, T.SUL, -4, -66, 5 }, -- Prefeitura
	{ -40, T.NORTE, -44, 74, 4 }, -- estação
}
T.LARGO = { x = -4, z = -80, raio = 14 } -- largo redondo da fonte
T.TRILHAS = { -- das esquinas até a volta do lago
	{ -119, -96, -56, -48, 3.6 },
	{ 119, -96, 60, -62, 3.6 },
	{ -119, 92, -84, 65, 3.6 },
}
local MORROS = { -- x, z, altura, raio
	{ 95, -68, 3.4, 26 },
	{ -96, -58, 3.6, 30 },
	{ -104, 66, 2.2, 20 },
	{ 92, -10, 2.6, 24 },
	{ -10, 78, 2, 20 },
	{ -108, -2, 2, 20 },
	{ 34, -84, 1.6, 18 },
}

local function faixa(x: number, z: number, s: { number }): number
	local dx, dz = s[3] - s[1], s[4] - s[2]
	local t = math.clamp(((x - s[1]) * dx + (z - s[2]) * dz) / (dx * dx + dz * dz), 0, 1)
	return math.sqrt((x - s[1] - dx * t) ^ 2 + (z - s[2] - dz * t) ^ 2) - s[5]
end

local function perto(x: number, z: number, lista: { { number } }): number
	local d = math.huge
	for _, s in lista do
		d = math.min(d, faixa(x, z, s))
	end
	return d
end

-- Distância até a margem: negativa dentro da água.
function T.lago(x: number, z: number): number
	local d: number? = nil
	for _, c in CIRCULOS do
		local e = math.sqrt((x - c[1]) ^ 2 + (z - c[2]) ^ 2) - c[3]
		if d then
			local h = math.max(FUSAO - math.abs(d - e), 0) / FUSAO
			d = math.min(d, e) - h * h * FUSAO / 4
		else
			d = e
		end
	end
	return (d :: number) + 1.6 * math.sin(x * 0.11 + 1) * math.sin(z * 0.13)
end

-- Direção para fora do lago (x, z).
function T.fora(x: number, z: number): (number, number)
	local gx = T.lago(x + 0.5, z) - T.lago(x - 0.5, z)
	local gz = T.lago(x, z + 0.5) - T.lago(x, z - 0.5)
	local m = math.max(math.sqrt(gx * gx + gz * gz), 1e-4)
	return gx / m, gz / m
end

-- Pontos { x, z } em volta do lago, a `d` studs da margem, a cada `passo` studs.
function T.margem(d: number, passo: number): { { number } }
	local x, z = -50, 30 + 33 + d
	local pontos = {}
	local sub = 0.5
	local andado, volta = passo, 0
	local x0, z0
	for _ = 1, 4000 do
		for _ = 1, 3 do
			local gx, gz = T.fora(x, z)
			local erro = T.lago(x, z) - d
			x, z = x - gx * erro * 0.8, z - gz * erro * 0.8
		end
		if not x0 then
			x0, z0 = x, z
		elseif volta > 20 and math.sqrt((x - x0) ^ 2 + (z - z0) ^ 2) < sub * 1.2 then
			break
		end
		if andado >= passo then
			table.insert(pontos, { x, z })
			andado -= passo
		end
		local gx, gz = T.fora(x, z)
		x, z = x - gz * sub, z + gx * sub
		andado += sub
		volta += sub
	end
	return pontos
end

-- Distância até o calçamento de tijolo (negativa em cima dele).
function T.tijolo(x: number, z: number): number
	local largo = math.sqrt((x - T.LARGO.x) ^ 2 + (z - T.LARGO.z) ^ 2) - T.LARGO.raio
	return math.min(largo, perto(x, z, T.TIJOLOS))
end

-- Distância até as trilhas das esquinas (sem contar a volta do lago).
function T.esquina(x: number, z: number): number
	return perto(x, z, T.TRILHAS)
end

-- Distância até a terra batida: volta do lago e trilhas das esquinas.
function T.trilha(x: number, z: number): number
	return math.min(math.abs(T.lago(x, z) - 10) - 5, T.esquina(x, z))
end

-- Distância até o canto do spawn (negativa dentro dele).
function T.canto(x: number, z: number): number
	local c = T.CANTO
	return math.max(c.x - x, c.z - z, (c.corte - (x - c.x) - (z - c.z)) / math.sqrt(2))
end

-- Distância até a calçada das ruas.
function T.beira(x: number, z: number): number
	return math.min(T.MX - math.abs(x), z - T.SUL, T.NORTE - z)
end

local function mistura(a: number, b: number, t: number): number
	return a + (b - a) * math.clamp(t, 0, 1)
end

-- O chão em (x, z): altura (0 = calçada), material e o nível da água, onde há lago.
function T.chao(x: number, z: number): (number, Enum.Material, number?)
	local canto = T.canto(x, z)
	if canto < 1 then
		return -0.9, Enum.Material.Concrete, nil
	end
	local lago = T.lago(x, z)
	if lago < 0 then
		return T.AGUA - 0.6 - math.min(6, -lago * 0.6), Enum.Material.Ground, T.AGUA
	end
	local tijolo = T.tijolo(x, z)
	if tijolo < 0 then
		return -0.9, Enum.Material.Mud, nil
	end
	local trilha = T.trilha(x, z)
	local h, material
	if lago < 5 then
		h = mistura(-2.7, T.TRILHA, lago / 5)
		material = if trilha < 0 then Enum.Material.Mud else Enum.Material.LeafyGrass
	else
		h = mistura(T.TRILHA, -0.2, (lago - 15) / 14)
		local morro = 0
		for _, m in MORROS do
			local d = math.sqrt((x - m[1]) ^ 2 + (z - m[2]) ^ 2) / m[4]
			if d < 1 then
				morro = math.max(morro, m[3] * (1 - d * d) ^ 2)
			end
		end
		h += morro * math.clamp(trilha / 9, 0, 1)
		material = if trilha < 0 then Enum.Material.Mud else Enum.Material.LeafyGrass
	end
	-- encontra a calçada, o tijolo e a mureta do spawn quase no mesmo nível
	h = mistura(-0.2, h, T.beira(x, z) / 9)
	h = mistura(-0.2, h, tijolo / 9)
	h = mistura(-0.2, h, (canto - 1) / 7)
	if tijolo < 1.6 then
		material = Enum.Material.Mud
	end
	return h, material, nil
end

return T
