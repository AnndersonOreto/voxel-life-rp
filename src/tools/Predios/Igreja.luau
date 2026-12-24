--!strict
-- Igreja (VOX-30, pino 14), na Rua das Casas 3: pedra antiga, torre com sino, vitrais
-- geométricos, bancos para 30 pessoas e altar, com um estacionamento de 5 vagas ao lado
-- (escolhas do dono em 23/12). Sem símbolos religiosos e sem texto.
--
-- Coordenadas: a rua em -Z (a calçada termina em z = -31), 2 studs à frente do meio do lote
-- (RECUO). A igreja usa a própria origem (NAVE): x no meio da nave e z = 0 na fachada, com o altar no fundo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.PracaPecas)
local I = require(script.Parent.IgrejaPecas)
local J = require(script.Parent.MansaoJardim)
local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Q = require(script.Parent.MansaoPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local em = P.em

local Igreja = {}

Igreja.LARGURA, Igreja.FUNDO = 86, 58
Igreja.RECUO = -2 -- z do lote = z daqui - 2
Igreja.ALEM = { { -43, 43, -33, 29 } } -- em coordenadas do lote
Igreja.NAVE = { -14, -17 }
Igreja.PISO = 0.9
Igreja.CORO = 1.8 -- piso do altar
Igreja.LUGARES = 30

-- Medidas da igreja, na origem dela.
local MEIA, FUNDO = 13, 34 -- nave
local BEIRAL, CUME = 14, 28
local MEIA_CORO, FIM = 8.5, 45 -- capela do altar
local BEIRAL_CORO, CUME_CORO = 12, 21
local ESP = 1.4
local TORRE = { -17.8, 3.8, 4.8 } -- x, z e meia largura
local FILEIRAS = { 12, 16, 20, 24, 28 }
Igreja.SINO = 33.4

-- Vagas: x0, x1 e as divisas em z (a primeira é a dos noivos).
local VAGAS = { 21, 39.5 }
local DIVISAS = { -24, -14, -4, 6, 16, 26 }
Igreja.VAGAS = #DIVISAS - 1

-- O que é pavimento ou prédio, para o chão e as plantas: x0, x1, z0, z1.
Igreja.PISOS = {
	{ -28, 0, -23.6, 17 }, -- nave e patamar da frente
	{ -23.5, -4.5, 17, 29 }, -- altar
	{ -37, -27, -18.5, -7.5 }, -- torre
	{ -18, -10, -31, -23 }, -- caminho da rua
	{ 0, 5.6, -14.6, -9.4 }, -- caminho da porta lateral
	{ 5.5, 39.5, -31, 27 }, -- estacionamento
}

function Igreja.atePiso(x: number, z: number): number
	local d = math.huge
	for _, r in Igreja.PISOS do
		local dx, dz = math.max(r[1] - x, x - r[2]), math.max(r[3] - z, z - r[4])
		local fora = math.sqrt(math.max(dx, 0) ^ 2 + math.max(dz, 0) ^ 2)
		d = math.min(d, if fora > 0 then fora else math.max(dx, dz))
	end
	return d
end

-- O chão em volta, em coordenadas do lote.
function Igreja.terreno(x: number, z: number): (number?, Enum.Material)
	local d = Igreja.atePiso(x, z - Igreja.RECUO)
	if d < 1.6 then
		return if d < 0 then -1.8 else -0.6, Enum.Material.Ground
	end
	return -0.4, Enum.Material.Grass
end

local INTERIOR = World.arenito:Lerp(World.pedra, 0.38)

local function nave(o: Kit.Obra, s: Random)
	local g = o:grupo("Nave")
	local piso = Igreja.PISO
	local rodape = -1.6
	-- fachada
	local porta = I.arco(0, 7, piso, 7.6, 11, "porta")
	I.pano(g, -MEIA, MEIA, rodape, BEIRAL, ESP, { porta }, s, INTERIOR)
	g:frontao(-MEIA, MEIA, BEIRAL, CUME, 0, ESP * 0.6, I.PEDRA)
	g:frontao(-MEIA, MEIA, BEIRAL, CUME, ESP * 0.6, ESP, INTERIOR)
	I.pedrasDaEmpena(g, MEIA, BEIRAL, CUME, { 18.2, 4.6 }, s)
	I.rosacea(g, 18.2, 0, 7, -1)
	I.rosacea(g, 18.2, ESP, 7, 1)
	g:enfeite("Cimalha", -MEIA, MEIA, BEIRAL - 0.5, BEIRAL + 0.1, -0.4, 0, I.CLARA)
	-- portal: duas colunas de cada lado e um frontão pequeno
	for _, k in { -1, 1 } do
		for i, x in { 4.5, 5.7 } do
			g:caixa("Portal", k * x - 0.6, k * x + 0.6, piso, piso + 0.6, -1.3 + i * 0.25, 0, I.CLARA)
			g:coluna("Portal", k * x, -0.6 + i * 0.12, piso + 0.6, 8.4, 0.8, I.CLARA)
			g:caixa("Portal", k * x - 0.6, k * x + 0.6, 8.4, 9, -1.3 + i * 0.25, 0, I.CLARA)
		end
		local a, b = Vector3.new(k * 6.6, 8.8, -0.65), Vector3.new(0, 13.4, -0.65)
		g:barra("Portal", a, b, 1.3, 0.9, I.CLARA)
		-- lanternas de ferro
		local l = g:grupo("Lanterna")
		l:enfeite("Lanterna", k * 8.6 - 0.1, k * 8.6 + 0.1, 7.4, 7.6, -1, 0, I.FERRO)
		l:enfeite("Lanterna", k * 8.6 - 0.5, k * 8.6 + 0.5, 7.1, 7.3, -1.4, -0.4, I.FERRO)
		local vidro = l:enfeite("Lampada", k * 8.6 - 0.35, k * 8.6 + 0.35, 5.9, 7.1, -1.25, -0.55, World.betula)
		PatioPecas.luz(vidro, 16, 0.5)
		l:enfeite("Lanterna", k * 8.6 - 0.5, k * 8.6 + 0.5, 5.7, 5.9, -1.4, -0.4, I.FERRO)
		PatioPecas.noite(l)
	end
	-- cobertura das empenas
	for _, z in { ESP / 2, FUNDO - ESP / 2 } do
		for _, k in { -1, 1 } do
			local a, b = Vector3.new(k * (MEIA + 0.9), BEIRAL - 0.4, z), Vector3.new(0, CUME + 1, z)
			g:barra("Empena", a, b, ESP + 0.7, 0.7, I.CLARA)
		end
		g:enfeite("Empena", -0.7, 0.7, CUME + 0.4, CUME + 2, z - 0.8, z + 0.8, I.CLARA)
	end

	-- lado do estacionamento (x corre com o z da igreja) e lado da torre (ao contrário)
	local dir, esq = em(g, MEIA, 0, 0, -90), em(g, -MEIA, 0, 0, 90)
	local janelas, espelho = { I.arco(5, 4, piso, 7, 9.4, "porta") }, { I.arco(-3.8, 3, piso, 7, 9, "aberto") }
	for _, z in { 13, 21, 29 } do
		table.insert(janelas, I.arco(z, 3.2, 4.6, 9, 12, "vitral"))
		table.insert(espelho, I.arco(-z, 3.2, 4.6, 9, 12, "vitral"))
	end
	I.pano(dir, ESP, FUNDO - ESP, rodape, BEIRAL, ESP, janelas, s, INTERIOR)
	I.pano(esq, ESP - FUNDO, -ESP, rodape, BEIRAL, ESP, espelho, s, INTERIOR)
	for _, z in { 9, 17, 25, 33 } do
		I.contraforte(em(dir, z, 0, 0), 11)
		if z > 9 then
			I.contraforte(em(esq, -z, 0, 0), 11)
		end
	end
	I.cunhal(em(g, MEIA, 0, 0, -90), 0, BEIRAL)
	I.hera(em(esq, -29, 0, 0), 5, 4, s)

	-- fundo, com o arco do altar
	I.pano(
		em(g, 0, 0, FUNDO, 180),
		-MEIA,
		MEIA,
		rodape,
		BEIRAL,
		ESP,
		{ I.arco(0, 12, 1.2, 8.4, 13.4, "aberto") },
		nil,
		INTERIOR
	)
	g:frontao(-MEIA, MEIA, BEIRAL, CUME, FUNDO - ESP, FUNDO - ESP * 0.6, INTERIOR)
	g:frontao(-MEIA, MEIA, BEIRAL, CUME, FUNDO - ESP * 0.6, FUNDO, I.PEDRA)

	-- telhado de ardósia, com o forro de madeira à vista
	local inclina = (CUME - BEIRAL) / MEIA
	local t = em(g, 0, 0, FUNDO / 2, 90)
	local m = FUNDO / 2 - ESP
	Q.telhado(
		t,
		-m,
		m,
		-MEIA - 1,
		MEIA + 1,
		BEIRAL - inclina + 0.3,
		inclina,
		false,
		false,
		I.ARDOSIA,
		I.MADEIRA:Lerp(World.carvalho, 0.3)
	)
	for _, z in { 9, 17, 25 } do
		I.tesoura(em(g, 0, 0, z), MEIA - ESP, BEIRAL, CUME - 0.3)
	end
end

local function coro(o: Kit.Obra, s: Random)
	local g = o:grupo("Coro")
	local e = 1.2
	local fundo = em(g, 0, 0, FIM, 180)
	I.pano(fundo, -MEIA_CORO, MEIA_CORO, -1.6, BEIRAL_CORO, e, {
		I.arco(0, 3.2, 5.6, 8.6, 11.8, "vitral"),
		I.arco(-4.4, 2.4, 5.6, 7.8, 10.2, "vitral"),
		I.arco(4.4, 2.4, 5.6, 7.8, 10.2, "vitral"),
	}, s, INTERIOR)
	g:frontao(-MEIA_CORO, MEIA_CORO, BEIRAL_CORO, CUME_CORO, FIM - e, FIM - e * 0.4, INTERIOR)
	g:frontao(-MEIA_CORO, MEIA_CORO, BEIRAL_CORO, CUME_CORO, FIM - e * 0.4, FIM, I.PEDRA)
	for _, k in { -1, 1 } do
		local lado = em(g, k * MEIA_CORO, 0, 0, -k * 90)
		local a, b = k * (FUNDO + 0.02), k * (FIM - e)
		local janela = I.arco(k * 39.2, 2.6, 5, 8, 10.4, "vitral")
		I.pano(lado, math.min(a, b), math.max(a, b), -1.6, BEIRAL_CORO, e, { janela }, s, INTERIOR)
		g:barra(
			"Empena",
			Vector3.new(k * (MEIA_CORO + 0.8), BEIRAL_CORO - 0.4, FIM - e / 2),
			Vector3.new(0, CUME_CORO + 0.9, FIM - e / 2),
			e + 0.7,
			0.7,
			I.CLARA
		)
	end
	local inclina = (CUME_CORO - BEIRAL_CORO) / MEIA_CORO
	local meio, m = (FUNDO + FIM - e) / 2, (FIM - e - FUNDO) / 2
	local t = em(g, 0, 0, meio, 90)
	local y = BEIRAL_CORO - inclina + 0.3
	Q.telhado(
		t,
		-m,
		m,
		-MEIA_CORO - 1,
		MEIA_CORO + 1,
		y,
		inclina,
		false,
		false,
		I.ARDOSIA,
		I.MADEIRA:Lerp(World.carvalho, 0.3)
	)
end

local function torre(o: Kit.Obra, s: Random)
	local g = em(o, TORRE[1], 0, TORRE[2]):grupo("Torre")
	local r, e, piso = TORRE[3], 1.3, Igreja.PISO
	local alto, sineira = 30, 39
	for i = 0, 3 do
		local f = em(g, 0, 0, 0, i * 90)
		-- i = 0: rua; 1: lado de fora; 2: fundos; 3: a nave
		local pano = em(f, 0, 0, -r)
		local vaos = {}
		if i == 3 then
			table.insert(vaos, I.arco(0, 3, piso, 7, 9, "aberto"))
		else
			table.insert(vaos, I.arco(0, 1.6, 6, 9, 10.6, "vitral"))
		end
		if i ~= 3 then
			table.insert(vaos, I.arco(0, 1.4, 20, 23, 24.6, "vitral"))
		end
		-- as paredes se encontram na quina: duas vão até a ponta
		local a = if i % 2 == 0 then r else r - e
		I.pano(pano, -a, a, -1.6, alto, e, vaos, if i == 3 then nil else s, INTERIOR)
		I.pano(pano, -a, a, alto, sineira, e, { I.arco(0, 4.4, 32.6, 35.4, 38, "aberto") }, s)
		I.cunhal(em(f, -r, 0, -r), if i == 0 or i == 3 then 15 else 0, sineira)
		for _, y in { 15, alto, sineira } do
			f:enfeite("Cimalha", -r - 0.4, r + 0.4, y - 0.4, y + 0.3, -r - 0.4, -r, I.CLARA)
		end
		if i < 3 then
			f:enfeite("Embasamento", -r - 0.3, r + 0.3, -1.6, 1.4, -r - 0.3, -r, I.CLARA)
		end
	end
	I.hera(em(g, 0, 0, -r), 7, 12, s)
	I.hera(em(g, -r, 0, 0, 90), 8, 8, s)
	g:caixa("Laje", -r - 0.6, r + 0.6, sineira, sineira + 0.8, -r - 0.6, r + 0.6, I.CLARA)
	I.agulha(g, r + 0.3, sineira + 0.8, 19)

	-- por dentro: piso da sineira com alçapão e escada de mão
	local w = r - e
	g:caixa("Piso", -w, w, -1.6, piso, -w, w, I.CLARA:Lerp(World.pedra, 0.4))
	g:laje("Sobrado", -w, w, -w, w, alto - 0.6, alto, I.MADEIRA, { { -w, 0, -0.6, w } }, Enum.Material.WoodPlanks)
	local truss = Instance.new("TrussPart")
	truss.Name = "EscadaDeMao"
	truss.Anchored = true
	truss.Size = Vector3.new(2, 32, 2)
	truss.CFrame = g.cf * CFrame.new(-w + 1.6, piso + 16, w - 1)
	truss.Color = I.MADEIRA
	truss.Material = Mat.built
	truss.Parent = g.pai
	I.sino(em(g, 0.9, 0, -0.6), Igreja.SINO, w - 0.9, 4)
	em(g, 0.9, 0, 0.9):ponto("sino", 0, 2.4, 0)
	g:luminaria(0, 13.2, 0, 0.8, 0.8, 14, 0.2)
	g:enfeite("Viga", -w, w, 13.2, 13.7, -0.3, 0.3, I.MADEIRA)
	-- um baú no canto
	g:caixa("Bau", -w + 0.2, -w + 1.9, piso, piso + 1.7, -w + 0.4, -w + 3, I.MADEIRA)
	g:enfeite("Bau", -w + 0.1, -w + 2, piso + 1.1, piso + 1.3, -w + 0.3, -w + 3.1, I.FERRO)
end

local function dentro(o: Kit.Obra, s: Random)
	local g = o:grupo("Interior")
	local piso, alto = Igreja.PISO, Igreja.CORO
	local w = MEIA - ESP
	-- lajes de pedra em xadrez discreto
	g:caixa("Piso", -w, w, -1.6, piso - 0.1, 0.1, FUNDO - 2.6, I.PEDRA)
	local lado = 2.9
	for i = 0, 7 do
		for k = 0, 9 do
			local cor = if (i + k) % 2 == 0 then I.CLARA:Lerp(World.quartzo, 0.2) else I.CLARA:Lerp(World.pedra, 0.35)
			local z = 1.4 + k * 2.92
			g:caixa("Laje", -w + i * lado, -w + (i + 1) * lado, piso - 0.1, piso, z, z + 2.92, cor)
		end
	end
	g:caixa("Soleira", -3.5, 3.5, -1.6, piso, 0, ESP, I.CLARA)
	g:caixa("Soleira", w, MEIA, -1.6, piso, 3, 7, I.CLARA)
	g:caixa("Soleira", -MEIA, -w, -1.6, piso, 2.3, 5.3, I.CLARA)
	-- degraus e o piso do altar, que passa por baixo do arco
	g:caixa("Degrau", -9, 9, -1.6, (piso + alto) / 2, 29.9, 31.2, I.CLARA)
	g:caixa("Coro", -9, 9, -1.6, alto, 31.2, FUNDO - ESP, I.CLARA:Lerp(World.quartzo, 0.25))
	local c = MEIA_CORO - 1.2
	g:caixa("Coro", -6, 6, -1.6, alto, FUNDO - ESP, FUNDO, I.CLARA:Lerp(World.quartzo, 0.25))
	g:caixa("Coro", -c, c, -1.6, alto, FUNDO, FIM - 1.2, I.CLARA:Lerp(World.quartzo, 0.25))
	for _, k in { -1, 1 } do
		local a, b = P.lados(k, 9, w)
		g:caixa("Piso", a, b, -1.6, piso, 29.9, FUNDO - ESP, I.CLARA:Lerp(World.pedra, 0.35))
	end
	-- passadeira
	local tapete = World.vermelho:Lerp(World.preto, 0.25)
	g:enfeite("Tapete", -1.5, 1.5, piso, piso + 0.05, 1.6, 29.9, tapete, Enum.Material.Fabric)
	g:enfeite("Tapete", -1.5, 1.5, 1.35, 1.4, 29.85, 31.2, tapete, Enum.Material.Fabric)
	g:enfeite("Tapete", -1.5, 1.5, alto, alto + 0.05, 31.15, 37.2, tapete, Enum.Material.Fabric)

	for _, q in { { 29.84, piso, 1.4 }, { 31.14, 1.35, alto } } do
		g:enfeite("Tapete", -1.5, 1.5, q[2], q[3], q[1], q[1] + 0.06, tapete, Enum.Material.Fabric)
	end

	for _, z in FILEIRAS do
		for _, k in { -1, 1 } do
			I.banco(em(g, k * 5.4, piso, z), 5.7)
			-- raminho de flores na ponta do corredor
			if z % 8 == 4 then
				I.flores(em(g, k * 2.4, piso, z), 2.9, 0.45, s)
			end
		end
	end

	local a = em(g, 0, alto, 39)
	I.altar(a, s)
	I.pulpito(em(g, 4.6, alto, 32.9))
	for _, k in { -1, 1 } do
		I.castical(em(g, k * 6.2, alto, 42.6, -k * 45))
		I.pedestal(em(g, k * 7.6, alto, 31.9), s)
	end
	g:ponto("altar", 0, alto + 2, 35.6, 180)
	-- nichos de vela nas paredes, entre as janelas
	for _, z in { 9, 17, 25 } do
		for _, k in { -1, 1 } do
			local n = em(g, k * (w - 0.5), 0, z)
			n:enfeite("Arandela", -0.5, 0.5, 7, 7.2, -0.5, 0.5, I.FERRO)
			I.vela(n, 7.2, 0.9)
		end
	end
	-- mesa do livro de visitas, na entrada
	local m = em(g, -6.4, piso, 2.4)
	m:caixa("Mesa", -1.8, 1.8, 2.6, 2.9, -0.8, 0.8, I.MADEIRA)
	for _, x in { -1.5, 1.5 } do
		m:caixa("Mesa", x - 0.2, x + 0.2, 0, 2.6, -0.6, 0.6, I.MADEIRA)
	end
	m:enfeite("Livro", -0.9, 0.3, 2.9, 3.05, -0.45, 0.45, World.quartzo)
	I.flores(em(m, 1.1, 0, 0), 2.9, 0.5, s)

	Moveis.lustre(em(g, 0, 0, 13), 15.6, 27, 7, 26, 0.16)
	Moveis.lustre(em(g, 0, 0, 24), 15.6, 27, 7, 26, 0.16)
	g:luminaria(0, 17.6, 39, 1.2, 1.2, 18, 0.12)
	g:enfeite("Corrente", -0.08, 0.08, 17.6, 20.6, 38.92, 39.08, I.FERRO)
end

local function patio(o: Kit.Obra, s: Random)
	local g = o:grupo("Patio")
	local x, z = Igreja.NAVE[1], Igreja.NAVE[2]
	-- caminho e patamar da porta principal
	J.pavimento(g, x - 4, x + 4, -32, z - 6.6, "ardosia")
	g:caixa("Degrau", x - 8, x + 8, -1.6, 0.45, z - 6.6, z - 5.2, I.CLARA)
	g:caixa("Patamar", x - 8, x + 8, -1.6, 0.9, z - 5.2, z, I.CLARA:Lerp(World.pedra, 0.2))
	-- porta lateral
	g:caixa("Patamar", -1, 1.8, -1.6, 0.9, -14.6, -9.4, I.CLARA:Lerp(World.pedra, 0.2))
	g:caixa("Degrau", 1.8, 3, -1.6, 0.45, -14.6, -9.4, I.CLARA)
	J.pavimento(g, 3, 5.6, -14.6, -9.4, "ardosia")

	-- estacionamento
	PatioPecas.asfalto(g, 5.5, 39.5, -27, 27)
	PatioPecas.entrada(em(g, 13, 0, -27), 6.5, 12.6)
	g:caixa("Asfalto", 5.5, 6.5, -1, 0.3, -31, -27, World.cinzaClaro)
	for _, d in DIVISAS do
		PatioPecas.linha(g, VAGAS[1], VAGAS[2], d - 0.2, d + 0.2)
	end
	for i = 1, #DIVISAS - 1 do
		local c = (DIVISAS[i] + DIVISAS[i + 1]) / 2
		g:caixa("Batente", 37, 37.7, 0, 0.5, c - 3, c + 3, World.amarelo)
		g:ponto("vaga", 30, 1, c, -90):SetAttribute("noivos", i == 1)
	end
	-- a vaga dos noivos: borda dourada e duas alianças entrelaçadas
	local a, b = DIVISAS[1], DIVISAS[2]
	for _, q in { { a + 0.4, a + 0.8 }, { b - 0.8, b - 0.4 } } do
		PatioPecas.linha(g, VAGAS[1], 36.4, q[1], q[2], World.latao)
	end
	for k, dx in { -1.3, 1.3 } do
		local aro = em(g, 28.5 + dx, 0.05 + k * 0.012, (a + b) / 2)
		for i = 0, 17 do
			local p, q = i * math.pi / 9, (i + 1) * math.pi / 9
			local r = 2.1
			aro:barra(
				"Alianca",
				Vector3.new(math.cos(p) * r, 0, math.sin(p) * r),
				Vector3.new(math.cos(q) * r, 0, math.sin(q) * r),
				0.5,
				0.05,
				World.latao
			)
		end
	end

	-- muro baixo de pedra na frente, com aberturas para o caminho e os carros
	for _, q in { { -42.6, -20.4 }, { -7.6, 4.2 }, { 21.6, 42.6 } } do
		g:caixa("Muro", q[1], q[2], -1.6, 2, -30.2, -29, I.PEDRA)
		g:caixa("Muro", q[1] - 0.1, q[2] + 0.1, 2, 2.4, -30.5, -28.7, I.CLARA)
	end
	for _, px in { -19.6, -8.4 } do
		g:caixa("Pilar", px - 1, px + 1, -1.6, 4, -30.6, -28.6, I.PEDRA)
		g:caixa("Pilar", px - 1.3, px + 1.3, 4, 4.5, -30.9, -28.3, I.CLARA)
		local l = em(g, px, 0, -29.6):grupo("Lanterna")
		l:enfeite("Lanterna", -0.6, 0.6, 4.5, 4.7, -0.6, 0.6, I.FERRO)
		PatioPecas.luz(l:enfeite("Lampada", -0.42, 0.42, 4.7, 6, -0.42, 0.42, World.betula), 18, 0.5)
		l:enfeite("Lanterna", -0.7, 0.7, 6, 6.3, -0.7, 0.7, I.FERRO)
		PatioPecas.noite(l)
	end
	for _, q in { { 40.2, 42.4, -28.4, 30.4 }, { 5.5, 40.2, 28.2, 30.4 } } do
		PatioPecas.cerca(g, q[1], q[2], q[3], q[4])
	end
	for _, q in { { 3.6, -19 }, { 3.6, 8 }, { 3.6, 25 }, { -24, -27 } } do
		C.poste(em(g, q[1], -0.4, q[2]))
	end
	local banco = em(g, -4, -0.05, -26.4, 0)
	banco:caixa("Base", -3.4, 3.4, -1.6, 0.05, -1.8, 1.8, I.CLARA)
	Moveis.bancoDePraca(banco)

	-- árvores e canteiros
	for _, q in
		{
			{ "oliveira", -36, -25.4 },
			{ "cipreste", -40, -3 },
			{ "cipreste", -40, 5 },
			{ "cipreste", -40, 13 },
			{ "bordo", -34.5, 24 },
			{ "cipreste", -31, 3 },
			{ "cipreste", 1, 20.5 },
			{ "cipreste", 1, 28 },
		} :: { { any } }
	do
		J.ARVORES[q[1]](em(g, q[2], -0.7, q[3], s:NextNumber(0, 360)), s)
	end
	local plantas = { "lavanda", "rosa", "hortensia", "capim", "flores", "bola" }
	for i, q in
		{
			{ -26, -24.6 },
			{ -29.5, -20.8 },
			{ -4.6, -20.8 },
			{ -1.4, -20 },
			{ 3, -3.4 },
			{ 3.2, 1.6 },
			{ 3, 13 },
			{ 3.2, 16.5 },
			{ -2.6, 21 },
			{ -30, 10.5 },
			{ -30.4, 15 },
			{ -33, 17 },
			{ -26, 22 },
			{ -26.4, 27 },
			{ -40, 28 },
			{ -40, -14 },
			{ -40.4, -19 },
			{ -40, 19.5 },
			{ 2.8, -27 },
			{ -2, 25 },
		}
	do
		J.PLANTAS[plantas[i % #plantas + 1]](em(g, q[1], -0.6, q[2], s:NextNumber(0, 360)), s)
	end
end

function Igreja.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, Igreja.RECUO))
	local s = Random.new(1404)
	local n = em(o, Igreja.NAVE[1], 0, Igreja.NAVE[2])
	nave(n, s)
	coro(n, s)
	torre(n, s)
	dentro(n, s)
	patio(o, s)
end

-- Aonde dá para chegar a pé a partir da calçada (sem o RECUO).
function Igreja.alvos(): { [string]: Vector3 }
	local x, z, piso = Igreja.NAVE[1], Igreja.NAVE[2], Igreja.PISO
	return {
		porta = Vector3.new(x, piso, z + 3),
		corredor = Vector3.new(x, piso, z + 20),
		lateral_esquerda = Vector3.new(x - 10, piso, z + 24),
		lateral_direita = Vector3.new(x + 10, piso, z + 24),
		altar = Vector3.new(x, Igreja.CORO, z + 36),
		atras_do_altar = Vector3.new(x, Igreja.CORO, z + 42.6),
		pulpito = Vector3.new(x + 5, Igreja.CORO, z + 35.4),
		torre = Vector3.new(x + TORRE[1] + 1, piso, z + TORRE[2]),
		porta_lateral = Vector3.new(0, piso, z + 5),
		vaga_dos_noivos = Vector3.new(26, 0, -19),
		ultima_vaga = Vector3.new(26, 0, 21),
	}
end

return Igreja
