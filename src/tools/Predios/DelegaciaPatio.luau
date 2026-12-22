--!strict
-- O lado de fora da Delegacia (VOX-29): praça com as bandeiras na frente (Rua do Sul),
-- estacionamento do público e gramado a oeste (Avenida Central), entrada e pátio das
-- viaturas a leste e nos fundos, e o pátio murado dos presos no canto noroeste.
-- Coordenadas da obra da Delegacia (ver Delegacia.luau); o chão fica em y = 0.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local D = require(script.Parent.DelegaciaMoveis)
local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local AZUL = D.AZUL
local FLORES = { World.azulClaro, World.branco, World.amarelo }

local Patio = {}

-- Área entre o lote e a Avenida Central: x0, x1, z0, z1.
Patio.ALEM = { -97, -75, -64, 60 }

local em = P.em
local PISO = 1
local CONCRETO = World.cinzaClaro

local gramado, cerca, asfalto = PatioPecas.gramado, PatioPecas.cerca, PatioPecas.asfalto
local linha, entrada = PatioPecas.linha, PatioPecas.entrada

-- Rampa do piso do prédio até o chão; `graus` 0: desce para -Z.
local function rampa(o: Kit.Obra, x: number, z: number, graus: number, largura: number, comprimento: number)
	Pecas.cunha(
		o.pai,
		"Rampa",
		Vector3.new(largura, PISO, comprimento),
		o.cf * CFrame.new(x, PISO / 2 + 0.01, z) * CFrame.Angles(0, math.rad(graus), 0),
		World.quartzo,
		Mat.sidewalk,
		true
	)
end

local function frente(o: Kit.Obra)
	o:caixa("Caminho", -7, 7, -1, 0.1, -60, -34, World.quartzo, Mat.sidewalk)
	o:caixa("Calcada", -51, 46, -1, 0.1, -34, -26.5, CONCRETO, Mat.sidewalk)
	o:caixa("Patamar", -16.4, 16.4, -1, PISO, -30.6, -26.5, World.quartzo, Mat.sidewalk)
	rampa(o, 0, -32.3, 0, 32.8, 3.4)
	-- cobertura da entrada
	local c = o:grupo("Entrada")
	c:caixa("Cobertura", -16.6, 16.6, 11.6, 12.6, -38, -26.5, World.branco)
	c:enfeite("Friso", -16.8, 16.8, 11.4, 12.8, -38.3, -38, AZUL)
	for _, s in { -1, 1 } do
		c:caixa("Pilar", s * 14.6 - 0.6, s * 14.6 + 0.6, 0, 11.6, -37.4, -36.2, World.quartzo)
	end
	local g = c:grupo("LuzDaEntrada")
	for _, x in { -9, 0, 9 } do
		PatioPecas.luz(g:enfeite("Lampada", x - 1.6, x + 1.6, 11.45, 11.6, -32.6, -31.9, World.branco), 18, 0.3)
	end
	PatioPecas.noite(g)
	-- balizadores: carro não chega à porta
	for i = -2, 2 do
		o:coluna("Balizador", i * 3, -57.6, 0, 2.6, 0.9, AZUL)
		o:coluna("Balizador", i * 3, -57.6, 1.9, 2.3, 0.96, World.branco, false)
	end
	-- gramados
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 7.4, 45.6)
		gramado(o, a, b, -59.6, -34.4)
		a, b = P.lados(s, 9, 44)
		cerca(o, a, b, -59, -57.8)
		Moveis.canteiro(em(o, s * 26, 0.3, -37), 22, 2.8, FLORES)
		Moveis.arvore(em(o, s * 41, 0.3, -48, 60), 13, 7)
		Moveis.poste(em(o, s * 8.8, 0.3, -53.6), 10)
		Moveis.poste(em(o, s * 8.8, 0.3, -41), 10)
		Moveis.bancoDePraca(em(o, s * 9, 0.3, -47.4, s * 90))
	end
	-- bandeiras à direita de quem chega, placa à esquerda
	for i, b in { { World.verde, World.amarelo }, { AZUL, World.latao }, { World.branco, World.vermelho } } do
		D.mastro(em(o, 14 + i * 5.6, 0.3, -49), if i == 1 then 25 else 21, b[1], b[2])
	end
	local m = em(o, -25, 0.3, -50)
	m:caixa("Muro", -11, 11, 0, 6, -0.8, 0.8, World.quartzo)
	m:caixa("Base", -11.6, 11.6, 0, 0.8, -1.4, 1.4, World.cinza)
	m:enfeite("Friso", -11.3, 11.3, 6, 6.4, -1, 1, AZUL)
	D.escudo(em(m, -8.2, 0, -0.8), 3.6, 4)
	m:letreiro("DELEGACIA", 2.4, 4.4, -0.7, 15, 2, World.quartzo, AZUL)
	m:letreiro("Polícia de Voxel Life  •  ligue 190", 2.4, 2.4, -0.7, 15, 1.1, World.quartzo, World.cinza)
end

local function publico(o: Kit.Obra)
	asfalto(o, -79, -66, -60, 29)
	asfalto(o, -66, -51, -37, 25)
	entrada(em(o, -72.5, 0, -60), 6.5, 12)
	o:caixa("Calcada", -51, -46.5, -1, 0.1, -26.5, 29, CONCRETO, Mat.sidewalk)
	for i = 0, 6 do
		local z = -36 + i * 10
		linha(o, -65.6, -51.6, z - 0.2, z + 0.2)
		if i < 6 then
			local reservada = i == 0
			if reservada then
				linha(o, -65.4, -51.8, z + 0.6, z + 9.4, World.azulClaro)
				linha(o, -60, -57, z + 3.6, z + 6.4, World.branco)
			end
			o:caixa("Batente", -52.6, -51.9, 0, 0.5, z + 2, z + 8, World.amarelo)
			o:ponto(if reservada then "vaga_reservada" else "vaga", -58.6, 1, z + 5, -90)
		end
	end
	for _, z in { -44, -14, 14 } do
		linha(o, -72.7, -72.3, z - 3, z + 3)
	end
	-- canteiro da esquina com a placa
	gramado(o, -65.6, -51.2, -59.6, -37.4)
	cerca(o, -65, -52, -59, -57.8)
	Moveis.arvore(em(o, -57, 0.3, -45, 20), 14, 8)
	local p = em(o, -62.6, 0.3, -53)
	p:caixa("Totem", -2, 2, 0, 8, -0.3, 0.3, World.azul)
	p:letreiro("P", 0, 5.8, -0.3, 3.4, 3.4, World.azul, World.branco)
	p:letreiro("Delegacia", 0, 2.8, -0.3, 3.6, 1.4, World.azul, World.branco)
	gramado(o, -66, -51.2, 25.2, 30)
	Moveis.poste(em(o, -58.6, 0.3, 27.4), 11)
	for _, z in { -20, 6 } do
		Moveis.poste(em(o, -48.4, 0.1, z), 11)
	end

	-- gramado até a avenida, em degraus que seguem a curva
	local faixas =
		{ { -96.5, -79.2, -63.8, 0 }, { -93, -79.2, 0, 20 }, { -88.6, -79.2, 20, 31 }, { -81.4, -75.4, 38, 60 } }
	for _, f in faixas do
		gramado(o, f[1], f[2], f[3], f[4])
	end
	gramado(o, -87.4, -75.4, 31, 38)
	cerca(o, -80.8, -79.6, -58, 29)
	for i, a in { { -89, -56 }, { -87, -40 }, { -91, -24 }, { -86, -8 }, { -88, 8 }, { -84.6, 25 } } do
		Moveis.arvore(em(o, a[1], 0.3, a[2], i * 43), 13 + i % 3 * 2, 8)
	end
	Moveis.canteiro(em(o, -91, 0.3, -48), 6, 6, FLORES)
	Moveis.canteiro(em(o, -91, 0.3, -14), 6, 6, FLORES)
	Moveis.poste(em(o, -92.6, 0.3, -34), 11)
end

local function viaturas(o: Kit.Obra)
	-- entrada com guarita e cancela
	asfalto(o, 60, 74, -60, -44)
	asfalto(o, 46.5, 74, -44, 31)
	asfalto(o, -12.6, 74, 31, 60)
	entrada(em(o, 67, 0, -60), 7, 12)
	gramado(o, 46, 59.6, -59.6, -44.4)
	cerca(o, 46.6, 59, -59, -57.8)
	D.guarita(em(o, 56, 0.3, -48.6))
	D.cancela(em(o, 59.9, 0.05, -52.6), 13)
	em(o, 51, 0.3, -56.6):letreiro("SÓ VIATURAS", 0, 3.6, 0, 7.6, 1.6, World.vermelho, World.branco)
	for _, x in { 48, 54 } do
		o:enfeite("Suporte", x - 0.12, x + 0.12, 0.3, 3, -56.7, -56.4, World.cinza)
	end
	o:caixa("Meio-fio", 74, 75, -1, 0.3, -59.6, 60, CONCRETO, Mat.sidewalk)
	cerca(o, 74.1, 74.9, -58, 59.4)
	-- rampas dos portões da garagem e da porta de serviço
	rampa(o, 48.5, 13.4, -90, 31.4, 4)
	o:caixa("Patamar", 22, 28.4, -1, PISO, 30.5, 33.4, World.quartzo, Mat.sidewalk)
	rampa(o, 25.2, 35.1, 180, 6.4, 3.4)
	-- setas da pista
	for _, z in { -34, -12 } do
		linha(o, 66.8, 67.2, z - 4, z)
		local s = em(o, 67, 0, z)
		s:barra("Seta", Vector3.new(0, 0.05, 0.3), Vector3.new(1.4, 0.05, -1.6), 0.4, 0.05, World.branco)
		s:barra("Seta", Vector3.new(0, 0.05, 0.3), Vector3.new(-1.4, 0.05, -1.6), 0.4, 0.05, World.branco)
	end
	-- vagas dos fundos, de ré para o muro
	for i = 0, 7 do
		local x = -8 + i * 10
		linha(o, x - 0.2, x + 0.2, 43, 59, World.amarelo)
		if i == 7 then
			break
		end
		o:caixa("Batente", x + 2, x + 8, 0, 0.5, 57.4, 58, World.branco)
		if i == 1 or i == 2 or i == 5 then
			D.viatura(em(o, x + 5, 0.03, 49.4))
		elseif i == 0 then
			for k = 0, 2 do
				D.moto(em(o, x + 2 + k * 3, 0.03, 53.4))
			end
		end
		o:ponto("vaga_de_viatura", x + 5, 1, 50, 0)
	end
	o:caixa("Muro", -12.6, 75, -1, 7, 59.2, 60, World.quartzo)
	o:enfeite("Friso", -12.6, 75.1, 7, 7.4, 59, 60.2, AZUL)
	for _, p in { { 34, 58.4 }, { 70, 58.4 }, { 72.6, 20 }, { 72.6, -20 } } do
		Moveis.poste(em(o, p[1], 0.03, p[2]), 12)
	end
end

local function presos(o: Kit.Obra)
	o:caixa("Piso", -74.6, -13.4, -1, 0.06, 30.5, 59.4, CONCRETO, Mat.sidewalk)
	-- muros altos com arame em cima
	local ALTO = 12
	local function muro(x0: number, x1: number, z0: number, z1: number)
		o:caixa("Muro", x0, x1, -1, ALTO, z0, z1, World.quartzo)
		o:enfeite("Friso", x0 - 0.1, x1 + 0.1, ALTO - 1.6, ALTO - 1, z0 - 0.1, z1 + 0.1, AZUL)
		-- arame: três fios nas hastes
		local emX = x1 - x0 > z1 - z0
		local n = math.max(1, math.floor(math.max(x1 - x0, z1 - z0) / 6))
		local mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
		for k = 1, 3 do
			local y = ALTO + k * 0.6
			if emX then
				o:enfeite("Arame", x0, x1, y, y + 0.08, mz - 0.04, mz + 0.04, World.cinza)
			else
				o:enfeite("Arame", mx - 0.04, mx + 0.04, y, y + 0.08, z0, z1, World.cinza)
			end
		end
		for i = 0, n do
			local x = if emX then x0 + 0.2 + (x1 - x0 - 0.4) * i / n else mx
			local z = if emX then mz else z0 + 0.2 + (z1 - z0 - 0.4) * i / n
			o:enfeite("Haste", x - 0.1, x + 0.1, ALTO, ALTO + 2, z - 0.1, z + 0.1, World.cinza)
		end
	end
	muro(-75.2, -46.5, 30.2, 31)
	muro(-75.2, -74.4, 31, 60)
	muro(-74.4, -12.6, 59.2, 60)
	muro(-13.4, -12.6, 30.5, 59.2)
	-- saída das celas
	o:caixa("Patamar", -46.4, -39, -1, PISO, 30.5, 34, World.quartzo, Mat.sidewalk)
	rampa(o, -42.7, 35.7, 180, 7.4, 3.4)
	o:ponto("banho_de_sol", -42.6, 3, 42, 0)
	-- meia quadra de basquete
	o:enfeite("Quadra", -73.6, -48, 0.06, 0.1, 38, 57, World.terracota)
	local function risco(x0: number, x1: number, z0: number, z1: number)
		o:enfeite("Linha", x0, x1, 0.1, 0.14, z0, z1, World.branco)
	end
	risco(-73.6, -48, 38, 38.3)
	risco(-73.6, -48, 56.7, 57)
	risco(-48.3, -48, 38.3, 56.7)
	risco(-73.6, -61.6, 43.4, 43.7)
	risco(-73.6, -61.6, 51.3, 51.6)
	risco(-61.9, -61.6, 43.7, 51.3)
	D.cesta(em(o, -74.4, 0, 47.5, -90))
	o:ponto("basquete", -60, 3, 47.5, 90)
	-- barras, bancos e mesa
	local b = em(o, -30, 0, 51)
	for i = 0, 3 do
		b:caixa("Barra", -6.15 + i * 4, -5.85 + i * 4, 0, 7.6 - i, -0.15, 0.15, World.cinza)
		if i < 3 then
			b:enfeite("Barra", -6 + i * 4, -2 + i * 4, 6.3 - i, 6.5 - i, -0.1, 0.1, World.cinzaClaro)
		end
	end
	b:ponto("musculacao", 0, 3, -3.4, 180)
	D.refeitorio(em(o, -26, 0, 40), 8)
	D.bancoLongo(em(o, -20, 0, 56), 8)
	D.bancoLongo(em(o, -37, 0, 57), 8)
	-- refletores
	for _, p in { { -72.6, 33, 135 }, { -15.4, 57.4, -45 } } do
		local g = em(o, p[1], 0, p[2], p[3]):grupo("Refletor")
		g:coluna("Haste", 0, 0, 0, 17, 0.6, World.cinza)
		local l = g:enfeite("Lampada", -1.8, 1.8, 16.6, 18.2, -0.9, -0.3, World.branco)
		PatioPecas.luz(l, 40, 0.8)
		PatioPecas.noite(g)
	end
end

function Patio.construir(o: Kit.Obra)
	-- base de concreto debaixo de tudo, menos do prédio (tem subsolo)
	o:laje("Calcamento", -75, 75, -64, 60, -3, -0.7, CONCRETO, { { -46.5, 46.5, -26.5, 30.5 } }, Mat.sidewalk)
	for _, f in { { -101, -64, 0 }, { -99, 0, 20 }, { -95, 20, 38 }, { -90, 38, 60 } } do
		o:caixa("Calcamento", f[1], -75, -3, -0.04, f[2], f[3], CONCRETO, Mat.sidewalk)
	end
	-- faixa até a calçada da rua
	o:caixa("Calcada", -79, 75, -3, -0.03, -64.2, -59.6, CONCRETO, Mat.sidewalk)
	frente(o:grupo("Frente"))
	publico(o:grupo("Publico"))
	viaturas(o:grupo("Viaturas"))
	presos(o:grupo("Presos"))
end

return Patio
