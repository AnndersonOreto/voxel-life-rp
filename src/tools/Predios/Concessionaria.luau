--!strict
-- Concessionária (VOX-31): salão de vidro de 1 andar, largo, dividido em dois lados: à esquerda
-- a linha popular (4 carros, claro), à direita a de luxo (2 carros em plataformas redondas,
-- escuro com dourado). Nada de carro do lado de fora: só a baia onde o carro comprado sai.
-- A Oficina é outro prédio (Oficina.luau), na zona industrial.
--
-- Coordenadas: z = 0 na beira do lote (a rua em -Z), +z para os fundos; x = 0 no meio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Carros = require(script.Parent.CarrosPecas)
local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Praca = require(script.Parent.PracaPecas)
local Q = require(script.Parent.MansaoPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local U = require(script.Parent.UrbanoPecas)

local World = Style.World
local Mat = Style.Material
local em = P.em

local C = {}

C.X = 44
C.Z0, C.Z1 = 11, 66
C.MURO = 50 -- parede entre o salão e as salas
C.ALTO = 15
C.CALCADA = 13

local PISO = 0.06
local X, Z0, Z1, MURO, ALTO = C.X, C.Z0, C.Z1, C.MURO, C.ALTO
local CLARO = World.quartzo:Lerp(World.branco, 0.3)
local ESCURO = World.preto:Lerp(World.cinza, 0.4)
local GRAFITE = World.cinza:Lerp(World.preto, 0.25)
local AZUL = World.azul:Lerp(World.azulClaro, 0.35)
local OURO = World.latao

-- Carros em exposição: modelo, x, z, giro.
C.VITRINE = {
	{ "serrano", -35, 20.9, 24 },
	{ "aurora", -20, 21, 24 },
	{ "rancho", -35, 39.9, 24 },
	{ "pixel", -20, 41.4, 24 },
	{ "relampago", 20.5, 23, -28 },
	{ "imperador", 32.5, 39.5, -28 },
}

-- Totem baixo ao lado do carro: nome do modelo. O preço entra com o módulo de veículos.
local function totem(o: Kit.Obra, ficha: Carros.Ficha)
	local luxo = ficha.classe == "luxo"
	local cor = if luxo then ESCURO else World.branco
	o:caixa("Totem", -0.8, 0.8, 0, 0.25, -0.6, 0.6, cor)
	o:caixa("Totem", -0.2, 0.2, 0.25, 3.2, -0.1, 0.2, if luxo then OURO else World.cinzaClaro)
	local t = o:em(CFrame.new(0, 3.6, -0.1) * CFrame.Angles(math.rad(18), 0, 0))
	local placa = t:letreiro(ficha.nome, 0, 0, 0, 3, 1.2, cor, if luxo then OURO else AZUL)
	placa.Name = "NomeDoCarro"
end

local function exposicao(o: Kit.Obra)
	local g = o:grupo("Exposicao")
	for i, v in C.VITRINE do
		local modelo, x, z, giro = v[1] :: string, v[2] :: number, v[3] :: number, v[4] :: number
		local ficha = Carros.FICHAS[modelo]
		local luxo = ficha.classe == "luxo"
		local y = PISO
		if luxo then
			-- plataforma redonda, com anel de luz
			local raio = 9.6
			g:coluna("Plataforma", x, z, PISO, PISO + 0.5, raio * 2, ESCURO)
			g:coluna("Filete", x, z, PISO, PISO + 0.18, raio * 2 + 0.4, OURO, false)
			g:coluna("Plataforma", x, z, PISO + 0.5, PISO + 0.54, raio * 2 - 1.4, GRAFITE, false)
			y = PISO + 0.54
			for k = 0, 23 do
				local a = k * math.pi / 12
				local l = g:em(CFrame.new(x, PISO + 0.5, z) * CFrame.Angles(0, a, 0))
				l:enfeite("Filete", -1.1, 1.1, 0, 0.06, -raio + 0.25, -raio + 0.5, World.betula, Mat.light)
			end
		else
			-- tapete claro com cantos marcados
			local t = em(g, x, PISO, z, giro)
			for _, sx in { -1, 1 } do
				for _, sz in { -1, 1 } do
					local a, b = P.lados(sx, 4.4, 4.7)
					local c, d = P.lados(sz, 6.6, 9)
					t:enfeite("Marca", a, b, 0, 0.05, c, d, AZUL)
					a, b = P.lados(sx, 2.6, 4.7)
					c, d = P.lados(sz, 8.7, 9)
					t:enfeite("Marca", a, b, 0, 0.05, c, d, AZUL)
				end
			end
		end
		local carro = em(g, x, y, z, giro)
		Carros.carro(carro, modelo)
		local lado = if luxo then -1 else 1
		totem(em(g, x, 0, z, giro):em(CFrame.new(lado * 4.9, y, -5)), ficha)
		local p = em(g, x, 0, z, giro):ponto("exposicao_de_carro", lado * 4.9, 3, -7.6, 180)
		p:SetAttribute("numero", i)
		p:SetAttribute("classe", ficha.classe)
		p:SetAttribute("modelo", modelo)
	end
end

local function fachada(o: Kit.Obra)
	local g = o:grupo("Fachada")
	local porta = { -4, 4, PISO, 9.4 }
	-- pano de vidro dos dois lados, do chão até a testeira
	M.vidraca(g, "x", Z0 + 0.4, { -X + 1.4, -8, 0.8, 12.6 }, 6.8)
	M.vidraca(g, "x", Z0 + 0.4, { 8, X - 1.4, 0.8, 12.6 }, 6.8)
	g:caixa("Base", -X + 1.4, -8, PISO, 0.8, Z0, Z0 + 0.8, World.cinzaClaro)
	g:caixa("Base", 8, X - 1.4, PISO, 0.8, Z0, Z0 + 0.8, ESCURO)
	-- pórtico de madeira no meio, mais alto e para a frente
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 6.6, 8.2)
		g:caixa("Portico", a, b, 0, 19.4, Z0 - 4, Z0 + 1.2, World.carvalho, Mat.boardwalk)
	end
	g:caixa("Portico", -8.2, 8.2, 17.8, 19.4, Z0 - 4, Z0 + 1.2, World.carvalho, Mat.boardwalk)
	M.vidraca(g, "x", Z0 + 0.4, { -6.6, 6.6, PISO, 17.8 }, 4.4, { porta })
	M.portaDeVidro(g, "x", Z0 + 0.4, porta)
	-- vidro de vitrine: mais claro que o das janelas, para ver os carros da rua
	for _, p in g.pai:GetDescendants() do
		if p:IsA("BasePart") and p.Material == Mat.glass then
			p.Transparency = 0.74
			p.Color = World.vidro
		end
	end
	-- testeiras: branca do lado popular, grafite do lado de luxo
	g:caixa("Testeira", -X - 1, -8.2, 12.6, 17.4, Z0 - 2.4, Z0 + 1, CLARO)
	g:enfeite("Friso", -X - 1.05, -8.2, 12.5, 13, Z0 - 2.5, Z0 - 2.3, AZUL)
	g:caixa("Testeira", 8.2, X + 1, 12.6, 17.4, Z0 - 2.4, Z0 + 1, GRAFITE)
	g:enfeite("Friso", 8.2, X + 1.05, 12.5, 13, Z0 - 2.5, Z0 - 2.3, OURO)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, X - 1.4, X)
		g:caixa("Pilar", a, b, PISO, 12.6, Z0, Z0 + 1.4, if s < 0 then CLARO else GRAFITE)
	end
	g:letreiroGrande("VOXEL MOTORS", -26, 15.3, Z0 - 2.4, 27, 3, CLARO, AZUL)
	-- luzes da noite, embaixo das testeiras
	local noite = o:grupo("LuzDaFrente")
	for _, x in { -36, -24, -13, 13, 24, 36 } do
		PatioPecas.luz(
			noite:enfeite("Lampada", x - 1.4, x + 1.4, 12.45, 12.6, Z0 - 1.6, Z0 - 0.8, World.betula),
			20,
			0.5
		)
	end
	PatioPecas.noite(noite)
end

local function casco(o: Kit.Obra)
	local g = o:grupo("Casco")
	g:caixa("Base", -X - 0.2, X + 0.2, -2.4, PISO, Z0 - 0.2, Z1 + 0.2, World.cinza)
	g:enfeite("Piso", -X + 1, -8, PISO - 0.02, PISO + 0.02, Z0 + 0.8, MURO, World.cinzaClaro:Lerp(World.branco, 0.5))
	g:enfeite("Piso", -8, 8, PISO - 0.02, PISO + 0.02, Z0 + 0.8, MURO, World.carvalho, Mat.boardwalk)
	g:enfeite("Piso", 8, X - 1, PISO - 0.02, PISO + 0.02, Z0 + 0.8, MURO, GRAFITE)
	g:enfeite("Piso", -X + 1, X - 1, PISO - 0.02, PISO + 0.02, MURO, Z1 - 1, World.betula:Lerp(World.cinzaClaro, 0.4))
	-- laterais com janelas altas e fundos
	local altas: { Kit.Vao } = { { 18, 27, 7, 12 }, { 33, 42, 7, 12 } }
	g:parede("z", -X + 0.5, Z0 + 1.4, Z1, PISO, ALTO, 1, CLARO, altas, CLARO)
	g:parede("z", X - 0.5, Z0 + 1.4, Z1, PISO, ALTO, 1, ESCURO, altas, GRAFITE)
	for _, x in { -X + 0.5, X - 0.5 } do
		for _, v in altas do
			M.vidraca(g, "z", x, v, 4.5)
		end
	end
	local fundos: { Kit.Vao } = { { -38, -32, 5, 9 }, { -16, -10, 5, 9 }, { 13, 21, 5, 9 } }
	local saida = { -4, 0, PISO, 8.4 }
	local furos = table.clone(fundos)
	table.insert(furos, saida)
	g:parede("x", Z1 - 0.5, -X + 1, X - 1, PISO, ALTO, 1, CLARO, furos, World.cinzaClaro)
	for _, v in fundos do
		M.vidraca(g, "x", Z1 - 0.5, v, 3)
	end
	M.porta(g, "x", Z1 - 0.5, saida, true)
	-- cobertura, com claraboias e máquinas
	g:caixa("Laje", -X, X, ALTO, ALTO + 0.7, Z0, Z1, World.quartzo)
	for _, q in { { -X, X, Z1 - 1, Z1 }, { -X, -X + 1, Z0 + 1, Z1 - 1 }, { X - 1, X, Z0 + 1, Z1 - 1 } } do
		g:caixa("Platibanda", q[1], q[2], ALTO + 0.7, ALTO + 2.4, q[3], q[4], World.cinzaClaro)
	end
	for _, x in { -28, 26 } do
		g:caixa("Claraboia", x - 9, x + 9, ALTO + 0.7, ALTO + 1.3, 27, 35, World.cinza)
		g:enfeite("Claraboia", x - 8.4, x + 8.4, ALTO + 1.3, ALTO + 1.5, 27.6, 34.4, World.azulClaro, Mat.glass)
	end
	for i, x in { -30, -14, 8, 30 } do
		local z = 55 + i % 2 * 2
		g:caixa("ArCondicionado", x - 2.8, x + 2.8, ALTO + 0.7, ALTO + 3.7, z - 2, z + 2, World.quartzo)
		g:coluna("Ventilador", x, z, ALTO + 3.7, ALTO + 3.9, 3.2, World.cinza, false)
	end
end

-- Forro do salão: claro com réguas de luz de um lado, escuro com aros dourados do outro.
local function forro(o: Kit.Obra)
	local g = o:grupo("Forro")
	g:caixa("Forro", -X + 1, -8, ALTO - 0.6, ALTO, Z0 + 1, MURO, World.branco)
	g:caixa("Forro", 8, X - 1, ALTO - 0.6, ALTO, Z0 + 1, MURO, ESCURO)
	g:caixa("Forro", -8, 8, ALTO - 0.6, ALTO, Z0 + 1.2, MURO, World.carvalho, Mat.boardwalk)
	for _, x in { -35.5, -20 } do
		for _, z in { 21.5, 41 } do
			g:luminaria(x - 3.4, ALTO - 0.6, z, 0.7, 13, 24, 0.34, true)
			g:luminaria(x + 3.4, ALTO - 0.6, z, 0.7, 13, 24, 0.34, true)
		end
	end
	for _, v in { C.VITRINE[5], C.VITRINE[6] } do
		local x, z = v[2] :: number, v[3] :: number
		for k = 0, 15 do
			local a = g:em(CFrame.new(x, 0, z) * CFrame.Angles(0, k * math.pi / 8, 0))
			a:enfeite("Aro", -1.4, 1.4, ALTO - 2.4, ALTO - 1.9, -7, -6.7, OURO)
			a:enfeite("Aro", -1.34, 1.34, ALTO - 2.5, ALTO - 2.4, -6.98, -6.72, World.betula, Mat.light)
		end
		for k = 0, 3 do
			local a = k * math.pi / 2 + 0.4
			local dx, dz = math.cos(a) * 6.8, math.sin(a) * 6.8
			g:enfeite("Cabo", x + dx - 0.05, x + dx + 0.05, ALTO - 1.9, ALTO - 0.6, z + dz - 0.05, z + dz + 0.05, OURO)
		end
		g:luminaria(x, ALTO - 0.6, z, 2.4, 2.4, 26, 0.42, true)
	end
	for _, z in { 17, 27, 37 } do
		g:luminaria(0, ALTO - 0.6, z, 9, 0.7, 22, 0.3)
	end
end

-- Divisórias entre o meio e os dois lados: ripas de madeira e jardineira baixa.
local function divisorias(o: Kit.Obra)
	local g = o:grupo("Divisorias")
	for _, s in { -1, 1 } do
		local x = s * 8.6
		local madeira = if s < 0 then World.carvalho else World.abeto
		for i = 0, 11 do
			local z = 31 + i * 1.6
			g:caixa("Ripa", x - 0.25, x + 0.25, PISO, 11, z - 0.2, z + 0.2, madeira)
		end
		g:caixa("Travessa", x - 0.35, x + 0.35, 11, 11.4, 30.6, 49, madeira)
		g:caixa("Jardineira", x - 1, x + 1, PISO, 1.6, 17, 25, if s < 0 then World.branco else ESCURO)
		for i = 0, 4 do
			local z = 18 + i * 1.5
			local alto = 2.9 + (i * 7 % 3) * 0.5
			g:enfeite("Folhas", x - 0.8, x + 0.8, 1.6, alto, z - 0.7, z + 0.7, World.folha, Enum.Material.Grass)
		end
	end
end

local function atendimento(o: Kit.Obra)
	local g = o:grupo("Atendimento")
	-- balcão curvo de três partes, com painel de madeira atrás
	g:caixa("Balcao", -4.6, 4.6, PISO, 3.4, 39.2, 41, World.branco)
	g:caixa("Tampo", -4.8, 4.8, 3.4, 3.7, 38.9, 41.3, GRAFITE)
	Q.ripado(g, -4.4, 4.4, 0.5, 3, 39.2, World.abeto)
	for _, x in { -2.4, 2.4 } do
		g:enfeite("Tela", x - 1, x + 1, 4.3, 5.7, 40.3, 40.45, World.preto)
		g:enfeite("Tela", x - 0.15, x + 0.15, 3.7, 4.4, 40.4, 40.6, World.cinza)
		g:enfeite("Teclado", x - 0.8, x + 0.8, 3.7, 3.8, 40.7, 41.1, World.cinza)
		Moveis.cadeira(em(g, x, PISO, 43.2, 0), AZUL)
		g:ponto("venda_de_carro", x, 3, 36.6, 180)
	end
	-- espera na entrada
	Moveis.tapete(em(g, 0, PISO, 25.5), 9, 8, World.cinzaClaro)
	Moveis.mesaDeCentro(em(g, 0, PISO, 25.5), 3, 2)
	M.poltrona(em(g, -4.6, PISO, 25.5, -90), AZUL)
	M.poltrona(em(g, 4.6, PISO, 25.5, 90), World.terracota)
end

-- Fundos: gerência, contratos, copa, sala do cliente de luxo e banheiro.
local function salas(o: Kit.Obra)
	local g = o:grupo("Salas")
	local z0 = MURO + 0.3
	local visor = { -20.8, -9.6, 1, 9.4 }
	local gerente, contrato = { -27.4, -23.6, PISO, 8.4 }, { -16.2, -10, PISO, 8.4 }
	local corredor, vip, wc = { -3.6, 1.6, PISO, 8.8 }, { 11, 16, PISO, 8.8 }, { 35, 38.4, PISO, 8.4 }
	local muro: { Kit.Vao } = { gerente, { visor[1], visor[2], PISO, 9.4 }, corredor, vip, wc }
	g:parede("x", MURO, -X + 1, -8.6, PISO, ALTO, 0.6, CLARO, muro, World.quartzo)
	g:parede("x", MURO, -8.6, 8.6, PISO, ALTO, 0.6, World.abeto, muro, World.quartzo)
	g:parede("x", MURO, 8.6, X - 1, PISO, ALTO, 0.6, GRAFITE, muro, World.quartzo)
	M.porta(g, "x", MURO, gerente)
	g:caixa("Base", visor[1], contrato[1], PISO, 1, MURO - 0.3, MURO + 0.3, World.cinzaClaro)
	M.vidraca(g, "x", MURO, visor, 4.6, { { contrato[1], contrato[2], 1, 8.4 } })
	M.portaDeVidro(g, "x", MURO, contrato)
	M.portaDeVidro(g, "x", MURO, vip)
	M.porta(g, "x", MURO, wc)
	g:caixa("Verga", corredor[1] - 0.3, corredor[2] + 0.3, 8.8, 9.2, MURO - 0.5, MURO + 0.5, OURO)
	for _, x in { -21.6, -6.8, 5, 30 } do
		g:parede("z", x, z0, Z1 - 1, PISO, 11, 0.5, World.quartzo)
	end
	g:caixa("Teto", -X + 1, X - 1, 11, 11.4, z0, Z1 - 1, World.branco)
	-- gerência
	Moveis.escrivaninha(em(g, -37, PISO, 58.6, 0), 8, World.abeto)
	Moveis.cadeira(em(g, -37, PISO, 61.6, 0), ESCURO)
	for _, x in { -39, -35 } do
		Moveis.cadeira(em(g, x, PISO, 55, 180), World.cinza)
	end
	Moveis.estante(em(g, -28, PISO, 63.8), 4.4, 8, World.abeto)
	Moveis.planta(em(g, -41.6, PISO, 63.4), 5.5)
	g:luminaria(-35, 11, 57.5, 5, 1.4, 20, 0.38)
	g:ponto("gerencia_da_concessionaria", -37, 3, 53.6, 180)
	-- contratos: duas mesas
	for i, x in { -18, -10.4 } do
		Moveis.escrivaninha(em(g, x, PISO, 59.4, 0), 6, World.carvalho)
		Moveis.cadeira(em(g, x, PISO, 62.2, 0), AZUL)
		Moveis.cadeira(em(g, x, PISO, 56, 180), World.cinza)
		g:ponto("contrato_de_carro", x, 3, 54.6, 180):SetAttribute("numero", i)
	end
	g:luminaria(-16, 11, 57.5, 8, 1.4, 20, 0.38, true)
	-- copa no corredor
	Q.cozinha(em(g, 1.8, PISO, 64.6), 5.4, World.cinza)
	g:luminaria(-1, 11, 57, 4, 1.4, 18, 0.34)
	-- sala do cliente de luxo
	g:enfeite("Piso", 5.3, 29.7, PISO, PISO + 0.06, z0, Z1 - 1, World.abeto, Mat.boardwalk)
	Moveis.tapete(em(g, 20, PISO + 0.06, 58), 13, 9, ESCURO)
	Moveis.sofa(em(g, 20, PISO + 0.06, 62.4, 0), 9, World.marrom)
	M.poltrona(em(g, 14.4, PISO + 0.06, 57.6, -90), World.marrom)
	M.poltrona(em(g, 25.6, PISO + 0.06, 57.6, 90), World.marrom)
	Moveis.mesaDeCentro(em(g, 20, PISO + 0.06, 57.6), 5, 2.6)
	M.jardineira(em(g, 7.6, PISO + 0.06, 63), 2.4, 1.6, 4)
	g:luminaria(20, 11, 57.5, 9, 0.7, 22, 0.36)
	g:enfeite("Moldura", 28.9, 29.6, 3.6, 8.6, 54, 61, OURO)
	Moveis.quadro(em(g, 28.9, 0, 57.5, 90), 6.1, 6.2, 4.2, 2)
	-- banheiro
	H.pia(em(g, 41.6, PISO, 56, 90))
	g:caixa("Vaso", 33, 35, PISO, 1.6, 62, 64.4, World.branco)
	g:caixa("Vaso", 33, 35, 1.6, 3.4, 63.7, 64.6, World.branco)
	g:parede("z", 37, 60, Z1 - 1, PISO, 7, 0.3, World.cinzaClaro)
	g:luminaria(36.5, 11, 57, 4, 1.4, 18, 0.36, true)
end

-- Ambientação do salão: lounge do lado de luxo, planta e painel de cada lado.
local function ambiente(o: Kit.Obra)
	local g = o:grupo("Ambiente")
	-- painel de madeira com filetes atrás dos carros de luxo
	for i = 0, 6 do
		local x = 18.4 + i * 2.3
		g:enfeite("Painel", x, x + 1.9, 1, 12, MURO - 0.55, MURO - 0.3, World.abeto, Mat.boardwalk)
	end
	g:enfeite("Friso", 18.2, 34.2, 12, 12.2, MURO - 0.6, MURO - 0.3, World.betula, Mat.light)
	Moveis.sofa(em(g, 40.4, PISO, 21.5, 90), 8, World.marrom)
	Moveis.mesaDeCentro(em(g, 36.6, PISO, 21.5), 2.4, 4)
	M.jardineira(em(g, 40.8, PISO, 14.6), 2.4, 1.8, 4.4)
	M.jardineira(em(g, 12, PISO, 46.4), 2.4, 1.8, 4.4)
	-- lado popular: faixa azul na parede, amostras de cor e plantas
	g:enfeite("Faixa", -X + 1, -X + 1.08, 4.6, 5.4, Z0 + 2, MURO, AZUL)
	for i, cor in { World.vermelho, World.branco, World.azul, World.verde, World.cinza, World.amarelo } do
		local x = -42.6 + i * 1.8
		g:enfeite("Amostra", x, x + 1.4, 4, 7.4, MURO - 0.4, MURO - 0.3, cor)
	end
	Moveis.planta(em(g, -41.8, PISO, 14.2), 6)
end

local function frente(o: Kit.Obra)
	local g = o:grupo("Frente")
	-- por baixo da calçada curva, para não sobrar grama
	g:caixa("Calcada", -50, 50, -1.4, -0.04, -6.5, 1, World.cinzaClaro, Mat.sidewalk)
	g:caixa("Passeio", -50, 50, -1, 0.02, 0, Z0, World.cinzaClaro, Mat.sidewalk)
	g:enfeite("Passadeira", -4, 4, 0.02, 0.06, -4, Z0, World.carvalho, Mat.boardwalk)
	-- baia de saída do carro comprado
	PatioPecas.asfalto(g, -47, -13, 0, 8.6)
	for _, z in { 0.2, 8.2 } do
		PatioPecas.linha(g, -31, -13.4, z, z + 0.3)
	end
	PatioPecas.linha(g, -13.7, -13.4, 0.2, 8.5)
	local t = g:em(CFrame.new(-19.5, 0.03, 4.3))
	for i = 0, 3 do
		t:enfeite("Linha", -3.4 + i * 2, -2.8 + i * 2, 0, 0.05, -2.6, 2.6, World.amarelo)
	end
	PatioPecas.entrada(em(g, -39, 0, 0), 7.5, C.CALCADA)
	g:ponto("entrega_de_carro", -22, 3, 4.3, 90)
	-- floreiras e árvores
	U.floreira(em(g, 14, 0, 3), 8, Random.new(31))
	U.floreira(em(g, 40, 0, 3), 8, Random.new(32))
	U.bicicletario(em(g, 27, 0, 4.4), 4, { World.vermelho, World.azul })
	Moveis.bancoDePraca(em(g, 21, 0, 8, 0))
	Moveis.bancoDePraca(em(g, 33, 0, 8, 0))
	-- laterais e fundos verdes
	for _, s in { -1, 1 } do
		local x0, x1 = P.lados(s, X + 0.6, 50)
		PatioPecas.gramado(g, x0, x1, Z0 + 1, 71.8)
		local c0, c1 = P.lados(s, 48.4, 49.6)
		PatioPecas.cerca(g, c0, c1, Z0 + 2, 71)
		for i = 0, 3 do
			Praca.frondosa(em(g, s * 46.6, 0.3, 20 + i * 14, i * 50), 10 + i % 2 * 2, 5, World.folha)
		end
	end
	g:caixa("Passeio", -X, X, -1, 0.02, Z1, 72, World.cinzaClaro, Mat.sidewalk)
end

-- Aonde se chega a pé (Andar.perdidos), com z = 0 na beira do lote.
function C.alvos(): { [string]: Vector3 }
	return {
		balcao = Vector3.new(0, PISO, 36.6),
		atras_do_balcao = Vector3.new(0, PISO, 47),
		pixel = Vector3.new(-13, PISO, 36),
		serrano = Vector3.new(-27.6, PISO, 27),
		aurora = Vector3.new(-12, PISO, 27.5),
		rancho = Vector3.new(-27.6, PISO, 31.5),
		relampago = Vector3.new(9.4, PISO, 14),
		imperador = Vector3.new(21.5, PISO, 36),
		lounge = Vector3.new(36, PISO, 28),
		gerencia = Vector3.new(-29, PISO, 54),
		contratos = Vector3.new(-13.1, PISO, 53.8),
		copa = Vector3.new(-3, PISO, 60),
		cliente_vip = Vector3.new(13.5, PISO, 53),
		banheiro = Vector3.new(38.4, PISO, 57),
		fundos = Vector3.new(-2, 0.02, 69),
		saida_do_carro = Vector3.new(-22, 0.03, 4.3),
	}
end

function C.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -36))
	casco(o)
	fachada(o)
	forro(o)
	divisorias(o)
	exposicao(o)
	atendimento(o)
	salas(o)
	ambiente(o)
	frente(o)
end

return C
