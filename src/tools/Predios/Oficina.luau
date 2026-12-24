--!strict
-- Oficina (VOX-31, refeita em 24/12 a pedido do dono), na zona industrial, longe da
-- Concessionária: galpão fundo de concreto e chapa preta, com o pé-direito de dois andares. Um
-- corredor central atravessa o prédio e cada etapa do carro tem o seu canto: pneus e alinhamento
-- na entrada, conserto (4 elevadores e bancadas) à esquerda, tunagem e pintura à direita. Do
-- lado de fora, o pátio com o guincho e o depósito de pneus gradeado, com sucata e lixo.
--
-- Coordenadas: z = 0 na beira do lote (a rua em -Z), +z para os fundos; x = 0 no meio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Carros = require(script.Parent.CarrosPecas)
local E = require(script.Parent.EmpresaCasco)
local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local L = require(script.Parent.LixoPecas)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Q = require(script.Parent.EmpresaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local U = require(script.Parent.UrbanoPecas)

local World = Style.World
local Mat = Style.Material
local em = P.em

local O = {}

O.LARGURA, O.FUNDO = 160, 124
O.X0, O.X1 = -78, 50
O.Z0, O.Z1 = 34, 120
O.ALTO = 24
O.BOXES = { 69, 83.5, 98, 112 } -- z do meio de cada elevador (os carros entram pelo corredor)
O.BOX_X = -28
O.CORREDOR = { -12, 14 }
O.CABINE = { 64, 90 } -- cabine de pintura (z)
O.DEPOSITO = { 53, 79, 34, 104 } -- pneus ao ar livre: x0, x1, z0, z1
O.CALCADA = 13

local PISO = E.PISO
local X0, X1, Z0, Z1, ALTO = O.X0, O.X1, O.Z0, O.Z1, O.ALTO
local C0, C1 = O.CORREDOR[1], O.CORREDOR[2]
local CONCRETO = World.pedra:Lerp(World.cinzaClaro, 0.4)
local CLARO = World.pedra:Lerp(World.branco, 0.45)
local PRETO = World.preto:Lerp(World.cinza, 0.5)
local CHAPA = World.cinza:Lerp(World.preto, 0.25)
local ACO = World.pedra:Lerp(World.branco, 0.25)
local ESCURO = E.ESCURO
local OLEO = World.cinza:Lerp(World.preto, 0.15)
local COR = World.amarelo -- só nos avisos: braços, linhas e números
local MEIO = 12 -- altura do concreto; daí para cima, chapa
local REC = -50 -- parede entre a recepção e o setor de pneus
local Z_REC = 60
local SALAS = -58 -- parede do vestiário e do estoque
local Z_EST = 80
local PORTAO = PISO + 14
local PORTOES = { { -31, 7 }, { 1, 9 } } -- meio e meia largura

-- Elevador de duas colunas; os braços ficam em `alto`. O carro, se houver, vem por cima.
local function elevador(o: Kit.Obra, alto: number)
	for _, s in { -1, 1 } do
		local x = s * 5
		o:caixa("Coluna", x - 0.55, x + 0.55, PISO, 12.6, -0.8, 0.8, PRETO)
		o:caixa("Sapata", x - 1, x + 1, PISO, PISO + 0.25, -1.6, 1.6, World.cinza)
		o:enfeite("Trilho", x - s * 0.62 - 0.08, x - s * 0.62 + 0.08, 0.4, 12.2, -0.4, 0.4, World.cinza)
		o:caixa("Carro", x - s * 0.9 - 0.4, x - s * 0.9 + 0.4, alto - 0.2, alto + 1.6, -0.9, 0.9, ESCURO)
		for _, z in { -4, 4 } do
			local a, b = Vector3.new(s * 4.2, alto, z * 0.15), Vector3.new(s * 2.2, alto, z)
			o:barra("Braco", a, b, 0.45, 0.35, World.amarelo)
			o:coluna("Apoio", s * 2.2, z, alto, alto + 0.45, 0.9, ESCURO, false)
		end
	end
	o:caixa("Travessa", -5.5, 5.5, 12.6, 13.2, -0.5, 0.5, PRETO)
	o:caixa("Comando", 5.6, 6, 3.4, 5.4, -0.6, 0.6, ESCURO)
	o:enfeite("Botao", 6, 6.08, 4.6, 5, -0.4, 0, World.lima)
	o:enfeite("Botao", 6, 6.08, 3.8, 4.2, -0.4, 0, World.vermelho)
end

-- Carrinho de ferramentas com gavetas.
local function carrinho(o: Kit.Obra, cor: Color3)
	o:caixa("Carrinho", -1.6, 1.6, 0.5, 3.4, -0.9, 0.9, cor)
	o:enfeite("Tampo", -1.7, 1.7, 3.4, 3.6, -1, 1, ESCURO)
	for i = 0, 3 do
		o:enfeite("Gaveta", -1.4, 1.4, 0.8 + i * 0.65, 1.3 + i * 0.65, -0.96, -0.9, ESCURO)
		o:enfeite("Puxador", -0.8, 0.8, 1.1 + i * 0.65, 1.2 + i * 0.65, -1.02, -0.96, ACO)
	end
	for _, x in { -1.2, 1.2 } do
		o:enfeite("Rodizio", x - 0.25, x + 0.25, 0, 0.5, -0.7, -0.2, World.preto)
		o:enfeite("Rodizio", x - 0.25, x + 0.25, 0, 0.5, 0.2, 0.7, World.preto)
	end
	o:enfeite("Chave", -1.1, 0.3, 3.6, 3.7, -0.3, -0.1, ACO)
	o:enfeite("Chave", 0.2, 1.2, 3.6, 3.7, 0.2, 0.45, World.vermelho)
end

local function pneu(o: Kit.Obra, x: number, y: number, z: number, deitado: boolean)
	if deitado then
		o:coluna("Pneu", x, z, y, y + 0.95, 2.7, ESCURO, false)
		o:coluna("Miolo", x, z, y + 0.95, y + 0.98, 1.4, World.cinza, false)
	else
		local cf = o.cf * CFrame.new(x, y, z) * CFrame.Angles(0, math.pi / 2, 0)
		Pecas.cilindro(o.pai, "Pneu", 2.7, 0.95, cf, ESCURO, Mat.built, false)
		Pecas.cilindro(o.pai, "Miolo", 1.4, 1, cf, World.cinza, Mat.built, false)
	end
end

-- Estante de pneus em pé (costas em z = 0).
local function estanteDePneus(o: Kit.Obra, largura: number)
	local m = largura / 2
	for i = 0, 2 do
		local y = 0.6 + i * 3.2
		o:caixa("Prateleira", -m, m, y, y + 0.25, -2.8, 0, PRETO)
		for k = 0, math.floor(largura / 1.15) - 1 do
			local cf = o.cf * CFrame.new(-m + 0.8 + k * 1.15, y + 1.6, -1.4)
			Pecas.cilindro(o.pai, "Pneu", 2.7, 0.95, cf, ESCURO, Mat.built, false)
		end
	end
	for _, x in { -m, m } do
		o:caixa("Montante", x - 0.15, x + 0.15, 0, 10, -2.8, 0, PRETO)
	end
end

---------------------------------------------------------------------------------------------
-- Casco

local function paredes(o: Kit.Obra)
	local porta = { -66, -60, PISO, 9 }
	local vidro = { -75, -53, 3.4, 9.6 }
	local frente: { Kit.Vao } = { porta, vidro }
	for _, q in PORTOES do
		table.insert(frente, { q[1] - q[2], q[1] + q[2], PISO, PORTAO })
	end
	local vitrine = { 18, 46, 3, 10 } -- a tunagem aparece da rua
	table.insert(frente, vitrine)
	local tras: { Kit.Vao } = { { -3, 3, PISO, 9 } }
	for _, x in { -66, -44, -26, 22, 40 } do
		table.insert(tras, { x - 6, x + 6, 16, 21 })
	end
	local esq: { Kit.Vao } = { { 40, 54, 4, 9 }, { 64, 78, 16, 21 }, { 86, 100, 16, 21 } }
	local lateral = { 48, 53, PISO, 9 } -- da tunagem para o depósito de pneus
	local dir: { Kit.Vao } = { lateral, { 64, 78, 16, 21 }, { 86, 100, 16, 21 } }
	for _, q in { { PISO, MEIO, CONCRETO }, { MEIO, ALTO, CHAPA } } do
		local a, b, cor = q[1] :: number, q[2] :: number, q[3] :: Color3
		o:parede("x", Z0 + 0.5, X0, X1, a, b, 1, cor, frente, CLARO)
		o:parede("x", Z1 - 0.5, X0, X1, a, b, 1, CLARO, tras, cor)
		o:parede("z", X0 + 0.5, Z0 + 1, Z1 - 1, a, b, 1, cor, esq, CLARO)
		o:parede("z", X1 - 0.5, Z0 + 1, Z1 - 1, a, b, 1, CLARO, dir, cor)
	end
	M.vidraca(o, "x", Z0 + 0.5, vidro, 4.4, { { porta[1], porta[2], 3.4, 9 } })
	M.portaDeVidro(o, "x", Z0 + 0.5, porta)
	M.vidraca(o, "x", Z0 + 0.5, vitrine, 4.7)
	M.porta(o, "x", Z1 - 0.5, tras[1], true)
	for i = 2, #tras do
		M.vidraca(o, "x", Z1 - 0.5, tras[i], 3)
	end
	for _, v in esq do
		M.vidraca(o, "z", X0 + 0.5, v, 3.5)
	end
	M.porta(o, "z", X1 - 0.5, lateral)
	for i = 2, 3 do
		M.vidraca(o, "z", X1 - 0.5, dir[i], 3.5)
	end
	-- pilares de concreto e nervuras da chapa
	for _, x in { -77.2, -50, -40.5, -21.5, -10.6, 12.6, 49.2 } do
		o:caixa("Pilar", x - 1, x + 1, 0, ALTO + 0.4, Z0 - 0.7, Z0, World.pedra)
	end
	for i = 0, 41 do
		local x = X0 + 2 + i * 3
		o:enfeite("Nervura", x - 0.15, x + 0.15, MEIO + 0.5, ALTO, Z0 - 0.2, Z0, PRETO)
		o:enfeite("Nervura", x - 0.15, x + 0.15, MEIO + 0.5, ALTO, Z1, Z1 + 0.2, PRETO)
	end
	for i = 0, 27 do
		local z = Z0 + 2 + i * 3
		o:enfeite("Nervura", X0 - 0.2, X0, MEIO + 0.5, ALTO, z - 0.15, z + 0.15, PRETO)
		o:enfeite("Nervura", X1, X1 + 0.2, MEIO + 0.5, ALTO, z - 0.15, z + 0.15, PRETO)
	end
	o:enfeite("Cinta", X0 - 0.3, X1 + 0.3, MEIO, MEIO + 0.5, Z0 - 0.35, Z0, World.pedra)
	-- marcas de uso: escorridos no concreto
	for i, x in { -73, -56, -47, -18, -14.6, 16, 30, 47 } do
		local h = 2 + i * 7 % 5
		o:enfeite("Escorrido", x - 0.5, x + 0.4, MEIO - h, MEIO, Z0 - 0.04, Z0, CONCRETO:Lerp(World.preto, 0.28))
	end
	for i, x in { -70, -44, -24, 15, 36 } do
		o:enfeite("Encardido", x - 3, x + 2, 0, 0.8 + i % 3 * 0.4, Z0 - 0.03, Z0, CONCRETO:Lerp(World.preto, 0.35))
	end
	o:caixa("Marquise", -76, -51.6, 11, 11.6, Z0 - 4, Z0 - 0.7, PRETO)
	-- portões de enrolar, abertos
	local noite = o:grupo("LuzDaFrente")
	for i, q in PORTOES do
		local x, m = q[1], q[2]
		o:caixa("Tambor", x - m - 0.5, x + m + 0.5, PORTAO, PORTAO + 2, Z0 + 1, Z0 + 3, PRETO)
		for k = 0, 2 do
			o:enfeite("Portao", x - m, x + m, PORTAO - 0.4 - k * 0.45, PORTAO - k * 0.45, Z0 + 0.3, Z0 + 0.6, ACO)
		end
		for _, s in { -1, 1 } do
			local a = x + s * m
			o:enfeite("Trilho", a - 0.25, a + 0.25, PISO, PORTAO, Z0 - 0.15, Z0 + 1.2, PRETO)
			for k = 0, 3 do
				local tom = if k % 2 == 0 then COR else PRETO
				o:enfeite("Zebrado", a - 0.32, a + 0.32, PISO + k * 1.2, PISO + 1.2 + k * 1.2, Z0 - 0.25, Z0 - 0.1, tom)
			end
		end
		o:letreiro(tostring(i), x, PORTAO + 1.6, Z0 - 0.4, 3, 2, PRETO, World.branco)
		local l = noite:enfeite("Lampada", x - 2, x + 2, PORTAO + 3.2, PORTAO + 3.6, Z0 - 1.2, Z0 - 0.4, World.quartzo)
		PatioPecas.luz(l, 30, 0.6)
	end
	PatioPecas.luz(noite:enfeite("Lampada", -65, -61, 10.88, 11, Z0 - 2.8, Z0 - 1.8, World.quartzo), 18, 0.5)
	PatioPecas.luz(noite:enfeite("Lampada", 28, 34, 11, 11.4, Z0 - 1, Z0 - 0.3, World.quartzo), 22, 0.5)
	PatioPecas.noite(noite)
end

-- Telhado em dentes de serra, com o vidro virado para a rua.
local function telhado(o: Kit.Obra)
	local g = o:grupo("Telhado")
	local y, sobe, passo = ALTO + 0.7, 6, 17
	g:caixa("Laje", X0, X1, ALTO, y, Z0, Z1, CHAPA)
	for i = 0, 4 do
		local z0 = Z0 + 1 + i * passo
		Pecas.cunha(
			g.pai,
			"Dente",
			Vector3.new(X1 - X0 - 2, sobe, passo - 0.6),
			g.cf * CFrame.new((X0 + X1) / 2, y + sobe / 2, z0 + passo / 2) * CFrame.Angles(0, math.pi, 0),
			CHAPA,
			Mat.built,
			true
		)
		g:enfeite(
			"VidroDoDente",
			X0 + 3,
			X1 - 3,
			y + 1.4,
			y + sobe - 0.7,
			z0 + 0.1,
			z0 + 0.32,
			World.vidroEscuro,
			Mat.glass
		)
		for k = 0, 10 do
			local x = X0 + 3 + k * 12.2
			g:enfeite("Montante", x - 0.2, x + 0.2, y + 1.2, y + sobe - 0.5, z0, z0 + 0.3, PRETO)
		end
	end
	-- platibanda da frente com o letreiro
	g:caixa("Platibanda", X0 - 0.3, X1 + 0.3, ALTO, ALTO + 3, Z0 - 0.4, Z0 + 0.8, PRETO)
	for _, x in { X0, X1 - 0.8 } do
		g:caixa("Platibanda", x - 0.1, x + 0.9, ALTO, ALTO + 2, Z0 + 0.8, Z1, PRETO)
	end
	g:letreiroGrande("OFICINA VOXEL", -31, 20.4, Z0 - 0.75, 36, 4.6, CHAPA, World.quartzo)
	for _, q in { { 42, 78 }, { 34, 78 } } do
		g:coluna("Chamine", q[1], q[2], y, y + 13, 2.8, ACO)
		g:coluna("Chamine", q[1], q[2], y + 13, y + 13.6, 1.6, PRETO, false)
		g:coluna("Chamine", q[1], q[2], y + 13.6, y + 14, 4, ACO, false)
	end
end

local function forro(o: Kit.Obra)
	local g = o:grupo("Forro")
	for i = 1, 5 do
		local z = Z0 + 3 + i * 13.4
		g:enfeite("Tesoura", X0 + 1, X1 - 1, ALTO - 0.4, ALTO, z - 0.35, z + 0.35, PRETO)
		g:enfeite("Tesoura", X0 + 1, X1 - 1, ALTO - 3, ALTO - 2.6, z - 0.25, z + 0.25, PRETO)
		for j = 0, 13 do
			local a, b = X0 + 1 + j * 9, X0 + 1 + (j + 1) * 9
			local ya, yb = ALTO - 0.3, ALTO - 2.8
			if j % 2 == 1 then
				ya, yb = yb, ya
			end
			g:barra("Tesoura", Vector3.new(a, ya, z), Vector3.new(b, yb, z), 0.3, 0.3, PRETO)
		end
	end
	-- luminárias penduradas, na altura de clarear o chão
	for _, z in { 47, 69, 83.5, 98, 112 } do
		for _, x in { -46, -28, 1 } do
			g:luminaria(x, 17, z, 7, 1, 30, 0.34, true)
			for _, s in { -3, 3 } do
				g:enfeite("Cabo", x + s - 0.05, x + s + 0.05, 17, ALTO, z - 0.05, z + 0.05, PRETO)
			end
		end
	end
	for _, q in { { 25, 42 }, { 39, 42 }, { 25, 55 }, { 39, 55 } } do
		g:luminaria(q[1], 17, q[2], 7, 1, 28, 0.34, true)
		g:enfeite("Cabo", q[1] - 0.05, q[1] + 0.05, 17, ALTO, q[2] - 0.05, q[2] + 0.05, PRETO)
	end
	-- duto de ventilação sobre o corredor
	g:enfeite("Duto", 5, 8, ALTO - 6, ALTO - 3.2, Z0 + 4, Z1 - 4, ACO)
	for i = 0, 6 do
		local z = Z0 + 8 + i * 11.6
		g:enfeite("Duto", 4.9, 8.1, ALTO - 6.1, ALTO - 3.1, z, z + 0.4, PRETO)
	end
end

---------------------------------------------------------------------------------------------
-- Setores

local function mancha(o: Kit.Obra, x: number, z: number, d: number)
	o:coluna("Mancha", x, z, PISO, PISO + 0.03, d, OLEO, false)
	o:coluna("Mancha", x + d * 0.4, z + d * 0.3, PISO, PISO + 0.025, d * 0.55, OLEO, false)
end

-- Placa do setor, pendurada e virada para o corredor ou para a entrada.
local function setor(o: Kit.Obra, texto: string)
	o:letreiro(texto, 0, 14.6, 0.2, 9, 1.9, PRETO, World.quartzo)
	for _, s in { -4, 4 } do
		o:enfeite("Cabo", s - 0.06, s + 0.06, 15.5, ALTO, -0.06, 0.06, PRETO)
	end
end

local function corredor(o: Kit.Obra)
	local g = o:grupo("Corredor")
	for _, x in { C0, C1 } do
		for i = 0, 13 do
			local z = Z0 + 3 + i * 6
			g:enfeite("Linha", x - 0.15, x + 0.15, PISO, PISO + 0.04, z, z + 4, COR)
		end
	end
	for _, q in { { -3, 52, 3 }, { 6, 74, 2.2 }, { -5, 93, 3.6 }, { 3, 108, 2.6 } } do
		mancha(g, q[1], q[2], q[3])
	end
	-- ralo no meio, até o fundo
	g:enfeite("Ralo", 0.6, 1.4, PISO, PISO + 0.03, Z0 + 4, Z1 - 6, ESCURO)
end

-- Entrada da esquerda: rampa de alinhamento, desmontadora, balanceadora e pneus novos.
local function pneus(o: Kit.Obra)
	local g = o:grupo("Pneus")
	setor(em(g, -31, 0, 40, 0), "PNEUS")
	local r = em(g, -31, PISO, 48.5)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 1.9, 4)
		r:caixa("Rampa", a, b, 0, 1.4, -9.5, 9.5, PRETO)
		r:enfeite("Friso", a, b, 1.4, 1.45, -9.5, -9, COR)
		r:enfeite("Friso", a, b, 1.4, 1.45, 9, 9.5, COR)
		r:caixa("Alvo", s * 6 - 0.3, s * 6 + 0.3, 0, 5, -8.6, -8, ACO)
		r:enfeite("Alvo", s * 6 - 0.8, s * 6 + 0.8, 3.2, 5, -8.9, -8.6, World.quartzo)
	end
	Carros.carro(em(g, -31, PISO + 1.4, 49, 0), "pixel", World.branco)
	g:ponto("pneus", -21, 3, 48, 90)
	-- desmontadora e balanceadora
	local d = em(g, -46, PISO, 44, -90)
	d:caixa("Desmontadora", -1.6, 1.6, 0, 2.4, -1.6, 1.6, CHAPA)
	d:coluna("Prato", 0, 0, 2.4, 2.8, 2.6, ACO, false)
	d:coluna("Pneu", 0, 0, 2.8, 3.75, 2.7, ESCURO, false)
	d:caixa("Coluna", -0.4, 0.4, 2.4, 7.4, 1.4, 2.1, PRETO)
	d:enfeite("Braco", -0.25, 0.25, 6.8, 7.3, -0.6, 1.4, COR)
	d:enfeite("Braco", -0.2, 0.2, 4.2, 6.8, -0.6, -0.2, ACO)
	local b = em(g, -46, PISO, 52, -90)
	b:caixa("Balanceadora", -1.8, 1.8, 0, 3.4, -0.4, 1.4, World.pedra)
	b:enfeite("Tela", -1.1, 1.1, 3.6, 5.2, 0.8, 1, PRETO)
	b:disco("Pneu", 0, 2.6, -1.2, 2.7, 0.9, ESCURO)
	b:disco("Aro", 0, 2.6, -1.25, 1.6, 0.9, ACO)
	estanteDePneus(em(g, -40.5, PISO, Z_REC + 0.6), 13)
	carrinho(em(g, -17, PISO, 57, 100), CHAPA)
	for k = 0, 3 do
		pneu(g, -16, PISO + k * 0.96, 38.5, true)
	end
end

-- Quatro elevadores em fila; atrás de cada um, espaço de trabalho até as bancadas.
local function conserto(o: Kit.Obra)
	local g = o:grupo("Conserto")
	setor(em(g, C0 - 1.6, 0, 76, -90), "CONSERTO")
	local obras = { { "rancho", 5.8 }, { "aurora", 3.4 }, { nil, 0.7 }, { "serrano", 5.8 } } :: { { any } }
	for i, z in O.BOXES do
		local b = em(g, O.BOX_X, 0, z, 90)
		local alto = obras[i][2] :: number
		elevador(b, alto)
		if obras[i][1] then
			local ficha = Carros.FICHAS[obras[i][1]]
			Carros.carro(em(b, 0, alto + 0.45 - ficha.chao, 0), obras[i][1])
		end
		-- box pintado no chão, com o número
		if i < 4 then
			g:enfeite("Linha", -41, C0 - 1, PISO, PISO + 0.04, z + 7.1, z + 7.35, COR)
		end
		local n = em(g, C0 - 3.4, 0, z, -90)
		local placa = n:enfeite("NumeroDoBox", -1.6, 1.6, PISO, PISO + 0.05, -1.6, 1.6, PRETO)
		Pecas.escrever(placa, tostring(i), COR, { Enum.NormalId.Top })
		b:ponto("elevador", 0, 3, 13, 0):SetAttribute("numero", i)
		carrinho(
			em(g, -42.6, PISO, z + (if i % 2 == 0 then 3.6 else -3.6), 80 + i * 9),
			if i % 2 == 0 then CHAPA else World.vermelho
		)
	end
	for _, q in { { -30, 99, 3 }, { -24, 96, 1.8 }, { -46, 88, 2.4 }, { -26, 82, 2 } } do
		mancha(g, q[1], q[2], q[3])
	end
	-- bancadas na parede das salas
	Q.bancada(em(g, SALAS + 0.4, PISO, 74.4, -90), 11, World.cinza)
	g:ponto("bancada", SALAS + 6, 3, 74.4, 90)
	Q.bancada(em(g, SALAS + 0.4, PISO, 111, -90), 13, World.cinza)
	-- motor na girafa e outro no cavalete
	local gi = em(g, -49, PISO, 82, -60)
	for _, s in { -1, 1 } do
		gi:barra("Girafa", Vector3.new(s * 1.6, 0.4, -2.6), Vector3.new(s * 1.2, 0.4, 2), 0.4, 0.4, COR)
	end
	gi:caixa("Girafa", -0.3, 0.3, 0.4, 7, 1.7, 2.3, COR)
	gi:barra("Girafa", Vector3.new(0, 7, 2), Vector3.new(0, 7.8, -2.4), 0.4, 0.4, COR)
	gi:barra("Corrente", Vector3.new(0, 7.6, -2.2), Vector3.new(0, 4.6, -2.2), 0.12, 0.12, World.pedra)
	gi:caixa("Motor", -1.1, 1.1, 2.5, 4.4, -3.6, -0.9, World.pedra)
	gi:enfeite("Motor", -0.8, 0.8, 4.4, 4.8, -3.3, -1.2, World.vermelho)
	gi:enfeite("Motor", -0.5, 0.5, 2.8, 4, -3.9, -3.6, ESCURO)
	L.tambor(em(g, -44.4, PISO, 61.8), false)
	Q.compressor(em(g, -47, PISO, Z1 - 3.6))
	local s = Random.new(71)
	L.papelao(em(g, -38, PISO, 117.4, 20), s)
	L.papelao(em(g, -35, PISO, 117.8, -12), s)
	for k = 0, 2 do
		pneu(g, -18, PISO + k * 0.96, 117.6, true)
	end
end

-- Tunagem: dinamômetro, rodas, aerofólios e escapamentos na parede.
local function tunagem(o: Kit.Obra)
	local g = o:grupo("Tunagem")
	setor(em(g, C1 + 1.6, 0, 48, 90), "TUNAGEM")
	g:enfeite("Piso", C1 + 1, X1 - 1, PISO, PISO + 0.03, Z0 + 1, 61.6, PRETO)
	-- rolos no chão e a ventoinha na frente do carro
	local d = em(g, 29, PISO, 48.5, -90)
	d:caixa("Dinamometro", -4.6, 4.6, 0, 0.5, -10, 10, CHAPA)
	for _, z in { -4.8, 4.7 } do
		for _, k in { -0.8, 0.8 } do
			local cf = d.cf * CFrame.new(0, 0.42, z + k)
			Pecas.cilindro(d.pai, "Rolo", 0.8, 8.4, cf, ACO, Mat.built, false)
		end
	end
	Carros.carro(em(d, 0, 0.6, 0), "relampago", World.preto:Lerp(World.roxo, 0.35))
	d:enfeite("Neon", -3.2, 3.2, 0.62, 0.72, -5.6, 5.6, World.roxo, Mat.light)
	local v = em(d, 0, 0, -13.4)
	v:caixa("Ventoinha", -2.4, 2.4, 0, 5.4, -0.7, 0.7, PRETO)
	v:disco("Ventoinha", 0, 2.9, 0.75, 4.2, 0.1, ACO)
	v:disco("Ventoinha", 0, 2.9, 0.82, 1, 0.12, PRETO)
	g:ponto("tunagem", 19.6, 3, 41, -90)
	local tela = em(g, 21, PISO, 57, 0)
	tela:caixa("Painel", -1.4, 1.4, 0, 3.2, -0.8, 0.8, CHAPA)
	tela:enfeite("Tela", -1.6, 1.6, 3.6, 5.8, 0, 0.2, World.azulClaro, Mat.light)
	-- parede de rodas, em cima da bancada do fundo
	for i = 0, 5 do
		for k = 0, 1 do
			local cf = g.cf * CFrame.new(27 + i * 3.6, 7 + k * 3.4, 61.2) * CFrame.Angles(0, math.pi / 2, 0)
			local cor = if (i + k) % 3 == 0 then World.latao elseif (i + k) % 3 == 1 then ACO else World.vermelho
			Pecas.cilindro(g.pai, "Roda", 3, 0.7, cf, ESCURO, Mat.built, false)
			Pecas.cilindro(g.pai, "Roda", 2.2, 0.8, cf, cor, Mat.built, false)
			Pecas.cilindro(g.pai, "Roda", 0.7, 0.9, cf, ESCURO, Mat.built, false)
		end
	end
	g:caixa("Bancada", 26, 46, PISO, 3.2, 58.6, 61.6, CHAPA)
	g:caixa("Bancada", 25.8, 46.2, 3.2, 3.5, 58.4, 61.7, ACO)
	for i = 0, 3 do
		g:enfeite(
			"Escapamento",
			27.4 + i * 4.6,
			30.4 + i * 4.6,
			3.5,
			4.1,
			59.4,
			60,
			if i % 2 == 0 then World.quartzo else ACO
		)
	end
	-- aerofólios na parede da rua
	for i, x in { 21, 28, 35, 42 } do
		g:enfeite(
			"Aerofolio",
			x - 2.8,
			x + 2.8,
			11.8,
			12.1,
			Z0 + 1,
			Z0 + 2.4,
			if i % 2 == 0 then World.vermelho else PRETO
		)
		for _, s in { -1.6, 1.6 } do
			g:enfeite("Aerofolio", x + s - 0.1, x + s + 0.1, 11.1, 11.8, Z0 + 1.4, Z0 + 2, ACO)
		end
	end
	carrinho(em(g, 46.4, PISO, 40, -90), World.vermelho)
	carrinho(em(g, 46.4, PISO, 57, -90), CHAPA)
end

-- Cabine de pintura fechada, com visor para o corredor; atrás, tintas e secagem.
local function pintura(o: Kit.Obra)
	local g = o:grupo("Pintura")
	local a, b, x0 = O.CABINE[1], O.CABINE[2], C1 + 2
	local z = (a + b) / 2
	setor(em(g, C1 + 1.4, 0, z, 90), "PINTURA")
	local branca = World.branco
	local alto = 13
	local vao = { z - 6, z + 6, PISO, PISO + 11 }
	local visores: { Kit.Vao } = { { a + 1.4, z - 7, 4, 9.6 }, { z + 7, b - 1.4, 4, 9.6 } }
	g:parede("z", x0, a, b, PISO, alto, 0.6, CHAPA, { vao, visores[1], visores[2] }, branca)
	for _, v in visores do
		M.vidraca(g, "z", x0, v, 2.4)
	end
	g:caixa("Tambor", x0 - 1.4, x0 - 0.3, PISO + 11, PISO + 12.6, vao[1] - 0.4, vao[2] + 0.4, ACO)
	g:parede("x", a, x0, X1 - 1, PISO, alto, 0.6, CHAPA, nil, branca)
	local passa = { 42, 46, PISO, 8.4 }
	g:parede("x", b, x0, X1 - 1, PISO, alto, 0.6, branca, { passa }, CLARO)
	M.porta(g, "x", b, passa)
	g:caixa("Teto", x0 - 0.3, X1 - 1, alto, alto + 0.6, a - 0.3, b + 0.3, CHAPA)
	g:enfeite("Forro", X1 - 1.1, X1 - 1, PISO, alto, a, b, branca)
	g:enfeite("Piso", x0 + 0.3, X1 - 1, PISO, PISO + 0.03, a + 0.3, b - 0.3, ACO)
	for _, s in { -1, 1 } do
		g:enfeite("Grelha", 20, 46, PISO + 0.03, PISO + 0.08, z + s * 6 - 1, z + s * 6 + 1, World.cinza)
		for i = 0, 12 do
			local x = 20.4 + i * 2
			g:enfeite("Grelha", x, x + 0.3, PISO + 0.08, PISO + 0.12, z + s * 6 - 1, z + s * 6 + 1, ESCURO)
		end
		for _, x in { 22, 32, 42 } do
			local c, d = P.lados(s, 12.4, 12.65)
			g:enfeite("Lampada", x - 0.5, x + 0.5, 2.6, 11, z + c, z + d, branca, Mat.light)
		end
	end
	for _, x in { 22, 32, 42 } do
		g:luminaria(x, alto, z, 1.2, 18, 24, 0.34, true)
	end
	-- carro só com o primer, vidros e rodas cobertos de papel
	local ficha = Carros.FICHAS.aurora
	local c = em(g, 33, PISO, z, -90)
	Carros.carro(c, "aurora", World.pedra:Lerp(World.branco, 0.35))
	local meia = ficha.meia - 0.2
	c:enfeite("Papel", -meia, meia, 3.7, 5.1, ficha.teto[1] + 0.4, ficha.teto[2] - 0.2, World.arenito)
	c:enfeite("Tinta", -ficha.meia - 0.06, ficha.meia + 0.06, 1.3, 3.2, -2.6, 2.4, World.azulClaro)
	local t = em(g, 22, PISO, z - 8.4, 40)
	for i = 0, 2 do
		local q = i * math.pi * 2 / 3
		t:barra("Tripe", Vector3.new(0, 3, 0), Vector3.new(math.cos(q) * 1.1, 0, math.sin(q) * 1.1), 0.16, 0.16, PRETO)
	end
	t:enfeite("Pistola", -0.2, 0.2, 3, 4, -0.2, 0.2, ACO)
	t:enfeite("Pistola", -0.15, 0.15, 3.7, 4, -1.1, -0.2, ACO)
	t:coluna("Copo", 0, 0, 4, 4.8, 0.7, World.azulClaro, false)
	g:ponto("pintura", 21, 3, z + 3, -90)
	-- mistura de tintas: prateleira com latas de todas as cores
	local cores = {
		World.vermelho,
		World.laranja,
		World.amarelo,
		World.lima,
		World.verde,
		World.ciano,
		World.azulClaro,
		World.azul,
		World.roxo,
		World.rosa,
		World.branco,
		World.preto,
	}
	local p = em(g, 36, PISO, Z1 - 1.1)
	for i = 0, 3 do
		local y = 1 + i * 2.2
		p:caixa("Prateleira", -10, 10, y - 0.2, y, -1.8, 0, CHAPA)
		for k = 0, 11 do
			local q = -9.1 + k * 1.65
			p:coluna("Lata", q, -0.9, y, y + 1.3, 1.1, ACO, false)
			p:enfeite("Rotulo", q - 0.4, q + 0.4, y + 0.3, y + 1, -1.52, -1.4, cores[(k + i * 5) % #cores + 1])
		end
	end
	for _, q in { -10, 0, 10 } do
		p:caixa("Montante", q - 0.15, q + 0.15, 0, 9, -1.8, 0, CHAPA)
	end
	g:caixa("Mesa", 30, 42, PISO, 3.2, 105, 108.4, CHAPA)
	g:caixa("Mesa", 29.8, 42.2, 3.2, 3.5, 104.8, 108.6, ACO)
	for k = 0, 4 do
		g:coluna("Balde", 31.4 + k * 2.2, 106.6, 3.5, 4.7, 1.3, World.branco, false)
		g:coluna("Balde", 31.4 + k * 2.2, 106.6, 4.7, 4.75, 1.1, cores[k * 2 + 1], false)
	end
	for _, q in { { 36, 98 }, { 36, 112 }, { 22, 104 } } do
		g:luminaria(q[1], 17, q[2], 7, 1, 28, 0.34, true)
		g:enfeite("Cabo", q[1] - 0.05, q[1] + 0.05, 17, ALTO, q[2] - 0.05, q[2] + 0.05, PRETO)
	end
	-- capôs e portas pintados, secando no cavalete
	for i, cor in { World.vermelho, World.azulClaro, World.amarelo } do
		local s = g:em(CFrame.new(21, PISO, 93 + i * 6) * CFrame.Angles(0, math.rad(90), 0))
		for _, k in { -1.6, 1.6 } do
			s:barra("Cavalete", Vector3.new(k, 0, -1.2), Vector3.new(k, 5, 0.4), 0.2, 0.2, PRETO)
		end
		local placa = s:em(CFrame.new(0, 3, -0.5) * CFrame.Angles(math.rad(18), 0, 0))
		placa:caixa("Peca", -2, 2, -1.7, 1.9, -0.15, 0.1, cor)
	end
end

---------------------------------------------------------------------------------------------
-- Recepção, vestiário e estoque de peças

local function salas(o: Kit.Obra)
	local g = o:grupo("Salas")
	local alto = 12
	local visor, porta = { 38, 49, 3.6, 9.4 }, { 52, 56, PISO, 8.4 }
	g:parede("z", REC, Z0 + 1, Z_REC, PISO, alto, 0.6, CLARO, { visor, porta }, CLARO)
	M.vidraca(g, "z", REC, visor, 3.7)
	M.porta(g, "z", REC, porta)
	local servico = { -56.6, -52.6, PISO, 8.4 }
	g:parede("x", Z_REC, X0 + 1, REC + 0.3, PISO, alto, 0.6, PRETO, { servico }, CLARO)
	M.porta(g, "x", Z_REC, servico, true)
	g:caixa("Teto", X0 + 1, REC + 0.3, alto, alto + 0.6, Z0 + 1, Z_REC + 0.3, CHAPA)
	-- recepção
	g:enfeite("Piso", X0 + 1, REC - 0.3, PISO, PISO + 0.04, Z0 + 1, Z_REC - 0.3, World.cinza)
	H.balcao(em(g, -65, PISO, 49.4), 12, 2, PRETO)
	for _, x in { -68, -62 } do
		Moveis.cadeira(em(g, x, PISO, 52.6, 0), ESCURO)
	end
	g:ponto("balcao_da_oficina", -65, 3, 45.4, 180)
	H.longarina(em(g, -75.4, PISO, 42, -90), 3, World.cinza)
	Moveis.planta(em(g, -53, PISO, 37.4), 5)
	for i = 0, 4 do
		local cf = g.cf * CFrame.new(-72.6 + i * 3.6, 8, Z_REC - 0.6) * CFrame.Angles(0, math.pi / 2, 0)
		Pecas.cilindro(g.pai, "Roda", 2.7, 0.5, cf, ESCURO, Mat.built, false)
		Pecas.cilindro(g.pai, "Roda", 2, 0.6, cf, if i % 2 == 0 then ACO else World.latao, Mat.built, false)
		Pecas.cilindro(g.pai, "Roda", 0.6, 0.7, cf, ESCURO, Mat.built, false)
	end
	g:luminaria(-64, alto, 42, 12, 1, 24, 0.36, true)
	g:luminaria(-64, alto, 54, 12, 1, 22, 0.32, true)
	-- vestiário e estoque, ao longo da parede da esquerda
	local pv = { 62.6, 66.6, PISO, 8.4 }
	local guiche, pe = { 86, 98, 3.4, 9 }, { 101, 105, PISO, 8.4 }
	g:parede("z", SALAS, Z_REC + 0.3, Z1 - 1, PISO, alto, 0.6, CLARO, { pv, guiche, pe }, CONCRETO)
	M.porta(g, "z", SALAS, pv, true)
	M.porta(g, "z", SALAS, pe, true)
	g:caixa("Balcao", SALAS - 1.3, SALAS + 1.3, 3.1, 3.4, guiche[1], guiche[2], ACO)
	g:parede("x", Z_EST, X0 + 1, SALAS - 0.3, PISO, alto, 0.6, CLARO)
	g:caixa("Teto", X0 + 1, SALAS + 0.3, alto, alto + 0.6, Z_REC + 0.3, Z1 - 1, CHAPA)
	H.vestiario(em(g, -68, PISO, Z_EST - 1.4), 8, World.cinza, World.pedra)
	Moveis.mesaDeReuniao(em(g, -70, PISO, 70), 6, 2.8, World.abeto, World.cinza)
	H.pia(em(g, X0 + 2.2, PISO, 63.6, -90))
	g:ponto("ponto_do_mecanico", -62, 3, 74, 0)
	g:luminaria(-68, alto, 70, 9, 1, 24, 0.34, true)
	Q.portaPaletes(em(g, -68, PISO, Z1 - 1.1), 17, 2, 4.8, { "caixa", "filme", "caixa" }, 11)
	Q.portaPaletes(em(g, X0 + 1.1, PISO, 92, -90), 20, 2, 4.8, { "caixa", "caixa", "filme" }, 23)
	g:luminaria(-67, alto, 90, 8, 1, 24, 0.34, true)
	g:luminaria(-67, alto, 107, 8, 1, 24, 0.34, true)
	g:ponto("estoque_de_pecas", SALAS + 3.6, 3, 92, 90)
end

---------------------------------------------------------------------------------------------
-- Lado de fora

-- Grade de ferro: barras em pé entre dois trilhos, com postes.
local function grade(o: Kit.Obra, eixo: string, pos: number, a: number, b: number)
	local f = o:naParede(eixo, pos, (a + b) / 2)
	local m = (b - a) / 2
	for _, y in { 0.5, 4, 7.2 } do
		f:enfeite("Grade", -m, m, y, y + 0.25, -0.12, 0.12, PRETO)
	end
	local barreira = f:caixa("Barreira", -m, m, 0, 7.6, -0.1, 0.1, PRETO)
	barreira.Transparency = 1
	barreira.CastShadow = false
	local n = math.floor((b - a) / 1.3)
	for i = 1, n - 1 do
		local x = -m + (b - a) * i / n
		f:enfeite("Grade", x - 0.08, x + 0.08, 0.2, 7.8, -0.08, 0.08, PRETO)
	end
	local p = math.max(1, math.floor((b - a) / 9 + 0.5))
	for i = 0, p do
		local x = -m + (b - a) * i / p
		f:enfeite("Poste", x - 0.25, x + 0.25, 0, 8.4, -0.25, 0.25, CHAPA)
	end
end

local function deposito(o: Kit.Obra)
	local g = o:grupo("DepositoDePneus")
	local x0, x1, z0, z1 = O.DEPOSITO[1], O.DEPOSITO[2], O.DEPOSITO[3], O.DEPOSITO[4]
	g:caixa("Chao", X1, 80, -1, 0.02, z0, O.FUNDO, World.pedra:Lerp(World.arenito, 0.25), Enum.Material.Pebble)
	local portao = { 60, 72 }
	grade(g, "x", z0, x0, portao[1])
	grade(g, "x", z0, portao[2], x1)
	grade(g, "x", z1, x0, x1)
	grade(g, "z", x1, z0, z1)
	grade(g, "z", x0, z0, 47)
	grade(g, "z", x0, 54, z1)
	-- folha do portão, aberta para dentro
	grade(g, "z", portao[1], z0 + 0.3, z0 + 11)
	local s = Random.new(4071)
	-- pilhas de pneus, umas tortas, encostadas na grade da direita e no fundo
	local pilhas = {
		{ 76.4, 50, 6 },
		{ 73.4, 51.6, 4 },
		{ 76.6, 53.4, 7 },
		{ 76.2, 57, 5 },
		{ 73, 58.4, 3 },
		{ 76.6, 60.6, 6 },
		{ 76.4, 64.2, 7 },
		{ 73.4, 65.6, 5 },
		{ 76.2, 68, 4 },
		{ 57, 101, 6 },
		{ 60.4, 101.4, 7 },
		{ 63.8, 101, 5 },
		{ 58.6, 98, 3 },
		{ 67.2, 101.4, 6 },
		{ 56, 62, 5 },
		{ 56.2, 65.6, 3 },
	}
	for _, q in pilhas do
		for k = 0, q[3] - 1 do
			local c = g:em(CFrame.new(q[1] + s:NextNumber(-0.2, 0.2), 0.2 + k * 0.95, q[2] + s:NextNumber(-0.2, 0.2)))
			L.pneu(c)
		end
	end
	-- monte solto no meio
	for i = 0, 13 do
		local a, d = i * 2.4, 0.6 + (i % 7) * 0.55
		local y = if i < 8 then 0.3 else 1.2
		local c = g:em(
			CFrame.new(66 + math.cos(a) * d, y, 84 + math.sin(a) * d)
				* CFrame.Angles(s:NextNumber(-0.45, 0.45), a, s:NextNumber(-0.45, 0.45))
		)
		L.pneu(c)
	end
	L.pneu(g:em(CFrame.new(70.4, 0.7, 76) * CFrame.Angles(0, 0.7, 0)), true)
	-- carcaça de carro em cima de blocos, tambores, sacos, caixas e entulho
	local carcaca = em(g, 60.6, 0.7, 76, 14)
	Carros.carro(carcaca, "pixel", World.terracota:Lerp(World.marrom, 0.35))
	for _, p in carcaca.pai:GetDescendants() do
		if p:IsA("BasePart") and p:IsDescendantOf(carcaca.pai) and p.Material == Mat.glass then
			p.Color = World.vidroEscuro
		end
	end
	L.tambor(em(g, 56, 0.2, 92), true)
	L.tambor(em(g, 58.6, 0.2, 91, 20), true)
	L.tambor(em(g, 57, 0.3, 88, 50), false)
	L.entulho(em(g, 73.4, 0, 94), 3.4, s)
	L.palete(em(g, 74.4, 0, 74.6, 12))
	L.palete(em(g, 74.6, 0.55, 74.4, 20))
	for i, q in { { 71.4, 99.6 }, { 73.8, 100.6 }, { 72.4, 102 }, { 56.4, 58.4 } } do
		L.saco(em(g, q[1], 0.3, q[2], i * 40), s)
	end
	L.papelao(em(g, 69.8, 0.2, 97.6, 30), s)
	L.papelao(em(g, 56, 0.2, 82, -20), s)
	for i = 1, 14 do
		L.miudo(em(g, s:NextNumber(55, 76), 0.05, s:NextNumber(38, 100), i * 30), s)
	end
	for _, q in { { 63, 45, 3 }, { 69, 61, 4 }, { 60, 88, 3.4 } } do
		g:coluna("Mancha", q[1], q[2], 0.02, 0.05, q[3], OLEO, false)
	end
	-- fundos, atrás da grade: caçamba de sucata
	g:caixa("Cacamba", 62, 74, 0, 4, 107, 115, CHAPA)
	for i = 0, 5 do
		local c = g:em(CFrame.new(64 + i * 1.7, 4, 109 + i % 3 * 2) * CFrame.Angles(0.3, i, 0.4))
		c:enfeite("Sucata", -1.2, 1.2, -0.5, 0.5, -0.8, 0.8, if i % 2 == 0 then World.terracota else World.pedra)
	end
	-- lâmpada para a noite
	local noite = g:grupo("LuzDoDeposito")
	noite:caixa("Poste", 54, 54.6, 0, 14, 78, 78.6, PRETO)
	PatioPecas.luz(noite:enfeite("Lampada", 54.6, 57.4, 13.6, 14, 78, 78.6, World.quartzo), 40, 0.6)
	PatioPecas.noite(noite)
end

local function patio(o: Kit.Obra)
	local g = o:grupo("Patio")
	g:caixa("Calcada", -80, 80, -1.4, -0.04, -6.5, 0, World.cinzaClaro, Mat.sidewalk)
	PatioPecas.asfalto(g, -80, 80, 0, Z0)
	g:caixa("Passeio", -80, -41, 0, 0.12, Z0 - 5, Z0, World.cinzaClaro, Mat.sidewalk)
	PatioPecas.entrada(em(g, -9, 0, 0), 11, O.CALCADA)
	PatioPecas.entrada(em(g, 30, 0, 0), 9, O.CALCADA)
	for _, q in PORTOES do
		g:caixa("Rampa", q[1] - q[2], q[1] + q[2], 0.01, 0.13, Z0 - 4, Z0, World.cinza, Mat.street)
	end
	for i = 0, 5 do
		PatioPecas.linha(g, -46, -40.6, 1.6 + i * 4.4, 3.8 + i * 4.4)
	end
	-- clientes: três vagas deitadas
	for i = 0, 3 do
		PatioPecas.linha(g, -77, -58, 1 + i * 8.8, 1.3 + i * 8.8)
	end
	for i = 1, 3 do
		local z = 5.5 + (i - 1) * 8.8
		g:caixa("Batente", -76.6, -76, 0, 0.6, z - 2.4, z + 2.4, World.cinzaClaro)
		g:ponto("vaga", -67, 3, z, 90):SetAttribute("numero", i)
	end
	-- vaga do guincho, listrada, de frente para a rua
	for _, x in { 25.2, 34.8 } do
		PatioPecas.linha(g, x - 0.2, x + 0.2, 1, 28, COR)
	end
	for i = 0, 6 do
		local q = g:em(CFrame.new(30, 0.03, 2.8 + i * 3.9) * CFrame.Angles(0, math.rad(32), 0))
		q:enfeite("Linha", -4.6, 4.6, 0, 0.05, -0.3, 0.3, COR)
	end
	Carros.guincho(em(g, 30, 0.05, 15), World.quartzo)
	g:ponto("guincho", 22.6, 3, 9, -90)
	for _, q in { { -22, 26, 3 }, { 8, 20, 4 }, { 46, 22, 3.4 }, { -34, 12, 2.2 } } do
		g:coluna("Mancha", q[1], q[2], 0.03, 0.06, q[3], OLEO, false)
	end
	U.lixeiras(em(g, 14.6, 0, Z0 - 2, 0))
	for k = 0, 3 do
		pneu(g, -19.4, 0.1 + k * 0.96, Z0 - 2.4, true)
		if k < 2 then
			pneu(g, -16.4, 0.1 + k * 0.96, Z0 - 2.6, true)
		end
	end
	-- muro de concreto: laterais, fundos e o canto direito, onde não há calçada
	for _, q in
		{
			{ -80, -79.4, 0.4, O.FUNDO },
			{ 79.4, 80, 0.4, O.FUNDO },
			{ -79.4, 79.4, O.FUNDO - 0.6, O.FUNDO },
			{ 45, 79.4, 0.2, 0.8 },
		}
	do
		g:caixa("Muro", q[1], q[2], -0.6, 4, q[3], q[4], CONCRETO)
		g:caixa("Muro", q[1] - 0.1, q[2] + 0.1, 4, 4.3, q[3] - 0.1, q[4] + 0.1, World.pedra)
	end
	g:caixa("Passeio", -79.4, X1 + 0.4, -1, 0.03, Z1, O.FUNDO - 0.6, World.cinzaClaro, Mat.sidewalk)
	g:caixa("Passeio", -79.4, X0, -1, 0.03, Z0, Z1, World.cinzaClaro, Mat.sidewalk)
end

-- Aonde se chega a pé (Andar.perdidos), com z = 0 na beira do lote.
function O.alvos(): { [string]: Vector3 }
	return {
		recepcao = Vector3.new(-65, PISO, 43),
		atras_do_balcao = Vector3.new(-55.4, PISO, 54),
		vestiario = Vector3.new(-62, PISO, 73),
		estoque = Vector3.new(-62, PISO, 104),
		bancada = Vector3.new(-52, PISO, 73),
		pneus = Vector3.new(-22, PISO, 48),
		box_vazio = Vector3.new(O.BOX_X, PISO, O.BOXES[3]),
		box_4 = Vector3.new(-15, PISO, O.BOXES[4]),
		atras_dos_elevadores = Vector3.new(-48, PISO, 98),
		tunagem = Vector3.new(19.6, PISO, 41),
		rodas = Vector3.new(36, PISO, 56),
		cabine = Vector3.new(21, PISO, 80),
		tintas = Vector3.new(36, PISO, 101),
		fundos = Vector3.new(0, 0.03, 121.8),
		deposito = Vector3.new(66, 0.02, 70),
		deposito_fundo = Vector3.new(64, 0.02, 95),
		guincho = Vector3.new(22.6, 0.03, 10),
		vaga = Vector3.new(-54, 0.03, 14),
	}
end

function O.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -O.FUNDO / 2))
	local p = o:grupo("Predio")
	p:caixa("Base", X0 - 0.2, X1 + 0.2, -2.4, PISO, Z0 - 0.2, Z1 + 0.2, World.cinza)
	p:enfeite("Piso", X0 + 1, X1 - 1, PISO - 0.02, PISO + 0.02, Z0 + 1, Z1 - 1, World.pedra, Mat.sidewalk)
	paredes(p)
	telhado(o)
	forro(o)
	corredor(o)
	pneus(o)
	conserto(o)
	tunagem(o)
	pintura(o)
	salas(o)
	-- vidro neutro, no lugar do azulado das outras construções
	for _, v in modelo:GetDescendants() do
		if v:IsA("BasePart") and v.Name == "Vidro" then
			v.Color = World.vidro:Lerp(World.pedra, 0.4)
			v.Transparency = 0.6
		end
	end
	deposito(o)
	patio(o)
end

return O
