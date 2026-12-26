--!strict
-- Os dois prédios do porto (VOX-119): a Autoridade Portuária (atendimento, alfândega,
-- despachantes, vestiário e, em cima, a sala de controle virada para o cais) e o Armazém 1, de
-- tijolo e chapa, com carga solta. Mesmas coordenadas do Porto: z = 0 na beira da rua.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local B = require(script.Parent.PraiaPecas)
local DelegaciaMoveis = require(script.Parent.DelegaciaMoveis)
local I = require(script.Parent.IndustriaPecas)
local Kit = require(script.Parent.Kit)
local L = require(script.Parent.LixoPecas)
local Moveis = require(script.Parent.Moveis)
local N = require(script.Parent.PortoPecas)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Q = require(script.Parent.EmpresaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local U = require(script.Parent.UrbanoPecas)

local World = Style.World
local Mat = Style.Material
local em = P.em

local D = {}

D.SEDE = { 12, 82, 10, 50 } -- x0, x1, z0, z1
D.ARMAZEM = { 104, 194, 26, 106 }

local GRAFITE = World.cinza:Lerp(World.preto, 0.4)
local CLARO = World.quartzo
local MADEIRA = World.abeto:Lerp(World.carvalho, 0.4)
local PISO, ANDAR, TOPO = 0.4, 14, 26

---------------------------------------------------------------------------------------------
-- Autoridade Portuária

local PORTA: Kit.Vao = { 40, 50, PISO, PISO + 9 }
local SAIDA: Kit.Vao = { 41, 49, PISO, PISO + 9 }
local ESCADA = { 58, 76, 42.6, 48.8 } -- furo da laje: x0, x1, z0, z1

local function casco(o: Kit.Obra)
	local x0, x1, z0, z1 = D.SEDE[1], D.SEDE[2], D.SEDE[3], D.SEDE[4]
	o:caixa("Base", x0 - 0.5, x1 + 0.5, -2, PISO, z0 - 0.5, z1 + 0.5, World.cinzaClaro:Lerp(CLARO, 0.4))
	local frente: { Kit.Vao } = { PORTA, { 16, 34, 3.4, 10 }, { 56, 78, 3.4, 10 } }
	local fundos: { Kit.Vao } =
		{ SAIDA, { 15, 36, 5.6, 10 }, { 14, 46, ANDAR + 2.6, ANDAR + 10 }, { 60, 78, ANDAR + 4, ANDAR + 10 } }
	for i = 0, 3 do
		table.insert(frente, { 15 + i * 17, 28 + i * 17, ANDAR + 3, ANDAR + 9.6 })
	end
	local lado: { Kit.Vao } =
		{ { 14, 24, 3.4, 10 }, { 13, 23, ANDAR + 3, ANDAR + 9.6 }, { 30, 46, ANDAR + 3, ANDAR + 9.6 } }
	for _, l in
		{
			{ "x", z0, x0 - 0.5, x1 + 0.5, frente, -1 },
			{ "x", z1, x0 - 0.5, x1 + 0.5, fundos, 1 },
			{ "z", x0, z0 + 0.5, z1 - 0.5, lado, -1 },
			{ "z", x1, z0 + 0.5, z1 - 0.5, lado, 1 },
		} :: { any }
	do
		local vaos = l[5]
		local dentro, fora = CLARO, I.CONCRETO:Lerp(World.branco, 0.2)
		if l[6] == -1 then
			o:parede(l[1], l[2], l[3], l[4], PISO, TOPO, 1, fora, vaos, dentro)
		else
			o:parede(l[1], l[2], l[3], l[4], PISO, TOPO, 1, dentro, vaos, fora)
		end
		I.faixa(o, l[1], l[2], l[6], { l[3], l[4], 0, 1.6 }, vaos, GRAFITE)
		I.faixa(o, l[1], l[2], l[6], { l[3], l[4], ANDAR - 1.4, ANDAR + 0.4 }, vaos, GRAFITE)
		for _, v in vaos do
			if v[3] > PISO + 1 then
				o:janela(l[1], l[2], v, GRAFITE, GRAFITE)
			end
		end
	end
	o:portaNoVao("x", z0, PORTA, GRAFITE, GRAFITE, true)
	o:portaNoVao("x", z1, SAIDA, GRAFITE, GRAFITE, true, true)
	o:laje("Laje", x0 + 0.5, x1 - 0.5, z0 + 0.5, z1 - 0.5, ANDAR - 1, ANDAR, World.cinzaClaro, { ESCADA })
	o:caixa("Cobertura", x0 - 1.6, x1 + 1.6, TOPO, TOPO + 1, z0 - 1.6, z1 + 1.6, GRAFITE)
	for _, q in { { x0 - 1.6, x1 + 1.6, z0 - 1.6, z0 - 1 }, { x0 - 1.6, x1 + 1.6, z1 + 1, z1 + 1.6 } } do
		o:caixa("Platibanda", q[1], q[2], TOPO + 1, TOPO + 2.6, q[3], q[4], GRAFITE)
	end
	-- marquise, letreiro e o que fica no telhado
	o:caixa("Marquise", 36, 54, PISO + 10, PISO + 10.7, 2.4, z0 - 0.5, GRAFITE)
	for _, x in { 37, 53 } do
		o:caixa("Pilar", x - 0.4, x + 0.4, -0.5, PISO + 10, 3, 3.8, GRAFITE)
	end
	o:luminaria(45, PISO + 10, 6, 6, 1, 18, 0.4)
	o:letreiroGrande("AUTORIDADE PORTUÁRIA", 47, ANDAR - 0.5, z0 - 1, 40, 2.6, GRAFITE, World.branco)
	local t = o:grupo("Telhado")
	for _, x in { 20, 30 } do
		t:caixa("ArCondicionado", x - 3, x + 3, TOPO + 1, TOPO + 4.4, 34, 39, World.cinzaClaro)
		t:coluna("Ventilador", x, 36.5, TOPO + 4.4, TOPO + 4.7, 3.6, I.ESCURO, false)
	end
	t:caixa("CasaDoRadar", 60, 70, TOPO + 1, TOPO + 7, 26, 36, I.CONCRETO)
	t:barra("Mastro", Vector3.new(65, TOPO + 7, 31), Vector3.new(65, TOPO + 19, 31), 0.6, 0.6, I.ACO)
	em(t, 65, TOPO + 15, 31, 25):caixa("Radar", -5, 5, -0.7, 0.7, -0.6, 0.4, World.quartzo)
	for _, q in { { 63, 12 }, { 67.4, 9 } } do
		t:barra("Antena", Vector3.new(q[1], TOPO + 7, 34), Vector3.new(q[1], TOPO + 7 + q[2], 34), 0.18, 0.18, I.ESCURO)
	end
end

-- Parede interna branca com rodapé.
local function interna(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	a: number,
	b: number,
	y0: number,
	y1: number,
	vaos: { Kit.Vao }
)
	o:parede(eixo, pos, a, b, y0, y1, 0.5, CLARO, vaos)
end

-- Tela com linhas de mapa (parede em +z).
local function telaDeNavios(o: Kit.Obra, largura: number, alto: number)
	local m = largura / 2
	o:enfeite("Tela", -m, m, 0, alto, -0.3, 0, I.ESCURO)
	o:enfeite(
		"Tela",
		-m + 0.25,
		m - 0.25,
		0.25,
		alto - 0.25,
		-0.36,
		-0.3,
		World.azul:Lerp(World.preto, 0.55),
		Mat.light
	)
	o:enfeite("Costa", -m + 0.25, -m * 0.2, 0.25, alto * 0.34, -0.42, -0.36, World.verde:Lerp(World.preto, 0.35))
	o:enfeite("Costa", -m + 0.25, m * 0.5, alto * 0.72, alto - 0.25, -0.42, -0.36, World.verde:Lerp(World.preto, 0.35))
	for i = 0, 4 do
		local x, y = -m * 0.1 + i * m * 0.2, alto * (0.42 + (i % 3) * 0.08)
		o:enfeite(
			"Navio",
			x - 0.35,
			x + 0.35,
			y - 0.12,
			y + 0.12,
			-0.44,
			-0.36,
			if i % 2 == 0 then World.lima else N.AMARELO
		)
	end
end

local function terreo(o: Kit.Obra)
	local g = o:grupo("Terreo")
	P.piso(g, 34, 56, 10.5, 49.5, PISO, World.pedra:Lerp(World.quartzo, 0.5), Mat.built)
	-- paredes: alfândega (esquerda), despachantes (direita), vestiário e escada nos fundos
	interna(g, "z", 34, 10.5, 49.5, PISO, ANDAR - 1, { { 18, 23, PISO, PISO + 8.4 }, { 39, 44, PISO, PISO + 8.4 } })
	interna(g, "z", 56, 10.5, 36, PISO, ANDAR - 1, { { 26, 31, PISO, PISO + 8.4 } })
	interna(g, "x", 33, 12.5, 33.75, PISO, ANDAR - 1, {})
	interna(g, "x", 36, 56, 81.5, PISO, ANDAR - 1, {})
	-- balcão de atendimento, de frente para a porta, com passagem dos dois lados
	g:caixa("Balcao", 39.5, 50.5, PISO, 3.8, 27, 28.6, MADEIRA, Mat.boardwalk)
	g:caixa("Tampo", 39.2, 50.8, 3.8, 4.1, 26.6, 29, World.quartzo)
	for _, x in { 42.4, 47.6 } do
		g:enfeite("Monitor", x - 1, x + 1, 4.4, 5.9, 28.1, 28.3, I.ESCURO)
		g:enfeite("Pe", x - 0.2, x + 0.2, 4.1, 4.5, 28.1, 28.3, I.ESCURO)
		Moveis.cadeira(em(g, x, PISO, 31, 0), GRAFITE)
	end
	g:ponto("recepcao", 45, 3, 24.4, 180)
	g:ponto("emprego_no_porto", 41, 3, 24.4, 180)
	Moveis.sofa(em(g, 36.6, PISO, 14.6, -90), 6, GRAFITE)
	Moveis.planta(em(g, 53.6, PISO, 13), 5)
	Moveis.planta(em(g, 36.4, PISO, 30.6), 5)
	telaDeNavios(em(g, 55.7, PISO + 4.2, 18.4, 90), 11, 5.6)
	for _, z in { 17, 30, 43 } do
		g:luminaria(45, ANDAR - 1, z, 7, 1.2, 24, 0.3, true)
	end
	-- alfândega: mesa de inspeção, esteira e prateleira de mercadoria apreendida
	local a = em(g, 23, PISO, 21.5)
	DelegaciaMoveis.placa(g, "ALFÂNDEGA", 34.3, PISO + 9.6, 20.5, -90, 8)
	a:caixa("Mesa", -8, 1, 0, 3.2, -3.2, 0, I.ACO)
	a:enfeite("Tampo", -8.2, 1.2, 3.2, 3.4, -3.4, 0.2, World.cinzaClaro)
	L.papelao(em(a, -5.4, 3.5, -1.7, 12), Random.new(4))
	a:enfeite("Maleta", -2.6, 0, 3.4, 4.6, -2.4, -0.9, World.marrom)
	a:ponto("alfandega", -3.4, 2.6, 2.8, 0)
	Q.portaPaletes(em(g, 21, PISO, 32.6), 15, 2, 4.4, { "caixa", "filme", "saco" }, 9)
	Moveis.arquivo(em(g, 14.6, PISO, 14.6, 90), 2)
	g:luminaria(23, ANDAR - 1, 18, 7, 1.2, 22, 0.3, true)
	g:luminaria(23, ANDAR - 1, 27, 7, 1.2, 22, 0.26, true)
	-- despachantes: duas mesas e arquivos
	DelegaciaMoveis.placa(g, "DESPACHANTES", 55.7, PISO + 9.6, 28.5, 90, 9)
	for i, x in { 64, 74 } do
		Moveis.escrivaninha(em(g, x, PISO, 19, 0), 7, MADEIRA)
		Moveis.cadeira(em(g, x, PISO, 22.6, 0), GRAFITE)
		Moveis.cadeira(em(g, x, PISO, 14.6, 180), GRAFITE)
		g:ponto("despachante", x, 3, 14.6, 180):SetAttribute("numero", i)
	end
	Moveis.arquivo(em(g, 70, PISO, 35.4), 5)
	g:luminaria(69, ANDAR - 1, 18, 9, 1.2, 24, 0.3, true)
	g:luminaria(69, ANDAR - 1, 29, 9, 1.2, 24, 0.26, true)
	-- vestiário dos estivadores
	DelegaciaMoveis.placa(g, "VESTIÁRIO", 34.3, PISO + 9.6, 41.5, -90, 7)
	I.armarios(em(g, 20, PISO, 33.4, 180), 6, World.azul:Lerp(World.cinza, 0.5))
	I.banco(em(g, 22, PISO, 41), 9)
	for i = 0, 4 do
		local x = 16 + i * 3
		g:enfeite("Cabide", x - 0.1, x + 0.1, PISO + 6, PISO + 6.4, 48.9, 49.5, I.ACO)
		g:enfeite("Colete", x - 0.8, x + 0.8, PISO + 3.4, PISO + 6, 49, 49.4, World.laranja:Lerp(World.marrom, 0.15))
		g:enfeite("Refletivo", x - 0.84, x + 0.84, PISO + 4.4, PISO + 4.8, 48.94, 49.42, World.quartzo)
	end
	g:ponto("uniforme_de_estivador", 22, 3, 45.6, 180)
	g:luminaria(23, ANDAR - 1, 41, 8, 1.2, 24, 0.3, true)
	-- escada para cima
	em(g, 0, 0, 0):grupo("Escada")
	local e = em(g, 0, 0, (ESCADA[3] + ESCADA[4]) / 2, 90) -- z da peça = x do porto
	local meia = (ESCADA[4] - ESCADA[3]) / 2 - 0.2
	e:lance(-meia, meia, ESCADA[2], ESCADA[1], PISO, ANDAR, nil, World.cinzaClaro)
	g:luminaria(78.6, ANDAR - 1, 40, 3, 1.2, 18, 0.32, true)
end

local function emCima(o: Kit.Obra)
	local g = o:grupo("AndarDeCima")
	local y = ANDAR
	interna(g, "z", 48, 26, 49.5, y, TOPO, { { 36, 41, y, y + 8.4 } })
	interna(g, "x", 26, 12.5, 48.25, y, TOPO, {})
	interna(g, "z", 40, 10.5, 26, y, TOPO, { { 16, 21, y, y + 8.4 } })
	-- guarda-corpo do furo da escada (aberto no lado de quem chega)
	g:guarda("x", ESCADA[3] - 0.3, ESCADA[1], ESCADA[2] + 0.4, y, GRAFITE)
	g:guarda("z", ESCADA[2] + 0.3, ESCADA[3], ESCADA[4], y, GRAFITE)
	-- controle: consoles virados para o cais e o mapa dos navios
	P.piso(g, 12.5, 48, 26, 49.5, y, World.cinza:Lerp(World.azul, 0.12), Mat.built)
	for i, x in { 19, 29, 39 } do
		local c = em(g, x, y, 44.6, 180)
		c:caixa("Console", -4, 4, 0, 2.9, -1.4, 1.2, GRAFITE)
		c:enfeite("Tampo", -4.2, 4.2, 2.9, 3.1, -1.6, 1.4, MADEIRA)
		for _, d in { -2.4, 0, 2.4 } do
			c:enfeite("Monitor", d - 1, d + 1, 3.4, 4.9, -0.9, -0.7, I.ESCURO)
			c:enfeite(
				"Imagem",
				d - 0.9,
				d + 0.9,
				3.5,
				4.8,
				-0.7,
				-0.66,
				World.azulClaro:Lerp(World.azul, 0.4),
				Mat.light
			)
		end
		Moveis.cadeira(em(g, x, y, 41, 180), GRAFITE)
		if i ~= 2 then
			continue
		end
		g:ponto("controle_do_porto", x, y + 3, 41, 180)
	end
	telaDeNavios(em(g, 27, y + 3.4, 26.4, 180), 20, 6.4)
	g:luminaria(22, TOPO, 38, 9, 1.2, 22, 0.24, true)
	g:luminaria(39, TOPO, 38, 9, 1.2, 22, 0.24, true)
	-- diretor
	Moveis.tapete(em(g, 25, y + 0.02, 17), 16, 9, World.azul:Lerp(World.preto, 0.4))
	Moveis.escrivaninha(em(g, 21, y, 18, 90), 8, World.marrom)
	Moveis.cadeira(em(g, 17, y, 18, -90), GRAFITE)
	Moveis.cadeira(em(g, 26, y, 16, 90), GRAFITE)
	Moveis.cadeira(em(g, 26, y, 20.4, 90), GRAFITE)
	Moveis.estante(em(g, 30, y, 25.6), 10, 8, World.marrom)
	g:ponto("diretoria_do_porto", 26, y + 3, 18, 90)
	g:luminaria(26, TOPO, 18, 8, 1.2, 24, 0.3)
	-- sala de reunião aberta, com vista para a rua
	Moveis.mesaDeReuniao(em(g, 62, y, 20), 16, 5, MADEIRA, GRAFITE)
	Moveis.planta(em(g, 79, y, 13), 5)
	Moveis.planta(em(g, 43, y, 13), 5)
	Moveis.sofa(em(g, 78.6, y, 32, 90), 8, GRAFITE)
	Moveis.mesaDeCentro(em(g, 73.4, y, 32), 3, 5)
	g:luminaria(60, TOPO, 20, 9, 1.2, 26, 0.3, true)
	g:luminaria(66, TOPO, 36, 9, 1.2, 26, 0.28, true)
end

function D.sede(o: Kit.Obra)
	local g = o:grupo("AutoridadePortuaria")
	casco(g)
	terreo(g)
	emCima(g)
	-- entrada pela calçada
	g:caixa("Calcada", 34, 56, -1, 0.03, -4, 9.5, World.cinzaClaro, Mat.sidewalk)
	I.viga(g, "Rampa", Vector3.new(45, -0.2, 7), Vector3.new(45, PISO - 0.2, 9.6), 12, 0.4, I.CONCRETO)
	I.viga(g, "Rampa", Vector3.new(45, -0.2, 53.4), Vector3.new(45, PISO - 0.2, 50.4), 10, 0.4, I.CONCRETO)
	U.lixeiras(em(g, 57.6, 0.03, 5))
end

---------------------------------------------------------------------------------------------
-- Armazém 1

local ALTO = 23
local TIJOLO = World.tijolo:Lerp(World.marrom, 0.4)
local CHAPA = World.pedra:Lerp(World.verde, 0.18):Lerp(World.cinza, 0.2)
local OESTE_: { Kit.Vao } = { { 60, 78, 0.1, 16 }, { 86, 91, 0.1, 8.6 }, { 32, 52, 15, 20 } }
local SUL: { Kit.Vao } = { { 116, 134, 0.1, 16 }, { 164, 182, 0.1, 16 }, { 142, 156, 15, 20 } }
local NORTE: { Kit.Vao } = {}
local LESTE: { Kit.Vao } = {}
for i = 0, 3 do
	table.insert(NORTE, { 110 + i * 21, 124 + i * 21, 15, 20 })
end
for i = 0, 2 do
	table.insert(LESTE, { 33 + i * 24, 47 + i * 24, 15, 20 })
end

local function fardo(o: Kit.Obra, tipo: string, s: Random)
	if tipo == "caixote" then
		local h = s:NextNumber(3.6, 6)
		N.caixote(o, s:NextNumber(4.5, 6), h, s:NextNumber(4.5, 6), s)
		if s:NextNumber() < 0.4 then
			N.caixote(em(o, 0.3, h, 0, s:NextNumber(-10, 10)), 3.6, 3, 3.8, s)
		end
	elseif tipo == "sacos" then
		for i = 0, s:NextInteger(0, 1) do
			Q.carga(em(o, 0, i * 3.4, 0, s:NextNumber(-3, 3)), "saco", 3, s:NextInteger(1, 4))
		end
	elseif tipo == "tambores" then
		Q.carga(o, "tambor", 3, s:NextInteger(1, 4))
	else
		for i = 0, s:NextInteger(1, 2) do
			Q.carga(em(o, 0, i * 3.3, 0, s:NextNumber(-4, 4)), "caixa", 2.8, s:NextInteger(1, 4))
		end
	end
end

function D.armazem(o: Kit.Obra)
	local g = o:grupo("Armazem1")
	local s = Random.new(1190)
	local x0, x1, z0, z1 = D.ARMAZEM[1], D.ARMAZEM[2], D.ARMAZEM[3], D.ARMAZEM[4]
	g:caixa("Piso", x0 - 0.5, x1 + 0.5, -2, 0.1, z0 - 0.5, z1 + 0.5, I.PISO, Enum.Material.Concrete)
	for _, l in
		{
			{ "x", z0, x0 - 0.5, x1 + 0.5, NORTE, -1 },
			{ "x", z1, x0 - 0.5, x1 + 0.5, SUL, 1 },
			{ "z", x0, z0 + 0.5, z1 - 0.5, OESTE_, -1 },
			{ "z", x1, z0 + 0.5, z1 - 0.5, LESTE, 1 },
		} :: { any }
	do
		local eixo, pos, a, b, vaos, fora = l[1], l[2], l[3], l[4], l[5], l[6]
		local dentro = World.cinzaClaro
		for _, camada in { { 0.1, 9.6, TIJOLO }, { 9.6, ALTO, CHAPA } } :: { any } do
			if fora == -1 then
				g:parede(eixo, pos, a, b, camada[1], camada[2], 1, camada[3], vaos, dentro)
			else
				g:parede(eixo, pos, a, b, camada[1], camada[2], 1, dentro, vaos, camada[3])
			end
		end
		I.faixa(g, eixo, pos, fora, { a, b, 9.2, 10 }, vaos, I.CONCRETO)
		I.faixa(g, eixo, pos, fora, { a, b, 0, 1.2 }, vaos, I.CONCRETO)
		I.nervuras(g, eixo, pos, fora, { a, b, 10, ALTO }, vaos, 3, CHAPA:Lerp(World.preto, 0.2))
		for _, v in vaos do
			if v[3] > 10 then
				g:janela(eixo, pos, v, I.ESCURO)
			end
		end
	end
	-- portões de correr abertos, com trilho em cima
	for _, v in { SUL[1], SUL[2] } do
		g:caixa("Trilho", v[1] - 1, v[2] + 10, 16.2, 16.9, z1 + 0.6, z1 + 1.4, I.ESCURO)
		g:caixa("PortaoDeCorrer", v[2] + 0.5, v[2] + 9, 0.3, 16.2, z1 + 0.7, z1 + 1.2, N.FERRUGEM)
		g:enfeite("Reforco", v[2] + 0.7, v[2] + 8.8, 7.6, 8.4, z1 + 1.2, z1 + 1.4, I.ESCURO)
	end
	g:caixa("Trilho", x0 - 1.4, x0 - 0.6, 16.2, 16.9, 50, 79, I.ESCURO)
	g:caixa("PortaoDeCorrer", x0 - 1.2, x0 - 0.7, 0.3, 16.2, 51, 59.5, N.FERRUGEM)
	g:portaNoVao("z", x0, OESTE_[2], I.ESCURO, I.ESCURO)
	em(g, x0 - 0.9, 19, 69, 90):letreiroGrande("ARMAZÉM 1", 0, 0, 0, 24, 3.6, I.ESCURO, World.quartzo)
	em(g, 149, 12.4, z1 + 1, 180):letreiroGrande("1", 0, 0, 0, 5, 5, I.ESCURO, World.quartzo)
	B.duasAguas(g, { x0 - 0.5, x1 + 0.5, z0 - 0.5, z1 + 0.5 }, ALTO, 10, 2, World.cinza:Lerp(N.FERRUGEM, 0.22), CHAPA)
	local zm, meia = (z0 + z1) / 2, (z1 - z0) / 2 + 2.5
	for i = 0, 15 do
		local x = x0 + 0.5 + i * 5.93
		for _, l in { -1, 1 } do
			g:barra(
				"Nervura",
				Vector3.new(x, ALTO + 10.6, zm),
				Vector3.new(x, ALTO + 10.6 - 10 * meia / ((z1 - z0) / 2 + 0.5), zm + l * meia),
				0.35,
				0.35,
				World.cinza:Lerp(World.preto, 0.2)
			)
		end
	end
	-- pilares e tesouras de aço
	for _, x in { 122, 140, 158, 176 } do
		for _, z in { z0 + 1.2, z1 - 1.2 } do
			g:caixa("Pilar", x - 0.5, x + 0.5, 0.1, ALTO, z - 0.6, z + 0.6, I.ESCURO)
		end
		g:enfeite("Tesoura", x - 0.3, x + 0.3, ALTO - 1, ALTO - 0.3, z0 + 0.5, z1 - 0.5, I.ESCURO)
		g:enfeite("Tesoura", x - 0.25, x + 0.25, ALTO - 0.3, ALTO + 9.4, zm - 0.3, zm + 0.3, I.ESCURO)
		for _, l in { -1, 1 } do
			g:barra("Tesoura", Vector3.new(x, ALTO, zm + l), Vector3.new(x, ALTO + 5, zm + l * 19), 0.4, 0.4, I.ESCURO)
		end
	end
	for _, x in { 126, 150, 174 } do
		for _, z in { 46, 86 } do
			g:luminaria(x, ALTO - 1, z, 5, 1.6, 38, 0.36, true)
		end
	end
	-- quadras de carga no chão, com corredores de 14 para o caminhão e a empilhadeira
	local tipos = { "caixote", "sacos", "caixote", "tambores", "caixas" }
	for i, q in
		{
			{ 110, 160, 38, 54 }, -- junto das estantes
			{ 138, 160, 82, 100 },
			{ 108, 113, 82, 82 },
			{ 186, 191, 60, 100 },
		}
	do
		for _, z in { q[3] - 3, q[4] + 3 } do
			PatioPecas.linha(em(g, 0, 0.08, 0), q[1] - 3, q[2] + 3, z - 0.15, z + 0.15, N.AMARELO)
		end
		for x = q[1], q[2], 7.2 do
			for z = q[3], q[4], 7.4 do
				if s:NextNumber() < 0.84 then
					fardo(
						em(g, x + s:NextNumber(-0.4, 0.4), 0.1, z, s:NextNumber(-5, 5)),
						tipos[(i + s:NextInteger(0, 4)) % 5 + 1],
						s
					)
				end
			end
		end
	end
	Q.portaPaletes(em(g, 134, 0.1, 27, 180), 52, 3, 5, { "caixa", "saco", "filme", "tambor" }, 77)
	Q.empilhadeira(em(g, 150, 0.1, 69, -70), N.AMARELO)
	Q.empilhadeira(em(g, 116, 0.1, 62, 160), World.laranja:Lerp(World.cinza, 0.35))
	Q.paleteira(em(g, 178, 0.1, 70, 40))
	-- sala do conferente
	local vidros: { Kit.Vao } = { { 170, 178, 3.4, 8 }, { 181, 186, 0.1, 8.4 } }
	g:parede("x", 46, 166, 193.5, 0.1, 10.4, 0.5, CLARO, vidros)
	g:parede("z", 166, 26.5, 46.25, 0.1, 10.4, 0.5, CLARO, { { 31, 41, 3.4, 8 } })
	g:vidro(170, 178, 3.4, 8, 45.9, 46.1)
	g:vidro(165.9, 166.1, 3.4, 8, 31, 41)
	g:caixa("TetoDaSala", 165.6, 193.5, 10.4, 11, 26.5, 46.4, World.cinzaClaro)
	Moveis.escrivaninha(em(g, 174, 0.1, 41, 0), 7, MADEIRA)
	Moveis.cadeira(em(g, 174, 0.1, 37.4, 180), GRAFITE)
	Moveis.arquivo(em(g, 188, 0.1, 27.8, 180), 3)
	I.armarios(em(g, 174, 0.1, 27, 180), 4, World.pedra)
	g:luminaria(180, 10.4, 37, 7, 1.2, 22, 0.32, true)
	g:ponto("conferente", 174, 3, 49.4, 0)
	g:ponto("carga_do_armazem", 125, 3, 76, 180):SetAttribute("numero", 1)
	g:ponto("carga_do_armazem", 173, 3, 76, 180):SetAttribute("numero", 2)
	I.extintor(em(g, 103.6 + 1.4, 0.1, 83, -90))
end

return D
