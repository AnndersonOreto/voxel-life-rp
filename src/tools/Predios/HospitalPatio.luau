--!strict
-- O lado de fora do Hospital (VOX-29): embarque coberto e jardim na frente, pátio das
-- ambulâncias a oeste (Rua Leste), jardim de descanso a leste e estacionamento nos fundos.
-- Coordenadas da obra do Hospital (ver Hospital.luau); o chão fica em y = 0.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local GRAMA = Enum.Material.Grass
local FLORES = { World.branco, World.amarelo, World.rosa }
local VERDE = H.VERDE

local Patio = {}

local em = P.em
local PISO = 1

-- Luz só de noite: marca a lâmpada e põe o ponto de luz; `noite` põe a etiqueta no grupo.
function Patio.luz(peca: BasePart, alcance: number, brilho: number)
	peca:SetAttribute("Lampada", true)
	local luz = Instance.new("PointLight")
	luz.Range = alcance
	luz.Brightness = brilho
	luz.Color = Color3.fromRGB(240, 246, 255)
	luz.Enabled = false
	luz.Parent = peca
end

function Patio.noite(grupo: Kit.Obra)
	CollectionService:AddTag(grupo.pai, Kit.TAG_LUZ)
end

local function gramado(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number)
	o:caixa("Meio-fio", x0, x1, -0.6, 0.3, z0, z1, World.cinzaClaro)
	o:enfeite("Gramado", x0 + 0.4, x1 - 0.4, 0, 0.42, z0 + 0.4, z1 - 0.4, World.lima, GRAMA)
end

local function cerca(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number)
	o:caixa("CercaViva", x0, x1, 0.2, 2.4, z0, z1, World.folha, GRAMA)
end

local function asfalto(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number)
	o:caixa("Asfalto", x0, x1, -1, 0.03, z0, z1, World.cinza, Mat.street)
end

local function linha(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number, cor: Color3?)
	o:enfeite("Linha", x0, x1, 0.03, 0.07, z0, z1, cor or World.branco)
end

-- Entrada de carros: a obra vem na beira do lote, com a rua em -Z. `calcada`: distância da
-- beira do lote até o meio-fio da rua.
local function entrada(o: Kit.Obra, meia: number, calcada: number)
	o:caixa("Entrada", -meia, meia, -1, 0.03, -4, 0, World.cinza, Mat.street)
	o:enfeite("Entrada", -meia, meia, -0.02, 0.03, -calcada, -4, World.cinzaClaro, Mat.sidewalk)
	Pecas.cunha(
		o.pai,
		"GuiaRebaixada",
		Vector3.new(meia * 2, 0.7, 3),
		o.cf * CFrame.new(0, -0.33, -calcada - 1.5),
		World.cinzaClaro,
		Mat.sidewalk,
		true
	)
end

local function totem(o: Kit.Obra, linhas: { { any } })
	o:caixa("Totem", -3.4, 3.4, 0, 12, -0.5, 0.5, World.quartzo)
	o:enfeite("Totem", -3.6, 3.6, 12, 12.4, -0.7, 0.7, VERDE)
	H.cruz(o, 0, 10, -0.5, 2.6, VERDE)
	for i, l in linhas do
		o:letreiro(l[1], 0, 8.9 - i * 1.7, -0.3, 6.2, 1.3, l[2], World.branco)
	end
end

local function frente(o: Kit.Obra)
	-- alça de embarque: entra a oeste, passa na porta e sai a leste
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 40, 53)
		asfalto(o, a, b, -67.5, -44)
		entrada(em(o, s * 46.5, 0, -67.5), 6.5, 14)
	end
	asfalto(o, -53, 53, -44, -30)
	for _, x in { -30, 26 } do
		-- setas do sentido
		linha(o, x, x + 4, -37.2, -36.8)
		local s = em(o, x + 4, 0, -37)
		s:barra("Seta", Vector3.new(0.3, 0.05, 0), Vector3.new(-1.6, 0.05, 1.4), 0.4, 0.05, World.branco)
		s:barra("Seta", Vector3.new(0.3, 0.05, 0), Vector3.new(-1.6, 0.05, -1.4), 0.4, 0.05, World.branco)
	end
	-- faixa de pedestres do caminho até a porta
	for i = 0, 5 do
		linha(o, -4.6 + i * 1.7, -3.7 + i * 1.7, -43.4, -30.6)
	end
	-- calçada da porta, no nível do piso, com rampa larga
	o:caixa("Calcada", -53, 53, -1, 0.25, -30, -22, World.cinzaClaro, Mat.sidewalk)
	o:caixa("Patamar", -21, 21, -1, PISO, -26.6, -22, World.quartzo, Mat.sidewalk)
	Pecas.cunha(
		o.pai,
		"Rampa",
		Vector3.new(42, PISO, 3.4),
		o.cf * CFrame.new(0, PISO / 2 + 0.01, -28.3),
		World.quartzo,
		Mat.sidewalk,
		true
	)
	-- cobertura do embarque
	local c = o:grupo("Embarque")
	c:caixa("Cobertura", -21.5, 21.5, 12.4, 13.6, -45.5, -22, World.branco)
	c:enfeite("Forro", -21, 21, 12.2, 12.4, -45, -22, World.betula, Enum.Material.WoodPlanks)
	c:enfeite("Friso", -21.7, 21.7, 13.6, 14, -45.7, -22, VERDE)
	for _, s in { -1, 1 } do
		c:caixa("Pilar", s * 19 - 0.7, s * 19 + 0.7, 0, 12.4, -46, -44.6, World.quartzo)
		c:caixa("Pilar", s * 19 - 0.7, s * 19 + 0.7, 0, 12.4, -28.6, -27.2, World.quartzo)
	end
	c:letreiro("ENTRADA PRINCIPAL", 0, 15.3, -44.8, 24, 2.4, VERDE, World.branco)
	local g = c:grupo("LuzDoEmbarque")
	for _, x in { -12, 0, 12 } do
		Patio.luz(g:enfeite("Lampada", x - 2, x + 2, 12.05, 12.2, -36, -35.2, World.branco), 20, 0.3)
	end
	Patio.noite(g)

	-- jardim entre a avenida e a alça
	o:caixa("Caminho", -5.5, 5.5, -1, 0.1, -71.5, -44, World.quartzo, Mat.sidewalk)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 5.7, 39.6)
		gramado(o, a, b, -67.2, -44.4)
		a, b = P.lados(s, 6.4, 39)
		cerca(o, a, b, -66.6, -65.4)
		Moveis.canteiro(em(o, s * 22, 0.3, -47.4), 26, 3, FLORES)
		-- árvores só nas pontas, para a entrada aparecer da avenida
		Moveis.arvore(em(o, s * 34, 0.3, -58, 70), 13, 7)
		Moveis.canteiro(em(o, s * 15, 0.3, -61), 8, 3, FLORES)
		Moveis.poste(em(o, s * 7.4, 0.3, -62), 10)
		Moveis.poste(em(o, s * 7.4, 0.3, -47), 10)
		Moveis.bancoDePraca(em(o, s * 7.6, 0.3, -54.6, s * 90))
	end
	totem(em(o, -23, 0.3, -60, 0), {
		{ "HOSPITAL", VERDE },
		{ "EMERGÊNCIA ▶", World.vermelho },
		{ "◀ ENTRADA", World.cinza },
	})
	-- bicicletário e placas de "embarque"
	for _, x in { -36, 36 } do
		Moveis.bancoDePraca(em(o, x, 0.25, -24.4))
	end
	for _, x in { -46, 46 } do
		Moveis.canteiro(em(o, x, 0.25, -24.2), 9, 2.4, FLORES)
	end
end

local function ambulancias(o: Kit.Obra)
	asfalto(o, -97, -56, -21, 35)
	entrada(em(o, -97, 0, -10, 90), 8, 12)
	-- cobertura vermelha na porta da emergência
	local c = o:grupo("Emergencia")
	c:caixa("Plataforma", -60, -56, -1, PISO, -8, 8, World.quartzo, Mat.sidewalk)
	Pecas.cunha(
		c.pai,
		"Rampa",
		Vector3.new(16, PISO, 3.4),
		c.cf * CFrame.new(-61.7, PISO / 2 + 0.01, 0) * CFrame.Angles(0, math.pi / 2, 0),
		World.quartzo,
		Mat.sidewalk,
		true
	)
	c:caixa("Cobertura", -78, -56, 12.4, 13.8, -9.5, 9.5, World.branco)
	c:enfeite("Friso", -78.2, -56, 12.4, 13.8, -9.7, -9.5, World.vermelho)
	c:enfeite("Friso", -78.2, -56, 12.4, 13.8, 9.5, 9.7, World.vermelho)
	for _, s in { -1, 1 } do
		c:caixa("Pilar", -77, -75.8, 0, 12.4, s * 8.6 - 0.6, s * 8.6 + 0.6, World.quartzo)
	end
	em(c, -78, 0, 0, 90):letreiro("EMERGÊNCIA", 0, 13.6, 0, 19.4, 3, World.vermelho, World.branco)
	local g = c:grupo("LuzDaEmergencia")
	for _, x in { -71, -62 } do
		Patio.luz(g:enfeite("Lampada", x - 0.5, x + 0.5, 12.2, 12.4, -3, 3, World.branco), 20, 0.4)
	end
	Patio.noite(g)
	-- três vagas; as duas do fundo com ambulância parada, a da porta livre
	for i, z in { 0, 16, 27 } do
		for _, d in { -5, 5 } do
			if i > 1 or d < 0 then
				linha(c, -78, -62, z + d - 0.15, z + d + 0.15, World.vermelho)
			end
		end
		if i > 1 then
			-- de ré para o prédio, frente para a rua
			H.ambulancia(em(c, -69, 0.03, z, 90))
		else
			linha(c, -78, -64, z + 4.85, z + 5.15, World.vermelho)
		end
		c:ponto("ambulancia", -69, 2, z, 90)
	end
	-- jardim da esquina
	gramado(o, -97, -54, -67.2, -21.4)
	cerca(o, -96.4, -55, -66.6, -65.4)
	cerca(o, -96.4, -95.2, -65.4, -22.4)
	for i, p in { { -88, -58 }, { -74, -56 }, { -62, -59 }, { -86, -42 }, { -66, -41 }, { -78, -29 }, { -60, -29 } } do
		Moveis.arvore(em(o, p[1], 0.3, p[2], i * 40), 13 + i % 3 * 2, 8)
	end
	Moveis.canteiro(em(o, -76, 0.3, -46), 12, 6, FLORES)
	totem(em(o, -92, 0.3, -26, 90), {
		{ "EMERGÊNCIA", World.vermelho },
		{ "só ambulâncias", World.cinza },
		{ "Carros ▶", VERDE },
	})
	Moveis.poste(em(o, -94, 0.3, -36), 11)
	-- mureta entre o pátio e a rua
	gramado(o, -97, -93, -1, 34.4)
	cerca(o, -96, -94, 0, 33.4)
	Moveis.poste(em(o, -91.6, 0, 16), 11)
end

local function descanso(o: Kit.Obra)
	gramado(o, 54, 97, -67.2, 32)
	cerca(o, 55, 72, -66.6, -65.4)
	cerca(o, 80, 96, -66.6, -65.4)
	cerca(o, 95.2, 96.4, -65.4, 31.4)
	local cor = World.arenito
	local function caminho(x0: number, x1: number, z0: number, z1: number)
		o:enfeite("Caminho", x0, x1, 0.1, 0.48, z0, z1, cor, Mat.sidewalk)
	end
	-- da lanchonete ao gazebo, e uma volta em torno da fonte
	o:caixa("Patamar", 56, 60, -1, PISO, 15, 25, World.quartzo, Mat.sidewalk)
	Pecas.cunha(
		o.pai,
		"Rampa",
		Vector3.new(10, PISO - 0.3, 3),
		o.cf * CFrame.new(61.5, 0.3 + (PISO - 0.3) / 2, 20) * CFrame.Angles(0, -math.pi / 2, 0),
		World.quartzo,
		Mat.sidewalk,
		true
	)
	caminho(63, 90, 17, 23)
	caminho(73, 79, -8, 17)
	caminho(66, 86, -12, -8)
	caminho(66, 70, -30, -12)
	caminho(82, 86, -30, -12)
	caminho(66, 86, -34, -30)
	caminho(73, 79, -67.2, -34)
	Moveis.fonte(em(o, 76, 0.4, -21), 9)
	for i, p in { { 62.6, -21, -90 }, { 89.4, -21, 90 }, { 71, -50, -90 }, { 81, -50, 90 } } do
		Moveis.bancoDePraca(em(o, p[1], 0.35, p[2], p[3]))
		Moveis.poste(em(o, p[1], 0.35, p[2] + 5), 10)
		if i <= 2 then
			Moveis.canteiro(em(o, 76 + (if i == 1 then -14 else 14), 0.35, -36), 7, 7, FLORES)
		end
	end
	-- pérgola com mesas da lanchonete
	local g = em(o, 82, 0.4, 20)
	for _, x in { -7, 7 } do
		for _, z in { -7.5, 7.5 } do
			g:caixa("Pilar", x - 0.4, x + 0.4, 0, 10, z - 0.4, z + 0.4, World.betula)
		end
		g:enfeite("Viga", x - 0.35, x + 0.35, 10, 10.8, -9, 9, World.betula)
	end
	for i = 0, 8 do
		local z = -8.4 + i * 2.1
		g:enfeite("Ripa", -8.6, 8.6, 10.8, 11.3, z - 0.2, z + 0.2, World.betula)
	end
	for _, z in { -5, 5.4 } do
		H.mesaRedonda(em(g, 1.6, 0.1, z))
	end
	for i, p in
		{ { 60, -46 }, { 91, -60 }, { 90, -44 }, { 61, -30 }, { 91, -8 }, { 60, 4 }, { 68, 10 }, { 90, 5 }, { 66, 28 } }
	do
		Moveis.arvore(em(o, p[1], 0.35, p[2], i * 47), 13 + i % 3 * 2, 8)
	end
end

local function estacionamento(o: Kit.Obra)
	asfalto(o, -97, 97, 35, 67.5)
	entrada(em(o, -97, 0, 42, 90), 7, 12)
	-- calçada dos fundos, com rampa na porta
	o:caixa("Calcada", -56, 97, -1, 0.3, 32, 35, World.cinzaClaro, Mat.sidewalk)
	o:caixa("Calcada", -56, 54, -1, 0.3, 30, 32, World.cinzaClaro, Mat.sidewalk)
	o:caixa("Patamar", -6, 6, -1, PISO, 30, 32.4, World.quartzo, Mat.sidewalk)
	Pecas.cunha(
		o.pai,
		"Rampa",
		Vector3.new(12, PISO - 0.3, 2.4),
		o.cf * CFrame.new(0, 0.3 + (PISO - 0.3) / 2, 33.6) * CFrame.Angles(0, math.pi, 0),
		World.quartzo,
		Mat.sidewalk,
		true
	)
	o:caixa("Cobertura", -7, 7, 11, 11.8, 30, 36, World.branco)
	em(o, 0, 0, 36, 180):letreiro("HOSPITAL", 0, 11.4, 0, 12, 1.6, VERDE, World.branco)
	for i = 0, 5 do
		linha(o, -4.6 + i * 1.7, -3.7 + i * 1.7, 35.6, 48.6)
	end
	-- fileira de vagas; as duas do meio, em azul, são reservadas
	local z = 58
	for i = 0, 18 do
		local x = -90 + i * 10
		linha(o, x - 0.2, x + 0.2, 49, 67)
		if i < 18 then
			local reservada = i == 8 or i == 9
			if reservada then
				linha(o, x + 0.6, x + 9.4, 49.6, 64.6, World.azulClaro)
				linha(o, x + 3.6, x + 6.4, 56, 59, World.branco)
			end
			o:caixa("Batente", x + 2, x + 8, 0, 0.5, 65, 65.7, World.amarelo)
			o:ponto(if reservada then "vaga_reservada" else "vaga", x + 5, 1, z, 180)
		end
	end
	for _, x in { -60, -25, 30, 65 } do
		linha(o, x - 3, x + 3, 41.7, 42.3)
	end
	cerca(o, -96, 96, 66.2, 67.4)
	for _, x in { -93.5, 93.5 } do
		Moveis.arvore(em(o, x, 0, 63, x), 14, 7)
		Moveis.poste(em(o, x, 0, 54), 11)
	end
	for _, x in { -40, 40, 80 } do
		Moveis.poste(em(o, x, 0.3, 33.4), 11)
	end
	local p = em(o, -94.6, 0, 51.4, 90)
	p:caixa("Totem", -2, 2, 0, 8, -0.3, 0.3, World.azul)
	p:letreiro("P", 0, 5.8, -0.3, 3.4, 3.4, World.azul, World.branco)
	p:letreiro("Hospital", 0, 2.8, -0.3, 3.6, 1.4, World.azul, World.branco)
end

function Patio.construir(o: Kit.Obra)
	-- base de concreto debaixo de tudo (o Hospital faz o próprio calçamento)
	o:caixa("Calcamento", -97, 97, -3, -0.7, -71.5, 67.5, World.cinzaClaro, Mat.sidewalk)
	-- faixa até a calçada das duas ruas
	o:caixa("Calcada", -101, 97, -3, -0.03, -71.5, -67.2, World.cinzaClaro, Mat.sidewalk)
	o:caixa("Calcada", -101, -97, -3, -0.03, -67.2, 67.5, World.cinzaClaro, Mat.sidewalk)
	frente(o:grupo("Frente"))
	ambulancias(o:grupo("Ambulancias"))
	descanso(o:grupo("Descanso"))
	estacionamento(o:grupo("Estacionamento"))
end

return Patio
