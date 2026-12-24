--!strict
-- Madeireira (VOX-26): a serraria aberta de madeira, com duas linhas de serra, a cabana de toras
-- onde se vende a madeira e o pátio de toras. Fica no fim da estrada, dentro da floresta de corte.
--
-- Coordenadas: z = 0 na beira do lote (a estrada em -Z), +z para o morro; x = 0 no meio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local G = require(script.Parent.MontanhaPecas)
local Kit = require(script.Parent.Kit)
local MataPecas = require(script.Parent.MataPecas)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Q = require(script.Parent.EmpresaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local LENHO = Enum.Material.Wood
local TABUA = Enum.Material.WoodPlanks
local em = P.em

local Ma = {}

Ma.FUNDO = 62
Ma.GALPAO = { -12, 40, 20, 56 } -- x0, x1, z0, z1
Ma.CABANA = { -52, -24, 24, 50 }
Ma.SERRAS = { 30, 46 } -- z de cada linha
Ma.LAMINA = 14 -- x da serra
Ma.ALTO = 15

local TELHA = World.verde:Lerp(World.cinza, 0.45) -- chapa verde-escura
local PISO = 0.5

-- Água do telhado: placa inclinada entre a cumeeira e o beiral, ao longo de x.
local function agua(o: Kit.Obra, x0: number, x1: number, zc: number, yc: number, zb: number, yb: number, cor: Color3)
	local a, b = o.cf * Vector3.new((x0 + x1) / 2, yc, zc), o.cf * Vector3.new((x0 + x1) / 2, yb, zb)
	Pecas.viga(o.pai, "Telhado", a, b, x1 - x0, 0.6, cor, Style.Material.built, true)
	-- as ondas da chapa
	local n = math.floor((x1 - x0) / 4)
	for i = 0, n do
		local x = x0 + 0.3 + i * (x1 - x0 - 0.6) / n
		local p, q = o.cf * Vector3.new(x, yc + 0.34, zc), o.cf * Vector3.new(x, yb + 0.34, zb)
		Pecas.viga(o.pai, "Nervura", p, q, 0.3, 0.25, cor:Lerp(World.preto, 0.2), Style.Material.built, false)
	end
end

---------------------------------------------------------------------------------------------
-- Serraria

-- Uma linha de serra ao longo de x: o carro com a tora, a lâmina e a mesa de roletes por onde
-- saem as tábuas.
local function linha(o: Kit.Obra, numero: number, s: Random)
	local g = o:grupo("LinhaDeSerra")
	local x0, x1, lx = Ma.GALPAO[1] + 2, Ma.GALPAO[2] - 3, Ma.LAMINA
	-- trilhos do carro
	for _, z in { -1.3, 1.3 } do
		g:enfeite("Trilho", x0, lx + 6, 0, 0.3, z - 0.15, z + 0.15, G.TRILHO)
	end
	local c = em(g, 1, 0, 0)
	for _, x in { -7, 0, 7 } do
		G.tubo(
			c,
			"Roda",
			Vector3.new(x, 0.8, -1.7),
			Vector3.new(x, 0.8, 1.7),
			1,
			World.preto,
			Style.Material.built,
			false
		)
	end
	c:caixa("Carro", -9, 9, 1.1, 1.7, -1.8, 1.8, G.FERRO)
	for _, x in { -7, 0, 7 } do
		c:caixa("Garra", x - 0.3, x + 0.3, 1.7, 4.6, 1.5, 2, World.amarelo)
		c:caixa("Garra", x - 0.3, x + 0.3, 1.7, 2.1, -1.4, 1.6, World.amarelo)
	end
	G.tora(em(c, 0, 2.1, -0.2), 20, 2.7)
	-- a serra: caixa do motor, lâmina com dentes e a proteção
	local l = em(g, lx, 0, 0)
	l:caixa("Bancada", -2.6, 2.6, 0, 2, -4.6, -2.2, G.FERRO)
	l:caixa("Motor", -1.6, 1.6, 2, 4.2, -5.4, -3, World.verde)
	l:enfeite("Faixa", -1.65, 1.65, 3.6, 3.9, -5.45, -2.95, World.amarelo)
	local eixo = Vector3.new(0, 3, 0)
	G.tubo(
		l,
		"Eixo",
		eixo + Vector3.new(0, 0, -3),
		eixo + Vector3.new(0, 0, -1.6),
		0.6,
		World.preto,
		Style.Material.built,
		false
	)
	G.tubo(
		l,
		"Lamina",
		eixo + Vector3.new(0, 0, -1.95),
		eixo + Vector3.new(0, 0, -1.8),
		6.4,
		World.quartzo:Lerp(World.cinzaClaro, 0.3),
		Enum.Material.Metal,
		true
	)
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		local d =
			l:em(CFrame.new(0, 3, -1.87) * CFrame.Angles(0, 0, a) * CFrame.new(3.2, 0, 0) * CFrame.Angles(0, 0, 0.6))
		d:enfeite("Dente", -0.3, 0.3, -0.25, 0.25, -0.07, 0.07, World.quartzo, Enum.Material.Metal)
	end
	l:caixa("Protecao", -2.2, 2.2, 6.2, 6.8, -2.6, -1.2, World.vermelho)
	l:caixa("Protecao", -2.6, -2.1, 4.8, 6.5, -2.6, -1.2, World.vermelho)
	-- comando
	local p = em(l, 0, 0, -6.9)
	p:caixa("Comando", -0.8, 0.8, 0, 3.4, -0.4, 0.4, World.cinza)
	p:enfeite("Botao", -0.5, -0.1, 3.4, 3.6, -0.2, 0.2, World.lima)
	p:enfeite("Botao", 0.1, 0.5, 3.4, 3.6, -0.2, 0.2, World.vermelho)
	-- roletes da saída, com tábuas
	for x = lx + 8, x1, 2.4 do
		G.tubo(
			g,
			"Rolete",
			Vector3.new(x, 2.4, -1.8),
			Vector3.new(x, 2.4, 1.8),
			0.6,
			World.cinzaClaro,
			Style.Material.built,
			false
		)
	end
	for _, z in { -2, 2 } do
		g:caixa("Mesa", lx + 7, x1, 2, 2.6, z - 0.2, z + 0.2, G.FERRO)
		for _, x in { lx + 8, (lx + 7 + x1) / 2, x1 - 1 } do
			g:caixa("Pe", x - 0.25, x + 0.25, 0, 2, z - 0.25, z + 0.25, G.FERRO)
		end
	end
	for i = 0, 2 do
		local z = -1.2 + i * 1.2
		local d = s:NextNumber(-1, 1)
		g:enfeite("Tabua", lx + 10 + d, x1 - 2 + d, 2.7, 3.1, z - 0.5, z + 0.5, G.CORTE, TABUA)
	end
	-- serragem
	for _ = 1, 3 do
		local r = s:NextNumber(1.4, 2.6)
		g:disco(
			"Serragem",
			lx + s:NextNumber(-3, 5),
			0.02 + s:NextNumber(0, 0.1),
			s:NextNumber(-3.5, 3),
			r * 2,
			0.2,
			World.betula
		)
	end
	g:ponto("serra", lx, 3, -8.8, 180):SetAttribute("numero", numero)
end

local function serraria(o: Kit.Obra, s: Random)
	local g = o:grupo("Serraria")
	local x0, x1, z0, z1 = Ma.GALPAO[1], Ma.GALPAO[2], Ma.GALPAO[3], Ma.GALPAO[4]
	local zc, alto = (z0 + z1) / 2, Ma.ALTO
	g:caixa("Piso", x0 - 1, x1 + 1, -1.5, PISO, z0 - 1, z1 + 1, G.TORA, TABUA)
	g:caixa("Degrau", x0 - 1, x1 + 1, -1.5, PISO / 2, z0 - 2.4, z0 - 1, G.ESCURA, TABUA)
	-- pilares de tora, vigas e tesouras
	for _, x in { x0, x0 + 17.3, x0 + 34.6, x1 } do
		for _, z in { z0, z1 } do
			local t = g:coluna("Pilar", x, z, -1, alto, 1.7, G.CASCA)
			t.Material = LENHO
		end
		g:caixa("Tirante", x - 0.5, x + 0.5, alto - 1.1, alto - 0.1, z0 - 0.6, z1 + 0.6, G.ESCURA, LENHO)
		g:caixa("Pendural", x - 0.4, x + 0.4, alto, alto + 8, zc - 0.4, zc + 0.4, G.ESCURA, LENHO)
		for _, l in { -1, 1 } do
			local a, b = Vector3.new(x, alto + 7.4, zc), Vector3.new(x, alto - 1.1, zc + l * (zc - z0 + 1.4))
			G.viga(g, "Perna", a, b, 0.8, 0.8, G.ESCURA, LENHO)
			local c, d = Vector3.new(x, alto + 0.2, zc + l * 1), Vector3.new(x, alto + 4, zc + l * 8)
			G.viga(g, "Escora", c, d, 0.5, 0.5, G.TORA, LENHO)
			G.viga(
				g,
				"MaoFrancesa",
				Vector3.new(x, alto - 4, if l < 0 then z0 else z1),
				Vector3.new(x, alto - 0.6, (if l < 0 then z0 else z1) - l * 3.4),
				0.6,
				0.6,
				G.ESCURA,
				LENHO
			)
		end
	end
	for _, z in { z0, z1 } do
		g:caixa("Frechal", x0 - 1, x1 + 1, alto - 1.1, alto - 0.1, z - 0.5, z + 0.5, G.ESCURA, LENHO)
	end
	agua(g, x0 - 3, x1 + 3, zc, alto + 8.6, z0 - 4, alto - 1.6, TELHA)
	agua(g, x0 - 3, x1 + 3, zc, alto + 8.6, z1 + 4, alto - 1.6, TELHA)
	g:caixa("Cumeeira", x0 - 3.2, x1 + 3.2, alto + 8.4, alto + 9.1, zc - 0.8, zc + 0.8, TELHA)
	-- parede dos fundos e meia parede dos lados
	g:caixa("Parede", x0, x1, PISO, alto - 1, z1 + 0.9, z1 + 1.3, G.TORA, TABUA)
	g:caixa("Parede", x0 - 1.3, x0 - 0.9, PISO, 4, z0 + 14, z1 + 1, G.TORA, TABUA)
	-- letreiro na ponta do beiral
	g:letreiroGrande("MADEIREIRA", 14, alto - 1.8, z0 - 4.4, 26, 3.6, G.ESCURA, World.quartzo)
	local f = em(g, 0, PISO, 0)
	for i, z in Ma.SERRAS do
		linha(em(f, 0, 0, z), i, s)
	end
	for _, x in { -2, 14, 30 } do
		for _, z in Ma.SERRAS do
			g:luminaria(x, alto - 2.4, z, 5, 1, 26, 0.34)
			g:enfeite("Cabo", x - 0.05, x + 0.05, alto - 2.4, alto + 3, z - 0.05, z + 0.05, World.preto)
		end
	end
	-- ferramentas na parede dos fundos
	local b = em(g, 24, PISO, z1 + 0.8)
	Q.bancada(b, 12, World.verde)
	local m = em(g, -4, PISO, z1 + 0.9)
	m:enfeite("Painel", -5, 5, 3.6, 8.4, -0.2, 0, G.ESCURA, TABUA)
	for i = -2, 2 do
		local x = i * 1.8
		m:enfeite("Cabo", x - 0.13, x + 0.13, 3.9, 7.4, -0.45, -0.2, G.CORTE, LENHO)
		m:enfeite("Machado", x - 0.2, x + 0.8, 6.8, 7.8, -0.5, -0.25, World.cinzaClaro, Enum.Material.Metal)
	end
end

---------------------------------------------------------------------------------------------
-- Cabana de venda

local function cabana(o: Kit.Obra)
	local g = o:grupo("Cabana")
	local x0, x1, z0, z1 = Ma.CABANA[1], Ma.CABANA[2], Ma.CABANA[3], Ma.CABANA[4]
	local xc, zc, alto = (x0 + x1) / 2, (z0 + z1) / 2, 11
	local CLARA = World.betula:Lerp(World.quartzo, 0.35)
	g:caixa("Piso", x0 - 1, x1 + 1, -1.5, PISO, z0 - 7, z1 + 1, G.TORA, TABUA)
	g:caixa("Degrau", xc - 5, xc + 5, -1.5, PISO / 2, z0 - 8.4, z0 - 7, G.ESCURA, TABUA)
	local porta = { xc - 3, xc + 3, PISO, 9 }
	local j1, j2 = { x0 + 2.6, x0 + 8.6, 3.6, 8 }, { x1 - 8.6, x1 - 2.6, 3.6, 8 }
	local lado = { zc - 3.5, zc + 3.5, 3.6, 8 }
	g:parede("x", z0, x0, x1, PISO, alto, 0.8, G.CASCA, { porta, j1, j2 }, CLARA)
	g:parede("x", z1, x0, x1, PISO, alto, 0.8, CLARA, nil, G.CASCA)
	g:parede("z", x0, z0, z1, PISO, alto, 0.8, G.CASCA, { lado }, CLARA)
	g:parede("z", x1, z0, z1, PISO, alto, 0.8, CLARA, { lado }, G.CASCA)
	for _, j in { j1, j2 } do
		g:janela("x", z0, j, G.ESCURA, G.ESCURA)
	end
	for _, x in { x0, x1 } do
		g:janela("z", x, lado, G.ESCURA, G.ESCURA)
	end
	g:portaNoVao("x", z0, porta, G.ESCURA, G.ESCURA)
	-- toras à vista por fora, com as pontas cruzadas nos cantos
	local d = 1.3
	for i = 0, 7 do
		local y = PISO + d / 2 + i * d
		local function fileira(a: Vector3, b: Vector3, vaos: { Kit.Vao })
			local eixo = if math.abs(b.X - a.X) > 1 then "x" else "z"
			local p, q = if eixo == "x" then a.X else a.Z, if eixo == "x" then b.X else b.Z
			local cortes = { p }
			for _, v in vaos do
				if y > v[3] - 0.5 and y < v[4] + 0.5 then
					table.insert(cortes, v[1] - 0.5)
					table.insert(cortes, v[2] + 0.5)
				end
			end
			table.insert(cortes, q)
			for k = 1, #cortes, 2 do
				local u, w = cortes[k], cortes[k + 1]
				local m, n
				if eixo == "x" then
					m, n = Vector3.new(u, y, a.Z), Vector3.new(w, y, a.Z)
				else
					m, n = Vector3.new(a.X, y, u), Vector3.new(a.X, y, w)
				end
				G.tubo(
					g,
					"ToraDaParede",
					m,
					n,
					d,
					if i % 2 == 0 then G.TORA else G.TORA:Lerp(G.CASCA, 0.35),
					LENHO,
					false
				)
			end
		end
		fileira(Vector3.new(x0 - 1.6, 0, z0 - 0.3), Vector3.new(x1 + 1.6, 0, z0 - 0.3), { j1, porta, j2 })
		fileira(Vector3.new(x0 - 1.6, 0, z1 + 0.3), Vector3.new(x1 + 1.6, 0, z1 + 0.3), {})
		fileira(Vector3.new(x0 - 0.3, 0, z0 - 1.6), Vector3.new(x0 - 0.3, 0, z1 + 1.6), { lado })
		fileira(Vector3.new(x1 + 0.3, 0, z0 - 1.6), Vector3.new(x1 + 0.3, 0, z1 + 1.6), { lado })
	end
	-- telhado, com a varanda na frente
	local cume = alto + 8
	agua(g, x0 - 3, x1 + 3, zc, cume, z0 - 9, alto - 1.6, TELHA)
	agua(g, x0 - 3, x1 + 3, zc, cume, z1 + 3.4, alto + 1.2, TELHA)
	g:caixa("Cumeeira", x0 - 3.2, x1 + 3.2, cume - 0.2, cume + 0.5, zc - 0.7, zc + 0.7, TELHA)
	g:caixa("Forro", x0, x1, alto, alto + 0.3, z0, z1, CLARA)
	for _, x in { x0, x1 } do
		-- empena de tábuas, em degraus que somem atrás do telhado
		for i = 0, 5 do
			local y0 = alto + i * 1.15
			local f = 1 - i / 6.4
			local a, b = zc - (zc - z0) * f, zc + (z1 - zc) * f
			g:caixa("Empena", x - 0.35, x + 0.35, y0, y0 + 1.15, a, b, G.TORA, TABUA)
		end
	end
	for _, x in { x0 + 0.4, xc - 5, xc + 5, x1 - 0.4 } do
		local t = g:coluna("Pilar", x, z0 - 6.4, PISO, alto - 1, 1.1, G.CASCA)
		t.Material = LENHO
	end
	g:caixa("Frechal", x0 - 1, x1 + 1, alto - 1.2, alto - 0.4, z0 - 6.8, z0 - 6, G.ESCURA, LENHO)
	for _, q in { { x0 + 0.4, xc - 5 }, { xc + 5, x1 - 0.4 } } do
		for _, y in { 2, 3.4 } do
			g:caixa("Guarda", q[1], q[2], y, y + 0.35, z0 - 6.6, z0 - 6.2, G.ESCURA, LENHO)
		end
	end
	for _, x in { xc - 8.4, xc + 8.4 } do
		G.lampiao(em(g, x, alto - 0.8, z0 - 4), 18, 0.5)
		local b = g:caixa("Banco", x - 2.6, x + 2.6, 2, 2.4, z0 - 3, z0 - 1.4, G.TORA, LENHO)
		b:AddTag("Assento")
		for _, k in { -2, 2 } do
			g:caixa("Pe", x + k - 0.3, x + k + 0.3, PISO, 2, z0 - 2.9, z0 - 1.5, G.ESCURA, LENHO)
		end
	end
	-- balcão com dois guichês
	local zb = z0 + 14
	g:caixa("Balcao", x0 + 5, x1 - 5, PISO, 3.7, zb, zb + 2.2, G.CASCA, TABUA)
	g:caixa("Tampo", x0 + 4.6, x1 - 4.6, 3.7, 4.1, zb - 0.4, zb + 2.6, G.CORTE, LENHO)
	for i, x in { xc - 5, xc + 5 } do
		g:caixa("Caixa", x + 1.6, x + 3.2, 4.1, 5.2, zb + 0.6, zb + 2, World.cinza)
		g:ponto("venda_tora", x, 3, zb - 2.6, 0):SetAttribute("numero", i)
	end
	for i = 0, 2 do -- rodelas de amostra no balcão
		local r = g:coluna("Rodela", xc - 1 + i * 1.1, zb + 1, 4.1 + i * 0.05, 4.4 + i * 0.05, 1.2, G.CORTE, false)
		r.Material = LENHO
	end
	-- fundos: machados, motosserras e o quadro de preços
	local f = em(g, xc, PISO, z1 - 0.4)
	f:letreiro("COMPRA DE MADEIRA", 0, 9, 0, 14, 1.6, G.ESCURA, World.quartzo)
	f:enfeite("Painel", -9, 9, 2.6, 7.6, -0.2, 0, G.ESCURA, TABUA)
	for i = 0, 5 do
		local x = -7.8 + i * 1.3
		f:enfeite("Cabo", x - 0.13, x + 0.13, 3, 6.6, -0.45, -0.2, G.CORTE, LENHO)
		f:enfeite("Machado", x - 0.2, x + 0.7, 6, 7, -0.5, -0.25, World.cinzaClaro, Enum.Material.Metal)
	end
	for i = 0, 1 do
		local y = 3.4 + i * 2.2
		f:caixa("Prateleira", 1, 8.6, y - 0.3, y, -1.4, -0.2, G.TORA, LENHO)
		for k = 0, 1 do
			local x = 2.8 + k * 3.8
			f:enfeite("Motosserra", x - 1, x + 0.4, y, y + 0.9, -1.2, -0.4, World.laranja)
			f:enfeite("Sabre", x + 0.4, x + 2, y + 0.2, y + 0.55, -0.9, -0.7, World.cinzaClaro, Enum.Material.Metal)
		end
	end
	-- fogão a lenha, com a chaminé
	local e = em(g, x1 - 3, PISO, z1 - 3.4)
	e:caixa("Fogao", -1.8, 1.8, 0.6, 4, -1.6, 1.6, World.preto)
	for _, x in { -1.4, 1.4 } do
		e:caixa("Pe", x - 0.25, x + 0.25, 0, 0.6, -1.2, 1.2, World.preto)
	end
	e:enfeite("Fogo", -0.9, 0.9, 1.4, 2.8, -1.68, -1.6, World.laranja, Style.Material.light)
	e:coluna("Chamine", 0, 0.4, 4, cume + 1.4, 1.1, World.cinza)
	for _, z in { z0 + 6, z0 + 20 } do
		for _, x in { xc - 7, xc + 7 } do
			g:luminaria(x, alto, z, 3, 1.4, 24, 0.34)
		end
	end
	Moveis.tapete(em(g, xc, PISO, z0 + 6), 10, 6, World.verde)
end

---------------------------------------------------------------------------------------------
-- Pátio

local function patio(o: Kit.Obra, s: Random)
	local g = o:grupo("Patio")
	G.pilha(em(g, 50, 0, 50, 90), 20, 4, 2.5, s)
	G.pilha(em(g, 50, 0, 27, 90), 18, 3, 2.7, s)
	G.pilha(em(g, -17.6, 0, 47, 90), 16, 3, 2.2, s)
	G.tabuas(em(g, 31, 0, 13), 14, 4.4, 4)
	G.tabuas(em(g, 46, 0, 12), 12, 4.4, 3)
	G.tabuas(em(g, 46, 2.85, 12), 11, 4, 2)
	Q.empilhadeira(em(g, 18, 0, 11, 80), World.amarelo)
	-- toco com o machado, tocos e lenha rachada
	local t = em(g, -19, 0, 14)
	t:coluna("Toco", 0, 0, -0.5, 2, 2.6, G.CASCA)
	t:coluna("Corte", 0, 0, 2, 2.05, 2.2, G.CORTE, false)
	G.viga(t, "Cabo", Vector3.new(0.1, 2.6, 0), Vector3.new(1.8, 5, 0.3), 0.24, 0.24, G.CORTE, LENHO)
	t:em(CFrame.new(0, 2.4, 0) * CFrame.Angles(0, 0, 0.6))
		:enfeite("Machado", -0.7, 0.6, -0.2, 0.9, -0.12, 0.12, World.cinzaClaro, Enum.Material.Metal)
	for i = 1, 9 do
		local x, z = s:NextNumber(-4.4, 4.4), s:NextNumber(-3.4, 3.4)
		if math.abs(x) + math.abs(z) > 2.4 then
			local r = 0.35
			t:em(CFrame.new(x, r, z) * CFrame.Angles(0, i, 0)):enfeite("Lenha", -1, 1, -r, r, -r, r, G.CORTE, LENHO)
		end
	end
	for _, q in { { -56, 12 }, { -21, 57 }, { 56, 4 } } do
		MataPecas.toco(em(g, q[1], 0, q[2]), 2.2, s)
	end
	G.refletor(em(g, 7, 0, 5, 20), 34, 0.9)
	G.refletor(em(g, 40, 0, 4, -20), 34, 0.9)
	for i = 0, 1 do
		g:ponto("entrega_de_mercadoria", 24 + i * 16, 3, 5, 0):SetAttribute("numero", i + 1)
	end
	-- luzes da frente da serraria
	local noite = g:grupo("LuzDaFrente")
	for _, x in { 0, 28 } do
		local l = noite:enfeite("Lampada", x - 1.4, x + 1.4, Ma.ALTO - 2.6, Ma.ALTO - 2.3, 17.4, 18, World.quartzo)
		PatioPecas.luz(l, 30, 0.6)
	end
	PatioPecas.noite(noite)
end

function Ma.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -Ma.FUNDO / 2))
	local s = Random.new(2611)
	serraria(o, s)
	cabana(o)
	patio(o, s)
end

function Ma.alvos(): { [string]: Vector3 }
	return {
		cabana = Vector3.new(-38, PISO, 34),
		atras_do_balcao = Vector3.new(-38, PISO, 45),
		serra_1 = Vector3.new(Ma.LAMINA, PISO, Ma.SERRAS[1] - 9),
		serra_2 = Vector3.new(Ma.LAMINA, PISO, Ma.SERRAS[2] - 9),
		patio = Vector3.new(8, 0, 10),
	}
end

function Ma.planta(): { [string]: any }
	return { construir = Ma.construir, semChao = true, chao = Enum.Material.Ground }
end

return Ma
