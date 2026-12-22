--!strict
-- O lado de fora da Agência de Empregos (VOX-29): jardim da frente com o mural
-- das seções, praça dos food trucks, pátio de treinamento coberto, área de descanso e bosque.
-- Coordenadas da obra da Agência (ver Agencia.luau); o chão fica em y = 0.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Profissoes = require(script.Parent.AgenciaProfissoes)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local GRAMA = Enum.Material.Grass
local FLORES = { World.amarelo, World.laranja, World.branco }

local Patio = {}

local em = P.em

local function gramado(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number)
	o:caixa("Meio-fio", x0, x1, -0.5, 0.3, z0, z1, World.cinzaClaro)
	o:enfeite("Gramado", x0 + 0.4, x1 - 0.4, 0, 0.42, z0 + 0.4, z1 - 0.4, World.lima, GRAMA)
end

local function cerca(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number)
	o:caixa("CercaViva", x0, x1, 0.2, 2.5, z0, z1, World.folha, GRAMA)
end

-- Mural com o caminho das seções, no gramado ao lado da entrada. De noite acende.
local function mural(o: Kit.Obra)
	local fundo = World.cinza
	o:caixa("Base", -5, 5, -0.5, 0.5, -1, 1, World.quartzo)
	for _, x in { -4.6, 4.6 } do
		o:caixa("Poste", x - 0.3, x + 0.3, 0.5, 13.2, -0.35, 0.35, World.preto)
	end
	o:caixa("Mural", -4.3, 4.3, 1.4, 12.6, -0.25, 0.25, fundo)
	o:enfeite("Cobertura", -5.3, 5.3, 13.2, 13.6, -1.5, 0.7, World.carvalho, Enum.Material.WoodPlanks)
	o:letreiro("Escolha a sua profissão", 0, 11.2, -0.25, 8, 1.9, fundo, World.branco)
	local onde = {
		honestas = "à esquerda e no fundo",
		governamentais = "à direita, no fundo",
		criminosas = "à direita, na frente",
		vip = "no palco do meio",
	}
	for i, grupo in Profissoes.ORDEM do
		local g = Profissoes.GRUPOS[grupo]
		local y = 11 - i * 2.15
		o:letreiro(g.nome, 0, y + 0.3, -0.25, 7.8, 1.15, g.cor, g.letra)
		o:letreiro(onde[grupo] or "", 0, y - 0.65, -0.25, 7.8, 0.7, fundo, World.branco)
	end
	local l = o:grupo("LuzDoMural")
	local lampada = l:enfeite("Lampada", -4, 4, 12.95, 13.2, -1.3, -1, World.betula)
	lampada:SetAttribute("Lampada", true)
	local luz = Instance.new("PointLight")
	luz.Range = 14
	luz.Brightness = 0.9
	luz.Color = Color3.fromRGB(255, 236, 208)
	luz.Enabled = false
	luz.Parent = lampada
	CollectionService:AddTag(l.pai, Kit.TAG_LUZ)
end

local function jardim(o: Kit.Obra)
	-- calçamento claro até a escadaria
	o:caixa("Caminho", -11, 11, -0.6, 0.08, -80, -51, World.quartzo, Mat.sidewalk)
	for _, z in { -78, -71.6, -65.2, -58.8, -52.5 } do
		o:enfeite("Faixa", -11, 11, 0, 0.13, z - 0.5, z + 0.5, World.verde)
	end
	mural(em(o, 19, 0.3, -54, 35))
	for _, s in { -1, 1 } do
		local function a(x: number, y: number): (number, number)
			return P.lados(s, x, y)
		end
		local x0, x1 = a(12, 55)
		gramado(o, x0, x1, -78.5, -43)
		cerca(o, x0 + 0.6, x1 - 0.6, -77.8, -76.6)
		x0, x1 = a(12.6, 13.8)
		cerca(o, x0, x1, -76.6, -54)
		for i, p in { { 20, -70 }, { 32, -70 }, { 44, -70 }, { 50, -52 } } do
			-- a primeira do lado do mural fica de fora, para não tampar a vista de quem chega
			if s < 0 or i > 1 then
				Moveis.arvore(em(o, s * p[1], 0.3, p[2], i * 35), 14 + i % 2 * 2, 8)
			end
		end
		Moveis.canteiro(em(o, s * 34, 0.3, -58), 22, 4, FLORES)
		Moveis.canteiro(em(o, s * 34, 0.3, -46), 34, 2.8, FLORES)
		Moveis.bancoDePraca(em(o, s * 9.4, 0.1, -68, s * 90))
		Moveis.bancoDePraca(em(o, s * 9.4, 0.1, -56, s * 90))
		Moveis.poste(em(o, s * 10, 0.1, -74), 10)
		Moveis.poste(em(o, s * 10, 0.1, -51.9), 10)
		-- bandeiras
		o:coluna("Mastro", s * 26, -64, 0.3, 26, 0.5, World.cinzaClaro)
		o:enfeite(
			"Bandeira",
			s * 26 + 0.3,
			s * 26 + 7.5,
			21,
			25.4,
			-64.06,
			-63.94,
			if s < 0 then World.verde else World.azul
		)
		o:enfeite("Bandeira", s * 26 + 2.8, s * 26 + 5, 22.1, 24.3, -64.12, -63.88, World.amarelo)
	end
	-- lado sul: gramado com árvores entre o prédio e o estacionamento
	gramado(o, 57, 81.5, -78.5, 27)
	cerca(o, 79.8, 81, -78, 26.4)
	for i, z in { -70, -56, -42, -28, -14, 0, 15 } do
		Moveis.arvore(em(o, if i % 2 == 0 then 65 else 72, 0.3, z, i * 50), 13 + i % 3 * 2, 8)
	end
end

-- Food truck: a janela de atendimento fica em -Z e a cabine em +X.
local function foodTruck(o: Kit.Obra, nome: string, cor: Color3)
	o:caixa("Bau", -8, 5, 1.6, 9.4, -3.2, 3.2, cor)
	o:enfeite("Faixa", -8.05, 5.05, 1.6, 2.6, -3.25, 3.25, World.branco)
	o:caixa("Cabine", 5, 8.6, 1.6, 6.8, -3, 3, World.branco)
	o:enfeite("Parabrisa", 8.2, 8.7, 4.2, 6.4, -2.6, 2.6, World.vidroEscuro)
	o:enfeite("Vidro", 5.6, 7.8, 4.2, 6.2, -3.06, 3.06, World.vidroEscuro)
	o:enfeite("ParaChoque", 8.6, 9, 1.3, 2.2, -3, 3, World.cinza)
	for _, z in { -2.2, 2.2 } do
		o:enfeite("Farol", 8.6, 8.75, 2.6, 3.3, z - 0.5, z + 0.5, World.betula)
	end
	for _, x in { -5, 6.4 } do
		for _, z in { -3, 3 } do
			o:disco("Roda", x, 1.4, z, 2.8, 0.9, World.preto)
			o:disco("Calota", x, 1.4, z, 1.3, 1, World.cinzaClaro)
		end
	end
	-- janela: fundo escuro, chapa, balcão, toldo e cardápio
	o:enfeite("Janela", -6.6, 2, 4.6, 8, -3.3, -3.18, World.preto)
	o:enfeite("Lampada", -6.4, 1.8, 7.6, 7.9, -3.4, -3.28, World.betula, Mat.light)
	for i, c in { World.vermelho, World.amarelo, World.lima } do
		o:enfeite("Molho", -6 + i * 0.7, -5.6 + i * 0.7, 4.6, 5.5, -4, -3.6, c)
	end
	o:caixa("Balcao", -6.8, 2.2, 4.2, 4.6, -4.8, -3.2, World.cinzaClaro)
	em(o, 0, 0, -3.2):toldo(-7, 2.4, 10.4, 3.4, cor, World.branco)
	o:letreiro(nome, -1.5, 10.6, -2.6, 11, 2, World.preto, World.branco)
	o:enfeite("Cardapio", 2.8, 4.6, 4.4, 7.8, -3.3, -3.18, World.preto)
	for i = 0, 3 do
		o:enfeite("Cardapio", 3.1, 4.3, 7 - i * 0.7, 7.15 - i * 0.7, -3.36, -3.28, World.branco)
	end
	o:ponto("food_truck", -2.2, 3, -7.4, 180)
end

local function mesaComGuardaSol(o: Kit.Obra, cor: Color3)
	o:coluna("Mesa", 0, 0, 2.6, 2.95, 4.4, World.branco)
	o:coluna("Pe", 0, 0, 0, 8, 0.35, World.cinza)
	for i = 0, 3 do
		local a = math.pi / 4 + i * math.pi / 2
		o:coluna("Banqueta", math.cos(a) * 3.4, math.sin(a) * 3.4, 0, 1.8, 1.7, cor)
	end
	P.casca(o, { { 3.8, 7.2 }, { 0, 8.8 } }, 8, 0.12, cor)
end

local function pracaDosFoodTrucks(o: Kit.Obra)
	o:caixa("Piso", -81.5, -57, -0.5, 0.1, -79, 27, World.quartzo, Mat.sidewalk)
	for i = 0, 8 do
		local z = -74 + i * 12
		o:enfeite("Faixa", -81.5, -57, 0, 0.14, z - 0.4, z + 0.4, World.terracota)
	end
	-- viram a janela para o prédio (+x); a cabine aponta para os fundos
	foodTruck(em(o, -74, 0.1, -60, -90), "Lanche do Zé", World.vermelho)
	foodTruck(em(o, -74, 0.1, -36, -90), "Tapioca da Praça", World.ciano)
	foodTruck(em(o, -74, 0.1, -12, -90), "Café Coado", World.marrom)
	for i, z in { -68, -56, -44, -32, -20, -8 } do
		mesaComGuardaSol(em(o, -61.4, 0.1, z), if i % 2 == 0 then World.laranja else World.verde)
	end
	for i, p in { { -78, 8 }, { -66, 8 }, { -78, 21 }, { -66, 21 } } do
		o:caixa("Vaso", p[1] - 2.4, p[1] + 2.4, 0, 1.4, p[2] - 2.4, p[2] + 2.4, World.cinzaClaro)
		o:enfeite("Terra", p[1] - 2, p[1] + 2, 1.3, 1.5, p[2] - 2, p[2] + 2, World.marrom, Enum.Material.Ground)
		Moveis.arvore(em(o, p[1], 1.4, p[2], i * 40), 14, 8)
	end
	Moveis.bancoDePraca(em(o, -72, 0.1, 8, 180))
	Moveis.bancoDePraca(em(o, -72, 0.1, 21, 0))
	for _, z in { -74, -26, 2, 25 } do
		Moveis.poste(em(o, -58.2, 0.1, z), 10)
	end
	cerca(o, -82, -80.9, -78, 27)
	-- arco da entrada, virado para a rua
	for _, x in { -80, -58 } do
		o:caixa("Arco", x - 0.6, x + 0.6, 0, 11, -78.6, -77.4, World.preto)
	end
	o:caixa("Arco", -80.6, -57.4, 11, 11.8, -78.6, -77.4, World.preto)
	o:letreiro("PRAÇA DO TRABALHADOR", -69, 12.8, -77.8, 20, 2.2, World.terracota, World.branco)
end

---------------------------------------------------------------------------------------------
-- Pátio de treinamento: um galpão aberto com quatro estações

local function carro(o: Kit.Obra, cor: Color3)
	o:caixa("Carro", -2.8, 2.8, 1, 2.8, -6, 6, cor)
	o:caixa("Carro", -2.4, 2.4, 2.8, 4.6, -2.6, 3.6, cor)
	o:enfeite("Vidro", -2.45, 2.45, 3, 4.3, -2.2, 3.2, World.vidroEscuro)
	o:enfeite("Vidro", -2.1, 2.1, 3, 4.3, -2.7, 3.7, World.vidroEscuro)
	for _, x in { -2.5, 2.5 } do
		for _, z in { -3.8, 3.8 } do
			em(o, x, 1, z, 90):disco("Roda", 0, 0, 0, 2.2, 0.8, World.preto)
		end
		o:enfeite("Farol", x - 0.6 * math.sign(x) - 0.4, x - 0.6 * math.sign(x) + 0.4, 1.9, 2.4, -6.1, -6, World.betula)
		o:enfeite(
			"Lanterna",
			x - 0.5 * math.sign(x) - 0.3,
			x - 0.5 * math.sign(x) + 0.3,
			1.9,
			2.4,
			6,
			6.1,
			World.vermelho
		)
	end
end

local function mecanica(o: Kit.Obra)
	-- elevador de duas colunas com um carro no alto
	for _, x in { -4.6, 4.6 } do
		o:caixa("Elevacao", x - 0.7, x + 0.7, 0, 9.4, -1, 1, World.azul)
		o:enfeite(
			"Elevacao",
			x - x / 4.6 * 3 - 1.4,
			x - x / 4.6 * 3 + 2.4 - (x + 4.6) / 9.2,
			3.6,
			4,
			-0.4,
			0.4,
			World.amarelo
		)
	end
	carro(em(o, 0, 3.4, 0), World.laranja)
	o:caixa("Bancada", -9, -5.8, 0, 3.2, 6, 12, World.vermelho)
	o:enfeite("Tampo", -9.2, -5.6, 3.2, 3.5, 5.8, 12.2, World.cinza)
	for i = 0, 2 do
		o:enfeite("Gaveta", -5.8, -5.7, 0.4 + i, 1.2 + i, 6.4, 11.6, World.cinzaClaro)
	end
	for i = 0, 2 do
		em(o, 7.6, 0.45 + i * 0.85, 10):coluna("Pneu", 0, 0, -0.4, 0.4, 2.8, World.preto)
	end
end

local function carpintaria(o: Kit.Obra)
	o:caixa("Bancada", -4, 4, 2.6, 3.1, -2.4, 0.4, World.carvalho)
	for _, x in { -3.6, 3.2 } do
		o:caixa("Pe", x, x + 0.5, 0, 2.6, -2.2, 0.2, World.abeto)
	end
	o:enfeite("Serra", -0.1, 0.1, 3.1, 4.3, -1.8, -0.4, World.pedra)
	o:enfeite("Tabua", -3.4, -0.6, 3.1, 3.3, -1.6, -0.6, World.betula)
	for n = 0, 2 do
		for i = 0, 3 - n do
			local x = -3 + i * 2 + n
			o:em(CFrame.new(x, 1 + n * 1.75, 9.4)):disco("Tora", 0, 0, 0, 1.95, 7, World.marrom, true)
			o:disco("Tora", x, 1 + n * 1.75, 9.4, 1.4, 7.1, World.betula)
		end
	end
	for i = 0, 4 do
		o:enfeite("Tabua", 6, 8.8, i * 0.4, i * 0.4 + 0.32, 3, 12, if i % 2 == 0 then World.carvalho else World.betula)
	end
end

local function construcao(o: Kit.Obra)
	-- parede de tijolos pela metade, andaime e saco de cimento
	for i = 0, 4 do
		local w = 7 - i * 1.3
		o:caixa("Tijolos", -7, -7 + w * 1.7, i * 1.2, i * 1.2 + 1.14, 8, 9.4, World.tijolo)
		o:enfeite("Massa", -7, -7 + w * 1.7, i * 1.2 + 1.1, i * 1.2 + 1.22, 8.1, 9.3, World.cinzaClaro)
	end
	for _, x in { -6.6, 2.6 } do
		for _, z in { 4, 7 } do
			o:enfeite("Andaime", x - 0.15, x + 0.15, 0, 8.4, z - 0.15, z + 0.15, World.amarelo)
		end
	end
	o:caixa("Andaime", -7, 3, 5, 5.3, 3.8, 7.2, World.carvalho)
	for i = 0, 2 do
		o:caixa("Cimento", 5 - i % 2 * 0.3, 8 - i % 2 * 0.3, i * 0.8, i * 0.8 + 0.76, 7, 9, World.cinzaClaro)
	end
	for _, x in { -5, 0, 5 } do
		o:caixa("Cone", x - 0.6, x + 0.6, 0, 0.2, -3.6, -2.4, World.preto)
		o:coluna("Cone", x, -3, 0.2, 1, 0.9, World.laranja, false)
		o:coluna("Cone", x, -3, 1, 1.5, 0.65, World.branco, false)
		o:coluna("Cone", x, -3, 1.5, 2.2, 0.4, World.laranja, false)
	end
end

local function socorros(o: Kit.Obra)
	for _, x in { -4.4, 3.4 } do
		o:caixa("Maca", x - 1.5, x + 1.5, 2.2, 2.6, -1, 6.4, World.cinzaClaro)
		o:caixa("Maca", x - 1.4, x + 1.4, 2.6, 3, -0.8, 6.2, World.branco)
		o:enfeite("Travesseiro", x - 1, x + 1, 3, 3.4, 4.6, 6, World.azulClaro)
		for _, dx in { -1.2, 1.2 } do
			for _, z in { -0.6, 6 } do
				o:enfeite("Pe", x + dx - 0.1, x + dx + 0.1, 0, 2.2, z - 0.1, z + 0.1, World.cinza)
			end
		end
	end
	-- boneco de treino numa das macas
	local b = World.arenito
	o:enfeite("Boneco", -5.3, -3.5, 3, 3.9, 1.6, 4.2, World.azul)
	o:enfeite("Boneco", -4.9, -3.9, 3.2, 4.2, 4.3, 5.3, b)
	o:enfeite("Boneco", -5.2, -4.5, 3, 3.6, -0.6, 1.6, World.cinza)
	o:enfeite("Boneco", -4.3, -3.6, 3, 3.6, -0.6, 1.6, World.cinza)
	o:caixa("Armario", -3, 3, 0, 6.4, 11, 12.4, World.branco)
	o:enfeite("Cruz", -0.4, 0.4, 3, 5.4, 10.9, 11, World.verde)
	o:enfeite("Cruz", -1.2, 1.2, 3.8, 4.6, 10.88, 11, World.verde)
end

Patio.ESTACOES = { "Mecânica", "Carpintaria", "Construção", "Primeiros socorros" }

local function patioDeTreino(o: Kit.Obra)
	local x0, x1, z0, z1 = -80, 8, 45, 75
	o:caixa("Piso", x0, x1, -0.5, 0.12, z0, z1, World.cinza, Mat.sidewalk)
	-- estrutura de aço branca com cobertura em duas águas
	local vao = (x1 - x0) / 4
	for i = 0, 4 do
		local x = math.clamp(x0 + i * vao, x0 + 0.6, x1 - 0.6)
		for _, z in { z0 + 0.6, z1 - 0.6 } do
			o:caixa("Pilar", x - 0.5, x + 0.5, 0, 14, z - 0.5, z + 0.5, World.branco)
		end
		local meio = (z0 + z1) / 2
		o:barra("Viga", Vector3.new(x, 13.8, z0 + 0.6), Vector3.new(x, 18, meio), 0.6, 0.8, World.branco)
		o:barra("Viga", Vector3.new(x, 13.8, z1 - 0.6), Vector3.new(x, 18, meio), 0.6, 0.8, World.branco)
		o:barra("Viga", Vector3.new(x, 13.8, z0 + 0.6), Vector3.new(x, 13.8, z1 - 0.6), 0.4, 0.4, World.branco)
		if i > 0 and i < 4 then
			o:caixa("Mureta", x - 0.3, x + 0.3, 0, 3.4, z0 + 12, z1 - 1.2, World.branco)
			o:enfeite("Mureta", x - 0.45, x + 0.45, 3.4, 3.7, z0 + 12, z1 - 1.2, World.verde)
		end
	end
	local meio = (z0 + z1) / 2
	for _, z in { z0 - 1, z1 + 1 } do
		o:barra(
			"Telha",
			Vector3.new((x0 + x1) / 2, 14.2, z),
			Vector3.new((x0 + x1) / 2, 18.6, meio),
			x1 - x0 + 2,
			0.4,
			World.verde
		)
	end
	o:enfeite("Cumeeira", x0 - 1, x1 + 1, 18.4, 19.1, meio - 0.7, meio + 0.7, World.branco)
	o:caixa("Parede", x0, x1, 0, 14, z1 - 0.4, z1, World.tijolo)
	o:letreiro("PÁTIO DE TREINAMENTO", (x0 + x1) / 2, 15.6, z0 - 0.4, 28, 2.6, World.verde, World.branco)
	local obras = { mecanica, carpintaria, construcao, socorros }
	for i, nome in Patio.ESTACOES do
		-- quem chega olha para +Z: a primeira estação fica à esquerda dele (+x)
		local x = x1 - (i - 0.5) * vao
		obras[i](em(o, x, 0.12, z0 + 15))
		o:letreiro(nome, x, 11.6, z0 + 0.3, 12, 1.8, World.preto, World.branco)
		o:luminaria(x, 13.6, z0 + 14, 8, 1.4, 26, 0.4)
		o:enfeite("Faixa", x - 9, x + 9, 0.1, 0.18, z0 + 7, z0 + 7.5, World.amarelo)
		o:ponto("treino", x, 3, z0 + 5, 180)
	end
end

local function descanso(o: Kit.Obra)
	-- caminho dos fundos: do estacionamento até a porta e o pátio
	o:caixa("Caminho", -81.5, 82, -0.5, 0.09, 28.5, 44.5, World.quartzo, Mat.sidewalk)
	gramado(o, 15.5, 81.5, 46, 78.5)
	gramado(o, -38, 54, 30, 35)
	cerca(o, -36, 52, 31, 32.2)
	-- pergolado com mesas
	o:caixa("Deque", 24, 58, 0, 0.6, 54, 72, World.carvalho, Enum.Material.WoodPlanks)
	for _, x in { 25, 41, 57 } do
		for _, z in { 55, 71 } do
			o:caixa("Pilar", x - 0.4, x + 0.4, 0.6, 10, z - 0.4, z + 0.4, World.abeto)
		end
	end
	for _, z in { 55, 71 } do
		o:enfeite("Viga", 23, 59, 10, 10.8, z - 0.4, z + 0.4, World.abeto)
	end
	for i = 0, 11 do
		local x = 24.5 + i * 3
		o:enfeite("Ripa", x - 0.2, x + 0.2, 10.8, 11.4, 53, 73, World.abeto)
	end
	for i = 0, 3 do
		o:enfeite("Trepadeira", 26 + i * 8, 31 + i * 8, 11.3, 12, 56 + i % 2 * 8, 62 + i % 2 * 8, World.folha, GRAMA)
	end
	for _, x in { 33, 49 } do
		o:caixa("Mesa", x - 4, x + 4, 3.2, 3.6, 61.4, 64.6, World.carvalho)
		o:enfeite("Pe", x - 3, x + 3, 0.6, 3.2, 62.6, 63.4, World.abeto)
		for _, z in { 59.4, 65.4 } do
			o:caixa("Banco", x - 4, x + 4, 2, 2.4, z, z + 1.2, World.carvalho)
			o:enfeite("Pe", x - 3, x + 3, 0.6, 2, z + 0.4, z + 0.8, World.abeto)
		end
	end
	o:caixa("Degrau", 36, 46, 0, 0.35, 45, 54, World.quartzo, Mat.sidewalk)
	for i, p in { { 20, 58 }, { 20, 72 }, { 66, 52 }, { 74, 62 }, { 66, 73 } } do
		Moveis.arvore(em(o, p[1], 0.3, p[2], i * 33), 15 + i % 2 * 3, 9)
	end
	Moveis.canteiro(em(o, 27, 0.3, 49), 14, 3, FLORES)
	Moveis.canteiro(em(o, 55, 0.3, 49), 14, 3, FLORES)
	for _, x in { -60, -36, 30, 62 } do
		Moveis.poste(em(o, x, 0.1, 43.4), 10)
	end
	cerca(o, 15.5, 82, 78.6, 79.8)
	cerca(o, -82, 8, 78.6, 79.8)
	cerca(o, 80.4, 81.6, 47, 78.6)
	cerca(o, -82, -80.9, 45, 78.6)
end

-- Parquinho: balanço, escorregador e gangorra num piso de borracha.
local function parquinho(o: Kit.Obra)
	o:caixa("Borracha", -17, 17, 0.2, 0.5, -8, 8, World.terracota)
	local b = em(o, -10, 0.5, 0)
	for _, x in { -4.6, 4.6 } do
		for _, z in { -2.4, 2.4 } do
			b:barra("Balanco", Vector3.new(x, 0, z), Vector3.new(x, 8, 0), 0.4, 0.4, World.azul)
		end
	end
	b:barra("Balanco", Vector3.new(-4.8, 8, 0), Vector3.new(4.8, 8, 0), 0.4, 0.4, World.azul)
	for _, x in { -2.2, 2.2 } do
		for _, dx in { -0.8, 0.8 } do
			b:enfeite("Corrente", x + dx - 0.06, x + dx + 0.06, 1.8, 8, -0.06, 0.06, World.cinza)
		end
		b:caixa("Assento", x - 1, x + 1, 1.6, 1.85, -0.5, 0.5, World.preto)
	end
	local e = em(o, 4, 0.5, 0)
	e:caixa("Torre", -1.8, 1.8, 5, 5.4, -1.8, 1.8, World.carvalho)
	for _, x in { -1.6, 1.6 } do
		for _, z in { -1.6, 1.6 } do
			e:caixa("Torre", x - 0.2, x + 0.2, 0, 9, z - 0.2, z + 0.2, World.amarelo)
		end
	end
	e:enfeite("Teto", -2.2, 2.2, 9, 9.5, -2.2, 2.2, World.vermelho)
	e:lance(-1.2, 1.2, 7, 1.8, 0, 5.4, nil, World.amarelo)
	e:barra("Escorregador", Vector3.new(0, 5.3, -1.8), Vector3.new(0, 0.5, -7.6), 2.2, 0.3, World.vermelho)
	local g = em(o, 12, 0.5, 0)
	g:caixa("Gangorra", -0.5, 0.5, 0, 1.6, -0.5, 0.5, World.azul)
	g:barra("Gangorra", Vector3.new(0, 0.9, -5), Vector3.new(0, 2.7, 5), 1, 0.3, World.amarelo)
end

-- O triângulo entre o lote e a Rua das Mansões (a rua faz curva e se afasta para o norte).
local function bosque(o: Kit.Obra)
	gramado(o, -80, -22, 80, 113)
	gramado(o, -22, 24, 80, 105)
	gramado(o, 24, 80, 80, 89)
	o:caixa("Trilha", 8.5, 14.5, -0.5, 0.5, 44.5, 99, World.arenito, Mat.sidewalk)
	o:caixa("Trilha", -74, 8.5, 0.3, 0.5, 94, 99, World.arenito, Mat.sidewalk)
	parquinho(em(o, -48, 0.1, 86))
	for i, p in
		{
			{ -76, 84 },
			{ -76, 106 },
			{ -62, 107 },
			{ -48, 106 },
			{ -34, 107 },
			{ -24, 84 },
			{ -14, 101.6 },
			{ -10, 86 },
			{ 2, 87 },
			{ 19, 100 },
			{ 19, 85 },
			{ 32, 84.5 },
			{ 44, 84.5 },
			{ 56, 84.5 },
			{ 68, 84.5 },
		}
	do
		Moveis.arvore(em(o, p[1], 0.3, p[2], i * 47), 14 + i % 3 * 3, 8 + i % 2 * 2)
	end
	for _, x in { -60, -36, -4 } do
		Moveis.bancoDePraca(em(o, x, 0.4, 100.6))
		Moveis.poste(em(o, x + 6, 0.4, 100.6), 10)
	end
	Moveis.canteiro(em(o, -17, 0.3, 90), 6, 3, FLORES)
end

function Patio.construir(o: Kit.Obra)
	jardim(o)
	pracaDosFoodTrucks(o)
	patioDeTreino(o)
	descanso(o)
	bosque(o)
end

return Patio
