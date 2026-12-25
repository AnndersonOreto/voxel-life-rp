--!strict
-- Estação Oeste (VOX-33): simples e aberta para o mar. A plataforma é coberta por um telhado
-- leve de madeira, sem paredes, e continua num deque de tábuas com vista para o pôr do sol, de
-- onde uma escada desce até a praia de pedras.
--
-- Coordenadas: x ao longo do trilho (nordeste +), z = 0 no eixo dele, o mar em -Z e a terra em
-- +Z; y = 0 na altura S.CENTRO.Y, 1,2 acima do perfil do trilho.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local B = require(script.Parent.PraiaPecas)
local E = require(script.Parent.EstacaoPecas)
local HospitalMoveis = require(script.Parent.HospitalMoveis)
local I = require(script.Parent.IndustriaPecas)
local Kit = require(script.Parent.Kit)
local MataPecas = require(script.Parent.MataPecas)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local TrilhaOeste = require(script.Parent.TrilhaOeste)

local World = Style.World
local Mat = Style.Material
local em = P.em
local LENHO = Enum.Material.Wood
local TABUA = Mat.boardwalk

local S = {}

S.CENTRO = Vector3.new(-1219.75, 13.2, -647.75)
S.LARGURA = 112
S.FUNDO = 76
S.PLATAFORMA = { -54, 54, -18, -5.5 } -- x0, x1, z0, z1
S.DEQUE = { -26, 26, -32, -18 }
S.DESCE = { -7, 7 } -- x da escada da praia
S.CHAO = -1.4

local F = E.PLATAFORMA
local BRANCO = World.branco:Lerp(World.quartzo, 0.55)
local MADEIRA = World.betula:Lerp(World.carvalho, 0.45)
local AZUL = World.azulClaro:Lerp(World.azul, 0.35)
local CONCRETO = World.cinzaClaro:Lerp(World.quartzo, 0.4)

-- Telhado de uma água só, mais alto do lado do mar, em cima de pórticos de madeira.
local function telhado(o: Kit.Obra)
	local g = o:grupo("Telhado")
	local x0, x1 = -36, 36
	local z0, z1, y0, y1 = -21.4, -5.9, 17.4, 12.8 -- a beira não entra no gabarito do trem
	I.viga(g, "Telhado", Vector3.new(0, y0 + 0.5, z0), Vector3.new(0, y1 + 0.5, z1), x1 - x0, 0.6, BRANCO)
	g:barra(
		"Forro",
		Vector3.new(0, y0 + 0.1, z0 + 0.3),
		Vector3.new(0, y1 + 0.1, z1 - 0.3),
		x1 - x0 - 0.8,
		0.3,
		MADEIRA
	)
	g:enfeite("Testeira", x0 - 0.2, x1 + 0.2, y0 - 0.2, y0 + 1.1, z0 - 0.4, z0 + 0.1, AZUL)
	g:enfeite("Testeira", x0 - 0.2, x1 + 0.2, y1 - 0.2, y1 + 1.1, z1 - 0.1, z1 + 0.4, AZUL)
	for i = 0, 6 do
		local x = x0 + 3 + i * (x1 - x0 - 6) / 6
		g:barra("Pernada", Vector3.new(x, y0 - 0.5, z0 + 0.2), Vector3.new(x, y1 - 0.5, z1 - 0.2), 0.7, 1, MADEIRA)
		g:caixa("Esteio", x - 0.5, x + 0.5, F, 15.6, -17.2, -16.2, MADEIRA, LENHO)
		g:enfeite("Sapata", x - 0.8, x + 0.8, F, F + 1, -17.5, -15.9, World.cinza)
		g:barra("MaoFrancesa", Vector3.new(x, 10.6, -16.6), Vector3.new(x, 13.2, -9.4), 0.5, 0.6, MADEIRA)
		if i % 2 == 1 then
			local l = g:enfeite("Lampada", x - 0.8, x + 0.8, 12.4, 12.8, -12.6, -11, World.quartzo)
			PatioPecas.luz(l, 24, 0.5)
		end
	end
	em(g, 0, 0, z1 + 0.5, 180):letreiroGrande("OESTE", 0, y1 + 2.4, 0, 14, 2.8, AZUL, World.branco)
	em(g, 0, 0, z1 - 0.2):letreiroGrande("OESTE", 0, y1 + 2.4, 0, 14, 2.8, AZUL, World.branco)
	PatioPecas.noite(g)
end

local function plataforma(o: Kit.Obra)
	local g = o:grupo("Plataforma")
	local p, d = S.PLATAFORMA, S.DEQUE
	local a, b, z0, z1 = p[1], p[2], p[3], p[4]
	g:caixa("Plataforma", a, b, -4, F, z0, z1, CONCRETO, Mat.sidewalk)
	g:caixa("Beira", a, b, F - 0.6, F + 0.04, z1 - 1.3, z1 + 0.25, World.cinzaClaro:Lerp(World.branco, 0.35))
	g:enfeite("PisoTatil", a, b, F, F + 0.07, z1 - 2.9, z1 - 1.7, World.amarelo)
	for x = a + 13.5, b - 1, 13.5 do
		g:enfeite("Junta", x - 0.1, x + 0.1, F, F + 0.03, z0, z1 - 2.9, World.cinza)
	end
	-- guarda-corpo branco nas pontas
	for _, q in { { a + 0.3, d[1] }, { d[2], b - 0.3 } } do
		g:guarda("x", z0 + 0.4, q[1], q[2], F, BRANCO)
	end
	-- na ponta norte, a guarda abre para a passarela da TrilhaOeste
	g:guarda("z", a + 0.3, z0 + 0.4, z1 - 1.4, F, BRANCO)
	g:guarda("z", b - 0.3, -10.8, z1 - 1.4, F, BRANCO)
	for _, x in { -44, -26, 20, 44 } do
		E.bancoDuplo(em(g, x, F, -12.4), 8)
	end
	for _, x in { -48, 48 } do
		B.lampiao(em(g, x, F, z0 + 1.4, 180), 10)
	end
	for _, x in { -36, 34 } do
		E.placa(em(g, x, F, -11, 0), "OESTE")
	end
	E.lixeira(em(g, 13, F, -16))
	for i, x in { -46, -24, 0, 24, 46 } do
		local q = g:ponto("embarque", x, F + 3, -9.4, 180)
		q:SetAttribute("plataforma", 1)
		q:SetAttribute("lugar", i)
	end
	-- bilheteria: um quiosque de madeira no meio, virado para o trem
	local k = em(g, 0, F, -15, 180):grupo("Bilheteria")
	k:caixa("Quiosque", -5, 5, 0, 3.4, -1.4, 1.2, AZUL)
	k:caixa("Tampo", -5.4, 5.4, 3.4, 3.8, -2, 1.2, MADEIRA, LENHO)
	k:caixa("Fundo", -5, 5, 3.8, 10.2, 0.9, 1.2, MADEIRA, TABUA)
	for _, x in { -4.8, 4.8 } do
		k:caixa("Lado", x - 0.2, x + 0.2, 3.8, 10.2, -1.2, 0.9, MADEIRA, TABUA)
	end
	k:caixa("Teto", -5.4, 5.4, 10.2, 10.7, -2.2, 1.6, BRANCO)
	k:vidro(-4.6, 4.6, 4.8, 8.6, -1.2, -1.1)
	for i = 1, 2 do
		local x = -7.2 + i * 4.8
		k:enfeite("Tela", x - 0.9, x + 0.9, 4.2, 5.6, -0.3, -0.1, World.preto)
		k:ponto("bilheteria", x, 3, -4.4, 180):SetAttribute("lugar", i)
	end
	k:luminaria(0, 10.2, -0.3, 3, 0.8, 9, 0.3)
	PatioPecas.noite(g)
end

local function deque(o: Kit.Obra)
	local g = o:grupo("Deque")
	local d = S.DEQUE
	local x0, x1, z0, z1 = d[1], d[2], d[3], d[4]
	for i = 0, 3 do
		local a, b = z0 + (z1 - z0) * i / 4, z0 + (z1 - z0) * (i + 1) / 4
		g:caixa("Tabuas", x0, x1, F - 0.5, F, a, b, MADEIRA:Lerp(World.cinzaClaro, i % 2 * 0.12), TABUA)
	end
	for _, z in { z0 + 0.6, z0 + 7 } do
		g:enfeite("Vigota", x0, x1, F - 1.3, F - 0.5, z - 0.3, z + 0.3, MADEIRA:Lerp(World.marrom, 0.3), LENHO)
		for x = x0 + 1, x1, 10 do
			g:coluna("Estaca", x, z, -14, F - 0.5, 1.2, MADEIRA:Lerp(World.marrom, 0.35))
		end
	end
	local e = S.DESCE
	g:guarda("x", z0 + 0.3, x0, e[1], F, BRANCO)
	g:guarda("x", z0 + 0.3, e[2], x1, F, BRANCO)
	g:guarda("z", x0 + 0.3, z0 + 0.5, z1, F, BRANCO)
	g:guarda("z", x1 - 0.3, z0 + 0.5, z1, F, BRANCO)
	-- escada até o chão da costa
	g:lance(e[1], e[2], z0 - 6, z0, S.CHAO - 1.4, F, -9, CONCRETO)
	for _, x in { e[1] + 0.2, e[2] - 0.2 } do
		g:barra("Corrimao", Vector3.new(x, F + 3.4, z0), Vector3.new(x, 0.6, z0 - 6), 0.3, 0.3, BRANCO)
		g:enfeite("Corrimao", x - 0.15, x + 0.15, S.CHAO - 1.4, 0.6, z0 - 6.15, z0 - 5.85, BRANCO)
	end
	-- cadeiras viradas para o mar, luneta e vasos
	for i, x in { -21, -16.6, 13.4, 17.8 } do
		B.cadeira(em(g, x, F, -26.6, 0), if i % 2 == 0 then AZUL else World.amarelo)
	end
	B.guardaSol(em(g, -18.8, F, -25), AZUL, World.branco)
	B.guardaSol(em(g, 15.6, F, -25), World.amarelo, World.branco)
	local l = em(g, 23, F, -30)
	l:coluna("Pe", 0, 0, 0, 3.6, 0.5, World.cinza)
	l:barra("Luneta", Vector3.new(0, 3.9, 0.9), Vector3.new(0, 4.3, -1.3), 0.8, 0.8, AZUL)
	g:ponto("mirante", 0, F + 3, z0 + 4, 0)
	for i, x in { x0 + 2, x1 - 2 } do
		Moveis.planta(em(g, x, F, z1 - 1 - i), 5)
	end
	HospitalMoveis.maquina(em(g, -10, F, -20, 180), World.azul)
end

local function natureza(o: Kit.Obra)
	local g = o:grupo("Natureza")
	local s = Random.new(510)
	for i, q in
		{
			{ -44, 17 },
			{ -30, 22 },
			{ -8, 18 },
			{ 12, 23 },
			{ 30, 17 },
			{ 47, 22 },
			{ -38, -27 },
			{ 38, -26 },
			{ -48, -31 },
		}
	do
		B.coqueiro(em(g, q[1], S.CHAO, q[2], i * 77), 15 + i % 4 * 2, 1.6 + i % 3)
	end
	for i, q in { { -20, 26 }, { 40, 30 }, { -51, 27 }, { 33, -34 }, { -30, -36 } } do
		B.rochedo(em(g, q[1], S.CHAO - 0.6, q[2], i * 40), 2 + i % 2, s)
	end
	for i = 1, 60 do
		local x = s:NextNumber(-55, 55)
		local z = if i % 3 == 0 then s:NextNumber(-34, -20) else s:NextNumber(10, 34)
		if z < 0 and math.abs(x) < 28 then
			continue
		end
		local q = em(g, x, S.CHAO - 0.1, z, i * 53)
		if i % 6 == 0 then
			MataPecas.arbusto(q, s:NextNumber(1, 1.9), s)
		elseif i % 5 == 0 then
			MataPecas.flores(q, s)
		else
			MataPecas.capim(q, s:NextNumber(1, 2), s)
		end
	end
	-- mureta baixa de corda entre o gramado e a linha
	B.cerca(g, Vector3.new(-55, S.CHAO, 10), Vector3.new(55, S.CHAO, 10))
end

function S.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	telhado(o)
	plataforma(o)
	deque(o)
	natureza(o)
	TrilhaOeste.construir(o)
end

S.INICIO = Vector3.new(0, F, -10)
S.LIMITES = { -54, 99, -40, 112 }
function S.alvos(): { [string]: Vector3 }
	return {
		ponta_norte = Vector3.new(51, F, -9),
		ponta_sul = Vector3.new(-51, F, -9),
		deque = Vector3.new(2, F, -27),
		passarela = Vector3.new(95, TrilhaOeste.LIVRE - 1, 30),
		alto_da_encosta = Vector3.new(95, 34.8, 108),
		cadeiras = Vector3.new(-20, F, -23),
		praia = Vector3.new(0, S.CHAO - 1.4, -39),
	}
end

-- Chão: terra só embaixo do concreto; em volta, até a beira da costa, o gramado volta ao lugar.
function S.terreno(x: number, z: number): (number?, Enum.Material)
	local p = S.PLATAFORMA
	if z > p[3] - 1 and z < p[4] then
		if x > p[1] - 1 and x < p[2] + 1 then
			return -2, Enum.Material.Ground
		end
		return S.CHAO, Enum.Material.Grass
	elseif z <= p[3] - 1 and z > -36 then
		return S.CHAO, Enum.Material.Grass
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
		faixa = { -12, 16 },
		alem = { { -m - 16, m + 16, -f, f } },
		terreno = S.terreno,
		esculpir = function(_cf: CFrame, terrain: Terrain)
			TrilhaOeste.esculpir(terrain)
		end,
	}
end

return S
