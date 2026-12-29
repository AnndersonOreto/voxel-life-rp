--!strict
-- Desenha um carro a partir de uma ficha em metros: curvas de altura e largura ao longo do
-- comprimento. Frente em -Z, chão em Y = 0. Cada modelo novo é só uma ficha nova.

local Malha = require(script.Parent.Malha)

local Carroceria = {}

type Curva = { { number } }

-- Curva suave que passa pelos pontos sem passar do ponto (PCHIP).
local function curva(p: Curva): (number) -> number
	local n = #p
	local d, m = {}, {}
	for i = 1, n - 1 do
		d[i] = (p[i + 1][2] - p[i][2]) / (p[i + 1][1] - p[i][1])
	end
	m[1], m[n] = d[1], d[n - 1]
	for i = 2, n - 1 do
		m[i] = if d[i - 1] * d[i] <= 0 then 0 else 2 * d[i - 1] * d[i] / (d[i - 1] + d[i])
	end
	return function(x: number): number
		if x <= p[1][1] then
			return p[1][2]
		elseif x >= p[n][1] then
			return p[n][2]
		end
		local i = 1
		while x > p[i + 1][1] do
			i += 1
		end
		local h = p[i + 1][1] - p[i][1]
		local t = (x - p[i][1]) / h
		local t2, t3 = t * t, t * t * t
		return (2 * t3 - 3 * t2 + 1) * p[i][2]
			+ (t3 - 2 * t2 + t) * h * m[i]
			+ (3 * t2 - 2 * t3) * p[i + 1][2]
			+ (t3 - t2) * h * m[i + 1]
	end
end

export type Ficha = {
	frente: number,
	tras: number,
	eixos: { number },
	roda: { number }, -- raio de cada eixo
	pneu: { number }, -- largura de cada eixo
	arco: number, -- folga do arco sobre a roda
	saia: Curva,
	ombro: Curva,
	centro: Curva,
	largura: Curva,
	perfil: Curva, -- largura pela altura (0 saia, 1 ombro)
	estacoes: { number },
	cabine: { [string]: any },
	detalhes: (any) -> (),
}

local LADOS = { -1, 1 }

function Carroceria.fazer(f: Ficha): Malha.Obra
	local o = Malha.nova()
	local saia, ombro, centro, largura, perfil =
		curva(f.saia), curva(f.ombro), curva(f.centro), curva(f.largura), curva(f.perfil)

	-- meia largura da lataria nesta altura
	local function lado(z: number, y: number): number
		local s, t = saia(z), ombro(z)
		return largura(z) * perfil(math.clamp((y - s) / (t - s), 0, 1))
	end
	local function capo(z: number, s: number): Vector3
		local x = largura(z) * perfil(1)
		local g = s * s * (3 - 2 * s)
		return Vector3.new(x * s, centro(z) + (ombro(z) - centro(z)) * g + 0.022 * math.sin(math.pi * s ^ 3), z)
	end
	local eixoDe = function(z: number): (number?, number?)
		for i, c in f.eixos do
			if math.abs(z - c) < f.roda[i] + f.arco then
				return i, c
			end
		end
		return nil, nil
	end

	-- cortes ao longo do carro: os da ficha e os dos arcos das rodas
	local cortes = {}
	for _, z in f.estacoes do
		if eixoDe(z) == nil then
			table.insert(cortes, { z = z, y = saia(z) })
		end
	end
	for i, c in f.eixos do
		local r = f.roda[i] + f.arco
		table.insert(cortes, { z = c - r - 0.0004, y = saia(c - r) })
		table.insert(cortes, { z = c + r + 0.0004, y = saia(c + r) })
		for k = 0, 12 do
			local a = math.pi * k / 12
			table.insert(cortes, { z = c - r * math.cos(a), y = f.roda[i] + r * math.sin(a) })
		end
	end
	table.sort(cortes, function(a, b)
		return a.z < b.z
	end)

	local ALTURAS = { 0, 0.1, 0.26, 0.44, 0.62, 0.78, 0.9, 1 }
	local MEIOS = { 0.9, 0.76, 0.56, 0.36, 0.18, 0 }
	local g = {}
	for i, c in cortes do
		local linha = {}
		for _, v in ALTURAS do
			local y = c.y + (ombro(c.z) - c.y) * v
			table.insert(linha, Vector3.new(lado(c.z, y), y, c.z))
		end
		for _, s in MEIOS do
			table.insert(linha, capo(c.z, s))
		end
		g[i] = linha
	end
	local function fora(c: Vector3): Vector3
		return Vector3.new(c.X, c.Y - 0.45, c.Z * 0.12)
	end
	local cab = f.cabine
	local function cor(i: number, j: number): string?
		local z = (cortes[i].z + cortes[i + 1].z) / 2
		if j >= #ALTURAS + 2 and z > cab.buraco[1] and z < cab.buraco[2] then
			return nil
		end
		if j == 1 and z > f.eixos[1] + 0.3 and z < f.eixos[2] - 0.3 then
			return "preto"
		end
		return "pintura"
	end
	for _, m in { g, Malha.espelho(g) } do
		Malha.grade(o, "lataria", m, cor, fora)
	end
	-- pontas
	for _, i in { 1, #g } do
		local a, b = {}, {}
		for j = 1, #ALTURAS + #MEIOS do
			a[j] = g[i][j]
			b[j] = Vector3.new(-a[j].X, a[j].Y, a[j].Z)
		end
		local meio = {}
		for j, v in a do
			meio[j] = Vector3.new(0, v.Y, v.Z)
		end
		Malha.grade(o, "lataria", { a, meio, b }, function()
			return "pintura"
		end, function()
			return Vector3.new(0, 0, if i == 1 then -1 else 1)
		end)
	end

	-- caixas de roda e fundo
	for i, c in f.eixos do
		local r = f.roda[i] + f.arco
		for _, s in LADOS do
			local arco = {}
			for k = 0, 12 do
				local a = math.pi * k / 12
				local y, z = f.roda[i] + r * math.sin(a), c - r * math.cos(a)
				local x = lado(z, y)
				arco[k + 1] = {
					Vector3.new(s * x, y, z),
					Vector3.new(s * (x - 0.035), y - 0.004, z),
					Vector3.new(s * 0.5, y, z),
				}
			end
			local roda = Vector3.new(s * 0.7, f.roda[i], c)
			Malha.grade(o, "arco" .. i .. s, arco, function(_, j)
				return if j == 1 then "pintura" else "preto"
			end, function(p)
				return Vector3.new(0, roda.Y - p.Y, roda.Z - p.Z)
			end)
			Malha.caixa(
				o,
				"preto",
				CFrame.new(s * 0.49, (f.roda[i] + r + 0.2) / 2, c),
				Vector3.new(0.02, f.roda[i] + r - 0.2, 1.7 * r)
			)
		end
	end
	Malha.caixa(o, "preto", CFrame.new(0, 0.24, (f.frente + f.tras) / 2), Vector3.new(1, 0.1, f.tras - f.frente - 0.3))
	local entre = f.eixos[2] - f.eixos[1] - 1
	Malha.caixa(o, "preto", CFrame.new(0, 0.235, (f.eixos[1] + f.eixos[2]) / 2), Vector3.new(1.62, 0.1, entre))

	-- cabine: vidros, colunas e teto
	local teto, canto, base, alto, puxa =
		curva(cab.teto), curva(cab.canto), curva(cab.base), curva(cab.alto), curva(cab.puxa)
	local h = {}
	for i, z in cab.estacoes do
		local xb, xt, yt = base(z), canto(z), alto(z)
		local cinta = ombro(z) + cab.cinta
		local yb = math.min(cinta - 0.07, yt)
		local linha = {}
		local function ponto(x: number, y: number)
			table.insert(linha, Vector3.new(x, y, z + puxa(z) * (x / xb) ^ 2))
		end
		for _, y in { yb, math.min(cinta, yt), math.max(math.min(cinta, yt), yt - cab.friso), yt } do
			local t = if yt - yb < 0.001 then 1 else (y - yb) / (yt - yb)
			ponto(xb + (xt - xb) * t + 0.022 * math.sin(math.pi * t), y)
		end
		for _, s in { 0.9, 0.66, 0.33, 0 } do
			ponto(xt * s, yt + (teto(z) - yt) * (1 - s ^ 2.4))
		end
		h[i] = linha
	end
	local function dentro(z: number, faixa: { number }): boolean
		return z > faixa[1] and z < faixa[2]
	end
	local function corCabine(i: number, j: number): string?
		local z = (cab.estacoes[i] + cab.estacoes[i + 1]) / 2
		if j == 2 then
			for _, v in cab.janelas do
				if dentro(z, v) then
					return "vidro"
				end
			end
			if dentro(z, cab.coluna) then
				return "preto"
			end
		elseif j >= 5 then
			if dentro(z, cab.parabrisa) or dentro(z, cab.vigia) then
				return "vidro"
			elseif z < cab.parabrisa[1] or (cab.grade and dentro(z, cab.grade)) then
				return "preto"
			end
		end
		return "pintura"
	end
	for _, m in { h, Malha.espelho(h) } do
		Malha.grade(o, "cabine", m, corCabine, function(c)
			return Vector3.new(c.X, c.Y - 0.55, (c.Z - 0.25) * 0.3)
		end)
	end

	-- interior
	local b0, b1 = cab.buraco[1], cab.buraco[2]
	Malha.caixa(o, "interior", CFrame.new(0, 0.36, (b0 + b1) / 2), Vector3.new(1.3, 0.06, b1 - b0))
	for _, s in LADOS do
		Malha.caixa(o, "interior", CFrame.new(s * 0.68, 0.58, (b0 + b1) / 2), Vector3.new(0.05, 0.46, b1 - b0))
		Malha.caixa(o, "banco", CFrame.new(s * 0.34, 0.47, 0.22), Vector3.new(0.46, 0.16, 0.5))
		Malha.caixa(
			o,
			"banco",
			CFrame.new(s * 0.34, 0.76, 0.52) * CFrame.Angles(math.rad(16), 0, 0),
			Vector3.new(0.44, 0.6, 0.12)
		)
	end
	Malha.caixa(o, "interior", CFrame.new(0, 0.7, b0 + 0.1), Vector3.new(1.3, 0.22, 0.3))
	Malha.caixa(o, "interior", CFrame.new(0, 0.6, b1 - 0.12), Vector3.new(1.3, 0.5, 0.3))
	local volante = CFrame.new(-0.34, 0.8, b0 + 0.36) * CFrame.Angles(math.rad(-22), math.rad(90), 0)
	Malha.torno(
		o,
		"preto",
		volante,
		{ { -0.014, 0.165 }, { 0, 0.18 }, { 0.014, 0.165 }, { 0, 0.15 }, { -0.014, 0.165 } },
		16
	)

	-- rodas
	for i, z in f.eixos do
		for _, s in LADOS do
			local r, w = f.roda[i], f.pneu[i]
			local x = lado(z, f.roda[i] + r * 0.9) - w / 2 - 0.045
			local cf = CFrame.new(s * x, r, z) * CFrame.Angles(0, if s < 0 then math.pi else 0, 0)
			local a = r * 0.77
			Malha.torno(o, "pneu", cf, {
				{ -w / 2, a },
				{ -w / 2, r - 0.035 },
				{ -w / 2 + 0.03, r },
				{ w / 2 - 0.03, r },
				{ w / 2, r - 0.035 },
				{ w / 2 - 0.004, a },
			}, 26)
			local borda = w / 2 - 0.006
			Malha.torno(
				o,
				"aro",
				cf,
				{ { borda, a + 0.004 }, { borda, a - 0.02 }, { borda - 0.1, a - 0.035 } },
				26,
				Vector3.xAxis
			)
			Malha.torno(o, "preto", cf, { { borda - 0.1, a }, { borda - 0.1, 0 } }, 20, Vector3.xAxis)
			Malha.torno(o, "disco", cf, { { borda - 0.085, a * 0.72 }, { borda - 0.085, 0 } }, 20, Vector3.xAxis)
			Malha.torno(
				o,
				"aro",
				cf,
				{ { borda - 0.03, 0.055 }, { borda - 0.02, 0.04 }, { borda - 0.02, 0 } },
				10,
				Vector3.xAxis
			)
			for k = 0, 4 do
				for _, d in LADOS do
					local raio = cf * CFrame.Angles(2 * math.pi * k / 5 + d * 0.15, 0, 0)
					local p = raio
						* CFrame.new(borda - 0.028, (a - 0.02) / 2 + 0.02, 0)
						* CFrame.Angles(d * -0.09, 0, 0)
					Malha.caixa(o, "aro", p, Vector3.new(0.024, a - 0.055, 0.034))
				end
			end
		end
	end

	-- acha a lataria olhando de frente (dir = -1) ou de trás (dir = 1)
	local function ponta(x: number, y: number, dir: number): Vector3
		local perto, longe = 0, if dir < 0 then f.frente else f.tras
		local function cobre(z: number): boolean
			return y >= saia(z) and y <= ombro(z) and lado(z, y) >= math.abs(x)
		end
		if not cobre(longe) then
			for _ = 1, 22 do
				local meio = (perto + longe) / 2
				if cobre(meio) then
					perto = meio
				else
					longe = meio
				end
			end
		end
		return Vector3.new(x, y, longe)
	end
	-- adesivo que acompanha a curva da frente ou de trás
	local function placa(nome: string, x0: number, x1: number, y0: number, y1: number, dir: number, sai: number?)
		local grade, n = {}, math.max(2, math.ceil((x1 - x0) / 0.08))
		for i = 0, n do
			grade[i + 1] = {}
			local x = x0 + (x1 - x0) * i / n
			for k = 0, 2 do
				local p = ponta(x, y0 + (y1 - y0) * k / 2, dir)
				local empurra = Vector3.new(x * 0.7, 0, dir).Unit * (sai or 0.01)
				grade[i + 1][k + 1] = p + empurra
			end
		end
		Malha.grade(o, "placa" .. nome .. x0 .. y0 .. dir, grade, function()
			return nome
		end, function(c)
			return Vector3.new(c.X, 0, dir)
		end)
	end
	-- risco fino na lateral (fresta de porta)
	local function risco(nome: string, pontos: { { number } }, grosso: number)
		for i = 1, #pontos - 1 do
			local a, b = pontos[i], pontos[i + 1]
			local d = Vector2.new(b[1] - a[1], b[2] - a[2]).Unit * grosso / 2
			for _, s in LADOS do
				local function p(z: number, y: number): Vector3
					return Vector3.new(s * (lado(z, y) + 0.003), y, z)
				end
				local grade = {}
				for k = 0, 6 do
					local z, y = a[1] + (b[1] - a[1]) * k / 6, a[2] + (b[2] - a[2]) * k / 6
					grade[k + 1] = { p(z - d.Y, y + d.X), p(z + d.Y, y - d.X) }
				end
				Malha.grade(o, "risco" .. i .. s, grade, function()
					return nome
				end, function()
					return Vector3.new(s, 0, 0)
				end)
			end
		end
	end
	f.detalhes({
		obra = o,
		capo = capo,
		lado = lado,
		ponta = ponta,
		placa = placa,
		risco = risco,
	})
	return o
end

return Carroceria
