--!strict
-- O lado de fora da Delegacia (VOX-29): praça com as bandeiras na frente (Rua do Sul),
-- estacionamento do público e gramado a oeste (Avenida Central) e, a leste e nos fundos, o
-- pátio da Polícia: muro em toda a volta com um portão só, vagas das viaturas, vaga do
-- comandante, praça de formatura com o palanque e a área de descanso. Entre o muro e o
-- asfalto há sempre uma faixa de árvores.
-- Coordenadas da obra da Delegacia (ver Delegacia.luau); o chão fica em y = 0. O pátio dos
-- presos fica em DelegaciaPrisao.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local D = require(script.Parent.DelegaciaMoveis)
local H = require(script.Parent.HospitalMoveis)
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

-- O que a quadra ocupa fora do lote, até as avenidas: x0, x1, z0, z1.
Patio.ALEM = {
	{ -97, -75, -64, 60 },
	{ -88, 20, 60, 122 },
	{ 20, 75, 60, 136 },
	{ 75, 190, -64, 192 },
}

-- Beira da calçada da Avenida Central (oeste) e da Avenida Industrial (fundos): { x, z }.
local AVENIDA = {
	{ -101, 0 },
	{ -97, 20 },
	{ -90, 33 },
	{ -80, 62 },
	{ -70, 79 },
	{ -60, 89 },
	{ -50, 95 },
	{ -40, 101 },
	{ -20, 110 },
	{ 0, 114 },
	{ 20, 118 },
	{ 40, 123 },
	{ 60, 129 },
	{ 80, 137 },
	{ 100, 145 },
	{ 120, 154 },
	{ 140, 165 },
	{ 160, 176 },
	{ 180, 187 },
	{ 200, 199 },
}
-- Trechos retos do muro e dos gramados ao longo da avenida.
local TRECHOS = {
	{ -88, 38 },
	{ -80, 61 },
	{ -68, 80 },
	{ -48, 96 },
	{ -20, 109.6 },
	{ 18, 117.4 },
	{ 50, 125.8 },
	{ 80, 136.8 },
	{ 110, 149.2 },
	{ 140, 164.6 },
	{ 187.8, 191 },
}
local LESTE = 187.8 -- muro leste
local MURO = 9
local RECUO = 11 -- da calçada da avenida até o muro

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

---------------------------------------------------------------------------------------------
-- Ao longo da avenida

-- z da beira da calçada da avenida em x.
local function beira(x: number): number
	for i = 1, #AVENIDA - 1 do
		local a, b = AVENIDA[i], AVENIDA[i + 1]
		if x <= b[1] then
			return a[2] + (b[2] - a[2]) * math.clamp((x - a[1]) / (b[1] - a[1]), 0, 1)
		end
	end
	return AVENIDA[#AVENIDA][2]
end

-- Um trecho reto: obra com a origem no meio dele, x ao longo e +Z para a avenida.
local function trecho(o: Kit.Obra, i: number): (Kit.Obra, number)
	local a, b = TRECHOS[i], TRECHOS[i + 1]
	local dx, dz = b[1] - a[1], b[2] - a[2]
	local cf = CFrame.new((a[1] + b[1]) / 2, 0, (a[2] + b[2]) / 2) * CFrame.Angles(0, math.atan2(-dz, dx), 0)
	return o:em(cf), math.sqrt(dx * dx + dz * dz) / 2
end

local function relva(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number, y: number?)
	o:caixa("Gramado", x0, x1, -0.7, 0.36 + (y or 0), z0, z1, World.lima, Enum.Material.Grass)
end

-- Gramado em colunas, de z0 até a faixa que acompanha a avenida.
local function relvaAteAvenida(o: Kit.Obra, x0: number, x1: number, z0: number, folga: number)
	local n = math.max(1, math.round((x1 - x0) / 10))
	local passo = (x1 - x0) / n
	for i = 0, n - 1 do
		local a, b = x0 + i * passo, x0 + (i + 1) * passo
		local fim = math.min(beira(a), beira(b)) - folga
		if fim > z0 + 1 then
			relva(o, a, b, z0, fim)
		end
	end
end

---------------------------------------------------------------------------------------------
-- Pátio da Polícia

-- Muro ao longo do x da obra, de a até b, com a face de fora em -Z.
local function muro(o: Kit.Obra, a: number, b: number)
	o:caixa("Muro", a, b, -1, MURO, -0.4, 0.4, World.quartzo)
	o:enfeite("Base", a, b, -0.5, 1.6, -0.6, 0.6, World.cinza)
	o:enfeite("Friso", a, b, MURO - 1.8, MURO - 1, -0.5, 0.5, AZUL)
	o:enfeite("Topo", a, b, MURO, MURO + 0.4, -0.7, 0.7, World.cinzaClaro)
	local n = math.max(1, math.round((b - a) / 14))
	for i = 0, n do
		local x = a + (b - a) * i / n
		o:caixa("Pilar", x - 0.8, x + 0.8, -1, MURO + 0.8, -0.8, 0.8, World.cinzaClaro)
	end
end

local PORTAO = { 60, 74 }
local Z_FRENTE = -50 -- muro da Rua do Sul

local function muros(o: Kit.Obra)
	-- Rua do Sul, com o único portão
	local f = em(o, 0, 0, Z_FRENTE)
	muro(f, 47.2, PORTAO[1] - 1)
	muro(f, PORTAO[2] + 1, LESTE)
	muro(em(o, 47.2, 0, 0, 90), -Z_FRENTE - 23.8, -Z_FRENTE) -- do canto do prédio até a frente
	muro(em(o, LESTE, 0, 0, -90), Z_FRENTE, 191 - RECUO - 1.6)
	-- fundos: do muro da prisão até a avenida, e ao longo dela
	muro(em(o, 18.2, 0, 0, -90), 97, 107)
	for i = 6, #TRECHOS - 1 do
		local t, m = trecho(o, i)
		-- a obra virada tem o x ao contrário: a primeira ponta é a do leste, que para no muro leste
		local ultimo = i == #TRECHOS - 1
		muro(em(t, 0, 0, -RECUO, 180), if ultimo then -m + 6 else -m - 1, if i == 6 then m else m + 1)
	end
	-- portão de correr, aberto para a direita de quem entra
	local g = o:grupo("Portao")
	for _, x in PORTAO do
		local a = if x == PORTAO[1] then x - 2 else x
		g:caixa("Pilar", a, a + 2, -1, 15, Z_FRENTE - 1.2, Z_FRENTE + 1.2, AZUL)
	end
	g:caixa("Viga", PORTAO[1], PORTAO[2], 12.4, 15, Z_FRENTE - 1.2, Z_FRENTE + 1.2, AZUL)
	g:enfeite("Friso", PORTAO[1] - 2.2, PORTAO[2] + 2.2, 15, 15.4, Z_FRENTE - 1.4, Z_FRENTE + 1.4, World.latao)
	g:letreiro("PÁTIO DA POLÍCIA", 67, 13.7, Z_FRENTE - 1.2, 12, 1.7, AZUL, World.branco)
	local c = em(g, 83, 0, Z_FRENTE + 1.5)
	for i = 0, 14 do
		c:enfeite("Barra", -7 + i - 0.12, -7 + i + 0.12, 0.6, 7.8, -0.12, 0.12, World.cinza)
	end
	for _, y in { 0.4, 4, 7.6 } do
		c:enfeite("Travessa", -7.2, 7.2, y, y + 0.35, -0.2, 0.2, World.cinza)
	end
	o:enfeite("Trilho", PORTAO[1], 90, 0.03, 0.08, Z_FRENTE + 1.3, Z_FRENTE + 1.7, World.cinzaClaro)
	o:letreiro("SÓ PESSOAL AUTORIZADO", 53, 5.2, Z_FRENTE - 0.4, 10, 1.6, World.vermelho, World.branco)
end

-- Texto pintado no chão, lido por quem olha para -Z (graus 0) ou +Z (180).
local function pintar(
	o: Kit.Obra,
	texto: string,
	x: number,
	z: number,
	larg: number,
	alt: number,
	graus: number,
	y: number
)
	local p = o:enfeite("Pintura", -alt / 2, alt / 2, 0, 0.05, -larg / 2, larg / 2, AZUL)
	p.CFrame = o.cf * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(graus - 90), 0)
	Pecas.escrever(p, texto, World.branco, { Enum.NormalId.Top })
end

-- Fileira de vagas ao longo do x; `sentido` 1: o carro entra andando para +Z.
local function vagas(
	o: Kit.Obra,
	x0: number,
	n: number,
	z0: number,
	z1: number,
	sentido: number,
	usadas: { [number]: string }
)
	for i = 0, n do
		local x = x0 + i * 10
		linha(o, x - 0.2, x + 0.2, z0, z1, World.amarelo)
		if i == n then
			break
		end
		local fundo = if sentido > 0 then z1 - 1.4 else z0 + 0.8
		o:caixa("Batente", x + 2, x + 8, 0, 0.5, fundo, fundo + 0.6, World.branco)
		local meio = (z0 + z1) / 2
		local graus = if sentido > 0 then 180 else 0
		if usadas[i + 1] == "viatura" then
			D.viatura(em(o, x + 5, 0.03, meio - sentido * 0.6, graus))
		elseif usadas[i + 1] == "moto" then
			for k = 0, 2 do
				D.moto(em(o, x + 2 + k * 3, 0.03, meio + sentido * 2, graus))
			end
		end
		o:ponto("vaga_de_viatura", x + 5, 1, meio, graus)
	end
end

local function viaturas(o: Kit.Obra)
	-- entrada com guarita e cancela, logo depois do portão
	asfalto(o, PORTAO[1], PORTAO[2], -60, -44)
	asfalto(o, 46.5, 178, -44, 52)
	asfalto(o, 18.6, 46.5, 30.5, 52)
	entrada(em(o, 67, 0, -60), 7, 12)
	D.guarita(em(o, 56.4, 0.3, -41.4))
	o:caixa("Ilha", 53.4, 59.2, -0.6, 0.3, -45, -37.4, CONCRETO, Mat.sidewalk)
	D.cancela(em(o, 59.9, 0.05, -40), 13)
	-- rampas dos portões da garagem; saída de serviço e entrada do choque na prisão
	rampa(o, 48.5, 13.4, -90, 31.4, 4)
	o:caixa("Patamar", 18.5, 28.4, -1, PISO, 30.5, 38.5, World.quartzo, Mat.sidewalk)
	rampa(o, 23.45, 40.2, 180, 9.9, 3.4)
	-- sentido da pista
	for _, a in
		{ { 67, -30, 180 }, { 67, -8, 180 }, { 100, -17, 90 }, { 140, -17, 90 }, { 140, 41, -90 }, { 100, 41, -90 } }
	do
		local s = em(o, a[1], 0, a[2], a[3])
		linha(s, -0.2, 0.2, -4, 0.4)
		s:barra("Seta", Vector3.new(0, 0.05, -4.4), Vector3.new(1.4, 0.05, -2.4), 0.4, 0.05, World.branco)
		s:barra("Seta", Vector3.new(0, 0.05, -4.4), Vector3.new(-1.4, 0.05, -2.4), 0.4, 0.05, World.branco)
	end
	-- três fileiras de vagas, com um canteiro de árvores no meio
	vagas(o, 84, 8, -44, -28, -1, { [1] = "viatura", [2] = "viatura", [5] = "viatura" })
	vagas(o, 84, 8, -6, 10, 1, { [3] = "viatura", [4] = "viatura", [8] = "viatura" })
	vagas(o, 84, 8, 14, 30, -1, { [1] = "moto", [6] = "viatura" })
	gramado(o, 84, 164, 10, 14)
	for i = 0, 3 do
		Moveis.arvore(em(o, 94 + i * 20, 0.3, 12, i * 50), 13 + i % 2 * 2, 7)
	end
	for _, x in { 84.8, 124, 163.2 } do
		Moveis.poste(em(o, x, 0.3, 12), 13)
	end

	-- vaga do comandante, ao lado da porta de serviço
	local c = em(o, 38, 0, 40)
	c:enfeite("VagaDoComandante", -9, 9, 0.03, 0.06, -6, 6, AZUL)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 5.6, 6)
		c:enfeite("Linha", -9, 9, 0.06, 0.1, a, b, World.latao)
	end
	c:enfeite("Linha", -9, -8.6, 0.06, 0.1, -5.6, 5.6, World.latao)
	pintar(c, "COMANDANTE", 3.6, 0, 10.4, 2.2, 90, 0.09)
	D.estrela(c:em(CFrame.new(-3.4, 0.06, 0) * CFrame.Angles(math.pi / 2, 0, 0)), 2.6, 0.1, World.latao)
	c:caixa("Batente", -8.4, -7.8, 0, 0.5, -3, 3, World.latao)
	local placaDele = em(c, -9.6, 0, 0, -90)
	placaDele:caixa("Suporte", -0.15, 0.15, 0, 5, -0.15, 0.15, World.cinza)
	placaDele:letreiro("EXCLUSIVA DO COMANDANTE", 0, 5.8, -0.1, 7, 1.6, AZUL, World.latao)
	c:ponto("vaga_do_comandante", 0, 1, 0, 90)
end

-- Faixas verdes entre o muro e o asfalto, por dentro e por fora.
local function verdes(o: Kit.Obra)
	-- por fora, na Rua do Sul
	gramado(o, 46, 59.6, -59.6, -50.6)
	gramado(o, 74.4, 190, -59.6, -50.6)
	cerca(o, 46.8, 58.6, -52.6, -51)
	cerca(o, 76.4, 187, -52.6, -51)
	for i = 0, 5 do
		Moveis.arvore(em(o, 84 + i * 19, 0.3, -56, i * 37), 12 + i % 3 * 2, 7)
	end
	-- por dentro: frente, leste e o canto da guarita
	gramado(o, 47.8, 53.4, -49.2, -26.8)
	gramado(o, 76, 178, -49.4, -44)
	gramado(o, 178, LESTE - 0.5, -49.4, 60)
	Moveis.arvore(em(o, 50.6, 0.3, -32, 20), 12, 6)
	for i = 0, 4 do
		Moveis.arvore(em(o, 94 + i * 20, 0.3, -46.8, i * 61), 13 + i % 2 * 3, 6.6)
	end
	for i = 0, 5 do
		Moveis.arvore(em(o, 183, 0.3, -40 + i * 18, i * 29), 13 + i % 3 * 2, 8)
	end
	for _, z in { -30, 6, 42 } do
		Moveis.poste(em(o, 179.4, 0.3, z), 12)
	end
	for _, x in { 84, 124, 164 } do
		Moveis.poste(em(o, x, 0.3, -46.4), 12)
	end
	-- ao longo da avenida: gramado e cerca-viva por fora, árvores dos dois lados
	for i = 1, #TRECHOS - 1 do
		local t, m = trecho(o, i)
		local ultimo = i == #TRECHOS - 1
		local y = 0.02 + i % 2 * 0.02
		relva(t, -m - 1, if ultimo then m - 11 else m + 1, -RECUO - 9, -RECUO, y)
		relva(t, -m - 1, if ultimo then m - 3 else m + 1, -RECUO, -0.4, y)
		if i >= 6 then
			cerca(t, -m + 0.6, if ultimo then m - 6 else m - 0.6, -RECUO + 0.8, -RECUO + 2.4)
			for k, u in { -0.55, 0.05, 0.6 } do
				if ultimo and k == 3 then
					break -- no canto não cabe
				end
				Moveis.arvore(em(t, m * u, 0.3, -4, k * 40), 12 + k * 1.5, 7)
				Moveis.arvore(em(t, m * (u + 0.2), 0.3, -RECUO - 5, k * 70), 14 - k, 7)
			end
		end
	end
	-- gramado de fora da prisão, até a avenida
	relvaAteAvenida(o, -38.4, 18, 97, 12)
	relvaAteAvenida(o, -76, -46.6, 31, 12)
	relva(o, -46.6, -38.4, 70.6, 86)
	for i, a in { { -66, 42 }, { -54, 54 }, { -70, 60 }, { -53, 74 }, { -34, 101 }, { -8, 104 }, { 10, 109 } } do
		Moveis.arvore(em(o, a[1], 0.3, a[2], i * 53), 13 + i % 3 * 2, 8)
	end
	Moveis.poste(em(o, -60, 0.3, 48), 11)
	Moveis.poste(em(o, -60, 0.3, 68), 11)
end

-- Praça de formatura: palanque do comandante e marcas para a tropa se alinhar.
local function formatura(o: Kit.Obra)
	local x0, x1, z0, z1 = 82, 142, 57, 120
	o:caixa("Calcada", 18.6, 178, -1, 0.12, 52, 57, CONCRETO, Mat.sidewalk)
	o:caixa("Praca", x0, x1, -1, 0.12, z0, z1, World.quartzo, Mat.sidewalk)
	local y = 0.12
	local function pinta(a: number, b: number, c: number, d: number, cor: Color3, alto: number?)
		o:enfeite("Marca", a, b, y, y + (alto or 0.04), c, d, cor)
	end
	-- moldura azul
	for _, x in { x0 + 1, x1 - 1.6 } do
		pinta(x, x + 0.6, z0 + 1, z1 - 1, AZUL)
	end
	pinta(x0 + 1.6, x1 - 1.6, z0 + 1, z0 + 1.6, AZUL)
	pinta(x0 + 1.6, x1 - 1.6, z1 - 1.6, z1 - 1, AZUL)
	-- quatro linhas de oito policiais, de frente para o palanque
	for l = 0, 3 do
		local z = 87 - l * 7
		pinta(88, 136, z + 1.5, z + 1.75, World.amarelo)
		pintar(o, tostring(l + 1), 86, z, 2, 2, 180, y)
		for k = 0, 7 do
			local x = 91 + k * 6
			pinta(x - 1.2, x + 1.2, z - 1.2, z + 1.2, AZUL)
			pinta(x - 0.75, x - 0.2, z - 0.8, z + 0.8, World.branco, 0.08)
			pinta(x + 0.2, x + 0.75, z - 0.8, z + 0.8, World.branco, 0.08)
			o:ponto("formacao", x, y + 3, z, 180)
		end
	end
	-- quem comanda a tropa fica à frente dela
	pinta(110.4, 113.6, 93.4, 96.6, World.latao)
	pinta(110.8, 113.2, 93.8, 96.2, AZUL, 0.08)
	D.estrela(o:em(CFrame.new(112, y + 0.08, 95) * CFrame.Angles(math.pi / 2, 0, 0)), 1, 0.08, World.latao)
	o:ponto("comando_da_tropa", 112, y + 3, 95, 0)

	-- palanque
	local g = em(o, 112, 0.1, 108):grupo("Palanque")
	local ALT = 3.4
	g:caixa("Palco", -12, 12, 0, ALT, -6, 6, AZUL)
	g:enfeite("Friso", -12.2, 12.2, ALT - 0.4, ALT, -6.2, 6.2, World.latao)
	g:enfeite(
		"Tapete",
		-11.6,
		11.6,
		ALT,
		ALT + 0.06,
		-5.6,
		5.6,
		World.vermelho:Lerp(World.preto, 0.25),
		Enum.Material.Fabric
	)
	g:letreiro("POLÍCIA DE VOXEL LIFE", 0, 1.6, -6.05, 17, 1.7, AZUL, World.branco)
	-- escadas dos dois lados
	for _, s in { -1, 1 } do
		local e = em(g, s * 12, 0, 1, s * 90)
		e:lance(-2.4, 2.4, 4.6, 0, 0, ALT, 0, World.cinzaClaro)
		for _, x in { -2.3, 2.3 } do
			e:barra("Corrimao", Vector3.new(x, 3, 4.4), Vector3.new(x, ALT + 3, 0), 0.2, 0.25, World.latao)
		end
	end
	-- fundo com o escudo, cobertura e colunas
	g:caixa("Fundo", -12, 12, ALT, ALT + 11, 5.4, 6, World.quartzo)
	g:enfeite("Painel", -4.4, 4.4, ALT, ALT + 11, 5.2, 5.4, AZUL)
	D.escudo(em(g, 0, 0, 5.2), ALT + 6.6, 6)
	for _, s in { -1, 1 } do
		g:caixa("Coluna", s * 11.4 - 0.5, s * 11.4 + 0.5, ALT, ALT + 11, -5.6, -4.6, World.quartzo)
	end
	g:caixa("Cobertura", -13, 13, ALT + 11, ALT + 12, -7, 6.6, World.branco)
	g:enfeite("Friso", -13.2, 13.2, ALT + 11, ALT + 12.2, -7.3, -7, AZUL)
	-- guarda-corpo na frente, púlpito com microfones, cadeiras e caixas de som
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 2.6, 11)
		g:guarda("x", -5.4, a, b, ALT, World.latao)
		for k = 0, 1 do
			Moveis.cadeira(em(g, s * (6.4 + k * 2.6), ALT, 3), AZUL)
		end
		g:caixa("CaixaDeSom", s * 14.4 - 1, s * 14.4 + 1, 0, 6, -6.4, -4.6, World.preto)
		g:disco("AltoFalante", s * 14.4, 4.4, -6.45, 1.4, 0.1, World.cinza)
		g:disco("AltoFalante", s * 14.4, 2.2, -6.45, 1.6, 0.1, World.cinza)
	end
	g:caixa("Pulpito", -1.5, 1.5, ALT, ALT + 3.8, -4.8, -3.6, World.marrom)
	g:enfeite("Pulpito", -1.8, 1.8, ALT + 3.8, ALT + 4.1, -5.1, -3.3, World.abeto)
	D.escudo(em(g, 0, 0, -4.8), ALT + 2.1, 2)
	for _, x in { -0.5, 0.5 } do
		g:barra(
			"Microfone",
			Vector3.new(x, ALT + 4.1, -4.4),
			Vector3.new(x * 0.4, ALT + 5.3, -3.7),
			0.1,
			0.1,
			World.preto
		)
		g:enfeite("Microfone", x * 0.4 - 0.15, x * 0.4 + 0.15, ALT + 5.2, ALT + 5.6, -3.9, -3.5, World.preto)
	end
	g:ponto("palanque", 0, ALT + 3, -1.8, 0)
	local luzes = g:grupo("LuzDoPalanque")
	for _, x in { -6, 6 } do
		PatioPecas.luz(
			luzes:enfeite("Lampada", x - 1.4, x + 1.4, ALT + 10.8, ALT + 11, -1, -0.2, World.branco),
			20,
			0.4
		)
	end
	PatioPecas.noite(luzes)
	-- bandeiras dos dois lados
	for i, b in { { World.verde, World.amarelo }, { AZUL, World.latao } } do
		local x = if i == 1 then 90 else 134
		D.mastro(em(o, x, 0.1, 112), 26, b[1], b[2])
	end
	for _, p in { { 84.4, 60 }, { 139.6, 60 }, { 84.4, 100 }, { 139.6, 100 } } do
		Moveis.poste(em(o, p[1], 0.12, p[2]), 12)
	end
	relvaAteAvenida(o, x0, x1, z1, RECUO + 1)
end

-- Descanso: café, mesas com guarda-sol, bancos e churrasqueira, para quem está de folga.
local function descanso(o: Kit.Obra)
	local x0, x1, z0, z1 = 32, 74, 57, 90
	o:caixa("Deque", x0, x1, -1, 0.12, z0, z1, World.betula, Enum.Material.WoodPlanks)
	relva(o, 18.6, x0, z0, z1)
	relva(o, x1, 82, z0, z1)
	relvaAteAvenida(o, 18.6, 82, z1, RECUO + 1)
	-- quiosque
	local q = em(o, 53, 0.12, 85):grupo("Cafe")
	q:caixa("Balcao", -8, 8, 0, 3.4, -3.4, -2.2, AZUL)
	q:enfeite("Tampo", -8.3, 8.3, 3.4, 3.7, -3.9, -2, World.abeto)
	q:caixa("Fundo", -8, 8, 0, 9, 3, 3.6, World.quartzo)
	for _, s in { -1, 1 } do
		q:caixa("Coluna", s * 7.6 - 0.4, s * 7.6 + 0.4, 3.7, 9, -3.2, -2.4, World.quartzo)
	end
	q:caixa("Telhado", -9, 9, 9, 9.7, -5, 4.2, AZUL)
	q:letreiro("CAFÉ DO RECRUTA", 0, 8, -3.3, 13, 1.6, World.marrom, World.branco)
	q:caixa("Bancada", -7, 7, 0, 3.2, 1.6, 3, World.cinzaClaro)
	q:enfeite("Cafeteira", -5, -2.8, 3.2, 5.4, 1.8, 2.9, World.cinza)
	q:enfeite("Cafeteira", -4.6, -3.2, 3.4, 4.2, 1.7, 1.8, World.preto)
	for i = 0, 4 do
		q:enfeite("Copo", i * 1.1, i * 1.1 + 0.5, 3.2, 3.9, 2, 2.5, World.branco)
	end
	q:ponto("cafe", 0, 3, -6.4, 180)
	local l = q:grupo("LuzDoCafe")
	PatioPecas.luz(l:enfeite("Lampada", -3, 3, 8.8, 9, -0.6, 0.2, World.branco), 18, 0.4)
	PatioPecas.noite(l)
	-- mesas com guarda-sol
	for i, m in { { 40, 66 }, { 53, 66 }, { 66, 66 } } do
		local t = em(o, m[1], 0.12, m[2], i * 40)
		H.mesaRedonda(t, World.branco)
		t:coluna("GuardaSol", 0, 0, 3.1, 9.4, 0.25, World.cinzaClaro, false)
		t:coluna("GuardaSol", 0, 0, 8.4, 8.8, 8, if i == 2 then World.branco else AZUL, false)
		t:coluna("GuardaSol", 0, 0, 8.8, 9.3, 4.6, if i == 2 then AZUL else World.branco, false)
	end
	-- churrasqueira e bancos na sombra
	local b = em(o, 36, 0.12, 84.6)
	b:caixa("Churrasqueira", -2.4, 2.4, 0, 3, -1.4, 1.4, World.tijolo)
	b:enfeite("Grelha", -1.8, 1.8, 3, 3.15, -1, 1, World.preto)
	b:caixa("Chamine", -1.2, 1.2, 3, 8, 0.8, 1.8, World.tijolo)
	for i, p in { { 27, 66, -90 }, { 27, 80, -90 }, { 78, 66, 90 }, { 78, 80, 90 } } do
		Moveis.bancoDePraca(em(o, p[1], 0.36, p[2], p[3]))
		Moveis.arvore(em(o, p[1] + (if i <= 2 then -3 else 2), 0.3, p[2] + 7, i * 47), 14 + i % 2 * 2, 8)
	end
	o:ponto("descanso", 60, 3, 74.4, 0)
	for _, x in { 33.4, 72.6 } do
		Moveis.poste(em(o, x, 0.12, 58.6), 11)
	end
	-- bosque a leste da praça de formatura
	relvaAteAvenida(o, 142, 182, 57, RECUO + 1)
	relva(o, 182, LESTE - 0.5, 60, 172)
	for i = 0, 7 do
		local x, z = 151 + i % 3 * 12 + i % 2 * 3, 66 + math.floor(i / 3) * 26 + i % 3 * 5
		Moveis.arvore(em(o, x, 0.3, z, i * 59), 13 + i % 4 * 1.6, 8)
	end
	for _, z in { 72, 100 } do
		Moveis.bancoDePraca(em(o, 146, 0.36, z, 90))
	end
end

function Patio.construir(o: Kit.Obra)
	-- base de concreto debaixo de tudo, menos do prédio (tem subsolo)
	local buraco: { Kit.Vao } = { { -46.5, 46.5, -26.5, 30.5 } }
	o:laje("Calcamento", -75, 190, -64, 60, -3, -0.7, CONCRETO, buraco, Mat.sidewalk)
	for _, f in { { -101, -64, 0 }, { -99, 0, 20 }, { -95, 20, 38 }, { -90, 38, 60 } } do
		o:caixa("Calcamento", f[1], -75, -3, -0.06, f[2], f[3], CONCRETO, Mat.sidewalk)
	end
	-- até a calçada da avenida, em faixas de 10
	for x = -80, 180, 10 do
		local fim = math.max(beira(x), beira(x + 10))
		o:caixa("Calcamento", x, x + 10, -3, -0.72, 60, fim, CONCRETO, Mat.sidewalk)
	end
	-- faixa até a calçada da rua
	o:caixa("Calcada", -79, 190, -3, -0.03, -64.2, -59.6, CONCRETO, Mat.sidewalk)
	frente(o:grupo("Frente"))
	publico(o:grupo("Publico"))
	muros(o:grupo("Muros"))
	viaturas(o:grupo("Viaturas"))
	verdes(o:grupo("Verdes"))
	formatura(o:grupo("Formatura"))
	descanso(o:grupo("Descanso"))
end

return Patio
