--!strict
-- O traçado das Minas (VOX-26): os salões, as galerias e as rampas dos três níveis, cavados no
-- terreno da montanha. É uma conta só: dado um ponto, quanto falta para a rocha. Daí saem o
-- terreno, os lugares dos blocos de minério e os testes.
--
-- Coordenadas da obra: x ao longo da estrada, z para dentro da montanha (0 na beira da
-- estrada), y = 0 no pátio.

local T = {}

export type Sala = {
	nome: string,
	c: Vector3,
	rx: number,
	rz: number,
	alto: number,
	nivel: number,
}
export type Galeria = { a: Vector3, b: Vector3, meia: number, alto: number, nivel: number, escoras: number? }

T.NIVEIS = { 0, -32, -72 }

local function v(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local N2, N3 = T.NIVEIS[2], T.NIVEIS[3]

T.SALAS = {
	{ nome = "salao_1", c = v(0, 0, 92), rx = 41, rz = 30, alto = 24, nivel = 1 },
	{ nome = "leste_1", c = v(86, 0, 90), rx = 20, rz = 18, alto = 16, nivel = 1 },
	{ nome = "oeste_1", c = v(-82, 0, 78), rx = 20, rz = 20, alto = 17, nivel = 1 },
	{ nome = "salao_2", c = v(60, N2, 98), rx = 38, rz = 24, alto = 20, nivel = 2 },
	{ nome = "leste_2", c = v(122, N2, 70), rx = 17, rz = 16, alto = 15, nivel = 2 },
	{ nome = "oeste_2", c = v(-24, N2, 104), rx = 21, rz = 18, alto = 17, nivel = 2 },
	{ nome = "salao_3", c = v(-52, N3, 112), rx = 46, rz = 36, alto = 28, nivel = 3 },
	{ nome = "leste_3", c = v(34, N3, 118), rx = 20, rz = 18, alto = 17, nivel = 3 },
} :: { Sala }

T.GALERIAS = {
	{ a = v(0, 0, 28), b = v(0, 0, 68), meia = 8, alto = 14, nivel = 1, escoras = 8 },
	{ a = v(36, 0, 92), b = v(70, 0, 92), meia = 7, alto = 13, nivel = 1, escoras = 9 },
	{ a = v(-36, 0, 90), b = v(-66, 0, 80), meia = 7, alto = 13, nivel = 1, escoras = 9 },
	{ a = v(-14, 0, 112), b = v(-14, 0, 140), meia = 7, alto = 13, nivel = 1, escoras = 9 },
	-- rampa do nível 1 ao 2
	{ a = v(-14, 0, 140), b = v(92, N2, 140), meia = 7, alto = 13, nivel = 2, escoras = 11 },
	{ a = v(92, N2, 140), b = v(92, N2, 108), meia = 7, alto = 13, nivel = 2, escoras = 11 },
	{ a = v(26, N2, 96), b = v(-8, N2, 100), meia = 7, alto = 13, nivel = 2, escoras = 10 },
	{ a = v(94, N2, 90), b = v(110, N2, 78), meia = 6.5, alto = 12, nivel = 2 },
	{ a = v(48, N2, 80), b = v(48, N2, 56), meia = 7, alto = 13, nivel = 2, escoras = 10 },
	-- rampa do nível 2 ao 3
	{ a = v(48, N2, 56), b = v(-66, N3, 56), meia = 7, alto = 13, nivel = 3, escoras = 13 },
	{ a = v(-66, N3, 56), b = v(-66, N3, 86), meia = 7, alto = 13, nivel = 3, escoras = 13 },
	{ a = v(-10, N3, 112), b = v(18, N3, 117), meia = 6.5, alto = 12, nivel = 3, escoras = 14 },
} :: { Galeria }

-- O lago do nível 3: centro, raios e fundo.
T.LAGO = { c = v(-76, N3, 126), rx = 15, rz = 12, fundo = 5 }

-- O elevador atravessa os três níveis no mesmo x e z.
T.ELEVADOR = v(-28, 0, 111)

T.CASCA = 9 -- quanto de rocha garante em volta das cavernas
T.FACE = 49 -- daqui para dentro a montanha é maciça; antes, só cava

local function ruido(p: Vector3): number
	return math.noise(p.X / 11, p.Y / 9, p.Z / 11 + 31.7) * 2.6 - 0.7
end

-- Quanto falta para sair da sala: negativo = dentro dela (ar).
local function daSala(s: Sala, p: Vector3, n: number): number
	local dx, dz = (p.X - s.c.X) / s.rx, (p.Z - s.c.Z) / s.rz
	local r = math.sqrt(dx * dx + dz * dz)
	local lado = (r - 1) * math.min(s.rx, s.rz)
	local teto = s.c.Y + s.alto * math.sqrt(math.max(0.12, 1 - 0.7 * math.min(r, 1) ^ 2))
	return math.max(lado + n, s.c.Y - p.Y, p.Y - teto + n)
end

-- A posição na galeria (0 a 1) e a distância do meio dela.
function T.naGaleria(g: Galeria, x: number, z: number): (number, number)
	local dx, dz = g.b.X - g.a.X, g.b.Z - g.a.Z
	local t = math.clamp(((x - g.a.X) * dx + (z - g.a.Z) * dz) / (dx * dx + dz * dz), 0, 1)
	return t, math.sqrt((x - g.a.X - dx * t) ^ 2 + (z - g.a.Z - dz * t) ^ 2)
end

local function daGaleria(g: Galeria, p: Vector3, n: number): number
	local t, d = T.naGaleria(g, p.X, p.Z)
	local chao = g.a.Y + (g.b.Y - g.a.Y) * t
	local teto = chao + g.alto - 3 * math.min(d / g.meia, 1) ^ 2
	return math.max(d - g.meia + n, chao - p.Y, p.Y - teto + n)
end

-- Quantos studs de rocha há no ponto: 0 ou menos = ar. E o nível da caverna mais perto.
function T.rocha(p: Vector3): (number, number)
	local n = ruido(p)
	local menor, nivel = math.huge, 1
	for _, s in T.SALAS do
		local d = daSala(s, p, n)
		if d < menor then
			menor, nivel = d, s.nivel
		end
	end
	for _, g in T.GALERIAS do
		local d = daGaleria(g, p, n)
		if d < menor then
			menor, nivel = d, g.nivel
		end
	end
	return menor, nivel
end

function T.noLago(x: number, z: number, folga: number?): boolean
	local l = T.LAGO
	local f = folga or 0
	return ((x - l.c.X) / (l.rx + f)) ^ 2 + ((z - l.c.Z) / (l.rz + f)) ^ 2 < 1
end

-- A caixa que contém tudo: x0, x1, y0, y1, z0, z1.
function T.caixa(): { number }
	local c = { math.huge, -math.huge, math.huge, -math.huge, math.huge, -math.huge }
	local function junta(p: Vector3, rx: number, alto: number, rz: number)
		c[1], c[2] = math.min(c[1], p.X - rx), math.max(c[2], p.X + rx)
		c[3], c[4] = math.min(c[3], p.Y), math.max(c[4], p.Y + alto)
		c[5], c[6] = math.min(c[5], p.Z - rz), math.max(c[6], p.Z + rz)
	end
	for _, s in T.SALAS do
		junta(s.c, s.rx, s.alto, s.rz)
	end
	for _, g in T.GALERIAS do
		junta(g.a, g.meia, g.alto, g.meia)
		junta(g.b, g.meia, g.alto, g.meia)
	end
	return c
end

---------------------------------------------------------------------------------------------
-- Minérios: em volta das salas, na parede, onde não abre uma galeria

export type Minerio = { nivel: number, tipo: string, p: Vector3, olha: Vector3 }

-- sala -> os tipos, na ordem em volta dela
local VEIOS: { [string]: { string } } = {
	salao_1 = { "pedra", "carvao", "pedra", "carvao", "pedra", "carvao" },
	leste_1 = { "carvao", "pedra", "carvao" },
	oeste_1 = { "pedra", "carvao", "carvao" },
	salao_2 = { "ferro", "carvao", "ferro", "ferro" },
	leste_2 = { "ferro", "ferro", "carvao" },
	oeste_2 = { "ferro", "carvao", "ferro" },
	salao_3 = { "ferro", "ouro", "ferro", "ouro", "ouro" },
	leste_3 = { "ouro" },
}
T.PASSO = 9.5 -- distância entre dois blocos vizinhos

function T.minerios(): { Minerio }
	local lista: { Minerio } = {}
	for _, s in T.SALAS do
		local volta = math.pi * (s.rx + s.rz)
		local n = math.floor(volta / T.PASSO)
		local k = 0
		for i = 0, n - 1 do
			local a = i / n * math.pi * 2 + 0.35
			local dir = Vector3.new(math.cos(a) * s.rx, 0, math.sin(a) * s.rz).Unit
			local alto = if i % 4 == 2 and s.alto > 16 then 6.6 else 2.2
			local r, achou = 4, nil :: number?
			while r < s.rx + s.rz do
				local d = T.rocha(s.c + dir * r + Vector3.yAxis * alto)
				if d >= 0 then
					achou = r
					break
				end
				r += 0.5
			end
			if not achou or achou > math.max(s.rx, s.rz) + 3 then
				continue -- ali começa uma galeria
			end
			local p = s.c + dir * (achou + 0.3) + Vector3.yAxis * alto
			-- rocha maciça atrás, longe da boca de uma galeria, do lago e do elevador
			local perto = false
			for _, l in { -1, 1 } do
				local lado = Vector3.new(-dir.Z, 0, dir.X) * l * 5
				perto = perto or T.rocha(p + dir * 5 + lado) <= 0
			end
			local e = p - T.ELEVADOR
			if perto or T.rocha(p + dir * 6) <= 0 or T.noLago(p.X, p.Z, 5) then
				continue
			end
			if Vector3.new(e.X, 0, e.Z).Magnitude < 9 then
				continue
			end
			k += 1
			local tipos = VEIOS[s.nome]
			table.insert(lista, { nivel = s.nivel, tipo = tipos[(k - 1) % #tipos + 1], p = p, olha = -dir })
		end
	end
	return lista
end

---------------------------------------------------------------------------------------------
-- Terreno

T.MATERIAIS = { Enum.Material.Rock, Enum.Material.Slate, Enum.Material.Basalt }
T.CHAO = { Enum.Material.Ground, Enum.Material.Ground, Enum.Material.Slate }

-- Cava as Minas no terreno. Pode rodar de novo: a rocha em volta é refeita antes.
function T.cavar(cf: CFrame, terrain: Terrain)
	local V = 4
	local c = T.caixa()
	local f = T.CASCA
	local de, ate = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, x in { c[1] - f, c[2] + f } do
		for _, z in { c[5] - 4, c[6] + f } do
			for _, y in { c[3] - T.LAGO.fundo - f, c[4] + f } do
				local w = cf * Vector3.new(x, y, z)
				de, ate = de:Min(w), ate:Max(w)
			end
		end
	end
	local x0, z0 = math.floor(de.X / V) * V, math.floor(de.Z / V) * V
	local y0, y1 = math.floor(de.Y / V) * V, math.ceil(ate.Y / V) * V
	local LADO = 64
	for bx = x0, ate.X, LADO do
		for bz = z0, ate.Z, LADO do
			local regiao = Region3.new(Vector3.new(bx, y0, bz), Vector3.new(bx + LADO, y1, bz + LADO))
			local mats, occ = terrain:ReadVoxels(regiao, V)
			for i = 1, LADO // V do
				for m = 1, LADO // V do
					local base = cf:PointToObjectSpace(Vector3.new(bx + (i - 0.5) * V, y0 + V / 2, bz + (m - 0.5) * V))
					if base.X < c[1] - f or base.X > c[2] + f or base.Z < c[5] - 4 or base.Z > c[6] + f then
						continue
					end
					local lago = T.noLago(base.X, base.Z)
					for k = 1, (y1 - y0) // V do
						local p = base + Vector3.yAxis * (k - 1) * V
						local d, nivel = T.rocha(p)
						if lago and p.Y < T.LAGO.c.Y + 6 then
							d = T.LAGO.c.Y - T.LAGO.fundo - p.Y
							nivel = 3
						end
						local velho = mats[i][k][m]
						if d <= 0 then
							mats[i][k][m], occ[i][k][m] = Enum.Material.Air, 0
							if lago and p.Y < T.LAGO.c.Y - 0.5 then
								mats[i][k][m], occ[i][k][m] = Enum.Material.Water, 1
							end
						elseif d < T.CASCA then
							local cheio = math.clamp(d / V, 0.02, 1)
							if p.Z < T.FACE then
								-- na encosta: não põe rocha onde era céu
								cheio = math.min(cheio, occ[i][k][m])
								if velho == Enum.Material.Air or cheio <= 0 then
									continue
								end
							end
							-- o chão das galerias é de terra batida
							local piso = T.rocha(p + Vector3.yAxis * (V + 0.5)) <= 0
							mats[i][k][m] = if piso then T.CHAO[nivel] else T.MATERIAIS[nivel]
							occ[i][k][m] = cheio
						end
					end
				end
			end
			terrain:WriteVoxels(regiao, V, mats, occ)
			task.wait()
		end
	end
end

return T
