--!strict
-- O terreno em volta de uma casa da Rua das Mansões (VOX-30): muros nas divisas, portões,
-- entrada de carros, caminho, piscina, jardim e o que mais a ficha pedir. Tudo em coordenadas
-- da parcela (veja Lotes/Parcela.luau), com y = 0 no piso da casa. As casas do Residencial usam
-- o mesmo quintal com o campo `bairro`: sem muro nem portão, com o gramado da frente aberto.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cerca = require(script.Parent.CasaCerca)
local J = require(script.Parent.MansaoJardim)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local P = require(script.Parent.PrefeituraPecas)
local Parcela = require(script.Parent.Parent.Lotes.Parcela)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local RuaDasMansoes = require(script.Parent.Parent.Lotes.RuaDasMansoes)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local GRAMA = Enum.Material.Grass
local em = P.em

local Quintal = {}

Quintal.MURO = 1.6 -- da beira da calçada até o meio do muro da frente
Quintal.CALCADA = 8

type Area = { number }

export type Ficha = {
	sobe: number, -- quanto o piso da casa fica acima da calçada, no meio da frente
	muro: { frente: string, lados: string, cor: Color3, fundura: number? },
	portao: number, -- x do portão de pedestres
	caminho: { estilo: string, largura: number, pontos: { { number } } },
	-- entradas de carros: x, largura, até que z vai a rampa e o piso dela
	carros: { { x: number, w: number, ate: number, estilo: string } },
	pisos: { { any } }?, -- { x0, x1, z0, z1, estilo }
	curvas: { { pontos: { { number } }, w: number, estilo: string } }?,
	piscina: {
		forma: string,
		x: number,
		z: number,
		w: number,
		d: number,
		deck: Area, -- em coordenadas da parcela
		estilo: string,
		azulejo: Color3?,
		borda: Color3?,
	}?,
	bairro: Cerca.Ficha?, -- casa de subúrbio: cerca baixa ou nenhuma na frente
	largo: boolean?, -- o largo entre o balão de retorno e os portões (só no fim da rua)
	nivel: { z: number, y: number, escada: number }?, -- fundo do terreno mais alto ou mais baixo
	itens: { { any } }?, -- { tipo, x, z, graus }
	arvores: { { any } }?, -- { tipo, x, z }
	canteiros: { { any } }?, -- { x0, x1, z0, z1, planta }
	jardim: { borda: { string }, arvores: { string }, fila: number, frente: { string }, casa: { string } },
}

local function sinal(n: number): number
	return if n >= 0 then 1 else -1
end

-- Altura da calçada em x, contada do piso da casa.
local function rua(p: Parcela.Parcela, f: Ficha, x: number): number
	local _, h = Parcela.frente(p, x)
	return h - f.sobe
end

local function nivel(f: Ficha, z: number): number
	return if f.nivel and z > f.nivel.z then f.nivel.y else 0
end

local function formaDe(f: Ficha): (J.Forma?, number)
	local q = f.piscina
	if not q then
		return nil, 0
	end
	return J.forma(q.forma, q.w, q.d), nivel(f, q.z)
end

-- Escada do portão de pedestres: até onde vai (a partir da beira da calçada).
local function escadaDoPortao(p: Parcela.Parcela, f: Ficha): (number, number, number)
	local x = f.portao
	local beira = Parcela.frente(p, x)
	local h = rua(p, f, x)
	local n = if math.abs(h) < 0.5 then 0 else math.ceil(math.abs(h))
	return beira, h, beira + 2.6 + n * 1.3
end

-- Trechos retos do caminho até a porta, sem sobreposição: { x0, x1, z0, z1 }.
local function trechos(p: Parcela.Parcela, f: Ficha): { Area }
	local _, _, fim = escadaDoPortao(p, f)
	local w = f.caminho.largura / 2
	local lista: { Area } = {}
	local a = { f.portao, fim }
	for i, b in f.caminho.pontos do
		local ultimo = i == #f.caminho.pontos
		if math.abs(b[1] - a[1]) < 0.05 then
			local s = sinal(b[2] - a[2])
			local z0 = if i == 1 then a[2] else a[2] + s * w
			local z1 = if ultimo then b[2] else b[2] + s * w
			table.insert(lista, { a[1] - w, a[1] + w, math.min(z0, z1), math.max(z0, z1) })
		else
			local s = sinal(b[1] - a[1])
			local x0 = a[1] + s * w
			local x1 = if ultimo then b[1] else b[1] + s * w
			table.insert(lista, { math.min(x0, x1), math.max(x0, x1), a[2] - w, a[2] + w })
		end
		a = b
	end
	return lista
end

-- Distância de (x, z) a uma linha de pontos.
local function atePontos(pontos: { { number } }, x: number, z: number): number
	local melhor = math.huge
	for i = 1, #pontos - 1 do
		local a, b = pontos[i], pontos[i + 1]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / math.max(dx * dx + dz * dz, 1e-6), 0, 1)
		melhor = math.min(melhor, math.sqrt((x - a[1] - t * dx) ^ 2 + (z - a[2] - t * dz) ^ 2))
	end
	return melhor
end

local function dentroDe(a: Area, x: number, z: number, folga: number): boolean
	return x > a[1] - folga and x < a[2] + folga and z > a[3] - folga and z < a[4] + folga
end

-- Tudo o que é pavimento ou construção no chão.
local function duros(p: Parcela.Parcela, f: Ficha, casa: { Area }): { Area }
	local lista = trechos(p, f)
	for _, a in casa do
		table.insert(lista, a)
	end
	for _, a in f.pisos or {} do
		table.insert(lista, { a[1], a[2], a[3], a[4] })
	end
	if f.piscina then
		table.insert(lista, f.piscina.deck)
	end
	return lista
end

-- O chão do terreno, para Predios.gerar: altura (0 = piso da casa) e material.
function Quintal.terreno(p: Parcela.Parcela, f: Ficha, casa: { Area }): (number, number) -> (number?, Enum.Material)
	local cheios = duros(p, f, casa)
	local concreto = Enum.Material.Concrete
	local _, _, fimDaEscada = escadaDoPortao(p, f)
	return function(x: number, z: number): (number?, Enum.Material)
		if Parcela.dentro(p, x, z) < -0.5 then
			return nil, GRAMA
		end
		local beira = Parcela.frente(p, x)
		local h = rua(p, f, x)
		-- rampas dos carros e escada do portão: descem ou sobem da calçada até a casa
		for _, c in f.carros do
			if math.abs(x - c.x) < c.w / 2 + 1 and z < c.ate + 1 then
				local t = math.clamp((z - beira) / math.max(c.ate - beira, 1), 0, 1)
				return h * (1 - t) - 1.7, concreto
			end
		end
		if math.abs(x - f.portao) < 4 and z < fimDaEscada + 1 then
			local t = math.clamp((z - beira - 2.6) / math.max(fimDaEscada - beira - 2.6, 1), 0, 1)
			return h * (1 - t) - 1.9, concreto
		end
		if z < beira + Quintal.MURO + 0.4 then
			return h - 0.4, GRAMA
		end
		for _, a in cheios do
			if dentroDe(a, x, z, 1.6) then
				return nivel(f, math.clamp(z, a[3], a[4])) - 1.6, concreto
			end
		end
		for _, c in f.curvas or {} do
			if atePontos(c.pontos, x, z) < c.w / 2 + 1.4 then
				return -1.6, concreto
			end
		end
		return nivel(f, z) - 0.35, GRAMA
	end
end

-- Onde cavar a piscina e onde pôr a água, em coordenadas da parcela.
function Quintal.cavar(f: Ficha): ({ { number } }, { { number } })
	local forma, y = formaDe(f)
	local q = f.piscina
	if not (forma and q) then
		return {}, {}
	end
	local x0, x1, z0, z1 = J.limites(forma)
	return { { q.x + x0 - 3, q.x + x1 + 3, y + J.FUNDURA - 3, y - 0.6, q.z + z0 - 3, q.z + z1 + 3 } }, {
		{ q.x + x0 - 0.5, q.x + x1 + 0.5, y + J.FUNDURA - 1, y - 1.2, q.z + z0 - 0.5, q.z + z1 + 0.5 },
	}
end

---------------------------------------------------------------------------------------------
-- Muros e portões

local function trechoDeMuro(
	g: Kit.Obra,
	a: Vector3,
	b: Vector3,
	base: number,
	solo: number,
	estilo: string,
	cor: Color3,
	n: number
)
	local d = b - a
	if d.Magnitude < 0.2 then
		return
	end
	local cf = CFrame.fromMatrix((a + b) / 2, d.Unit, Vector3.yAxis)
	J.muro(g:em(cf), d.Magnitude, base, solo, estilo, cor, n)
end

local function muros(o: Kit.Obra, p: Parcela.Parcela, f: Ficha)
	local g = o:grupo("Muros")
	local m = f.muro
	local fundura = m.fundura or 9
	local vaos = { { f.portao - 2.8, f.portao + 2.8 } }
	for _, c in f.carros do
		table.insert(vaos, { c.x - c.w / 2 - 0.3, c.x + c.w / 2 + 0.3 })
	end
	-- frente, seguindo a curva da calçada
	local e0 = Parcela.divisas(p, p.esq[1][2] + Quintal.MURO) + 0.6
	local _, d0 = Parcela.divisas(p, p.dir[1][2] + Quintal.MURO)
	d0 -= 0.6
	local cortes = { e0, d0 }
	for x = math.ceil(e0 / 6) * 6, d0, 6 do
		table.insert(cortes, x)
	end
	for _, v in vaos do
		table.insert(cortes, v[1])
		table.insert(cortes, v[2])
	end
	table.sort(cortes)
	local function ponto(x: number): Vector3
		return Vector3.new(x, 0, Parcela.frente(p, x) + Quintal.MURO)
	end
	for i = 1, #cortes - 1 do
		local a, b = cortes[i], cortes[i + 1]
		local meio = (a + b) / 2
		local aberto = b - a < 0.05 or a < e0 - 0.01 or b > d0 + 0.01
		for _, v in vaos do
			aberto = aberto or (meio > v[1] and meio < v[2])
		end
		if not aberto then
			local ra, rb = rua(p, f, a), rua(p, f, b)
			trechoDeMuro(g, ponto(a), ponto(b), math.min(ra, rb, 0) - 4, math.max(ra, rb, 0), m.frente, m.cor, i)
		end
	end
	-- pilares dos portões
	for _, v in vaos do
		for _, x in v do
			local r = rua(p, f, x)
			local topo = math.max(r, 0) + J.ALTURAS[m.frente] + 0.9
			local q = ponto(x)
			g:caixa("Pilar", x - 0.8, x + 0.8, math.min(r, 0) - 4, topo, q.Z - 0.85, q.Z + 0.85, m.cor)
			g:enfeite("Tampo", x - 1, x + 1, topo, topo + 0.35, q.Z - 1.05, q.Z + 1.05, World.quartzo)
			local n = g:grupo("Luz")
			local l =
				n:enfeite("Lampada", x - 0.4, x + 0.4, topo + 0.35, topo + 1.1, q.Z - 0.4, q.Z + 0.4, World.betula)
			PatioPecas.luz(l, 12, 0.3)
			PatioPecas.noite(n)
		end
	end
	-- lados e fundos: em degraus de até 12 studs, junto da divisa
	local function lado(a: { number }, b: { number }, dentro: number, k: number)
		local va, vb = Vector3.new(a[1] + dentro, 0, a[2]), Vector3.new(b[1] + dentro, 0, b[2])
		local n = math.max(1, math.ceil((vb - va).Magnitude / 12))
		for i = 1, n do
			local u, v = va:Lerp(vb, (i - 1) / n), va:Lerp(vb, i / n)
			local y = math.max(nivel(f, u.Z), nivel(f, v.Z))
			local h = rua(p, f, math.clamp(u.X, e0, d0))
			local solo = if i == 1 then math.max(y, h) else y
			trechoDeMuro(g, u, v, math.min(nivel(f, v.Z), h, 0) - fundura, solo, m.lados, m.cor, i + k)
		end
	end
	local be, bd = p.esq, p.dir
	lado({ be[1][1], be[1][2] + Quintal.MURO }, be[2], 0.7, 1)
	lado({ bd[1][1], bd[1][2] + Quintal.MURO }, bd[2], -0.7, 4)
	local fa, fb = Vector3.new(be[2][1] + 1.2, 0, be[2][2] - 0.7), Vector3.new(bd[2][1] - 1.2, 0, bd[2][2] - 0.7)
	local n = math.max(1, math.ceil((fb - fa).Magnitude / 12))
	for i = 1, n do
		local u, v = fa:Lerp(fb, (i - 1) / n), fa:Lerp(fb, i / n)
		local y = nivel(f, u.Z)
		trechoDeMuro(g, u, v, math.min(y, 0) - fundura, y, m.lados, m.cor, i + 7)
	end
end

local function pedestres(o: Kit.Obra, p: Parcela.Parcela, f: Ficha, numero: number)
	local g = o:grupo("Portao")
	local x = f.portao
	local x0, x1 = x - 2.5, x + 2.5
	local beira, h, fim = escadaDoPortao(p, f)
	local piso = J.PISOS[f.caminho.estilo]
	local cor = piso[1]
	g:caixa("Patamar", x0, x1, math.min(h, 0) - 2, math.max(h, h + 0.02), beira - 0.3, beira + 2.6, cor, piso[2])
	if fim > beira + 2.7 then
		g:lance(x0, x1, beira + 2.6, fim, h, 0.04, math.min(h, 0) - 2, cor)
		local n = math.ceil(math.abs(h))
		for _, s in { x0 - 0.4, x1 + 0.4 } do
			for i = 1, n do
				local z = beira + 2.6 + (i - 1) * 1.3
				local degrau = h + (0 - h) * (if h > 0 then (i - 1) / n else i / n)
				g:caixa(
					"Lateral",
					s - 0.4,
					s + 0.4,
					math.min(h, 0) - 3,
					math.max(degrau, 0) + 0.7,
					z,
					z + 1.3,
					f.muro.cor
				)
			end
		end
	end
	-- o portão, aberto, o número da casa e a caixa de correio
	local zp = beira + Quintal.MURO
	local y = h + 0.1
	g:porta(x0 + 0.1, zp, y, 4.6, 5, 1, 88, M.METAL, true)
	local topo = math.max(h, 0) + 3.6
	em(g, x1 + 1.1, topo, zp - 0.86, 0):letreiro(tostring(numero), 0, 0, 0, 1.4, 1.7, M.METAL, World.quartzo)
	g:caixa("Correio", x0 - 1.7, x0 - 0.5, topo - 0.9, topo + 0.2, zp - 1.5, zp - 0.85, M.METAL)
end

local function carros(o: Kit.Obra, p: Parcela.Parcela, f: Ficha)
	for _, c in f.carros do
		local g = o:grupo("Entrada")
		local piso = J.PISOS[c.estilo]
		local x, m = c.x, c.w / 2
		local z0, z1 = Parcela.frente(p, x - m), Parcela.frente(p, x + m)
		local h0, h1 = rua(p, f, x - m), rua(p, f, x + m)
		if not f.largo then
			-- guia rebaixada, acompanhando a curva e a ladeira da rua
			Pecas.cunha(
				g.pai,
				"GuiaRebaixada",
				Vector3.new(c.w, 0.7, 2.4),
				g.cf
					* CFrame.new(x, (h0 + h1) / 2 - 0.33, (z0 + z1) / 2 - Quintal.CALCADA)
					* CFrame.Angles(0, -math.atan((z1 - z0) / c.w), 0)
					* CFrame.new(0, 0, -1.2)
					* CFrame.Angles(0, 0, math.atan((h1 - h0) / c.w)),
				World.cinzaClaro,
				Mat.sidewalk,
				true
			)
		end
		-- a rampa torce: acompanha a ladeira da rua numa ponta e chega nivelada na outra
		local function ponto(s: number, t: number): Vector3
			local px = x + s * m
			local a = Parcela.frente(p, px) - 0.3
			local h = rua(p, f, px) - 0.02
			return Vector3.new(px, h * (1 - t) + J.TOPO * t, a * (1 - t) + c.ate * t)
		end
		local n = math.max(3, math.ceil((c.ate - math.min(z0, z1)) / 5))
		for i = 0, n - 1 do
			local a, b, d, e = ponto(-1, i / n), ponto(1, i / n), ponto(-1, (i + 1) / n), ponto(1, (i + 1) / n)
			Pecas.triangulo(g.pai, "Rampa", g.cf * a, g.cf * b, g.cf * d, 1.4, piso[1], piso[2])
			Pecas.triangulo(g.pai, "Rampa", g.cf * b, g.cf * d, g.cf * e, 1.4, piso[1], piso[2])
			for _, s in { -1, 1 } do
				local u, v = ponto(s, i / n), ponto(s, (i + 1) / n)
				local meio = (u.Y + v.Y) / 2
				-- muretas que seguram a terra onde a rampa fica mais funda ou mais alta
				if math.abs(meio) > 0.7 and u.Z > Parcela.frente(p, x) + 2 then
					local lx = x + s * (m + 0.4)
					g:caixa(
						"Lateral",
						lx - 0.4,
						lx + 0.4,
						math.min(u.Y, v.Y) - 2,
						math.max(u.Y, v.Y, 0) + 0.5,
						u.Z,
						v.Z,
						f.muro.cor
					)
				end
			end
		end
		if f.bairro then
			continue
		end
		-- portão de correr, aberto atrás do muro
		local e0, d0 = Parcela.divisas(p, Parcela.frente(p, x) + 3)
		local s = if d0 - (x + m) > (x - m) - e0 then 1 else -1
		local longe = if s > 0 then d0 - x - m else x - m - e0
		local folha = math.min(c.w, longe - 1.5)
		if folha > 3 then
			local a, b = x + s * (m + 0.8), x + s * (m + 0.8 + folha)
			local za, zb = Parcela.frente(p, a) + Quintal.MURO + 1.2, Parcela.frente(p, b) + Quintal.MURO + 1.2
			local y = math.max(rua(p, f, a), rua(p, f, b), 0)
			for k = 0, 4 do
				g:barra(
					"PortaoDeCorrer",
					Vector3.new(a, y + 0.7 + k, za),
					Vector3.new(b, y + 0.7 + k, zb),
					0.2,
					0.55,
					M.METAL
				)
			end
		end
	end
end

---------------------------------------------------------------------------------------------
-- Jardim

local function jardim(o: Kit.Obra, p: Parcela.Parcela, f: Ficha, casa: { Area }, numero: number)
	local g = o:grupo("Jardim")
	local s = Random.new(numero * 97 + 5)
	local cheios = duros(p, f, casa)
	local itens: { Area } = {}
	for _, i in f.itens or {} do
		local t = J.ITENS[i[1]]
		local vira = math.abs((i[4] or 0) % 180 - 90) < 1
		local mx, mz = if vira then t[2] else t[1], if vira then t[1] else t[2]
		table.insert(itens, { i[2] - mx, i[2] + mx, i[3] - mz, i[3] + mz })
	end
	local plantadas: { { number } } = {}
	local function livre(x: number, z: number, r: number, copa: boolean?): boolean
		if Parcela.dentro(p, x, z) < r + 0.8 then
			return false
		end
		for _, a in cheios do
			if dentroDe(a, x, z, r) then
				return false
			end
		end
		for _, a in itens do
			if dentroDe(a, x, z, r) then
				return false
			end
		end
		for _, c in f.carros do
			if math.abs(x - c.x) < c.w / 2 + r + 0.8 and z < c.ate + r then
				return false
			end
		end
		for _, c in f.curvas or {} do
			if atePontos(c.pontos, x, z) < c.w / 2 + r then
				return false
			end
		end
		local _, _, fim = escadaDoPortao(p, f)
		if math.abs(x - f.portao) < 3.6 + r and z < fim + r then
			return false
		end
		if f.nivel and math.abs(z - f.nivel.z) < r + 1 then
			return false
		end
		if copa then
			-- a copa não entra na casa
			for _, a in casa do
				if dentroDe(a, x, z, 4.4) then
					return false
				end
			end
		end
		for _, q in plantadas do
			if math.abs(q[1] - x) + math.abs(q[2] - z) < r + q[3] then
				return false
			end
		end
		return true
	end
	local function plantar(tipo: string, x: number, z: number)
		J.PLANTAS[tipo](em(g, x, nivel(f, z) - 0.35, z, s:NextInteger(0, 359)), s)
		table.insert(plantadas, { x, z, 1.6 })
	end
	local function arvore(tipo: string, x: number, z: number)
		J.ARVORES[tipo](em(g, x, nivel(f, z) - 0.35, z, s:NextInteger(0, 359)), s)
		table.insert(plantadas, { x, z, 2.2 })
	end
	for _, a in f.arvores or {} do
		arvore(a[1], a[2], a[3])
	end
	for _, c in f.canteiros or {} do
		local y = nivel(f, c[3])
		g:caixa("Canteiro", c[1], c[2], y - 1, y + 0.35, c[3], c[4], World.cinzaClaro)
		g:enfeite(
			"Terra",
			c[1] + 0.4,
			c[2] - 0.4,
			y + 0.3,
			y + 0.42,
			c[3] + 0.4,
			c[4] - 0.4,
			World.marrom,
			Enum.Material.Ground
		)
		local nx, nz = math.max(1, math.floor((c[2] - c[1]) / 3)), math.max(1, math.floor((c[4] - c[3]) / 3))
		for i = 1, nx do
			for k = 1, nz do
				local x, z = c[1] + (i - 0.5) * (c[2] - c[1]) / nx, c[3] + (k - 0.5) * (c[4] - c[3]) / nz
				J.PLANTAS[c[5]](em(g, x, y + 0.4, z, s:NextInteger(0, 359)), s)
				table.insert(plantadas, { x, z, 1.8 })
			end
		end
	end
	local jd = f.jardim
	-- fila de árvores e arbustos junto dos muros
	local function borda(a: Vector3, b: Vector3, para: Vector3, plantas: { string }, comArvores: boolean, k0: number)
		local l = (b - a).Magnitude
		if comArvores and #jd.arvores > 0 then
			local n = math.floor(l / jd.fila)
			for i = 1, n do
				local q = a:Lerp(b, (i - 0.5) / n) + para * 4.4
				if livre(q.X, q.Z, 1.5, true) then
					arvore(jd.arvores[(i + k0) % #jd.arvores + 1], q.X, q.Z)
				end
			end
		end
		if #plantas > 0 then
			local n = math.floor(l / 4.2)
			for i = 1, n do
				local q = a:Lerp(b, (i - 0.5) / n) + para * (2.7 + (i % 2) * 0.5)
				if livre(q.X, q.Z, 1.4) then
					plantar(plantas[(i + k0) % #plantas + 1], q.X, q.Z)
				end
			end
		end
	end
	local e1, e2 = Vector3.new(p.esq[1][1], 0, p.esq[1][2]), Vector3.new(p.esq[2][1], 0, p.esq[2][2])
	local d1, d2 = Vector3.new(p.dir[1][1], 0, p.dir[1][2]), Vector3.new(p.dir[2][1], 0, p.dir[2][2])
	borda(e1, e2, Vector3.new(1, 0, 0), jd.borda, true, 0)
	borda(d1, d2, Vector3.new(-1, 0, 0), jd.borda, true, 1)
	borda(e2, d2, Vector3.new(0, 0, -1), jd.borda, true, 2)
	if #jd.frente > 0 then
		local k = 0
		for x = e1.X + 3, d1.X - 3, 3.6 do
			k += 1
			local z = Parcela.frente(p, x) + 4.6
			if livre(x, z, 1.4) then
				plantar(jd.frente[k % #jd.frente + 1], x, z)
			end
		end
	end
	-- no pé das paredes da casa
	if #jd.casa > 0 then
		local k = 0
		for _, a in casa do
			for _, z in { a[3] - 1.9, a[4] + 1.9 } do
				for x = a[1] + 2.4, a[2] - 1.5, 3.8 do
					if livre(x, z, 1.35) then
						k += 1
						plantar(jd.casa[k % #jd.casa + 1], x, z)
					end
				end
			end
		end
	end
	-- balizadores ao lado do caminho
	for i, t in trechos(p, f) do
		if t[4] - t[3] > t[2] - t[1] then
			for z = t[3] + 3, t[4] - 2, 9 do
				local x = if (z // 9 + i) % 2 < 1 then t[1] - 1.2 else t[2] + 1.2
				if Parcela.dentro(p, x, z) > 3 then
					local n = g:grupo("Balizador")
					n:enfeite("Haste", x - 0.2, x + 0.2, -0.5, 2, z - 0.2, z + 0.2, M.METAL)
					local l = n:enfeite("Lampada", x - 0.3, x + 0.3, 2, 2.5, z - 0.3, z + 0.3, World.betula)
					PatioPecas.luz(l, 12, 0.3)
					PatioPecas.noite(n)
				end
			end
		end
	end
end

-- O largo de pedra entre o balão de retorno e os portões da última casa. O balão tem o meio
-- em (0, -LONGE), com 26 de asfalto e 34 até o fim da calçada.
local function largo(o: Kit.Obra, f: Ficha)
	local g = o:grupo("Largo")
	local y = -f.sobe
	local piso = J.PISOS.paralelepipedo
	g:caixa("Pavimento", -34, 34, y - 3, y - 0.04, -13, 0, piso[1], piso[2])
	for _, c in f.carros do
		-- guia rebaixada virada para o meio do balão
		local ang = math.atan2(c.x, RuaDasMansoes.LONGE - 11)
		local r = g:em(CFrame.new(0, y, -RuaDasMansoes.LONGE) * CFrame.Angles(0, math.pi + ang, 0))
		Pecas.cunha(
			r.pai,
			"GuiaRebaixada",
			Vector3.new(c.w, 0.7, 2.6),
			r.cf * CFrame.new(0, -0.33, -24.7) * CFrame.Angles(0, math.pi, 0),
			World.cinzaClaro,
			Mat.sidewalk,
			true
		)
	end
	for _, s in { -1, 1 } do
		local c = g:em(CFrame.new(s * 38.4, y, -7))
		c:caixa("Canteiro", -4, 4, -3, 0.5, -6, 6, World.cinzaClaro)
		c:enfeite("Terra", -3.5, 3.5, 0.4, 0.56, -5.5, 5.5, World.marrom, Enum.Material.Ground)
		J.ARVORES.palmeira(c:em(CFrame.new(0, 0.5, 0)), Random.new(s + 9))
		for k = 0, 5 do
			local a = k * math.pi / 3
			J.PLANTAS.rosa(c:em(CFrame.new(math.cos(a) * 2.5, 0.5, math.sin(a) * 4)), Random.new(k))
		end
	end
end

-- O degrau entre os dois níveis do terreno: muro de arrimo, guarda-corpo e escada.
local function arrimo(o: Kit.Obra, p: Parcela.Parcela, f: Ficha)
	local n = f.nivel
	if not n then
		return
	end
	local g = o:grupo("Arrimo")
	local a, b = Parcela.divisas(p, n.z)
	a, b = a + 1.2, b - 1.2
	local alto, fundo = math.max(n.y, 0), math.min(n.y, 0)
	local cor = f.muro.cor
	local e0, e1 = n.escada - 3, n.escada + 3
	for _, t in { { a, e0 }, { e1, b } } do
		if t[2] - t[1] > 0.5 then
			g:caixa("Arrimo", t[1], t[2], fundo - 3, alto + 0.3, n.z - 0.6, n.z + 0.6, cor)
			g:guarda("x", n.z, t[1], t[2], alto + 0.3, M.METAL)
		end
	end
	-- a escada fica do lado mais baixo
	local passos = math.ceil(math.abs(n.y))
	local d = passos * 1.25
	local piso = J.PISOS[f.caminho.estilo][1]
	if n.y < 0 then
		g:lance(e0, e1, n.z - 0.6, n.z - 0.6 + d, 0, n.y, n.y - 2, piso)
	else
		g:lance(e0, e1, n.z + 0.6 - d, n.z + 0.6, 0, n.y, -2, piso)
	end
end

-- Piscina perto do fundo do terreno: base de pedra do lado de fora do muro, que segura a água
-- (o terreno é desenhado em cubos de 4 studs e ela apareceria na encosta).
local function contencao(o: Kit.Obra, p: Parcela.Parcela, f: Ficha)
	local q = f.piscina
	local forma, y = formaDe(f)
	if not q or not forma then
		return
	end
	local x0, x1 = q.x - q.w / 2 - 6, q.x + q.w / 2 + 6
	local z0, z1 = Parcela.fundos(p, x0), Parcela.fundos(p, x1)
	if math.min(z0, z1) - (q.z + q.d / 2) > 9 then
		return
	end
	local a, b = Vector3.new(x0, y, z0), Vector3.new(x1, y, z1)
	local g = o:grupo("Contencao"):em(CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, -math.pi / 2, 0))
	local l = (b - a).Magnitude / 2
	-- a frente local (-Z) fica virada para a casa
	local s = if g.cf:PointToObjectSpace(o.cf:PointToWorldSpace(Vector3.new(q.x, y, q.z))).Z < 0 then 1 else -1
	local function fora(de: number, ate: number): (number, number)
		return math.min(de * s, ate * s), math.max(de * s, ate * s)
	end
	local c0, c1 = fora(-0.2, 3.2)
	g:caixa("Contencao", -l, l, -16, -1.2, c0, c1, World.pedra, Enum.Material.Rock)
	c0, c1 = fora(-0.2, 3.6)
	g:caixa("Contencao", -l - 0.3, l + 0.3, -1.2, -0.7, c0, c1, World.cinzaClaro)
end

function Quintal.construir(o: Kit.Obra, p: Parcela.Parcela, f: Ficha, casa: { Area }, numero: number)
	if f.bairro then
		local vaos = { { f.portao - 2.6, f.portao + 2.6 } }
		for _, c in f.carros do
			table.insert(vaos, { c.x - c.w / 2 - 0.4, c.x + c.w / 2 + 0.4 })
		end
		Cerca.construir(o, p, f.bairro, vaos, casa, f.portao, rua(p, f, f.portao), numero)
	else
		muros(o, p, f)
		pedestres(o, p, f, numero)
	end
	carros(o, p, f)
	arrimo(o, p, f)
	contencao(o, p, f)
	if f.largo then
		largo(o, f)
	end
	local chao = o:grupo("Pavimentos")
	for _, t in trechos(p, f) do
		J.pavimento(chao, t[1], t[2], t[3], t[4], f.caminho.estilo)
	end
	for _, a in f.pisos or {} do
		J.pavimento(em(chao, 0, nivel(f, a[3] + 0.1), 0), a[1], a[2], a[3], a[4], a[5])
	end
	for _, c in f.curvas or {} do
		J.faixa(chao, c.pontos, c.w, c.estilo)
	end
	local forma, y = formaDe(f)
	local q = f.piscina
	if forma and q then
		J.piscina(
			em(o, q.x, y, q.z),
			forma,
			{ q.deck[1] - q.x, q.deck[2] - q.x, q.deck[3] - q.z, q.deck[4] - q.z },
			q.estilo,
			q.azulejo or World.azulClaro:Lerp(World.quartzo, 0.45),
			q.borda or World.quartzo
		)
	end
	local coisas = o:grupo("Quintal")
	for k, i in f.itens or {} do
		local t = J.ITENS[i[1]]
		assert(t, "coisa de quintal desconhecida: " .. tostring(i[1]))
		t[3](em(coisas, i[2], nivel(f, i[3]) + 0.03, i[3], i[4] or 0), numero + k)
	end
	jardim(o, p, f, casa, numero)
end

-- O que não cabe onde a ficha manda (para os testes): fora do terreno, em cima da casa...
function Quintal.conferir(p: Parcela.Parcela, f: Ficha, casa: { Area }): { string }
	local erros = {}
	local function cabe(nome: string, a: Area, folga: number)
		for _, x in { a[1], a[2] } do
			for _, z in { a[3], a[4] } do
				local d = Parcela.dentro(p, x, z)
				if d < folga then
					table.insert(erros, string.format("%s: (%.0f, %.0f) passa %.1f da divisa", nome, x, z, folga - d))
				end
			end
		end
	end
	local function bate(a: Area, b: Area): boolean
		return a[1] < b[2] - 0.05 and b[1] < a[2] - 0.05 and a[3] < b[4] - 0.05 and b[3] < a[4] - 0.05
	end
	local areas: { { any } } = {}
	for i, a in casa do
		cabe("casa " .. i, a, if f.bairro then 0.9 else 2.6)
		table.insert(areas, { "casa " .. i, a })
	end
	for _, i in f.itens or {} do
		local t = J.ITENS[i[1]]
		local vira = math.abs((i[4] or 0) % 180 - 90) < 1
		local mx, mz = if vira then t[2] else t[1], if vira then t[1] else t[2]
		local a = { i[2] - mx, i[2] + mx, i[3] - mz, i[3] + mz }
		cabe(i[1], a, 1.3)
		for _, outra in areas do
			if bate(a, outra[2]) then
				table.insert(erros, `{i[1]} em cima de {outra[1]}`)
			end
		end
		table.insert(areas, { i[1], a })
	end
	for n, a in f.pisos or {} do
		cabe("piso " .. n, a, 1.2)
	end
	for n, t in trechos(p, f) do
		cabe("caminho " .. n, t, 1)
	end
	local forma = formaDe(f)
	if forma and f.piscina then
		local q = f.piscina
		cabe("deque", q.deck, 1.2)
		local x0, x1, z0, z1 = J.limites(forma)
		local agua = { q.x + x0 - 0.7, q.x + x1 + 0.7, q.z + z0 - 0.7, q.z + z1 + 0.7 }
		if agua[1] < q.deck[1] or agua[2] > q.deck[2] or agua[3] < q.deck[3] or agua[4] > q.deck[4] then
			table.insert(erros, "a piscina passa do deque")
		end
		for _, outra in areas do
			if bate(agua, outra[2]) then
				table.insert(erros, `piscina em cima de {outra[1]}`)
			end
		end
		for n, a in casa do
			if bate(q.deck, a) then
				table.insert(erros, "deque em cima da casa " .. n)
			end
		end
	end
	return erros
end

return Quintal
