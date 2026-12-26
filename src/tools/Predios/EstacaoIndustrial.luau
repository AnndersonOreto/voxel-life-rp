--!strict
-- Estação Industrial (VOX-32): plataforma comprida e descoberta, saguão de tijolo com telhado de
-- dente de serra, pátio de carga com portão para caminhões e, do outro lado da linha, dois
-- desvios com vagões parados, um pórtico rolante e contêineres. Uma passarela de metal cruza os
-- trilhos.
--
-- Coordenadas: x ao longo do trilho (leste +), z = 0 no eixo do trilho, a Avenida Industrial em
-- +z e o pátio de vagões em -z; y = 0 na altura da calçada.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.PracaPecas)
local E = require(script.Parent.EstacaoPecas)
local G = require(script.Parent.MontanhaPecas)
local Gare = require(script.Parent.EstacaoGare)
local HospitalMoveis = require(script.Parent.HospitalMoveis)
local I = require(script.Parent.IndustriaPecas)
local J = require(script.Parent.MansaoJardim)
local Kit = require(script.Parent.Kit)
local L = require(script.Parent.LixoPecas)
local MataPecas = require(script.Parent.MataPecas)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Q = require(script.Parent.EmpresaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local T = require(script.Parent.CaminhoesPecas)
local U = require(script.Parent.UrbanoPecas)
local V = require(script.Parent.VagoesPecas)

local World = Style.World
local Mat = Style.Material
local em = P.em

local S = {}

S.CENTRO = Vector3.new(-1042.5, 13.2, 0) -- meio da reta, na altura da calçada da avenida
S.LARGURA = 236
S.FUNDO = 124
S.PLATAFORMA = { -116, 116, 5.5, 19.6 } -- x0, x1, z0, z1
S.PREDIO = { -32, 32, 20, 42 }
S.DESVIOS = { -17, -31 } -- z de cada linha do pátio
S.PORTAO = -54 -- x do portão dos caminhões
S.TRILHO = -0.15 -- topo do trilho da linha
S.PASSARELA = { x = -100, sobe = -76, z = 14.2, alto = 18, desce = -76, norte = -54, largura = 5 }
S.PORTICO = 32
S.ESCADA = { 58, 66 } -- x da escada do jardim para a plataforma
S.RAMPA = { -62, -48 } -- x da rampa do pátio de carga para a plataforma

local F = E.PLATAFORMA
local X0, X1, Z0, Z1 = S.PREDIO[1], S.PREDIO[2], S.PREDIO[3], S.PREDIO[4]
local BORDA = S.LARGURA / 2 - 0.6
local BEIRA = S.FUNDO / 2 -- z da calçada da avenida
local ALTO = 16
local ACO = World.cinza:Lerp(World.azul, 0.12):Lerp(World.preto, 0.2)
local CHAPA = World.cinzaClaro:Lerp(World.azul, 0.08)
local FERRUGEM = World.terracota:Lerp(World.marrom, 0.35)
local TIJOLO = E.TIJOLO:Lerp(World.marrom, 0.12)
local CONCRETO = I.CONCRETO

---------------------------------------------------------------------------------------------
-- Saguão

-- Janela de fábrica: vidro em quadradinhos, com caixilho de ferro.
local function vidraca(o: Kit.Obra, eixo: string, pos: number, v: Kit.Vao)
	local f = o:naParede(eixo, pos, (v[1] + v[2]) / 2)
	local m = (v[2] - v[1]) / 2
	f:vidro(-m, m, v[3], v[4], -0.1, 0.1)
	for i = 0, 4 do
		local x = -m + 2 * m * i / 4
		f:enfeite("Caixilho", x - 0.12, x + 0.12, v[3], v[4], -0.2, 0.2, ACO)
	end
	for i = 0, 4 do
		local y = v[3] + (v[4] - v[3]) * i / 4
		f:enfeite("Caixilho", -m, m, y - 0.12, y + 0.12, -0.22, 0.22, ACO)
	end
	f:enfeite("Peitoril", -m - 0.5, m + 0.5, v[3] - 0.5, v[3], -0.85, 0.85, CONCRETO)
	f:enfeite("Verga", -m - 0.7, m + 0.7, v[4], v[4] + 0.8, -0.65, 0.65, ACO)
end

local function predio(o: Kit.Obra)
	local g = o:grupo("Predio")
	g:caixa("Base", X0 - 0.4, X1 + 0.4, -3, F - 0.1, Z0 - 0.4, Z1 + 0.4, CONCRETO)
	g:caixa("Piso", X0 + 0.5, X1 - 0.5, F - 0.1, F, Z0, Z1, I.PISO:Lerp(World.branco, 0.25), Mat.plaza)
	local porta: Kit.Vao = { -3.4, 3.4, F, F + 8.6 }
	local janelas: { Kit.Vao } = {}
	for _, x in { -24, -12, 12, 24 } do
		table.insert(janelas, { x - 4, x + 4, 5.4, 12.6 })
	end
	local vaos = table.clone(janelas)
	table.insert(vaos, porta)
	local lado: { Kit.Vao } = { { 25, 37, 5.4, 12.6 } }
	g:parede("x", Z1 - 0.5, X0, X1, F, ALTO, 1, E.INTERNA, vaos, TIJOLO)
	g:parede("x", Z0 + 0.5, X0, X1, F, ALTO, 1, TIJOLO, vaos, E.INTERNA)
	g:parede("z", X0 + 0.5, Z0 + 1, Z1 - 1, F, ALTO, 1, TIJOLO, lado, E.INTERNA)
	g:parede("z", X1 - 0.5, Z0 + 1, Z1 - 1, F, ALTO, 1, E.INTERNA, lado, TIJOLO)
	for _, z in { Z0 + 0.5, Z1 - 0.5 } do
		for _, v in janelas do
			vidraca(g, "x", z, v)
		end
		g:portaNoVao("x", z, porta, ACO, ACO, true, z < 30)
		g:enfeite("Verga", -4.4, 4.4, porta[4], porta[4] + 1, z - 0.7, z + 0.7, ACO)
	end
	for _, x in { X0 + 0.5, X1 - 0.5 } do
		vidraca(g, "z", x, lado[1])
	end
	-- pilares de aço por fora e a cinta de concreto do alto
	for _, x in { X0, -18, -6, 6, 18, X1 } do
		for _, z in { Z0, Z1 } do
			g:enfeite("Pilar", x - 0.6, x + 0.6, F - 1.8, ALTO, z - 0.4, z + 0.4, ACO)
		end
	end
	for _, z in { { Z0 - 0.3, Z0 + 0.1 }, { Z1 - 0.1, Z1 + 0.3 } } do
		g:enfeite("Cinta", X0 - 0.3, X1 + 0.3, ALTO - 1.1, ALTO, z[1], z[2], CONCRETO)
	end
	for _, x in { { X0 - 0.3, X0 + 0.1 }, { X1 - 0.1, X1 + 0.3 } } do
		g:enfeite("Cinta", x[1], x[2], ALTO - 1.1, ALTO, Z0, Z1, CONCRETO)
	end
	-- telhado de dente de serra: chapa inclinada e vidro em pé virado para leste
	local n, sobe = 4, 5
	local passo = (X1 - X0) / n
	for i = 0, n - 1 do
		local a, b = X0 + i * passo, X0 + (i + 1) * passo
		local de, ate = Vector3.new(a, ALTO, (Z0 + Z1) / 2), Vector3.new(b, ALTO + sobe, (Z0 + Z1) / 2)
		I.viga(g, "Telhado", de, ate, Z1 - Z0 + 1.6, 0.5, CHAPA)
		for z = Z0 + 1.6, Z1 - 1, 4.7 do
			local q = Vector3.new(0, 0.35, z - (Z0 + Z1) / 2)
			g:barra("Nervura", de + q, ate + q, 0.3, 0.3, CHAPA:Lerp(World.preto, 0.2))
		end
		g:vidro(b - 0.3, b - 0.1, ALTO + 0.4, ALTO + sobe - 0.2, Z0 + 0.8, Z1 - 0.8)
		for k = 0, 5 do
			local z = Z0 + 0.8 + (Z1 - Z0 - 1.6) * k / 5
			g:enfeite("Caixilho", b - 0.4, b, ALTO, ALTO + sobe, z - 0.15, z + 0.15, ACO)
		end
		g:caixa("Calha", b - 0.5, b + 0.3, ALTO - 0.4, ALTO + 0.3, Z0, Z1, ACO)
		for _, z in { Z0 + 0.5, Z1 - 0.5 } do
			local cf = CFrame.fromMatrix(
				Vector3.new((a + b) / 2, ALTO + sobe / 2 - 0.1, z),
				-Vector3.zAxis,
				Vector3.yAxis,
				Vector3.xAxis
			)
			Pecas.cunha(g.pai, "Oitao", Vector3.new(1, sobe, passo), g.cf * cf, TIJOLO, Mat.built, true)
		end
		-- treliça e a luz de cada vão
		local x = b - 1.4
		g:enfeite("Trelica", x - 0.25, x + 0.25, ALTO - 0.6, ALTO - 0.1, Z0 + 1, Z1 - 1, ACO)
		for _, z in { 26.5, 35.5 } do
			local xm = a + passo * 0.5
			g:enfeite("Cabo", xm - 0.05, xm + 0.05, 12.8, ALTO + sobe * 0.5, z - 0.05, z + 0.05, World.preto)
			g:coluna("Abajur", xm, z, 12.4, 13.2, 2.6, ACO, false)
			g:luminaria(xm, 12.4, z, 1.6, 1.6, 20, 0.15) -- são 8 no mesmo salão
		end
	end
	-- chaminé de tijolo encostada no lado oeste
	g:caixa("Chamine", X0 - 4, X0, -3, 27, 22, 26, TIJOLO)
	g:caixa("Chamine", X0 - 4.4, X0 + 0.4, 27, 28.2, 21.6, 26.4, CONCRETO)
	for _, y in { 14, 22 } do
		g:enfeite("Cinta", X0 - 4.2, X0 + 0.1, y, y + 0.6, 21.8, 26.2, ACO)
	end
end

-- Frente: patamar, escada larga, rampa, marquise de aço e o nome.
local function entrada(o: Kit.Obra)
	local g = o:grupo("Entrada")
	local a, b, z = -11, 11, 47
	g:caixa("Piso", a, b, -2.6, F, Z1 + 0.4, z, CONCRETO, Mat.sidewalk)
	g:lance(a, b, z + 3.6, z, 0, F, -1.5, CONCRETO)
	Pecas.cunha(
		g.pai,
		"Rampa",
		Vector3.new(4.2, F, 14),
		g.cf * CFrame.new(b + 7, F / 2, Z1 + 2.5) * CFrame.Angles(0, -math.pi / 2, 0),
		World.cinzaClaro,
		Mat.sidewalk,
		true
	)
	for _, x in { a + 0.3, -4, 4, b - 0.3 } do
		g:barra("Corrimao", Vector3.new(x, F + 3, z), Vector3.new(x, 3, z + 3.6), 0.22, 0.26, ACO)
		g:enfeite("Corrimao", x - 0.13, x + 0.13, 0, 3, z + 3.46, z + 3.74, ACO)
		g:enfeite("Corrimao", x - 0.13, x + 0.13, F, F + 3, z - 0.26, z, ACO)
	end
	E.guarda(em(g, a + 0.2, 0, Z1 + 0.6, -90), 3.6, F)
	-- marquise em balanço, presa por tirantes
	g:caixa("Marquise", a, b, 12.4, 13, Z1 + 0.3, z + 2, CHAPA)
	g:enfeite("Testeira", a - 0.2, b + 0.2, 12.1, 13.3, z + 1.8, z + 2.3, World.amarelo)
	for _, x in { -9, 9 } do
		g:barra("Tirante", Vector3.new(x, 13, z + 1), Vector3.new(x, 15.6, Z1 + 0.4), 0.25, 0.25, ACO)
	end
	for _, x in { -6, 6 } do
		local l = g:enfeite("Lampada", x - 1.4, x + 1.4, 12.2, 12.4, 45, 46, World.quartzo)
		PatioPecas.luz(l, 22, 0.5)
	end
	-- o nome, em cima da marquise
	for _, x in { -13, 0, 13 } do
		g:enfeite("Suporte", x - 0.25, x + 0.25, 13, 20.4, Z1 + 0.4, Z1 + 0.9, ACO)
	end
	em(g, 0, 0, Z1 + 1, 180):letreiroGrande("ESTAÇÃO INDUSTRIAL", 0, 18.6, 0, 32, 3.4, E.PLACA, World.quartzo)
	PatioPecas.noite(g)
end

local function interior(o: Kit.Obra)
	local g = o:grupo("Interior")
	-- a bilheteria e o guarda-volumes, atrás do balcão
	local parede = -17
	g:parede("z", parede, Z0 + 1, Z1 - 1, F, 13, 0.6, E.INTERNA, {
		{ 23, 34, F, 10.4 },
		{ 35.6, 39, F, F + 8 },
	})
	g:caixa("Vigota", parede - 0.5, parede + 0.5, 13, 13.6, Z0 + 1, Z1 - 1, ACO)
	g:portaNoVao("z", parede, { 35.6, 39, F, F + 8 }, ACO, ACO, false, true)
	local b = em(g, parede, F, 28.5, -90):grupo("Bilheteria")
	HospitalMoveis.balcao(b, 10.8, 2, World.amarelo)
	b:vidro(-5.4, 5.4, 5, 8.2, -0.06, 0.06)
	for i = -1, 1 do
		b:enfeite("Montante", i * 5.3 - 0.15, i * 5.3 + 0.15, 3.5, 8.6, -0.2, 0.2, ACO)
	end
	for i = 1, 2 do
		local x = -5.4 + (i - 0.5) * 5.4
		b:ponto("bilheteria", x, 3, -4, 180):SetAttribute("lugar", i)
		Moveis.cadeira(em(b, x, 0, 3.2, 180), E.PLACA)
	end
	Moveis.arquivo(em(g, X0 + 2.4, F, 24, -90), 2)
	for i = 0, 1 do
		Q.carga(em(g, X0 + 2.9 + i * 4.2, F, 38), if i == 0 then "papelao" else "saco", 3.4, i)
	end
	-- sala de espera
	for _, x in { 13, 25 } do
		for _, z in { 26, 35 } do
			E.bancoDuplo(em(g, x, F, z), 8)
		end
	end
	HospitalMoveis.maquina(em(g, X1 - 2.6, F, 23.4, 90), World.azul)
	HospitalMoveis.maquina(em(g, X1 - 2.6, F, 38.8, 90), World.amarelo)
	for _, p in { { -7, 23 }, { 7, 23 }, { 7, 39 }, { -7, 39 } } do
		Moveis.planta(em(g, p[1], F, p[2]), 5.8)
	end
	-- mapa da linha e relógio grande na parede da plataforma
	local m = em(g, 18.2, 0, Z0 + 1, 180):grupo("MapaDaLinha")
	m:enfeite("Moldura", -1.7, 1.7, 5.4, 11.4, -0.16, 0, ACO)
	m:enfeite("Mapa", -1.5, 1.5, 5.6, 11.2, -0.2, -0.16, World.quartzo)
	local pontos = { { -1, 7.2 }, { -0.7, 9.6 }, { 0.6, 10.2 }, { 1.1, 8.4 }, { 0.2, 6.6 } }
	for i, p in pontos do
		local q = pontos[i % #pontos + 1]
		m:barra("Linha", Vector3.new(p[1], p[2], -0.24), Vector3.new(q[1], q[2], -0.24), 0.14, 0.06, E.PLACA)
		if i ~= 2 then -- ali a linha só faz a curva, sem parada
			m:disco("Parada", p[1], p[2], -0.28, 0.4, 0.06, if i == 1 then World.vermelho else World.preto)
		end
	end
	E.mostrador(em(g, 0, 13.6, Z0 + 1, 180), 3.6)
end

---------------------------------------------------------------------------------------------
-- Plataforma descoberta

-- Poste de aço da plataforma, com a luz para o lado do trem.
local function posteDaPlataforma(o: Kit.Obra)
	o:caixa("Base", -0.7, 0.7, 0, 1.2, -0.7, 0.7, CONCRETO)
	o:caixa("Poste", -0.28, 0.28, 1.2, 14, -0.28, 0.28, ACO)
	o:barra("Braco", Vector3.new(0, 12.4, 0), Vector3.new(0, 14, -5), 0.35, 0.35, ACO)
	o:barra("Braco", Vector3.new(0, 14, 0), Vector3.new(0, 14.1, -5.6), 0.35, 0.35, ACO)
	o:enfeite("Refletor", -1.2, 1.2, 13.5, 14, -6.4, -4.4, I.ESCURO)
	PatioPecas.luz(o:enfeite("Lampada", -1, 1, 13.35, 13.5, -6.2, -4.6, World.quartzo), 34, 0.7)
end

local function plataforma(o: Kit.Obra)
	local g = o:grupo("Plataforma")
	local p = S.PLATAFORMA
	local a, b = p[1], p[2]
	g:caixa("Plataforma", a, b, -3, F, p[3], p[4], CONCRETO, Mat.sidewalk)
	g:caixa("Beira", a, b, F - 0.6, F + 0.04, p[3] - 0.25, p[3] + 1.3, World.cinzaClaro:Lerp(World.branco, 0.3))
	g:enfeite("PisoTatil", a, b, F, F + 0.07, p[3] + 1.7, p[3] + 2.9, World.amarelo)
	for x = a + 14.5, b - 10, 14.5 do
		g:enfeite("Junta", x - 0.1, x + 0.1, F, F + 0.03, p[3] + 2.9, p[4], World.cinza)
	end
	-- pilares do muro de arrimo, virados para o trilho
	for x = a + 4, b, 12 do
		g:enfeite("Pilar", x - 0.6, x + 0.6, -1.4, F - 0.6, p[3] - 0.2, p[3], World.cinza)
	end
	-- guarda-corpo dos fundos, aberto na rampa do pátio e na escada do jardim
	local z = p[4] - 0.4
	local r, e = S.RAMPA, S.ESCADA
	for _, q in { { a, r[1] }, { r[2], X0 - 0.6 }, { X1 + 0.6, e[1] }, { e[2], b } } do
		E.guarda(em(g, q[1], 0, z), q[2] - q[1], F)
	end
	for _, x in { a + 0.2, b - 0.2 } do
		E.guarda(em(g, x, 0, z, 90), z - p[3] - 0.4, F)
	end
	-- sem telhado: só postes altos, bancos e placas a céu aberto
	for _, x in { -104, -84, -66, -43, -20, 6, 20, 42, 72, 92, 108 } do
		posteDaPlataforma(em(g, x, F, 17.6))
	end
	for _, x in { -30, -12, 12, 30, 50, 82, 100 } do
		E.bancoDuplo(em(g, x, F, 15.4), 8)
	end
	for _, x in { -68, -38, 38, 74 } do
		E.placa(em(g, x, F, 13), "INDUSTRIAL")
	end
	for _, x in { -46, -23, 23, 88 } do
		E.lixeira(em(g, x, F, 17))
	end
	for _, x in { -6, 69 } do
		local c = em(g, x, F, 17.2)
		c:caixa("Poste", -0.25, 0.25, 0, 11, -0.25, 0.25, ACO)
		c:barra("Braco", Vector3.new(0, 10.8, 0), Vector3.new(0, 10.8, -3.6), 0.3, 0.3, ACO)
		E.relogio(em(c, 0, 8, -3), 1.4)
	end
	-- carga esperando o trem na ponta do pátio
	for i, q in { { -107.6, 15.4, "papelao" }, { -112.6, 15.4, "tambor" }, { -112.6, 10.6, "saco" } } do
		Q.carga(em(g, q[1] :: number, F, q[2] :: number, i * 7), q[3] :: string, 3.6, i)
	end
	for i, x in { -100, -74, -52, -16, 16, 46, 70, 98 } do
		local q = g:ponto("embarque", x, F + 3, 9.4, 0)
		q:SetAttribute("plataforma", 1)
		q:SetAttribute("lugar", i)
	end
	PatioPecas.noite(g)
	-- quem anda não sai da estação pelos trilhos; o trem passa (veja EstacaoGare)
	for _, x in { -BORDA, BORDA } do
		local f = g:caixa("BarreiraDoTrilho", x - 0.5, x + 0.5, -2, 16, -7.8, 7.8, World.branco)
		f.Transparency = 1
		f.CastShadow = false
		f.CanQuery = false
		CollectionService:AddTag(f, Gare.TAG_BARREIRA)
	end
end

local function passarela(o: Kit.Obra)
	local g = o:grupo("Passarela")
	local p = S.PASSARELA
	G.escadaria(g, {
		Vector3.new(p.sobe, F + 0.05, p.z),
		Vector3.new(p.x, p.alto, p.z),
		Vector3.new(p.x, p.alto, -24),
		Vector3.new(p.x, p.alto, p.norte),
		Vector3.new(p.desce, -0.85, p.norte),
	}, { metal = true, largura = p.largura }, function(_x: number, z: number): number
		-- pés só na plataforma, entre os dois desvios e na laje: nunca em cima de uma linha
		return if z > 8 then F elseif z > -26.6 and z < -21.4 then -1.2 elseif z < -37.4 then -0.9 else p.alto
	end)
	for _, q in { { p.x + 2.9, p.z }, { p.x + 2.9, -4 }, { p.x + 2.9, -40 } } do
		local l = g:enfeite(
			"Lampada",
			q[1] - 0.2,
			q[1] + 0.2,
			p.alto + 3.4,
			p.alto + 4.2,
			q[2] - 0.5,
			q[2] + 0.5,
			World.betula
		)
		PatioPecas.luz(l, 26, 0.8)
	end
	PatioPecas.noite(g)
end

---------------------------------------------------------------------------------------------
-- Pátio de vagões (do outro lado da linha)

local function vagoes(o: Kit.Obra)
	local g = o:grupo("PatioDeVagoes")
	local bitola = 5
	for _, z in S.DESVIOS do
		V.linha(em(g, 0, S.TRILHO, z), -106, 106, bitola)
	end
	local a, b = S.DESVIOS[1], S.DESVIOS[2]
	local function vaga(x: number, z: number): Kit.Obra
		return em(g, x, S.TRILHO, z)
	end
	V.fechado(vaga(-86, a), FERRUGEM)
	V.fechado(vaga(-49, a), World.azul:Lerp(World.cinza, 0.35))
	V.minerio(vaga(-12, a), World.cinza:Lerp(World.preto, 0.15), World.preto:Lerp(World.cinza, 0.2))
	V.tanque(vaga(72, a), World.quartzo:Lerp(World.cinzaClaro, 0.4), World.vermelho)
	V.prancha(vaga(S.PORTICO - 2, b), { World.verde:Lerp(World.cinza, 0.35), FERRUGEM })
	V.prancha(vaga(S.PORTICO + 35, b), { World.amarelo:Lerp(World.marrom, 0.2) })
	V.minerio(vaga(-36, b), FERRUGEM, World.terracota:Lerp(World.arenito, 0.35))
	V.tanque(vaga(-88, b), World.preto:Lerp(World.cinza, 0.4), World.amarelo)
	-- laje dos contêineres, com o pórtico por cima
	g:caixa("Laje", -BORDA, BORDA, -3, -0.9, -60, -37.4, I.PISO, Mat.sidewalk)
	V.portico(em(g, S.PORTICO, -0.9, 0), -57, -8.6, 30, -46, World.amarelo:Lerp(World.laranja, 0.25))
	local cores = {
		FERRUGEM,
		World.azul:Lerp(World.cinza, 0.3),
		World.verde:Lerp(World.cinza, 0.4),
		World.cinzaClaro,
		World.vermelho:Lerp(World.marrom, 0.35),
	}
	for i, q in
		{
			{ 62, -52, 2 },
			{ 85, -52, 3 },
			{ 107, -52, 1 },
			{ 73, -42.6, 1 },
			{ 98, -42.6, 2 },
			{ -8, -52, 2 },
			{ -31, -52, 1 },
		}
	do
		for k = 0, q[3] - 1 do
			local c = em(g, q[1] + (k % 2) * 0.7 - 0.3, -0.9 + k * 8.4, q[2], 90)
			I.conteiner(c, cores[(i * 2 + k) % #cores + 1], false)
		end
	end
	I.conteiner(em(g, -52, -0.9, -44, 78), FERRUGEM, true)
	-- marcas no chão embaixo do pórtico
	for _, x in { S.PORTICO - 12, S.PORTICO + 12 } do
		g:enfeite("Linha", x - 0.3, x + 0.3, -0.9, -0.85, -56, -38, World.amarelo)
	end
	Q.empilhadeira(em(g, 6, -0.9, -42, 60), World.laranja)
	local s = Random.new(404)
	for i, q in { { -18, -41 }, { -104, -44 }, { 50, -41 }, { -58, -57 }, { 14, -57 } } do
		local c = em(g, q[1], -0.9, q[2], i * 50)
		if i % 2 == 1 then
			L.palete(c)
		else
			L.tambor(c, false)
			L.miudo(em(c, 3, 0, 1), s)
		end
	end
	for _, x in { -112, -20, 112 } do
		I.poste(em(g, x, -0.9, -58.6, 180), 19, false)
	end
	-- mato entre as linhas: ninguém varre um pátio de vagões
	for i = 1, 46 do
		local z = ({ -9.6, -24, -24, -37 })[i % 4 + 1] + s:NextNumber(-0.5, 0.5)
		local x = s:NextNumber(-112, 112)
		if math.abs(x - S.PASSARELA.x) > 5 and math.abs(math.abs(x - S.PORTICO) - 6) > 5 then
			MataPecas.capim(em(g, x, -1.2, z), s:NextNumber(0.9, 1.8), s)
		end
	end
end

---------------------------------------------------------------------------------------------
-- Pátio de carga (oeste) e jardim (leste)

local function carga(o: Kit.Obra)
	local g = o:grupo("PatioDeCarga")
	local zf = BEIRA
	g:caixa("Asfalto", -BORDA, -40, -3, 0.03, S.PLATAFORMA[4], zf, World.cinza, Mat.street)
	-- rampa para a empilhadeira subir na plataforma
	local r = S.RAMPA
	Pecas.cunha(
		g.pai,
		"Rampa",
		Vector3.new(r[2] - r[1], F, 13),
		g.cf * CFrame.new((r[1] + r[2]) / 2, F / 2, S.PLATAFORMA[4] + 6.5) * CFrame.Angles(0, math.pi, 0),
		CONCRETO,
		Mat.sidewalk,
		true
	)
	for _, x in { r[1] + 0.4, r[2] - 0.4 } do
		I.viga(
			g,
			"Guia",
			Vector3.new(x, F + 0.3, S.PLATAFORMA[4]),
			Vector3.new(x, 0.3, S.PLATAFORMA[4] + 13),
			0.6,
			0.6,
			World.amarelo
		)
	end
	PatioPecas.entrada(em(g, S.PORTAO, 0, zf, 180), 8, 9.2)
	-- vagas de caminhão, encostadas no lado oeste
	for i = 0, 2 do
		I.vaga(em(g, -80 - i * 13, 0.03, 55, 180), 6, 29, World.branco)
	end
	T.bau(em(g, -106, 0.03, 40, 0), World.azul, World.quartzo, World.azul:Lerp(World.preto, 0.2), false)
	for i = 1, 2 do
		g:ponto("vaga_de_caminhao", -67 - i * 13, 3, 40, 0):SetAttribute("numero", i)
	end
	Q.empilhadeira(em(g, -66, 0.03, 30, 200), World.amarelo)
	for i, q in { { -70, 22.6, "papelao" }, { -76, 22.6, "saco" }, { -43.6, 38, "tambor" }, { -43.6, 44, "papelao" } } do
		Q.carga(em(g, q[1] :: number, 0.03, q[2] :: number, i * 4), q[3] :: string, 3 + i % 2, i)
	end
	I.guarita(em(g, -67.4, 0.03, 54, -90), World.amarelo:Lerp(World.laranja, 0.2))
	I.poste(em(g, -43, 0, 57, 0), 17, false)
	I.poste(em(g, -113, 0, 24, 180), 17, false)
	for _, q in { { -90, 34, 3 }, { -58, 44, 2.4 }, { -74, 50, 2 } } do
		g:coluna("Mancha", q[1], q[2], 0.03, 0.05, q[3], World.cinza:Lerp(World.preto, 0.4), false)
	end
end

-- Caixa d'água de aço, alta, sobre pernas travadas.
local function caixaDagua(o: Kit.Obra)
	local g = o:grupo("CaixaDagua")
	local alto = 24
	for _, a in { 45, 135, 225, 315 } do
		local r = math.rad(a)
		local x, z = math.cos(r), math.sin(r)
		g:caixa("Sapata", x * 7 - 1, x * 7 + 1, -2, 0.6, z * 7 - 1, z * 7 + 1, CONCRETO)
		I.viga(g, "Perna", Vector3.new(x * 7, 0.4, z * 7), Vector3.new(x * 5, alto, z * 5), 0.8, 0.8, ACO)
	end
	for _, y in { 8, 16 } do
		local r = 7 - 2 * y / alto
		local q = r * math.sqrt(0.5)
		for _, s in { -1, 1 } do
			g:enfeite("Travessa", -q, q, y - 0.25, y + 0.25, s * q - 0.2, s * q + 0.2, ACO)
			g:enfeite("Travessa", s * q - 0.2, s * q + 0.2, y - 0.25, y + 0.25, -q, q, ACO)
		end
	end
	g:coluna("Cano", 0, 0, -1, alto, 1.2, World.cinza)
	g:coluna("Passadico", 0, 0, alto, alto + 0.5, 15, ACO)
	g:coluna("Caixa", 0, 0, alto + 0.5, alto + 11, 12, FERRUGEM)
	for k = 1, 3 do
		g:coluna("Cinta", 0, 0, alto + k * 2.9, alto + k * 2.9 + 0.4, 12.3, FERRUGEM:Lerp(World.preto, 0.25), false)
	end
	for k = 0, 3 do
		g:coluna("Tampa", 0, 0, alto + 11 + k * 0.8, alto + 11.8 + k * 0.8, 12.8 - k * 3.6, CHAPA, false)
	end
end

local function arvore(o: Kit.Obra, x: number, z: number, i: number)
	local cor = ({ World.folha, World.folha:Lerp(World.verde, 0.5), World.verde })[i % 3 + 1]
	C.frondosa(em(o, x, -0.5, z, i * 40), 12 + i % 3 * 1.6, 8 + i % 2 * 1.4, cor)
end

local function jardim(o: Kit.Obra)
	local g = o:grupo("Jardim")
	local s = Random.new(91)
	local e = S.ESCADA
	local xm = (e[1] + e[2]) / 2
	-- caminho do largo até a escada da plataforma
	g:caixa("Caminho", 40, e[2], -2, -0.03, 45, 51, E.PISO, Mat.plaza)
	g:caixa("Caminho", e[1], e[2], -2, -0.03, S.PLATAFORMA[4], 45, E.PISO, Mat.plaza)
	g:lance(e[1], e[2], S.PLATAFORMA[4] + 3.6, S.PLATAFORMA[4], 0, F, -1.5, CONCRETO)
	for _, x in { e[1] + 0.2, e[2] - 0.2 } do
		local z = S.PLATAFORMA[4]
		g:barra("Corrimao", Vector3.new(x, F + 3.4, z), Vector3.new(x, 3, z + 3.6), 0.22, 0.26, ACO)
		g:enfeite("Corrimao", x - 0.13, x + 0.13, 0, 3, z + 3.46, z + 3.74, ACO)
	end
	caixaDagua(em(g, 90, -0.4, 40))
	for i, q in { { 48, 57 }, { 74, 56 }, { 110, 55 }, { 110, 27 }, { 47, 37 }, { 74, 29 } } do
		arvore(g, q[1], q[2], i)
	end
	for _, q in { { xm - 5.4, 36, -90 }, { xm + 5.4, 42, 90 }, { 55, 43.6, 0 } } do
		Moveis.bancoDePraca(em(g, q[1], 0, q[2], q[3]))
	end
	for _, q in { { 50, 52.4 }, { 67.6, 47 }, { 56.4, 28 } } do
		C.poste(em(g, q[1], 0, q[2]))
	end
	local plantas = { "arbusto", "capim", "flores", "bola", "capim", "lavanda" }
	for i = 1, 70 do
		local x, z = s:NextNumber(42, 114), s:NextNumber(23, 58)
		local noCaminho = (x < e[2] + 2 and z > 41.5 and z < 53) or (x > e[1] - 7 and x < e[2] + 7 and z < 52)
		if not noCaminho and math.sqrt((x - 90) ^ 2 + (z - 40) ^ 2) > 3 then
			J.PLANTAS[plantas[i % #plantas + 1]](em(g, x, -0.45, z), s)
		end
	end
end

local function largo(o: Kit.Obra)
	local g = o:grupo("Largo")
	g:caixa("Piso", -40, 40, -2.6, -0.03, Z1, BEIRA + 0.3, I.PISO:Lerp(World.branco, 0.2), Mat.plaza)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, X1 + 0.4, 40)
		g:caixa("Calcada", a, b, -2.6, -0.04, S.PLATAFORMA[4], Z1, World.pedra, Mat.sidewalk)
	end
	for x = -36, 36, 12 do
		g:enfeite("Fiada", x - 0.5, x + 0.5, -0.03, 0.01, Z1 + 0.5, BEIRA, TIJOLO)
	end
	for _, q in { { -26, 1 }, { 27, 2 } } do
		U.floreira(em(g, q[1], 0, 55), 12, Random.new(q[2]))
	end
	for i, x in { -36, -16, 17, 37 } do
		local c = em(g, x, 0, 55)
		c:caixa("Canteiro", -2.2, 2.2, -0.5, 1.1, -2.2, 2.2, ACO)
		c:enfeite("Terra", -1.9, 1.9, 1, 1.16, -1.9, 1.9, World.marrom, Enum.Material.Ground)
		C.frondosa(em(c, 0, 1, 0, i * 31), 11, 6.4, World.folha:Lerp(World.verde, 0.4))
	end
	for x = -9, 9, 4.5 do
		g:coluna("Balizador", x, BEIRA - 1, 0, 2.6, 0.9, I.ESCURO)
		g:coluna("Balizador", x, BEIRA - 1, 2, 2.3, 0.96, World.amarelo, false)
	end
	U.bicicletario(em(g, -26, 0, 47), 5, { World.vermelho, World.preto, World.azul, World.verde })
	U.lixeiras(em(g, -12.4, 0, 58))
	U.poste(em(g, -21, 0, 60, 90))
	U.poste(em(g, 22, 0, 60, 90))
end

local function cercas(o: Kit.Obra)
	local g = o:grupo("Cercas")
	local function trecho(x0: number, z0: number, x1: number, z1: number, y: number)
		I.alambrado(em(g, 0, y, 0), Vector3.new(x0, 0, z0), Vector3.new(x1, 0, z1), 9)
	end
	local z = BEIRA - 0.8
	for _, s in { -1, 1 } do
		trecho(s * BORDA, 8, s * BORDA, z, 0)
		trecho(s * BORDA, -8, s * BORDA, -60.4, -0.9)
	end
	trecho(-BORDA, -60.4, BORDA, -60.4, -0.9)
	trecho(-BORDA, z, S.PORTAO - 9, z, 0)
	trecho(S.PORTAO + 9, z, -40.4, z, 0)
	trecho(-40.4, z, -40.4, S.PLATAFORMA[4] + 0.4, 0)
	trecho(40.4, z, BORDA, z, 0)
	trecho(40.4, 44, 40.4, S.PLATAFORMA[4] + 0.4, 0)
	-- portão de correr dos caminhões, aberto
	for _, x in { S.PORTAO - 9, S.PORTAO + 9 } do
		g:caixa("Pilar", x - 0.7, x + 0.7, -1, 10, z - 0.7, z + 0.7, CONCRETO)
	end
	local f = em(g, S.PORTAO - 18, 0, z - 1.2)
	f:enfeite("Folha", -8.4, 8.4, 0.4, 0.8, -0.15, 0.15, World.amarelo)
	f:enfeite("Folha", -8.4, 8.4, 8, 8.4, -0.15, 0.15, World.amarelo)
	for x = -8.4, 8.4, 2.1 do
		f:enfeite("Folha", x - 0.14, x + 0.14, 0.4, 8.4, -0.14, 0.14, World.amarelo)
	end
end

function S.eixo(): CFrame
	return CFrame.new(S.CENTRO)
end

function S.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	predio(o)
	entrada(o)
	interior(o)
	plataforma(o)
	passarela(o)
	vagoes(o)
	carga(o)
	jardim(o)
	largo(o)
	cercas(o)
end

-- Aonde se chega a pé (Andar.perdidos), em coordenadas da estação.
S.INICIO = Vector3.new(0, 0, 58)
S.LIMITES = { -117, 117, -60, 64 }
function S.alvos(): { [string]: Vector3 }
	local p = S.PASSARELA
	return {
		saguao = Vector3.new(2, F, 31),
		bilheteria = Vector3.new(-13, F, 28),
		atras_do_balcao = Vector3.new(-24, F, 30),
		espera = Vector3.new(19, F, 30.6),
		plataforma = Vector3.new(4, F, 10),
		ponta_oeste = Vector3.new(-113, F, 10),
		ponta_leste = Vector3.new(113, F, 10),
		rampa_da_entrada = Vector3.new(18, 0.9, 44.5),
		jardim = Vector3.new(62, 0, 38),
		escada_do_jardim = Vector3.new(62, F, 18),
		patio_de_carga = Vector3.new(-72, 0, 36),
		rampa_de_carga = Vector3.new(-55, F, 18),
		passarela = Vector3.new(p.x, p.alto, 0),
		patio_de_vagoes = Vector3.new(p.desce + 6, -0.9, p.norte),
		conteineres = Vector3.new(20, -0.9, -40),
	}
end

-- Chão: terra batida embaixo do que é construído e entre as linhas, grama rala no jardim. O
-- leito da linha é de Ruas.
function S.terreno(x: number, z: number): (number?, Enum.Material)
	if math.abs(z) < 9 then
		return nil, Enum.Material.Ground
	end
	if x > 42 and z > 22 and z < 60 then
		local e = S.ESCADA
		if (x < e[2] + 1 and z > 43 and z < 53) or (x > e[1] - 1 and x < e[2] + 1 and z < 53) then
			return -1.3, Enum.Material.Ground
		end
		return -0.45, Enum.Material.Grass
	end
	return -1.3, Enum.Material.Ground
end

function S.planta(): any
	local m, f = S.LARGURA / 2, S.FUNDO / 2
	return {
		construir = S.construir,
		semChao = true,
		natural = true,
		altura = S.CENTRO.Y,
		faixa = { -12, 16 },
		alem = { { -m, m, -f, f } },
		terreno = S.terreno,
	}
end

return S
