--!strict
-- Pista do aeroporto (VOX-33): 1.040 studs de concreto em placas, com juntas, remendos e marcas
-- de pneu, e as marcações de verdade: soleira, número (09 a oeste, 27 a leste), eixo, zona de
-- toque, ponto ideal de toque e bordas. Ao norte, a pista de táxi e o pátio dos aviões.
--
-- Coordenadas: x ao longo da pista (leste +), z = 0 no eixo dela, a avenida em -Z; y = 0 na
-- altura da calçada. As luzes ficam em PistaLuzes.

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

S.CENTRO = Vector3.new(220, 13.2, 1180) -- no mundo
S.MEIA = 520 -- metade do comprimento
S.BORDA = 36 -- meia largura entre as linhas de borda
S.TOPO = -0.6 -- piso da pista
S.TOQUE = 150 -- da soleira ao ponto ideal de toque
S.TAXI = -86 -- z do eixo do táxi
S.TAXI_MEIA = 13
S.SAIDAS = { -505, -262, -10, 252, 505 } -- x das ligações do táxi com a pista
S.PATIO = { -246, 236, -163, -99 } -- x0, x1, z0, z1
S.ATERRO = { -596, 676, -230, 72 } -- terra firme em volta (dentro do enrocamento)
S.POSICOES = { -150, -92 } -- x do eixo de cada avião no Terminal
S.PARADAS = { 24, 74 } -- posições soltas, em frente ao Hangar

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
	local p = o:enfeite("Pintura", x0, x1, S.TOPO - 0.1, S.TOPO + 0.02, z0, z1, cor or TINTA, CONCRETO)
	p.CastShadow = false
end

local function risca(o: Kit.Obra, a: Vector3, b: Vector3, larg: number, cor: Color3)
	o:barra("Pintura", a + Vector3.yAxis * (S.TOPO - 0.03), b + Vector3.yAxis * (S.TOPO - 0.03), larg, 0.1, cor)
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

local function taxi(o: Kit.Obra)
	local g = o:grupo("Taxi")
	local s = Random.new(33)
	local m, z, w = S.MEIA, S.TAXI, S.TAXI_MEIA
	placas(g, -m, m, z - w, z + w, 52, 1, s)
	pinta(g, -m + 15, m - 15, z - 0.35, z + 0.35, AMARELO)
	local azuis: { { number } } = {}
	local norte, sul = z - w - 1, z + w + 1
	for x = -m, m, 20 do
		if x < S.PATIO[1] - 4 or x > S.PATIO[2] + 4 then
			table.insert(azuis, { x, norte })
		end
		local livre = true
		for _, q in S.SAIDAS do
			livre = livre and math.abs(x - q) > 19
		end
		if livre then
			table.insert(azuis, { x, sul })
		end
	end
	for i, x in S.SAIDAS do
		local h = g:grupo("Saida")
		local z0, z1 = z + w, -S.BORDA - ACOST
		placas(h, x - 15, x + 15, z0, z1, 2, 2, s)
		pinta(h, x - 0.35, x + 0.35, z, -S.BORDA + 12, AMARELO)
		-- parada antes da pista: duas linhas cheias e duas tracejadas
		local zp = z1 - 10
		pinta(h, x - 15, x + 15, zp, zp + 0.5, AMARELO)
		pinta(h, x - 15, x + 15, zp + 1.1, zp + 1.6, AMARELO)
		for k = 0, 7 do
			local a = x - 15 + k * 4
			pinta(h, a, a + 2, zp + 2.2, zp + 2.7, AMARELO)
			pinta(h, a, a + 2, zp + 3.3, zp + 3.8, AMARELO)
		end
		for _, l in { -1, 1 } do
			table.insert(azuis, { x + l * 16, z0 + 6 })
			table.insert(azuis, { x + l * 16, z1 - 4 })
		end
		A.placaDePista(em(h, x + 21, -1.2, zp), if i < 3 then "09-27" else "27-09", true)
		A.placaDePista(em(h, x - 20, -1.2, z0 + 4, 90), "A" .. i)
	end
	Luzes.taxi(g, azuis, S.TOPO)
end

local function patio(o: Kit.Obra)
	local g = o:grupo("PatioDosAvioes")
	local s = Random.new(71)
	local p = S.PATIO
	placas(g, p[1], p[2], p[3], p[4], 24, 3, s)
	-- a guia de cada avião: do táxi até a parada
	local function guia(x: number, z: number, n: string)
		pinta(g, x - 0.35, x + 0.35, z, S.TAXI, AMARELO)
		pinta(g, x - 4, x + 4, z - 0.35, z + 0.35, AMARELO)
		for _, l in { -1, 1 } do
			pinta(g, x + l * 27.5 - 0.3, x + l * 27.5 + 0.3, p[3] + 6, p[4] - 2, World.vermelho)
		end
		local q = em(g, x + 7, S.TOPO, z + 4)
		q:enfeite("Numero", -2.6, 2.6, -0.1, 0.03, -2.6, 2.6, World.preto)
		local placa = q:enfeite("Numero", -2.3, 2.3, -0.1, 0.05, -2.3, 2.3, AMARELO)
		Pecas.escrever(placa, n, World.preto, { Enum.NormalId.Top })
	end
	for i, x in S.POSICOES do
		guia(x, p[3] + 18, tostring(i))
	end
	for i, x in S.PARADAS do
		guia(x, p[3] + 22, tostring(i + 2))
		g:ponto("spawn_de_aviao", x, S.TOPO + 3, p[3] + 34, 0):SetAttribute("numero", i + 1)
	end
	g:ponto("spawn_de_aviao", S.POSICOES[2], S.TOPO + 3, p[3] + 34, 0):SetAttribute("numero", 1)
	-- faixa de serviço junto dos prédios
	for x = p[1] + 4, p[2] - 6, 9 do
		pinta(g, x, x + 5, p[3] + 1.4, p[3] + 1.9)
	end
	-- óleo no concreto
	for i = 1, 26 do
		local x, z = s:NextNumber(p[1] + 8, p[2] - 8), s:NextNumber(p[3] + 8, p[4] - 4)
		local c = g:coluna(
			"Mancha",
			x,
			z,
			S.TOPO - 0.08,
			S.TOPO + 0.02 + i % 3 * 0.005,
			s:NextNumber(1.6, 5),
			World.preto,
			false
		)
		c.Transparency = 0.72
		c.CastShadow = false
	end
	-- veículos de apoio
	A.bagagem(em(g, -196, S.TOPO, -146, -60), 2)
	A.bagagem(em(g, -120, S.TOPO, -151, 90), 1)
	T.tanque(em(g, -214, S.TOPO, -122, 30), World.branco, A.METAL, World.vermelho)
	-- um jato parado longe do Terminal, com a escada na porta da frente
	A.jato(em(g, 182, S.TOPO, -130), World.verde:Lerp(World.preto, 0.2), World.amarelo)
	A.escada(em(g, 178.6, S.TOPO, -130 + A.JATO.porta, -90), A.JATO.piso)
	for _, q in { { -160, -150 }, { -140, -150 }, { -174, -122 }, { -126, -122 } } do
		A.cone(em(g, q[1], S.TOPO, q[2]))
	end
	for _, q in { { -222, -160 }, { -28, -160 }, { 110, -160 }, { 228, -160 } } do
		I.poste(em(g, q[1], S.TOPO, q[2], 180), 27, false)
	end
end

---------------------------------------------------------------------------------------------
-- Em volta

local function arredores(o: Kit.Obra)
	local g = o:grupo("Arredores")
	local a = S.ATERRO
	local s = Random.new(412)
	-- mureta de concreto na beira do aterro; abre no píer das luzes
	local x0, x1, z1 = a[1] + 14, a[2] - 14, a[4] - 12
	local function mureta(p: Vector3, q: Vector3)
		local n = math.max(1, math.round((q - p).Magnitude / 44))
		for i = 0, n - 1 do
			local u, v = p:Lerp(q, i / n), p:Lerp(q, (i + 1) / n)
			I.viga(g, "Mureta", u, v, 1.1, 3.4, A.CONCRETO:Lerp(World.cinza, 0.12))
			local d = Vector3.yAxis * 1.85
			g:barra("Capa", u + d, v + d, 1.5, 0.3, A.CONCRETO)
		end
	end
	local y = -0.9
	mureta(Vector3.new(x0, y, z1), Vector3.new(x1, y, z1))
	mureta(Vector3.new(x1, y, z1), Vector3.new(x1, y, 4))
	mureta(Vector3.new(x1, y, -4), Vector3.new(x1, y, -190))
	mureta(Vector3.new(x0, y, z1), Vector3.new(x0, y, 4))
	mureta(Vector3.new(x0, y, -4), Vector3.new(x0, y, -222))
	-- cerca do lado da avenida, entre os prédios (coordenadas do mundo, menos o centro)
	local function cerca(ax: number, az: number, bx: number, bz: number)
		local c = S.CENTRO
		I.alambrado(em(g, 0, -1.2, 0), Vector3.new(ax - c.X, 0, az - c.Z), Vector3.new(bx - c.X, 0, bz - c.Z), 9)
	end
	cerca(-362, 943, -138, 943)
	cerca(-138, 943, -138, 1013)
	cerca(-138, 1013, 2, 1013)
	cerca(142, 947, 155, 947)
	cerca(185, 947, 196, 947)
	cerca(300, 947, 332, 947)
	cerca(444, 943, 640, 943)
	cerca(640, 943, 640, 1010)
	cerca(640, 1010, 882, 1010)
	-- biruta, antena do localizador (atrás da cabeceira oeste) e as da rampa de planeio
	A.biruta(em(g, 330, -1.2, 58), 13)
	A.biruta(em(g, -330, -1.2, 58), 13)
	local l = em(g, -573, -1.2, 0)
	for i = -7, 7 do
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
	local r = em(g, S.MEIA - S.TOQUE - 20, -1.2, 58)
	r:caixa("Abrigo", 3, 9, -1, 6, -3, 3, World.branco)
	r:enfeite("Faixa", 2.9, 9.1, 4, 5, -3.1, 3.1, World.laranja)
	r:caixa("Mastro", -0.4, 0.4, -1, 24, -0.4, 0.4, World.vermelho)
	for k = 0, 2 do
		r:enfeite("Antena", 0.4, 1, 8 + k * 6, 9.4 + k * 6, -2.4, 2.4, World.branco)
		r:enfeite("Mastro", -0.45, 0.45, 5 + k * 6, 8 + k * 6, -0.45, 0.45, World.branco)
	end
	-- mato rasteiro e pedras longe das pistas
	for i = 1, 150 do
		local x = s:NextNumber(a[1] + 20, a[2] - 20)
		local z = if i % 3 == 0 then s:NextNumber(48, 56) else s:NextNumber(-226, -106)
		if S.piso(x, z, 5) or S.ocupado(x, z) then
			continue
		end
		local q = em(g, x, -1.2, z, i * 47)
		if i % 9 == 0 then
			MataPecas.pedrinha(q, s:NextNumber(0.6, 1.3), s)
		elseif i % 5 == 0 then
			MataPecas.flores(q, s)
		else
			MataPecas.capim(q, s:NextNumber(1, 2), s)
		end
	end
	-- arbustos e árvores baixas só do lado da avenida, longe da pista
	for i = 1, 44 do
		local x = if i % 2 == 0 then s:NextNumber(-574, -372) else s:NextNumber(236, 412)
		local z = s:NextNumber(-228, -176)
		if S.piso(x, z, 6) or S.ocupado(x, z) then
			continue
		end
		local q = em(g, x, -1.4, z, i * 61)
		if i % 4 < 2 then
			MataPecas.arvore(q, s:NextNumber(11, 16), s:NextNumber(7, 10), s)
		else
			MataPecas.arbusto(q, s:NextNumber(1.4, 2.6), s)
		end
	end
	PatioPecas.noite(g)
end

-- (x, z) fica num piso da pista, do táxi, do pátio ou das saídas (com `folga` em volta)?
function S.piso(x: number, z: number, folga: number): boolean
	local m, b = S.MEIA + ESCAPE + folga, S.BORDA + ACOST + folga
	if math.abs(x) < m and math.abs(z) < b then
		return true
	end
	if math.abs(x) < S.MEIA + folga and math.abs(z - S.TAXI) < S.TAXI_MEIA + folga then
		return true
	end
	local p = S.PATIO
	if x > p[1] - folga and x < p[2] + folga and z > p[3] - folga and z < p[4] + folga then
		return true
	end
	for _, q in S.SAIDAS do
		if math.abs(x - q) < 15 + folga and z > S.TAXI and z < 0 then
			return true
		end
	end
	return false
end

-- Lugar dos prédios, do heliponto e do estacionamento, entre o pátio e a avenida.
function S.ocupado(x: number, z: number): boolean
	return x > -362 and x < 230 and z > -244 and z < -160
end

function S.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	pista(o)
	taxi(o)
	patio(o)
	arredores(o)
	Luzes.pista(o, {
		meia = S.MEIA,
		borda = S.BORDA,
		topo = S.TOPO,
		toque = S.TOQUE,
		terra = { S.ATERRO[2] - S.MEIA, -S.ATERRO[1] - S.MEIA },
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
		alem = { { -m, m, S.PATIO[3] - 4, S.BORDA + ACOST + 6 } },
		terreno = S.terreno,
	}
end

return S
