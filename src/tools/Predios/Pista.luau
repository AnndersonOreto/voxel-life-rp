--!strict
-- Pista do aeroporto (VOX-33): 1.120 studs de concreto em placas, com juntas, remendos e marcas
-- de pneu, e as marcações de verdade: soleira, número (09 a oeste, 27 a leste), eixo, zona de
-- toque, ponto ideal de toque e bordas. Ao norte, a pista de táxi, de curvas suaves, e os pátios
-- dos aviões: o do Terminal e o do Hangar.
--
-- Coordenadas: x ao longo da pista (leste +), z = 0 no eixo dela, os prédios em -Z; y = 0 na
-- altura da calçada. As luzes ficam em PistaLuzes; a cerca (S.CERCA) é em coordenadas do mundo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local A = require(script.Parent.AeroportoPecas)
local I = require(script.Parent.IndustriaPecas)
local Kit = require(script.Parent.Kit)
local Luzes = require(script.Parent.PistaLuzes)
local MataPecas = require(script.Parent.MataPecas)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local T = require(script.Parent.CaminhoesPecas)

local World = Style.World
local Mat = Style.Material
local em = P.em
local CONCRETO = Mat.sidewalk

local S = {}

S.CENTRO = Vector3.new(270, 13.2, 1030) -- no mundo
S.MEIA = 560 -- metade do comprimento
S.BORDA = 36 -- meia largura entre as linhas de borda
S.TOPO = -0.6 -- piso da pista
S.TOQUE = 150 -- da soleira ao ponto ideal de toque
S.TAXI = -76 -- z do eixo do táxi
S.TAXI_MEIA = 13
S.SAIDAS = { -270, 0, 270 } -- x das ligações do meio, entre o táxi e a pista
S.PONTA = 546 -- x das duas ligações das pontas, em curva
S.CURVA = 34 -- raio delas, no eixo
-- pátios, { x0, x1, z0, z1 }: em frente ao Terminal e em frente ao Hangar
S.PATIOS = { { -248, -120, -268, -89 }, { -120, 350, -193.2, -89 } }
S.PORTOES = { -184, -242 } -- z do eixo de cada avião no Terminal (eles olham para o oeste)
S.PARADAS = { 70, 130 } -- x das posições soltas, depois do Hangar
S.TERRA = { 84, 88 } -- da soleira até a água, a leste e a oeste

-- A cerca do aeroporto, no mundo, ponto a ponto em volta.
S.CERCA = {
	{ -358, 923 },
	{ -48, 923 },
	{ -48, 914 }, -- Terminal
	{ -48, 774 },
	{ -48, 760 },
	{ 145, 760 },
	{ 145, 766.5 }, -- Torre
	{ 175, 766.5 },
	{ 196, 766.5 }, -- Hangar
	{ 300, 766.5 },
	{ 315, 766.5 },
	{ 315, 762.6 }, -- Heliponto
	{ 425, 762.6 },
	{ 425, 774 },
	{ 640, 774 },
	{ 676, 800 },
	{ 806, 812 },
	{ 816, 924 },
	{ 897, 936 },
	{ 897, 1084 },
	{ 760, 1084 },
	{ 735, 1091 },
	{ -330, 1091 },
	{ -358, 1062 },
}
-- a partir destes pontos quem fecha, até o próximo, é um prédio: Terminal, Torre, Hangar e Heliponto
S.PREDIOS = { 3, 7, 9, 12 }

local ACOST = 6 -- acostamento de asfalto
local ESCAPE = 40 -- área de escape depois de cada cabeceira
local TINTA = World.branco:Lerp(World.quartzo, 0.4)
local AMARELO = World.amarelo:Lerp(World.latao, 0.12)
local PLACA = World.cinzaClaro:Lerp(World.quartzo, 0.4)
local JUNTA = World.cinza:Lerp(World.cinzaClaro, 0.25)

---------------------------------------------------------------------------------------------
-- Piso e pintura

-- Placas de concreto com junta escura entre elas. A colisão é da base; as placas dão o tom.
local function placas(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number, nx: number, nz: number, s: Random)
	o:caixa("Base", x0, x1, -3, S.TOPO - 0.06, z0, z1, JUNTA, CONCRETO)
	local dx, dz = (x1 - x0) / nx, (z1 - z0) / nz
	for i = 0, nx - 1 do
		for k = 0, nz - 1 do
			local a, b = x0 + i * dx, z0 + k * dz
			local cor = PLACA:Lerp(World.cinza, 0.04 + s:NextNumber(0, 0.13)):Lerp(World.arenito, s:NextNumber(0, 0.08))
			o:enfeite("Placa", a + 0.12, a + dx - 0.12, S.TOPO - 0.3, S.TOPO, b + 0.12, b + dz - 0.12, cor, CONCRETO)
		end
	end
end

local function pinta(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number, cor: Color3?)
	-- tinta em cima do concreto áspero: a textura continua aparecendo
	-- o amarelo do táxi passa por cima do branco das cabeceiras
	local topo = S.TOPO + (if cor == AMARELO then 0.035 else 0.02)
	local p = o:enfeite("Pintura", x0, x1, S.TOPO - 0.1, topo, z0, z1, cor or TINTA, CONCRETO)
	p.CastShadow = false
end

local function risca(o: Kit.Obra, a: Vector3, b: Vector3, larg: number, cor: Color3)
	o:barra("Pintura", a + Vector3.yAxis * (S.TOPO - 0.015), b + Vector3.yAxis * (S.TOPO - 0.015), larg, 0.1, cor)
end

-- Números de pista: traços num quadro de 8 x 18 (u para a direita, v para cima).
local TRACO = 1.8
local DIGITOS: { [string]: { { number } } } = {
	["0"] = { { -4, -2.2, 0, 18 }, { 2.2, 4, 0, 18 }, { -4, 4, 0, TRACO }, { -4, 4, 18 - TRACO, 18 } },
	["2"] = {
		{ -4, 4, 16.2, 18 },
		{ 2.2, 4, 9, 18 },
		{ -4, 4, 8.1, 9.9 },
		{ -4, -2.2, 0, 9 },
		{ -4, 4, 0, TRACO },
	},
	["7"] = { { -4, 4, 16.2, 18 } },
	["9"] = {
		{ -4, 4, 16.2, 18 },
		{ 2.2, 4, 0, 18 },
		{ -4, 4, 8.1, 9.9 },
		{ -4, -2.2, 9, 18 },
		{ -4, 4, 0, TRACO },
	},
}

-- Lido por quem pousa vindo de +X: o alto da letra aponta para -X e a direita, para -Z.
local function numero(o: Kit.Obra, texto: string, x: number)
	for i = 1, #texto do
		local d = string.sub(texto, i, i)
		local u0 = (i - (#texto + 1) / 2) * 12
		for _, t in DIGITOS[d] do
			pinta(o, x - t[4], x - t[3], -(u0 + t[2]), -(u0 + t[1]))
		end
		if d == "7" then
			risca(o, Vector3.new(x - 17, 0, -(u0 + 3)), Vector3.new(x, 0, -(u0 - 1.4)), TRACO, TINTA)
		end
	end
end

-- As marcas de uma cabeceira, com a soleira em x = 0 e a pista em -X.
local function cabeceira(o: Kit.Obra, nome: string, s: Random)
	local g = o:grupo("Cabeceira" .. nome)
	local b = S.BORDA
	pinta(g, -1.8, 0, -b, b) -- a linha da soleira
	for i = 0, 5 do -- "teclas de piano"
		for _, l in { -1, 1 } do
			local z0, z1 = P.lados(l, 4 + i * 5.3, 7.4 + i * 5.3)
			pinta(g, -36, -6, z0, z1)
		end
	end
	numero(g, nome, -44)
	-- zona de toque: três, duas e uma faixa de cada lado; no meio, o ponto ideal de toque
	for _, q in { { 92, 3 }, { S.TOQUE + 58, 2 }, { S.TOQUE + 116, 1 } } do
		for _, l in { -1, 1 } do
			for k = 0, q[2] - 1 do
				local z0, z1 = P.lados(l, 12.4 + k * 3.4, 14.6 + k * 3.4)
				pinta(g, -q[1] - 18, -q[1], z0, z1)
			end
		end
	end
	for _, l in { -1, 1 } do
		local z0, z1 = P.lados(l, 11, 19)
		pinta(g, -S.TOQUE - 34, -S.TOQUE, z0, z1)
	end
	-- área de escape: asfalto com setas amarelas
	g:caixa("Escape", 0, ESCAPE, -3, S.TOPO - 0.05, -b - ACOST, b + ACOST, World.cinza, Mat.street)
	for i = 0, 2 do
		local x = 5 + i * 12
		for _, l in { -1, 1 } do
			risca(g, Vector3.new(x, 0, 0), Vector3.new(x + 9, 0, l * b), 1.6, AMARELO)
		end
	end
	-- borracha dos pneus, onde os aviões tocam o chão
	local borracha = g:grupo("Borracha")
	for i = 1, 64 do
		local z = ({ -7, -4.6, 4.6, 7 })[i % 4 + 1] + s:NextNumber(-2.4, 2.4)
		local x = -S.TOQUE - s:NextNumber(-74, 92)
		local d = s:NextNumber(12, 46)
		local p = borracha:enfeite(
			"Borracha",
			x - d,
			x,
			S.TOPO - 0.06,
			S.TOPO + 0.025 + i % 5 * 0.004,
			z - 0.35,
			z + s:NextNumber(0.1, 0.8),
			World.preto
		)
		p.Transparency = s:NextNumber(0.45, 0.8)
		p.CastShadow = false
		p.CFrame *= CFrame.Angles(0, s:NextNumber(-0.012, 0.012), 0)
	end
end

local function pista(o: Kit.Obra)
	local g = o:grupo("Pista")
	local s = Random.new(927)
	local m, b = S.MEIA, S.BORDA
	for i = 0, 7 do -- em pedaços, para o mapa carregar aos poucos
		local d = 2 * m / 8
		placas(g:grupo("Trecho"), -m + i * d, -m + (i + 1) * d, -b, b, 6, 4, s)
	end
	for _, l in { -1, 1 } do
		local z0, z1 = P.lados(l, b, b + ACOST)
		g:caixa("Acostamento", -m, m, -3, S.TOPO - 0.05, z0, z1, World.cinza, Mat.street)
		z0, z1 = P.lados(l, b - 1.2, b)
		pinta(g, -m, m, z0, z1)
	end
	-- eixo: traço e vão
	local livre = m - 70
	local n = math.floor(2 * livre / 26)
	for i = 0, n do
		local x = -livre + 2 * livre * i / n
		pinta(g, x - 7.5, x + 7.5, -0.6, 0.6)
	end
	-- trincas remendadas com piche
	for _ = 1, 46 do
		local x, z = s:NextNumber(-m + 20, m - 20), s:NextNumber(-b + 3, b - 3)
		local a = s:NextNumber(0, math.pi)
		local p = Vector3.new(x, 0, z)
		for _ = 1, 3 do
			a += s:NextNumber(-0.7, 0.7)
			local q = p + Vector3.new(math.cos(a), 0, math.sin(a)) * s:NextNumber(3, 7)
			if math.abs(q.Z) < b - 1.5 then
				risca(g, p, q, 0.28, World.cinza)
			end
			p = q
		end
	end
	cabeceira(em(g, m, 0, 0), "27", s)
	cabeceira(em(g, -m, 0, 0, 180), "09", s)
end

---------------------------------------------------------------------------------------------
-- Táxi e pátio

-- Ponto no círculo de centro (cx, cz): 0 = +X, 90 = +Z.
local function noArco(cx: number, cz: number, r: number, graus: number): Vector3
	local a = math.rad(graus)
	return Vector3.new(cx + math.cos(a) * r, 0, cz + math.sin(a) * r)
end

-- Linha amarela em curva.
local function arco(o: Kit.Obra, cx: number, cz: number, r: number, g0: number, g1: number)
	local n = math.max(3, math.ceil(math.abs(g1 - g0) / 9))
	for i = 1, n do
		local a = noArco(cx, cz, r, g0 + (g1 - g0) * (i - 1) / n)
		local b = noArco(cx, cz, r, g0 + (g1 - g0) * i / n)
		local d = (b - a).Unit * 0.05
		risca(o, a - d, b + d, 0.7, AMARELO)
	end
end

local function triangulo(o: Kit.Obra, a: Vector3, b: Vector3, c: Vector3, y: number, esp: number, cor: Color3)
	local alto = Vector3.yAxis * y
	Pecas.triangulo(o.pai, "Placa", o.cf * (a + alto), o.cf * (b + alto), o.cf * (c + alto), esp, cor, CONCRETO)
end

-- Pedaço de coroa de concreto, em placas, entre os raios r0 e r1.
local function curva(o: Kit.Obra, cx: number, cz: number, r0: number, r1: number, g0: number, g1: number, s: Random)
	local n = 6
	for i = 1, n do
		local u, v = g0 + (g1 - g0) * (i - 1) / n, g0 + (g1 - g0) * i / n
		local junta = 0.2 * math.sign(g1 - g0)
		local cor = PLACA:Lerp(World.cinza, 0.04 + s:NextNumber(0, 0.13))
		for k = 0, 1 do -- duas metades por placa: a borda fica redonda
			local p, q = u + (v - u) * k / 2, u + (v - u) * (k + 1) / 2
			local a, b = noArco(cx, cz, r0, p), noArco(cx, cz, r1, p)
			local c, d = noArco(cx, cz, r1, q), noArco(cx, cz, r0, q)
			triangulo(o, a, b, c, S.TOPO - 0.06, 2.4, JUNTA)
			triangulo(o, a, c, d, S.TOPO - 0.06, 2.4, JUNTA)
			p += if k == 0 then junta else 0
			q -= if k == 1 then junta else 0
			a, b = noArco(cx, cz, r0, p), noArco(cx, cz, r1, p)
			c, d = noArco(cx, cz, r1, q), noArco(cx, cz, r0, q)
			triangulo(o, a, b, c, S.TOPO, 0.3, cor)
			triangulo(o, a, c, d, S.TOPO, 0.3, cor)
		end
	end
end

-- Os cantos arredondados do concreto: { x, z, para que lado x, para que lado z, raio }. O canto
-- reto fica em (x, z) e o piso cresce para os dois lados dados.
local function cantos(): { { number } }
	local a, b = S.PATIOS[1], S.PATIOS[2]
	local norte, sul = S.TAXI - S.TAXI_MEIA, S.TAXI + S.TAXI_MEIA
	local lista = {
		{ a[1], norte, -1, -1, 26 },
		{ b[2], norte, 1, -1, 26 },
		{ a[2], b[3], 1, -1, 18 },
	}
	for _, x in S.SAIDAS do
		for _, l in { -1, 1 } do
			table.insert(lista, { x + l * S.TAXI_MEIA, sul, l, 1, 10.4 })
			table.insert(lista, { x + l * S.TAXI_MEIA, -S.BORDA - ACOST, l, -1, 10.4 })
		end
	end
	return lista
end

local function canto(o: Kit.Obra, q: { number }, s: Random)
	local r = q[5]
	local p = Vector3.new(q[1], 0, q[2])
	local c = p + Vector3.new(q[3] * r, 0, q[4] * r)
	local cor = PLACA:Lerp(World.cinza, 0.04 + s:NextNumber(0, 0.13))
	local n = 5
	local function ponto(i: number): Vector3
		local a = math.rad(90 * i / n)
		return c - Vector3.new(q[3] * math.cos(a), 0, q[4] * math.sin(a)) * r
	end
	for i = 1, n do
		triangulo(o, p, ponto(i - 1), ponto(i), S.TOPO - 0.01, 2.4, cor)
	end
end

-- Parada antes da pista: duas linhas cheias e duas tracejadas, de a até b; `d` aponta para a pista.
local function parada(o: Kit.Obra, a: Vector3, b: Vector3, d: Vector3)
	risca(o, a, b, 0.5, AMARELO)
	risca(o, a + d * 1.1, b + d * 1.1, 0.5, AMARELO)
	for k = 0, 6 do
		local u, v = a:Lerp(b, k / 7 + 0.02), a:Lerp(b, k / 7 + 0.09)
		risca(o, u + d * 2.2, v + d * 2.2, 0.5, AMARELO)
		risca(o, u + d * 3.3, v + d * 3.3, 0.5, AMARELO)
	end
end

local function taxi(o: Kit.Obra)
	local g = o:grupo("Taxi")
	local s = Random.new(33)
	local z, w, r = S.TAXI, S.TAXI_MEIA, S.CURVA
	local reto = S.PONTA - r -- até onde o táxi segue em linha reta
	local zp = z + r -- a curva das pontas acaba na beira da pista
	for i = 0, 3 do
		local d = reto / 2
		placas(g:grupo("Trecho"), -reto + i * d, -reto + (i + 1) * d, z - w, z + w, 13, 1, s)
	end
	pinta(g, -reto, reto, z - 0.35, z + 0.35, AMARELO)
	for _, q in cantos() do
		canto(g, q, s)
	end
	local azuis: { { number } } = {}
	local norte, sul = z - w - 1, z + w + 1
	for x = -reto, reto, 21.3 do
		if x < S.PATIOS[1][1] - 26 or x > S.PATIOS[2][2] + 26 then
			table.insert(azuis, { x, norte })
		end
		local livre = true
		for _, q in S.SAIDAS do
			livre = livre and math.abs(x - q) > 25
		end
		if livre then
			table.insert(azuis, { x, sul })
		end
	end
	-- as duas pontas: um quarto de volta até a cabeceira
	for i, l in { -1, 1 } do
		local h = g:grupo("Curva")
		local cx = l * reto
		local function graus(t: number): number -- 0: no táxi; 90: na pista
			return if l > 0 then t - 90 else -90 - t
		end
		curva(h, cx, zp, r - w, r + w, graus(0), graus(90), s)
		arco(h, cx, zp, r, graus(0), graus(90))
		-- entra na pista e dobra até o eixo
		pinta(h, l * S.PONTA - 0.35, l * S.PONTA + 0.35, zp, -22, AMARELO)
		arco(h, l * (S.PONTA - 22), -22, 22, if l > 0 then 0 else 180, 90)
		local a, b = noArco(cx, zp, r - w, graus(58)), noArco(cx, zp, r + w, graus(58))
		local frente = noArco(0, 0, 1, graus(58) + l * 90)
		parada(h, a, b, frente)
		for t = 9, 90, 16 do
			local p = noArco(cx, zp, r + w + 1, graus(t))
			table.insert(azuis, { p.X, p.Z })
			if t % 32 == 9 then
				p = noArco(cx, zp, r - w - 1, graus(t))
				table.insert(azuis, { p.X, p.Z })
			end
		end
		local p = noArco(cx, zp, r + w + 6, graus(50))
		A.placaDePista(em(h, p.X, -1.2, p.Z, -l * 50), if l < 0 then "09-27" else "27-09", true)
		A.placaDePista(em(h, l * (reto - 12), -1.2, sul + 5, 90), "A" .. (if i == 1 then 1 else 5))
	end
	for i, x in S.SAIDAS do
		local h = g:grupo("Saida")
		local z0, z1 = z + w, -S.BORDA - ACOST
		placas(h, x - w, x + w, z0, z1, 1, 1, s)
		pinta(h, x - 0.35, x + 0.35, z, -22, AMARELO)
		for _, l in { -1, 1 } do
			arco(h, x + l * 24, z + 24, 24, if l > 0 then 180 else 0, if l > 0 then 270 else -90)
			arco(h, x + l * 22, -22, 22, if l > 0 then 180 else 0, 90)
			table.insert(azuis, { x + l * (w + 1), (z0 + z1) / 2 })
		end
		parada(h, Vector3.new(x - w, 0, z1 - 11.6), Vector3.new(x + w, 0, z1 - 11.6), Vector3.zAxis)
		A.placaDePista(em(h, x + 27, -1.2, z1 - 6), if i < 3 then "09-27" else "27-09", true)
		A.placaDePista(em(h, x - 28, -1.2, z0 + 5, 90), "A" .. i + 1)
	end
	Luzes.taxi(g, azuis, S.TOPO)
end

local function mancha(o: Kit.Obra, p: { number }, n: number, s: Random)
	for i = 1, n do
		local x, z = s:NextNumber(p[1] + 8, p[2] - 8), s:NextNumber(p[3] + 8, p[4] - 4)
		local y = S.TOPO + 0.02 + i % 3 * 0.005
		local c = o:coluna("Mancha", x, z, S.TOPO - 0.08, y, s:NextNumber(1.6, 5), World.preto, false)
		c.Transparency = 0.72
		c.CastShadow = false
	end
end

local function placaDaVaga(o: Kit.Obra, n: string)
	o:enfeite("Numero", -2.6, 2.6, -0.1, 0.03, -2.6, 2.6, World.preto)
	local placa = o:enfeite("Numero", -2.3, 2.3, -0.1, 0.05, -2.3, 2.3, AMARELO)
	Pecas.escrever(placa, n, World.preto, { Enum.NormalId.Top })
end

-- O pátio do Terminal: os aviões param de nariz para o prédio (oeste) e saem de ré até a guia.
local function patioDoTerminal(o: Kit.Obra)
	local g = o:grupo("PatioDoTerminal")
	local s = Random.new(71)
	local p = S.PATIOS[1]
	placas(g, p[1], p[2], p[3], p[4], 6, 8, s)
	local guia, r = p[1] + 104, 20 -- x da guia que desce até o táxi
	for i, z in S.PORTOES do
		local nariz = p[1] + 18
		pinta(g, nariz, guia - r, z - 0.35, z + 0.35, AMARELO)
		arco(g, guia - r, z + r, r, -90, 0)
		pinta(g, nariz - 0.35, nariz + 0.35, z - 4, z + 4, AMARELO)
		for _, l in { -1, 1 } do
			local b = z + l * 27.5
			if b > p[3] + 1 then
				pinta(g, p[1] + 6, p[1] + 66, b - 0.3, b + 0.3, World.vermelho)
			end
		end
		placaDaVaga(em(g, nariz + 4, S.TOPO, z + 7, -90), tostring(i))
	end
	pinta(g, guia - 0.35, guia + 0.35, S.PORTOES[2] + r, S.TAXI - r, AMARELO)
	arco(g, guia - r, S.TAXI - r, r, 0, 90)
	arco(g, guia + r, S.TAXI - r, r, 180, 90)
	g:ponto("spawn_de_aviao", p[1] + 34, S.TOPO + 3, S.PORTOES[2], -90):SetAttribute("numero", 1)
	-- faixa de serviço junto do prédio
	for z = p[3] + 4, p[4] - 8, 9 do
		pinta(g, p[1] + 1.4, p[1] + 1.9, z, z + 5, TINTA)
	end
	mancha(g, p, 14, s)
	A.bagagem(em(g, -224, S.TOPO, -140, 30), 2)
	A.bagagem(em(g, -196, S.TOPO, -152, 80), 1)
	T.tanque(em(g, -226, S.TOPO, -112, 100), World.branco, A.METAL, World.vermelho)
	for _, q in { { -204, -164 }, { -204, -205 }, { -176, -160 }, { -176, -208 } } do
		A.cone(em(g, q[1], S.TOPO, q[2]))
	end
	for _, q in { { -242, -262, 180 }, { -126, -262, 180 }, { -242, -98, 0 } } do
		I.poste(em(g, q[1], S.TOPO, q[2], q[3]), 27, false)
	end
end

-- O pátio do Hangar: posições soltas, aviões pequenos e os tanques de combustível.
local function patioDoHangar(o: Kit.Obra)
	local g = o:grupo("PatioDoHangar")
	local s = Random.new(72)
	local p = S.PATIOS[2]
	placas(g:grupo("Trecho"), p[1], (p[1] + p[2]) / 2, p[3], p[4], 10, 4, s)
	placas(g:grupo("Trecho"), (p[1] + p[2]) / 2, p[2], p[3], p[4], 10, 4, s)
	-- a guia de cada avião: da parada até o táxi, onde dobra para os dois lados
	local function guia(x: number, z: number, n: string, meia: number)
		local r = 20
		pinta(g, x - 0.35, x + 0.35, z, S.TAXI - r, AMARELO)
		arco(g, x - r, S.TAXI - r, r, 0, 90)
		arco(g, x + r, S.TAXI - r, r, 180, 90)
		pinta(g, x - 4, x + 4, z - 0.35, z + 0.35, AMARELO)
		for _, l in { -1, 1 } do
			pinta(g, x + l * meia - 0.3, x + l * meia + 0.3, p[3] + 6, p[3] + 60, World.vermelho)
		end
		placaDaVaga(em(g, x + 7, S.TOPO, z + 4), n)
	end
	guia(-90, p[3] + 14, "3", 27)
	A.jato(em(g, -90, S.TOPO, p[3] + 34), World.verde:Lerp(World.preto, 0.2), World.amarelo)
	A.escada(em(g, -93.4, S.TOPO, p[3] + 34 + A.JATO.porta, -90), A.JATO.piso)
	for i, x in S.PARADAS do
		guia(x, p[3] + 14, tostring(i + 3), 27)
		g:ponto("spawn_de_aviao", x, S.TOPO + 3, p[3] + 34, 0):SetAttribute("numero", i + 1)
	end
	for i, x in { 196, 240, 284 } do
		guia(x, p[3] + 10, tostring(i + 5), 20)
		if i < 3 then
			A.monomotor(em(g, x, S.TOPO, p[3] + 30, 180), if i == 1 then World.azul else World.laranja)
			for _, q in { { -9, 22 }, { 9, 22 } } do -- calços amarrados no chão
				g:enfeite(
					"Calco",
					x + q[1] - 0.6,
					x + q[1] + 0.6,
					S.TOPO,
					S.TOPO + 0.5,
					p[3] + q[2],
					p[3] + q[2] + 0.8,
					World.amarelo
				)
			end
		else
			g:ponto("spawn_de_aviao", x, S.TOPO + 3, p[3] + 30, 180):SetAttribute("numero", 4)
		end
	end
	mancha(g, p, 26, s)
	-- a guia da porta do Hangar
	pinta(g, -22.35, -21.65, p[3], S.TAXI - 20, AMARELO)
	arco(g, -42, S.TAXI - 20, 20, 0, 90)
	arco(g, -2, S.TAXI - 20, 20, 180, 90)
	-- tanques deitados numa bacia de concreto
	local t = em(g, 322, S.TOPO, p[3] + 30)
	t:caixa("Bacia", -17, 17, -1, 0.3, -17, 17, A.CONCRETO, CONCRETO)
	for _, l in { -1, 1 } do
		local a, b = P.lados(l, 16.4, 17)
		t:caixa("Mureta", a, b, 0.3, 2, -17, 17, World.amarelo)
		if l < 0 then
			t:caixa("Mureta", -17, 17, 0.3, 2, a, b, World.amarelo)
		end
		local c = em(t, l * 8, 0, -1)
		for _, z in { -8, 8 } do
			c:caixa("Berco", -3.4, 3.4, 0.3, 3, z - 0.8, z + 0.8, A.CONCRETO)
		end
		c:disco("Tanque", 0, 6, 0, 8, 25, A.BRANCO, true)
		c:disco("Faixa", 0, 6, 5, 8.1, 1.6, World.vermelho)
		c:caixa("Cano", -0.4, 0.4, 0.8, 2.6, 11, 15, A.METAL)
	end
	t:caixa("Bomba", -2.4, 2.4, 0.3, 5.6, 12.4, 15, World.vermelho)
	t:enfeite("Visor", -1.6, 1.6, 3.2, 4.8, 15, 15.1, World.preto)
	t:ponto("combustivel_de_aviao", 0, 3, 19, 0)
	I.extintor(em(t, 5, 0.3, 14.6))
	T.tanque(em(g, 322, S.TOPO, p[3] + 66, 80), World.branco, A.METAL, World.amarelo)
	for _, x in { -112, 26, 160, 342 } do
		I.poste(em(g, x, S.TOPO, p[3] + 4, 180), 27, false)
	end
end

---------------------------------------------------------------------------------------------
-- Em volta

local function arredores(o: Kit.Obra)
	local g = o:grupo("Arredores")
	local s = Random.new(412)
	local centro = S.CENTRO
	local n = #S.CERCA
	for i, a in S.CERCA do
		if table.find(S.PREDIOS, i) then
			continue
		end
		local b = S.CERCA[i % n + 1]
		local p = Vector3.new(a[1] - centro.X, 0, a[2] - centro.Z)
		local q = Vector3.new(b[1] - centro.X, 0, b[2] - centro.Z)
		local partes = math.max(1, math.round((q - p).Magnitude / 90)) -- o mapa carrega aos poucos
		for k = 0, partes - 1 do
			I.alambrado(em(g:grupo("Cerca"), 0, -1.2, 0), p:Lerp(q, k / partes), p:Lerp(q, (k + 1) / partes), 9)
		end
	end
	-- biruta, antena do localizador (atrás da cabeceira oeste) e as da rampa de planeio
	A.biruta(em(g, 300, -1.2, 53), 13)
	A.biruta(em(g, -330, -1.2, 53), 13)
	A.biruta(em(g, 430, -1.2, -150), 13)
	local l = em(g, -S.MEIA - ESCAPE - 13, -1.2, 0)
	for i = -7, 7 do
		if i == 0 then
			continue -- as luzes de aproximação passam no meio
		end
		l:caixa(
			"Antena",
			-0.2,
			0.2,
			0,
			3.6,
			i * 3 - 0.2,
			i * 3 + 0.2,
			if i % 2 == 0 then World.vermelho else World.branco
		)
		l:enfeite("Antena", -2.6, 2.6, 3.2, 3.5, i * 3 - 0.12, i * 3 + 0.12, World.laranja)
	end
	l:enfeite("Antena", -0.15, 0.15, 1.2, 1.5, -21, 21, A.METAL)
	local r = em(g, S.MEIA - S.TOQUE - 26, -1.2, 53)
	r:caixa("Abrigo", 3, 9, -1, 6, -3, 3, World.branco)
	r:enfeite("Faixa", 2.9, 9.1, 4, 5, -3.1, 3.1, World.laranja)
	r:caixa("Mastro", -0.4, 0.4, -1, 24, -0.4, 0.4, World.vermelho)
	for k = 0, 2 do
		r:enfeite("Antena", 0.4, 1, 8 + k * 6, 9.4 + k * 6, -2.4, 2.4, World.branco)
		r:enfeite("Mastro", -0.45, 0.45, 5 + k * 6, 8 + k * 6, -0.45, 0.45, World.branco)
	end
	-- mato rasteiro e pedras; árvore só fora da cerca (VerdeDoAeroporto)
	for i = 1, 460 do
		local x = s:NextNumber(-626, 624)
		local z = if i % 3 == 0 then s:NextNumber(44, 58) else s:NextNumber(-266, -44)
		local fora = not S.dentro(x + centro.X, z + centro.Z)
		if fora or S.piso(x, z, 4) or S.ocupado(x, z) or math.abs(math.abs(x) - 410) < 6 then
			continue
		end
		local q = em(g, x, -1.2, z, i * 47)
		if i % 9 == 0 then
			MataPecas.pedrinha(q, s:NextNumber(0.6, 1.3), s)
		elseif i % 5 == 0 then
			MataPecas.flores(q, s)
		elseif i % 7 == 0 and z < -110 then
			MataPecas.arbusto(q, s:NextNumber(1.2, 2), s)
		else
			MataPecas.capim(q, s:NextNumber(1, 2), s)
		end
	end
	PatioPecas.noite(g)
end

-- O ponto do mundo (x, z) fica do lado de dentro da cerca?
function S.dentro(x: number, z: number): boolean
	local sim = false
	local n = #S.CERCA
	for i, a in S.CERCA do
		local b = S.CERCA[i % n + 1]
		if (a[2] > z) ~= (b[2] > z) and x < a[1] + (b[1] - a[1]) * (z - a[2]) / (b[2] - a[2]) then
			sim = not sim
		end
	end
	return sim
end

-- (x, z) fica num piso da pista, do táxi, dos pátios ou das ligações (com `folga` em volta)?
function S.piso(x: number, z: number, folga: number): boolean
	local m, b = S.MEIA + ESCAPE + folga, S.BORDA + ACOST + folga
	if math.abs(x) < m and math.abs(z) < b then
		return true
	end
	local reto, w = S.PONTA - S.CURVA, S.TAXI_MEIA + folga
	if math.abs(x) <= reto and math.abs(z - S.TAXI) < w then
		return true
	end
	if math.abs(x) > reto and z < 0 then
		local d = math.sqrt((math.abs(x) - reto) ^ 2 + (z - S.TAXI - S.CURVA) ^ 2)
		if math.abs(d - S.CURVA) < w then
			return true
		end
	end
	for _, p in S.PATIOS do
		if x > p[1] - folga and x < p[2] + folga and z > p[3] - folga and z < p[4] + folga then
			return true
		end
	end
	for _, q in S.SAIDAS do
		if math.abs(x - q) < w and z > S.TAXI and z < 0 then
			return true
		end
	end
	for _, q in cantos() do
		local dx, dz = (x - q[1]) * q[3], (z - q[2]) * q[4]
		if dx > -folga and dz > -folga and dx + dz < q[5] then
			return true
		end
	end
	return false
end

-- Lugar dos prédios, ao norte dos pátios.
function S.ocupado(x: number, z: number): boolean
	local X, Z = x + S.CENTRO.X, z + S.CENTRO.Z
	return (X < 26 and Z < 920) or (X > 140 and X < 432 and Z < 840)
end

function S.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	pista(o)
	taxi(o)
	patioDoTerminal(o)
	patioDoHangar(o)
	arredores(o)
	Luzes.pista(o, {
		meia = S.MEIA,
		borda = S.BORDA,
		topo = S.TOPO,
		toque = S.TOQUE,
		terra = S.TERRA,
		saidas = { -S.PONTA, S.PONTA, table.unpack(S.SAIDAS) },
	})
end

-- Chão: terra embaixo dos pisos (a grama furaria o concreto) e grama rente no resto.
function S.terreno(x: number, z: number): (number?, Enum.Material)
	if S.piso(x, z, 3) then
		return -1.5, Enum.Material.Ground
	end
	return nil, Enum.Material.Grass
end

function S.planta(): any
	local m = S.MEIA + ESCAPE + 6
	return {
		construir = S.construir,
		semChao = true,
		natural = true,
		altura = S.CENTRO.Y,
		faixa = { -12, 16 },
		alem = { { -m, m, S.PATIOS[1][3] - 4, S.BORDA + ACOST + 6 } },
		terreno = S.terreno,
	}
end

return S
