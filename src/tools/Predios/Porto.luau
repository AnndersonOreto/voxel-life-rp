--!strict
-- Porto da cidade (VOX-119, pedido do dono): cais de concreto na Rua do Sul, em frente à Fusion,
-- com dois guindastes sobre trilhos, pátio de contêineres, carga solta sob o galpão aberto, o
-- Armazém 1, a Autoridade Portuária, portaria com balança e raio-X, um flutuante para barcos
-- pequenos e um molhe com farolete. Cores gastas, sem navio atracado por enquanto.
--
-- Coordenadas: z = 0 na beira do lote (a rua em -Z), +z para o mar; x = 0 no meio. A parede do
-- cais fica em z = CAIS; o mar, em AGUA (contado do piso).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local D = require(script.Parent.PortoPredios)
local DelegaciaMoveis = require(script.Parent.DelegaciaMoveis)
local E = require(script.Parent.EstacaoPecas)
local I = require(script.Parent.IndustriaPecas)
local Kit = require(script.Parent.Kit)
local L = require(script.Parent.LixoPecas)
local MataPecas = require(script.Parent.MataPecas)
local N = require(script.Parent.PortoPecas)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Q = require(script.Parent.EmpresaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em

local Porto = {}

Porto.LARGURA, Porto.FUNDO = 400, 200
Porto.CAIS = 200
Porto.ENTRA, Porto.SAI = -62, -38 -- x do meio das duas faixas da portaria
Porto.VAGAS = { -101, -88, -20, -6 } -- vagas de caminhão, de costas para a rua
Porto.BLOCOS = { -190, -122, -54, 14 } -- x onde começa cada bloco de contêineres (5 de largura)
Porto.GUINDASTES = { -96, 52 }
Porto.PISTA = { 58, 80 } -- a rua de dentro, de ponta a ponta

local M = Porto.LARGURA / 2
local AGUA = -13.2
local FLUTUA = AGUA + 1.2
local BLOCO = { 86, 148 } -- z dos blocos
local PASSO_X, PASSO_Z = 8.7, 20.7
local APRON = 156
local MOLHE = { -212, -202, 262 } -- x0, x1, z da ponta
local CONCRETO = World.cinzaClaro:Lerp(World.cinza, 0.18)

-- O chão: aterro até o cais e, na frente dele, a bacia dragada.
function Porto.terreno(x: number, z: number): (number?, Enum.Material, number?)
	if math.abs(x) <= M and z >= -3 and z <= Porto.CAIS - 2 then
		return -1.5, Enum.Material.Ground, nil
	end
	if z > Porto.CAIS - 2 and z < Porto.CAIS + 58 and math.abs(x) < M + 10 then
		local borda = math.clamp(math.min(M + 10 - math.abs(x), Porto.CAIS + 58 - z) / 26, 0, 1)
		if borda < 0.12 then
			return nil, Enum.Material.Sand, nil
		end
		return -18 - 13 * borda, Enum.Material.Sand, AGUA
	end
	return nil, Enum.Material.Sand, nil
end

function Porto.planta(): any
	local f = Porto.FUNDO / 2
	return {
		construir = Porto.construir,
		semChao = true,
		alem = { { -M - 10, M + 10, -3 - f, Porto.CAIS + 58 - f } },
		terreno = function(x: number, z: number)
			return Porto.terreno(x, z + f)
		end,
		faixa = { -44, 16 },
		chao = Enum.Material.Ground,
	}
end

---------------------------------------------------------------------------------------------
-- Chão e cais

local function chao(o: Kit.Obra)
	local g = o:grupo("Chao")
	-- pátio de asfalto e o cais em placas de concreto
	PatioPecas.asfalto(g, -M, M, 12, APRON)
	local s = Random.new(5)
	for i = 0, 15 do
		local x = -M + i * 25
		local cor = CONCRETO:Lerp(World.cinza, s:NextNumber(0, 0.16))
		g:caixa("PlacaDoCais", x + 0.1, x + 24.9, -1.6, 0.05, APRON, Porto.CAIS - 3, cor, Enum.Material.Concrete)
	end
	g:caixa("JuntaDoCais", -M, M, -1.7, -0.05, APRON, Porto.CAIS - 3, I.ESCURO)
	-- a parede do cais, com a borda gasta
	g:caixa("ParedeDoCais", -M, M, -40, 0.05, Porto.CAIS - 3, Porto.CAIS, I.CONCRETO, Enum.Material.Concrete)
	g:caixa("ParedeDoCais", -M, -M + 3, -40, 0.05, 134, Porto.CAIS - 3, I.CONCRETO, Enum.Material.Concrete)
	g:caixa("ParedeDoCais", M - 3, M, -40, 0.05, 160, Porto.CAIS - 3, I.CONCRETO, Enum.Material.Concrete)
	g:enfeite(
		"MarcaDaMare",
		-M,
		M,
		AGUA - 1,
		AGUA + 2.4,
		Porto.CAIS,
		Porto.CAIS + 0.06,
		World.cinza:Lerp(World.verde, 0.2)
	)
	for i = 0, 24 do
		local x = -M + 4 + i * 16.3 + s:NextNumber(-3, 3)
		local y = s:NextNumber(4, 9)
		g:enfeite(
			"Escorrido",
			x - 0.6,
			x + s:NextNumber(0.4, 1.6),
			-y,
			0,
			Porto.CAIS,
			Porto.CAIS + 0.04,
			N.FERRUGEM:Lerp(I.CONCRETO, 0.72)
		)
	end
	-- guia amarela na beira, com falhas
	for i = 0, 39 do
		if s:NextNumber() < 0.85 then
			local x = -M + i * 10
			g:caixa(
				"Guia",
				x + 0.3,
				x + 9.7,
				0.05,
				0.9,
				Porto.CAIS - 1.1,
				Porto.CAIS - 0.2,
				if i % 2 == 0 then N.AMARELO else I.ESCURO
			)
		end
	end
	-- trilhos dos guindastes, rentes ao chão
	local meio = Porto.CAIS - 6 - N.TRILHOS
	for _, z in { meio - N.TRILHOS, meio + N.TRILHOS } do
		g:enfeite("Canaleta", -M + 6, M - 6, 0.05, 0.08, z - 0.9, z + 0.9, I.ESCURO)
		g:enfeite("Trilho", -M + 6, M - 6, 0.08, 0.28, z - 0.25, z + 0.25, I.ESCURO:Lerp(N.FERRUGEM, 0.4))
	end
	-- rua de dentro
	for i = 0, 24 do
		local x = -M + 6 + i * 16
		PatioPecas.linha(g, x, x + 8, 68.8, 69.2, World.quartzo)
	end
	for _, z in { Porto.PISTA[1], Porto.PISTA[2] } do
		PatioPecas.linha(g, -M + 4, 98, z - 0.15, z + 0.15, N.AMARELO)
	end
	-- remendos, manchas de óleo, poças e marcas de pneu
	for _ = 1, 22 do
		local x, z = s:NextNumber(-M + 10, M - 14), s:NextNumber(54, 194)
		local tom = World.cinza:Lerp(World.preto, s:NextNumber(0.25, 0.5))
		if s:NextNumber() < 0.5 then
			g:coluna("Mancha", x, z, 0.05, 0.075, s:NextNumber(1.5, 4.5), tom, false)
		else
			em(g, x, 0, z, s:NextNumber(-20, 20)):enfeite("Remendo", -4, 4, 0.03, 0.07, -2.4, 2.6, tom)
		end
	end
	for _, q in { { -70, 172 }, { 6, 164 }, { 88, 178 }, { -150, 66 }, { 96, 118 } } do
		local a = g:coluna("Poca", q[1], q[2], 0.05, 0.085, 6, World.vidroEscuro:Lerp(World.cinza, 0.5), false)
		a.Material = Enum.Material.Glass
		a.Transparency = 0.45
		local b =
			g:coluna("Poca", q[1] + 2.4, q[2] + 1.2, 0.05, 0.084, 4, World.vidroEscuro:Lerp(World.cinza, 0.5), false)
		b.Material = Enum.Material.Glass
		b.Transparency = 0.45
	end
	for _, q in { { -62, 88, 34, 6 }, { 86, 70, 40, -14 }, { -110, 164, 46, 88 }, { 20, 160, 38, 94 } } do
		for _, d in { -2.8, 2.8 } do
			em(g, q[1], 0, q[2], q[4]):enfeite(
				"MarcaDePneu",
				d - 0.5,
				d + 0.5,
				0.05,
				0.07,
				-q[3] / 2,
				q[3] / 2,
				I.ESCURO
			)
		end
	end
end

local function cais(o: Kit.Obra)
	local g = o:grupo("Cais")
	for i = 0, 16 do
		local x = -M + 14 + i * 23.2
		if x < -190 or (x > -160 and x < -112) then
			continue -- a rampa do flutuante
		end
		N.cabeco(em(g, x, 0.05, Porto.CAIS - 2.6), i % 4 == 2)
	end
	for i = 0, 17 do
		local x = -106 + i * 17.6
		N.defensa(em(g, x, 0, Porto.CAIS))
		if i % 6 == 3 then
			-- escada de marinheiro até a água
			local t = Instance.new("TrussPart")
			t.Name = "EscadaDeMao"
			t.Anchored = true
			t.Size = Vector3.new(2, 18, 2)
			t.CFrame = g.cf * CFrame.new(x + 8.8, -8.4, Porto.CAIS + 1)
			t.Color = N.AMARELO
			t.Material = Mat.built
			t.Parent = g.pai
		end
	end
	g:ponto("atracacao", -24, 3, Porto.CAIS - 7, 180):SetAttribute("numero", 1)
	g:ponto("atracacao", 124, 3, Porto.CAIS - 7, 180):SetAttribute("numero", 2)
	local z = Porto.CAIS - 6 - N.TRILHOS
	N.guindaste(em(g, Porto.GUINDASTES[1], 0.05, z), false, N.CORES[2])
	N.guindaste(em(g, Porto.GUINDASTES[2], 0.05, z), true)
	for i, x in Porto.GUINDASTES do
		g:ponto("guindaste", x + 14, 3, z - 6, 0):SetAttribute("numero", i)
	end
	N.carreta(em(g, Porto.GUINDASTES[1] + 4, 0.05, z - 2, 90), World.quartzo:Lerp(World.pedra, 0.3))
	-- cordas, paletes e boias de carga na beira
	local s = Random.new(8)
	for _, q in { { 6, 160 }, { 96, 192 }, { 150, 162 } } do
		for i = 0, 4 do
			L.palete(em(g, q[1], 0.05 + i * 0.5, q[2], i * 5))
		end
		L.pneu(em(g, q[1] + 6, 0.2, q[2] + 1))
		L.pneu(em(g, q[1] + 6.3, 0.95, q[2] + 0.8, 40))
	end
	for _ = 1, 9 do
		L.miudo(em(g, s:NextNumber(-180, 190), 0.05, s:NextNumber(158, 168)), s)
	end
end

-- Flutuante para barco pequeno, com a rampa presa no cais.
local function flutuante(o: Kit.Obra)
	local g = o:grupo("Flutuante")
	local z = Porto.CAIS
	g:caixa("Patamar", -130, -121, -0.7, 0.05, z, z + 5.4, I.ACO, Enum.Material.DiamondPlate)
	I.viga(g, "Rampa", Vector3.new(-129.6, -0.2, z + 2.7), Vector3.new(-155, FLUTUA - 0.2, z + 2.7), 5, 0.4, I.ACO)
	for _, d in { 0.3, 5.1 } do
		local de = if d < 1 then -129.6 else -121
		for _, y in { 1.8, 3.4 } do
			if d > 1 then
				g:barra("Corrimao", Vector3.new(de, y, z + d), Vector3.new(-129.6, y, z + d), 0.22, 0.22, N.AMARELO)
			end
			g:barra(
				"Corrimao",
				Vector3.new(-129.6, y, z + d),
				Vector3.new(-155, FLUTUA + y, z + d),
				0.22,
				0.22,
				N.AMARELO
			)
		end
		for i = 0, 4 do
			local t = i / 4
			local x, y = -129.6 - 25.4 * t, FLUTUA * t
			g:barra("Balaustre", Vector3.new(x, y, z + d), Vector3.new(x, y + 3.4, z + d), 0.2, 0.2, N.AMARELO)
		end
	end
	for _, y in { 1.8, 3.4 } do
		g:barra("Corrimao", Vector3.new(-121, y, z), Vector3.new(-121, y, z + 5.1), 0.22, 0.22, N.AMARELO)
	end
	g:caixa(
		"Flutuante",
		-192,
		-152,
		FLUTUA - 0.6,
		FLUTUA,
		z + 0.6,
		z + 13,
		World.abeto:Lerp(World.cinza, 0.35),
		Mat.boardwalk
	)
	g:caixa("Borda", -192.3, -151.7, FLUTUA - 1.6, FLUTUA - 0.2, z + 12.8, z + 13.5, N.BORRACHA)
	for _, x in { -188, -172, -156 } do
		g:coluna("Boia", x, z + 6.8, FLUTUA - 2.6, FLUTUA - 0.6, 5, World.pedra, false)
	end
	for _, x in { -192.8, -151.2 } do
		g:coluna("Estaca", x, z + 10, -40, 3, 1.8, N.FERRUGEM)
	end
	for i, x in { -182, -164 } do
		N.cabeco(em(g, x, FLUTUA, z + 11.2), i == 1)
		g:ponto("atracadouro", x + 4, FLUTUA + 3, z + 8, 180):SetAttribute("numero", i)
	end
	N.caixote(em(g, -188, FLUTUA, z + 4), 4, 3, 4, Random.new(3))
end

local function molhe(o: Kit.Obra)
	local g = o:grupo("Molhe")
	local y = -6
	g:caixa("Caminho", MOLHE[1], MOLHE[2], -46, y, 182, MOLHE[3], I.CONCRETO, Enum.Material.Concrete)
	-- escada do pátio até ele
	em(g, 0, 0, 189, 90):lance(-3, 3, -M + 0.2, -M - 10, 0, y, y - 1, I.CONCRETO)
	local s = Random.new(66)
	for i = 0, 11 do
		local z = 186 + i * 6.8
		for _, x in { MOLHE[1] - 4, MOLHE[2] + 4 } do
			if x > MOLHE[2] and z < 206 then
				continue
			end
			local t = s:NextNumber(8, 12)
			E.rocha(em(g, x + s:NextNumber(-1.5, 1.5), y - 6.4 + s:NextNumber(-1, 1.4), z, s:NextNumber(0, 90)), t, i)
			E.rocha(em(g, x + (if x < MOLHE[2] then -6 else 6), y - 11, z + 3), 13, i + 1)
		end
	end
	for i = -2, 2 do
		E.rocha(em(g, (MOLHE[1] + MOLHE[2]) / 2 + i * 5, y - 7, MOLHE[3] + 4), 11, i + 5)
	end
	N.farolete(em(g, (MOLHE[1] + MOLHE[2]) / 2, y, MOLHE[3] - 6))
	g:ponto("mirante", (MOLHE[1] + MOLHE[2]) / 2, y + 3, MOLHE[3] - 14, 180)
end

---------------------------------------------------------------------------------------------
-- Pátio

local function conteineres(o: Kit.Obra)
	local s = Random.new(1192)
	for b, x0 in Porto.BLOCOS do
		local g = o:grupo("Bloco" .. b)
		local alturas: { { number } } = {}
		for i = 1, 5 do
			alturas[i] = {}
			for k = 1, 3 do
				-- mais altos no meio; de vez em quando uma vaga vazia
				local h = s:NextInteger(1, if i == 3 then 4 else 3)
				alturas[i][k] = if s:NextNumber() < 0.14 then 0 else math.min(h, 3)
			end
		end
		for i = 1, 5 do
			for k = 1, 3 do
				local x = x0 + (i - 0.5) * PASSO_X
				local z = BLOCO[1] + (k - 0.5) * PASSO_Z
				local h = alturas[i][k]
				for y = 0, h - 1 do
					local menos = i == 1 or alturas[i - 1][k] <= y
					local mais = i == 5 or alturas[i + 1][k] <= y
					local giro = if s:NextNumber() < 0.5 then 180 else 0
					if giro == 180 then
						menos, mais = mais, menos
					end
					N.conteiner(
						em(g, x + s:NextNumber(-0.12, 0.12), 0.03 + y * 8.4, z + s:NextNumber(-0.2, 0.2), giro),
						N.CORES[s:NextInteger(1, #N.CORES)]:Lerp(World.cinza, s:NextNumber(0, 0.15)),
						menos,
						mais
					)
				end
			end
		end
		-- vagas pintadas e o número do bloco
		for i = 0, 5 do
			PatioPecas.linha(g, x0 + i * PASSO_X - 0.12, x0 + i * PASSO_X + 0.12, BLOCO[1], BLOCO[2], World.quartzo)
		end
		for k = 0, 3 do
			local z = BLOCO[1] + k * PASSO_Z
			PatioPecas.linha(g, x0, x0 + PASSO_X * 5, z - 0.12, z + 0.12, World.quartzo)
		end
		I.numero(g, string.char(64 + b), x0 + PASSO_X * 2.5, BLOCO[1] - 3.4, 5, World.quartzo)
		g:ponto("bloco_de_conteineres", x0 + PASSO_X * 2.5, 3, BLOCO[1] - 4, 180):SetAttribute("numero", b)
	end
	-- o pórtico por cima do bloco C, a empilhadeira e a carreta esperando
	N.portico(em(o, Porto.BLOCOS[3] + PASSO_X * 2.5, 0.03, 128), PASSO_X * 2.5 + 5, 40, N.CORES[5])
	N.empilhadeira(em(o, 80, 0.03, 128, -12), N.CORES[1])
	N.carreta(em(o, -134, 0.03, 116), World.azul:Lerp(World.cinza, 0.5), N.CORES[4])
end

-- Galpão aberto da carga solta: bobinas, tubos, toras e big bags.
local function galpaoAberto(o: Kit.Obra)
	local g = o:grupo("GalpaoAberto")
	local x0, x1, z0, z1, h = -192, -114, 16, 52, 18
	g:caixa("Piso", x0, x1, -1.2, 0.12, z0, z1, CONCRETO, Enum.Material.Concrete)
	for i = 0, 4 do
		local x = x0 + 2 + i * (x1 - x0 - 4) / 4
		for _, z in { z0 + 2, z1 - 2 } do
			g:caixa("Sapata", x - 1.2, x + 1.2, 0, 2, z - 1.2, z + 1.2, I.CONCRETO)
			g:caixa("Pilar", x - 0.55, x + 0.55, 2, h, z - 0.55, z + 0.55, N.GUINDASTE)
			g:enfeite("Ferrugem", x - 0.6, x + 0.6, 2, 3.4, z - 0.6, z + 0.6, N.FERRUGEM)
		end
		I.viga(g, "Viga", Vector3.new(x, h + 3.4, z0 - 1), Vector3.new(x, h + 0.4, z1 + 2), 0.7, 1.2, N.GUINDASTE)
	end
	Pecas.viga(
		g.pai,
		"Telhado",
		g.cf * Vector3.new((x0 + x1) / 2, h + 4.4, z0 - 2.6),
		g.cf * Vector3.new((x0 + x1) / 2, h + 1.1, z1 + 3.6),
		x1 - x0 + 5,
		0.5,
		World.cinza:Lerp(N.FERRUGEM, 0.35),
		Mat.built,
		true
	)
	for i = 0, 15 do
		local x = x0 - 2 + i * 5.45
		g:barra("Nervura", Vector3.new(x, h + 4.8, z0 - 2.6), Vector3.new(x, h + 1.5, z1 + 3.6), 0.35, 0.3, World.cinza)
	end
	local s = Random.new(21)
	for i = 0, 5 do
		N.bobina(em(g, -186 + i * 6.4, 0.12, 24 + (i % 2) * 0.6), 5.4, 5.6)
		if i % 2 == 0 then
			N.bobina(em(g, -186 + i * 6.4, 0.12, 33), 5.4, 5.6)
		end
	end
	N.tubos(em(g, -142, 0.12, 30), 20, 5, 1.8)
	N.tubos(em(g, -128, 0.12, 30), 20, 4, 2.4)
	for i = 0, 3 do
		Q.carga(em(g, -186 + i * 5, 0.12, 44, i * 4), "saco", 3.4, i)
	end
	N.caixote(em(g, -158, 0.12, 43, 6), 8, 7, 6, s)
	g:ponto("carga_solta", -150, 3, 46, 0)
	for _, x in { -173, -133 } do
		local l = g:enfeite("Lampada", x - 2, x + 2, h - 0.3, h, 33.4, 34.6, World.quartzo)
		PatioPecas.luz(l, 36, 0.6)
	end
	PatioPecas.noite(g)
end

local function portaria(o: Kit.Obra)
	local g = o:grupo("Portaria")
	local a, b = Porto.ENTRA, Porto.SAI
	for _, x in { a, b } do
		PatioPecas.asfalto(g, x - 8, x + 8, -0.5, 12.2)
		PatioPecas.entrada(em(g, x, 0, 0), 8, 12)
	end
	-- ilha com a guarita e a cobertura das duas faixas
	local meio = (a + b) / 2
	g:caixa("Ilha", meio - 4, meio + 4, -0.6, 0.6, 6, 34, I.CONCRETO)
	g:caixa("Calcada", meio - 4.2, meio + 4.2, -1.4, 0.02, -3.6, 6, World.cinzaClaro, Mat.sidewalk)
	I.guarita(em(g, meio, 0.6, 20), World.cinza:Lerp(World.preto, 0.3))
	for _, x in { a - 9.4, meio, b + 9.4 } do
		for _, z in { 12, 28 } do
			g:caixa("Pilar", x - 0.7, x + 0.7, 0, 17, z - 0.7, z + 0.7, N.GUINDASTE)
			g:enfeite("Faixa", x - 0.76, x + 0.76, 0.6, 3, z - 0.76, z + 0.76, N.AMARELO)
		end
	end
	g:caixa("Cobertura", a - 12, b + 12, 17, 18.6, 8.6, 31.4, World.cinza:Lerp(World.preto, 0.3))
	g:letreiroGrande("PORTO", meio, 21, 9.4, 24, 5, World.cinza:Lerp(World.preto, 0.3), World.quartzo)
	for _, x in { a, b } do
		local l = g:enfeite("Lampada", x - 3, x + 3, 16.7, 17, 19, 20.4, World.quartzo)
		PatioPecas.luz(l, 30, 0.8)
	end
	PatioPecas.noite(g)
	DelegaciaMoveis.cancela(em(g, a - 8.2, 0.03, 24), 14)
	DelegaciaMoveis.cancela(em(g, b + 8.2, 0.03, 16, 180), 14)
	g:ponto("portaria_do_porto", meio - 5.4, 3, 20, -90)
	-- balança na entrada e raio-X de contêiner na saída
	g:caixa("Balanca", a - 6.5, a + 6.5, -0.4, 0.1, 33, 55, I.ACO, Enum.Material.DiamondPlate)
	for _, x in { a - 7, a + 7 } do
		g:caixa("GuiaDaBalanca", x - 0.35, x + 0.35, 0, 0.9, 33, 55, N.AMARELO)
	end
	g:caixa("Totem", a - 9.4, a - 8.4, 0, 7, 42, 45, World.cinza)
	g:enfeite("Visor", a - 8.4, a - 8.3, 4.6, 6.2, 42.3, 44.7, World.verde:Lerp(World.preto, 0.3), Mat.light)
	g:ponto("balanca_de_caminhao", a, 3, 44, 180)
	for _, s in { -1, 1 } do
		g:caixa("RaioX", b + s * 8.6 - 1.4, b + s * 8.6 + 1.4, 0, 16, 38, 50, World.quartzo:Lerp(World.pedra, 0.35))
		g:enfeite("Aviso", b + s * 7.2 - 0.06, b + s * 7.2 + 0.06, 3, 13, 42, 46, N.AMARELO)
	end
	g:caixa("RaioX", b - 10, b + 10, 16, 18.4, 38, 50, World.quartzo:Lerp(World.pedra, 0.35))
	g:enfeite("Faixa", b - 10.06, b + 10.06, 16.4, 17.2, 37.9, 50.1, World.cinza)
	g:ponto("raio_x_de_carga", b, 3, 53, 0)
	for i, x in Porto.VAGAS do
		I.vaga(em(g, x, 0, 50, 180), 6.2, 33, World.quartzo)
		g:ponto("vaga_de_caminhao", x, 3, 36, 180):SetAttribute("numero", i)
	end
end

local function cercas(o: Kit.Obra)
	local g = o:grupo("Cercas")
	local s = Random.new(31)
	local a, b = Porto.ENTRA - 10.4, Porto.SAI + 10.4
	local x0, x1 = D.SEDE[1] - 0.5, D.SEDE[2] + 0.5
	for _, q in { { -M + 0.6, a }, { b, x0 }, { x1, M - 0.6 } } do
		I.alambrado(g, Vector3.new(q[1], 0, 11), Vector3.new(q[2], 0, 11), 9)
	end
	I.alambrado(g, Vector3.new(-M + 0.6, 0, 11), Vector3.new(-M + 0.6, 0, 185), 9)
	I.alambrado(g, Vector3.new(M - 0.6, 0, 11), Vector3.new(M - 0.6, 0, Porto.CAIS - 4), 9)
	-- faixa verde na rua, malcuidada
	for _, q in { { -M, a - 1 }, { b + 1, 33 }, { 57, M } } do
		g:caixa("Meio-fio", q[1], q[2], -1, 0.2, -3.6, -3, World.cinzaClaro)
		g:enfeite(
			"Gramado",
			q[1],
			q[2],
			-1,
			0.3,
			-3,
			if q[1] == 57 then 9 else 11,
			World.folha:Lerp(World.betula, 0.2),
			Enum.Material.Grass
		)
		for x = q[1] + 5, q[2] - 5, 11 do
			local px, pz = x + s:NextNumber(-3, 3), s:NextNumber(1, 6)
			local c = em(g, px, 0.2, pz, s:NextNumber(0, 90))
			local sorte = s:NextNumber()
			if sorte < 0.34 then
				MataPecas.arvore(c, s:NextNumber(12, 16), s:NextNumber(7, 9), s)
			elseif sorte < 0.62 then
				MataPecas.capim(c, s:NextNumber(1.6, 2.6), s)
			elseif sorte < 0.86 then
				MataPecas.arbusto(c, s:NextNumber(1.4, 2.2), s)
			end
		end
	end
	-- mato que nasce no pé da cerca e lixo no canto
	for _ = 1, 26 do
		local lado = s:NextInteger(1, 2)
		local x = if lado == 1 then -M + 2.4 else M - 2.4
		MataPecas.capim(em(g, x, 0, s:NextNumber(14, 180)), s:NextNumber(1.2, 2.4), s)
	end
	for _, q in { { -194, 60 }, { 196, 118 }, { 98, 22 } } do
		local c = em(g, q[1], 0.05, q[2])
		L.tambor(c, false)
		L.tambor(em(c, 1.9, 0, 1.4), false)
		L.saco(em(c, -0.6, 0, 3.2), s)
		L.papelao(em(c, 1.6, 0, 4.4, 30), s)
	end
	L.entulho(em(g, 150, 0, 116), 4, s)
end

local function luzes(o: Kit.Obra)
	for _, q in { { -134, 82 }, { -66, 152 }, { 2, 82 }, { 92, 152 }, { -194, 152 }, { 194, 152 }, { 92, 16 } } do
		N.torreDeLuz(em(o, q[1], 0.03, q[2]), 38)
	end
end

function Porto.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -Porto.FUNDO / 2))
	chao(o)
	cais(o)
	flutuante(o)
	molhe(o)
	conteineres(o)
	galpaoAberto(o)
	portaria(o)
	cercas(o)
	luzes(o)
	D.sede(o)
	D.armazem(o)
end

-- Lugares a que se chega a pé (para o teste).
function Porto.alvos(): { [string]: Vector3 }
	return {
		recepcao = Vector3.new(45, 0.4, 24),
		alfandega = Vector3.new(20, 0.4, 24.4),
		despachantes = Vector3.new(69, 0.4, 14.6),
		vestiario = Vector3.new(22, 0.4, 45),
		controle_do_porto = Vector3.new(29, 14, 38),
		diretoria = Vector3.new(29, 14, 13),
		sala_de_reuniao = Vector3.new(75, 14, 27),
		saida_para_o_patio = Vector3.new(45, 0.03, 56),
		patio = Vector3.new(-100, 0.03, 70),
		entre_os_blocos = Vector3.new(-66, 0.03, 120),
		cais_oeste = Vector3.new(-40, 0.05, 190),
		cais_leste = Vector3.new(180, 0.05, 190),
		flutuante = Vector3.new(-170, FLUTUA, 208),
		ponta_do_molhe = Vector3.new(-207, -6, 249),
		carga_solta = Vector3.new(-150, 0.12, 45),
		armazem = Vector3.new(125, 0.1, 74),
		sala_do_conferente = Vector3.new(183, 0.1, 40),
		portaria = Vector3.new(-56, 0.03, 20),
	}
end

return Porto
