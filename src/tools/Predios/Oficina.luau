--!strict
-- Oficina (VOX-31), na zona industrial, longe da Concessionária: galpão de tijolo e chapa com 4
-- elevadores (cada um atrás do próprio portão), cabine de pintura, estoque de peças, recepção
-- com vista para o galpão e, no pátio, a vaga do guincho e a dos clientes.
--
-- Coordenadas: z = 0 na beira do lote (a rua em -Z), +z para os fundos; x = 0 no meio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Carros = require(script.Parent.CarrosPecas)
local E = require(script.Parent.EmpresaCasco)
local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Praca = require(script.Parent.PracaPecas)
local Q = require(script.Parent.EmpresaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local U = require(script.Parent.UrbanoPecas)

local World = Style.World
local Mat = Style.Material
local em = P.em

local O = {}

O.X = 45
O.Z0, O.Z1 = 28, 76
O.ALTO = 18
O.BOXES = { -20, -8, 4, 16 } -- meio de cada elevador
O.CABINE = { 22.6, 44 } -- cabine de pintura (x)
O.CALCADA = 13

local PISO = E.PISO
local X, Z0, Z1, ALTO = O.X, O.Z0, O.Z1, O.ALTO
local TIJOLO = World.tijolo:Lerp(World.vermelho, 0.28)
local CHAPA = World.cinza:Lerp(World.azul, 0.18)
local ACO = World.cinzaClaro:Lerp(World.quartzo, 0.3)
local ESCURO = E.ESCURO
local EPOXI = World.quartzo:Lerp(World.cinzaClaro, 0.62)
local COR = World.laranja
local PORTAO = PISO + 11.6
local MEIO = 13 -- altura do tijolo; daí para cima, chapa
local REC = -26 -- parede entre a recepção e o galpão
local Z_REC = Z0 + 18
local CAB_Z = Z0 + 27 -- fundo da cabine

---------------------------------------------------------------------------------------------
-- Casco

local function portao(o: Kit.Obra, noite: Kit.Obra, x: number, meia: number)
	o:caixa("Tambor", x - meia - 0.5, x + meia + 0.5, PORTAO, PORTAO + 1.7, Z0 + 1, Z0 + 2.7, World.cinza)
	for i = 0, 2 do
		o:enfeite("Portao", x - meia, x + meia, PORTAO - 0.4 - i * 0.45, PORTAO - i * 0.45, Z0 + 0.3, Z0 + 0.6, ACO)
	end
	for _, s in { -1, 1 } do
		local a = x + s * meia
		o:enfeite("Trilho", a - 0.25, a + 0.25, PISO, PORTAO, Z0 - 0.15, Z0 + 1.2, World.cinza)
	end
	local l = noite:enfeite("Lampada", x - 1.4, x + 1.4, 13.6, 14, Z0 - 1, Z0 - 0.3, World.betula)
	PatioPecas.luz(l, 22, 0.55)
end

local function paredes(o: Kit.Obra)
	local porta = { -38, -32, PISO, 8.8 }
	local vidro = { -43, -28, 3.6, 9.4 }
	local frente: { Kit.Vao } = { porta, vidro }
	for _, x in O.BOXES do
		table.insert(frente, { x - 5, x + 5, PISO, PORTAO })
	end
	local cab = (O.CABINE[1] + O.CABINE[2]) / 2
	table.insert(frente, { cab - 6, cab + 6, PISO, PORTAO })
	local tras: { Kit.Vao } = { { -13, -8, PISO, 8.8 } }
	for _, x in { -21, 0, 12, 33 } do
		table.insert(tras, { x - 4, x + 4, 13.6, 16.6 })
	end
	local lado: { Kit.Vao } = { { Z0 + 5, Z0 + 14, 4, 9 }, { Z0 + 30, Z0 + 40, 13.6, 16.6 } }
	for _, q in { { PISO, MEIO, TIJOLO }, { MEIO, ALTO, CHAPA } } do
		local a, b, cor = q[1] :: number, q[2] :: number, q[3] :: Color3
		o:parede("x", Z0 + 0.5, -X, X, a, b, 1, cor, frente, E.INTERNA)
		o:parede("x", Z1 - 0.5, -X, X, a, b, 1, E.INTERNA, tras, cor)
		o:parede("z", -X + 0.5, Z0 + 1, Z1 - 1, a, b, 1, cor, lado, E.INTERNA)
		o:parede("z", X - 0.5, Z0 + 1, Z1 - 1, a, b, 1, E.INTERNA, { lado[2] }, cor)
	end
	M.vidraca(o, "x", Z0 + 0.5, vidro, 4.4, { { porta[1], porta[2], 3.6, 8.8 } })
	M.portaDeVidro(o, "x", Z0 + 0.5, porta)
	M.porta(o, "x", Z1 - 0.5, tras[1], true)
	for i = 2, #tras do
		M.vidraca(o, "x", Z1 - 0.5, tras[i], 2.7)
	end
	M.vidraca(o, "z", -X + 0.5, lado[1], 3)
	M.vidraca(o, "z", -X + 0.5, lado[2], 3.4)
	M.vidraca(o, "z", X - 0.5, lado[2], 3.4)
	-- pilares de tijolo entre os portões, cinta de concreto e nervuras da chapa
	for _, x in { -X, -26, -14, -2, 10, 22, X } do
		local a, b = math.max(x - 0.9, -X - 0.3), math.min(x + 0.9, X + 0.3)
		o:caixa("Pilar", a, b, 0, MEIO, Z0 - 0.5, Z0, TIJOLO:Lerp(World.preto, 0.18))
	end
	for _, z in { Z0, Z1 } do
		local a, b = if z == Z0 then z - 0.6 else z, if z == Z0 then z else z + 0.4
		o:enfeite("Cinta", -X - 0.4, X + 0.4, MEIO - 0.3, MEIO + 0.4, a, b, World.cinzaClaro)
		for i = 0, 29 do
			local x = -X + 1.5 + i * 3
			o:enfeite("Nervura", x - 0.15, x + 0.15, MEIO + 0.4, ALTO, a + 0.25, b - 0.05, CHAPA:Lerp(World.preto, 0.2))
		end
	end
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, X, X + 0.4)
		o:enfeite("Cinta", a, b, MEIO - 0.3, MEIO + 0.4, Z0, Z1, World.cinzaClaro)
		for i = 0, 11 do
			local z = Z0 + 2 + i * 4
			local c, d = P.lados(s, X, X + 0.2)
			o:enfeite("Nervura", c, d, MEIO + 0.4, ALTO, z - 0.15, z + 0.15, CHAPA:Lerp(World.preto, 0.2))
		end
	end
	-- marquise da recepção
	o:caixa("Marquise", -44, -27, 10, 10.6, Z0 - 4, Z0 - 0.5, COR)
	local noite = o:grupo("LuzDaFrente")
	PatioPecas.luz(noite:enfeite("Lampada", -36.4, -33.6, 9.88, 10, Z0 - 2.6, Z0 - 1.6, World.betula), 18, 0.5)
	for _, x in O.BOXES do
		portao(o, noite, x, 5)
	end
	portao(o, noite, cab, 6)
	PatioPecas.noite(noite)
	-- número de cada box em cima do portão
	for i, x in O.BOXES do
		o:letreiro(tostring(i), x, PORTAO + 0.75, Z0 - 0.1, 2.2, 1.3, World.quartzo, World.cinza)
	end
end

local function telhado(o: Kit.Obra)
	local g = o:grupo("Telhado")
	local y, sobe = ALTO + 0.6, 7
	g:caixa("Laje", -X, X, ALTO, y, Z0, Z1, E.INTERNA)
	for _, z in { Z0, Z1 - 1 } do
		g:frontao(-X, X, y, y + sobe, z, z + 1, CHAPA)
	end
	for _, s in { -1, 1 } do
		local a, b = Vector3.new(s * (X + 1.4), y - 0.25, 0), Vector3.new(0, y + sobe + 0.1, 0)
		local d = (b - a) * -s
		local eixo = Vector3.new(0, 0, 1)
		local cf = CFrame.fromMatrix((a + b) / 2 + eixo * (Z0 + Z1) / 2, d.Unit, eixo:Cross(d.Unit))
		Pecas.nova(
			g.pai,
			"Telha",
			Vector3.new(d.Magnitude, 0.5, Z1 - Z0 + 2.6),
			g.cf * cf,
			World.cinzaClaro,
			Mat.built,
			true
		)
		-- telhas de luz
		for i = 0, 2 do
			local z = (i - 1) * 15
			Pecas.nova(
				g.pai,
				"TelhaDeLuz",
				Vector3.new(d.Magnitude * 0.55, 0.1, 3),
				g.cf * cf * CFrame.new(0, 0.3, z),
				World.azulClaro:Lerp(World.branco, 0.5),
				Mat.glass,
				false
			)
		end
	end
	g:caixa("Cumeeira", -0.8, 0.8, y + sobe - 0.1, y + sobe + 0.6, Z0 - 1.4, Z1 + 1.4, CHAPA)
	for _, z in { 40, 52, 64 } do
		g:coluna("Exaustor", 0, z, y + sobe, y + sobe + 2.2, 2.8, World.cinzaClaro, false)
		g:coluna("Exaustor", 0, z, y + sobe + 2.2, y + sobe + 2.7, 3.8, World.cinza, false)
	end
	-- chaminé da cabine de pintura
	g:coluna("Chamine", 33, 50, y, y + 9, 2.6, ACO)
	g:coluna("Chamine", 33, 50, y + 9.6, y + 10, 3.6, ACO, false)
	g:coluna("Chamine", 33, 50, y + 9, y + 9.6, 1.4, World.cinza, false)
	-- letreiro na empena
	g:letreiroGrande("OFICINA VOXEL", 0, y + 2.4, Z0 - 0.3, 25, 3.2, CHAPA, World.quartzo)
	g:enfeite("Filete", -12.5, 12.5, y + 0.4, y + 0.7, Z0 - 0.45, Z0 - 0.3, COR)
end

local function forro(o: Kit.Obra)
	local g = o:grupo("Forro")
	for i = 1, 3 do
		local z = Z0 + i * 12
		g:enfeite("Tesoura", REC, X - 1, ALTO - 0.35, ALTO, z - 0.3, z + 0.3, World.cinza)
		g:enfeite("Tesoura", REC, X - 1, ALTO - 1.9, ALTO - 1.6, z - 0.2, z + 0.2, World.cinza)
		for j = 0, 11 do
			local a, b = REC + j * 5.83, REC + (j + 1) * 5.83
			local ya, yb = ALTO - 0.3, ALTO - 1.7
			if j % 2 == 1 then
				ya, yb = yb, ya
			end
			g:barra("Tesoura", Vector3.new(a, ya, z), Vector3.new(b, yb, z), 0.2, 0.2, World.cinza)
		end
	end
	for _, z in { Z0 + 6, Z0 + 18, Z0 + 30, Z0 + 42 } do
		for _, x in { -14, 10 } do
			g:luminaria(x, ALTO - 0.6, z, 9, 1, 30, 0.34, true)
		end
	end
	g:luminaria(33, ALTO - 0.6, Z0 + 42, 7, 1, 28, 0.34, true)
	g:luminaria(33, ALTO - 0.6, Z0 + 32, 7, 1, 28, 0.34, true)
end

---------------------------------------------------------------------------------------------
-- Galpão

-- Elevador de duas colunas; os braços ficam em `alto`. O carro, se houver, vem por cima.
local function elevador(o: Kit.Obra, alto: number)
	for _, s in { -1, 1 } do
		local x = s * 5
		o:caixa("Coluna", x - 0.55, x + 0.55, PISO, 12.6, -0.8, 0.8, COR)
		o:caixa("Sapata", x - 1, x + 1, PISO, PISO + 0.25, -1.6, 1.6, World.cinza)
		o:enfeite("Trilho", x - s * 0.62 - 0.08, x - s * 0.62 + 0.08, 0.4, 12.2, -0.4, 0.4, World.cinza)
		o:caixa("Carro", x - s * 0.9 - 0.4, x - s * 0.9 + 0.4, alto - 0.2, alto + 1.6, -0.9, 0.9, ESCURO)
		for _, z in { -4, 4 } do
			local a, b = Vector3.new(s * 4.2, alto, z * 0.15), Vector3.new(s * 2.2, alto, z)
			o:barra("Braco", a, b, 0.45, 0.35, World.amarelo)
			o:coluna("Apoio", s * 2.2, z, alto, alto + 0.45, 0.9, ESCURO, false)
		end
	end
	o:caixa("Travessa", -5.5, 5.5, 12.6, 13.2, -0.5, 0.5, COR)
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
		o:caixa("Prateleira", -m, m, y, y + 0.25, -2.8, 0, World.azul)
		for k = 0, math.floor(largura / 1.15) - 1 do
			local cf = o.cf * CFrame.new(-m + 0.8 + k * 1.15, y + 1.6, -1.4)
			Pecas.cilindro(o.pai, "Pneu", 2.7, 0.95, cf, ESCURO, Mat.built, false)
		end
	end
	for _, x in { -m, m } do
		o:caixa("Montante", x - 0.15, x + 0.15, 0, 10, -2.8, 0, World.azul)
	end
end

local function galpao(o: Kit.Obra)
	local g = o:grupo("Galpao")
	local zc = Z0 + 14
	local obras = {
		{ "rancho", 5.6 },
		{ "pixel", 3.2 },
		{ nil, 0.7 },
		{ "serrano", 0.7 },
	} :: { { any } }
	for i, x in O.BOXES do
		local b = em(g, x, 0, zc)
		local alto = obras[i][2] :: number
		elevador(b, alto)
		if obras[i][1] then
			local ficha = Carros.FICHAS[obras[i][1]]
			-- em cima dos braços; no chão, o carro só está estacionado no box
			local y = if alto > 1 then alto + 0.45 - ficha.chao else PISO
			Carros.carro(em(b, 0, y, 0), obras[i][1], if i == 4 then World.branco else nil)
		end
		-- box pintado no chão
		for _, s in { -1, 1 } do
			g:enfeite(
				"Linha",
				x + s * 5.9 - 0.12,
				x + s * 5.9 + 0.12,
				PISO,
				PISO + 0.04,
				Z0 + 1.2,
				Z0 + 26,
				World.amarelo
			)
		end
		b:ponto("elevador", 0, 3, 11, 0):SetAttribute("numero", i)
		carrinho(
			em(g, x + (if i % 2 == 0 then 3 else -3), PISO, Z0 + 27.4, i * 9 - 20),
			if i % 2 == 0 then COR else World.vermelho
		)
	end
	-- mancha de óleo no box vazio
	g:disco("Mancha", 4.8, PISO, zc + 2, 2.6, 0.03, ESCURO, false)
	g:disco("Mancha", 3.4, PISO, zc + 3.4, 1.2, 0.03, ESCURO, false)
	-- fundo: bancadas, pneus, compressor, motor na talha
	Q.bancada(em(g, -19.5, PISO, Z1 - 1.1), 11, World.vermelho)
	g:ponto("bancada", -19.5, 3, Z1 - 6, 0)
	Q.bancada(em(g, 0.6, PISO, Z1 - 1.1), 11, World.azul)
	estanteDePneus(em(g, 14, PISO, Z1 - 1.1), 13)
	for k = 0, 3 do
		pneu(g, 7, PISO + k * 0.96, Z1 - 7.4, true)
		if k < 2 then
			pneu(g, 10, PISO + k * 0.96, Z1 - 7, true)
		end
	end
	-- balança de rodas e girafa com motor
	local gi = em(g, -5, PISO, Z1 - 8.5, 25)
	for _, s in { -1, 1 } do
		gi:barra("Girafa", Vector3.new(s * 1.6, 0.4, -2.6), Vector3.new(s * 1.2, 0.4, 2), 0.4, 0.4, World.vermelho)
	end
	gi:caixa("Girafa", -0.3, 0.3, 0.4, 7, 1.7, 2.3, World.vermelho)
	gi:barra("Girafa", Vector3.new(0, 7, 2), Vector3.new(0, 7.8, -2.4), 0.4, 0.4, World.vermelho)
	gi:barra("Corrente", Vector3.new(0, 7.6, -2.2), Vector3.new(0, 4.6, -2.2), 0.12, 0.12, World.cinza)
	gi:caixa("Motor", -1.1, 1.1, 2.5, 4.4, -3.6, -0.9, World.cinzaClaro)
	gi:enfeite("Motor", -0.8, 0.8, 4.4, 4.8, -3.3, -1.2, World.vermelho)
	gi:enfeite("Motor", -0.5, 0.5, 2.8, 4, -3.9, -3.6, ESCURO)
	-- mangueiras de ar entre os boxes
	for _, x in { -14, -2, 10 } do
		g:coluna("Carretel", x, zc - 11, 11.2, 12, 1.8, COR, false)
		g:barra("Mangueira", Vector3.new(x, 11.2, zc - 11), Vector3.new(x, 6, zc - 11), 0.16, 0.16, ESCURO)
	end
end

-- Cabine de pintura fechada, com parede de vidro para o galpão e a mistura de tintas atrás.
local function pintura(o: Kit.Obra)
	local g = o:grupo("Pintura")
	local a, b = O.CABINE[1], O.CABINE[2]
	local x = (a + b) / 2
	local branca = World.branco
	local visor = { Z0 + 4, Z0 + 18, 3.4, 9.4 }
	local porta = { Z0 + 21, Z0 + 25, PISO, 8.4 }
	g:parede("z", a, Z0 + 1, CAB_Z, PISO, 14, 0.6, World.cinzaClaro, { visor, porta }, branca)
	M.vidraca(g, "z", a, visor, 4.7)
	M.porta(g, "z", a, porta)
	local passa = { x - 2.2, x + 2.2, PISO, 8.4 }
	g:parede("x", CAB_Z, a - 0.3, b, PISO, 14, 0.6, branca, { passa }, World.cinzaClaro)
	M.porta(g, "x", CAB_Z, passa)
	g:caixa("Teto", a - 0.3, b, 14, 14.5, Z0 + 1, CAB_Z + 0.3, branca)
	g:enfeite("Forro", b - 0.1, b, PISO, 14, Z0 + 1, CAB_Z - 0.3, branca)
	-- grelha no chão, luzes no teto e nas paredes
	g:enfeite("Piso", a + 0.3, b, PISO, PISO + 0.03, Z0 + 1, CAB_Z - 0.3, ACO)
	for _, s in { -1, 1 } do
		g:enfeite(
			"Grelha",
			x + s * 5.4 - 0.9,
			x + s * 5.4 + 0.9,
			PISO + 0.03,
			PISO + 0.08,
			Z0 + 3,
			CAB_Z - 3,
			World.cinza
		)
		for i = 0, 10 do
			local z = Z0 + 3.6 + i * 2
			g:enfeite("Grelha", x + s * 5.4 - 0.9, x + s * 5.4 + 0.9, PISO + 0.08, PISO + 0.12, z, z + 0.3, ESCURO)
		end
	end
	for _, z in { Z0 + 6, Z0 + 14, Z0 + 22 } do
		g:luminaria(x, 14, z, 15, 1.2, 22, 0.34, true)
		g:enfeite("Lampada", b - 0.3, b - 0.1, 3, 11, z - 0.5, z + 0.5, World.branco, Mat.light)
	end
	-- carro no fundo, só com o primer, vidros e rodas cobertos de papel
	local ficha = Carros.FICHAS.aurora
	local c = em(g, x, PISO, Z0 + 13.6, 0)
	Carros.carro(c, "aurora", World.cinzaClaro:Lerp(World.arenito, 0.35))
	local meia = ficha.meia - 0.2
	c:enfeite("Papel", -meia, meia, 3.7, 5.1, ficha.teto[1] + 0.4, ficha.teto[2] - 0.2, World.arenito)
	c:enfeite("Tinta", -ficha.meia - 0.06, ficha.meia + 0.06, 1.3, 3.2, -2.6, 2.4, World.azulClaro)
	-- pistola no tripé
	local t = em(g, a + 3.6, PISO, Z0 + 21, -30)
	for i = 0, 2 do
		local q = i * math.pi * 2 / 3
		t:barra(
			"Tripe",
			Vector3.new(0, 3, 0),
			Vector3.new(math.cos(q) * 1.1, 0, math.sin(q) * 1.1),
			0.16,
			0.16,
			World.cinza
		)
	end
	t:enfeite("Pistola", -0.2, 0.2, 3, 4, -0.2, 0.2, ACO)
	t:enfeite("Pistola", -0.15, 0.15, 3.7, 4, -1.1, -0.2, ACO)
	t:coluna("Copo", 0, 0, 4, 4.8, 0.7, World.azulClaro, false)
	g:ponto("pintura", x, 3, CAB_Z - 3.4, 0)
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
	local p = em(g, X - 1.1, PISO, Z1 - 11, 90)
	for i = 0, 3 do
		local y = 1 + i * 2.2
		p:caixa("Prateleira", -7, 7, y - 0.2, y, -1.8, 0, World.cinza)
		for k = 0, 8 do
			local cor = cores[(k + i * 3) % #cores + 1]
			p:coluna("Lata", -6.2 + k * 1.55, -0.9, y, y + 1.3, 1.1, ACO, false)
			p:enfeite("Rotulo", -6.6 + k * 1.55, -5.8 + k * 1.55, y + 0.3, y + 1, -1.52, -1.4, cor)
		end
	end
	for _, q in { -7, 7 } do
		p:caixa("Montante", q - 0.15, q + 0.15, 0, 9, -1.8, 0, World.cinza)
	end
	g:caixa("Mesa", 30, 38, PISO, 3.2, Z1 - 11, Z1 - 8, World.cinza)
	g:caixa("Mesa", 29.8, 38.2, 3.2, 3.5, Z1 - 11.2, Z1 - 7.8, ACO)
	for k = 0, 3 do
		g:coluna("Balde", 31 + k * 1.9, Z1 - 9.5, 3.5, 4.7, 1.3, World.branco, false)
		g:coluna("Balde", 31 + k * 1.9, Z1 - 9.5, 4.7, 4.75, 1.1, cores[k * 3 + 1], false)
	end
	Q.compressor(em(g, 32, PISO, Z1 - 3.4))
	-- capô e porta pintados, secando no cavalete
	for i, cor in { World.vermelho, World.azulClaro } do
		local s = g:em(CFrame.new(24.5, PISO, Z1 - 17 + i * 5) * CFrame.Angles(0, math.rad(90), 0))
		s:barra("Cavalete", Vector3.new(-1.6, 0, -1.2), Vector3.new(-1.6, 5, 0.4), 0.2, 0.2, World.amarelo)
		s:barra("Cavalete", Vector3.new(1.6, 0, -1.2), Vector3.new(1.6, 5, 0.4), 0.2, 0.2, World.amarelo)
		local placa = s:em(CFrame.new(0, 3, -0.5) * CFrame.Angles(math.rad(18), 0, 0))
		placa:caixa("Peca", -2, 2, -1.7, 1.9, -0.15, 0.1, cor)
	end
end

---------------------------------------------------------------------------------------------
-- Recepção, vestiário e estoque de peças

local function salas(o: Kit.Obra)
	local g = o:grupo("Salas")
	local alto = 11
	local visor = { Z0 + 3, Z0 + 11, 3.6, 9 }
	local porta = { Z0 + 13, Z0 + 17, PISO, 8.4 }
	local servico = { Z0 + 20, Z0 + 24, PISO, 8.4 }
	local guiche = { Z1 - 13, Z1 - 4, 3.4, 9 }
	local estoque = { Z1 - 17.6, Z1 - 14, PISO, 8.4 }
	g:parede("z", REC, Z0 + 1, Z1 - 1, PISO, ALTO, 0.6, E.INTERNA, { visor, porta, servico, guiche, estoque })
	M.vidraca(g, "z", REC, visor, 4)
	M.porta(g, "z", REC, porta)
	M.porta(g, "z", REC, servico)
	M.porta(g, "z", REC, estoque)
	g:caixa("Balcao", REC - 1.3, REC + 1.3, 3.1, 3.4, Z1 - 13, Z1 - 4, ACO)
	g:parede("x", Z_REC, -X + 1, REC - 0.3, PISO, alto, 0.6, World.abeto, nil, E.INTERNA)
	g:parede("x", Z1 - 18.4, -X + 1, REC - 0.3, PISO, alto, 0.6, E.INTERNA)
	g:caixa("Teto", -X + 1, REC - 0.3, alto, alto + 0.5, Z0 + 1, Z1 - 1, World.quartzo)
	-- recepção
	g:enfeite("Piso", -X + 1, REC - 0.3, PISO, PISO + 0.04, Z0 + 1, Z_REC - 0.3, World.carvalho, Mat.boardwalk)
	H.balcao(em(g, -36, PISO, Z0 + 12.4), 9, 2, COR)
	Moveis.cadeira(em(g, -38, PISO, Z0 + 15.4, 0), ESCURO)
	Moveis.cadeira(em(g, -34, PISO, Z0 + 15.4, 0), ESCURO)
	g:ponto("balcao_da_oficina", -36, 3, Z0 + 8.6, 180)
	H.longarina(em(g, -42.4, PISO, Z0 + 7, -90), 3, COR)
	Moveis.planta(em(g, -28, PISO, Z0 + 2.8), 5)
	-- rodas de liga na parede, atrás do balcão
	for i = 0, 3 do
		local cf = g.cf * CFrame.new(-41 + i * 3.3, 7.4, Z_REC - 0.6) * CFrame.Angles(0, math.pi / 2, 0)
		Pecas.cilindro(g.pai, "Roda", 2.5, 0.5, cf, ESCURO, Mat.built, false)
		Pecas.cilindro(g.pai, "Roda", 1.9, 0.6, cf, if i % 2 == 0 then ACO else World.latao, Mat.built, false)
		Pecas.cilindro(g.pai, "Roda", 0.6, 0.7, cf, ESCURO, Mat.built, false)
	end
	g:luminaria(-35, alto, Z0 + 6, 9, 1, 22, 0.36, true)
	g:luminaria(-35, alto, Z0 + 14, 9, 1, 20, 0.3, true)
	-- vestiário dos mecânicos
	H.vestiario(em(g, -37, PISO, Z_REC + 9.6), 6, World.azul, World.cinzaClaro)
	Moveis.mesaDeReuniao(em(g, -36.4, PISO, Z_REC + 4), 5, 2.6, World.abeto, World.cinza)
	H.pia(em(g, -42.6, PISO, Z_REC + 3.6, -90))
	g:luminaria(-35, alto, Z_REC + 5.5, 7, 1, 20, 0.34, true)
	g:ponto("ponto_do_mecanico", -33, 3, Z_REC + 7.4, 0)
	-- estoque de peças
	local tipos = { "caixa", "filme", "caixa" }
	Q.portaPaletes(em(g, -36, PISO, Z1 - 1.1), 16, 2, 4.4, tipos, 11)
	estanteDePneus(em(g, -X + 1.1, PISO, Z1 - 12, -90), 9)
	g:luminaria(-35, alto, Z1 - 9, 8, 1, 22, 0.34, true)
	g:ponto("estoque_de_pecas", REC + 3.4, 3, Z1 - 8.5, 90)
end

---------------------------------------------------------------------------------------------
-- Pátio

local function patio(o: Kit.Obra)
	local g = o:grupo("Patio")
	-- por baixo da calçada da rua, para não sobrar vão até o pátio
	g:caixa("Calcada", -50, 50, -1.4, -0.04, -6.5, 0, World.cinzaClaro, Mat.sidewalk)
	PatioPecas.asfalto(g, -50, 50, 0, Z0)
	g:caixa("Passeio", -50, 23, 0, 0.12, Z0 - 5, Z0, World.cinzaClaro, Mat.sidewalk)
	PatioPecas.entrada(em(g, -10, 0, 0), 8, O.CALCADA)
	PatioPecas.entrada(em(g, 35.5, 0, 0), 13.5, O.CALCADA)
	-- rampas até os portões
	for _, x in O.BOXES do
		g:caixa("Rampa", x - 5, x + 5, 0.01, 0.13, Z0 - 5.1, Z0, World.cinza, Mat.street)
	end
	-- faixa de pedestre da calçada até a recepção
	for i = 0, 5 do
		PatioPecas.linha(g, -29, -23.6, 1.4 + i * 3.6, 3.2 + i * 3.6)
	end
	-- clientes: duas vagas deitadas, no canto
	for i = 0, 2 do
		PatioPecas.linha(g, -47, -30, 1.4 + i * 9.4, 1.7 + i * 9.4)
	end
	PatioPecas.linha(g, -47.3, -47, 1.4, 20.5)
	for i = 1, 2 do
		local z = 6.2 + (i - 1) * 9.4
		g:caixa("Batente", -46.4, -45.8, 0, 0.6, z - 2.4, z + 2.4, World.cinzaClaro)
		g:ponto("vaga", -38, 3, z, 90):SetAttribute("numero", i)
	end
	-- vaga do guincho, listrada, de frente para a rua
	for _, x in { 40.2, 49.4 } do
		PatioPecas.linha(g, x - 0.2, x + 0.2, 1, 27.4, World.amarelo)
	end
	for i = 0, 6 do
		local q = g:em(CFrame.new(44.8, 0.03, 2.8 + i * 3.8) * CFrame.Angles(0, math.rad(32), 0))
		q:enfeite("Linha", -4.4, 4.4, 0, 0.05, -0.3, 0.3, World.amarelo)
	end
	Carros.guincho(em(g, 44.8, 0.05, 14.4), COR)
	g:ponto("guincho", 38, 3, 8, -90)
	-- canto entre as entradas: canteiro com muro baixo, pneus pintados
	g:caixa("Canteiro", 0.5, 20, 0, 1, 0.6, 5, World.cinzaClaro)
	g:enfeite("Canteiro", 1, 19.5, 1, 1.15, 1.1, 4.5, World.verde, Enum.Material.LeafyGrass)
	for i = 0, 4 do
		g:enfeite(
			"Arbusto",
			2.4 + i * 3.6,
			4.6 + i * 3.6,
			1.1,
			2.4 + i % 2 * 0.6,
			1.8,
			3.8,
			World.folha,
			Enum.Material.Grass
		)
	end
	U.lixeiras(em(g, 25.4, 0, Z0 - 2, 0))
	-- latões e pilha de pneus do lado da cabine
	for k = 0, 2 do
		pneu(g, 21.6, 0.12 + k * 0.96, Z0 - 2.2, true)
	end
	-- muro baixo com grade nas laterais e fundos com sucata
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 49.4, 50)
		local z0 = if s > 0 then Z0 else 0.4
		g:caixa("Muro", a, b, -0.6, 3, z0, 80, TIJOLO)
		g:caixa("Muro", a - 0.1, b + 0.1, 3, 3.3, z0, 80, World.cinzaClaro)
		local c, d = P.lados(s, X + 0.6, 49.4)
		PatioPecas.gramado(g, c, d, Z0 + 0.2, 80)
		for i = 0, 2 do
			Praca.frondosa(em(g, s * 47.4, 0.3, Z0 + 9 + i * 16, i * 35), 9 + i % 2 * 2, 4, World.folha)
		end
	end
	g:caixa("Passeio", -X - 0.4, X + 0.4, -1, 0.03, Z1, 80, World.cinzaClaro, Mat.sidewalk)
	g:caixa("Cacamba", 14, 22, 0, 3, Z1 + 0.6, 79.6, World.verde)
	g:enfeite("Sucata", 14.6, 21.4, 2.4, 3.5, Z1 + 1, 79.2, World.cinza)
	g:enfeite("Sucata", 16, 18.4, 3.2, 4.3, Z1 + 1.2, 78.6, World.vermelho)
end

-- Aonde se chega a pé (Andar.perdidos), com z = 0 na beira do lote.
function O.alvos(): { [string]: Vector3 }
	local cab = (O.CABINE[1] + O.CABINE[2]) / 2
	return {
		recepcao = Vector3.new(-36, PISO, Z0 + 8),
		atras_do_balcao = Vector3.new(-29.5, PISO, Z0 + 15),
		vestiario = Vector3.new(-29.5, PISO, Z_REC + 4),
		estoque = Vector3.new(-31, PISO, Z1 - 12),
		bancada = Vector3.new(-19.5, PISO, Z1 - 6),
		pneus = Vector3.new(14, PISO, Z1 - 6),
		box_vazio = Vector3.new(O.BOXES[3], PISO, Z0 + 14),
		box_4 = Vector3.new(O.BOXES[4], PISO, Z0 + 24.5),
		cabine = Vector3.new(cab - 7, PISO, CAB_Z - 4),
		tintas = Vector3.new(38, PISO, Z1 - 14),
		fundos = Vector3.new(-10.5, 0.03, Z1 + 2),
		guincho = Vector3.new(38, 0.03, 10),
		vaga = Vector3.new(-38, 0.03, 6),
	}
end

function O.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -40))
	local p = o:grupo("Predio")
	p:caixa("Base", -X - 0.2, X + 0.2, -2.4, PISO, Z0 - 0.2, Z1 + 0.2, World.cinza)
	p:enfeite("Piso", -X + 1, X - 1, PISO - 0.02, PISO + 0.02, Z0 + 1, Z1 - 1, EPOXI, Mat.sidewalk)
	paredes(p)
	telhado(o)
	forro(o)
	galpao(o)
	pintura(o)
	salas(o)
	patio(o)
end

return O
