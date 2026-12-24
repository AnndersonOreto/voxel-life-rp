--!strict
-- As peças da via expressa de concreto (VOX-31): a pista elevada com muretas, vigas, pilares e
-- muros nas rampas, as luzes do canteiro, os pórticos com placas e os detalhes das alças.
-- A posição e a altura vêm de Alcas e do traçado; aqui só se monta.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Alcas = require(script.Parent.Alcas)
local Pecas = require(script.Parent.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local nova, tira = Pecas.nova, Pecas.tira
local UP = Vector3.yAxis

local Viaduto = {}

Viaduto.CONCRETO = World.cinzaClaro:Lerp(World.branco, 0.4)
Viaduto.JUNTA = World.pedra:Lerp(World.cinza, 0.45)
Viaduto.PASSO = 10 -- comprimento de cada pedaço da pista
Viaduto.VAO = 42 -- entre pilares
Viaduto.MURO_ATE = 8 -- até esta altura a rampa é cheia, com muro dos lados; depois, pilares
Viaduto.EMBAIXO = -2.8 -- fundo das vigas, a partir do perfil da via
Viaduto.PLACA = World.verde:Lerp(World.preto, 0.15)
Viaduto.TAG_LUZ = "LuzNoturna"

-- Ponto do perfil em s, a direção e a esquerda (no plano).
local function ponto(via: any, s: number): (Vector3, Vector3, Vector3)
	local am, ys = via.am, via.ys
	local n = #am
	local passo = am[n].s / math.max(n - 1, 1)
	local f = math.clamp(s / passo, 0, n - 1)
	local i = math.clamp(math.floor(f) + 1, 1, n - 1)
	local t = f - (i - 1)
	local a, b = am[i], am[i + 1]
	local dir = Vector3.new(b.x - a.x, 0, b.z - a.z).Unit
	return Vector3.new(a.x + (b.x - a.x) * t, ys[i] + (ys[i + 1] - ys[i]) * t, a.z + (b.z - a.z) * t),
		dir,
		Pecas.normalEm(dir.X, dir.Z)
end

-- (pos) fica embaixo da pista elevada de alguma via?
function Viaduto.porCima(rede: any, pos: Vector3, folga: number): boolean
	for _, via in rede.vias do
		if via.viaduto then
			local s, d = Alcas.projetar(via.am, pos.X, pos.Z)
			local p = ponto(via, s)
			if d < via.asfalto / 2 + folga and p.Y - pos.Y > 4 then
				return true
			end
		end
	end
	return false
end

type Peca = {
	nome: string,
	lateral: number,
	largura: number,
	espessura: number | ((number, number) -> number),
	topo: number,
	cor: Color3,
	material: Enum.Material?,
	colide: boolean?,
	alterna: boolean?,
}

-- Uma peça comprida de s0 a s1, em pedaços que acompanham a curva e a rampa.
local function corrida(pai: Instance, via: any, s0: number, s1: number, d: Peca)
	if s1 - s0 < 0.5 then
		return
	end
	local n = math.max(1, math.ceil((s1 - s0) / Viaduto.PASSO))
	for k = 1, n do
		local u, v = s0 + (s1 - s0) * (k - 1) / n, s0 + (s1 - s0) * k / n
		local a, da = ponto(via, u)
		local b, db = ponto(via, v)
		local giro = math.acos(math.clamp(da:Dot(db), -1, 1))
		local estica = (math.abs(d.lateral) + d.largura / 2) * math.tan(giro / 2) + 0.05
		local esp = d.espessura
		local espessura = if type(esp) == "function" then esp(u, v) else esp
		tira(
			pai,
			d.nome,
			a,
			b,
			d.largura,
			espessura,
			d.topo + (if d.alterna then (k % 2) * 0.012 else 0),
			d.lateral,
			if k > 1 then estica else 0,
			if k < n then estica else 0,
			d.cor,
			d.material or Mat.built,
			d.colide ~= false
		)
	end
end

local function pasta(pai: Instance, nome: string): Instance
	local f = Instance.new("Folder")
	f.Name = nome
	f.Parent = pai
	return f
end

local function linha(pai: Instance, via: any, s0: number, s1: number, lateral: number, cor: Color3, topo: number)
	corrida(
		pai,
		via,
		s0,
		s1,
		{ nome = "Faixa", lateral = lateral, largura = 0.5, espessura = 0.1, topo = topo, cor = cor, colide = false }
	)
end

local function tracejada(pai: Instance, via: any, s0: number, s1: number, lateral: number, topo: number)
	local s = s0 + 2
	while s + 8 <= s1 - 2 do
		linha(pai, via, s, s + 8, lateral, World.branco, topo)
		s += 16
	end
end

-- Juntas do concreto: um risco escuro de lado a lado.
local function juntas(pai: Instance, via: any, s0: number, s1: number, meia: number, topo: number)
	local s = s0 + 20
	while s < s1 - 6 do
		local p, dir = ponto(via, s)
		tira(pai, "Faixa", p - dir * 0.2, p + dir * 0.2, meia * 2, 0.1, topo, 0, 0, 0, Viaduto.JUNTA, Mat.built, false)
		s += 30
	end
end

local function mureta(pai: Instance, via: any, s0: number, s1: number, lateral: number, base: number)
	local cor = World.cinzaClaro:Lerp(World.branco, 0.35)
	corrida(
		pai,
		via,
		s0,
		s1,
		{ nome = "Mureta", lateral = lateral, largura = 1.7, espessura = 1.6, topo = base + 1.1, cor = cor }
	)
	corrida(
		pai,
		via,
		s0,
		s1,
		{ nome = "Mureta", lateral = lateral, largura = 0.8, espessura = 2.1, topo = base + 3, cor = cor }
	)
end

-- Tambores amarelos na ponta da mureta, onde a alça se separa.
local function tambores(pai: Instance, via: any, s: number, sentido: number, lateral: number)
	local d = if lateral == 0 then 1.4 else 2.2 -- no canteiro, mais finos: a faixa passa rente
	for k = 0, 2 do
		local p, _, esq = ponto(via, s - sentido * (2 + k * 2.6))
		local base = p + esq * lateral + UP * 0.5
		for j, cor in { World.amarelo, World.preto, World.amarelo } do
			local c = Pecas.nova(
				pai,
				"Tambor",
				Vector3.new(1, d, d),
				CFrame.new(base + UP * (j - 0.5)) * CFrame.Angles(0, 0, math.pi / 2),
				cor,
				Mat.built,
				true
			)
			c.Shape = Enum.PartType.Cylinder
		end
	end
end

local function posteDuplo(pai: Instance, via: any, s: number)
	local p, dir, esq = ponto(via, s)
	local m = Instance.new("Model")
	m.Name = "Poste"
	local base = p + UP * 3.4
	local haste = nova(
		m,
		"Haste",
		Vector3.new(0.8, 15, 0.8),
		CFrame.lookAlong(base + UP * 7.5, dir),
		World.cinza,
		Mat.built,
		true
	)
	nova(m, "Braco", Vector3.new(12, 0.5, 0.5), CFrame.lookAlong(base + UP * 14.8, dir), World.cinza, Mat.built, false)
	for _, lado in { 1, -1 } do
		local l = nova(
			m,
			"Lampada",
			Vector3.new(2.4, 0.4, 1.3),
			CFrame.lookAlong(base + UP * 14.4 + esq * lado * 5.4, dir),
			World.quartzo,
			Mat.built,
			false
		)
		Pecas.lampada(l, 40, 1.8, nil, "spot")
	end
	m.PrimaryPart = haste
	CollectionService:AddTag(m, Viaduto.TAG_LUZ)
	m.Parent = pai
end

-- Pórtico de estrada por cima da avenida, com as placas do lado de quem vai em `sentido`.
local function portico(pai: Instance, via: any, s: number, sentido: number, placas: { { any } })
	local p, dir, esq = ponto(via, s)
	local m = Instance.new("Model")
	m.Name = "Portico"
	local meia = via.total / 2 - 1
	local frente = -dir * sentido -- de cara para quem vem
	for _, lado in { 1, -1 } do
		nova(
			m,
			"Coluna",
			Vector3.new(1.2, 26, 1.2),
			CFrame.lookAlong(p + esq * lado * meia + UP * 13, dir),
			World.cinza,
			Mat.built,
			true
		)
	end
	for _, y in { 22, 25.4 } do
		nova(
			m,
			"Viga",
			Vector3.new(meia * 2, 0.7, 0.7),
			CFrame.lookAlong(p + UP * y, dir),
			World.cinza,
			Mat.built,
			false
		)
	end
	for k = -5, 5 do
		nova(
			m,
			"Viga",
			Vector3.new(0.4, 3.4, 0.4),
			CFrame.lookAlong(p + UP * 23.7 + esq * (k * meia / 5.5), dir),
			World.cinza,
			Mat.built,
			false
		)
	end
	local direita = -esq * sentido
	for _, d in placas do
		local c = CFrame.lookAlong(p + direita * d[1] + UP * 22.6 + frente * 0.9, frente)
		nova(
			m,
			"Moldura",
			Vector3.new(d[2] + 0.5, 6.5, 0.3),
			c * CFrame.new(0, 0, 0.15),
			World.branco,
			Mat.built,
			false
		)
		local placa = nova(m, "Placa", Vector3.new(d[2], 6, 0.3), c, Viaduto.PLACA, Mat.built, false)
		Pecas.escrever(placa, d[3], World.branco, { Enum.NormalId.Front })
	end
	m.Parent = pai
end

local function livreParaPilar(rede: any, via: any, s: number): boolean
	local p, _, esq = ponto(via, s)
	for _, lateral in { -28, -17, -8, 0, 8, 17, 28 } do
		local q = p + esq * lateral
		for _, outra in rede.vias do
			if outra ~= via then
				local _, d = Alcas.projetar(outra.am, q.X, q.Z)
				if d < outra.total / 2 + 3.5 then
					return false
				end
			end
		end
	end
	return true
end

function Viaduto.construir(pai: Instance, via: any, rede: any, topo: number)
	local v = via.viaduto
	local o = pasta(pai, "Viaduto")
	local W = via.asfalto
	local tinta = topo + 0.05
	local function alto(s: number): number
		return Alcas.elevacao(v, s)
	end
	-- onde a rampa passa de MURO_ATE (dali em diante, pilares)
	local a0, a1 = v.sobe, v.base
	while alto(a0) < Viaduto.MURO_ATE do
		a0 += 1
	end
	while alto(a1) < Viaduto.MURO_ATE do
		a1 -= 1
	end

	-- pista
	local pista = pasta(o, "Pista")
	corrida(pista, via, v.de - 0.3, v.ate + 0.3, {
		nome = "Asfalto",
		lateral = 0,
		largura = W,
		espessura = 1.6,
		topo = topo,
		cor = Viaduto.CONCRETO,
		material = Mat.sidewalk,
		alterna = true,
	})
	juntas(pista, via, v.de, v.ate, W / 2, tinta - 0.02)
	for _, lado in { 1, -1 } do
		local m = v.mureta[lado]
		linha(pista, via, v.de, v.ate, lado * 1.6, World.amarelo, tinta)
		linha(pista, via, m[1], m[2], lado * (W / 2 - 0.8), World.branco, tinta)
		tracejada(pista, via, v.de, v.ate, lado * W / 4, tinta)
		-- onde a alça ainda está colada
		tracejada(pista, via, v.de, m[1], lado * (W / 2 - 0.8), tinta)
		tracejada(pista, via, m[2], v.ate, lado * (W / 2 - 0.8), tinta)
	end

	-- beiras, muretas e canteiro
	local beira = pasta(o, "Muretas")
	mureta(beira, via, v.de + 8, v.ate - 8, 0, topo)
	tambores(beira, via, v.de + 8, 1, 0)
	tambores(beira, via, v.ate - 8, -1, 0)
	for _, lado in { 1, -1 } do
		local m = v.mureta[lado]
		corrida(beira, via, m[1], m[2], {
			nome = "Borda",
			lateral = lado * (W / 2 + 1),
			largura = 2.2,
			espessura = 2.6,
			topo = topo,
			cor = World.cinzaClaro,
		})
		mureta(beira, via, m[1], m[2], lado * (W / 2 + 1), topo)
		tambores(beira, via, m[1], 1, lado * (W / 2 + 1))
		tambores(beira, via, m[2], -1, lado * (W / 2 + 1))
	end

	-- rampas cheias: muro dos dois lados e o encontro no fim
	local muros = pasta(o, "Muros")
	local pedra = World.cinzaClaro:Lerp(World.pedra, 0.5)
	for _, lado in { 1, -1 } do
		local m = v.mureta[lado]
		for _, r in { { math.max(m[1], v.sobe), a0 }, { a1, math.min(m[2], v.base) } } do
			corrida(muros, via, r[1], r[2], {
				nome = "Muro",
				lateral = lado * (W / 2 + 0.7),
				largura = 1.2,
				espessura = function(p, q)
					return math.max(alto(p), alto(q)) + 4
				end,
				topo = topo - 0.4,
				cor = pedra,
			})
			-- montantes
			local s = r[1] + 6
			while s < r[2] - 2 do
				if alto(s) > 1.5 then
					local p, dir, esq = ponto(via, s)
					local h = alto(s) + 2
					nova(
						muros,
						"Montante",
						Vector3.new(0.6, h, 1.6),
						CFrame.lookAlong(p + esq * lado * (W / 2 + 1.5) + UP * (topo - 1.6 - h / 2), dir),
						World.cinzaClaro,
						Mat.built,
						true
					)
				end
				s += 14
			end
		end
	end
	for _, s in { a0, a1 } do
		local p, dir = ponto(via, s)
		local h = alto(s) + 4
		nova(
			muros,
			"Encontro",
			Vector3.new(W + 4, h, 3),
			CFrame.lookAlong(p + UP * (topo - 1.6 - h / 2), dir),
			World.cinzaClaro,
			Mat.built,
			true
		)
	end

	-- vigas e pilares
	local estrutura = pasta(o, "Estrutura")
	for _, lateral in { -24, -8, 8, 24 } do
		corrida(estrutura, via, a0, a1, {
			nome = "Viga",
			lateral = lateral,
			largura = 3,
			espessura = topo - 1.5 - Viaduto.EMBAIXO,
			topo = topo - 1.5,
			cor = pedra,
		})
	end
	local s = a0 + 26
	while s < a1 - 20 do
		if not livreParaPilar(rede, via, s) then
			s += 3
			continue
		end
		local p, dir, esq = ponto(via, s)
		nova(
			estrutura,
			"Travessa",
			Vector3.new(W - 2, 2.8, 5),
			CFrame.lookAlong(p + UP * (Viaduto.EMBAIXO - 1.4), dir),
			World.cinzaClaro,
			Mat.built,
			true
		)
		local h = alto(s) + Viaduto.EMBAIXO - 2.8 + 6
		for _, lado in { 1, -1 } do
			local c = p + esq * lado * 17 + UP * (Viaduto.EMBAIXO - 2.8 - h / 2)
			local col = nova(
				estrutura,
				"Pilar",
				Vector3.new(h, 5, 5),
				CFrame.lookAlong(c, dir) * CFrame.Angles(0, 0, math.pi / 2),
				World.cinzaClaro,
				Mat.built,
				true
			)
			col.Shape = Enum.PartType.Cylinder
		end
		s += Viaduto.VAO
	end

	-- luzes: em cima, no canteiro; embaixo, onde passa rua
	local luzes = pasta(o, "Luzes")
	local n = math.max(1, math.floor((v.ate - v.de - 40) / 64))
	for k = 0, n do
		posteDuplo(luzes, via, v.de + 20 + (v.ate - v.de - 40) * k / n)
	end
	for _, outra in rede.vias do
		if outra == via then
			continue
		end
		local melhor, qual = math.huge, 0
		for _, a in outra.am do
			local sv, d = Alcas.projetar(via.am, a.x, a.z)
			if d < melhor and alto(sv) > Viaduto.MURO_ATE then
				melhor, qual = d, a.s
			end
		end
		if melhor < 4 then
			for _, ds in { -14, 14 } do
				local q, dir = ponto(outra, qual + ds)
				local sv = Alcas.projetar(via.am, q.X, q.Z)
				local y = ponto(via, sv).Y + Viaduto.EMBAIXO - 0.25
				local m = Instance.new("Model")
				m.Name = "LuzDeBaixo"
				local l = nova(
					m,
					"Lampada",
					Vector3.new(7, 0.5, 1.6),
					CFrame.lookAlong(Vector3.new(q.X, y, q.Z), dir),
					World.quartzo,
					Mat.built,
					false
				)
				Pecas.lampada(l, 30, 1.6, nil, "spot")
				m.PrimaryPart = l
				CollectionService:AddTag(m, Viaduto.TAG_LUZ)
				m.Parent = luzes
			end
		end
	end

	-- placas antes de cada saída
	portico(o, via, v.de - 46, 1, { { 7, 12.6, "PRAIA" }, { 21, 12.6, "ZONA INDUSTRIAL" } })
	portico(o, via, v.ate + 46, -1, { { 7, 12.6, "CENTRO" }, { 21, 12.6, "RUA DO SUL" } })
end

-- O que só as alças têm: a guia do lado de dentro, a linha, as setas e as juntas.
function Viaduto.alca(pai: Instance, via: any, topo: number)
	local W = via.asfalto
	local de, ate = via.solto[1], via.solto[2]
	local s0, s1 = 0, via.comprimento
	for _, c in via.cortes do
		if c.tipo == "no" then
			if c.de <= 1 then
				s0 = math.max(s0, c.ate)
			else
				s1 = math.min(s1, c.de)
			end
		end
	end
	de, ate = math.max(de, s0), math.min(ate, s1)
	local o = pasta(pai, "Alca")
	corrida(o, via, de, ate, {
		nome = "Guia",
		lateral = W / 2 + 0.4,
		largura = 0.8,
		espessura = 2.4,
		topo = 1.2,
		cor = World.cinzaClaro,
	})
	linha(o, via, de, ate, W / 2 - 0.8, World.branco, topo + 0.05)
	juntas(o, via, de, ate, W / 2, topo + 0.03)
	-- a ponta do canteiro entre as duas alças
	for _, lig in { via.inicio or false, via.fim or false } :: { any } do
		if lig and lig.naPonta and lig.sentido > 0 then
			local p, dir = ponto(lig.mae, lig.s)
			nova(
				o,
				"Guia",
				Vector3.new(lig.mae.asfalto - 2 * W + 1.6, 2.4, 0.8),
				CFrame.lookAlong(p + UP * 0, dir),
				World.cinzaClaro,
				Mat.built,
				true
			)
		end
	end
	-- setas no chão
	local s = de + 24
	while s < ate - 20 do
		local a, dir, esq = ponto(via, s)
		tira(o, "Faixa", a, a + dir * 6, 0.9, 0.1, topo + 0.05, 0, 0, 0, World.branco, Mat.built, false)
		for _, lado in { 1, -1 } do
			local ponta = a + dir * 8
			tira(
				o,
				"Faixa",
				ponta - dir * 3 + esq * lado * 2,
				ponta,
				0.9,
				0.1,
				topo + 0.05,
				0,
				0,
				0.2,
				World.branco,
				Mat.built,
				false
			)
		end
		s += 90
	end
end

return Viaduto
