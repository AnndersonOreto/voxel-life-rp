--!strict
-- Peças do Jornal (VOX-29): capas, ilhas de redação, rotativa, bobinas, estúdio, banca e van.
-- Origem no piso, no meio da peça, com a frente em -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local J = {}

J.CONCRETO = World.quartzo:Lerp(World.cinzaClaro, 0.25)
J.GRAFITE = World.preto:Lerp(World.cinza, 0.35)
J.PAREDE = World.quartzo
J.VERMELHO = World.vermelho
J.PAPEL = World.quartzo:Lerp(World.cinzaClaro, 0.35)

local em = P.em
local GRAFITE, VERMELHO, PAPEL = J.GRAFITE, J.VERMELHO, J.PAPEL
local ACO = World.pedra

function J.placa(o: Kit.Obra, texto: string, x: number, y: number, z: number, graus: number, largura: number)
	em(o, x, y, z, graus):letreiro(texto, 0, 0, 0, largura, 1.4, GRAFITE, World.quartzo)
end

-- Primeira página na parede (+Z), com o meio na altura y.
function J.capa(o: Kit.Obra, y: number, largura: number, altura: number, titulo: string, variante: number)
	local m, h = largura / 2, altura / 2
	o:enfeite("Moldura", -m - 0.25, m + 0.25, y - h - 0.25, y + h + 0.25, -0.15, 0, GRAFITE)
	o:enfeite("Pagina", -m, m, y - h, y + h, -0.2, -0.15, PAPEL)
	o:letreiro("JORNAL VOXEL", 0, y + h * 0.82, 0.12, largura * 0.92, altura * 0.13, PAPEL, World.preto)
	o:enfeite("Fio", -m * 0.92, m * 0.92, y + h * 0.65, y + h * 0.67, -0.24, -0.2, World.preto)
	o:letreiro(titulo, 0, y + h * 0.5, 0.12, largura * 0.92, altura * 0.11, PAPEL, VERMELHO)
	local cores = { World.azulClaro, World.laranja, World.verde }
	local cor = cores[variante % 3 + 1]
	o:enfeite("Foto", -m * 0.9, m * 0.3, y - h * 0.35, y + h * 0.3, -0.24, -0.2, cor)
	o:enfeite("Foto", -m * 0.9, m * 0.3, y - h * 0.35, y - h * 0.15, -0.27, -0.2, cor:Lerp(World.preto, 0.4))
	o:enfeite("Foto", -m * 0.5, -m * 0.1, y - h * 0.15, y + h * 0.12, -0.27, -0.2, World.quartzo)
	for i = 0, 7 do
		local yy = y + h * (0.27 - i * 0.075)
		o:enfeite("Texto", m * 0.4, m * 0.9, yy - h * 0.02, yy + h * 0.01, -0.24, -0.2, World.cinza)
	end
	for c = 0, 2 do
		local x = -m * 0.9 + c * m * 0.62
		for i = 0, 3 do
			local yy = y - h * (0.45 + i * 0.12)
			o:enfeite("Texto", x, x + m * 0.52, yy - h * 0.02, yy + h * 0.01, -0.24, -0.2, World.cinza)
		end
	end
end

-- Ilha de quatro mesas com divisória no meio; dois sentam em -Z e dois em +Z.
function J.ilha(o: Kit.Obra, variante: boolean)
	o:enfeite("Divisoria", -5, 5, 2.4, 4.6, -0.1, 0.1, if variante then VERMELHO else GRAFITE)
	for _, s in { -1, 1 } do
		local l = em(o, 0, 0, 0, if s == 1 then 0 else 180)
		l:caixa("Mesa", -5, 5, 2.6, 2.9, 0.1, 2.8, World.betula)
		for _, x in { -4.8, 0, 4.8 } do
			l:enfeite("Pe", x - 0.15, x + 0.15, 0, 2.6, 0.3, 2.6, World.branco)
		end
		for i, x in { -2.5, 2.5 } do
			l:enfeite("Monitor", x - 1.2, x + 1.2, 3.4, 4.9, 0.6, 0.8, World.preto)
			l:enfeite("Tela", x - 1.08, x + 1.08, 3.52, 4.78, 0.8, 0.85, World.azulClaro, Mat.light)
			l:enfeite("Monitor", x - 0.12, x + 0.12, 2.9, 3.5, 0.6, 0.8, World.cinza)
			l:enfeite("Teclado", x - 0.8, x + 0.8, 2.9, 3, 1.5, 2, World.cinza)
			l:enfeite("Papel", x + 1.2, x + 2.1, 2.9, 3 + i * 0.12, 1.2, 2.3, PAPEL)
			Moveis.cadeira(em(l, x, 0, 3.7), World.preto)
		end
		l:enfeite("Caneca", 0.2, 0.55, 2.9, 3.4, 1.1, 1.45, VERMELHO)
	end
end

-- Quadro de pauta na parede (+Z), com bilhetes coloridos.
function J.quadroDePauta(o: Kit.Obra, largura: number)
	local m = largura / 2
	o:enfeite("Moldura", -m - 0.2, m + 0.2, 3.2, 9.4, -0.2, 0, World.cinza)
	o:enfeite("Quadro", -m, m, 3.4, 9.2, -0.25, -0.2, World.branco)
	o:letreiro("PAUTA DE HOJE", 0, 8.5, 0.1, largura * 0.7, 1, World.branco, VERMELHO)
	local cores = { World.amarelo, World.lima, World.rosa, World.azulClaro }
	for i = 0, 3 do
		for k = 0, 2 do
			local x = -m + 1.2 + i * (largura - 2.4) / 3.2
			local y = 6.7 - k * 1.4
			if (i * 3 + k) % 5 ~= 4 then
				o:enfeite("Bilhete", x - 0.5, x + 0.5, y - 0.5, y + 0.5, -0.3, -0.25, cores[(i + k * 2) % 4 + 1])
			end
		end
	end
end

function J.mesaDeLuz(o: Kit.Obra)
	o:caixa("Mesa", -3, 3, 0, 2.9, -1.6, 1.6, World.branco)
	o:enfeite("Luz", -2.6, 2.6, 2.9, 2.96, -1.3, 1.3, World.quartzo, Mat.light)
	for i = 0, 2 do
		o:enfeite(
			"Prova",
			-2.3 + i * 1.6,
			-1.1 + i * 1.6,
			2.96,
			3,
			-0.9,
			0.8,
			if i == 1 then World.azulClaro else PAPEL
		)
	end
end

-- Expositor com as edições do dia, encostado em +Z.
function J.expositor(o: Kit.Obra)
	o:caixa("Expositor", -3, 3, 0, 6.6, 0.4, 0.9, GRAFITE)
	for k = 0, 2 do
		local y = 1 + k * 1.9
		o:enfeite("Prateleira", -3, 3, y, y + 0.15, -0.3, 0.4, GRAFITE)
		for i = 0, 2 do
			local x = -2 + i * 2
			o:enfeite("Edicao", x - 0.75, x + 0.75, y + 0.15, y + 1.6, 0, 0.2, PAPEL)
			o:enfeite("Edicao", x - 0.6, x + 0.6, y + 1.2, y + 1.5, -0.04, 0, World.preto)
			o:enfeite(
				"Edicao",
				x - 0.6,
				x + 0.2,
				y + 0.4,
				y + 1.1,
				-0.04,
				0,
				({ World.laranja, World.azul, World.verde })[(i + k) % 3 + 1]
			)
		end
	end
end

-- Rotativa: quatro torres de impressão ao longo de x (30 de comprimento), papel correndo por
-- cima e a esteira com os jornais prontos na ponta +X. Fica entre z = -4 e 4.
function J.rotativa(o: Kit.Obra)
	local tintas = { World.ciano, World.magenta, World.amarelo, World.preto }
	o:caixa("Base", -15, 9, 0, 0.8, -3.6, 3.6, World.cinza)
	for i, cor in tintas do
		local t = em(o, -12.6 + (i - 1) * 5.6, 0.8, 0)
		for _, s in { -1, 1 } do
			local a, b = P.lados(s, 2.6, 3.4)
			t:caixa("Torre", -2, 2, 0, 8.4, a, b, World.azul:Lerp(World.cinza, 0.35))
			t:enfeite("Painel", -1.4, 1.4, 5.4, 7.4, s * 3.44 - 0.06, s * 3.44 + 0.06, cor)
			t:enfeite("Painel", -0.9, 0.9, 2.4, 3.4, s * 3.44 - 0.06, s * 3.44 + 0.06, ACO)
		end
		t:caixa("Topo", -2, 2, 8.4, 9, -3.4, 3.4, GRAFITE)
		for k, y in { 2.2, 4.4, 6.6 } do
			Pecas.cilindro(
				o.pai,
				"Rolo",
				1.7,
				5.2,
				t.cf * CFrame.new(0, y, 0) * CFrame.Angles(0, math.pi / 2, 0),
				if k == 2 then cor else ACO,
				Mat.built,
				false
			)
		end
	end
	-- papel de torre em torre, e a bobina que alimenta
	o:enfeite("Papel", -14, 7.4, 9.9, 9.98, -2.2, 2.2, PAPEL)
	for i = 0, 3 do
		local x = -12.6 + i * 5.6
		o:enfeite("Papel", x - 0.05, x + 0.05, 1.6, 9.9, -2.2, 2.2, PAPEL)
		o:enfeite("Suporte", x - 0.2, x + 0.2, 9.8, 10.1, -2.8, 2.8, ACO)
	end
	-- dobradeira e esteira
	o:caixa("Dobradeira", 6.4, 10.4, 0.8, 6.4, -2.8, 2.8, World.cinzaClaro)
	o:enfeite("Tela", 7.4, 9.4, 4, 5.2, -2.95, -2.8, World.lima, Mat.light)
	o:caixa("Esteira", 10.4, 17, 2.2, 2.7, -1.4, 1.4, World.preto)
	for _, x in { 11.4, 16 } do
		o:caixa("Pe", x - 0.2, x + 0.2, 0, 2.2, -1.2, 1.2, ACO)
	end
	for i = 0, 4 do
		o:enfeite("JornalPronto", 10.8 + i * 1.25, 11.8 + i * 1.25, 2.7, 2.95 + i % 2 * 0.1, -0.7, 0.7, PAPEL)
	end
	-- painel de comando
	local c = em(o, 3, 0, -5.4)
	c:caixa("Comando", -1.6, 1.6, 0, 3.4, -0.5, 0.5, World.cinza)
	for i, cor in { World.vermelho, World.lima, World.amarelo } do
		c:enfeite("Botao", -1.6 + i * 0.8, -1.2 + i * 0.8, 3.4, 3.55, -0.2, 0.2, cor, Mat.light)
	end
end

function J.bobina(o: Kit.Obra)
	Pecas.cilindro(
		o.pai,
		"Bobina",
		4,
		4.4,
		o.cf * CFrame.new(0, 2, 0) * CFrame.Angles(0, math.pi / 2, 0),
		PAPEL,
		Mat.built,
		true
	)
	Pecas.cilindro(
		o.pai,
		"Miolo",
		0.9,
		4.5,
		o.cf * CFrame.new(0, 2, 0) * CFrame.Angles(0, math.pi / 2, 0),
		World.carvalho,
		Mat.built,
		false
	)
end

-- Palete com fardos de jornal amarrados.
function J.pilha(o: Kit.Obra, n: number)
	o:caixa("Palete", -1.5, 1.5, 0, 0.4, -1.5, 1.5, World.carvalho)
	for i = 0, n - 1 do
		local y = 0.4 + i * 1.1
		o:caixa("Fardo", -1.3, 1.3, y, y + 1.05, -1.2, 1.2, if i % 2 == 0 then PAPEL else World.quartzo)
		o:enfeite("Fita", -0.12, 0.12, y, y + 1.08, -1.24, 1.24, World.azul)
	end
end

function J.prateleira(o: Kit.Obra, largura: number)
	local m = largura / 2
	for _, x in { -m, m - 0.3 } do
		o:caixa("Estante", x, x + 0.3, 0, 8, -1, 1, ACO)
	end
	for k = 0, 3 do
		local y = 0.4 + k * 2.4
		o:caixa("Prateleira", -m, m, y, y + 0.2, -1, 1, ACO)
		for i = 0, 2 do
			local x = -m + 0.8 + i * (largura - 1) / 3
			if (i + k) % 4 ~= 3 and k < 3 then
				o:enfeite("Fardo", x, x + 2.2, y + 0.2, y + 1.2 + i % 2 * 0.4, -0.8, 0.8, PAPEL)
			end
		end
	end
end

function J.carrinho(o: Kit.Obra)
	o:caixa("Carrinho", -1.6, 1.6, 0.7, 0.95, -2.2, 2.2, ACO)
	o:enfeite("Alca", -1.4, 1.4, 3.6, 3.8, 2, 2.2, GRAFITE)
	for _, x in { -1.4, 1.2 } do
		o:enfeite("Alca", x, x + 0.2, 0.95, 3.6, 2, 2.2, GRAFITE)
	end
	o:enfeite("Fardo", -1.2, 1.2, 0.95, 2.4, -1.8, 1.4, PAPEL)
	for _, x in { -1.2, 1.2 } do
		for _, z in { -1.7, 1.7 } do
			Pecas.cilindro(o.pai, "Roda", 0.7, 0.3, o.cf * CFrame.new(x, 0.35, z), World.preto, Mat.built, false)
		end
	end
end

local function camera(o: Kit.Obra)
	for i = 0, 2 do
		local a = i * 2 * math.pi / 3
		o:barra(
			"Tripe",
			Vector3.new(math.sin(a) * 1.3, 0, math.cos(a) * 1.3),
			Vector3.new(0, 3.8, 0),
			0.18,
			0.18,
			GRAFITE
		)
	end
	o:enfeite("Camera", -0.6, 0.6, 3.8, 5, -1.2, 1, World.preto)
	o:enfeite("Lente", -0.35, 0.35, 4.05, 4.75, -1.9, -1.2, World.cinza)
	o:enfeite("Rec", 0.3, 0.5, 5, 5.2, 0.4, 0.7, World.vermelho, Mat.light)
end

local function refletor(o: Kit.Obra)
	o:caixa("Tripe", -0.12, 0.12, 0, 7, -0.12, 0.12, GRAFITE)
	o:enfeite("Tripe", -1, 1, 0, 0.2, -0.12, 0.12, GRAFITE)
	o:enfeite("Tripe", -0.12, 0.12, 0, 0.2, -1, 1, GRAFITE)
	local c = o:em(CFrame.new(0, 7.4, 0) * CFrame.Angles(-math.rad(18), 0, 0))
	c:enfeite("Refletor", -1.4, 1.4, -1, 1, -0.2, 0.6, GRAFITE)
	c:enfeite("Refletor", -1.2, 1.2, -0.8, 0.8, -0.3, -0.2, World.branco, Mat.light)
end

-- Estúdio (28 x 32, meio na origem): bancada do telejornal em +Z e fundo de fotos em -X.
function J.estudio(o: Kit.Obra, alto: number)
	-- cenário do jornal
	local c = em(o, 3.4, 0, 9.6)
	c:caixa("Tablado", -9, 9, 0, 0.6, -5, 6, GRAFITE)
	c:enfeite("Fundo", -8.6, 8.6, 0.6, 10, 5, 5.4, World.azul:Lerp(World.preto, 0.4))
	for i = 0, 4 do
		local x = -7 + i * 3.5
		c:enfeite("Fundo", x - 1.2, x + 1.2, 3, 7, 4.85, 5, World.azulClaro:Lerp(World.azul, i % 2 * 0.5), Mat.light)
	end
	c:letreiro("VOXEL NOTÍCIAS", 0, 8.6, 5, 13, 1.7, VERMELHO, World.quartzo)
	c:caixa("Bancada", -4.6, 4.6, 0.6, 3.5, -0.8, 0.8, World.quartzo)
	c:enfeite("Friso", -4.7, 4.7, 1.6, 2.2, -0.9, -0.8, VERMELHO)
	c:caixa("Tampo", -5, 5, 3.5, 3.8, -1.2, 1.1, GRAFITE)
	for _, x in { -2.2, 2.2 } do
		Moveis.cadeira(em(c, x, 0.6, 2.4), World.preto)
		c:enfeite("Papel", x - 0.6, x + 0.6, 3.8, 3.86, -0.4, 0.5, PAPEL)
	end
	c:ponto("estudio", 7, 3.6, 1.4, 0)
	camera(em(o, 0.4, 0, -2.6, 180))
	camera(em(o, 6.6, 0, -2.6, 180))
	refletor(em(o, -7.4, 0, 0, 150))
	refletor(em(o, 12.4, 0, 0, 210))
	-- fundo infinito para fotos, encostado na parede da avenida
	local f = em(o, -9.4, 0, -9.4, -90)
	f:caixa("FundoDeFoto", -4.4, 4.4, 0, 9.4, 3.2, 3.5, World.branco)
	f:enfeite("FundoDeFoto", -4.4, 4.4, 0.08, 0.16, -3.4, 3.2, World.branco)
	f:enfeite("Rolo", -4.8, 4.8, 9.4, 9.9, 3, 3.6, GRAFITE)
	f:ponto("foto", 0, 3, 0, 0)
	refletor(em(o, -4.6, 0, -13.6, 60))
	-- grade de luzes no teto
	for _, z in { -8, 2 } do
		o:enfeite("Grade", -12, 12, alto - 1.6, alto - 1.4, z - 0.1, z + 0.1, GRAFITE)
		for i = 0, 3 do
			local x = -9 + i * 6
			o:enfeite("Spot", x - 0.5, x + 0.5, alto - 2.8, alto - 1.6, z - 0.5, z + 0.5, GRAFITE)
			o:enfeite("Spot", x - 0.4, x + 0.4, alto - 2.9, alto - 2.8, z - 0.4, z + 0.4, World.betula, Mat.light)
		end
		for _, x in { -7, 7 } do
			o:luminaria(x, alto, z, 3, 0.6, 20, 0.22, true)
		end
	end
	o:luminaria(3, alto, 11, 8, 0.6, 18, 0.25, true)
end

-- Banca de jornal, aberta para a rua (-Z): 11 x 6.
function J.banca(o: Kit.Obra)
	local verde = World.verde:Lerp(World.preto, 0.35)
	o:caixa("Piso", -5.5, 5.5, 0, 0.2, -2.6, 3, World.cinza)
	o:caixa("Fundo", -5.5, 5.5, 0.2, 8.4, 2.7, 3, verde)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 5.2, 5.5)
		o:caixa("Lado", a, b, 0.2, 8.4, -1.4, 2.7, verde)
		-- revistas penduradas do lado de fora
		local l = em(o, s * 5.5, 0, 0.7, -s * 90)
		for i = 0, 2 do
			for k = 0, 1 do
				local x, y = -1.3 + i * 1.3, 3 + k * 2
				local cor = ({ World.vermelho, World.azul, World.amarelo, World.magenta, World.ciano })[(i * 2 + k) % 5 + 1]
				l:enfeite("Revista", x - 0.5, x + 0.5, y, y + 1.5, -0.12, 0, cor)
				l:enfeite("Revista", x - 0.4, x + 0.4, y + 1.1, y + 1.4, -0.16, -0.12, World.branco)
			end
		end
	end
	o:caixa("Teto", -6.2, 6.2, 8.4, 9, -3.4, 3.4, verde)
	o:letreiro("BANCA DE JORNAL", 0, 10, -3, 10.4, 1.7, VERMELHO, World.quartzo)
	-- balcão com jornais do dia e prateleiras atrás
	o:caixa("Balcao", -5.2, 5.2, 0.2, 3.2, -1.4, -0.4, World.carvalho)
	for i = 0, 3 do
		local x = -3.9 + i * 2.6
		o:enfeite("Edicao", x - 0.9, x + 0.9, 3.2, 3.6 + i % 2 * 0.2, -1.35, -0.45, PAPEL)
		o:enfeite("Edicao", x - 0.7, x + 0.7, 3.6 + i % 2 * 0.2, 3.64 + i % 2 * 0.2, -1.25, -1, World.preto)
	end
	for k = 0, 2 do
		local y = 3.4 + k * 1.6
		o:enfeite("Prateleira", -5.2, 5.2, y, y + 0.12, 2, 2.7, World.carvalho)
		for i = 0, 6 do
			local x = -4.4 + i * 1.45
			local cor = ({ World.azulClaro, World.laranja, PAPEL, World.lima, World.rosa })[(i + k * 2) % 5 + 1]
			o:enfeite("Revista", x - 0.5, x + 0.5, y + 0.12, y + 1.4, 2.3, 2.5, cor)
		end
	end
	o:ponto("banca", 0, 3, -4.2, 180)
	local g = o:grupo("LuzDaBanca")
	PatioPecas.luz(g:enfeite("Lampada", -3, 3, 8.2, 8.4, -0.6, 0, World.betula), 14, 0.5)
	PatioPecas.noite(g)
end

-- Van da reportagem (enfeite, sem motor), com antena no teto; frente em -Z.
function J.van(o: Kit.Obra)
	local branco = World.branco
	o:caixa("Chassi", -3.3, 3.3, 1, 1.8, -7.6, 7.6, World.preto)
	o:caixa("Furgao", -3.5, 3.5, 1.8, 7.8, -3.4, 7.8, branco)
	o:caixa("Capo", -3.4, 3.4, 1.8, 4.2, -7.8, -5, branco)
	o:caixa("Cabine", -3.4, 3.4, 1.8, 4.4, -5, -3.4, branco)
	Pecas.cunha(
		o.pai,
		"ParaBrisa",
		Vector3.new(6.6, 3.2, 1.9),
		o.cf * CFrame.new(0, 6, -4.35),
		World.vidroEscuro,
		Mat.glass,
		true
	)
	o:enfeite("Grade", -1.8, 1.8, 2.4, 3.5, -7.9, -7.8, World.cinza)
	o:enfeite("ParaChoque", -3.6, 3.6, 1.1, 2, -8.1, -7.6, World.cinza)
	for _, s in { -1, 1 } do
		o:enfeite("Farol", s * 2.6 - 0.5, s * 2.6 + 0.5, 2.6, 3.5, -7.95, -7.8, World.quartzo)
		o:enfeite("Lanterna", s * 3.1 - 0.3, s * 3.1 + 0.3, 2.4, 3.8, 7.8, 7.9, World.vermelho)
		o:enfeite("Retrovisor", s * 3.8 - 0.3, s * 3.8 + 0.3, 4.6, 5.8, -4.4, -4.1, World.preto)
		local lado = em(o, s * 3.5, 0, 2.2, -s * 90)
		lado:enfeite("Faixa", -5.6, 5.6, 2.8, 3.8, -0.08, 0, VERMELHO)
		lado:letreiro("VOXEL NOTÍCIAS", 0, 5.4, 0.3, 9, 1.6, branco, VERMELHO)
		for _, z in { -5.4, 5 } do
			local roda = o.cf * CFrame.new(s * 3.1, 1.3, z)
			Pecas.cilindro(o.pai, "Pneu", 2.6, 1, roda, World.preto, Mat.built, false)
			Pecas.cilindro(o.pai, "Calota", 1.3, 1.1, roda, World.cinzaClaro, Mat.built, false)
		end
	end
	o:enfeite("Mastro", -0.2, 0.2, 7.8, 10, 3.6, 4, World.cinza)
	local d = o:em(CFrame.new(0, 10.4, 3.6) * CFrame.Angles(math.rad(35), 0, 0))
	d:disco("Parabolica", 0, 0, -0.3, 3.6, 0.3, World.cinzaClaro)
	d:enfeite("Receptor", -0.1, 0.1, -0.1, 0.1, -1.6, -0.4, GRAFITE)
end

return J
