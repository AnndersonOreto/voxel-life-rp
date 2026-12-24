--!strict
-- Aconchego, a loja de móveis (VOX-31), na Avenida do Residencial: 2 andares, branca com madeira
-- clara, muito vidro e plantas. O jogador anda por 25 ambientes montados (LojaAmbientes): em
-- baixo, salas e cozinhas; em cima, quartos, banheiros e escritórios. No meio, um vão da altura
-- dos dois andares com a escada, uma ponte e uma árvore. Os caixas e a retirada ficam junto da
-- saída, com o depósito e a doca atrás e o estacionamento do lado.
--
-- Coordenadas: z = 0 na beira do lote (a rua em -Z), +z para os fundos; x = 0 no meio do PRÉDIO,
-- que fica L.MEIO studs para o lado do meio do lote (+x é a esquerda de quem olha da rua).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local A = require(script.Parent.LojaAmbientes)
local Elevador = require(script.Parent.Elevador)
local EmpresaPecas = require(script.Parent.EmpresaPecas)
local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Praca = require(script.Parent.PracaPecas)
local Q = require(script.Parent.MansaoPecas)
local Relevo = require(script.Parent.Relevo)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local U = require(script.Parent.UrbanoPecas)

local World = Style.World
local Mat = Style.Material
local LENHO = Enum.Material.Wood
local MARMORE = Enum.Material.Marble
local em = P.em

local L = {}

L.NOME = "ACONCHEGO"
L.MEIO = -14
L.LARGURA, L.FUNDO = 156, 100 -- do lote
L.X = 62
L.Z0, L.Z1 = 14, 98
L.PISO = 0.1
L.ANDAR = 14
L.ALTO = 28 -- forro de cima
L.CALCADA = 14
L.ALEM = { { -84, -78, 0, 104 }, { -78, 80, 100, 104 } } -- os jardins, contados do meio do lote
-- o vão do meio (com uma galeria de cada lado), a ponte que o atravessa e a chegada da escada
L.VAO = { -12, 15, 15, 60 }
L.PONTE = { 34, 42 }

local PISO, Y2, ALTO, X, Z0, Z1 = L.PISO, L.ANDAR, L.ALTO, L.X, L.Z0, L.Z1
local V0, V1 = L.VAO[1], L.VAO[2]
local BRANCO, CLARA, GRAFITE = A.BRANCO, A.CLARA, A.GRAFITE
local LED = World.betula:Lerp(World.branco, 0.5)
local CAMINHO = World.quartzo:Lerp(World.cinzaClaro, 0.25)

type Ambiente = {
	nome: string, -- para o catálogo da loja
	tipo: string, -- sala, cozinha, quarto, banheiro, escritorio, decoracao
	andar: number,
	x: { number },
	z: { number },
	para: number, -- lado do corredor: -1 (rua) ou 1 (fundos)
	parede: Color3,
	piso: string, -- tabua, clara ou pedra
	monta: (Kit.Obra, number, number) -> (),
}

local function a(
	nome: string,
	tipo: string,
	andar: number,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	para: number,
	parede: Color3,
	piso: string,
	monta: (Kit.Obra, number, number) -> ()
): Ambiente
	return {
		nome = nome,
		tipo = tipo,
		andar = andar,
		x = { x0, x1 },
		z = { z0, z1 },
		para = para,
		parede = parede,
		piso = piso,
		monta = monta,
	}
end

L.AMBIENTES = {
	-- térreo: salas à direita de quem entra, cozinhas no fundo
	a("sala_clara", "sala", 1, -61, -39, 15, 34, 1, A.SALVIA, "tabua", A.salaClara),
	a("sala_em_l", "sala", 1, -39, -17, 15, 34, 1, A.AREIA, "clara", A.salaEmL),
	a("sala_de_jantar", "sala", 1, -61, -39, 42, 59, -1, A.BARRO, "tabua", A.jantar),
	a("sala_de_cinema", "sala", 1, -39, -17, 42, 59, -1, A.AZUL, "clara", A.cinema),
	a("canto_de_leitura", "sala", 1, -61, -39, 59, 75, 1, A.AREIA, "tabua", A.leitura),
	a("varanda", "sala", 1, -39, -17, 59, 75, 1, A.SALVIA, "pedra", A.varanda),
	a("cozinha_branca", "cozinha", 1, -61, -41, 83, 97, -1, A.AREIA, "tabua", A.cozinhaBranca),
	a("cozinha_salvia", "cozinha", 1, -41, -21, 83, 97, -1, BRANCO, "pedra", A.cozinhaSalvia),
	a("cozinha_escura", "cozinha", 1, -21, -1, 83, 97, -1, A.BARRO, "clara", A.cozinhaEscura),
	a("cozinha_azul", "cozinha", 1, -1, 19, 83, 97, -1, BRANCO, "tabua", A.cozinhaAzul),
	-- segundo andar: quartos à direita, banheiros no fundo, escritórios e decoração à esquerda
	a("quarto_claro", "quarto", 2, -61, -39, 15, 34, 1, A.AREIA, "tabua", A.quartoClaro),
	a("quarto_de_barro", "quarto", 2, -39, -17, 15, 34, 1, A.BARRO:Lerp(BRANCO, 0.3), "clara", A.quartoDeBarro),
	a("quarto_escuro", "quarto", 2, -61, -39, 42, 59, -1, A.AZUL, "tabua", A.quartoEscuro),
	a("quarto_de_solteiro", "quarto", 2, -39, -17, 42, 59, -1, A.AREIA, "clara", A.quartoDeSolteiro),
	a("quarto_infantil", "quarto", 2, -61, -39, 59, 75, 1, A.SALVIA, "clara", A.quartoInfantil),
	a("quarto_com_beliche", "quarto", 2, -39, -17, 59, 75, 1, A.AREIA, "tabua", A.beliche),
	a("banheiro_claro", "banheiro", 2, -61, -41, 83, 97, -1, BRANCO, "pedra", A.banheiroClaro),
	a("banheiro_salvia", "banheiro", 2, -41, -21, 83, 97, -1, BRANCO, "pedra", A.banheiroVerde),
	a("banheiro_escuro", "banheiro", 2, -21, -1, 83, 97, -1, A.AREIA, "pedra", A.banheiroEscuro),
	a("banheiro_de_barro", "banheiro", 2, -1, 19, 83, 97, -1, BRANCO, "pedra", A.banheiroDeBarro),
	a("escritorio_claro", "escritorio", 2, 40, 61, 15, 34, 1, A.SALVIA, "tabua", A.escritorioClaro),
	a("quarto_de_jogos", "escritorio", 2, 19, 40, 15, 34, 1, A.GRAFITE:Lerp(BRANCO, 0.25), "clara", A.setup),
	a("decoracao", "decoracao", 2, 19, 61, 42, 59, -1, BRANCO, "clara", A.decoracao),
	a("sala_de_reuniao", "escritorio", 2, 40, 61, 59, 75, 1, A.AZUL, "tabua", A.escritorioDeReuniao),
	a("sala_de_jogos", "sala", 2, 19, 40, 59, 75, 1, A.AREIA, "tabua", A.salaDeJogos),
} :: { Ambiente }

---------------------------------------------------------------------------------------------
-- O prédio

-- Portas do térreo: a entrada no meio, a saída depois dos caixas e a do estacionamento.
local ENTRADA = { -6, 6, PISO, PISO + 10 }
local SAIDA = { 40, 47, PISO, PISO + 9 }
local LATERAL = { 26, 33, PISO, PISO + 9 }
local DOCA = { 80, 92, PISO, PISO + 11.4 }

local function casco(o: Kit.Obra)
	local g = o:grupo("Casco")
	g:caixa("Piso", -X, X, -2, PISO, Z0, Z1, CAMINHO, MARMORE)
	-- vitrine dos dois andares
	local v = g:grupo("Vidros")
	M.vidraca(v, "x", Z0 + 0.5, { -X + 1, X - 1, PISO, Y2 - 1 }, 8, { ENTRADA, SAIDA })
	M.vidraca(v, "x", Z0 + 0.5, { -X + 1, X - 1, Y2 + 0.2, ALTO - 1.6 }, 8)
	M.portaDeVidro(v, "x", Z0 + 0.5, ENTRADA)
	M.portaDeVidro(v, "x", Z0 + 0.5, SAIDA)
	M.vidraca(v, "z", X - 0.5, { 15, 46, PISO, Y2 - 1 }, 7, { LATERAL })
	M.portaDeVidro(v, "z", X - 0.5, LATERAL, true)
	M.clarear(v, 0.7)
	-- moldura branca funda em volta da vitrine
	for _, s in { -1, 1 } do
		local x0, x1 = P.lados(s, X - 1, X + 0.6)
		g:caixa("Moldura", x0, x1, -1, ALTO + 2, Z0 - 2.6, Z0 + 1, BRANCO)
	end
	g:caixa("Moldura", -X - 0.6, X + 0.6, ALTO - 1.6, ALTO + 5, Z0 - 2.6, Z0 + 1, CLARA)
	-- as juntas das tábuas da faixa
	for i = 1, 5 do
		local y = ALTO - 1.6 + i * 1.1
		g:enfeite("Junta", -X - 0.62, X + 0.62, y - 0.05, y + 0.05, Z0 - 2.64, Z0 - 2.5, A.NOGUEIRA:Lerp(CLARA, 0.45))
	end
	g:caixa("Moldura", -X - 0.6, X + 0.6, ALTO + 5, ALTO + 5.6, Z0 - 3, Z0 + 1.2, BRANCO)
	g:enfeite("Filete", -X + 1, X - 1, ALTO - 1.75, ALTO - 1.6, Z0 - 2.4, Z0 - 2, LED, Mat.light)
	g:caixa("Faixa", -X + 1, X - 1, Y2 - 1, Y2 + 0.2, Z0 - 0.4, Z0 + 1, BRANCO)
	-- paredes: laterais e fundos
	g:parede("z", -X + 0.5, Z0 + 1, Z1 - 1, PISO, ALTO, 1, BRANCO)
	g:parede("z", X - 0.5, 46, Z1 - 1, PISO, Y2 - 1, 1, BRANCO, { DOCA })
	local janela = { 20, 30, Y2 + 2.6, Y2 + 10 }
	g:parede("z", X - 0.5, Z0 + 1, Z1 - 1, Y2 - 1, ALTO, 1, BRANCO, { janela })
	M.vidraca(g, "z", X - 0.5, janela, 5)
	g:parede("x", Z1 - 0.5, -X, X, PISO, ALTO, 1, BRANCO)
	g:caixa("Embasamento", -X - 0.2, X + 0.2, -1, 1.2, Z1, Z1 + 0.3, GRAFITE)
	-- a doca: moldura, portão de enrolar aberto e batentes de borracha
	g:enfeite("Portao", X - 1.4, X - 0.8, DOCA[4] - 0.8, DOCA[4] + 1, DOCA[1], DOCA[2], World.cinzaClaro)
	for _, z in { DOCA[1], DOCA[2] } do
		g:enfeite("Batente", X - 0.2, X + 0.3, PISO, DOCA[4] + 0.6, z - 0.4, z + 0.4, GRAFITE)
	end
	-- laje do segundo andar, com o vão, e a ponte
	local furos: { Kit.Vao } = {
		{ V0, V1, Z0 + 1, L.PONTE[1] },
		{ V0, V1, L.PONTE[2], L.VAO[4] },
	}
	g:laje("Laje", -X + 1, X - 1, Z0 + 1, Z1 - 1, Y2 - 1, Y2 - 0.1, BRANCO, furos)
	g:laje("Piso", -X + 1, X - 1, Z0 + 1, Z1 - 1, Y2 - 0.1, Y2, CAMINHO, furos, MARMORE)
	for _, z in { L.PONTE[1], L.PONTE[2], L.VAO[4] } do
		local s = if z == L.PONTE[1] then -1 else 1
		if z == L.VAO[4] then
			s = -1
		end
		local z0, z1 = math.min(z, z + s * 0.12), math.max(z, z + s * 0.12)
		g:enfeite("Filete", V0, V1, Y2 - 0.8, Y2 - 0.55, z0, z1, LED, Mat.light)
	end
	-- guarda-corpos do vão
	for _, x in { V0 - 0.3, V1 + 0.3 } do
		g:guarda("z", x, Z0 + 1, L.PONTE[1], Y2, CLARA)
		g:guarda("z", x, L.PONTE[2], L.VAO[4], Y2, CLARA)
	end
	g:guarda("x", L.PONTE[1] + 0.3, V0, V1, Y2, CLARA)
	g:guarda("x", L.PONTE[2] - 0.3, V0, V1, Y2, CLARA)
	g:guarda("x", L.VAO[4] + 0.3, V0, -4.6, Y2, CLARA)
	g:guarda("x", L.VAO[4] + 0.3, 6.6, V1, Y2, CLARA)
	-- pilares de madeira nos cantos do vão
	for _, x in { V0 + 0.6, V1 - 0.6 } do
		for _, z in { L.PONTE[1] - 0.6, L.PONTE[2] + 0.6, L.VAO[4] - 0.6 } do
			g:caixa("Pilar", x - 0.5, x + 0.5, PISO, ALTO, z - 0.5, z + 0.5, CLARA, LENHO)
		end
	end
	Elevador.construir(em(g, 13.2, 0, 72.5), "Aconchego", {
		{ nome = "Salas", sigla = "T", y = PISO, teto = Y2 - 1 },
		{ nome = "Quartos", sigla = "2", y = Y2, teto = ALTO },
	}, BRANCO)
end

local function cobertura(o: Kit.Obra)
	local g = o:grupo("Cobertura")
	local luz: Kit.Vao = { -12, 14, 20, 56 }
	g:laje("Telhado", -X, X, Z0 + 1, Z1, ALTO, ALTO + 1.2, BRANCO, { luz })
	-- claraboia em cima do vão, com vigas de madeira
	local vidro = g:vidro(luz[1], luz[2], ALTO + 0.8, ALTO + 1.1, luz[3], luz[4])
	vidro.Transparency = 0.55
	for i = 0, 6 do
		local z = luz[3] + i * 6
		g:enfeite("Viga", luz[1], luz[2], ALTO - 0.6, ALTO + 0.8, z - 0.3, z + 0.3, CLARA, LENHO)
	end
	for _, s in { -1, 1 } do
		local x0, x1 = P.lados(s, X - 0.8, X)
		g:caixa("Platibanda", x0, x1, ALTO + 1.2, ALTO + 3, Z0 + 1, Z1, BRANCO)
	end
	g:caixa("Platibanda", -X, X, ALTO + 1.2, ALTO + 3, Z1 - 0.8, Z1, BRANCO)
	-- placas solares, ar-condicionado e um telhado verde
	for i = 0, 3 do
		for k = 0, 1 do
			local s = g:em(CFrame.new(-50 + i * 9, ALTO + 2.4, 34 + k * 14) * CFrame.Angles(math.rad(-16), 0, 0))
			s:enfeite("PlacaSolar", -4, 4, 0, 0.3, -4.4, 4.4, World.azul:Lerp(World.preto, 0.5))
			s:enfeite("PlacaSolar", -4.1, 4.1, -0.1, 0.05, -4.5, 4.5, World.cinzaClaro)
		end
	end
	for i = 0, 2 do
		local x = 28 + i * 11
		g:caixa("ArCondicionado", x - 3, x + 3, ALTO + 1.2, ALTO + 5, 78, 84, World.cinzaClaro)
		g:coluna("ArCondicionado", x, 81, ALTO + 5, ALTO + 5.2, 4.4, GRAFITE, false)
	end
	g:enfeite("TelhadoVerde", 20, X - 1, ALTO + 1.2, ALTO + 1.7, 20, 60, World.folha, Enum.Material.Grass)
end

---------------------------------------------------------------------------------------------
-- Ambientes montados

local PISOS: { [string]: { any } } = {
	tabua = { World.carvalho, Mat.boardwalk },
	clara = { CLARA, Mat.boardwalk },
	pedra = { World.quartzo, MARMORE },
}

local function ambientes(o: Kit.Obra)
	local g = o:grupo("Ambientes")
	for i, amb in L.AMBIENTES do
		local m = g:grupo(`Ambiente{i}`)
		m.pai:SetAttribute("ambiente", amb.nome)
		local y = if amb.andar == 1 then PISO else Y2
		local x0, x1, z0, z1 = amb.x[1], amb.x[2], amb.z[1], amb.z[2]
		local p = PISOS[amb.piso]
		m:enfeite("PisoDoAmbiente", x0, x1, y, y + 0.05, z0, z1, p[1], p[2])
		m:enfeite(
			"Soleira",
			x0,
			x1,
			y,
			y + 0.07,
			if amb.para < 0 then z0 else z1 - 0.3,
			if amb.para < 0 then z0 + 0.3 else z1,
			A.NOGUEIRA
		)
		-- divisórias dos lados (0,2 para dentro: cada ambiente tem a sua cor)
		for _, s in { -1, 1 } do
			local x = if s < 0 then x0 else x1
			local a0, a1 = math.min(x, x - s * 0.25), math.max(x, x - s * 0.25)
			m:caixa("Divisoria", a0, a1, y, y + 9, z0, z1, amb.parede)
			m:enfeite("Tampa", a0, a1, y + 9, y + 9.15, z0, z1, CLARA)
		end
		-- fundo (na vitrine é o vidro da rua)
		if z0 > 16 then
			local z = if amb.para < 0 then z1 else z0
			local a0, a1 = math.min(z, z + amb.para * 0.25), math.max(z, z + amb.para * 0.25)
			m:caixa("Divisoria", x0, x1, y, y + 9, a0, a1, amb.parede)
			m:enfeite("Tampa", x0, x1, y + 9, y + 9.15, a0, a1, CLARA)
		end
		local w, d = x1 - x0, z1 - z0
		local meio = em(m, (x0 + x1) / 2, y, (z0 + z1) / 2, if amb.para < 0 then 0 else 180)
		amb.monta(meio, w, d)
		m:luminaria((x0 + x1) / 2, y + 12.9, (z0 + z1) / 2, math.min(w - 6, 14), 0.6, 24, 0.34)
		local ponto = meio:ponto("exposicao_de_moveis", 0, 3, -d / 2 - 2.4, 180)
		ponto:SetAttribute("numero", i)
		ponto:SetAttribute("ambiente", amb.nome)
		ponto:SetAttribute("categoria", amb.tipo)
	end
end

---------------------------------------------------------------------------------------------
-- O vão do meio

local function placa(o: Kit.Obra, texto: string, x: number, y: number, z: number, graus: number, largura: number)
	-- dos dois lados, pendurada no teto
	for _, g in { 0, 180 } do
		em(o, x, y, z, graus + g):letreiro(texto, 0, 0, 0, largura, 1.7, CLARA, World.preto)
	end
end

local function hall(o: Kit.Obra)
	local g = o:grupo("Hall")
	-- escada larga, com a guarda acompanhando
	local z0, z1 = 41, L.VAO[4]
	g:lance(-4.2, 6.2, z0, z1, PISO, Y2, nil, CLARA, BRANCO)
	for _, x in { -4.5, 6.5 } do
		g:barra("Longarina", Vector3.new(x, PISO, z0), Vector3.new(x, Y2 - 0.5, z1), 0.4, 1.7, BRANCO)
		g:barra("Corrimao", Vector3.new(x, PISO + 3.6, z0), Vector3.new(x, Y2 + 3.4, z1), 0.35, 0.35, A.NOGUEIRA)
		for i = 0, 8 do
			local t = i / 8
			local z, y = z0 + (z1 - z0) * t, PISO + (Y2 - PISO) * t
			g:enfeite("Balaustre", x - 0.1, x + 0.1, y, y + 3.6, z - 0.1, z + 0.1, GRAFITE)
		end
	end
	-- jardim embaixo da parte alta da escada
	g:caixa("Canteiro", -4, 6, PISO, PISO + 1.2, 53.4, 59.6, BRANCO)
	g:enfeite("Terra", -3.7, 5.7, PISO + 1.1, PISO + 1.3, 53.7, 59.3, World.marrom, Enum.Material.Ground)
	for i = 0, 9 do
		local x, z = -3 + i % 5 * 2, 54.6 + math.floor(i / 5) * 3
		local h = 1.4 + (i * 7 % 4) * 0.5
		g:enfeite(
			"Folhagem",
			x - 0.8,
			x + 0.8,
			1.3,
			1.3 + h,
			z - 0.8,
			z + 0.8,
			M.VERDES[i % 3 + 1],
			Enum.Material.Grass
		)
	end
	-- a árvore do vão, com banco em volta
	local t = em(g, 10.8, PISO, 50.6)
	t:caixa("Banco", -3.4, 3.4, 0, 1.7, -3.4, 3.4, CLARA, LENHO)
	M.jardineira(em(t, 0, 0.9, 0), 4.4, 20, 6.6)
	-- poltronas do outro lado
	Moveis.tapete(em(g, -11, PISO, 50), 9, 12, A.SALVIA)
	for _, q in { { -11, 45.6, 180 }, { -11, 54.4, 0 } } do
		M.poltrona(em(g, q[1], PISO, q[2], q[3]), A.MOSTARDA)
	end
	Moveis.mesaDeCentro(em(g, -11, PISO, 50), 3, 3)
	-- balcão de atendimento, embaixo da chegada da escada
	H.balcao(em(g, -5, PISO, 67), 10, 2, CLARA)
	for _, x in { -7.5, -2.5 } do
		Moveis.cadeira(em(g, x, PISO, 69.6, 0), GRAFITE)
	end
	g:ponto("atendimento_da_loja", -5, PISO + 3, 63.6, 180)
	-- pendentes compridos do vão: bolas de luz em alturas diferentes
	for i, q in { { -9.4, 22, 20 }, { 1, 25, 17 }, { 10, 21, 22 }, { -8, 30, 23 }, { 9, 30, 18 }, { -8.6, 48, 21 } } do
		g:enfeite("Fio", q[1] - 0.05, q[1] + 0.05, q[3], ALTO, q[2] - 0.05, q[2] + 0.05, GRAFITE)
		local d = 1.1 + i % 3 * 0.35
		local b =
			g:enfeite("Lampada", q[1] - d, q[1] + d, q[3] - 2 * d, q[3], q[2] - d, q[2] + d, World.betula, Mat.light)
		b.Shape = Enum.PartType.Ball
	end
	g:luminaria(1, ALTO - 0.7, 17.6, 16, 0.6, 34, 0.4)
	g:luminaria(1, Y2 - 1, 38, 14, 0.6, 24, 0.34)
	g:luminaria(0, Y2 - 1, 66, 12, 0.6, 24, 0.34)
	g:luminaria(0, ALTO, 66, 12, 0.6, 28, 0.36)
	g:luminaria(1, ALTO - 0.7, 58.6, 12, 0.6, 30, 0.36)
	-- entrada: tapete, plantas e uma mesa com a novidade da semana
	g:enfeite("Capacho", -5, 5, PISO, PISO + 0.07, 15.6, 20, GRAFITE, Enum.Material.Fabric)
	for _, x in { -13.6, 15.6 } do
		M.jardineira(em(g, x, PISO, 18.4), 3.2, 9, 4.2)
	end
	-- placas das seções: embaixo, na frente das colunas para quem entra; em cima, para quem sobe
	placa(g, "SALAS E COZINHAS", -17, 11.4, 25.6, 90, 13)
	placa(g, "CAIXAS E SAÍDA", 19, 11.4, 25.6, 90, 12)
	placa(g, "QUARTOS E BANHEIROS", -17, Y2 + 11.4, 51, 90, 15)
	placa(g, "ESCRITÓRIOS E DECORAÇÃO", 19, Y2 + 11.4, 51, 90, 16)
	-- luz dos corredores
	for _, q in { { -39, 38 }, { -39, 79 }, { 0, 79 } } do
		g:luminaria(q[1], Y2 - 1, q[2], 16, 0.6, 24, 0.32)
	end
	for _, q in { { -39, 38 }, { 40, 38 }, { -39, 79 }, { 0, 79 }, { 40, 79 } } do
		g:luminaria(q[1], ALTO, q[2], 16, 0.6, 26, 0.32)
	end
end

---------------------------------------------------------------------------------------------
-- Caixas, retirada e depósito

-- Caixa: quem compra vem de +Z e sai em -Z, passando em -X; quem atende fica em +X.
local function caixa(o: Kit.Obra, numero: number)
	o:caixa("Caixa", -1, 1, 0, 2.8, -4, 4, BRANCO)
	o:enfeite("Painel", -1.08, -1, 0.3, 2.6, -3.8, 3.8, CLARA, LENHO)
	o:caixa("Tampo", -1.2, 1.2, 2.8, 3.05, -4.2, 4.2, A.NOGUEIRA, LENHO)
	o:enfeite("Tela", 0.3, 0.5, 3.7, 5, -1.6, 0, World.preto)
	o:enfeite("Tela", 0.35, 0.45, 3.05, 3.8, -0.9, -0.7, World.cinza)
	o:enfeite("Maquininha", -0.8, -0.3, 3.05, 3.5, -0.3, 0.3, GRAFITE)
	o:enfeite("Sacola", -0.6, 0.5, 3.05, 4.6, -3.6, -2.6, A.SALVIA)
	o:enfeite("Compra", -0.6, 0.6, 3.05, 4, 2, 3.2, A.BARRO)
	o:enfeite("Mastro", 0.7, 0.9, 3.05, 7.4, 3.4, 3.6, GRAFITE)
	for _, g in { 0, 180 } do
		em(o, 0.8, 7.9, 3.5, g):letreiro(tostring(numero), 0, 0, 0, 1.7, 1.7, CLARA, World.preto)
	end
	Moveis.cadeira(em(o, 2.2, 0, -0.8, 90), A.SALVIA)
	o:ponto("caixa_da_loja_de_moveis", -2.6, 3, -0.8, -90):SetAttribute("numero", numero)
end

local MURO = 48 -- parede entre os caixas e o depósito
L.CAIXAS = { 19.2, 26.8, 34.4, 42 } -- z de cada caixa

local function vendas(o: Kit.Obra)
	local g = o:grupo("Vendas")
	local teto = Y2 - 1
	local retirada = { 34, 52, PISO + 3.4, PISO + 9 }
	local servico = { 55, 59, PISO, PISO + 8.4 }
	local corredor = { 77.6, 81.2, PISO, PISO + 8.4 }
	local wcs = { { 51.4, 54.8, PISO, PISO + 8.4 }, { 61.8, 65.2, PISO, PISO + 8.4 } }
	g:parede("x", MURO, 20, X - 1, PISO, teto, 0.6, CLARA, { retirada, servico }, World.cinzaClaro)
	M.porta(g, "x", MURO, servico)
	g:parede("z", 20, MURO + 0.3, Z1 - 1, PISO, teto, 0.6, BRANCO, { wcs[1], wcs[2], corredor }, World.cinzaClaro)
	for _, w in wcs do
		M.porta(g, "z", 20, w)
	end
	M.porta(g, "z", 20, corredor)
	-- caixas virados para a saída
	for i, z in L.CAIXAS do
		caixa(em(g, 28, PISO, z, -90), i)
	end
	g:luminaria(28, teto, 30, 0.8, 22, 26, 0.38)
	g:luminaria(48, teto, 24, 14, 0.8, 26, 0.36)
	g:luminaria(46, teto, 41, 14, 0.8, 24, 0.36)
	-- balcão da retirada
	g:caixa("Balcao", 34, 52, PISO, PISO + 3.2, MURO - 1.8, MURO - 0.3, BRANCO)
	g:enfeite("Painel", 34.4, 51.6, PISO + 0.4, PISO + 2.8, MURO - 1.9, MURO - 1.8, A.SALVIA)
	g:caixa("Tampo", 33.7, 52.3, PISO + 3.2, PISO + 3.5, MURO - 2.2, MURO + 0.8, A.NOGUEIRA, LENHO)
	g:letreiro("RETIRADA", 43, PISO + 10.6, MURO - 0.3, 11, 1.9, A.NOGUEIRA, World.quartzo)
	for i, x in { 38.6, 47.4 } do
		g:enfeite("Tela", x - 0.9, x + 0.9, PISO + 4, PISO + 5.3, MURO - 0.2, MURO, World.preto)
		g:enfeite("Tela", x - 0.12, x + 0.12, PISO + 3.5, PISO + 4.1, MURO - 0.2, MURO, World.cinza)
		g:ponto("retirada_de_moveis", x, PISO + 3, MURO - 4.6, 180):SetAttribute("numero", i)
	end
	-- espera da retirada e plantas junto da saída
	Moveis.sofa(em(g, 59, PISO, 38, 90), 7, A.BARRO)
	Moveis.planta(em(g, 59, PISO, 22), 7)
	M.jardineira(em(g, 52.6, PISO, 17.6), 2.8, 8, 3.8)
	M.jardineira(em(g, 36, PISO, 17.6), 2.8, 8, 3.8)
	-- banheiros
	g:parede("z", 31, MURO + 0.3, 69, PISO, teto, 0.5, World.cinzaClaro)
	for _, z in { 58.4, 69 } do
		g:parede("x", z, 20.3, 31, PISO, teto, 0.5, World.cinzaClaro)
	end
	for i, z in { 48.5, 58.7 } do
		H.pia(em(g, 29.6, PISO, z + 4.4, 90))
		M.vaso(em(g, 26, PISO, z + 8.4))
		g:parede("z", 24, z + 6.6, z + 9.8, PISO, PISO + 7, 0.3, if i == 1 then A.SALVIA else A.BARRO)
		g:luminaria(25.6, teto, z + 5, 5, 0.6, 16, 0.34, true)
	end
	-- depósito: porta-paletes, empilhadeira e móveis embalados
	local d = g:grupo("Deposito")
	EmpresaPecas.portaPaletes(em(d, 47.4, PISO, 72.6), 22, 3, 4, { "caixa", "filme" }, 31)
	EmpresaPecas.portaPaletes(em(d, 42, PISO, Z1 - 1.2), 38, 3, 4, { "caixa", "filme", "caixa" }, 32)
	EmpresaPecas.empilhadeira(em(d, 53, PISO, 80, 90), A.MOSTARDA)
	EmpresaPecas.paleteira(em(d, 34, PISO, 61, 60))
	for i, cor in { A.BARRO, A.SALVIA, A.AZUL, A.MOSTARDA } do
		A.rolo(em(d, 57.6, PISO, 60.4 + i * 1.3), 6, cor)
	end
	-- mercadoria pronta para retirar, atrás do balcão
	for i, x in { 36, 41, 46 } do
		d:caixa("Embalado", x - 1.8, x + 1.8, PISO, PISO + 2.2 + i % 2 * 1.2, 53.4, 56.4, EmpresaPecas.PAPELAO)
		d:enfeite("Fita", x - 0.2, x + 0.2, PISO, PISO + 2.24 + i % 2 * 1.2, 53.36, 56.44, World.arenito)
	end
	for _, q in { { 40, 60 }, { 52, 60 }, { 34, 84 }, { 50, 86 } } do
		d:luminaria(q[1], teto, q[2], 8, 0.8, 26, 0.34, true)
	end
	d:ponto("estoque_da_loja_de_moveis", 46, PISO + 3, 64, 0)
	d:ponto("entrega_de_mercadoria", X + 5, PISO + 3, 86, 90)
end

---------------------------------------------------------------------------------------------
-- Gerência e copa (segundo andar, no fundo)

local function gerencia(o: Kit.Obra)
	local g = o:grupo("Gerencia")
	local copa = { 28, 31.6, Y2, Y2 + 8.4 }
	local sala = { 48, 53, Y2, Y2 + 8.6 }
	local vidro = { 41, X - 1, Y2, Y2 + 11 }
	g:parede("x", 83, 19.4, X - 1, Y2, ALTO, 0.6, BRANCO, { copa, vidro }, A.AREIA)
	M.porta(g, "x", 83, copa)
	M.vidraca(g, "x", 83, vidro, 5, { sala })
	M.portaDeVidro(g, "x", 83, sala)
	g:parede("z", 19.4, 83, Z1 - 1, Y2, ALTO, 0.5, BRANCO)
	g:parede("z", 40, 83.3, Z1 - 1, Y2, ALTO, 0.5, A.AREIA)
	Q.cozinha(em(g, 29.6, Y2, Z1 - 2), 14, CLARA)
	H.mesaRedonda(em(g, 24.4, Y2, 89), World.quartzo)
	g:luminaria(29.6, ALTO, 89, 10, 0.6, 26, 0.34)
	Moveis.tapete(em(g, 51, Y2, 91), 14, 10, A.SALVIA)
	Moveis.escrivaninha(em(g, 51, Y2, 92), 9, A.NOGUEIRA)
	Moveis.cadeira(em(g, 51, Y2, 95, 0), A.BARRO)
	for _, x in { 48.8, 53.2 } do
		Moveis.cadeira(em(g, x, Y2, 88, 180), BRANCO)
	end
	Moveis.estante(em(g, X - 1.9, Y2, 91, 90), 8, 8, CLARA)
	Moveis.planta(em(g, 42.4, Y2, 94.6), 7)
	g:ponto("gerencia_da_loja_de_moveis", 51, Y2 + 3, 86.6, 180)
	g:luminaria(51, ALTO, 91, 10, 0.6, 26, 0.36)
end

---------------------------------------------------------------------------------------------
-- Lado de fora

local PX0, PX1 = X + 0.6, 92 -- a rampa de carros e as vagas

local function frente(o: Kit.Obra)
	local g = o:grupo("Frente")
	g:caixa("Calcada", -70, PX1, -1.4, -0.04, -6.5, 0.4, World.cinzaClaro, Mat.sidewalk)
	g:caixa("Passeio", -64, X + 0.6, -1.4, 0.03, 0, Z0 - 0.4, World.cinzaClaro:Lerp(World.branco, 0.3), Mat.sidewalk)
	-- letreiro: blocos brancos na faixa de madeira, iluminados de noite
	local l = g:grupo("Letreiro")
	Relevo.escrever(l, L.NOME, 0, ALTO - 0.4, Z0 - 2.6, 4.2, 0.6, BRANCO)
	for _, x in { -20, -7, 7, 20 } do
		local r = l:enfeite("Refletor", x - 0.7, x + 0.7, ALTO + 5.6, ALTO + 5.9, Z0 - 5.4, Z0 - 4.8, World.betula)
		l:enfeite("Haste", x - 0.08, x + 0.08, ALTO + 5.6, ALTO + 5.8, Z0 - 4.8, Z0 - 2.8, GRAFITE)
		PatioPecas.luz(r, 16, 0.8)
	end
	PatioPecas.noite(l)
	-- marquise de madeira na entrada e na saída
	for _, p in { { -9, 9 }, { SAIDA[1] - 2, SAIDA[2] + 2 } } do
		g:caixa("Marquise", p[1], p[2], 11, 11.8, Z0 - 7, Z0, CLARA, LENHO)
		g:enfeite("Marquise", p[1] - 0.2, p[2] + 0.2, 11.8, 12.1, Z0 - 7.2, Z0, BRANCO)
		for _, x in { p[1] + 0.7, p[2] - 0.7 } do
			g:caixa("Pilar", x - 0.35, x + 0.35, 0, 11, Z0 - 6.6, Z0 - 5.9, CLARA, LENHO)
		end
	end
	g:luminaria(0, 11, Z0 - 3.5, 10, 0.6, 18, 0.3)
	-- canteiros com árvores, bancos e bicicletário na frente das vitrines
	for i, x in { -52, -31, 24, 55 } do
		local meia = if i == 4 then 5 else 7
		g:caixa("Canteiro", x - meia, x + meia, 0, 1.5, 3, 8.4, BRANCO)
		g:enfeite("Terra", x - meia + 0.4, x + meia - 0.4, 1.4, 1.6, 3.4, 8, World.marrom, Enum.Material.Ground)
		Praca.frondosa(em(g, x, 1.5, 5.7, i * 70), 11 + i % 2 * 2, 5.4, M.VERDES[i % 3 + 1])
		for k = -2, 2 do
			if k ~= 0 then
				local q = x + k * (meia - 1.6) / 2
				local h = 2.8 + (i + k) % 3 * 0.5
				g:enfeite("Folhagem", q - 0.8, q + 0.8, 1.6, h, 4.2, 7, M.VERDES[(i + k) % 3 + 1], Enum.Material.Grass)
			end
		end
	end
	for _, x in { -41.5, -20 } do
		Moveis.bancoDePraca(em(g, x, 0.03, 8, 0))
	end
	U.bicicletario(em(g, 15.4, 0.03, 6), 3, { A.BARRO, A.AZUL, A.SALVIA })
	-- faixa verde entre a loja e a imobiliária, e atrás
	PatioPecas.gramado(g, -70, -X - 0.8, 0.4, L.FUNDO + 4)
	for i = 0, 4 do
		if i % 2 == 0 then
			Praca.pinheiro(em(g, -66.4, 0.3, 12 + i * 20, i * 40), 13, 2.8, i)
		else
			Praca.frondosa(em(g, -66.4, 0.3, 12 + i * 20, i * 40), 11, 4.4, World.folha)
		end
	end
	PatioPecas.gramado(g, -X - 0.8, PX1, Z1 + 0.6, L.FUNDO + 4)
	PatioPecas.cerca(g, -X, PX1 - 1, L.FUNDO + 1.8, L.FUNDO + 3)
	M.jardimVertical(em(g, -X, 0, 34, 90), 26, 1, 22)
end

L.VAGAS = { 24, 33.4, 42.8, 52.2, 61.6, 71 }

local function patio(o: Kit.Obra)
	local g = o:grupo("Patio")
	PatioPecas.asfalto(g, PX0, PX1, 0, Z1 + 0.6)
	PatioPecas.entrada(em(g, 71, 0, 0), 6.5, L.CALCADA)
	-- jardim na esquina, para o carro entrar só pela rampa
	PatioPecas.gramado(g, 79.5, PX1, 0.4, 17)
	Praca.frondosa(em(g, 86, 0.3, 8, 20), 12, 5.6, World.folha)
	-- 6 vagas do lado de fora, com cerca viva atrás
	for i = 0, #L.VAGAS do
		local z = L.VAGAS[1] - 4.7 + i * 9.4
		PatioPecas.linha(g, 77, PX1 - 0.6, z - 0.15, z + 0.15)
	end
	for i, z in L.VAGAS do
		g:caixa("Trava", PX1 - 2.6, PX1 - 1.8, 0, 0.6, z - 2.6, z + 2.6, World.amarelo)
		g:ponto("vaga", 84, 3, z, 90):SetAttribute("numero", i)
	end
	PatioPecas.cerca(g, PX1 + 0.2, PX1 + 1.4, 17, Z1)
	g:caixa("Meio-fio", PX1, PX1 + 1.6, -0.6, 0.3, 17, Z1 + 0.6, World.cinzaClaro)
	-- faixa a pé da porta lateral até as vagas
	for i = 0, 4 do
		PatioPecas.linha(g, X + 2 + i * 2.8, X + 3.6 + i * 2.8, 27, 32)
	end
	-- área da doca: listras amarelas onde o caminhão para
	for i = 0, 5 do
		local z = DOCA[1] - 0.6 + i * 2.6
		PatioPecas.linha(g, X + 1.4, X + 3, z, z + 1.2, World.amarelo)
	end
	U.poste(em(g, PX1 - 1.4, 0, 78, 90))
	U.poste(em(g, 77.6, 0, 18.4, 0))
end

---------------------------------------------------------------------------------------------

-- Aonde se chega a pé (Andar.perdidos), nas coordenadas do prédio.
function L.alvos(): { [string]: Vector3 }
	local lista = {
		hall = Vector3.new(0, PISO, 26),
		atendimento = Vector3.new(-5, PISO, 62.6),
		atras_do_atendimento = Vector3.new(-5, PISO, 69.4),
		elevador = Vector3.new(13.2, PISO, 66),
		elevador_2 = Vector3.new(13.2, Y2, 66),
		galeria = Vector3.new(-14.6, Y2, 50),
		galeria_2 = Vector3.new(17, Y2, 50),
		ponte = Vector3.new(0, Y2, 38),
		chegada = Vector3.new(-11, Y2, 66),
		saida = Vector3.new(43.5, PISO, 22),
		retirada = Vector3.new(43, PISO, 42.6),
		deposito = Vector3.new(46, PISO, 63),
		doca = Vector3.new(57, PISO, 87.4),
		banheiro = Vector3.new(22.4, PISO, 53),
		banheiro_2 = Vector3.new(22.4, PISO, 63.4),
		gerencia = Vector3.new(51, Y2, 85.4),
		copa = Vector3.new(33.6, Y2, 89),
		estacionamento = Vector3.new(70, 0.03, 44),
		calcada_da_saida = Vector3.new(43.5, 0.03, 5),
	}
	for i, z in L.CAIXAS do
		lista[`caixa_{i}`] = Vector3.new(27.2, PISO, z - 2.6)
	end
	for i, amb in L.AMBIENTES do
		local y = if amb.andar == 1 then PISO else Y2
		local z = if amb.para < 0 then amb.z[1] - 2.4 else amb.z[2] + 2.4
		lista[`ambiente_{i}`] = Vector3.new((amb.x[1] + amb.x[2]) / 2, y, z)
	end
	return lista
end

function L.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(L.MEIO, 0, -L.FUNDO / 2))
	casco(o)
	cobertura(o)
	ambientes(o)
	hall(o)
	vendas(o)
	gerencia(o)
	frente(o)
	patio(o)
end

return L
