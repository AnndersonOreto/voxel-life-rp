--!strict
-- Artigos de pesca (VOX-27): cabana de madeira azul em cima do deque, na entrada do píer. Varas
-- na parede, iscas, caixas de pesca, botas, coletes, freezer de isca e o balcão, onde também
-- se vende o peixe pescado.
--
-- Coordenadas: z = 0 na beira do lote (o deque do píer em -Z), +z para os fundos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local B = require(script.Parent.PraiaPecas)
local C = require(script.Parent.MercadoMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local P = require(script.Parent.PrefeituraPecas)
local Pier = require(script.Parent.Pier)
local Q = require(script.Parent.MansaoPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local TABUA = Mat.boardwalk
local em = P.em

local Loja = {}

Loja.LARGURA = 44
Loja.FUNDO = 34

local X, Z0, Z1, ALTO = 20.5, 6, 32, 11.6
local PISO = 0.3
local AZUL = World.azul:Lerp(World.ciano, 0.5):Lerp(World.quartzo, 0.12)
local INTERNA = B.CLARA

function Loja.planta(): any
	return { construir = Loja.construir, semChao = true, chao = Enum.Material.Sand, altura = Pier.ALTURA }
end

-- Ripas deitadas por fora da parede (tábuas sobrepostas).
local function tabuas(o: Kit.Obra, eixo: string, pos: number, lado: number, a: number, b: number, vaos: { Kit.Vao })
	for y = 1.4, ALTO - 0.6, 1.4 do
		for _, r in Kit.recortar(a, b, y, y + 0.12, vaos) do
			local z0, z1 = P.lados(lado, 0.5, 0.62)
			if eixo == "x" then
				o:enfeite("Tabua", r[1], r[2], r[3], r[4], pos + z0, pos + z1, AZUL:Lerp(World.preto, 0.25))
			else
				o:enfeite("Tabua", pos + z0, pos + z1, r[3], r[4], r[1], r[2], AZUL:Lerp(World.preto, 0.25))
			end
		end
	end
end

local function casca(o: Kit.Obra)
	o:caixa("Piso", -X - 0.5, X + 0.5, -0.6, PISO, Z0 - 0.5, Z1 + 0.5, B.DEQUE, TABUA)
	o:caixa("Degrau", -5, 5, -0.6, 0.15, Z0 - 2.4, Z0 - 0.5, B.VIGA)
	local porta: Kit.Vao = { -3.4, 3.4, PISO, 8.8 }
	local frente: { Kit.Vao } = { porta, { -17, -7, 3, 8.8 }, { 7, 17, 3, 8.8 } }
	local lados: { Kit.Vao } = { { 13, 25, 4, 8.8 } }
	o:parede("x", Z0, -X - 0.5, X + 0.5, PISO, ALTO, 1, AZUL, frente, INTERNA)
	o:parede("x", Z1, -X - 0.5, X + 0.5, PISO, ALTO, 1, INTERNA, {}, AZUL)
	o:parede("z", -X, Z0 + 0.5, Z1 - 0.5, PISO, ALTO, 1, AZUL, lados, INTERNA)
	o:parede("z", X, Z0 + 0.5, Z1 - 0.5, PISO, ALTO, 1, INTERNA, lados, AZUL)
	tabuas(o, "x", Z0, -1, -X - 0.5, X + 0.5, frente)
	tabuas(o, "x", Z1, 1, -X - 0.5, X + 0.5, {})
	tabuas(o, "z", -X, -1, Z0, Z1, lados)
	tabuas(o, "z", X, 1, Z0, Z1, lados)
	o:portaNoVao("x", Z0, porta, B.BRANCO, B.BRANCO, true)
	for i = 2, 3 do
		o:janela("x", Z0, frente[i], B.BRANCO, B.BRANCO)
	end
	for _, x in { -X, X } do
		o:janela("z", x, lados[1], B.BRANCO, B.BRANCO)
	end
	for _, x in { -X - 0.5, X - 0.1 } do
		for _, z in { Z0 - 0.7, Z1 + 0.1 } do
			o:caixa("Quina", x, x + 0.6, PISO, ALTO, z, z + 0.6, B.BRANCO)
		end
	end
	B.duasAguas(o, { -X - 0.5, X + 0.5, Z0 - 0.5, Z1 + 0.5 }, ALTO, 7, 1.8, World.cinza, AZUL)
	for _, x in { -13, 0, 13 } do
		o:enfeite("Tesoura", x - 0.3, x + 0.3, ALTO - 0.4, ALTO + 0.2, Z0, Z1, B.VIGA)
	end
	o:letreiro("ARTIGOS DE PESCA", 0, 10.4, Z0 - 0.62, 22, 1.9, B.CLARA, AZUL:Lerp(World.preto, 0.35))
	-- anzol e peixe de madeira na cumeeira da frente
	local a = em(o, 0, ALTO + 4.4, Z0 - 2.3)
	a:enfeite("PeixeDeMadeira", -3, 2, -0.9, 0.9, -0.2, 0.2, World.laranja)
	a:enfeite("PeixeDeMadeira", 2, 3.4, -1.4, 1.4, -0.2, 0.2, World.laranja:Lerp(World.preto, 0.15))
	a:enfeite("Olho", -2.3, -1.8, 0.1, 0.6, -0.26, -0.2, World.preto)
	a:enfeite("Suporte", -0.2, 0.2, -3.6, -0.9, -0.1, 0.4, B.VIGA)
	for _, x in { -5.4, 5.4 } do
		Q.arandela(em(o, x, 0, Z0 - 0.5))
	end
end

-- Parede de varas, com os cabos embaixo (parede em +Z).
local function varas(o: Kit.Obra, largura: number, n: number)
	local m = largura / 2
	for _, y in { 2.4, 7 } do
		o:caixa("Suporte", -m, m, y, y + 0.35, -0.5, 0, B.VIGA)
	end
	for i = 0, n - 1 do
		local x = -m + (i + 0.5) * largura / n
		local cor = B.VIVAS[i % #B.VIVAS + 1]
		o:enfeite("Vara", x - 0.09, x + 0.09, 1, 10.4 - i % 3 * 0.6, -0.75, -0.57, World.preto)
		o:enfeite("Cabo", x - 0.16, x + 0.16, 1, 2.8, -0.82, -0.5, cor)
		o:enfeite("Molinete", x - 0.3, x + 0.3, 3, 3.6, -1.15, -0.75, World.cinzaClaro)
	end
end

-- Estante baixa de caixas de pesca, iscas e boias, dos dois lados.
local function ilha(o: Kit.Obra, tom: number)
	o:caixa("Estante", -4.4, 4.4, 0, 0.5, -1.7, 1.7, B.VIGA)
	o:caixa("Estante", -4.4, 4.4, 0.5, 5, -0.15, 0.15, B.VIGA)
	for _, s in { -1, 1 } do
		for i, y in { 0.5, 2.6 } do
			local a, b = P.lados(s, 0.15, 1.6)
			if i == 2 then
				o:caixa("Prateleira", -4.4, 4.4, y - 0.2, y, a, b, B.VIGA)
			end
			for k = 0, 3 do
				local x = -3.3 + k * 2.2
				local cor = B.VIVAS[(k + i * 3 + tom + s) % #B.VIVAS + 1]
				local z0, z1 = P.lados(s, 0.4, 1.4)
				if i == 1 then
					o:enfeite("CaixaDePesca", x - 0.85, x + 0.85, y, y + 1.1, z0, z1, cor)
					o:enfeite("Alca", x - 0.4, x + 0.4, y + 1.1, y + 1.35, s * 0.9 - 0.1, s * 0.9 + 0.1, World.preto)
				else
					o:enfeite("Isca", x - 0.7, x - 0.1, y, y + 1.2, z0, z1, cor)
					o:enfeite("Isca", x + 0.1, x + 0.7, y, y + 0.9, z0, z1, B.BRANCO)
				end
			end
		end
	end
end

local function dentro(o: Kit.Obra)
	-- balcão no fundo, com a balança e o quadro de peixes
	local b = em(o, 7, PISO, Z1 - 6.4)
	b:caixa("Balcao", -8, 8, 0, 3.2, -1, 1, AZUL)
	for i = 0, 7 do
		b:enfeite("Ripa", -7.8 + i * 2, -6 + i * 2, 0.4, 3, -1.12, -1, if i % 2 == 0 then B.CLARA else AZUL)
	end
	b:caixa("Tampo", -8.4, 8.4, 3.2, 3.55, -1.4, 1.2, B.VIGA)
	b:enfeite("Caixa", 4.4, 6.2, 3.55, 4.9, -0.6, 0.7, World.preto)
	b:enfeite("Tela", 4.6, 6, 3.9, 4.8, 0.7, 0.76, World.ciano, Mat.light)
	b:enfeite("Balanca", -5.6, -3.4, 3.55, 4, -0.8, 0.8, World.cinzaClaro)
	b:enfeite("Balanca", -5.8, -3.2, 4.4, 4.55, -1, 1, World.branco)
	b:enfeite("Peixe", -5.4, -3.8, 4.55, 5, -0.3, 0.3, World.azulClaro:Lerp(World.cinzaClaro, 0.5))
	b:ponto("loja_de_pesca", 3, 3, -3.4, 180)
	b:ponto("venda_de_peixe", -4.6, 3, -3.4, 180)
	-- troféus na parede
	for i, x in { -6, 0, 6 } do
		local t = em(o, 7 + x, PISO + 7.4, Z1 - 0.5)
		local cor = ({ World.azulClaro, World.laranja, World.lima })[i]:Lerp(World.cinza, 0.25)
		t:enfeite("Placa", -2.4, 2.4, -1.1, 1.1, -0.25, 0, B.VIGA)
		t:enfeite("Trofeu", -1.7, 1.1, -0.55, 0.55, -0.85, -0.25, cor)
		t:enfeite("Trofeu", 1.1, 2, -0.9, 0.9, -0.7, -0.4, cor)
	end
	-- varas na parede oeste do fundo, botas e coletes no leste
	varas(em(o, -11, PISO, Z1 - 0.5), 16, 12)
	varas(em(o, -X + 0.5, PISO, 9.6, -90), 5, 4)
	local r = em(o, X - 0.5, PISO, 28.6, 90)
	for i = 0, 2 do
		local cor = if i == 1 then World.amarelo else World.laranja
		r:enfeite("Colete", -2.6 + i * 2, -1.2 + i * 2, 4.6, 7.4, -0.8, -0.1, cor)
		r:enfeite("Colete", -2.6 + i * 2, -1.2 + i * 2, 5.6, 6, -0.86, -0.8, B.BRANCO)
		r:enfeite("Bota", -2.5 + i * 2, -1.6 + i * 2, 0, 2.2, -1.2, -0.3, World.verde)
		r:enfeite("Bota", -2.5 + i * 2, -1.6 + i * 2, 0, 0.7, -1.9, -1.2, World.verde)
	end
	ilha(em(o, -11, PISO, 15), 0)
	ilha(em(o, -11, PISO, 22), 3)
	C.freezer(em(o, 16.6, PISO, 15), 7)
	-- baldes de minhoca e o caiaque pendurado
	for i = 0, 2 do
		o:coluna("Balde", 6 + i * 2, Z0 + 2.2, PISO, PISO + 1.5, 1.5, B.VIVAS[i + 2])
	end
	B.caiaque(em(o, 4, ALTO + 1.2, 18, 90), World.vermelho)
	for _, x in { -11, 1, 13 } do
		o:luminaria(x, ALTO - 0.4, 18, 1.8, 1.8, 24, 0.42)
	end
end

function Loja.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -Loja.FUNDO / 2))
	casca(o:grupo("Casca"))
	dentro(o:grupo("Interior"))
	-- do lado de fora: banco, barris com varas e redes secando
	M.jardineira(em(o, -13, 0, 2.6), 2.6, 4, 3)
	for _, x in { 10, 12.4 } do
		o:coluna("Barril", x, 2.6, 0, 3, 2.2, B.VIGA)
	end
	o:barra("Vara", Vector3.new(10, 2.8, 2.6), Vector3.new(11, 9, 3.6), 0.14, 0.14, World.preto)
	o:barra("Vara", Vector3.new(12.4, 2.8, 2.6), Vector3.new(13.6, 8.4, 3.2), 0.14, 0.14, World.vermelho)
end

function Loja.alvos(): { [string]: Vector3 }
	return {
		entrada = Vector3.new(0, PISO, 10),
		balcao = Vector3.new(8, PISO, 22),
		varas = Vector3.new(-11, PISO, 29),
		freezer = Vector3.new(12, PISO, 15),
	}
end

return Loja
