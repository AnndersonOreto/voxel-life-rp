--!strict
-- Construções e mobiliário da praça central (VOX-29): palco, quiosque, placas de direção,
-- maquete da cidade, mural, mesas de xadrez, pista de skate e ponto de táxi. Origem no piso,
-- no meio da peça, com a frente em -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em
local LENHO = Enum.Material.WoodPlanks

local C = {}

C.GRAFITE = World.preto:Lerp(World.cinza, 0.35)
local GRAFITE = C.GRAFITE

---------------------------------------------------------------------------------------------
-- Letreiro de blocos

local LETRAS: { [string]: { string } } = {
	V = { "X...X", "X...X", "X...X", "X...X", "X...X", ".X.X.", "..X.." },
	O = { ".XXX.", "X...X", "X...X", "X...X", "X...X", "X...X", ".XXX." },
	X = { "X...X", "X...X", ".X.X.", "..X..", ".X.X.", "X...X", "X...X" },
	E = { "XXXXX", "X....", "X....", "XXXX.", "X....", "X....", "XXXXX" },
	L = { "X....", "X....", "X....", "X....", "X....", "X....", "XXXXX" },
	I = { ".XXX.", "..X..", "..X..", "..X..", "..X..", "..X..", ".XXX." },
	F = { "XXXXX", "X....", "X....", "XXXX.", "X....", "X....", "X...." },
}

-- Texto em letras de blocos, de pé, com o meio em x = 0 e a base em y = 0. As letras acendem
-- à noite. `cores`: uma cor para cada palavra.
function C.letrasDeBloco(o: Kit.Obra, texto: string, lado: number, cores: { Color3 })
	local palavra = 1
	-- quem olha de frente (de -Z) vê o x crescer para a esquerda
	local x = (#texto * 6 - 1) * lado / 2
	for i = 1, #texto do
		local letra = string.sub(texto, i, i)
		local desenho = LETRAS[letra]
		if not desenho then
			palavra += 1
			x -= 6 * lado
			continue
		end
		for linha, pontos in desenho do
			local y = (7 - linha) * lado
			local a = 1
			while a <= 5 do
				if string.sub(pontos, a, a) ~= "X" then
					a += 1
					continue
				end
				local b = a
				while b < 5 and string.sub(pontos, b + 1, b + 1) == "X" do
					b += 1
				end
				local p = o:enfeite(
					"Letra",
					x - b * lado,
					x - (a - 1) * lado,
					y,
					y + lado,
					-lado / 2,
					lado / 2,
					cores[palavra]
				)
				p:SetAttribute("Lampada", true)
				a = b + 1
			end
		end
		x -= 6 * lado
	end
end

---------------------------------------------------------------------------------------------
-- Palco

C.PALCO = { meia = 21, frente = -8, tras = 8.5, alto = 3 }

function C.palco(o: Kit.Obra)
	local mx, z0, z1, h = C.PALCO.meia, C.PALCO.frente, C.PALCO.tras, C.PALCO.alto
	o:caixa("Palco", -mx, mx, -0.6, h - 0.2, z0, z1, GRAFITE)
	o:caixa("Tablado", -mx, mx, h - 0.2, h, z0, z1, World.carvalho, LENHO)
	o:enfeite("Friso", -mx, mx, h - 0.55, h - 0.3, z0 - 0.08, z0, World.lima)
	for _, s in { -1, 1 } do
		-- escadas da frente
		o:lance(s * 15 - 3, s * 15 + 3, z0 - 4, z0, 0.02, h, -0.4, World.cinzaClaro)
		-- laterais e colunas
		local a, b = P.lados(s, mx - 0.8, mx)
		o:caixa("Lateral", a, b, h, 17, -1, z1, World.quartzo)
		o:caixa("Coluna", a, b, h, 17, z0 + 0.2, z0 + 1.2, GRAFITE)
		-- caixas de som
		for i = 0, 1 do
			local y = h + i * 3.4
			local c, d = P.lados(s, 16.4, 19.2)
			o:caixa("CaixaDeSom", c, d, y, y + 3.3, -4.6, -2, World.preto)
			o:disco("AltoFalante", s * 17.8, y + 1.3, -4.62, 2, 0.1, World.cinza)
			o:disco("AltoFalante", s * 17.8, y + 2.7, -4.62, 0.9, 0.1, World.cinza)
		end
	end
	-- fundo de madeira com ripas
	o:caixa("Fundo", -mx, mx, h, 17, z1 - 1, z1, World.quartzo)
	for i = 0, 25 do
		local x = -19.4 + i * 1.552
		o:enfeite("Ripa", x - 0.45, x + 0.45, h, 16.4, z1 - 1.3, z1 - 1, World.carvalho, Enum.Material.Wood)
	end
	-- cobertura e o nome da cidade em cima
	o:caixa("Cobertura", -mx - 1, mx + 1, 17, 18.4, z0 - 1.4, z1 + 0.6, World.quartzo)
	o:enfeite("Forro", -mx, mx, 16.8, 17, z0 - 1, z1 - 1, World.quartzo)
	for _, x in { -11, 11 } do
		o:luminaria(x, 16.8, 2.4, 8, 0.6, 22, 0.35)
	end
	o:enfeite("Testeira", -mx - 1.05, mx + 1.05, 17, 17.5, z0 - 1.5, z0 - 1.4, World.lima)
	local g = o:grupo("LuzDoPalco")
	C.letrasDeBloco(em(g, 0, 18.4, z0 + 0.6), "VOXEL LIFE", 0.72, { World.branco, World.lima })
	-- refletores presos no forro
	g:enfeite("Trilho", -17, 17, 16, 16.3, -4.6, -4.3, World.preto)
	for i, cor in { World.betula, World.ciano, World.betula, World.magenta, World.betula } do
		local x = -21 + i * 7
		g:enfeite("Refletor", x - 0.6, x + 0.6, 14.8, 16, -5, -3.9, World.preto)
		PatioPecas.luz(g:enfeite("Lampada", x - 0.45, x + 0.45, 14.65, 14.8, -4.9, -4, cor), 18, 0.35)
	end
	PatioPecas.noite(g)
	-- microfone
	o:coluna("Pedestal", 0, -4, h, h + 0.15, 1.6, World.preto, false)
	o:coluna("Pedestal", 0, -4, h, h + 4.4, 0.16, World.cinza, false)
	o:enfeite("Microfone", -0.25, 0.25, h + 4.4, h + 5, -4.25, -3.75, World.preto)
	o:ponto("palco", 0, h + 2.8, -1.6, 0)
	-- atrás, para quem chega do estacionamento
	em(o, 0, 0, z1, 180):letreiro("PRAÇA CENTRAL", 0, 12, 0, 26, 3.4, GRAFITE, World.branco)
end

---------------------------------------------------------------------------------------------
-- Quiosque (18 x 9), aberto na frente

export type Quiosque = { nome: string, loja: string, cor: Color3, itens: { string }, produtos: { Color3 } }

function C.quiosque(o: Kit.Obra, q: Quiosque)
	local mx, mz, alto = 9, 4.5, 10
	o:caixa("Piso", -mx, mx, -0.6, 0.12, -mz, mz, World.cinzaClaro)
	local porta = { 4.4, 7.8, 0.12, 8.2 }
	o:parede("x", mz - 0.2, -mx, mx, 0.12, alto, 0.4, World.quartzo, { porta })
	o:portaNoVao("x", mz - 0.2, porta, World.carvalho, GRAFITE, false)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, mx - 0.4, mx)
		o:caixa("Lateral", a, b, 0.12, 3.6, -mz, mz - 0.4, World.quartzo)
		local v0, v1 = P.lados(s, mx - 0.3, mx - 0.1)
		o:vidro(v0, v1, 3.6, alto, -mz + 0.8, mz - 0.4)
		o:caixa("Coluna", a, b, 3.6, alto, -mz, -mz + 0.8, GRAFITE)
	end
	-- balcão da frente
	o:caixa("Balcao", -mx + 0.4, mx - 0.4, 0.12, 3.4, -mz + 0.2, -mz + 1.4, q.cor)
	for i = 0, 10 do
		local x = -8 + i * 1.6
		o:enfeite("Ripa", x - 0.5, x + 0.5, 0.3, 3.2, -mz + 0.05, -mz + 0.2, World.carvalho, Enum.Material.Wood)
	end
	o:caixa("Tampo", -mx + 0.4, mx - 0.4, 3.4, 3.7, -mz - 0.4, -mz + 1.7, World.quartzo, Enum.Material.Marble)
	o:caixa("CaixaRegistradora", 5, 6.6, 3.7, 4.7, -mz + 0.2, -mz + 1.2, World.preto)
	-- vitrine de produtos em cima do balcão
	o:vidro(-7.6, -1.6, 3.7, 5.3, -mz + 0.2, -mz + 1.5)
	for i = 0, 6 do
		local x = -7.2 + i * 0.85
		o:enfeite("Produto", x, x + 0.6, 3.72, 4.5, -mz + 0.5, -mz + 1.2, q.produtos[i % #q.produtos + 1])
	end
	-- fundo: bancada, prateleira e cardápio
	o:caixa("Bancada", -8.4, 3.4, 0.12, 3.3, 2.6, 4.1, World.cinzaClaro)
	o:caixa("Maquina", -7.8, -5.4, 3.3, 5.6, 2.8, 4.1, World.vermelho)
	o:enfeite("Maquina", -7.4, -5.8, 3.6, 4.6, 2.7, 2.8, World.preto)
	o:enfeite("Prateleira", -4.6, 3.2, 4.7, 4.9, 3.2, 4.1, World.carvalho)
	for i = 0, 8 do
		local x = -4.3 + i * 0.84
		o:enfeite("Pote", x, x + 0.55, 4.9, 5.7, 3.4, 3.95, q.produtos[(i * 2) % #q.produtos + 1])
	end
	for i, item in q.itens do
		o:letreiro(item, -5.6 + (i - 1) * 3.7, 7.6, 4.08, 3.4, 1.7, World.preto, World.branco)
	end
	-- cobertura
	o:caixa("Cobertura", -mx - 1.6, mx + 1.6, alto + 0.2, alto + 1, -mz - 3.4, mz + 0.9, GRAFITE)
	o:enfeite("Forro", -mx - 1.4, mx + 1.4, alto, alto + 0.2, -mz - 3.2, mz + 0.7, World.carvalho, LENHO)
	o:enfeite("Testeira", -mx - 1.65, mx + 1.65, alto + 0.2, alto + 0.6, -mz - 3.5, -mz - 3.4, q.cor)
	o:caixa("Placa", -6.5, 6.5, alto + 1, alto + 3.6, -mz - 2.6, -mz - 2.2, q.cor)
	o:letreiro(q.nome, 0, alto + 2.3, -mz - 2.6, 12.4, 2.1, q.cor, World.branco)
	o:luminaria(0, alto, 0, 7, 0.7, 18, 0.3)
	o:luminaria(0, alto, -mz - 1.6, 9, 0.4, 14, 0.15)
	local p = o:ponto("quiosque", 0, 3.2, -mz - 2.4, 180)
	p:SetAttribute("loja", q.loja)
	o:ponto("atendente", 0, 3.2, -0.4, 0):SetAttribute("loja", q.loja)
	-- caixa eletrônico na lateral de fora (+X)
	Moveis.caixaEletronico(em(o, mx + 1.4, 0, 0.4, -90))
end

-- Mesa redonda com quatro bancos e guarda-sol.
function C.mesa(o: Kit.Obra, cor: Color3)
	o:coluna("Mesa", 0, 0, 2.6, 2.95, 4.2, World.quartzo)
	for i = 0, 3 do
		local a = math.pi / 4 + i * math.pi / 2
		o:coluna("Banqueta", math.cos(a) * 3.2, math.sin(a) * 3.2, 0, 1.8, 1.6, World.carvalho)
	end
	M.guardaSol(o, cor, World.branco)
end

---------------------------------------------------------------------------------------------
-- Informação

-- Poste com placas que apontam para os lugares. Cada placa: { nome, cor, x, z }, com a
-- direção em coordenadas da obra.
function C.direcoes(o: Kit.Obra, placas: { { any } })
	local topo = 6 + #placas * 1.5
	o:coluna("Base", 0, 0, 0, 0.5, 2, GRAFITE)
	o:coluna("Haste", 0, 0, 0.5, topo + 0.4, 0.5, GRAFITE)
	o:enfeite("Ponteira", -0.45, 0.45, topo + 0.4, topo + 1.3, -0.45, 0.45, World.lima)
	for i, p in placas do
		local y = topo - (i - 0.5) * 1.5
		local f = o:em(CFrame.lookAt(Vector3.new(0, y, 0), Vector3.new(p[3], y, p[4])))
		local placa = f:enfeite("Placa", -0.15, 0.15, -0.62, 0.62, -7, 0.6, p[2])
		Pecas.escrever(placa, p[1], World.branco, { Enum.NormalId.Left, Enum.NormalId.Right })
		-- ponta da seta
		for _, s in { -1, 1 } do
			f:barra("Ponta", Vector3.new(0, s * 0.45, -6.95), Vector3.new(0, 0, -7.7), 0.3, 0.5, p[2])
		end
	end
end

-- Maquete do centro numa mesa. Os prédios em coordenadas do mundo (studs), 1:85.
local CENTRO_X, CENTRO_Z, ESCALA = -15, -262, 85
local RUAS = { -- x0, x1, z0, z1
	{ -450, 420, -366, -308 },
	{ -255, 420, -118, -82 },
	{ -92, -58, -600, -118 },
	{ 190, 224, -600, -118 },
	{ -92, 224, -606, -576 },
	{ -272, -236, -310, 130 },
}
local PREDIOS: { { any } } = { -- nome, cor, x, z, lx, lz, altura
	{ "Prefeitura", World.quartzo, 67, -212, 130, 80, 1.5 },
	{ "Banco", World.arenito, -166, -250, 110, 80, 0.8 },
	{ "Agência de Empregos", World.laranja, -181, -516, 110, 120, 0.6 },
	{ "Hospital", World.verde, 330, -227, 140, 100, 1 },
	{ "Delegacia", World.azul, -345, -198, 110, 140, 0.8 },
	{ "Hotel", World.latao, 68, -10, 180, 110, 1.3 },
	{ "Faculdade", World.tijolo, 284, -503, 90, 110, 0.9 },
	{ "Jornal", World.vermelho, 272, -408, 70, 56, 0.9 },
	{ "Mercado", World.lima, -190, -41, 70, 62, 0.5 },
	{ "Loja de Armas", World.cinza, -124, -44, 42, 60, 0.6 },
	{ "Academia", World.magenta, -131, 58, 60, 64, 0.6 },
	{ "Estação Centro", World.marrom, 68, -650, 122, 28, 0.4 },
}

-- Quem olha fica em +Z, virado para -Z (o sul): a maquete está na direção certa do mundo.
function C.maquete(o: Kit.Obra)
	local mx, mz, h = 5.8, 5.5, 2.8
	o:caixa("Mesa", -mx, mx, 0, h, -mz, mz, GRAFITE)
	o:caixa("Tampo", -mx - 0.3, mx + 0.3, h, h + 0.3, -mz - 0.3, mz + 0.3, World.quartzo)
	local y = h + 0.3
	o:enfeite("Grama", -mx, mx, y, y + 0.05, -mz, mz, World.lima)
	-- a obra da praça está virada para o sul: x e z do mundo entram com o sinal trocado
	local function local_(wx: number, wz: number): (number, number)
		return -(wx - CENTRO_X) / ESCALA, -(wz - CENTRO_Z) / ESCALA
	end
	for i, r in RUAS do
		local a, c = local_(r[1], r[3])
		local b, d = local_(r[2], r[4])
		o:enfeite("Rua", b, a, y + 0.05, y + 0.07 + i * 0.004, d, c, World.cinza)
	end
	for i, p in PREDIOS do
		local x, z = local_(p[3], p[4])
		local lx, lz, alto = p[5] / ESCALA / 2, p[6] / ESCALA / 2, p[7]
		o:enfeite("Predio", x - lx, x + lx, y, y + alto, z - lz, z + lz, p[2])
		local lado = math.min(lx, lz) * 1.7
		M.pintar(o, tostring(i), x, y + alto, z, lado, lado, 0, p[2], World.preto)
	end
	-- você está aqui
	local x, z = local_(66, -450)
	o:enfeite("Praca", x - 1.3, x + 1.3, y + 0.05, y + 0.12, z - 1.1, z + 1.1, World.betula)
	o:enfeite("Alfinete", x - 0.06, x + 0.06, y, y + 1.2, z - 0.06, z + 0.06, World.branco)
	o:enfeite("Alfinete", x - 0.25, x + 0.25, y + 1.2, y + 1.7, z - 0.25, z + 0.25, World.vermelho)
	-- legenda, atrás da mesa
	local l = em(o, 0, 0, -mz - 3.6, 180)
	for _, s in { -1, 1 } do
		l:caixa("Pe", s * 6.6 - 0.25, s * 6.6 + 0.25, 0, 10.6, -0.25, 0.25, GRAFITE)
	end
	l:caixa("Quadro", -7, 7, 2.6, 10.6, 0, 0.4, GRAFITE)
	l:letreiro("MAPA DO CENTRO", 0, 9.6, 0, 13, 1.5, World.verde, World.branco)
	for i, p in PREDIOS do
		local coluna, linha = math.floor((i - 1) / 6), (i - 1) % 6
		-- de frente, a primeira coluna fica à esquerda (+x)
		local cx = if coluna == 0 then 3.4 else -3.4
		local cy = 8.2 - linha * 0.98
		l:letreiro(`{i}. {p[1]}`, cx - 0.4, cy, 0, 5.6, 0.86, GRAFITE, World.branco)
		l:enfeite("Cor", cx + 2.5, cx + 3.1, cy - 0.3, cy + 0.3, -0.42, 0, p[2])
	end
	o:ponto("mapa_da_cidade", 0, 3.2, mz + 2.4, 0)
end

-- Mural com telhadinho; `titulo` em cima e papéis coloridos embaixo.
function C.mural(o: Kit.Obra, titulo: string, cor: Color3, semente: number)
	for _, s in { -1, 1 } do
		o:caixa("Pe", s * 4.4 - 0.3, s * 4.4 + 0.3, 0, 9.4, -0.3, 0.3, World.abeto)
	end
	o:caixa("Quadro", -4.4, 4.4, 2.4, 8.6, -0.1, 0.3, World.carvalho, Enum.Material.Wood)
	o:letreiro(titulo, 0, 7.7, -0.1, 8, 1.3, cor, World.branco)
	o:caixa("Telhado", -5.2, 5.2, 9.4, 9.8, -1.3, 1.3, GRAFITE)
	local cores = { World.branco, World.amarelo, World.azulClaro, World.quartzo, World.rosa, World.lima }
	for i = 0, 7 do
		local x = -3.15 + i % 4 * 2.1
		local y = 5.6 - math.floor(i / 4) * 1.9
		local h = 1.3 + (i * 3 + semente) % 3 * 0.12
		o:enfeite("Papel", x - 0.75, x + 0.75, y - 0.7, y - 0.7 + h, -0.18, -0.1, cores[(i * 2 + semente) % 6 + 1])
		o:enfeite("Tacha", x - 0.1, x + 0.1, y - 0.95 + h, y - 0.75 + h, -0.26, -0.18, World.vermelho)
	end
end

---------------------------------------------------------------------------------------------
-- Lazer

-- Mesa de xadrez com dois bancos (um de cada lado, em z).
function C.xadrez(o: Kit.Obra, mesa: number)
	o:caixa("Mesa", -1.7, 1.7, 2.7, 3, -1.7, 1.7, World.quartzo, Enum.Material.Marble)
	o:caixa("Pe", -0.5, 0.5, 0, 2.7, -0.5, 0.5, World.cinzaClaro)
	local casa = 0.36
	o:enfeite("Tabuleiro", -4 * casa, 4 * casa, 3, 3.04, -4 * casa, 4 * casa, World.betula)
	for i = 0, 7 do
		for k = i % 2, 7, 2 do
			local x, z = (i - 4) * casa, (k - 4) * casa
			o:enfeite("Casa", x, x + casa, 3.03, 3.07, z, z + casa, World.abeto)
		end
	end
	for _, s in { -1, 1 } do
		local cor = if s == 1 then World.branco else World.preto
		for i = 0, 7 do
			local x, z = (i - 3.5) * casa, s * 2.5 * casa
			o:enfeite("Peao", x - 0.08, x + 0.08, 3.06, 3.3, z - 0.08, z + 0.08, cor)
			z = s * 3.5 * casa
			local h = 3.42 + (if i == 3 or i == 4 then 0.16 else 0)
			o:enfeite("Peca", x - 0.1, x + 0.1, 3.06, h, z - 0.1, z + 0.1, cor)
		end
		o:caixa("Banco", -1.5, 1.5, 0, 1.8, s * 3.1 - 0.7, s * 3.1 + 0.7, World.quartzo)
	end
	o:ponto("xadrez", 3.4, 3.2, 0, 90):SetAttribute("mesa", mesa)
end

-- Rampa curva: sobe para +Z a partir de z = 0, com a plataforma no alto.
local PERFIL = { { 0, 0 }, { 2.6, 0.4 }, { 4.8, 1.35 }, { 6.6, 2.7 }, { 8, 4.3 } }

local function rampa(o: Kit.Obra, meia: number, cor: Color3)
	for i = 1, #PERFIL - 1 do
		local a, b = PERFIL[i], PERFIL[i + 1]
		if a[2] > 0 then
			o:caixa("Rampa", -meia, meia, 0, a[2], a[1], b[1], cor)
		end
		Pecas.cunha(
			o.pai,
			"Rampa",
			Vector3.new(meia * 2, b[2] - a[2], b[1] - a[1]),
			o.cf * CFrame.new(0, (a[2] + b[2]) / 2, (a[1] + b[1]) / 2),
			cor,
			Mat.built,
			true
		)
	end
	o:caixa("Plataforma", -meia, meia, 0, 4.3, 8, 12, cor)
	o:enfeite("Borda", -meia, meia, 4.2, 4.45, 7.9, 8.2, World.amarelo)
	for i = 0, 6 do
		local x = -meia + 0.3 + i * (meia * 2 - 0.6) / 6
		o:enfeite("Balaustre", x - 0.12, x + 0.12, 4.3, 7.2, 11.6, 11.85, GRAFITE)
	end
	for _, y in { 5.7, 7.2 } do
		o:caixa("Corrimao", -meia, meia, y, y + 0.25, 11.6, 11.85, GRAFITE)
	end
end

-- Pista de 50 x 35: duas rampas curvas, uma caixa de manobras e um corrimão.
function C.pistaDeSkate(o: Kit.Obra)
	o:caixa("Pista", -25, 25, -0.8, 0, -17.5, 17.5, World.cinzaClaro, Mat.sidewalk)
	for _, x in { -8.2, 8 } do
		o:enfeite("Faixa", x, x + 0.2, 0, 0.04, -17, 17, World.ciano)
	end
	for i, s in { -1, 1 } do
		rampa(em(o, s * 13, 0, 0, s * 90), 13, if i == 1 then World.ciano else World.laranja)
	end
	-- caixa de manobras
	local c = em(o, 0, 0, -6, 90)
	c:caixa("Caixa", -4, 4, 0, 1.6, -1.6, 1.6, World.cinza)
	for _, g in { 0, 180 } do
		Pecas.cunha(
			c.pai,
			"Caixa",
			Vector3.new(8, 1.6, 4),
			c.cf * CFrame.Angles(0, math.rad(g), 0) * CFrame.new(0, 0.8, -3.6),
			World.cinza,
			Mat.built,
			true
		)
	end
	c:enfeite("Borda", -4.05, 4.05, 1.45, 1.65, -1.62, -1.45, World.amarelo)
	c:enfeite("Borda", -4.05, 4.05, 1.45, 1.65, 1.45, 1.62, World.amarelo)
	-- corrimão
	for _, x in { -5, 0, 5 } do
		o:enfeite("Pe", x - 0.12, x + 0.12, 0, 1.6, 7.9, 8.1, World.preto)
	end
	o:caixa("Corrimao", -6, 6, 1.6, 1.85, 7.85, 8.15, World.amarelo)
	-- muro pintado em blocos
	o:caixa("Muro", -11, 11, 0, 5, 16.8, 17.4, World.quartzo)
	local cores = { World.magenta, World.ciano, World.amarelo, World.lima, World.laranja, World.roxo, World.azul }
	for i = 0, 21 do
		local h = 1 + (i * 5) % 4
		o:enfeite("Pintura", -11 + i, -10 + i, 0, h, 16.7, 16.8, cores[i % 7 + 1])
		o:enfeite("Pintura", -11 + i, -10 + i, h, math.min(5, h + 1), 16.7, 16.8, cores[(i * 3 + 2) % 7 + 1])
	end
	o:ponto("skate", 0, 3, 3, 0)
end

-- Pergolado de 36 x 24 com as mesas de xadrez.
function C.pergolado(o: Kit.Obra)
	o:caixa("Deque", -18, 18, -0.8, 0.12, -12, 12, World.carvalho, LENHO)
	for _, x in { -17, 0, 17 } do
		for _, z in { -11, 11 } do
			o:caixa("Pilar", x - 0.4, x + 0.4, 0.12, 10, z - 0.4, z + 0.4, World.abeto)
		end
	end
	for _, z in { -11, 11 } do
		o:enfeite("Viga", -19, 19, 10, 10.8, z - 0.4, z + 0.4, World.abeto)
	end
	for i = 0, 12 do
		local x = -18 + i * 3
		o:enfeite("Ripa", x - 0.2, x + 0.2, 10.8, 11.4, -13, 13, World.abeto)
	end
	for i = 0, 5 do
		local x, z = -17 + i * 6, -11 + i * 5 % 3 * 7
		o:enfeite("Trepadeira", x, x + 5, 11.3, 12, z, z + 7, M.VERDES[i % 3 + 1], Enum.Material.Grass)
	end
	for i, p in { { -10, -5.4 }, { 7, -5.4 }, { -10, 5.4 }, { 7, 5.4 } } do
		C.xadrez(em(o, p[1], 0.12, p[2]), i)
	end
	local g = o:grupo("LuzDoPergolado")
	for _, x in { -8.5, 8.5 } do
		PatioPecas.luz(g:enfeite("Lampada", x - 0.5, x + 0.5, 9.2, 10.2, -0.5, 0.5, World.betula), 20, 0.4)
		g:enfeite("Fio", x - 0.05, x + 0.05, 10.2, 11, -0.05, 0.05, World.preto)
	end
	PatioPecas.noite(g)
end

---------------------------------------------------------------------------------------------
-- Rua

-- Abrigo do ponto de táxi (12 x 4), de frente para a rua.
function C.pontoDeTaxi(o: Kit.Obra)
	for _, x in { -5.8, 5.8 } do
		o:caixa("Pilar", x - 0.2, x + 0.2, 0, 9, 1.3, 1.7, GRAFITE)
	end
	o:vidro(-5.6, 5.6, 1, 8, 1.45, 1.55)
	o:caixa("Cobertura", -6.6, 6.6, 9, 9.5, -2, 2, GRAFITE)
	o:enfeite("Testeira", -6.6, 6.6, 8.9, 9.6, -2.1, -2, World.amarelo)
	o:letreiro("PONTO DE TÁXI", 0, 10.6, -1.6, 9, 1.7, World.amarelo, World.preto)
	o:caixa("Banco", -4, 4, 1.5, 1.85, 0, 1.2, World.carvalho)
	for _, x in { -3.4, 3.4 } do
		o:enfeite("Pe", x - 0.2, x + 0.2, 0, 1.5, 0.3, 0.9, GRAFITE)
	end
	local g = o:grupo("LuzDoPonto")
	PatioPecas.luz(g:enfeite("Lampada", -3, 3, 8.8, 8.95, -0.3, 0.3, World.betula), 14, 0.3)
	PatioPecas.noite(g)
	o:ponto("ponto_de_taxi", 0, 3, -2.2, 0)
end

-- Bicicletário: arcos ao longo de z.
function C.bicicletario(o: Kit.Obra, n: number)
	for i = 0, n - 1 do
		local z = (i - (n - 1) / 2) * 2.4
		for _, x in { -1.3, 1.3 } do
			o:caixa("Arco", x - 0.12, x + 0.12, 0, 2.6, z - 0.12, z + 0.12, World.cinza)
		end
		o:caixa("Arco", -1.42, 1.42, 2.6, 2.85, z - 0.12, z + 0.12, World.cinza)
	end
end

return C
