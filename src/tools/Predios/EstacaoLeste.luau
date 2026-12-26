--!strict
-- Estação Leste (VOX-30): a estação de bairro do Residencial, na Rua do Retorno, entre os
-- terrenos 6 e 7. Da rua para o trilho: faixa de pedestres, praça com árvores e bancos, prédio
-- com torre do relógio (bilheteria e sala de espera) e a plataforma coberta. A mata em volta da
-- linha é de EstacaoLesteNatureza, com as mesmas coordenadas.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.PracaPecas)
local E = require(script.Parent.EstacaoPecas)
local G = require(script.Parent.MontanhaPecas)
local Gare = require(script.Parent.EstacaoGare)
local HospitalMoveis = require(script.Parent.HospitalMoveis)
local J = require(script.Parent.MansaoJardim)
local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local N = require(script.Parent.EstacaoLesteNatureza)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local RuaDoRetorno = require(script.Parent.Parent.Lotes.RuaDoRetorno)
local Ruas = require(script.Parent.Parent.Ruas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local Terrenos = require(script.Parent.Terrenos)
local UrbanoPecas = require(script.Parent.UrbanoPecas)

local World = Style.World
local Mat = Style.Material
local em = P.em

local L = {}

L.MEIO = 8 -- x da porta, do caminho e do prédio
L.PREDIO = { -13, 29, 17, 34 } -- x0, x1, z0, z1
L.PRACA = { -14, 25 } -- x do piso da praça
L.CENTRO = Vector3.new(1152, 0, -205) -- do lote, que não é girado

local F = E.PLATAFORMA
local X0, X1, Z0, Z1 = L.PREDIO[1], L.PREDIO[2], L.PREDIO[3], L.PREDIO[4]
local MEIO = L.MEIO
local ALTO = 14
local TELHA = World.cinza:Lerp(World.azul, 0.05):Lerp(World.preto, 0.12)
local TELHA2 = TELHA:Lerp(World.preto, 0.3)
local CREME = World.quartzo:Lerp(World.arenito, 0.42)
local MADEIRA = World.abeto:Lerp(World.marrom, 0.3)

-- z da beira da calçada em x (a rua não é paralela ao trilho).
function L.beira(x: number): number
	local eixo = N.eixo()
	local z = 40
	while z < 95 and Terrenos.ateCalcada(eixo * Vector3.new(x, 0, z)) > 0 do
		z += 0.25
	end
	return z
end

---------------------------------------------------------------------------------------------
-- Prédio

local function predio(o: Kit.Obra)
	local g = o:grupo("Predio")
	g:caixa("Base", X0 - 0.4, X1 + 0.4, -2.8, F - 0.1, Z0 - 0.4, Z1 + 0.4, E.PEDRA2)
	g:caixa("Piso", X0 + 0.5, X1 - 0.5, F - 0.1, F, Z0, Z1, World.betula:Lerp(World.arenito, 0.4), Mat.plaza)
	local porta = { MEIO - 3.2, MEIO + 3.2, F, F + 8.6 }
	local janelas = { -8.6, -0.6, 16.6, 24.6 }
	local frente, tras = { porta }, { porta }
	for i, x in janelas do
		local v = E.vaoEmArco(x, 2.1, 6, 9)
		if i > 1 then
			table.insert(frente, v) -- na quina de -x fica a torre
		end
		table.insert(tras, v)
	end
	local lado = { E.vaoEmArco((Z0 + Z1) / 2, 2.4, 6, 9) }
	-- tijolo até a cinta, reboco creme acima
	for _, q in { { F, 5, E.TIJOLO }, { 5, ALTO, CREME } } do
		local cor = q[3] :: Color3
		local a, b = q[1] :: number, q[2] :: number
		g:parede("x", Z1 - 0.5, X0, X1, a, b, 1, E.INTERNA, frente, cor)
		g:parede("x", Z0 + 0.5, X0, X1, a, b, 1, cor, tras, E.INTERNA)
		g:parede("z", X0 + 0.5, Z0 + 1, Z1 - 1, a, b, 1, cor, lado, E.INTERNA)
		g:parede("z", X1 - 0.5, Z0 + 1, Z1 - 1, a, b, 1, E.INTERNA, lado, cor)
	end
	for i, x in janelas do
		if i > 1 then
			E.janela(g, "x", Z1 - 0.5, x, 2.1, 6, 9, CREME)
		end
		E.janela(g, "x", Z0 + 0.5, x, 2.1, 6, 9, CREME)
	end
	for _, x in { X0 + 0.5, X1 - 0.5 } do
		E.janela(g, "z", x, (Z0 + Z1) / 2, 2.4, 6, 9, CREME)
	end
	for _, z in { Z0 + 0.5, Z1 - 0.5 } do
		g:portaNoVao("x", z, porta, MADEIRA, E.FERRO, true, z < 20)
		for _, s in { -1, 1 } do
			local a, b = P.lados(s, 3.7, 4.5)
			g:enfeite("Moldura", MEIO + a, MEIO + b, F, F + 9.1, z - 0.8, z + 0.8, E.PEDRA)
		end
		g:enfeite("Moldura", MEIO - 4.9, MEIO + 4.9, F + 9.1, F + 9.9, z - 0.95, z + 0.95, E.PEDRA)
	end
	-- cinta, cunhais e friso; a cinta abre nas portas
	for _, z in { Z0, Z1 } do
		local d = if z == Z0 then -0.25 else 0.25
		local a, b = math.min(z, z + d), math.max(z, z + d)
		g:enfeite("Cinta", X0, MEIO - 4.5, 4.8, 5.3, a, b, E.PEDRA)
		g:enfeite("Cinta", MEIO + 4.5, X1, 4.8, 5.3, a, b, E.PEDRA)
		g:enfeite("Friso", X0 - 0.3, X1 + 0.3, ALTO - 1, ALTO - 0.2, a, b, MADEIRA)
	end
	for _, x in { X0, X1 } do
		local d = if x == X0 then -0.25 else 0.25
		g:enfeite("Cinta", math.min(x, x + d), math.max(x, x + d), 4.8, 5.3, Z0, Z1, E.PEDRA)
		g:enfeite("Friso", math.min(x, x + d), math.max(x, x + d), ALTO - 1, ALTO - 0.2, Z0, Z1, MADEIRA)
		for _, z in { Z0, Z1 } do
			g:enfeite("Cunhal", x - 0.55, x + 0.55, -0.6, ALTO - 0.2, z - 0.55, z + 0.55, E.PEDRA)
		end
	end
	g:caixa("Forro", X0 + 0.5, X1 - 0.5, ALTO - 0.4, ALTO, Z0 + 0.5, Z1 - 0.5, World.betula)
	E.telhado(g, X0 - 1.8, X1 + 1.8, Z0 - 1.5, Z1 + 1.8, ALTO + 0.5, 6, TELHA, TELHA2)
	for _, x in { 1, 15, 23 } do
		g:luminaria(x, ALTO - 0.4, 25.5, 3, 3, 18, 0.45)
	end
end

-- Torre do relógio na quina da frente, com telhado em pirâmide.
local function torre(o: Kit.Obra)
	local g = o:grupo("Torre")
	local x0, x1, z0, z1 = -14, -4.6, 26.4, 35.6
	local xm, zm = (x0 + x1) / 2, (z0 + z1) / 2
	-- embaixo, a torre é um relevo por fora das paredes do prédio
	for _, q in { { -2.6, 5, E.TIJOLO }, { 5, ALTO + 0.4, CREME } } do
		local a, b, cor = q[1] :: number, q[2] :: number, q[3] :: Color3
		g:caixa("Parede", x0, x1, a, b, Z1, z1, cor)
		g:caixa("Parede", x0, X0, a, b, z0, Z1, cor)
	end
	g:caixa("Parede", x0, x1, ALTO + 0.4, 30, z0, z1, CREME)
	for _, y in { { 4.8, 5.3 }, { 20.4, 21 }, { 29.4, 30.3 } } do
		g:enfeite("Friso", x0 - 0.4, x1 + 0.4, y[1], y[2], if y[1] < 6 then Z1 else z0 - 0.4, z1 + 0.4, E.PEDRA)
		if y[1] < 6 then
			g:enfeite("Friso", x0 - 0.4, X0, y[1], y[2], z0, Z1, E.PEDRA)
		end
	end
	for _, q in { { x0, z1 }, { x1, z1 }, { x0, z0 }, { x1, z0 } } do
		local pe = if q[1] == x1 and q[2] == z0 then ALTO + 1 else -0.6
		g:enfeite("Cunhal", q[1] - 0.45, q[1] + 0.45, pe, 29.4, q[2] - 0.45, q[2] + 0.45, MADEIRA)
	end
	-- relógio nas quatro faces e veneziana embaixo da rua
	for i, q in { { xm, z1, 180 }, { x1, zm, -90 }, { xm, z0, 0 }, { x0, zm, 90 } } do
		local f = em(g, q[1], 25.2, q[2], q[3])
		E.mostrador(f, 5.4)
		if i ~= 3 then
			f:enfeite("Moldura", -4.7, 4.7, 3.2, 3.6, -0.25, 0, E.PEDRA)
			f:enfeite("Moldura", -4.7, 4.7, -3.6, -3.2, -0.25, 0, E.PEDRA)
		end
	end
	local v = em(g, xm, 0, z1, 180)
	v:enfeite("Moldura", -1.8, 1.8, 7.4, 13, -0.3, 0, E.PEDRA)
	v:enfeite("Vidro", -1.4, 1.4, 7.8, 12.6, -0.36, -0.3, World.azulClaro, Mat.glass)
	v:enfeite("Caixilho", -0.1, 0.1, 7.8, 12.6, -0.46, -0.36, E.FERRO)
	v:enfeite("Caixilho", -1.4, 1.4, 10.6, 10.8, -0.46, -0.36, E.FERRO)
	E.telhado(g, x0 - 1.2, x1 + 1.2, z0 - 1.2, z1 + 1.2, 30.4, 7.4, TELHA, TELHA2)
	g:coluna("Cata-vento", xm, zm, 37.4, 41, 0.25, E.FERRO, false)
	g:enfeite("Cata-vento", xm - 1.6, xm + 1.6, 39.6, 39.8, zm - 0.08, zm + 0.08, E.FERRO)
	g:enfeite("Cata-vento", xm + 0.9, xm + 1.8, 39.3, 40.1, zm - 0.06, zm + 0.06, World.latao)
end

-- Alpendre da entrada: colunas de madeira, frontão com o nome, escada e rampa.
local function alpendre(o: Kit.Obra)
	local g = o:grupo("Alpendre")
	local a, b, z = MEIO - 9, MEIO + 9, 41
	g:caixa("Piso", a, b, -2.6, F, Z1 + 0.4, z, E.PISO, Mat.plaza)
	for _, s in { -1, 1 } do
		local x = MEIO + s * 8
		g:caixa("Base", x - 0.9, x + 0.9, F, F + 2.6, z - 1.9, z - 0.1, E.TIJOLO)
		g:caixa("Base", x - 1.05, x + 1.05, F + 2.6, F + 3, z - 2.05, z + 0.05, E.PEDRA)
		g:caixa("Coluna", x - 0.4, x + 0.4, F + 3, 9.2, z - 1.4, z - 0.6, MADEIRA)
		g:barra("MaoFrancesa", Vector3.new(x, 7, z - 1), Vector3.new(x - s * 2.4, 9.3, z - 1), 0.4, 0.4, MADEIRA)
		g:caixa("Viga", x - 0.45, x + 0.45, 9.2, 10, Z1, z, MADEIRA)
		-- telhado de duas águas, com a cumeeira para a rua
		local de, ate = Vector3.new(MEIO + s * 10.4, 9.8, 0), Vector3.new(MEIO, 13.5, 0)
		local meio = (de + ate) / 2 + Vector3.zAxis * (Z1 + z + 1.4) / 2
		local cf = CFrame.lookAt(meio, meio + (ate - de))
		Pecas.nova(
			g.pai,
			"Telhado",
			Vector3.new(z - Z1 + 1.4, 0.45, (ate - de).Magnitude),
			g.cf * cf,
			TELHA,
			Mat.built,
			true
		)
	end
	g:enfeite("Cumeeira", MEIO - 0.5, MEIO + 0.5, 13.35, 13.75, Z1, z + 1.5, TELHA2)
	g:caixa("Viga", a, b, 9.1, 10.6, z - 1.3, z - 0.7, MADEIRA)
	g:frontao(MEIO - 7.6, MEIO + 7.6, 10.6, 13.2, z - 1.2, z - 0.8, CREME)
	em(g, MEIO, 0, z - 0.7, 180):letreiro("ESTAÇÃO LESTE", 0, 9.85, 0, 12, 1.4, E.PLACA, World.quartzo)
	-- escada na frente e rampa do lado leste
	g:lance(MEIO - 7, MEIO + 7, z + 3.6, z, 0, F, -1.5, E.PEDRA)
	Pecas.cunha(
		g.pai,
		"Rampa",
		Vector3.new(4.4, F, 13),
		g.cf * CFrame.new(b + 6.5, F / 2, z - 2.4) * CFrame.Angles(0, -math.pi / 2, 0),
		World.cinzaClaro,
		Mat.sidewalk,
		true
	)
	for _, s in { -1, 1 } do
		local x = MEIO + s * 7.3
		g:barra("Corrimao", Vector3.new(x, F + 3, z), Vector3.new(x, 3, z + 3.6), 0.2, 0.25, E.FERRO)
		g:caixa("Corrimao", x - 0.12, x + 0.12, 0, 3, z + 3.5, z + 3.74, E.FERRO)
		g:caixa("Corrimao", x - 0.12, x + 0.12, F, F + 3, z - 0.24, z, E.FERRO)
	end
	E.guarda(em(g, a + 0.2, 0, Z1 + 0.6, -90), z - Z1 - 2.6, F)
	E.pendente(g, MEIO, 9.4, 37.6, 3, 22, 0.5)
	PatioPecas.noite(g)
end

local function interior(o: Kit.Obra)
	local g = o:grupo("Interior")
	-- a bilheteria, atrás do balcão da esquerda
	g:parede("z", -4.6, Z0 + 1, Z1 - 1, F, ALTO - 0.4, 0.6, E.INTERNA, {
		{ 18.8, 27.8, F, 10.4 },
		{ 29.2, 32.4, F, F + 8 },
	})
	g:portaNoVao("z", -4.6, { 29.2, 32.4, F, F + 8 }, MADEIRA, E.FERRO, false, true)
	local b = em(g, -4.6, F, 23.3, -90):grupo("Bilheteria")
	HospitalMoveis.balcao(b, 8.8, 2, E.MADEIRA)
	for i = -1, 1 do
		b:caixa("Montante", i * 4.25 - 0.15, i * 4.25 + 0.15, 3.5, 8.6, -0.2, 0.2, E.MADEIRA)
	end
	b:vidro(-4.3, 4.3, 5, 8.2, -0.06, 0.06)
	b:enfeite("Montante", -4.4, 4.4, 8.2, 8.7, -0.3, 0.3, E.MADEIRA)
	for i = 1, 2 do
		local x = -4.4 + (i - 0.5) * 4.4
		b:ponto("bilheteria", x, 3, -4, 180):SetAttribute("lugar", i)
		Moveis.cadeira(em(b, x, 0, 3.2, 180), E.PLACA)
	end
	Moveis.arquivo(em(g, -11.4, F, 21, -90), 2)
	-- sala de espera: bancos, plantas, máquina e o mapa da linha
	for _, z in { 22.4, 28.6 } do
		E.bancoDuplo(em(g, 20.4, F, z), 9)
	end
	HospitalMoveis.maquina(em(g, 27.2, F, 31, 90), World.azul)
	for _, p in { { 27, 19 }, { 2, 32 }, { 13.4, 19 } } do
		Moveis.planta(em(g, p[1], F, p[2]), 5.4)
	end
	local m = em(g, 20.6, 0, Z0 + 1, 180):grupo("MapaDaLinha")
	m:enfeite("Moldura", -1.1, 1.1, 5.2, 9, -0.16, 0, E.MADEIRA)
	m:enfeite("Mapa", -0.95, 0.95, 5.35, 8.85, -0.2, -0.16, World.quartzo)
	local pontos = { { -0.6, 6.3 }, { -0.4, 7.8 }, { 0.35, 8.2 }, { 0.65, 7 }, { 0.1, 5.9 } }
	for i, p in pontos do
		local q = pontos[i % #pontos + 1]
		m:barra("Linha", Vector3.new(p[1], p[2], -0.24), Vector3.new(q[1], q[2], -0.24), 0.1, 0.06, E.PLACA)
		if i ~= 2 then -- ali a linha só faz a curva, sem parada
			m:disco("Parada", p[1], p[2], -0.28, 0.28, 0.06, if i == 4 then World.vermelho else World.preto)
		end
	end
end

---------------------------------------------------------------------------------------------
-- Plataforma

local function plataforma(o: Kit.Obra)
	local g = o:grupo("Plataforma")
	local p = N.PLATAFORMA
	local a, b = p[1], p[2]
	g:caixa("Plataforma", a, b, -2.8, F, p[3], Z0 - 0.4, E.PISO, Mat.plaza)
	g:caixa("Beira", a, b, F - 0.5, F + 0.04, p[3] - 0.25, p[3] + 1.3, E.PEDRA)
	g:enfeite("PisoTatil", a, b, F, F + 0.07, p[3] + 1.7, p[3] + 2.9, World.amarelo)
	E.marquise(em(g, 0, 0, 11), -36.5, 52.5, 5.2, F, TELHA, TELHA2)
	-- guarda-corpo atrás e nas duas pontas
	E.guarda(em(g, a, 0, Z0 - 0.8), X0 - 0.6 - a, F)
	E.guarda(em(g, X1 + 0.6, 0, Z0 - 0.8), b - X1 - 0.6, F)
	for _, x in { a + 0.2, b - 0.2 } do
		E.guarda(em(g, x, 0, Z0 - 0.8, 90), Z0 - 0.8 - p[3] - 0.4, F)
	end
	for _, x in { -30, -17, 21, 37 } do
		E.bancoDuplo(em(g, x, F, 13.6), 7)
	end
	for _, x in { -37.6, 47 } do
		E.placa(em(g, x, F, 14.4), "LESTE")
	end
	E.relogio(em(g, -8, F + 8.2, 9), 2.6)
	for _, x in { -23.6, 30 } do
		E.lixeira(em(g, x, F, 14.6))
	end
	for i, x in { -34, -14, 8, 26, 44 } do
		E.pendente(g, x, 11.2, 9, 3, 24, 0.4)
		local q = g:ponto("embarque", x, F + 3, 9.4, 0)
		q:SetAttribute("plataforma", 1)
		q:SetAttribute("lugar", i)
	end
	PatioPecas.noite(g)
	-- quem anda não sai da estação pelos trilhos; o trem passa (veja EstacaoGare)
	for _, x in { a - 3, b + 3 } do
		local f = g:caixa("BarreiraDoTrilho", x - 0.5, x + 0.5, -2, 16, -7, 7, World.branco)
		f.Transparency = 1
		f.CastShadow = false
		f.CanQuery = false
		CollectionService:AddTag(f, Gare.TAG_BARREIRA)
	end
end

-- Passarela de metal por cima dos trilhos: da ponta oeste da plataforma à trilha da Favela.
local function passarela(o: Kit.Obra)
	local g = o:grupo("Passarela")
	local p = N.PASSARELA
	local function solo(x: number, z: number): number
		return N.altura(x, z, N.folga(g.cf * Vector3.new(x, 0, z)))
	end
	-- entre os trilhos a passarela não põe pé no chão
	local function apoio(x: number, z: number): number
		return if math.abs(N.doTrilho(x, z)) < 7 then p.alto else solo(x, z)
	end
	local pe = solo(p.x, p.desce) + 0.5
	G.escadaria(g, {
		Vector3.new(p.sobe, F + 0.05, p.z),
		Vector3.new(p.x, p.alto, p.z),
		Vector3.new(p.x, p.alto, p.norte),
		Vector3.new(p.x, pe, p.desce),
	}, { metal = true, largura = p.largura }, apoio)
	-- um degrau largo no pé, para o barranco
	g:caixa("Sapata", p.x - 3.4, p.x + 3.4, pe - 3, pe - 0.7, p.desce - 5.4, p.desce, E.PEDRA)
	for _, z in { p.z + 2.9, -4, p.norte - 2.9 } do
		local l = g:enfeite("Lampada", p.x - 2.9, p.x - 2.5, p.alto + 3.4, p.alto + 4.2, z - 0.5, z + 0.5, World.betula)
		PatioPecas.luz(l, 26, 0.9)
	end
	PatioPecas.noite(g)
end

---------------------------------------------------------------------------------------------
-- Praça

local function canteiro(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number, copa: Color3, s: Random)
	local g = o:grupo("Canteiro")
	g:caixa("Mureta", x0, x1, -0.6, 1.3, z0, z1, E.TIJOLO)
	g:caixa("Capa", x0 - 0.2, x1 + 0.2, 1.3, 1.6, z0 - 0.2, z1 + 0.2, E.PEDRA)
	g:enfeite("Terra", x0 + 0.7, x1 - 0.7, 1.3, 1.68, z0 + 0.7, z1 - 0.7, World.marrom, Enum.Material.Ground)
	C.frondosa(em(g, (x0 + x1) / 2, 1.4, (z0 + z1) / 2), 10.6, 5.6, copa)
	local flores = { "lavanda", "hortensia", "rosa", "capim" }
	local n = 0
	for x = x0 + 1.9, x1 - 1.8, 2.3 do
		for z = z0 + 1.9, z1 - 1.8, 2.3 do
			n += 1
			if math.abs(x - (x0 + x1) / 2) > 1.4 or math.abs(z - (z0 + z1) / 2) > 1.4 then
				J.PLANTAS[flores[n % #flores + 1]](em(g, x, 1.6, z), s)
			end
		end
	end
end

local function praca(o: Kit.Obra)
	local g = o:grupo("Praca")
	local s = Random.new(733)
	local a, b = L.PRACA[1], L.PRACA[2]
	-- o piso entra um pouco por baixo da calçada, que não é paralela ao prédio
	for i = 0, 12 do
		local x0 = a + (b - a) * i / 13
		local x1 = a + (b - a) * (i + 1) / 13
		local ate = math.max(L.beira(x0), L.beira(x1)) + 1.5
		local borda = i == 0 or i == 12
		local cor = if borda then World.cinzaClaro else E.PISO
		g:caixa("Piso", x0, x1, -2, -0.03, Z1, ate, cor, Mat.plaza)
	end
	-- o pé da rampa
	g:caixa("Piso", b, 33.4, -2, -0.04, 35.6, 47, World.cinzaClaro, Mat.plaza)
	canteiro(g, -11.4, -3, 53, 61, World.roxo:Lerp(World.quartzo, 0.4), s)
	canteiro(g, 16.4, 23.4, 54, 62, World.folha:Lerp(World.lima, 0.35), s)
	for _, q in { { -0.4, 57, -90 }, { 14, 58, 90 }, { -7.2, 63.4, 180 } } do
		Moveis.bancoDePraca(em(g, q[1], 0, q[2], q[3]))
	end
	UrbanoPecas.bicicletario(em(g, -7.4, 0, 48.6), 4, { World.vermelho, World.preto, World.azul, World.verde })
	for _, q in { { -1.4, 49.4 }, { 19.6, 50.6 }, { -1, 65.6 }, { 15, 67 } } do
		C.poste(em(g, q[1], 0, q[2]))
	end
	E.lixeira(em(g, 14.6, 0, 52.4))
	-- mureta baixa de pedra na frente dos dois jardins, junto da calçada
	local eixo = N.eixo()
	for _, q in { { -24, a - 0.4 }, { b + 0.4, 29.6 } } do
		local de = Vector3.new(q[1], 0, L.beira(q[1]) - 1.6)
		local ate = Vector3.new(q[2], 0, L.beira(q[2]) - 1.6)
		local comprimento = (ate - de).Magnitude
		local m = g:em(CFrame.fromMatrix(de, (ate - de).Unit, Vector3.yAxis))
		m:caixa("Mureta", 0, comprimento, -1.8, 1.7, -0.6, 0.6, E.TIJOLO)
		m:caixa("Capa", -0.2, comprimento + 0.2, 1.7, 2, -0.8, 0.8, E.PEDRA)
	end
	for _, x in { a - 0.4, b + 0.4 } do
		C.pilar(em(g, x, 0, L.beira(x) - 1.6), 4)
	end
	-- os jardins, dos dois lados da praça e do prédio
	local plantas = { "hortensia", "arbusto", "lavanda", "capim", "rosa", "arbusto" }
	local n = 0
	for z = 19.5, 74, 3.1 do
		for x = -26, 40, 3.1 do
			local px, pz = x + s:NextNumber(-0.8, 0.8), z + s:NextNumber(-0.8, 0.8)
			local fora = if pz < 48.4
				then px < X0 - 3 or px > (if pz < 34 then X1 + 2.4 else 34.8)
				else px < a - 1.4 or px > b + 1.4
			local w = eixo * Vector3.new(px, 0, pz)
			if fora and N.folga(w) > 1.6 and pz < L.beira(px) - 3.4 then
				n += 1
				if s:NextNumber() < 0.62 then
					J.PLANTAS[plantas[n % #plantas + 1]](em(g, px, -0.45, pz), s)
				end
			end
		end
	end
	J.ARVORES.oliveira(em(g, -19.4, -0.5, 58), s)
	J.ARVORES.cerejeira(em(g, 30.4, -0.5, 58), s)
end

-- Faixa de pedestres até o outro lado da Rua do Retorno, com as guias rebaixadas.
local function travessia(o: Kit.Obra)
	local via = Terrenos.contexto().via
	local p, dx, dz = Ruas.pontoEm(via.am, via.ys, RuaDoRetorno.TRAVESSIA)
	local d = Vector3.new(dx, 0, dz).Unit
	local lado = d:Cross(Vector3.yAxis)
	local g = Kit.nova(o.pai, CFrame.lookAlong(p + Vector3.yAxis * Ruas.TOPO_CALCADA, lado)):grupo("Travessia")
	local m = via.asfalto / 2
	for i = 0, 100 do
		local z = -m + 1.4 + i * 2.7
		if z + 1.6 > m - 1 then
			break
		end
		g:enfeite("FaixaDePedestre", -4, 4, -0.62, -0.5, z, z + 1.6, World.branco)
	end
	for _, r in { { -m, 180 }, { m, 0 } } do
		local c = em(g, 0, 0, r[1], r[2])
		Pecas.cunha(
			c.pai,
			"GuiaRebaixada",
			Vector3.new(8, 0.7, 3),
			c.cf * CFrame.new(0, -0.33, -1.5),
			World.cinzaClaro,
			Mat.sidewalk,
			true
		)
		c:enfeite("PisoTatil", -4, 4, 0, 0.05, 0.6, 2, World.amarelo)
	end
end

function L.construir(modelo: Model, _cf: CFrame)
	local o = Kit.nova(modelo, N.eixo())
	predio(o)
	torre(o)
	alpendre(o)
	interior(o)
	plataforma(o)
	passarela(o)
	praca(o)
	travessia(o)
	N.construir(o)
end

-- Aonde se chega a pé (Andar.perdidos), em coordenadas da estação.
function L.alvos(): { [string]: Vector3 }
	return {
		saguao = Vector3.new(MEIO, F, 26),
		bilheteria = Vector3.new(-1, F, 23),
		atras_do_balcao = Vector3.new(-9, F, 25),
		espera = Vector3.new(14.4, F, 25.6),
		plataforma = Vector3.new(MEIO + 4, F, 10),
		ponta_oeste = Vector3.new(-45, F, 11),
		ponta_leste = Vector3.new(53, F, 11),
		rampa = Vector3.new(27, 0.5, 38.6),
		passarela = Vector3.new(N.PASSARELA.x, N.PASSARELA.alto, 0),
		lado_da_favela = Vector3.new(N.PASSARELA.x, -1.2, N.PASSARELA.desce - 7),
		outro_lado_da_rua = Vector3.new(-1, 0, L.beira(0) + 40),
	}
end

L.INICIO = Vector3.new(4, 0, 70)
L.LIMITES = { -72, 60, -56, 125 }

-- O terreno é pedido em coordenadas do lote (CENTRO, sem giro).
function L.terreno(x: number, z: number): (number?, Enum.Material)
	local q = N.eixo():PointToObjectSpace(L.CENTRO + Vector3.new(x, N.eixo().Position.Y, z))
	return N.terreno(q.X, q.Z)
end

function L.planta(): { [string]: any }
	local c = L.CENTRO
	return setmetatable({}, {
		__index = function(_, campo: string): any
			if campo == "construir" then
				return L.construir
			elseif campo == "semChao" or campo == "natural" then
				return true
			elseif campo == "altura" then
				return N.eixo().Position.Y
			elseif campo == "faixa" then
				return { -16, 16 }
			elseif campo == "alem" then
				return {
					{ 870 - c.X, 1206 - c.X, -330 - c.Z, -150 - c.Z },
					{ 1206 - c.X, 1392 - c.X, -356 - c.Z, -206 - c.Z },
				}
			elseif campo == "terreno" then
				return L.terreno
			end
			return nil
		end,
	}) :: any
end

return L
