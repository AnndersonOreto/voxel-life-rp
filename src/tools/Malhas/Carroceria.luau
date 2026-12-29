--!strict
-- Desenha um carro a partir de uma ficha em metros: curvas de altura e largura ao longo do
-- comprimento. Frente em -Z, chão em Y = 0. Cada modelo novo é só uma ficha nova.

local Malha = require(script.Parent.Malha)

local Carroceria = {}

type Curva = { { number } }

-- Curva suave que passa pelos pontos sem passar do ponto (PCHIP).
local function curva(p: Curva, reta: boolean?): (number) -> number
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
		if reta then
			return p[i][2] + (p[i + 1][2] - p[i][2]) * t
		end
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
	facetas: boolean?, -- chapa dobrada: curvas viram retas com vinco em cada ponto
	alturas: { number }?, -- linhas da lateral, 0 a 1
	meios: { number }?, -- linhas do capô, da borda ao meio
	crista: number?, -- quanto o para-lama sobe acima do capô
	pinta: ((string, number, number) -> string?)?, -- (lugar, z, altura) -> outra tinta
	aro: string?, -- "raios" ou "aco"
	cabine: { [string]: any },
	detalhes: (any) -> (),
}

local LADOS = { -1, 1 }

function Carroceria.fazer(f: Ficha): Malha.Obra
	local o = Malha.nova()
	local reto = f.facetas
	local saia, ombro, centro, largura, perfil =
		curva(f.saia, reto), curva(f.ombro, reto), curva(f.centro, reto), curva(f.largura, reto), curva(f.perfil, reto)
	local crista = f.crista or 0.022
	-- com facetas, todo ponto das curvas precisa ser um corte
	local function juntar(lista: { number }, curvas: { Curva }, de: number, ate: number): { number }
		local todos = table.clone(lista)
		if reto then
			for _, c in curvas do
				for _, p in c do
					table.insert(todos, p[1])
				end
			end
		end
		table.sort(todos)
		local novo = {}
		for _, z in todos do
			if z >= de and z <= ate and (#novo == 0 or z - novo[#novo] > 0.004) then
				table.insert(novo, z)
			end
		end
		return novo
	end

	-- meia largura da lataria nesta altura
	local function lado(z: number, y: number): number
		local s, t = saia(z), ombro(z)
		return largura(z) * perfil(math.clamp((y - s) / (t - s), 0, 1))
	end
	local function capo(z: number, s: number): Vector3
		local x = largura(z) * perfil(1)
		local g = s * s * (3 - 2 * s)
		return Vector3.new(x * s, centro(z) + (ombro(z) - centro(z)) * g + crista * math.sin(math.pi * s ^ 3), z)
	end
	-- cortes ao longo do carro: os da ficha e os dos arcos das rodas
	local cortes = {}
	local function corte(z: number, y: number)
		table.insert(cortes, { z = z, y = y, ordem = #cortes })
	end
	local pontos = juntar(f.estacoes, { f.saia, f.ombro, f.centro, f.largura }, f.frente, f.tras)
	for _, z in pontos do
		local livre = true
		for i, c in f.eixos do
			livre = livre and math.abs(z - c) > f.roda[i] + f.arco
		end
		if livre then
			corte(z, saia(z))
		end
	end
	for i, c in f.eixos do
		local raio = f.roda[i] + f.arco
		local arcos = {}
		for k = 0, 12 do
			table.insert(arcos, c - raio * math.cos(math.pi * k / 12))
		end
		if reto then
			for _, p in pontos do
				if math.abs(p - c) < raio - 0.004 then
					table.insert(arcos, p)
				end
			end
			table.sort(arcos)
		end
		corte(c - raio, saia(c - raio))
		for _, a in arcos do
			corte(a, f.roda[i] + math.sqrt(math.max(0, raio ^ 2 - (a - c) ^ 2)))
		end
		corte(c + raio, saia(c + raio))
	end
	table.sort(cortes, function(a, b)
		return if a.z == b.z then a.ordem < b.ordem else a.z < b.z
	end)

	local ALTURAS = f.alturas or { 0, 0.1, 0.26, 0.44, 0.62, 0.78, 0.9, 1 }
	local MEIOS = f.meios or { 0.9, 0.76, 0.56, 0.36, 0.18, 0 }
	local g = {}
	for i, c in cortes do
		local linha = {}
		for _, v in ALTURAS do
			-- a linha segue reta e para na borda do arco
			local y = math.max(c.y, saia(c.z) + (ombro(c.z) - saia(c.z)) * v)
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
		return f.pinta and f.pinta(if j < #ALTURAS then "lado" else "capo", z, j) or "pintura"
	end
	for _, m in { g, Malha.espelho(g) } do
		Malha.grade(o, "lataria", m, cor, fora, f.facetas)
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
		end, f.facetas)
	end

	-- caixas de roda e fundo
	for i, c in f.eixos do
		local r = f.roda[i] + f.arco
		for _, s in LADOS do
			local arco = {}
			-- começa e termina na saia, para a caixa não ficar aberta embaixo
			for k = -1, 13 do
				local a = math.pi * math.clamp(k, 0, 12) / 12
				local y, z = f.roda[i] + r * math.sin(a), c - r * math.cos(a)
				if k < 0 or k > 12 then
					y = saia(z)
				end
				local x = lado(z, y)
				arco[k + 2] = {
					Vector3.new(s * x, y, z),
					Vector3.new(s * (x - 0.035), y - 0.004, z),
					-- por dentro, nunca acima do capô
					Vector3.new(
						s * 0.74,
						math.min(y, capo(z, math.min(1, 0.74 / (largura(z) * perfil(1)))).Y - 0.05),
						z
					),
					Vector3.new(s * 0.5, math.min(y, capo(z, 0.5 / (largura(z) * perfil(1))).Y - 0.05), z),
				}
			end
			local roda = Vector3.new(s * 0.7, f.roda[i], c)
			-- a parede de dentro também fica abaixo do capô
			local topo = math.min(f.roda[i] + r, capo(c - 0.85 * r, 0.4).Y - 0.04, capo(c + 0.85 * r, 0.4).Y - 0.04)
			Malha.grade(o, "arco" .. i .. s, arco, function(_, j)
				return if j == 1 then "pintura" else "preto"
			end, function(p)
				return Vector3.new(0, roda.Y - p.Y, roda.Z - p.Z)
			end)
			Malha.caixa(o, "preto", CFrame.new(s * 0.49, (topo + 0.2) / 2, c), Vector3.new(0.02, topo - 0.2, 1.7 * r))
		end
	end
	Malha.caixa(o, "preto", CFrame.new(0, 0.24, (f.frente + f.tras) / 2), Vector3.new(1, 0.1, f.tras - f.frente - 0.3))
	local entre = f.eixos[2] - f.eixos[1] - 1
	Malha.caixa(o, "preto", CFrame.new(0, 0.235, (f.eixos[1] + f.eixos[2]) / 2), Vector3.new(1.62, 0.1, entre))

	-- cabine: vidros, colunas e teto
	local teto, canto, base, alto, puxa =
		curva(cab.teto, reto),
		curva(cab.canto, reto),
		curva(cab.base, reto),
		curva(cab.alto, reto),
		curva(cab.puxa, reto)
	local fatias =
		juntar(cab.estacoes, { cab.teto, cab.alto, cab.canto, cab.base }, cab.estacoes[1], cab.estacoes[#cab.estacoes])
	local h = {}
	for i, z in fatias do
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
		local z = (fatias[i] + fatias[i + 1]) / 2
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
		return f.pinta and f.pinta("cabine", z, j) or "pintura"
	end
	for _, m in { h, Malha.espelho(h) } do
		Malha.grade(o, "cabine", m, corCabine, function(c)
			return Vector3.new(c.X, c.Y - 0.55, (c.Z - 0.25) * 0.3)
		end, f.facetas)
	end

	-- interior
	local b0, b1 = cab.buraco[1], cab.buraco[2]
	local piso = cab.piso or 0.36
	local dentroX = cab.dentro or 0.65
	Malha.caixa(o, "interior", CFrame.new(0, piso, (b0 + b1) / 2), Vector3.new(dentroX * 2, 0.06, b1 - b0))
	for _, s in LADOS do
		Malha.caixa(
			o,
			"interior",
			CFrame.new(s * (dentroX + 0.03), piso + 0.22, (b0 + b1) / 2),
			Vector3.new(0.05, 0.46, b1 - b0)
		)
		for _, z in cab.bancos or { 0.22 } do
			Malha.caixa(o, "banco", CFrame.new(s * 0.34, piso + 0.11, z), Vector3.new(0.46, 0.16, 0.5))
			Malha.caixa(
				o,
				"banco",
				CFrame.new(s * 0.34, piso + 0.4, z + 0.3) * CFrame.Angles(math.rad(16), 0, 0),
				Vector3.new(0.44, 0.6, 0.12)
			)
		end
	end
	Malha.caixa(o, "interior", CFrame.new(0, piso + 0.34, b0 + 0.1), Vector3.new(dentroX * 2, 0.22, 0.3))
	Malha.caixa(o, "interior", CFrame.new(0, piso + 0.24, b1 - 0.12), Vector3.new(dentroX * 2, 0.5, 0.3))
	local volante = CFrame.new(-0.34, piso + 0.44, (cab.bancos or { 0.22 })[1] - 0.56)
		* CFrame.Angles(math.rad(-22), math.rad(90), 0)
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
			if f.aro == "aco" then
				-- roda de aço com calota pequena
				Malha.torno(o, "aroAco", cf, {
					{ borda - 0.02, a - 0.02 },
					{ borda - 0.05, a * 0.8 },
					{ borda - 0.02, a * 0.6 },
					{ borda - 0.03, 0 },
				}, 24, Vector3.xAxis)
				Malha.torno(
					o,
					"aro",
					cf,
					{ { borda - 0.02, a * 0.42 }, { borda + 0.004, a * 0.36 }, { borda + 0.014, 0 } },
					18,
					Vector3.xAxis
				)
				for k = 0, 7 do
					local furo = cf * CFrame.Angles(2 * math.pi * k / 8, 0, 0) * CFrame.new(borda - 0.026, a * 0.72, 0)
					Malha.caixa(o, "preto", furo, Vector3.new(0.02, 0.03, 0.045))
				end
				continue
			end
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
	-- grade de 4 cantos { {a, b} } na ordem, projetada na lataria; sai = quanto fica para fora
	local serie = 0
	local function painel(
		nome: string,
		q: { { number } },
		onde: (number, number) -> Vector3,
		para: Vector3,
		sai: number
	)
		serie += 1
		local function canto4(k: number): Vector2
			return Vector2.new(q[k][1], q[k][2])
		end
		local function partes(a: number, b: number, c: number, d: number): number
			local maior = math.max((canto4(a) - canto4(b)).Magnitude, (canto4(c) - canto4(d)).Magnitude)
			return math.clamp(math.ceil(maior / 0.05), 1, 12)
		end
		local n, m = partes(1, 2, 4, 3), partes(1, 4, 2, 3)
		local function em(t: number, v: number): Vector3
			local p = canto4(1):Lerp(canto4(2), t):Lerp(canto4(4):Lerp(canto4(3), t), v)
			return onde(p.X, p.Y)
		end
		local grade = {}
		for i = 0, n do
			grade[i + 1] = {}
			for k = 0, m do
				local t, v = i / n, k / m
				-- empurra para fora na direção da chapa naquele ponto
				local du = em(math.min(1, t + 0.05), v) - em(math.max(0, t - 0.05), v)
				local dv = em(t, math.min(1, v + 0.05)) - em(t, math.max(0, v - 0.05))
				local normal = du:Cross(dv)
				normal = if normal.Magnitude < 1e-7 then para else normal.Unit
				if normal:Dot(para) < 0 then
					normal = -normal
				end
				grade[i + 1][k + 1] = em(t, v) + normal * sai
			end
		end
		Malha.grade(o, "painel" .. serie, grade, function()
			return nome
		end, function()
			return para
		end)
	end
	-- cantos em (x, y), visto de frente (-1) ou de trás (1)
	local function painelPonta(nome: string, q: { { number } }, dir: number, sai: number?)
		painel(nome, q, function(x, y)
			return ponta(x, y, dir)
		end, Vector3.new(0, 0, dir), sai or 0.014)
	end
	-- cantos em (z, y), nos dois lados
	local function painelLado(nome: string, q: { { number } }, sai: number?)
		for _, s in LADOS do
			painel(nome, q, function(z, y)
				return Vector3.new(s * lado(z, y), y, z)
			end, Vector3.new(s, 0, 0), sai or 0.014)
		end
	end
	-- cantos em (x, z), em cima do capô ou da tampa, nos dois lados
	local function painelCapo(nome: string, q: { { number } }, sai: number?)
		for _, s in LADOS do
			painel(nome, q, function(x, z)
				local p = capo(z, math.min(1, x / (largura(z) * perfil(1))))
				return Vector3.new(s * p.X, p.Y, p.Z)
			end, Vector3.new(0, 0.9, -0.3).Unit, sai or 0.014)
		end
	end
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
	-- para-choque: faixa com espessura que contorna a ponta e segue pela lateral até z = volta
	local function barra(nome: string, x: number, y0: number, y1: number, dir: number, sai: number, volta: number?)
		local meio = (y0 + y1) / 2
		local caminho: { Vector3 } = {}
		local quina = ponta(x, meio, dir)
		local function lateral(s: number, de: number, ate: number)
			for k = 0, 6 do
				local z = de + (ate - de) * k / 6
				table.insert(caminho, Vector3.new(s * lado(z, meio), meio, z))
			end
		end
		if volta then
			lateral(-1, volta, quina.Z - dir * 0.03)
		end
		for i = 0, 22 do
			local px = -x + 2 * x * i / 22
			local a, b = ponta(px, y0, dir), ponta(px, y1, dir)
			table.insert(caminho, Vector3.new(px, meio, if dir < 0 then math.min(a.Z, b.Z) else math.max(a.Z, b.Z)))
		end
		if volta then
			lateral(1, quina.Z - dir * 0.03, volta)
		end
		local grade = {}
		for i, p in caminho do
			local t = caminho[math.min(#caminho, i + 1)] - caminho[math.max(1, i - 1)]
			local para = Vector3.new(-t.Z * dir, 0, t.X * dir).Unit
			local a, b = Vector3.new(p.X, y0, p.Z), Vector3.new(p.X, y1, p.Z)
			local d = Vector3.new(0, 0.02, 0)
			grade[i] = {
				a - para * 0.06,
				a + para * sai,
				a + para * (sai + 0.015) + d,
				b + para * (sai + 0.015) - d,
				b + para * sai,
				b - para * 0.06,
			}
		end
		Malha.grade(o, "barra" .. y0 .. dir, grade, function()
			return nome
		end, function(c, _, k)
			return if k == 1
				then -Vector3.yAxis
				elseif k == 5 then Vector3.yAxis
				else Vector3.new(c.X * 1.2, 0, c.Z - dir * 1.6)
		end)
	end
	-- risco fino na lateral (fresta de porta)
	local function risco(nome: string, linha: { { number } }, grosso: number)
		for i = 1, #linha - 1 do
			local a, b = linha[i], linha[i + 1]
			local d = Vector2.new(b[1] - a[1], b[2] - a[2]).Unit * grosso / 2
			for _, s in LADOS do
				local function p(z: number, y: number): Vector3
					return Vector3.new(s * (lado(z, y) + (if reto then 0.014 else 0.003)), y, z)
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
		barra = barra,
		painelPonta = painelPonta,
		painelLado = painelLado,
		painelCapo = painelCapo,
		risco = risco,
	})
	return o
end

return Carroceria
