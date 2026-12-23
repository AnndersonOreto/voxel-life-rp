--!strict
-- Natureza em volta da Estação Centro (VOX-29): morros, pedras e mata fechando as duas
-- pontas da linha, o jardim entre a extensão e a rua e o arvoredo do norte. O gerador grava
-- `terreno` no chão; as árvores usam a mesma função, para nascerem no lugar certo.
-- Mesmas coordenadas de EstacaoCentro: trilhos em z = 0, rua em +z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local E = require(script.Parent.EstacaoPecas)
local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local PracaPecas = require(script.Parent.PracaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em

local N = {}

-- Eixo do trilho fora do trecho reto (o teste confere com Ruas).
N.TRILHO = {
	{ -348, 55.5 },
	{ -334, 47.5 },
	{ -320, 41.5 },
	{ -305, 35.5 },
	{ -290, 28.5 },
	{ -275, 22.5 },
	{ -260, 17.5 },
	{ -245, 13.5 },
	{ -229, 9.5 },
	{ -213, 6.5 },
	{ -198, 4.5 },
	{ -182, 2.5 },
	{ -166, 1.5 },
	{ -150, 0.5 },
	{ -140, 0 },
	{ 304, 0 },
	{ 314, 0.5 },
	{ 330, 2.5 },
	{ 346, 4.5 },
	{ 362, 8.5 },
	{ 377, 12.5 },
	{ 392, 17.5 },
	{ 407, 23.5 },
	{ 422, 30.5 },
	{ 436, 37.5 },
	{ 450, 44.5 },
	{ 464, 52.5 },
	{ 478, 60.5 },
}

-- Áreas { x0, x1, z0, z1 }: mata oeste, mata leste (duas), fundos e jardim da extensão.
N.OESTE = { -318, -143, -64, 54 }
N.LESTE = { 303, 392, -52, 50 }
N.LESTE2 = { 392, 466, -30, 50 }
N.FUNDOS = { -143, 303, -78, -23 }
N.JARDIM = { 143, 301, 23, 50 }
N.LINHA = { 142, 304, -23, 23 } -- o leito da linha, na extensão
N.PAVILHAO = { -66, 66, -51, -20 } -- café e memorial: chão sem capim debaixo do piso
N.ALEM = { N.OESTE, N.LESTE, N.LESTE2, N.FUNDOS, N.JARDIM, N.LINHA }

function N.doTrilho(x: number, z: number): number
	local melhor = math.huge
	for i = 1, #N.TRILHO - 1 do
		local a, b = N.TRILHO[i], N.TRILHO[i + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
		melhor = math.min(melhor, math.sqrt((x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2))
	end
	return melhor
end

local function suave(t: number): number
	local q = math.clamp(t, 0, 1)
	return q * q * (3 - 2 * q)
end

local function dentro(a: { number }, x: number, z: number): boolean
	return x >= a[1] and x <= a[2] and z >= a[3] and z <= a[4]
end

-- Altura do chão (0 = calçada). Perto dos trilhos e nas beiras das áreas, o chão de sempre.
function N.altura(x: number, z: number): number
	local d = N.doTrilho(x, z)
	if d < 7.5 and (x < -143 or x > 142) then
		-- leito da linha: um pouco mais fundo, para a brita das ruas aparecer
		return E.CHAO - 0.8 * suave((7.5 - d) / 3)
	end
	local ruido = 0.5 + math.clamp(math.noise(x / 23, z / 23, 3.7) * 1.1, -0.5, 0.5)
	local beira, alto
	if x < -143 then
		beira = math.min(x + 318, z + 64, 54 - z, (-143 - x) * 1.6)
		alto = 4 + 6 * ruido
	elseif x > 303 then
		local norte = if x < 392 then z + 52 else z + 30
		beira = math.min(466 - x, norte, 50 - z, (x - 303) * 1.6)
		if x < 404 then
			beira = math.min(beira, math.max(z + 30, 404 - x)) -- quina entre as duas áreas
		end
		alto = 4 + 6 * ruido
	elseif z < -54 then
		beira = math.min(z + 78, -54 - z)
		alto = 5 * ruido
	else
		return E.CHAO
	end
	return E.CHAO + alto * suave((d - 7.5) / 6.5) * suave(beira / 11)
end

function N.terreno(x: number, z: number): (number, Enum.Material, number?)
	local h = N.altura(x, z)
	local d = N.doTrilho(x, z)
	local material = Enum.Material.Grass
	if d < 9 or dentro(N.LINHA, x, z) or dentro(N.PAVILHAO, x, z) then
		material = Enum.Material.Ground -- sem capim entre os trilhos
	elseif not dentro(N.JARDIM, x, z) and h > E.CHAO + 1 and d < 17 and math.noise(x / 11, z / 11, 9.1) > -0.12 then
		material = Enum.Material.Rock
	elseif dentro(N.JARDIM, x, z) or math.noise(x / 17, z / 17, 1.3) > 0.22 then
		-- grama baixa: no jardim, não fura os caminhos
		material = Enum.Material.LeafyGrass
	end
	return h, material
end

-- Número de 0 a 1 que só depende do lugar.
local function sorte(a: number, b: number, c: number): number
	local v = math.sin(a * 127.1 + b * 311.7 + c * 74.7) * 43758.5453
	return v - math.floor(v)
end

local VERDES = {
	World.folha,
	World.folha:Lerp(World.verde, 0.45),
	World.verde:Lerp(World.folha, 0.35),
	World.lima:Lerp(World.folha, 0.55),
}

local function arvore(o: Kit.Obra, x: number, z: number, s: number, t: number)
	local f = em(o, x, N.altura(x, z), z, t * 360)
	if s < 0.55 then
		PracaPecas.pinheiro(f, 17 + t * 10, 4 + t * 1.6, math.floor(t * 9))
	else
		PracaPecas.frondosa(f, 13 + t * 6, 8 + t * 3, VERDES[math.floor(t * 4) + 1])
	end
end

local function moita(o: Kit.Obra, x: number, z: number, t: number)
	local f = em(o, x, N.altura(x, z), z, t * 360)
	local r = 1.5 + t * 1.2
	f:caixa("Moita", -r, r, -1, r * 0.95, -r, r, VERDES[math.floor(t * 4) + 1], Enum.Material.Grass)
	f:enfeite(
		"Moita",
		r * 0.2,
		r * 1.5,
		-1,
		r * 0.6,
		-r * 0.6,
		r * 0.7,
		VERDES[math.floor(t * 3) + 1],
		Enum.Material.Grass
	)
end

-- Mata de uma área: grade embaralhada de árvores, pedras e moitas.
local function mata(o: Kit.Obra, nome: string, a: { number }, passo: number, livre: (x: number, z: number) -> boolean)
	local g = o:grupo(nome)
	for i = 0, math.floor((a[2] - a[1]) / passo) do
		for k = 0, math.floor((a[4] - a[3]) / passo) do
			local x = a[1] + (i + 0.15 + sorte(i, k, 1) * 0.7) * passo
			local z = a[3] + (k + 0.15 + sorte(i, k, 2) * 0.7) * passo
			local d = N.doTrilho(x, z)
			if not dentro(a, x, z) or d < 12.5 or not livre(x, z) then
				continue
			end
			local s, t = sorte(i, k, 3), sorte(i, k, 4)
			if s < 0.66 then
				arvore(g, x, z, sorte(i, k, 5), t)
			elseif s < 0.84 then
				E.rocha(em(g, x, N.altura(x, z), z), 5 + t * 4, i * 3 + k)
			else
				moita(g, x, z, t)
			end
		end
	end
end

-- Pedras e moitas encostadas nos trilhos, dos dois lados, de um ponto a outro da linha: é
-- por aqui que a mata fecha a saída. O vão do trem (6 de cada lado) fica livre.
local function garganta(o: Kit.Obra, de: number, ate: number)
	local g = o:grupo("Garganta")
	local n = 0
	for i = 1, #N.TRILHO - 1 do
		local a, b = N.TRILHO[i], N.TRILHO[i + 1]
		if math.max(a[1], b[1]) < de or math.min(a[1], b[1]) > ate then
			continue
		end
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local l = math.sqrt(dx * dx + dz * dz)
		local ux, uz = dx / l, dz / l
		local s = 0
		while s < l do
			local x, z = a[1] + ux * s, a[2] + uz * s
			if x > de and x < ate then
				for _, lado in { -1, 1 } do
					n += 1
					local t = sorte(n, lado, 7)
					local r = 12.4 + t * 1.6
					local px, pz = x - uz * lado * r, z + ux * lado * r
					if n % 5 < 3 then
						E.rocha(em(g, px, N.altura(px, pz) + 0.8, pz), 6 + t * 1.8, n)
					else
						moita(g, px, pz, 0.5 + t * 0.5)
					end
				end
			end
			s += 4.6
		end
	end
end

-- Jardim entre a extensão e a grade da rua: gramado, flores, bancos e o caminho da escada.
local function jardim(o: Kit.Obra, descida: { number })
	local g = o:grupo("JardimDaExtensao")
	local y = E.CHAO
	local a, b = descida[1], descida[2]
	g:caixa("Caminho", a, b, y - 1.4, y + 0.12, 24.6, 34, E.PISO, Mat.plaza)
	g:caixa("Caminho", 158, 288, y - 1.4, y + 0.1, 34, 40, E.PISO, Mat.plaza)
	for i, x in { 152, 170, 190, 206, 234, 252, 270, 290 } do
		local t = sorte(i, 3, 1)
		PracaPecas.frondosa(em(g, x, y, 45.4, i * 40), 13 + t * 3, 7.6, VERDES[i % 4 + 1])
	end
	for i, x in { 166, 184, 200, 242, 260, 278 } do
		PracaPecas.hortensia(em(g, x, y, 30.6, i * 50), i)
		PracaPecas.hortensia(em(g, x + 4, y, 29.4, i * 70), i + 3)
	end
	for _, x in { 178, 197, 219, 243, 263 } do
		Moveis.bancoDePraca(em(g, x, y + 0.1, 38.6))
	end
	for _, x in { 161, 180, 198, 220, 243, 261, 280 } do
		PracaPecas.poste(em(g, x, y, 41.4))
	end
	-- cerca-viva atrás da grade da rua
	for i = 0, 9 do
		local x = 146 + i * 15.6
		g:caixa("CercaViva", x, x + 13.4, y - 0.4, y + 3, 48.4, 49.4, World.folha, Enum.Material.Grass)
	end
end

function N.construir(o: Kit.Obra, descida: { number })
	local g = o:grupo("Natureza")
	mata(g, "MataOeste", N.OESTE, 12.5, function(x, z)
		return x < -149 and z < 50
	end)
	mata(g, "MataLeste", N.LESTE, 12.5, function(x, z)
		return x > 308 and z < 47
	end)
	mata(g, "MataLeste", N.LESTE2, 13, function(x, z)
		return z < 45 and x < 460
	end)
	mata(g, "Fundos", N.FUNDOS, 14.5, function(x, z)
		local predio = math.abs(x) < 70 and z > -56
		return not predio and z < -29
	end)
	garganta(g, -262, -146)
	garganta(g, 306, 412)
	jardim(g, descida)
	PatioPecas.noite(g)
end

return N
