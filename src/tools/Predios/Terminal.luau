--!strict
-- Terminal do aeroporto (VOX-33): saguão alto de vidro com telhado em onda e forro de madeira,
-- check-in em frente à entrada, raio-x, desembarque com esteira de malas e a sala de embarque
-- toda de vidro para a pista, com dois portões e pontes até os aviões.
--
-- Coordenadas: z = 0 na beira do lote (a volta de mão única em -Z), +z para o pátio; o norte é +x.
-- y = 0 na altura da calçada; o pátio dos aviões fica em Pista.TOPO.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local A = require(script.Parent.AeroportoPecas)
local B = require(script.Parent.PraiaPecas)
local H = require(script.Parent.HospitalMoveis)
local I = require(script.Parent.IndustriaPecas)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Pista = require(script.Parent.Pista)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local U = require(script.Parent.UrbanoPecas)

local World = Style.World
local Mat = Style.Material
local em = P.em

local S = {}

S.LARGURA = 140
S.FUNDO = 74
S.CENTRO = Vector3.new(-16, 13.2, 844) -- no mundo; a frente olha para o oeste
S.PISO = 0.5
-- x do eixo de cada avião e da ponte, que fica à esquerda dele
S.PORTOES = { { aviao = -2, ponte = -11 }, { aviao = 56, ponte = 47 } }
S.CABINE = { 94, 101 } -- z da ponta das pontes
S.ALTO_DA_PONTE = Pista.TOPO + A.JATO.piso

local F = S.PISO
local X = 66 -- meia largura do prédio
local ZF, ZM, ZT = 18, 46, 73.5 -- fachada, parede do meio e o vidro da pista
local PATIO = Pista.TOPO
local MADEIRA = World.betula:Lerp(World.abeto, 0.28)
local PEDRA = World.cinzaClaro:Lerp(World.quartzo, 0.62)
local ESTOFADO = World.azul:Lerp(World.cinza, 0.35)
-- a onda do telhado: { z, y }
local ONDA = {
	{ 4, 23.4 },
	{ 11, 27 },
	{ 19, 29.4 },
	{ 28, 30 },
	{ 37, 28.6 },
	{ 46, 25.4 },
	{ 55, 21.6 },
	{ 64, 18.4 },
	{ 76, 16.2 },
}

local function alturaDaOnda(z: number): number
	for i = 2, #ONDA do
		local a, b = ONDA[i - 1], ONDA[i]
		if z <= b[1] or i == #ONDA then
			return a[2] + (b[2] - a[2]) * (z - a[1]) / (b[1] - a[1])
		end
	end
	return ONDA[1][2]
end

---------------------------------------------------------------------------------------------
-- Casca do prédio

local function telhado(o: Kit.Obra)
	local g = o:grupo("Telhado")
	for i = 2, #ONDA do
		local a, b = ONDA[i - 1], ONDA[i]
		local p, q = Vector3.new(0, a[2] + 0.9, a[1]), Vector3.new(0, b[2] + 0.9, b[1])
		I.viga(g, "Telhado", p, q + (q - p).Unit * 0.2, X * 2 + 8, 0.6, A.BRANCO)
		local d = Vector3.yAxis * 0.55
		g:barra("Forro", p - d, q - d + (q - p).Unit * 0.12, X * 2 + 6.6, 0.4, MADEIRA)
		-- nervuras de aço e as fitas de luz do forro
		for k = -3, 3 do
			local x = k * 19
			local c = Vector3.new(x, -1.25, 0)
			g:barra("Nervura", p + c, q + c, 0.8, 1.2, A.BRANCO)
		end
		if a[1] >= 19 then
			for k = -3, 2 do
				local c = Vector3.new(k * 19 + 9.5, -0.8, 0)
				Pecas.viga(
					g.pai,
					"FitaDeLuz",
					g.cf * (p + c),
					g.cf * (q + c),
					0.7,
					0.14,
					World.betula,
					Mat.light,
					false
				)
			end
		end
	end
	local a, b = ONDA[1], ONDA[#ONDA]
	g:enfeite("Testeira", -X - 4.3, X + 4.3, a[2] + 0.2, a[2] + 1.5, a[1] - 0.6, a[1] + 0.1, A.METAL)
	g:enfeite("Testeira", -X - 4.3, X + 4.3, b[2] + 0.2, b[2] + 1.5, b[1] - 0.1, b[1] + 0.6, A.METAL)
	-- pilares inclinados da marquise
	for _, x in { -57, -38, -19, 19, 38, 57 } do
		g:coluna("Sapata", x, 11, 0, 0.6, 2.4, PEDRA)
		for _, s in { -1, 1 } do
			g:barra(
				"Pilar",
				Vector3.new(x, 0.4, 11),
				Vector3.new(x + s * 6, alturaDaOnda(11.4) - 0.4, 11.4),
				0.7,
				0.7,
				A.BRANCO
			)
		end
	end
	-- pilares do saguão, com quatro galhos
	for _, x in { -47, -19, 19, 47 } do
		g:coluna("Pilar", x, ZM, F, 15, 1.3, A.BRANCO)
		for _, q in { { -6, -8 }, { 6, -8 }, { -6, 8 }, { 6, 8 } } do
			local z = ZM + q[2]
			g:barra("Galho", Vector3.new(x, 14.6, ZM), Vector3.new(x + q[1], alturaDaOnda(z), z), 0.6, 0.6, A.BRANCO)
		end
	end
end

local ENTRADAS: { Kit.Vao } = { { -14, -7, F, F + 9 }, { -3.5, 3.5, F, F + 9 }, { 7, 14, F, F + 9 } }
local LADO = 12.6 -- até onde vai o vidro dos lados

local function casca(o: Kit.Obra)
	local g = o:grupo("Predio")
	g:caixa("Base", -X - 0.5, X + 0.5, -3, F - 0.06, ZF - 0.5, ZT + 1.6, PEDRA, Mat.sidewalk)
	P.piso(g, -X, X, ZF, ZT + 0.5, F - 0.06, A.BRANCO, Enum.Material.Marble)
	-- frisos do piso: levam da porta até o check-in
	for _, x in { -57, -38, -19, 0, 19, 38, 57 } do
		g:enfeite("Friso", x - 0.15, x + 0.15, F, F + 0.03, ZF + 0.6, ZT - 0.6, A.METAL)
	end
	g:enfeite("Friso", -X + 1, X - 1, F, F + 0.03, 30, 30.3, A.METAL)
	-- fachada da rua
	local topo = alturaDaOnda(ZF) - 1
	M.vidraca(g, "x", ZF, { -X + 0.5, X - 0.5, F, topo }, 5.4, ENTRADAS)
	for _, v in ENTRADAS do
		M.portaDeVidro(g, "x", ZF, v)
	end
	for _, y in { F + 9.6, F + 18 } do
		g:enfeite("Travessa", -X, X, y, y + 0.5, ZF - 0.45, ZF + 0.45, A.BRANCO)
	end
	-- marquise baixa de vidro em cima das portas
	g:caixa("Marquise", -17, 17, F + 9.7, F + 10.1, ZF - 6, ZF - 0.4, A.METAL)
	g:enfeite("Testeira", -17.2, 17.2, F + 9.4, F + 10.5, ZF - 6.4, ZF - 6, A.AZUL)
	-- vidro da pista, com os dois portões
	local vaos: { Kit.Vao } = {}
	for _, p in S.PORTOES do
		table.insert(vaos, { p.ponte - 2.6, p.ponte + 2.6, F, F + 8.4 })
	end
	local fim = alturaDaOnda(ZT) - 0.8
	M.vidraca(g, "x", ZT, { -35.5, X - 0.5, F, fim }, 6, vaos)
	-- o lado das malas é de parede, com a porta de quem chega
	local chegada: Kit.Vao = { -60, -54, F, F + 8.4 }
	g:parede("x", ZT, -X, -35.5, F, fim, 1, A.BRANCO, { chegada, { -50, -40, 7, 12 } }, A.METAL)
	M.vidraca(g, "x", ZT, { -50, -40, 7, 12 }, 5)
	M.portaDeVidro(g, "x", ZT, chegada, true)
	-- lados: vidro embaixo e parede branca até a onda
	for _, s in { -1, 1 } do
		local x = s * (X - 0.4)
		local cheio = s < 0 -- o lado das malas não tem vidro nos fundos
		M.vidraca(g, "z", x, { ZF + 0.4, ZM, F, LADO }, 5)
		if cheio then
			g:parede("z", x, ZM, ZT, F, LADO, 0.8, A.BRANCO)
		else
			M.vidraca(g, "z", x, { ZM, ZT, F, LADO }, 5)
		end
		g:enfeite("Travessa", x - 0.5, x + 0.5, LADO, LADO + 0.6, ZF - 0.4, ZT + 0.5, A.METAL)
		for i = 2, #ONDA do
			local a, b = ONDA[i - 1], ONDA[i]
			local z0, z1 = math.max(a[1], ZF - 0.3), math.min(b[1], ZT + 0.4)
			if z1 > z0 then
				A.chapa(g, "Parede", {
					Vector3.new(x, LADO + 0.3, z0),
					Vector3.new(x, LADO + 0.3, z1),
					Vector3.new(x, alturaDaOnda(z1) + 0.6, z1),
					Vector3.new(x, alturaDaOnda(z0) + 0.6, z0),
				}, 0.7, A.BRANCO)
			end
		end
	end
	-- o nome, em letras grandes por cima da marquise
	g:letreiroGrande("AEROPORTO", 0, 19.2, ZF - 0.7, 46, 6, A.AZUL, World.branco)
	M.clarear(g, 0.66)
end

---------------------------------------------------------------------------------------------
-- Saguão

-- Fila com postes e fitas, pelos pontos { x, z }.
local function fila(o: Kit.Obra, pontos: { { number } })
	for i, p in pontos do
		o:coluna("Pe", p[1], p[2], F, F + 0.2, 1.1, A.ESCURO, false)
		o:coluna("Poste", p[1], p[2], F + 0.2, F + 3.2, 0.3, A.METAL)
		local q = pontos[i + 1]
		if q then
			o:barra("Fita", Vector3.new(p[1], F + 2.9, p[2]), Vector3.new(q[1], F + 2.9, q[2]), 0.08, 0.3, A.AZUL)
		end
	end
end

local function painel(o: Kit.Obra, texto: string, x: number, y: number, z: number, largura: number)
	for _, d in { -largura / 2 + 0.6, largura / 2 - 0.6 } do
		o:enfeite("Haste", x + d - 0.08, x + d + 0.08, y + 0.9, alturaDaOnda(z) - 0.6, z - 0.3, z - 0.14, A.METAL)
	end
	o:letreiro(texto, x, y, z, largura, 1.9, World.amarelo, World.preto)
	em(o, x, y, z - 0.4, 180):letreiro(texto, 0, 0, 0.02, largura, 1.9, World.amarelo, World.preto)
end

local function checkin(o: Kit.Obra)
	local g = o:grupo("CheckIn")
	-- parede do meio, de ripas de madeira, com as passagens
	local vaos: { Kit.Vao } =
		{ { -61, -51, F, F + 9 }, { 34, 40, F, F + 9 }, { 50, 56, F, F + 9 }, { -31, -28, 1.2, 4.6 } }
	g:parede("x", ZM, -X + 0.8, X - 0.8, F, 14, 0.8, MADEIRA, vaos, A.BRANCO)
	for i = 0, 58 do
		local x = -30 + i
		for _, r in Kit.recortar(x - 0.14, x + 0.14, F, 14, vaos) do
			g:enfeite("Ripa", r[1], r[2], r[3], r[4], ZM - 0.75, ZM - 0.4, MADEIRA:Lerp(World.marrom, 0.35))
		end
	end
	g:caixa("Capa", -X + 0.8, X - 0.8, 14, 14.5, ZM - 0.9, ZM + 0.7, A.BRANCO)
	for i = 0, 5 do
		local x = -25 + i * 9.4
		local b = em(g, x, F, 37)
		H.balcao(b, 5, 1, A.AZUL)
		Moveis.cadeira(em(b, 0, 0, 3, 180), ESTOFADO)
		b:ponto("check_in", 0, 3, -3.4, 180):SetAttribute("numero", 6 - i)
		-- balança e a esteirinha que leva a mala para trás
		if i < 5 then
			b:caixa("Balanca", 3, 6.4, 0, 0.7, -1.6, 4.4, A.METAL)
			b:enfeite("Esteira", 3.3, 6.1, 0.7, 0.8, -1.4, 4.4, World.preto)
			if i % 2 == 0 then
				A.mala(em(b, 4.7, 0.8, 0.4, 20), i + 1, true)
			end
		end
		g:letreiro(tostring(6 - i), x, 11.4, 38, 2.4, 1.8, World.amarelo, World.preto)
	end
	g:enfeite("Viga", -29, 26, 12.3, 12.8, 37.6, 38.1, A.METAL)
	for _, x in { -28, -1, 25 } do
		g:enfeite("Haste", x - 0.12, x + 0.12, 12.8, alturaDaOnda(38) - 0.6, 37.75, 37.95, A.METAL)
	end
	-- a esteira de trás, que entra na parede
	g:caixa("Esteira", -31, 26, F, F + 1.5, 41.4, 44, A.METAL)
	g:enfeite("Esteira", -30.8, 25.8, F + 1.5, F + 1.6, 41.6, 43.8, World.preto)
	g:caixa("Esteira", -31, -28, F, F + 1.5, 44, ZM + 1, A.METAL)
	g:enfeite("Esteira", -30.8, -28.2, F + 1.5, F + 1.6, 43.8, ZM + 0.9, World.preto)
	for i = 0, 7 do
		A.mala(em(g, -24 + i * 6.4, F + 1.6, 42.7, i * 25), i, true)
	end
	-- painel de partidas, no meio, em cima dos balcões
	local q = g:enfeite("Painel", -14.4, 10.4, 15.2, 22.4, 44, 44.6, World.preto)
	g:enfeite("Moldura", -14.9, 10.9, 14.8, 22.8, 44.3, 44.9, A.METAL)
	Pecas.escrever(
		q,
		"PARTIDAS\nVL 108   ILHA NORTE   1\nVL 214   PORTO AZUL   2\nVL 330   SERRA ALTA   1",
		World.amarelo,
		{ Enum.NormalId.Front }
	)
	-- filas em frente aos balcões
	fila(g, { { -27, 32.4 }, { -27, 26.4 }, { -8, 26.4 }, { -8, 32.4 } })
	fila(g, { { 6, 32.4 }, { 6, 26.4 }, { 24, 26.4 }, { 24, 32.4 } })
end

-- Pórtico de metal e a esteira de raio-x ao lado; quem passa anda para +Z.
local function raioX(o: Kit.Obra, n: number)
	local g = o:grupo("RaioX")
	g:caixa("Portico", -2.1, -1.4, 0, 8, -0.8, 0.8, A.METAL)
	g:caixa("Portico", 1.4, 2.1, 0, 8, -0.8, 0.8, A.METAL)
	g:caixa("Portico", -2.1, 2.1, 8, 9, -0.8, 0.8, A.AZUL)
	g:enfeite("Luz", -1.2, 1.2, 8.3, 8.6, -0.88, -0.8, A.LUZ.verde, Mat.light)
	local e = em(g, -5.2, 0, 0)
	e:caixa("Esteira", -1.5, 1.5, 0, 2.6, -6.6, 6.2, A.METAL)
	e:enfeite("Esteira", -1.3, 1.3, 2.6, 2.7, -6.5, 6.1, World.preto)
	e:caixa("Maquina", -1.9, 1.9, 2.6, 6.4, -2.4, 2.4, World.branco)
	e:enfeite("Maquina", -2, 2, 5.2, 5.8, -2.5, 2.5, A.AZUL)
	for _, z in { -2.46, 2.36 } do
		e:enfeite("Cortina", -1.2, 1.2, 2.8, 4.8, z, z + 0.1, World.preto)
	end
	for _, z in { -5, 4.4 } do
		e:enfeite("Bandeja", -1, 1, 2.7, 3.1, z - 0.8, z + 0.8, World.cinza)
	end
	A.mala(em(e, 0, 3, -5, 90), n, true)
	-- mesa de quem olha as telas
	local m = em(e, -3.4, 0, 1, 90)
	m:caixa("Mesa", -1.8, 1.8, 2.7, 3, -0.9, 0.9, World.branco)
	m:enfeite("Tela", -1.3, 1.3, 3.3, 5, -0.1, 0.1, World.preto)
	m:enfeite("Tela", -1.1, 1.1, 3.5, 4.8, -0.16, -0.1, World.ciano, Mat.light)
	g:ponto("raio_x", 0, 3, -3.6, 180):SetAttribute("numero", n)
end

local function saguao(o: Kit.Obra)
	local g = o:grupo("Saguao")
	-- raio-x, à direita
	for i, x in { 37, 53 } do
		raioX(em(g, x, F, 40.6), i)
	end
	g:guarda("x", 34, 30, 34.6, F, A.METAL)
	g:guarda("x", 34, 39.6, 50.4, F, A.METAL)
	g:guarda("x", 34, 55.6, X - 1, F, A.METAL)
	g:guarda("z", 30, 34, ZM - 0.6, F, A.METAL)
	painel(g, "EMBARQUE", 45, 12.4, 33, 12)
	painel(g, "DESEMBARQUE", -56, 12.4, 43.6, 14)
	-- informações, perto da porta
	local b = em(g, 27, F, 24, -30)
	H.balcao(b, 7, 1, World.amarelo)
	Moveis.cadeira(em(b, 0, 0, 3, 180), ESTOFADO)
	b:ponto("informacoes_do_aeroporto", 0, 3, -3.4, 180)
	b:letreiro("i", 0, 7.4, 0.2, 2.2, 2.2, World.amarelo, World.preto)
	b:enfeite("Haste", -0.1, 0.1, 3.5, 6.4, -0.1, 0.1, A.METAL)
	-- café, à esquerda
	local c = em(g, -X + 6.6, F, 29, -90):grupo("Cafe")
	M.balcaoDeBar(c, 13, 5, A.AZUL, World.quartzo)
	c:caixa("Vitrine", -5.4, 0, 3.95, 5.6, -0.6, 0.5, World.vidro, Mat.glass).Transparency = 0.6
	for i = 0, 4 do
		c:enfeite("Doce", -5 + i, -4.4 + i, 4, 4.5, -0.3, 0.2, ({ World.marrom, World.rosa, World.arenito })[i % 3 + 1])
	end
	c:caixa("Maquina", 2.4, 5, 3.95, 6.2, -0.4, 0.6, A.METAL)
	H.armario(em(c, 0, 0, 4.4), 12, 7)
	c:ponto("cafe_do_aeroporto", 0, 3, -4.6, 180)
	for i, q in { { -48, 24 }, { -40, 28 }, { -47.6, 34 } } do
		H.mesaRedonda(em(g, q[1], F, q[2], i * 35), ESTOFADO)
	end
	-- espera, à direita da porta
	for _, q in { { 44, 23, 180 }, { 44, 26, 0 }, { 58, 23, 180 }, { 58, 26, 0 } } do
		H.longarina(em(g, q[1], F, q[2], q[3]), 4, ESTOFADO)
	end
	Moveis.caixaEletronico(em(g, -22, F, ZF + 2, 180))
	H.maquina(em(g, X - 2.6, F, 29.6, 90), World.azul)
	for i, q in { { -34, 23 }, { -19, 22 }, { 19, 22 }, { 34, 29 } } do
		M.jardineira(em(g, q[1], F, q[2], i * 40), 5, 13, 7)
	end
	M.carrinhoDeMalas(em(g, -3, F, 24, 30))
	for i, q in { { -11, 23.6 }, { 12, 24 }, { 40.6, 26.6 }, { -43, 22 } } do
		A.mala(em(g, q[1], F, q[2], i * 50), i)
	end
	U.lixeiras(em(g, -27, F, 20.6))
end

---------------------------------------------------------------------------------------------
-- Sala de embarque e desembarque

local function embarque(o: Kit.Obra)
	local g = o:grupo("SalaDeEmbarque")
	g:enfeite("Carpete", -33, X - 1, F, F + 0.05, 52, 69.4, World.azul:Lerp(World.cinza, 0.6), Enum.Material.Fabric)
	for _, x in { -26, 6, 20, 34, 59 } do
		for _, z in { 56, 63.4 } do
			H.longarina(em(g, x, F, z, 180), 4, ESTOFADO)
		end
	end
	-- lanchonete, de costas para a parede do meio
	local c = em(g, 12, F, 50.6, 180):grupo("Lanchonete")
	M.balcaoDeBar(c, 12, 5, A.AZUL, World.quartzo)
	H.armario(em(c, 0, 0, 3.4), 11, 7)
	c:ponto("lanchonete_do_aeroporto", 0, 3, -4.6, 180)
	H.maquina(em(g, -16, F, 48, 180), World.vermelho)
	H.maquina(em(g, -20.4, F, 48, 180), World.azul)
	for i, p in S.PORTOES do
		local b = em(g, p.ponte - 5.6, F, 68.6)
		H.balcao(b, 4, 1, A.AZUL)
		g:letreiro(tostring(i), p.ponte, 11, ZT - 0.5, 3, 3, World.amarelo, World.preto)
		g:enfeite("Luz", p.ponte - 2.6, p.ponte + 2.6, 9.2, 9.35, ZT - 0.7, ZT - 0.5, A.LUZ.verde, Mat.light)
		b:ponto("portao_de_embarque", 5.6, 3, -1.4, 180):SetAttribute("numero", i)
	end
	for i, q in { { -33, 70 }, { 14, 70 }, { 34, 70.6 }, { 63, 49.6 }, { 28, 49.4 } } do
		M.jardineira(em(g, q[1], F, q[2], i * 33), 3.8, 9.4, 5)
	end
	for i, q in { { -22, 58.6 }, { 9, 66 }, { 31, 58.4 } } do
		A.mala(em(g, q[1], F, q[2], i * 40), i + 2)
	end
end

local function desembarque(o: Kit.Obra)
	local g = o:grupo("Desembarque")
	g:parede("z", -35.5, ZM + 0.4, ZT - 0.5, F, 14, 0.8, A.BRANCO, { { 62, 69, F, F + 9 } }, MADEIRA)
	-- esteira de malas em volta da ilha
	local x, z0, z1 = -51, 54, 64
	local function volta(r: number, y0: number, y1: number, cor: Color3)
		g:caixa("Esteira", x - r, x + r, y0, y1, z0, z1, cor)
		g:coluna("Esteira", x, z0, y0, y1 - 0.01, r * 2, cor)
		g:coluna("Esteira", x, z1, y0, y1 - 0.01, r * 2, cor)
	end
	volta(4.6, F, F + 1.3, A.METAL)
	volta(4.4, F + 1.3, F + 1.42, World.preto)
	volta(1.9, F + 1.42, F + 3, A.BRANCO)
	for i = 0, 9 do
		local s = if i % 2 == 0 then 1 else -1
		A.mala(em(g, x + s * 3.2, F + 1.44, 53 + i * 1.25, 80 + i * 17), i, true)
	end
	g:letreiro("BAGAGENS", x, F + 6, 59, 7, 1.9, World.amarelo, World.preto)
	em(g, x, F + 6, 59, 180):letreiro("BAGAGENS", 0, 0, 0, 7, 1.9, World.amarelo, World.preto)
	g:coluna("Haste", x, 59, F + 3, F + 5.1, 0.4, A.METAL)
	g:ponto("esteira_de_malas", x + 7, 3.5, 59, 90)
	for i = 0, 3 do
		M.carrinhoDeMalas(em(g, -62, F, 50.6 + i * 3, 90))
	end
	H.longarina(em(g, -41, F, 49, 180), 3, ESTOFADO)
	Moveis.planta(em(g, -38, F, 58), 6)
end

---------------------------------------------------------------------------------------------
-- Lado de fora

-- Ponte de embarque: sobe do portão até a porta do avião, que fica em +x.
local function ponte(o: Kit.Obra, x: number)
	local g = o:grupo("PonteDeEmbarque")
	local L = 2.6
	local z0, z1, zf = ZT + 0.3, S.CABINE[1], S.CABINE[2]
	local alto = S.ALTO_DA_PONTE
	local a, b = Vector3.new(x, F - 0.25, z0), Vector3.new(x, alto - 0.25, z1)
	I.viga(g, "Piso", a, b, L * 2, 0.5, World.cinza)
	for _, s in { -1, 1 } do
		local d = Vector3.new(s * (L + 0.15), 0, 0)
		local function banda(y: number, h: number, cor: Color3): BasePart?
			local v = Vector3.yAxis * y
			return Pecas.viga(g.pai, "Lado", g.cf * (a + d + v), g.cf * (b + d + v), 0.3, h, cor, Mat.built, true)
		end
		banda(1.2, 3.4, A.BRANCO)
		local vidro = banda(4.7, 3.6, World.azulClaro)
		if vidro then
			vidro.Material = Mat.glass
			vidro.Transparency = 0.6
			vidro.Name = "Vidro"
		end
		banda(7.7, 2.4, A.BRANCO)
		for i = 0, 4 do
			local p = a:Lerp(b, i / 4) + d
			g:enfeite("Montante", p.X - 0.25, p.X + 0.25, p.Y - 0.5, p.Y + 8.9, p.Z - 0.2, p.Z + 0.2, A.METAL)
		end
	end
	local c = Vector3.yAxis * 9
	I.viga(g, "Teto", a + c, b + c, L * 2 + 0.9, 0.5, A.METAL)
	local m = a:Lerp(b, 0.5)
	g:luminaria(m.X, m.Y + 8.6, m.Z, 1.4, 1.4, 16, 0.3)
	-- cabine da ponta, aberta para o avião
	local k = g:grupo("Cabine")
	local dir: Kit.Vao = { 95.4, 98.6, alto, alto + 7.4 }
	k:caixa("Piso", x - L - 0.3, x + L + 0.3, alto - 0.5, alto, z1 - 0.1, zf, World.cinza)
	k:parede("z", x - L - 0.15, z1, zf, alto, alto + 8.5, 0.3, A.BRANCO, { { z1 + 1, zf - 1, alto + 3, alto + 6.6 } })
	k:vidro(x - L - 0.2, x - L - 0.1, alto + 3, alto + 6.6, z1 + 1, zf - 1)
	k:parede("z", x + L + 0.15, z1, zf, alto, alto + 8.5, 0.3, A.BRANCO, { dir })
	k:parede(
		"x",
		zf + 0.15,
		x - L - 0.3,
		x + L + 0.3,
		alto - 0.5,
		alto + 9,
		0.3,
		A.AZUL,
		{ { x - 1.8, x + 1.8, alto + 3, alto + 6.6 } }
	)
	k:vidro(x - 1.8, x + 1.8, alto + 3, alto + 6.6, zf + 0.1, zf + 0.2)
	k:caixa("Teto", x - L - 0.5, x + L + 0.5, alto + 8.5, alto + 9, z1 - 0.2, zf + 0.4, A.METAL)
	-- sanfona até a porta do avião
	local fora = x + 9 - 3.25
	k:caixa("Piso", x + L + 0.3, fora, alto - 0.5, alto, 95.2, 98.8, World.cinza)
	k:caixa("Sanfona", x + L + 0.3, fora, alto + 7.4, alto + 7.9, 95, 99, A.ESCURO)
	for _, z in { 95, 98.7 } do
		k:caixa("Sanfona", x + L + 0.3, fora, alto - 0.3, alto + 7.4, z, z + 0.3, A.ESCURO)
	end
	-- a perna com rodas
	k:caixa("Perna", x - 0.7, x + 0.7, PATIO + 1.4, alto - 0.5, 91.4, 92.8, A.METAL)
	k:caixa("Perna", x - 2.4, x + 2.4, PATIO + 0.9, PATIO + 1.6, 91.2, 93, World.amarelo)
	for _, s in { -1.9, 1.9 } do
		em(k, x + s, PATIO + 0.9, 92.1, 90):disco("Roda", 0, 0, 0, 1.8, 0.8, World.preto)
	end
end

local function fora(o: Kit.Obra)
	local g = o:grupo("Frente")
	-- baia de embarque e desembarque de passageiros
	PatioPecas.asfalto(g, -30, 30, 0, 8)
	PatioPecas.entrada(g, 30, 12.5)
	g:caixa("Calcada", -X - 4, X + 4, -1, 0.3, 8.6, ZF, PEDRA, Mat.sidewalk)
	g:enfeite("Guia", -30.4, 30.4, -0.4, 0.32, 8, 8.6, World.amarelo)
	for x = -24, 24, 6 do
		g:coluna("Balizador", x, 9.6, 0.3, 3, 0.7, A.METAL)
	end
	for i, x in { -20, 0, 20 } do
		PatioPecas.linha(g, x + 9.8, x + 10.2, 0.6, 7.6)
		if i ~= 2 then
			g:ponto("ponto_de_taxi", x, 3, 4, 90):SetAttribute("numero", if i == 1 then 1 else 2)
		end
	end
	-- jardins com coqueiros dos dois lados
	local s = Random.new(16)
	for _, l in { -1, 1 } do
		local x0, x1 = P.lados(l, 31, X + 4)
		PatioPecas.gramado(g, x0, x1, 0.2, 8.4)
		for i = 0, 2 do
			B.coqueiro(em(g, l * (37 + i * 13), 0.4, 4.4, i * 100 + l * 40), 15 + i % 2 * 3, 1.8 + i * 0.6)
		end
		for i = 0, 7 do
			local x = l * (33.4 + i * 4.6)
			local r = s:NextNumber(0.8, 1.4)
			g:enfeite(
				"Moita",
				x - r,
				x + r,
				0.3,
				0.6 + r,
				6.4 - r * 0.6,
				6.4 + r * 0.6,
				World.folha:Lerp(World.verde, i % 3 * 0.25),
				Enum.Material.Grass
			)
		end
		for _, x in { 26, 48 } do
			Moveis.bancoDePraca(em(g, l * x, 0.3, 15.4))
		end
		-- fecha a passagem para o pátio dos aviões
		I.alambrado(g, Vector3.new(l * (X + 4), 0.2, 5), Vector3.new(l * (X + 4), 0.2, ZF + 1), 9)
		I.alambrado(g, Vector3.new(l * X, 0.2, ZF + 1), Vector3.new(l * (X + 4), 0.2, ZF + 1), 9)
		for _, x in { 16, 44 } do
			local p = g:enfeite("Lampada", l * x - 1.2, l * x + 1.2, 22.6, 22.9, 9.4, 10.6, World.quartzo)
			PatioPecas.luz(p, 34, 0.45)
		end
	end
	M.carrinhoDeMalas(em(g, 17.6, 0.3, 15.4, 90))
	PatioPecas.noite(g)
end

local function luzes(o: Kit.Obra)
	local g = o:grupo("Luzes")
	for _, x in { -52, -28, 0, 28, 52 } do
		for _, z in { 29, 60 } do
			if z == 29 and x == 0 then
				continue -- o painel de partidas fica livre
			end
			local y = if z == 29 then 21 else 14.6
			g:luminaria(x, y, z, 3, 3, if z == 29 then 32 else 26, if z == 29 then 0.17 else 0.14)
			g:enfeite("Cabo", x - 0.05, x + 0.05, y, alturaDaOnda(z), z - 0.05, z + 0.05, A.METAL)
			g:enfeite("Aro", x - 1.8, x + 1.8, y - 0.1, y + 0.5, z - 1.8, z + 1.8, A.BRANCO)
		end
	end
end

function S.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -S.FUNDO / 2))
	casca(o)
	telhado(o)
	checkin(o)
	saguao(o)
	embarque(o)
	desembarque(o)
	luzes(o)
	fora(o)
	for _, p in S.PORTOES do
		ponte(o, p.ponte)
	end
	-- o primeiro portão tem um avião; o segundo fica livre para os dos jogadores
	local z = 97 - A.JATO.porta
	A.jato(em(o, S.PORTOES[1].aviao, PATIO, z), A.AZUL, World.amarelo)
	for i, p in S.PORTOES do
		o:ponto("embarque_de_passageiros", p.ponte, S.ALTO_DA_PONTE + 3, 97, -90):SetAttribute("numero", i)
	end
end

S.INICIO = Vector3.new(0, 0.3, 14)
S.LIMITES = { -69, 69, 0, 102 }
function S.alvos(): { [string]: Vector3 }
	return {
		saguao = Vector3.new(0, F, 28),
		check_in = Vector3.new(-1, F, 34),
		atras_do_balcao = Vector3.new(24, F, 40),
		informacoes = Vector3.new(28, F, 20),
		cafe = Vector3.new(-52, F, 29),
		raio_x = Vector3.new(37, F, 38),
		raio_x_2 = Vector3.new(53, F, 38),
		sala_de_embarque = Vector3.new(-1, F, 60),
		portao_1 = Vector3.new(-11, F, 71),
		portao_2 = Vector3.new(47, F, 71),
		aviao = Vector3.new(-11, S.ALTO_DA_PONTE, 97),
		ponte_2 = Vector3.new(47, S.ALTO_DA_PONTE, 97),
		malas = Vector3.new(-44, F, 59),
		desembarque = Vector3.new(-56, F, 44),
	}
end

function S.planta(): any
	return { construir = S.construir, altura = S.CENTRO.Y }
end

return S
