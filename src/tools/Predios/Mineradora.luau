--!strict
-- Mineradora (VOX-26): galpão industrial de tijolo e chapa ao lado das Minas. À esquerda, a sala
-- de venda com a balança e o balcão; à direita, a fundição: seis fornalhas na parede dos fundos,
-- cada uma com a bica e a mesa de moldes, e o estoque de barras. Do lado de fora, o silo com a
-- esteira que sobe até o telhado e o pátio dos caminhões.
--
-- Coordenadas: z = 0 na beira do lote (a estrada em -Z), +z para o morro; x = 0 no meio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local E = require(script.Parent.EmpresaCasco)
local G = require(script.Parent.MontanhaPecas)
local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local L = require(script.Parent.LixoPecas)
local M = require(script.Parent.HotelMoveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Q = require(script.Parent.EmpresaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em

local Mi = {}

Mi.FUNDO = 68
Mi.X0, Mi.X1 = -54, 44
Mi.Z0, Mi.Z1 = 20, 63
Mi.ALTO = 20
Mi.DIVISA = -21 -- parede entre a venda e a fundição
-- a estrada sobe na frente do pátio: { x, altura da pista em relação ao pátio }
Mi.PISTA = { { -52, -0.52 }, { -40, -0.5 }, { -24, -0.41 }, { -8, -0.21 }, { 8, 0.27 }, { 24, 0.81 }, { 34, 1.36 } }
Mi.FORNOS = { -11, -1, 9, 19, 29, 39 }

local PISO = E.PISO
local X0, X1, Z0, Z1, ALTO, DIV = Mi.X0, Mi.X1, Mi.Z0, Mi.Z1, Mi.ALTO, Mi.DIVISA
local MEIO = 8 -- altura do tijolo; daí para cima, chapa
local TIJOLO = World.tijolo:Lerp(World.marrom, 0.35)
local CHAPA = World.cinza:Lerp(World.cinzaClaro, 0.2)
local PRETO = World.preto:Lerp(World.cinza, 0.5)
local CLARO = World.pedra:Lerp(World.branco, 0.35)
local BRASA = World.laranja
local PORTAO = PISO + 13
local PORTOES = { { -2, 7 }, { 26, 7 } } -- meio e meia largura

---------------------------------------------------------------------------------------------
-- Casco

local function casco(o: Kit.Obra)
	local porta = { -41, -35, PISO, 9 }
	local v1, v2 = { -51, -43.4, 3, 9 }, { -32.6, -24, 3, 9 }
	local frente: { Kit.Vao } = { porta, v1, v2 }
	for _, q in PORTOES do
		table.insert(frente, { q[1] - q[2], q[1] + q[2], PISO, PORTAO })
	end
	local alta = { 9, 15, 11, 17 }
	table.insert(frente, alta)
	local esq: { Kit.Vao } = { { 27, 37, 3.4, 9 }, { 44, 54, 11, 16 } }
	local lateral = { 27, 33, PISO, 9.4 } -- da fundição para o silo
	local dir: { Kit.Vao } = { lateral, { 40, 54, 11, 16 } }
	for _, q in { { PISO, MEIO, TIJOLO }, { MEIO, ALTO, CHAPA } } do
		local a, b, cor = q[1] :: number, q[2] :: number, q[3] :: Color3
		o:parede("x", Z0 + 0.5, X0, X1, a, b, 1, cor, frente, CLARO)
		o:parede("x", Z1 - 0.5, X0, X1, a, b, 1, CLARO, nil, cor)
		o:parede("z", X0 + 0.5, Z0 + 1, Z1 - 1, a, b, 1, cor, esq, CLARO)
		o:parede("z", X1 - 0.5, Z0 + 1, Z1 - 1, a, b, 1, CLARO, dir, cor)
	end
	M.portaDeVidro(o, "x", Z0 + 0.5, porta)
	for _, v in { v1, v2, alta } do
		M.vidraca(o, "x", Z0 + 0.5, v, 3.8)
	end
	for _, v in esq do
		M.vidraca(o, "z", X0 + 0.5, v, 3.4)
	end
	M.vidraca(o, "z", X1 - 0.5, dir[2], 3.5)
	M.porta(o, "z", X1 - 0.5, lateral)
	-- pilares, cinta e nervuras
	for _, x in { X0 + 0.8, -21, -10.5, 6.5, 17.5, 34.5, X1 - 0.8 } do
		o:caixa("Pilar", x - 0.9, x + 0.9, 0, ALTO + 0.3, Z0 - 0.7, Z0, PRETO)
	end
	o:enfeite("Cinta", X0 - 0.3, X1 + 0.3, MEIO, MEIO + 0.5, Z0 - 0.3, Z0, PRETO)
	for i = 0, 31 do
		local x = X0 + 2 + i * 3
		local tapa = false
		for _, v in frente do
			tapa = tapa or (x > v[1] - 0.4 and x < v[2] + 0.4 and v[4] > MEIO + 1)
		end
		if not tapa then
			o:enfeite("Nervura", x - 0.14, x + 0.14, MEIO + 0.5, ALTO, Z0 - 0.18, Z0, PRETO)
		end
	end
	for i = 0, 13 do
		local z = Z0 + 2 + i * 3
		for _, q in { { X0, -1, esq[2] }, { X1, 1, dir[2] } } do
			local x, s, v = q[1] :: number, q[2] :: number, q[3] :: Kit.Vao
			if z < v[1] - 0.4 or z > v[2] + 0.4 then
				o:enfeite("Nervura", x, x + s * 0.18, MEIO + 0.5, ALTO, z - 0.14, z + 0.14, PRETO)
			end
		end
	end
	-- fuligem no tijolo
	for i, x in { -49, -28, -14, 12, 38 } do
		o:enfeite("Fuligem", x - 2.4, x + 2, 0, 0.9 + i % 3 * 0.4, Z0 - 0.04, Z0, TIJOLO:Lerp(World.preto, 0.35))
	end
	o:caixa("Marquise", -52, -23.4, 10.4, 11, Z0 - 4, Z0 - 0.2, PRETO)
	-- portões de enrolar, abertos, e as luzes da frente
	local noite = o:grupo("LuzDaFrente")
	for _, q in PORTOES do
		local x, m = q[1], q[2]
		o:caixa("Tambor", x - m - 0.4, x + m + 0.4, PORTAO, PORTAO + 1.8, Z0 + 1, Z0 + 2.8, PRETO)
		o:enfeite("Portao", x - m, x + m, PORTAO - 1.2, PORTAO, Z0 + 0.3, Z0 + 0.6, CLARO)
		for _, s in { -1, 1 } do
			local a = x + s * m
			for k = 0, 3 do
				local tom = if k % 2 == 0 then World.amarelo else PRETO
				o:enfeite("Zebrado", a - 0.3, a + 0.3, PISO + k * 1.2, PISO + 1.2 + k * 1.2, Z0 - 0.2, Z0, tom)
			end
		end
		local l = noite:enfeite("Lampada", x - 2, x + 2, PORTAO + 1.2, PORTAO + 1.6, Z0 - 1.1, Z0 - 0.2, World.quartzo)
		PatioPecas.luz(l, 30, 0.6)
	end
	PatioPecas.luz(noite:enfeite("Lampada", -40, -36, 10.28, 10.4, Z0 - 2.6, Z0 - 1.6, World.quartzo), 18, 0.5)
	PatioPecas.noite(noite)
	o:caixa("Laje", X0, X1, -1.5, PISO, Z0, Z1, World.cinzaClaro, Mat.sidewalk)
end

-- Telhado em dentes de serra (o vidro para a estrada), chaminés e o letreiro.
local function telhado(o: Kit.Obra)
	local g = o:grupo("Telhado")
	local y, sobe, passo = ALTO + 0.6, 6, 14
	g:caixa("Laje", X0, X1, ALTO, y, Z0, Z1, CHAPA)
	for i = 0, 2 do
		local z0 = Z0 + 1 + i * passo
		Pecas.cunha(
			g.pai,
			"Dente",
			Vector3.new(X1 - X0 - 2, sobe, passo - 0.6),
			g.cf * CFrame.new((X0 + X1) / 2, y + sobe / 2, z0 + passo / 2) * CFrame.Angles(0, math.pi, 0),
			CHAPA,
			Mat.built,
			true
		)
		local a, b = X0 + 3, X1 - 3
		g:enfeite("VidroDoDente", a, b, y + 1.4, y + sobe - 0.7, z0 + 0.1, z0 + 0.32, World.vidroEscuro, Mat.glass)
		for k = 0, 8 do
			local x = a + k * (b - a) / 8
			g:enfeite("Montante", x - 0.2, x + 0.2, y + 1.2, y + sobe - 0.5, z0, z0 + 0.3, PRETO)
		end
	end
	g:caixa("Platibanda", X0 - 0.3, X1 + 0.3, ALTO, ALTO + 2.2, Z0 - 0.4, Z0 + 0.8, PRETO)
	g:letreiroGrande("MINERADORA", -37, 15.4, Z0 - 0.4, 27, 4.4, PRETO, World.amarelo)
	-- uma chaminé grossa para cada duas fornalhas
	for i = 1, 5, 2 do
		local x = (Mi.FORNOS[i] + Mi.FORNOS[i + 1]) / 2
		g:coluna("Chamine", x, Z1 - 4, y, y + 22, 4.4, TIJOLO)
		for k = 1, 3 do
			g:coluna("Aro", x, Z1 - 4, y + k * 6, y + k * 6 + 0.6, 4.8, PRETO, false)
		end
		g:coluna("Boca", x, Z1 - 4, y + 22, y + 23, 5, PRETO, false)
	end
end

local function forro(o: Kit.Obra)
	local g = o:grupo("Forro")
	for i = 0, 3 do
		local z = Z0 + 5 + i * 10
		g:enfeite("Tesoura", DIV + 0.5, X1 - 1, ALTO - 0.4, ALTO, z - 0.3, z + 0.3, PRETO)
		g:enfeite("Tesoura", DIV + 0.5, X1 - 1, ALTO - 2.8, ALTO - 2.4, z - 0.22, z + 0.22, PRETO)
		for j = 0, 7 do
			local a, b = DIV + 1 + j * 7.9, DIV + 1 + (j + 1) * 7.9
			local ya, yb = ALTO - 0.3, ALTO - 2.6
			if j % 2 == 1 then
				ya, yb = yb, ya
			end
			g:barra("Tesoura", Vector3.new(a, ya, z), Vector3.new(b, yb, z), 0.28, 0.28, PRETO)
		end
	end
	for _, z in { 27, 41 } do
		for _, x in { -8, 11, 30 } do
			g:luminaria(x, 14, z, 6, 1, 28, 0.32, true)
			g:enfeite("Cabo", x - 0.05, x + 0.05, 14, ALTO, z - 0.05, z + 0.05, PRETO)
		end
	end
end

---------------------------------------------------------------------------------------------
-- Fundição

-- Fornalha de tijolo com as costas em z = 0: boca em arco acesa, cintas, coifa e a bica que
-- despeja na mesa de moldes.
local function fornalha(o: Kit.Obra, numero: number)
	local g = o:grupo("Fornalha")
	local m = 3.7
	g:caixa("Base", -m - 0.3, m + 0.3, 0, 1.2, -7.6, 0, PRETO)
	g:caixa("Corpo", -m, m, 1.2, 9, -7, 0, TIJOLO)
	for _, y in { 2, 7.6 } do
		g:enfeite("Cinta", -m - 0.15, m + 0.15, y, y + 0.5, -7.15, 0, PRETO)
	end
	-- a boca, com moldura de pedra escura
	g:enfeite("Boca", -1.7, 1.7, 2.8, 5.4, -7.12, -7, BRASA, Mat.light)
	g:enfeite("Boca", -1.2, 1.2, 5.4, 6.1, -7.12, -7, BRASA, Mat.light)
	g:enfeite("Brasa", -1.1, 1.1, 2.8, 3.9, -7.2, -7.1, World.amarelo, Mat.light)
	for _, l in { -1, 1 } do
		g:caixa("Moldura", l * 2 - 0.35, l * 2 + 0.35, 2.4, 6.2, -7.5, -7, PRETO)
	end
	g:caixa("Moldura", -2.35, 2.35, 6.2, 6.9, -7.5, -7, PRETO)
	g:caixa("Soleira", -2.6, 2.6, 2.4, 2.8, -8.2, -7, PRETO)
	for i = -1, 1 do
		g:enfeite("Grelha", i * 0.9 - 0.1, i * 0.9 + 0.1, 2.8, 5.8, -7.3, -7.15, PRETO)
	end
	-- coifa até o telhado
	g:caixa("Coifa", -2.8, 2.8, 9, 10.4, -6, -1, PRETO)
	g:caixa("Coifa", -1.8, 1.8, 10.4, 12, -5, -2, PRETO)
	g:coluna("Duto", 0, -3.5, 12, ALTO, 2.4, World.cinza)
	g:letreiro(tostring(numero), 0, 8.4, -7.05, 1.7, 1.2, PRETO, World.amarelo)
	local luz = g:enfeite("Luz", -0.2, 0.2, 4, 4.4, -8.4, -8, BRASA, Mat.light)
	luz.Transparency = 1
	local p = Instance.new("PointLight")
	p.Color = Color3.fromRGB(255, 150, 60)
	p.Range = 16
	p.Brightness = 0.9
	p.Parent = luz
	-- manômetro e alavanca ao lado da boca
	g:enfeite("Manometro", 2.6, 3.4, 4.6, 5.4, -7.2, -7, World.branco)
	g:enfeite("Ponteiro", 2.95, 3.05, 5, 5.35, -7.25, -7.2, World.vermelho)
	g:barra("Alavanca", Vector3.new(-3, 3.6, -7), Vector3.new(-3, 5.2, -7.8), 0.2, 0.2, World.vermelho)
	-- mesa de moldes, do lado, com uma barra ainda quente
	local t = em(g, 0, 0, -13.4)
	t:caixa("Mesa", -2.6, 2.6, 2.4, 2.9, -1.2, 1.2, PRETO)
	for _, x in { -2.2, 2.2 } do
		t:caixa("Pe", x - 0.2, x + 0.2, 0, 2.4, -1, 1, World.cinza)
	end
	for i = 0, 2 do
		local x = -1.6 + i * 1.6
		t:enfeite("Molde", x - 0.65, x + 0.65, 2.9, 3.3, -0.9, 0.9, World.cinza)
		local cor = if (numero + i) % 3 == 0 then BRASA else G.TRILHO
		t:enfeite("Barra", x - 0.45, x + 0.45, 3.3, 3.42, -0.7, 0.7, cor, if cor == BRASA then Mat.light else nil)
	end
	g:ponto("forno", 0, 3, -10.2, 0):SetAttribute("numero", numero)
end

-- Barras empilhadas num palete, trançadas.
local function barras(o: Kit.Obra, cor: Color3, camadas: number, mat: Enum.Material?)
	L.palete(o)
	for k = 0, camadas - 1 do
		for i = -1, 1 do
			local y = 0.56 + k * 0.62
			if k % 2 == 0 then
				o:enfeite("Barra", i * 1.2 - 0.5, i * 1.2 + 0.5, y, y + 0.56, -1.6, 1.6, cor, mat)
			else
				o:enfeite("Barra", -1.6, 1.6, y, y + 0.56, i * 1.2 - 0.5, i * 1.2 + 0.5, cor, mat)
			end
		end
	end
	local c = o:caixa("Miolo", -1.7, 1.7, 0, 0.56 + camadas * 0.62, -1.7, 1.7, cor)
	c.Transparency = 1
	c.CastShadow = false
end

local function fundicao(o: Kit.Obra, s: Random)
	local g = o:grupo("Fundicao")
	for i, x in Mi.FORNOS do
		fornalha(em(g, x, PISO, Z1 - 1), i)
	end
	-- faixa de segurança diante das fornalhas
	g:enfeite("Faixa", DIV + 1, X1 - 1, PISO, PISO + 0.04, 45.6, 46, World.amarelo)
	-- estoque: barras de ferro e de ouro, atrás de uma mureta
	barras(em(g, 38, PISO, 24.6), G.TRILHO, 4)
	barras(em(g, 38, PISO, 40), G.TRILHO, 5)
	barras(em(g, 12, PISO, 24.4), G.TRILHO, 3)
	barras(em(g, 16.6, PISO, 24.4), World.amarelo, 2, Enum.Material.Foil)
	-- carvão e minério esperando a vez
	for i, c in { { -17.4, 25, G.MINERIOS.carvao }, { -17.4, 32, G.MINERIOS.ferro } } do
		local b = em(g, c[1], PISO, c[2])
		b:caixa("Baia", -3, -2.6, 0, 3, -3, 3, World.pedra)
		b:caixa("Baia", -2.6, 3, 0, 3, 2.6, 3, World.pedra)
		if i == 1 then
			b:caixa("Baia", -2.6, 3, 0, 3, -3, -2.6, World.pedra)
		end
		for _ = 1, 9 do
			local r = s:NextNumber(0.6, 1.1)
			local px, pz = s:NextNumber(-1.6, 1.8), s:NextNumber(-1.6, 1.6)
			b:em(
				CFrame.new(px, r * 0.6 + math.max(0, 1.4 - math.abs(px) - math.abs(pz)), pz)
					* CFrame.Angles(s:NextNumber(0, 1), i, s:NextNumber(0, 1))
			):enfeite("Minerio", -r, r, -r, r, -r, r, c[3] :: Color3, Enum.Material.Slate)
		end
	end
	G.vagonete(em(g, -9, PISO - 0.4, 34, 90), G.MINERIOS.ferro, s)
	Q.empilhadeira(em(g, 29, PISO, 36, 70), World.amarelo)
	Q.talha(em(g, 11, 0, 38), 30, ALTO - 3, 4, 9, World.cinza)
end

---------------------------------------------------------------------------------------------
-- Venda

local function venda(o: Kit.Obra)
	local g = o:grupo("Venda")
	local vao = { 38, 44, PISO, 9 }
	g:parede("z", DIV, Z0 + 1, Z1 - 1, PISO, ALTO, 0.8, CLARO, { vao, { 25, 34, 3.4, 9 } }, TIJOLO)
	M.vidraca(g, "z", DIV, { 25, 34, 3.4, 9 }, 3)
	M.porta(g, "z", DIV, vao)
	g:caixa("Forro", X0 + 1, DIV - 0.4, 13, 13.4, Z0 + 1, Z1 - 1, CLARO)
	for _, z in { 28, 42, 56 } do
		g:luminaria(-45, 13, z, 6, 1, 24, 0.34)
		g:luminaria(-30, 13, z, 6, 1, 24, 0.34)
	end
	-- balcão com os dois guichês e a balança no meio
	local ESCURA = G.ESCURA
	g:caixa("Balcao", -48, -27, PISO, 3.5, 45, 47.4, TIJOLO)
	g:caixa("Tampo", -48.4, -26.6, 3.5, 3.9, 44.6, 47.8, ESCURA, Enum.Material.Wood)
	for i, x in { -44, -31 } do
		g:caixa("Computador", x + 1.6, x + 3.4, 3.9, 5.3, 46.6, 46.8, PRETO)
		g:caixa("Cadeira", x - 0.8, x + 0.8, 1.6, 2, 50, 51.6, PRETO)
		g:coluna("Pe", x, 50.8, PISO, 1.6, 0.4, World.cinza)
		g:ponto("venda_minerio", x, 3, 42.4, 0):SetAttribute("numero", i)
	end
	local b = em(g, -37.5, 3.9, 46.2)
	b:caixa("Balanca", -1.6, 1.6, 0, 0.7, -1, 1, World.cinzaClaro)
	b:enfeite("Prato", -1.4, 1.4, 0.7, 0.85, -0.9, 0.9, World.quartzo)
	b:enfeite("Visor", -0.8, 0.8, 0.15, 0.55, -1.08, -1, World.preto)
	for i, cor in { G.MINERIOS.ferro, G.MINERIOS.ouro } do
		local r = 0.45
		local c = b:em(CFrame.new(-0.8 + i * 0.6, 1.2, 0) * CFrame.Angles(0.5, i, 0.4))
		c:enfeite("Amostra", -r, r, -r, r, -r, r, cor, Enum.Material.Slate)
	end
	-- amostras de cada minério na parede dos fundos
	g:letreiro("COMPRA DE MINÉRIO", -37.5, 11, Z1 - 1, 15, 1.7, PRETO, World.amarelo)
	local e = em(g, -37.5, PISO, Z1 - 1)
	for k = 0, 2 do
		local y = 2.4 + k * 2.4
		e:caixa("Prateleira", -8, 8, y, y + 0.3, -2, 0, ESCURA, Enum.Material.Wood)
		for i, tipo in { "pedra", "carvao", "ferro", "ouro" } do
			for n = 0, 1 do
				local r = 0.5 + (i + n + k) % 3 * 0.1
				local c =
					e:em(CFrame.new(-7.6 + i * 3 + n * 1.4, y + 0.3 + r * 0.8, -1) * CFrame.Angles(0.3, i + n + k, 0.2))
				c:enfeite("Amostra", -r, r, -r, r, -r, r, G.MINERIOS[tipo], Enum.Material.Slate)
			end
		end
	end
	for _, x in { -8, 0, 8 } do
		e:caixa("Montante", x - 0.15, x + 0.15, 0, 8.6, -2, 0, PRETO)
	end
	-- balança de piso, bancos e plantas para quem espera
	local p = em(g, -26, PISO, 34)
	p:caixa("Plataforma", -2.4, 2.4, 0, 0.35, -2.4, 2.4, G.FERRO, Enum.Material.DiamondPlate)
	p:caixa("Coluna", 2, 2.4, 0.35, 5, -0.3, 0.3, World.cinza)
	p:enfeite("Visor", 1.8, 2.5, 5, 6, -0.9, 0.9, PRETO)
	H.longarina(em(g, X0 + 3, PISO, 32, -90), 4, World.cinza)
	M.vaso(em(g, X0 + 3.4, PISO, 23.4))
	M.vaso(em(g, -24, PISO, 23))
end

---------------------------------------------------------------------------------------------
-- Lado de fora

local function silo(o: Kit.Obra, s: Random)
	local g = o:grupo("Silo")
	-- a moega de chapa sobre pernas, com a boca por onde o caminhão carrega
	local c = em(g, 53, 0, 50)
	for _, x in { -4.4, 4.4 } do
		for _, z in { -4.4, 4.4 } do
			c:caixa("Perna", x - 0.5, x + 0.5, -1, 12, z - 0.5, z + 0.5, PRETO)
		end
		c:barra("Trava", Vector3.new(x, 1, -4.4), Vector3.new(x, 11, 4.4), 0.35, 0.35, PRETO)
	end
	c:caixa("Moega", -5, 5, 14, 24, -5, 5, G.FERRUGEM)
	c:caixa("Moega", -3.4, 3.4, 12, 14, -3.4, 3.4, G.FERRUGEM)
	c:caixa("Bica", -1.4, 1.4, 10, 12, -1.4, 1.4, PRETO)
	for _, y in { 16, 19, 22 } do
		c:enfeite("Cinta", -5.15, 5.15, y, y + 0.5, -5.15, 5.15, PRETO)
	end
	for i = 1, 6 do
		local r = s:NextNumber(1.1, 1.8)
		local k = c:em(CFrame.new(s:NextNumber(-3, 3), 24, s:NextNumber(-3, 3)) * CFrame.Angles(i, i * 2, 0))
		k:enfeite("Minerio", -r, r, -r, r, -r, r, G.MINERIOS.ferro:Lerp(World.pedra, i % 3 * 0.3), Enum.Material.Slate)
	end
	-- esteira do chão até a boca do silo
	local a, b = Vector3.new(53, 2.4, 20), Vector3.new(53, 26, 46.5)
	G.viga(g, "Esteira", a, b, 3, 0.5, World.preto, nil, true)
	for _, x in { -1.7, 1.7 } do
		local d = Vector3.new(x, 0.3, 0)
		G.viga(g, "Guia", a + d, b + d, 0.3, 1, World.amarelo)
	end
	for i = 1, 3 do
		local q = a:Lerp(b, i / 3.6)
		for _, x in { -1.4, 1.4 } do
			g:caixa("Cavalete", 53 + x - 0.25, 53 + x + 0.25, 0, q.Y - 0.3, q.Z - 0.25, q.Z + 0.25, PRETO)
		end
	end
	for i = 0, 7 do
		local q = a:Lerp(b, (i + 0.5) / 8)
		local r = 0.6
		local k = g:em(CFrame.new(q + Vector3.new(i % 3 * 0.6 - 0.6, 0.8, 0)) * CFrame.Angles(i, i, 0))
		k:enfeite("Minerio", -r, r, -r, r, -r, r, G.MINERIOS.ferro, Enum.Material.Slate)
	end
	g:caixa("Alimentador", 50.8, 55.2, 0, 2.6, 16.6, 20.4, G.FERRUGEM)
end

local function patio(o: Kit.Obra)
	local g = o:grupo("Patio")
	PatioPecas.asfalto(g, -52, 44, -1, Z0)
	G.acesso(g, Mi.PISTA, -5.4)
	-- vagas para dois caminhões diante dos portões
	for i, q in PORTOES do
		for _, l in { -1, 1 } do
			PatioPecas.linha(g, q[1] + l * 6.4 - 0.2, q[1] + l * 6.4 + 0.2, 2, Z0 - 1.6, World.amarelo)
		end
		local ponto = g:ponto("entrega_de_mercadoria", q[1], 3, 10, 0)
		ponto:SetAttribute("numero", i)
	end
	for i = 0, 3 do
		PatioPecas.linha(g, -50.2 + i * 9, -49.8 + i * 9, 1.5, 14)
	end
	for i = 0, 2 do
		g:ponto("vaga", -45.5 + i * 9, 3, 7.5, 0):SetAttribute("numero", i + 1)
		g:caixa("Batente", -47.8 + i * 9, -43.2 + i * 9, 0, 0.6, 14, 14.6, World.cinzaClaro)
	end
	for i, q in { { 47, 27 }, { 47, 30 }, { 49, 33.4 } } do
		L.tambor(em(g, q[1], 0, q[2], i * 40), false)
	end
	G.refletor(em(g, 47.4, 0, 6, 40), 34, 0.9)
	G.refletor(em(g, -55.6, 0, 12, -40), 34, 0.9)
end

function Mi.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -Mi.FUNDO / 2))
	local s = Random.new(2616)
	casco(o:grupo("Casco"))
	telhado(o)
	forro(o)
	venda(o)
	fundicao(o, s)
	silo(o, s)
	patio(o)
end

function Mi.alvos(): { [string]: Vector3 }
	return {
		venda = Vector3.new(-37, PISO, 38),
		atras_do_balcao = Vector3.new(-37, PISO, 54),
		fornalha_1 = Vector3.new(Mi.FORNOS[1], PISO, 52),
		fornalha_6 = Vector3.new(Mi.FORNOS[6], PISO, 52),
		fundicao = Vector3.new(20, PISO, 33),
		silo = Vector3.new(48.6, 0, 40),
	}
end

function Mi.planta(): { [string]: any }
	return {
		construir = Mi.construir,
		semChao = true,
		chao = Enum.Material.Ground,
		-- a terra desce debaixo da entrada, e a rocha do morro não entra no galpão
		alem = { { -56, 36, -Mi.FUNDO / 2 - 6, -Mi.FUNDO / 2 + 1 } },
		terreno = function(x: number): (number?, Enum.Material)
			return math.min(G.pista(Mi.PISTA, x), 0) - 1, Enum.Material.Ground
		end,
		limpar = { { X0 - 1, X1 + 1, 0, ALTO + 8, Z0 - Mi.FUNDO / 2, Z1 + 1 - Mi.FUNDO / 2 } },
	}
end

return Mi
