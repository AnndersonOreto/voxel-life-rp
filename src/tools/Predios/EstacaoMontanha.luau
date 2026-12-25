--!strict
-- Estação Montanha (VOX-33): um chalé de toras com base de pedra e lareira, encostado na
-- plataforma de tábuas, entre o paredão da montanha e o mar. A trilha da Marina do norte passa
-- em frente e sobe por uma escada de pedra.
--
-- Coordenadas: x ao longo do trilho (leste +), z = 0 no eixo dele, o mar em -Z e a montanha em
-- +Z; y = 0 na altura S.CENTRO.Y, 1,2 acima do perfil do trilho (como nas outras estações).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local B = require(script.Parent.PraiaPecas)
local E = require(script.Parent.EstacaoPecas)
local G = require(script.Parent.MontanhaPecas)
local HospitalMoveis = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local MataPecas = require(script.Parent.MataPecas)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em
local LENHO = Enum.Material.Wood
local TABUA = Mat.boardwalk
local ROCHA = Enum.Material.Rock

local S = {}

S.CENTRO = Vector3.new(-296.25, 16.43, -1344.75)
S.LARGURA = 112
S.FUNDO = 60
S.PLATAFORMA = { -54, 54, -18.4, -5.5 } -- x0, x1, z0, z1
S.PREDIO = { -46, -12, -33, -18.4 }
S.ESCADA = { 8, 18 } -- x da escada da trilha
S.CHAO = -1.4 -- a terra em volta

local F = E.PLATAFORMA
local X0, X1, Z0, Z1 = S.PREDIO[1], S.PREDIO[2], S.PREDIO[3], S.PREDIO[4]
local ALTO = 13
local TORA = World.carvalho:Lerp(World.abeto, 0.45)
local ESCURA = World.abeto:Lerp(World.marrom, 0.55)
local PEDRA = World.pedra:Lerp(World.cinzaClaro, 0.4)
local TELHA = World.verde:Lerp(World.preto, 0.38)
local FORRO = World.betula:Lerp(World.abeto, 0.25)

-- Parede de toras deitadas, com os vãos; a face de dentro é de tábua clara.
local function toras(o: Kit.Obra, eixo: string, pos: number, fora: number, a: number, b: number, vaos: { Kit.Vao })
	local claro, escuro = FORRO, TORA:Lerp(ESCURA, 0.5)
	o:parede(
		eixo,
		pos,
		a,
		b,
		F,
		ALTO,
		0.8,
		if fora < 0 then escuro else claro,
		vaos,
		if fora < 0 then claro else escuro
	)
	local y, i = F + 1.9, 0
	while y < ALTO - 0.2 do
		for _, r in Kit.recortar(a, b, y, math.min(y + 1.16, ALTO), vaos) do
			if r[4] - r[3] > 0.3 then
				local c, d = P.lados(fora, 0.3, 0.8)
				local cor = TORA:Lerp(ESCURA, i % 3 * 0.12)
				if eixo == "x" then
					o:enfeite("Tora", r[1], r[2], r[3], r[4], pos + c, pos + d, cor, LENHO)
				else
					o:enfeite("Tora", pos + c, pos + d, r[3], r[4], r[1], r[2], cor, LENHO)
				end
			end
		end
		y += 1.3
		i += 1
	end
	-- a base de pedra
	for _, r in Kit.recortar(a, b, -4, F + 1.9, vaos) do
		local c, d = P.lados(fora, 0.3, 1)
		if eixo == "x" then
			o:caixa("Base", r[1], r[2], r[3], r[4], pos + c, pos + d, PEDRA, ROCHA)
		else
			o:caixa("Base", pos + c, pos + d, r[3], r[4], r[1], r[2], PEDRA, ROCHA)
		end
	end
end

local function chale(o: Kit.Obra)
	local g = o:grupo("Chale")
	g:caixa("Fundacao", X0, X1, -4.5, F - 0.1, Z0, Z1, PEDRA, ROCHA)
	g:caixa("Piso", X0 + 0.4, X1 - 0.4, F - 0.1, F, Z0 + 0.4, Z1, ESCURA:Lerp(World.betula, 0.25), TABUA)
	local porta: Kit.Vao = { -24, -17, F, F + 8.4 }
	local guiche: Kit.Vao = { -41, -35, F + 3.4, F + 7.4 }
	local janela: Kit.Vao = { -32, -27, 5, 10.6 }
	local mar: { Kit.Vao } = { { -42, -36, 5, 10.6 }, { -22, -16, 5, 10.6 } }
	local lado: { Kit.Vao } = { { -29, -23, 5, 10.6 } }
	local nada: { Kit.Vao } = {}
	toras(g, "x", Z1 - 0.4, 1, X0, X1, { porta, guiche, janela })
	toras(g, "x", Z0 + 0.4, -1, X0, X1, mar)
	toras(g, "z", X1 - 0.4, 1, Z0 + 0.8, Z1 - 0.8, lado)
	toras(g, "z", X0 + 0.4, -1, Z0 + 0.8, Z1 - 0.8, nada)
	g:janela("x", Z1 - 0.4, janela, ESCURA, ESCURA)
	for _, v in mar do
		g:janela("x", Z0 + 0.4, v, ESCURA, ESCURA)
	end
	g:janela("z", X1 - 0.4, lado[1], ESCURA, ESCURA)
	g:portaNoVao("x", Z1 - 0.4, porta, TELHA, ESCURA, false, true)
	-- pontas das toras nos cantos
	for _, x in { X0, X1 } do
		for _, z in { Z0, Z1 } do
			g:caixa("Canto", x - 0.9, x + 0.9, -4, ALTO, z - 0.9, z + 0.9, ESCURA, LENHO)
		end
	end
	-- telhado de duas águas, que avança por cima da plataforma
	B.duasAguas(g, { X0, X1, Z0 - 1, -8.6 }, ALTO, 11, 2.6, TELHA, TORA, TABUA)
	for i = 0, 8 do
		local x = X0 - 1.6 + i * (X1 - X0 + 3.2) / 8
		local zm, meia = (Z0 - 9.6) / 2, (-8.6 - Z0 + 1) / 2
		for _, s in { -1, 1 } do
			g:barra(
				"Caibro",
				Vector3.new(x, ALTO + 10.4, zm),
				Vector3.new(x, ALTO + 10.4 - 11 * 1.18, zm + s * meia * 1.18),
				0.5,
				0.7,
				ESCURA
			)
		end
	end
	g:enfeite("Viga", X0 - 2, X1 + 2, ALTO - 1, ALTO, -9.6, -8.8, ESCURA, LENHO)
	for _, x in { X0 + 1, X0 + 12, X1 - 11, X1 - 1 } do
		g:caixa("Esteio", x - 0.5, x + 0.5, F, ALTO - 1, -9.7, -8.7, ESCURA, LENHO)
		for _, s in { -1, 1 } do
			g:barra(
				"MaoFrancesa",
				Vector3.new(x, ALTO - 4, -9.2),
				Vector3.new(x + s * 3, ALTO - 1, -9.2),
				0.5,
				0.5,
				ESCURA
			)
		end
		g:barra("MaoFrancesa", Vector3.new(x, ALTO - 0.6, -9.2), Vector3.new(x, ALTO - 0.6, Z1), 0.5, 0.7, ESCURA)
	end
	-- chaminé de pedra no lado oeste, com a lareira por dentro
	g:caixa("Chamine", X0 - 3, X0 + 0.2, -4, 15, -30.6, -22.6, PEDRA, ROCHA)
	g:caixa("Chamine", X0 - 2.6, X0 + 0.2, 15, 29, -29, -24.2, PEDRA:Lerp(World.cinza, 0.12), ROCHA)
	g:caixa("Chamine", X0 - 3.1, X0 + 0.7, 29, 30, -29.5, -23.7, World.cinza, ROCHA)
	-- o nome, no lado da plataforma
	em(g, -28.5, 0, -8.5, 180):letreiroGrande("MONTANHA", 0, ALTO - 2.2, 0, 16, 2.6, ESCURA, World.quartzo)
	em(g, -29, 0, Z0 - 0.6):letreiroGrande("MONTANHA", 0, ALTO - 1.1, 0, 12, 2, ESCURA, World.quartzo)
end

local function interior(o: Kit.Obra)
	local g = o:grupo("Interior")
	local x = X0 + 0.9
	-- lareira
	g:caixa("Lareira", x, x + 1.8, F, F + 6, -31, -22.2, PEDRA, ROCHA)
	g:enfeite("Boca", x + 1.7, x + 1.9, F + 0.6, F + 4, -29, -24.2, World.preto)
	g:caixa("Borda", x, x + 3, F, F + 0.6, -31, -22.2, PEDRA:Lerp(World.cinza, 0.2), ROCHA)
	g:caixa("Prateleira", x - 0.1, x + 2.6, F + 6, F + 6.5, -31.6, -21.6, ESCURA, LENHO)
	for i = 0, 2 do
		local z = -28 + i * 1.4
		g:enfeite("Lenha", x + 1.9, x + 2.5, F + 0.6, F + 1.2, z - 0.8, z + 0.9, ESCURA, LENHO)
	end
	local fogo = g:enfeite("Fogo", x + 1.95, x + 2.4, F + 1.2, F + 2.6, -27.8, -25.4, World.laranja, Mat.light)
	local luz = Instance.new("PointLight")
	luz.Color = Color3.fromRGB(255, 170, 90)
	luz.Range = 18
	luz.Brightness = 0.6
	luz.Parent = fogo
	-- bilheteria: balcão atrás do guichê da plataforma
	local b = em(g, -38, F, Z1 - 1.9)
	b:caixa("Balcao", -4, 4, 0, 3.4, -0.4, 1.1, ESCURA, LENHO)
	b:ponto("bilheteria", 0, 3, 4.4, 0):SetAttribute("lugar", 1)
	g:vidro(-41, -35, F + 4.4, F + 7.4, Z1 - 0.5, Z1 - 0.4)
	g:enfeite("Peitoril", -41.6, -34.4, F + 3, F + 3.4, Z1 - 1.4, Z1 + 1.2, ESCURA, LENHO)
	g:guarda("z", -33.4, -23.6, Z1 - 0.8, F, ESCURA)
	-- espera, em volta do fogo e das janelas do mar
	E.bancoDuplo(em(g, -30.4, F, -30), 7)
	E.bancoDuplo(em(g, -15.6, F, -26, 90), 7)
	HospitalMoveis.maquina(em(g, -25.6, F, Z0 + 2.4, 180), World.vermelho)
	g:enfeite("Tapete", -42, -34, F, F + 0.06, -30, -23.4, World.vermelho:Lerp(World.marrom, 0.4), Enum.Material.Fabric)
	G.pilha(em(g, -20, F, Z0 + 2), 3, 3, 0.8, Random.new(4))
	for _, lx in { -36, -21 } do
		local l = em(g, lx, 15, -24.6)
		l:enfeite("Corrente", -0.05, 0.05, -1, 6, -0.05, 0.05, World.preto)
		G.lampiao(l, 24, 0.34)
	end
end

local function plataforma(o: Kit.Obra)
	local g = o:grupo("Plataforma")
	local p = S.PLATAFORMA
	local a, b, z0, z1 = p[1], p[2], p[3], p[4]
	g:caixa("Plataforma", a, b, -5, F - 0.35, z0 + 0.3, z1 - 0.3, PEDRA, ROCHA)
	local n = 9
	for i = 0, n - 1 do
		local c, d = a + (b - a) * i / n, a + (b - a) * (i + 1) / n
		g:caixa("Tabuas", c, d, F - 0.35, F, z0, z1 - 1.3, ESCURA:Lerp(World.betula, 0.22 + i % 3 * 0.06), TABUA)
	end
	g:caixa("Beira", a, b, F - 0.6, F + 0.04, z1 - 1.3, z1 + 0.25, PEDRA:Lerp(World.branco, 0.2), Mat.sidewalk)
	g:enfeite("PisoTatil", a, b, F, F + 0.07, z1 - 2.8, z1 - 1.6, World.amarelo)
	-- guarda-corpo de toras, aberto na escada
	local e = S.ESCADA
	local y = F
	for _, q in { { X1 + 0.6, e[1] }, { e[2], b - 0.3 } } do
		G.corrimao(g, Vector3.new(q[1], y, z0 + 0.4), Vector3.new(q[2], y, z0 + 0.4), false)
	end
	G.corrimao(g, Vector3.new(a + 0.3, y, z0 + 0.4), Vector3.new(X0 - 0.6, y, z0 + 0.4), false)
	for _, x in { a + 0.3, b - 0.3 } do
		G.corrimao(g, Vector3.new(x, y, z0 + 0.4), Vector3.new(x, y, z1 - 0.8), false)
	end
	-- escada de pedra até a trilha
	g:lance(e[1], e[2], z0 - 4.4, z0, S.CHAO, F, -4, PEDRA)
	for _, x in { e[1], e[2] } do
		g:caixa("Mureta", x - 0.8, x + 0.8, -4, F + 0.6, z0 - 4.8, z0, PEDRA, ROCHA)
		g:caixa("Capa", x - 1, x + 1, F + 0.6, F + 1, z0 - 5, z0 + 0.1, PEDRA:Lerp(World.branco, 0.2), Mat.sidewalk)
	end
	for _, x in { -2, 26, 44 } do
		E.bancoDuplo(em(g, x, F, -13.4), 8)
	end
	for _, x in { 13, 50 } do
		B.lampiao(em(g, x, F, z0 + 1.2, 180), 9)
	end
	B.lampiao(em(g, -50.5, F, z0 + 1.2, 180), 9)
	B.lampiao(em(g, 34, F, z0 + 1.2, 180), 9)
	G.placa(em(g, 20, F, -15.6, 180), "MONTANHA", 9, 2, 4.6)
	E.lixeira(em(g, 6, F, -16.6))
	for i, x in { -44, -26, 2, 20, 40 } do
		local q = g:ponto("embarque", x, F + 3, -9.4, 180)
		q:SetAttribute("plataforma", 1)
		q:SetAttribute("lugar", i)
	end
	-- luz embaixo do beiral
	for _, x in { -40, -29, -18 } do
		local l = g:enfeite("Lampada", x - 0.7, x + 0.7, ALTO - 1.6, ALTO - 1.1, -12.7, -11.3, World.betula)
		PatioPecas.luz(l, 20, 0.5)
		g:enfeite("Haste", x - 0.06, x + 0.06, ALTO - 1.1, ALTO + 2.4, -12.06, -11.94, World.preto)
	end
	PatioPecas.noite(g)
end

local function natureza(o: Kit.Obra)
	local g = o:grupo("Natureza")
	local s = Random.new(1912)
	-- pinheiros e pedras entre o trilho e o paredão, e nas duas pontas
	for i, q in { { -50, 13 }, { -34, 15 }, { -14, 13.4 }, { 6, 15 }, { 24, 13 }, { 42, 14.6 } } do
		if i % 2 == 0 then
			B.rochedo(em(g, q[1], -1, q[2], i * 60), 3, s)
		else
			G.pinheiro(em(g, q[1], -1.6, q[2], i * 70), 20 + i * 2, s)
		end
	end
	for i, q in { { -52, -25 }, { 48, -24 }, { 30, -27 }, { -6, -27 } } do
		if i < 4 then
			G.pinheiro(em(g, q[1], -2, q[2], i * 50), 17 + i * 2, s)
		else
			B.rochedo(em(g, q[1], -1.4, q[2]), 2, s)
		end
	end
	for i = 1, 34 do
		local x = s:NextNumber(-54, 54)
		local z = if i % 3 == 0 then s:NextNumber(9.6, 13) else s:NextNumber(-26, -20)
		local livre = z > 0 or (x > X1 + 3 and (x < S.ESCADA[1] - 2 or x > S.ESCADA[2] + 2))
		if livre then
			local q = em(g, x, S.CHAO - 0.1, z, i * 47)
			if i % 5 == 0 then
				MataPecas.pedrinha(q, s:NextNumber(0.6, 1.2), s)
			elseif i % 4 == 0 then
				MataPecas.flores(q, s)
			else
				MataPecas.capim(q, s:NextNumber(1, 1.8), s)
			end
		end
	end
	G.pilha(em(g, -8.4, S.CHAO, -22, 90), 5, 4, 1, s)
end

function S.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	chale(o)
	interior(o)
	plataforma(o)
	natureza(o)
end

S.INICIO = Vector3.new(13, S.CHAO, -25)
S.LIMITES = { -54, 54, -30, -5 }
function S.alvos(): { [string]: Vector3 }
	return {
		plataforma = Vector3.new(13, F, -10),
		ponta_leste = Vector3.new(51, F, -9),
		ponta_oeste = Vector3.new(-51, F, -9),
		espera = Vector3.new(-21, F, -25),
		lareira = Vector3.new(-39, F, -26),
	}
end

-- Chão: terra embaixo da estação e na chegada da trilha; o resto fica como é.
function S.terreno(x: number, z: number): (number?, Enum.Material)
	local p = S.PREDIO
	local naPlataforma = z > S.PLATAFORMA[3] - 1 and z < S.PLATAFORMA[4]
	if naPlataforma or (x > p[1] - 4 and x < p[2] + 1 and z > p[3] - 1 and z < p[4]) then
		return -2.2, Enum.Material.Ground
	end
	if z <= S.PLATAFORMA[3] and z > -31 and x > p[2] then
		local trilha = x > S.ESCADA[1] - 2 and x < S.ESCADA[2] + 2
		return S.CHAO, if trilha then Enum.Material.Ground else Enum.Material.Grass
	end
	return nil, Enum.Material.Ground
end

function S.planta(): any
	local m, f = S.LARGURA / 2, S.FUNDO / 2
	return {
		construir = S.construir,
		semChao = true,
		natural = true,
		altura = S.CENTRO.Y,
		faixa = { -12, 22 },
		alem = { { -m, m, -f - 4, f } },
		terreno = S.terreno,
	}
end

return S
