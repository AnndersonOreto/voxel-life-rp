--!strict
-- Centro de cargas (VOX-32, pedido do dono): o depósito de mercadorias e o pátio de caminhões
-- juntos, na quadra inteira entre as duas ruas industriais. Pela Avenida Industrial entra quem
-- está a pé: a recepção, os balcões, o vestiário e a retirada das entregas pequenas. Nos fundos
-- ficam as 5 docas, na altura do baú dos caminhões, e o pátio, que atravessa a quadra de um
-- portão ao outro, com 4 vagas e o descanso dos motoristas.
--
-- Coordenadas: z = 0 na beira do lote (a Avenida Industrial em -Z), +z para os fundos; x = 0 no
-- meio. O piso do depósito fica em PISO, acima do pátio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local B = require(script.Parent.PraiaPecas)
local DelegaciaMoveis = require(script.Parent.DelegaciaMoveis)
local I = require(script.Parent.IndustriaPecas)
local Kit = require(script.Parent.Kit)
local L = require(script.Parent.LixoPecas)
local MataPecas = require(script.Parent.MataPecas)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Q = require(script.Parent.EmpresaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local T = require(script.Parent.CaminhoesPecas)
local U = require(script.Parent.UrbanoPecas)

local World = Style.World
local Mat = Style.Material
local em = P.em

local D = {}

D.LARGURA, D.FUNDO = 160, 128
D.PISO = T.PISO_DO_BAU
D.DOCAS = { -66, -49, -32, -15, 2 } -- x do meio de cada doca
D.VAGAS = { 32.5, 45.5, 58.5, 71.5 } -- x do meio de cada vaga de caminhão
D.PORTOES = { 101, 118 } -- z da entrada e da saída do pátio
D.CALCADA = 13

local PISO = D.PISO
local X0, X1, Z0, Z1, TOPO = -76, 22, 15, 75, 28
local SALA = 15 -- z dos fundos das salas da frente, contado de Z0
local MEZ = PISO + 11
local RAMPA = { 10, 19 }

local CHAPA = World.cinzaClaro:Lerp(World.azul, 0.14)
local CHAPA_ESCURA = CHAPA:Lerp(World.preto, 0.2)
local COR = World.laranja
local AZUL = World.azul:Lerp(World.preto, 0.4)
local TELHA = World.cinza:Lerp(World.preto, 0.12)
local CLARO = World.quartzo

local PORTA: Kit.Vao = { -15, -7, PISO, PISO + 9 }
local FRENTE: { Kit.Vao } = {
	PORTA,
	{ -38, -20, PISO + 2.6, PISO + 9 },
	{ -2, 16, PISO + 2.6, PISO + 9 },
	{ -72, -46, PISO + 14, PISO + 19 },
}
local ALTAS: { Kit.Vao } = {}
for _, x in { -30, -11, 8 } do
	table.insert(FRENTE, { x - 7, x + 7, TOPO - 6, TOPO - 2 })
end
for _, x in { -60, -36, -12, 10 } do
	table.insert(ALTAS, { x - 7, x + 7, TOPO - 6, TOPO - 2 })
end
local FUNDOS: { Kit.Vao } = table.clone(ALTAS)
for _, x in D.DOCAS do
	table.insert(FUNDOS, { x - 4.6, x + 4.6, PISO, PISO + 10 })
end
table.insert(FUNDOS, { RAMPA[1], RAMPA[2], PISO, PISO + 11 })
local LESTE: { Kit.Vao } =
	{ { 24, 38, TOPO - 6, TOPO - 2 }, { 52, 66, TOPO - 6, TOPO - 2 }, { 40, 46, PISO, PISO + 9 } }
local OESTE: { Kit.Vao } =
	{ { 20, 30, PISO + 14, PISO + 19 }, { 40, 54, TOPO - 6, TOPO - 2 }, { 58, 72, TOPO - 6, TOPO - 2 } }

---------------------------------------------------------------------------------------------
-- Casco

local function casca(o: Kit.Obra)
	o:caixa("Base", X0 - 0.5, X1 + 0.5, -2, PISO, Z0 - 0.5, Z1 + 0.5, I.CONCRETO, Mat.sidewalk)
	local lados = {
		{ "x", Z0, X0 - 0.5, X1 + 0.5, FRENTE, -1 },
		{ "x", Z1, X0 - 0.5, X1 + 0.5, FUNDOS, 1 },
		{ "z", X0, Z0 + 0.5, Z1 - 0.5, OESTE, -1 },
		{ "z", X1, Z0 + 0.5, Z1 - 0.5, LESTE, 1 },
	} :: { any }
	for _, l in lados do
		local eixo, pos, a, b, vaos, fora = l[1], l[2], l[3], l[4], l[5], l[6]
		if fora == -1 then
			o:parede(eixo, pos, a, b, PISO, TOPO, 1, CHAPA, vaos, CLARO)
		else
			o:parede(eixo, pos, a, b, PISO, TOPO, 1, CLARO, vaos, CHAPA)
		end
		I.nervuras(o, eixo, pos, fora, { a, b, PISO + 1.5, TOPO }, vaos, 2.6, CHAPA_ESCURA)
		I.faixa(o, eixo, pos, fora, { a, b, PISO + 11.6, PISO + 13 }, vaos, COR)
		I.faixa(o, eixo, pos, fora, { a, b, 0, PISO + 1.5 }, vaos, I.CONCRETO)
		for _, v in vaos do
			if v[3] > PISO + 1 then
				o:janela(eixo, pos, v, AZUL, AZUL)
			end
		end
	end
	for _, x in { X0 - 0.95, X1 } do
		for _, z in { Z0 - 0.95, Z1 } do
			o:caixa("Quina", x, x + 0.95, 0, TOPO, z, z + 0.95, AZUL)
		end
	end
	o:portaNoVao("x", Z0, PORTA, AZUL, I.ESCURO, true)
	o:portaNoVao("z", X1, LESTE[3], AZUL, I.ESCURO, true, true)
	B.duasAguas(o, { X0 - 0.5, X1 + 0.5, Z0 - 0.5, Z1 + 0.5 }, TOPO, 7, 2.2, TELHA, CHAPA)
	local zm, meia = (Z0 + Z1) / 2, (Z1 - Z0) / 2 + 2.7
	local cai = 7 / ((Z1 - Z0) / 2 + 0.5)
	for x = X0 - 1, X1 + 1, 7 do
		for _, s in { -1, 1 } do
			o:barra(
				"Nervura",
				Vector3.new(x, TOPO + 7.6, zm),
				Vector3.new(x, TOPO + 7.6 - meia * cai, zm + s * meia),
				0.35,
				0.35,
				TELHA:Lerp(World.preto, 0.25)
			)
		end
	end
	for _, x in { -58, -27, 4 } do
		o:coluna("Exaustor", x, zm, TOPO + 7, TOPO + 9.4, 3.4, I.ACO, false)
		o:coluna("Exaustor", x, zm, TOPO + 9.4, TOPO + 10, 4.4, I.ACO, false)
	end
	-- pilares e tesouras
	for _, x in { -57.5, -40.5, -23.5, -6.5 } do
		for _, z in { Z0 + 1.1, Z1 - 1.1 } do
			o:caixa("Pilar", x - 0.5, x + 0.5, PISO, TOPO, z - 0.6, z + 0.6, AZUL)
		end
		o:enfeite("Tesoura", x - 0.3, x + 0.3, TOPO - 0.9, TOPO - 0.2, Z0 + 0.5, Z1 - 0.5, AZUL)
		o:enfeite("Tesoura", x - 0.25, x + 0.25, TOPO - 0.2, TOPO + 6.6, zm - 0.3, zm + 0.3, AZUL)
		for _, s in { -1, 1 } do
			o:barra(
				"Tesoura",
				Vector3.new(x, TOPO, zm + s * 1),
				Vector3.new(x, TOPO + 3.4, zm + s * 14),
				0.4,
				0.4,
				AZUL
			)
		end
	end
	o:letreiroGrande("CENTRO DE CARGAS", -11, PISO + 15.4, Z0 - 0.8, 44, 4.2, AZUL, World.branco)
	em(o, -32, PISO + 15.4, Z1 + 0.8, 180):letreiroGrande("CENTRO DE CARGAS", 0, 0, 0, 44, 4.2, AZUL, World.branco)
end

-- Frente a pé: patamar, escada, rampa e jardim.
local function frente(o: Kit.Obra)
	o:caixa("Calcada", -80, 24, -1, 0.02, 0, Z0, World.pedra:Lerp(World.branco, 0.2), Mat.sidewalk)
	o:caixa("Patamar", -19, -3, -1, PISO, 9, Z0 - 0.5, I.CONCRETO, Mat.sidewalk)
	o:lance(-17, -5, 3, 9, 0, PISO, 0, I.CONCRETO)
	I.viga(o, "RampaDeAcesso", Vector3.new(-41, -0.3, 11.6), Vector3.new(-18.9, PISO - 0.25, 11.6), 5, 0.5, I.CONCRETO)
	for _, z in { 9.2, 14 } do
		o:barra("Corrimao", Vector3.new(-41, 3.2, z), Vector3.new(-19, PISO + 3.2, z), 0.22, 0.22, AZUL)
		for i = 0, 3 do
			local x = -41 + i * 7.3
			local y = PISO * i / 3
			o:enfeite("Balaustre", x - 0.12, x + 0.12, y, y + 3.2, z - 0.12, z + 0.12, AZUL)
		end
	end
	for _, x in { -18.7, -3.3 } do
		o:guarda("z", x, 9.2, 14.2, PISO, AZUL)
	end
	o:caixa("Marquise", -20, -2, PISO + 10.2, PISO + 10.9, 6.6, Z0 - 0.5, AZUL)
	for _, x in { -18.4, -3.6 } do
		o:caixa("PilarDaMarquise", x - 0.3, x + 0.3, PISO, PISO + 10.2, 9.4, 10, AZUL)
	end
	o:luminaria(-11, PISO + 10.2, 11, 5, 1, 16, 0.4)
	local s = Random.new(320)
	for _, r in { { -79, -46 }, { 2, 23 } } do
		PatioPecas.gramado(o, r[1], r[2], 3, 12.6)
		for i = 0, 2 do
			local x = r[1] + (r[2] - r[1]) * (i + 0.5) / 3
			if i == 1 then
				MataPecas.arvore(em(o, x, 0.3, 7), 13, 8, s)
			else
				MataPecas.arbusto(em(o, x, 0.4, 7.6), 2, s)
			end
		end
	end
	U.bicicletario(em(o, -30, 0, 4), 4, { COR, World.azul, World.lima })
end

---------------------------------------------------------------------------------------------
-- Dentro

-- Mapa das entregas na parede (+Z atrás): ruas, casas e alfinetes, sem texto.
local function mapaDeRotas(o: Kit.Obra)
	o:enfeite("Mapa", -6, 6, 0, 6, -0.25, 0, I.ESCURO)
	o:enfeite("Mapa", -5.7, 5.7, 0.3, 5.7, -0.32, -0.25, World.azulClaro)
	o:enfeite("Mapa", -4.8, 4.9, 0.7, 5.2, -0.38, -0.32, World.lima:Lerp(World.verde, 0.3))
	for _, r in { { -4.8, 4.9, 2, 2.25 }, { -4.8, 4.9, 3.7, 3.9 }, { -2.6, -2.4, 0.7, 5.2 }, { 1.6, 1.85, 0.7, 5.2 } } do
		o:enfeite("Rua", r[1], r[2], r[3], r[4], -0.42, -0.38, World.quartzo)
	end
	for i, p in { { -3.6, 4.4 }, { -1, 1.4 }, { 0.6, 4.5 }, { 3.2, 2.8 }, { 4, 4.6 }, { -4, 1.2 } } do
		o:disco("Alfinete", p[1], p[2], -0.5, 0.42, 0.24, if i % 2 == 0 then World.vermelho else COR)
	end
end

local function balcao(o: Kit.Obra, meia: number)
	o:caixa("Balcao", -meia, meia, 0, 3.2, -1, 1, AZUL)
	o:caixa("Tampo", -meia - 0.3, meia + 0.3, 3.2, 3.5, -1.4, 1.3, World.betula)
	o:enfeite("Faixa", -meia, meia, 1.9, 2.5, -1.06, -1, COR)
	for _, x in { -meia * 0.5, meia * 0.5 } do
		o:enfeite("Tela", x - 1, x + 1, 3.9, 5.3, 0.1, 0.3, World.preto)
		o:enfeite("Tela", x - 0.25, x + 0.25, 3.5, 3.9, 0.1, 0.3, World.preto)
	end
end

local function recepcao(o: Kit.Obra)
	local z = Z0 + SALA
	o:enfeite("PisoDaRecepcao", -41, 7, PISO, PISO + 0.04, Z0 + 0.5, z - 1, World.quartzo:Lerp(World.cinzaClaro, 0.4))
	local g = em(o, 0, PISO, z)
	-- dois balcões, com a passagem para o depósito no meio
	balcao(em(g, -29, 0, 0), 9)
	balcao(em(g, 1, 0, 0), 5.4)
	for i, x in { -33.5, -24.5 } do
		g:ponto("balcao_do_transportador", x, 3, -3.4, 180)
		Moveis.cadeira(em(g, x, 0, 3.2, 180), if i == 1 then COR else AZUL)
	end
	g:ponto("retirada_de_mercadoria", 1, 3, -3.4, 180)
	Moveis.cadeira(em(g, 1, 0, 3.2, 180), AZUL)
	for _, r in { { -38, -20 }, { -4.4, 6.4 } } do
		g:enfeite("Testeira", r[1], r[2], 9, 10.4, -0.5, 0.5, AZUL)
		for _, x in { r[1] + 0.3, r[2] - 0.3 } do
			g:caixa("Montante", x - 0.3, x + 0.3, 0, 9, -0.3, 0.3, AZUL)
		end
	end
	g:letreiro("Entregas", -29, 9.7, -0.55, 8, 1.2, AZUL, World.branco)
	g:letreiro("Empresas", 1, 9.7, -0.55, 8, 1.2, AZUL, World.branco)
	g:enfeite("FaixaNoChao", -19, -5.4, 0.05, 0.1, -0.3, 0.3, World.amarelo)
	-- espera
	I.banco(em(o, -29, PISO, Z0 + 2.4), 12)
	I.banco(em(o, 8, PISO, Z0 + 2.4), 10)
	Moveis.planta(em(o, -40, PISO, Z0 + 2.4), 5)
	Moveis.planta(em(o, -18.4, PISO, Z0 + 2.4), 4.4)
	mapaDeRotas(em(o, -41.4, PISO + 3, Z0 + 8, -90))
end

-- Vestiário, copa e, em cima, a sala da gerência com janela para o depósito.
local function salas(o: Kit.Obra)
	local x1, z = -42, Z0 + SALA + 6
	local topo = MEZ - 0.7
	local porta: Kit.Vao = { Z0 + 12.6, Z0 + 17.4, PISO, PISO + 8 }
	o:parede("z", x1, Z0 + 0.5, z, PISO, topo, 0.8, CLARO, { porta }, CLARO)
	o:parede("x", z, X0 + 0.5, x1 + 0.4, PISO, topo, 0.8, CLARO, {}, CLARO)
	o:portaNoVao("z", x1, porta, AZUL, I.ESCURO, true)
	o:caixa("Laje", X0 + 0.5, x1 + 0.4, topo, MEZ, Z0 + 0.5, z + 0.4, I.CONCRETO, Mat.sidewalk)
	o:enfeite(
		"PisoDoVestiario",
		X0 + 0.5,
		x1 - 0.4,
		PISO,
		PISO + 0.04,
		Z0 + 0.5,
		z - 0.4,
		World.azulClaro:Lerp(CLARO, 0.6)
	)
	I.armarios(em(o, -62, PISO, Z0 + 0.6, 180), 11, AZUL)
	I.armarios(em(o, X0 + 0.6, PISO, Z0 + 10.6, -90), 8, COR)
	I.banco(em(o, -61, PISO, Z0 + 8), 14)
	o:ponto("vestiario_do_transportador", -61, PISO + 3, Z0 + 5, 0)
	local copa = em(o, -58, PISO, z - 0.5)
	copa:caixa("Bancada", -7, 7, 0, 3, -2, 0, World.betula)
	copa:enfeite("Tampo", -7.2, 7.2, 3, 3.25, -2.2, 0, I.ESCURO)
	copa:caixa("Geladeira", 7.6, 10.6, 0, 7, -2.4, 0, World.branco)
	copa:enfeite("Puxador", 8, 8.2, 3, 5, -2.55, -2.4, I.ACO)
	copa:enfeite("Cafeteira", -5, -3.6, 3.25, 5, -1.6, -0.4, World.vermelho)
	copa:enfeite("Pia", -1, 1.6, 3.2, 3.3, -1.7, -0.4, I.ACO)
	o:luminaria(-60, topo, Z0 + 6, 5, 1.4, 20, 0.36)
	o:luminaria(-54, topo, Z0 + 16, 5, 1.4, 18, 0.36)
	-- gerência
	local alto = MEZ + 9.4
	local vidro: Kit.Vao = { Z0 + 3, z - 3, MEZ + 3, MEZ + 8 }
	local entra: Kit.Vao = { -49, -44, MEZ, MEZ + 8 }
	o:parede("z", x1, Z0 + 0.5, z, MEZ, alto, 0.8, CLARO, { vidro }, AZUL)
	o:parede("x", z, X0 + 0.5, x1 + 0.4, MEZ, alto, 0.8, CLARO, { entra, { -72, -53, MEZ + 3, MEZ + 8 } }, AZUL)
	o:janela("z", x1, vidro, AZUL)
	o:janela("x", z, { -72, -53, MEZ + 3, MEZ + 8 }, AZUL)
	o:portaNoVao("x", z, entra, AZUL, I.ESCURO, true, true)
	o:caixa("Forro", X0 + 0.5, x1 + 0.4, alto, alto + 0.4, Z0 + 0.5, z + 0.4, CLARO)
	Moveis.tapete(em(o, -62, MEZ, Z0 + 11), 14, 10, AZUL)
	Moveis.escrivaninha(em(o, -64, MEZ, Z0 + 11, 90), 8, World.abeto)
	Moveis.cadeira(em(o, -67.4, MEZ, Z0 + 11, -90), World.preto)
	Moveis.cadeira(em(o, -58, MEZ, Z0 + 9, 90), COR)
	Moveis.cadeira(em(o, -58, MEZ, Z0 + 13, 90), COR)
	Moveis.estante(em(o, X0 + 0.6, MEZ, Z0 + 5.4, -90), 7, 7.4, World.abeto)
	Moveis.planta(em(o, -45, MEZ, Z0 + 3), 5)
	mapaDeRotas(em(o, X0 + 0.6, MEZ + 2, Z0 + 15, -90))
	o:ponto("gerencia_do_centro_de_cargas", -60, MEZ + 3, Z0 + 11, -90)
	o:luminaria(-60, alto, Z0 + 10, 5, 1.4, 22, 0.36)
	-- passarela e escada do depósito
	local w = z + 0.4
	o:caixa("Passarela", -54.2, x1 + 0.4, MEZ - 0.4, MEZ, w, w + 5, I.ACO, Enum.Material.DiamondPlate)
	o:guarda("x", w + 4.8, -54, x1 + 0.4, MEZ, COR)
	o:guarda("z", x1 + 0.2, w, w + 4.8, MEZ, COR)
	local e = em(o, -54, PISO, w + 2.5, 90) -- o lance corre em z; aqui, ao longo de x
	e:lance(-2.3, 2.3, -14.3, 0, 0, MEZ - PISO, nil, I.ACO)
	for _, x in { -2.4, 2.4 } do
		e:barra("Corrimao", Vector3.new(x, 3.4, -14.3), Vector3.new(x, MEZ - PISO + 3.4, 0), 0.25, 0.25, COR)
		for i = 0, 3 do
			local y, z1 = (MEZ - PISO) * i / 3, -14.3 + 14.3 * i / 3
			e:enfeite("Balaustre", x - 0.12, x + 0.12, y, y + 3.4, z1 - 0.12, z1 + 0.12, COR)
		end
	end
end

-- Prateleiras altas, com corredores largos para a empilhadeira, e a esteira das entregas a pé.
D.ESTANTES = { { -59, 26, 54 }, { -24, 24, 47.4 }, { 4, 20, 47.4 } } -- x do meio, largura, z das costas

local function armazem(o: Kit.Obra)
	local g = o:grupo("Armazem")
	g:enfeite("Piso", X0 + 0.5, X1 - 0.5, PISO, PISO + 0.02, Z0 + SALA + 1, Z1 - 0.5, I.PISO, Mat.sidewalk)
	local tipos = { "caixa", "caixa", "filme", "saco", "tambor" }
	for i, e in D.ESTANTES do
		Q.portaPaletes(em(g, e[1], PISO, e[3] - 0.15), e[2], 4, 5, tipos, 40 + i)
		Q.portaPaletes(em(g, e[1], PISO, e[3] + 0.15, 180), e[2], 4, 5, tipos, 60 + i)
		-- protetores amarelos nas pontas
		for _, s in { -1, 1 } do
			local x = e[1] + s * (e[2] / 2 + 0.6)
			g:caixa("Protetor", x - 0.25, x + 0.25, PISO, PISO + 1.4, e[3] - 4.6, e[3] + 4.6, World.amarelo)
		end
	end
	-- corredores pintados
	for _, z in { 61.4, 73.4 } do
		g:enfeite("FaixaNoChao", X0 + 1, X1 - 1, PISO + 0.02, PISO + 0.07, z - 0.2, z + 0.2, World.amarelo)
	end
	-- entregas a pé: pacotes na esteira, com um lugar para cada entregador
	Q.esteira(em(g, 8, PISO, 36.6), 24, 3)
	local s = Random.new(77)
	for i = 0, 7 do
		local x = -2.4 + i * 2.9
		local w, h = s:NextNumber(0.6, 1), s:NextNumber(0.8, 1.7)
		g:caixa("Pacote", x - w, x + w, PISO + 3, PISO + 3 + h, 36.6 - 0.8, 36.6 + 0.8, Q.PAPELAO)
		g:enfeite("Fita", x - 0.12, x + 0.12, PISO + 3 + h, PISO + 3.05 + h, 35.8, 37.4, World.betula)
	end
	for i, x in { 0, 8, 16 } do
		g:enfeite("MarcaNoChao", x - 1.4, x + 1.4, PISO + 0.02, PISO + 0.08, 32.8, 34.4, COR)
		g:ponto("coleta_a_pe", x, PISO + 3, 33.6, 180):SetAttribute("numero", i)
	end
	-- balança, paleteiras e empilhadeiras
	local b = em(g, 17.4, PISO, 57.4)
	b:caixa("Balanca", -2.4, 2.4, 0, 0.3, -2.4, 2.4, I.ACO, Enum.Material.DiamondPlate)
	b:caixa("Coluna", -0.2, 0.2, 0.3, 4.4, 2.2, 2.6, I.ESCURO)
	b:enfeite("Visor", -0.9, 0.9, 4.2, 5.4, 2, 2.3, World.preto)
	Q.empilhadeira(em(g, -41, PISO, 53, 180), World.amarelo)
	Q.empilhadeira(em(g, -57, PISO, 67, 60), COR)
	Q.paleteira(em(g, -40, PISO, 68, 20))
	Q.paleteira(em(g, -23, PISO, 67.4, -40))
	for i, q in { { -72.6, 66 }, { -24, 64.6 }, { -8, 65 }, { 7.6, 66.4 } } do
		Q.carga(em(g, q[1], PISO, q[2], i * 7), if i % 2 == 0 then "filme" else "caixa", 3, i)
	end
	for _, z in { 45, 69 } do
		I.extintor(em(g, X0 + 0.6, PISO, z, -90))
	end
	I.extintor(em(g, X1 - 0.6, PISO, 49.4, 90))
	for _, x in { -58, -30, -9, 10 } do
		for _, z in { 40, 66 } do
			if x > -50 or z > 50 then
				g:luminaria(x, TOPO - 1.2, z, 5, 1.6, 34, 0.36)
			end
		end
	end
	g:luminaria(-29, TOPO - 1.2, 22, 6, 1.6, 34, 0.38)
	g:luminaria(0, TOPO - 1.2, 22, 6, 1.6, 34, 0.38)
end

---------------------------------------------------------------------------------------------
-- Docas e pátio

local function docas(o: Kit.Obra)
	local g = o:grupo("Docas")
	for i, x in D.DOCAS do
		-- portão enrolado, niveladora, para-choques e número
		g:enfeite("Portao", x - 4.9, x + 4.9, PISO + 10, PISO + 11.6, Z1 - 2, Z1 - 0.5, I.ACO)
		g:enfeite(
			"Niveladora",
			x - 3.4,
			x + 3.4,
			PISO,
			PISO + 0.06,
			Z1 - 6,
			Z1 + 0.5,
			I.ACO,
			Enum.Material.DiamondPlate
		)
		I.zebra(g, x - 3.4, x + 3.4, Z1 - 6.6, Z1 - 6, PISO + 0.02)
		for _, s in { -1, 1 } do
			local a, b = P.lados(s, 4.6, 5.3)
			g:enfeite("Vedacao", x + a, x + b, PISO, PISO + 10.4, Z1 + 0.5, Z1 + 1, World.preto)
			a, b = P.lados(s, 2.8, 4)
			g:caixa("ParaChoque", x + a, x + b, PISO - 1.6, PISO - 0.2, Z1 + 0.5, Z1 + 1.1, World.preto)
			PatioPecas.linha(g, x + s * 5.6 - 0.2, x + s * 5.6 + 0.2, Z1 + 1, Z1 + 28, World.amarelo)
		end
		g:enfeite("Vedacao", x - 5.3, x + 5.3, PISO + 10, PISO + 11, Z1 + 0.5, Z1 + 1, World.preto)
		em(g, x, PISO + 12.3, Z1 + 1, 180):letreiro(tostring(i), 0, 0, 0, 2.6, 2.2, AZUL, World.branco)
		local l = g:enfeite("Lampada", x - 1, x + 1, PISO + 13.4, PISO + 13.7, Z1 + 1, Z1 + 2.4, World.quartzo)
		PatioPecas.luz(l, 26, 0.6)
		g:ponto("coleta_de_caminhao", x, PISO + 3, Z1 - 4, 180):SetAttribute("numero", i)
	end
	PatioPecas.noite(g)
	T.bau(em(g, D.DOCAS[1], 0.03, Z1 + 14.3, 180), World.azul, World.quartzo, COR, false)
	T.bau(em(g, D.DOCAS[4], 0.03, Z1 + 14.3, 180), COR, World.quartzo, AZUL, true)
	-- rampa da empilhadeira
	local meio = (RAMPA[1] + RAMPA[2]) / 2
	I.viga(g, "Rampa", Vector3.new(meio, PISO - 0.25, Z1 + 0.4), Vector3.new(meio, -0.3, Z1 + 21), 8.6, 0.5, I.CONCRETO)
	for _, x in { RAMPA[1] - 0.2, RAMPA[2] + 0.2 } do
		I.viga(
			g,
			"Mureta",
			Vector3.new(x, PISO - 0.6, Z1 + 0.5),
			Vector3.new(x, -0.6, Z1 + 21),
			0.5,
			2.4,
			World.amarelo
		)
	end
	g:enfeite("Portao", RAMPA[1] - 0.3, RAMPA[2] + 0.3, PISO + 11, PISO + 12.6, Z1 - 2, Z1 - 0.5, I.ACO)
end

local function patio(o: Kit.Obra)
	local g = o:grupo("Patio")
	PatioPecas.asfalto(g, -80, 80, Z1 + 0.5, D.FUNDO)
	PatioPecas.asfalto(g, X1 + 0.5, 80, 68, Z1 + 0.5)
	for _, q in { { 80, -90 }, { -80, 90 } } do
		PatioPecas.entrada(em(g, q[1], 0, (D.PORTOES[1] + D.PORTOES[2]) / 2, q[2]), 8.5, D.CALCADA - 0.8)
	end
	-- seta do sentido: entra pela Rua Industrial 2 e sai pela 1
	for _, x in { 62, 14, -34, -66 } do
		local s = em(g, x, 0, 110.5)
		PatioPecas.linha(s, -4, 4, -0.35, 0.35)
		for _, z in { -1, 1 } do
			local p = s:enfeite("Seta", -1.6, 1.6, 0.03, 0.07, -0.35, 0.35, World.branco)
			p.CFrame = s.cf * CFrame.new(-3, 0.05, z * 1.05) * CFrame.Angles(0, math.rad(-z * 42), 0)
		end
	end
	for i, x in D.VAGAS do
		local v = em(g, x, 0, 100, 180)
		I.vaga(v, 6.2, 29, World.branco)
		g:ponto("vaga_de_caminhao", x, 3, 86, 180):SetAttribute("numero", i)
	end
	T.bau(em(g, D.VAGAS[4], 0.03, 86.5), World.verde, World.quartzo, World.lima, false)
	-- cerca, guaritas e cancelas
	I.alambrado(g, Vector3.new(-79.4, 0, 127.4), Vector3.new(79.4, 0, 127.4), 8)
	for _, s in { -1, 1 } do
		local de = if s == 1 then 48 else Z1 - 4
		I.alambrado(g, Vector3.new(s * 79.4, 0, de), Vector3.new(s * 79.4, 0, D.PORTOES[1]), 8)
		I.alambrado(g, Vector3.new(s * 79.4, 0, D.PORTOES[2]), Vector3.new(s * 79.4, 0, 127.4), 8)
		I.guarita(em(g, s * 73, 0, 122.6), COR)
		DelegaciaMoveis.cancela(em(g, s * 77, 0.03, 118.8, 90), 14)
	end
	-- contêineres e pilhas no fundo do pátio
	for i, q in { { -56, World.azul }, { -33, World.verde }, { 10, World.vermelho } } do
		local c = q[2]:Lerp(World.cinza, 0.25)
		I.conteiner(em(g, q[1], 0.03, 122.8, 90), c, i == 3)
		if i == 1 then
			I.conteiner(em(g, q[1] + 3, 8.43, 122.8, 90), COR:Lerp(World.cinza, 0.2))
		end
	end
	for i = 0, 3 do
		L.palete(em(g, -14, 0.03 + i * 0.5, 123, i * 6))
		L.palete(em(g, 28, 0.03 + i * 0.5, 123.4, 90 - i * 5))
	end
	for i, x in { -8, 40 } do
		Q.carga(em(g, x, 0.03, 123.4, i * 12), "caixa", 2.6, i)
	end
	for _, q in { { -46, 125.4 }, { 24, 100 }, { 50, 125.4 } } do
		I.poste(em(g, q[1], 0, q[2]), 20, q[2] == 100)
	end
	for _, q in { { -20, 112, 3 }, { 40, 106, 2.4 }, { -52, 92, 3.4 }, { 57, 92, 2.6 }, { -32, 99, 2 } } do
		g:coluna("Mancha", q[1], q[2], 0.03, 0.05, q[3], World.cinza:Lerp(World.preto, 0.4), false)
	end
end

-- Descanso dos motoristas: quiosque, mesas à sombra e banheiro.
local function descanso(o: Kit.Obra)
	local g = o:grupo("Descanso")
	g:caixa("Calcada", 24, 80, -1, 0.02, 0, 68, World.pedra:Lerp(World.branco, 0.2), Mat.sidewalk)
	-- saída do depósito
	g:caixa("Patamar", X1 + 0.5, 28, -1, PISO, 39, 47, I.CONCRETO, Mat.sidewalk)
	em(g, 28, 0, 43, 90):lance(-4, 4, 5.2, 0, 0, PISO, 0, I.CONCRETO)
	g:guarda("x", 39.2, X1 + 0.6, 28, PISO, AZUL)
	g:guarda("x", 46.8, X1 + 0.6, 28, PISO, AZUL)
	-- quiosque aberto para as mesas (+Z)
	local q = em(g, 62, 0.02, 12, 180)
	q:caixa("Piso", -8, 8, 0, 0.2, -4.5, 4.5, World.quartzo)
	q:caixa("Parede", -8, 8, 0.2, 9, 4, 4.5, COR)
	for _, x in { -7.75, 7.75 } do
		q:caixa("Parede", x - 0.25, x + 0.25, 0.2, 9, -4.5, 4, COR)
	end
	q:caixa("Balcao", -4.6, 7.5, 0.2, 3.4, -4.5, -3, AZUL)
	q:caixa("Tampo", -4.8, 7.5, 3.4, 3.7, -4.9, -2.7, World.betula)
	q:caixa("Bancada", -7.4, 7.4, 0.2, 3.2, 2.2, 4, World.betula)
	for i = 0, 2 do
		q:enfeite("Maquina", -5 + i * 4, -3 + i * 4, 3.2, 5.2, 2.6, 3.8, if i == 1 then World.vermelho else I.ACO)
	end
	q:enfeite("Cardapio", -5, 5, 6, 8.4, 3.8, 4, I.ESCURO)
	q:caixa("Telhado", -9, 9, 9, 9.6, -6.6, 5.2, AZUL)
	q:luminaria(0, 9, -1, 6, 1, 18, 0.4)
	q:letreiro("Lanchonete", 0, 8.2, -4.6, 9, 1.4, AZUL, World.branco)
	g:ponto("lanchonete", 62, 3, 19, 0)
	-- pergolado com as mesas
	for _, x in { 48, 74 } do
		for _, z in { 23, 37 } do
			g:caixa("Pilar", x - 0.35, x + 0.35, 0, 9, z - 0.35, z + 0.35, World.abeto, Mat.boardwalk)
		end
	end
	for _, z in { 23, 37 } do
		g:caixa("Viga", 46.5, 75.5, 9, 9.7, z - 0.35, z + 0.35, World.abeto, Mat.boardwalk)
	end
	for i = 0, 13 do
		local x = 47.4 + i * 2.1
		g:enfeite("Ripa", x - 0.2, x + 0.2, 9.7, 10.2, 21.4, 38.6, World.abeto, Mat.boardwalk)
	end
	for i, x in { 54, 67 } do
		U.mesa(em(g, x, 0.02, 30, 12), i == 1)
	end
	-- banheiros
	local b = em(g, 70, 0.02, 55, 0)
	local vaos: { Kit.Vao } = { { -6.4, -2.4, 0.2, 8 }, { 2.4, 6.4, 0.2, 8 } }
	b:caixa("Piso", -9, 9, 0, 0.2, -6, 6, World.quartzo)
	b:parede("x", -5.7, -9, 9, 0.2, 9.4, 0.6, I.CONCRETO, vaos, World.quartzo)
	b:parede("x", 5.7, -9, 9, 0.2, 9.4, 0.6, World.quartzo, {}, I.CONCRETO)
	for _, x in { -8.7, 8.7 } do
		b:parede("z", x, -5.4, 5.4, 0.2, 9.4, 0.6, I.CONCRETO, {}, I.CONCRETO)
	end
	b:caixa("Divisoria", -0.2, 0.2, 0.2, 9.4, -5.4, 5.4, World.quartzo)
	b:caixa("Telhado", -9.8, 9.8, 9.4, 10, -6.8, 6.8, AZUL)
	for i, v in vaos do
		b:portaNoVao("x", -5.7, v, if i == 1 then World.azul else COR, I.ESCURO)
		local x = if i == 1 then -6.4 else 6.4
		b:caixa("Vaso", x - 0.7, x + 0.7, 0.2, 1.7, 3, 5.2, World.branco)
		b:enfeite("Caixa", x - 0.8, x + 0.8, 1.7, 3.4, 4.6, 5.3, World.branco)
		b:caixa("Pia", if i == 1 then -2.6 else 0.4, if i == 1 then -0.4 else 2.6, 2.4, 3, 2.6, 5, World.branco)
		b:luminaria(x * 0.75, 9.4, 0, 2.4, 1, 13, 0.36)
	end
	-- jardim
	local s = Random.new(909)
	PatioPecas.gramado(g, 25, 41, 3, 34)
	PatioPecas.gramado(g, 41, 53, 3, 16)
	PatioPecas.gramado(g, 40, 58, 50, 66)
	for _, t in { { 32, 12, 15 }, { 33, 27, 13 }, { 47, 58, 15 }, { 48, 9, 11 } } do
		MataPecas.arvore(em(g, t[1], 0.3, t[2]), t[3], 9, s)
	end
	for _, t in { { 28, 19 }, { 38, 20 }, { 54, 54 }, { 43, 63 }, { 27, 31 } } do
		MataPecas.arbusto(em(g, t[1], 0.4, t[2]), 1.8, s)
	end
	Moveis.bancoDePraca(em(g, 43.2, 0.02, 28, 90))
	U.lixeiras(em(g, 44, 0.02, 21))
	I.poste(em(g, 44, 0, 46), 16, false)
	I.alambrado(g, Vector3.new(79.4, 0, 48), Vector3.new(79.4, 0, 1), 5)
end

---------------------------------------------------------------------------------------------

function D.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -D.FUNDO / 2))
	-- faixa de terreno do lado da Rua Industrial 1
	o:caixa("Calcada", -80, X0 - 0.5, -1, 0.02, Z0, Z1 + 0.5, World.pedra:Lerp(World.branco, 0.2), Mat.sidewalk)
	casca(o)
	frente(o)
	recepcao(o)
	salas(o)
	armazem(o)
	docas(o)
	patio(o)
	descanso(o)
end

function D.alvos(): { [string]: Vector3 }
	return {
		balcao_de_entregas = Vector3.new(-29, PISO, Z0 + 11),
		balcao_de_empresas = Vector3.new(1, PISO, Z0 + 11),
		coleta_a_pe = Vector3.new(8, PISO, 33.4),
		vestiario = Vector3.new(-60, PISO, 23),
		gerencia = Vector3.new(-54, MEZ, 22),
		corredor_das_estantes = Vector3.new(-41, PISO, 45),
		entre_as_estantes = Vector3.new(-9, PISO, 47),
		doca_1 = Vector3.new(D.DOCAS[1], PISO, 70),
		doca_5 = Vector3.new(D.DOCAS[5], PISO, 70),
		dentro_do_caminhao = Vector3.new(D.DOCAS[4], PISO + 0.03, 88),
		patio = Vector3.new(-40, 0.03, 110),
		vaga = Vector3.new(D.VAGAS[1], 0.03, 90),
		lanchonete = Vector3.new(62, 0.02, 19),
		banheiro = Vector3.new(65.6, 0.22, 55),
		saida = Vector3.new(-79, 0.03, 110),
		entrada_de_caminhoes = Vector3.new(79, 0.03, 110),
	}
end

return D
