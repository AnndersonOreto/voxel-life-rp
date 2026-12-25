--!strict
-- Peças da fazenda (VOX-32): canteiro de plantar, cerca de madeira, celeiro, silo, moinho,
-- trator, feno, espantalho e estufa. y = 0 é o chão, com a frente em -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local B = require(script.Parent.PraiaPecas)
local I = require(script.Parent.IndustriaPecas)
local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Q = require(script.Parent.EmpresaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local TABUA = Mat.boardwalk
local TERRA = Enum.Material.Ground
local em = P.em

local F = {}

F.TERRA = World.marrom:Lerp(World.abeto, 0.35)
F.SULCO = F.TERRA:Lerp(World.preto, 0.28)
F.MADEIRA = World.carvalho:Lerp(World.cinza, 0.3) -- tábua curtida de sol
F.VIGA = World.abeto:Lerp(World.cinza, 0.15)
F.TELHA = World.verde:Lerp(World.preto, 0.42)
F.PALHA = World.amarelo:Lerp(World.carvalho, 0.42)
F.PEDRA = World.pedra:Lerp(World.arenito, 0.2)
F.CHAPA = World.cinzaClaro:Lerp(World.branco, 0.25)

-- Canteiro: 3 fileiras de terra fofa ao longo de z. Cada fileira tem uma cova a cada 3 studs.
F.CANTEIRO = { largura = 8, comprimento = 36, fileiras = 3, covas = 12, altura = 0.75 }

function F.canteiro(o: Kit.Obra)
	local c = F.CANTEIRO
	local w, l = c.largura / 2, c.comprimento / 2
	local g = o:grupo("Canteiro")
	g:caixa("Terra", -w, w, -1, 0.4, -l, l, F.SULCO, TERRA)
	for i = 1, c.fileiras do
		local x = -w + c.largura * (i - 0.5) / c.fileiras
		g:caixa("Leira", x - 0.85, x + 0.85, 0.3, c.altura, -l + 0.4, l - 0.4, F.TERRA, TERRA)
	end
	local p = o:ponto("canteiro", 0, 3, 0, 0)
	p:SetAttribute("largura", c.largura)
	p:SetAttribute("comprimento", c.comprimento)
	p:SetAttribute("fileiras", c.fileiras)
	p:SetAttribute("covas", c.covas)
	p:SetAttribute("altura", c.altura - 3) -- topo da leira, contado do ponto
end

-- Cerca de mourões e duas réguas, de `a` até `b`.
function F.cerca(o: Kit.Obra, a: Vector3, b: Vector3)
	local d = (b - a).Magnitude
	local f = o:em(CFrame.lookAt(a, b) * CFrame.Angles(0, math.pi / 2, 0))
	local n = math.max(1, math.round(d / 10))
	for i = 0, n do
		local x = d * i / n
		f:caixa("Mourao", x - 0.35, x + 0.35, -1.5, 4 + (i * 7 % 3) * 0.15, -0.35, 0.35, F.VIGA, TABUA)
	end
	for _, y in { 1.5, 3 } do
		f:caixa("Regua", 0, d, y - 0.3, y + 0.3, -0.12, 0.12, F.MADEIRA, TABUA)
	end
end

-- Fardo redondo deitado, ou quadrado.
function F.feno(o: Kit.Obra, redondo: boolean)
	if redondo then
		Q.deitado(o, "Feno", "x", 5, 4.4, 0, 2.4, 0, F.PALHA, true)
		for _, x in { -1.2, 1.2 } do
			Q.deitado(o, "Corda", "x", 5.1, 0.2, x, 2.4, 0, World.carvalho)
		end
		Q.deitado(o, "Miolo", "x", 2.4, 4.5, 0, 2.4, 0, F.PALHA:Lerp(World.marrom, 0.25))
	else
		o:caixa("Feno", -2.2, 2.2, 0, 2, -1.2, 1.2, F.PALHA)
		for _, x in { -1.2, 1.2 } do
			o:enfeite("Corda", x - 0.08, x + 0.08, -0.02, 2.04, -1.24, 1.24, World.marrom)
		end
	end
end

function F.espantalho(o: Kit.Obra, camisa: Color3)
	local g = o:grupo("Espantalho")
	g:caixa("Estaca", -0.25, 0.25, -1, 6.4, -0.25, 0.25, F.VIGA, TABUA)
	g:enfeite("Travessa", -3, 3, 4.9, 5.3, -0.2, 0.2, F.VIGA, TABUA)
	g:enfeite("Camisa", -1.1, 1.1, 3, 5.7, -0.6, 0.6, camisa)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 1.1, 2.5)
		g:enfeite("Manga", a, b, 4.6, 5.6, -0.45, 0.45, camisa)
		a, b = P.lados(s, 2.5, 3.2)
		g:enfeite("Palha", a, b, 4.8, 5.4, -0.3, 0.3, F.PALHA)
		g:enfeite("Calca", s * 0.55 - 0.45, s * 0.55 + 0.45, 1.2, 3, -0.45, 0.45, World.azul:Lerp(World.cinza, 0.4))
	end
	g:enfeite("Cabeca", -0.75, 0.75, 5.9, 7.4, -0.7, 0.7, World.betula)
	g:coluna("Chapeu", 0, 0, 7.4, 7.6, 3.2, F.PALHA, false)
	g:coluna("Chapeu", 0, 0, 7.6, 8.5, 1.6, F.PALHA, false)
end

-- Silo de chapa com teto cônico e escada.
function F.silo(o: Kit.Obra, d: number, alto: number)
	local g = o:grupo("Silo")
	local r = d / 2
	g:coluna("Base", 0, 0, -2, 0.7, d + 1.6, I.CONCRETO)
	g:coluna("Silo", 0, 0, 0.7, alto, d, F.CHAPA)
	for i = 1, math.floor(alto / 3) do
		g:coluna("Cinta", 0, 0, i * 3, i * 3 + 0.25, d + 0.24, World.cinzaClaro, false)
	end
	P.casca(g, { { r + 0.5, alto }, { r * 0.45, alto + d * 0.2 }, { 0, alto + d * 0.36 } }, 16, 0.3, F.TELHA)
	g:coluna("Tampa", 0, 0, alto + d * 0.3, alto + d * 0.36 + 0.6, 1.6, F.CHAPA, false)
	for _, x in { -0.7, 0.7 } do
		g:enfeite("Escada", x - 0.1, x + 0.1, 1.4, alto + 1, -r - 0.7, -r - 0.5, World.cinza)
	end
	for i = 0, math.floor((alto - 2) / 1.4) do
		g:enfeite("Escada", -0.7, 0.7, 2 + i * 1.4, 2.15 + i * 1.4, -r - 0.7, -r - 0.5, World.cinza)
	end
end

function F.trator(o: Kit.Obra, cor: Color3)
	local g = o:grupo("Trator")
	local ESCURO = World.preto:Lerp(World.cinza, 0.3)
	g:caixa("Capo", -1.5, 1.5, 2.6, 5, -6, -0.6, cor)
	g:enfeite("Grade", -1.2, 1.2, 2.9, 4.7, -6.1, -6, ESCURO)
	for _, x in { -1, 1 } do
		g:enfeite("Farol", x - 0.35, x + 0.35, 4.1, 4.7, -6.18, -6.1, World.betula)
	end
	g:enfeite("Motor", -1.3, 1.3, 1.8, 2.6, -5.6, 0, ESCURO)
	g:coluna("Escape", 1, -2.4, 5, 8.2, 0.4, ESCURO, false)
	g:caixa("Piso", -2.2, 2.2, 2.2, 2.6, -0.6, 4, ESCURO)
	g:caixa("Banco", -0.9, 0.9, 2.6, 4, 1.8, 3.4, ESCURO)
	g:caixa("Encosto", -0.9, 0.9, 4, 5.8, 3.1, 3.5, ESCURO)
	g:caixa("Painel", -1.2, 1.2, 2.6, 5.2, -0.6, 0, cor)
	g:barra("Volante", Vector3.new(0, 5, 0), Vector3.new(0, 5.8, 0.7), 0.2, 0.2, ESCURO)
	for _, x in { -1.9, 1.9 } do
		for _, z in { -0.3, 3.8 } do
			g:enfeite("Cabine", x - 0.14, x + 0.14, 2.6, 9, z - 0.14, z + 0.14, ESCURO)
		end
		Q.deitado(g, "Roda", "x", 5.2, 1.6, x * 1.5, 2.6, 3, ESCURO, true)
		Q.deitado(g, "Aro", "x", 2.6, 1.7, x * 1.5, 2.6, 3, World.amarelo)
		Q.deitado(g, "Roda", "x", 3, 1.1, x * 1.05, 1.5, -4.4, ESCURO, true)
		Q.deitado(g, "Aro", "x", 1.5, 1.2, x * 1.05, 1.5, -4.4, World.amarelo)
		g:enfeite("ParaLama", x * 1.5 - 0.8, x * 1.5 + 0.8, 5.3, 5.6, 0.8, 5.2, cor)
	end
	g:enfeite("Teto", -2.3, 2.3, 9, 9.4, -0.8, 4.4, cor)
end

-- Arado de discos, atrás do trator.
function F.arado(o: Kit.Obra)
	local g = o:grupo("Arado")
	g:caixa("Barra", -4, 4, 2, 2.4, -0.3, 0.3, World.vermelho)
	g:enfeite("Engate", -0.2, 0.2, 2, 2.4, -3, 0, World.vermelho)
	for i = 0, 5 do
		local x = -3.5 + i * 1.4
		g:enfeite("Haste", x - 0.12, x + 0.12, 0.8, 2.2, 0, 0.3, World.cinza)
		Q.deitado(g, "Disco", "x", 1.9, 0.16, x, 0.9, 0.5, World.cinzaClaro)
	end
end

-- Caixote inclinado de feira cheio de legumes. `cor`: do legume; `folha`: com folhas.
function F.caixote(o: Kit.Obra, cor: Color3, folha: boolean, s: Random)
	o:caixa("Caixote", -1.3, 1.3, 0, 1.1, -0.9, 0.9, World.betula, TABUA)
	for i = 0, 2 do
		for k = 0, 1 do
			local x, z = -0.8 + i * 0.8, -0.4 + k * 0.8
			local r = s:NextNumber(0.3, 0.38)
			local c = o:em(CFrame.new(x, 1.2, z) * CFrame.Angles(0, s:NextNumber(0, 3), s:NextNumber(-0.3, 0.3)))
			c:enfeite("Legume", -r, r, -r, r, -r, r, cor)
			if folha then
				c:enfeite("Folha", -0.16, 0.16, r, r + 0.4, -0.16, 0.16, World.folha)
			end
		end
	end
end

---------------------------------------------------------------------------------------------
-- Construções

-- Celeiro de madeira curtida e telhado verde, com o portão grande aberto e um jirau de feno.
-- Vai de x = -20 a 20 e de z = 0 a 54.
function F.celeiro(o: Kit.Obra)
	local g = o:grupo("Celeiro")
	local X, Z, ALTO = 20, 54, 17
	local portao: Kit.Vao = { -7, 7, 0.4, 14 }
	local lado: Kit.Vao = { 24, 30, 0.4, 9 }
	g:caixa("Base", -X - 0.6, X + 0.6, -2, 0.4, -0.6, Z + 0.6, F.PEDRA)
	g:enfeite("Piso", -X + 0.6, X - 0.6, 0.4, 0.44, 0.6, Z - 0.6, World.abeto, TABUA)
	local altas: { Kit.Vao } = { { 7, 14, 7, 12 }, { 38, 47, 7, 12 } }
	g:parede("x", 0, -X - 0.5, X + 0.5, 0.4, ALTO, 1, F.MADEIRA, { portao }, F.MADEIRA)
	g:parede("x", Z, -X - 0.5, X + 0.5, 0.4, ALTO, 1, F.MADEIRA, { portao }, F.MADEIRA)
	g:parede("z", -X, 0.5, Z - 0.5, 0.4, ALTO, 1, F.MADEIRA, { altas[1], altas[2], lado }, F.MADEIRA)
	g:parede("z", X, 0.5, Z - 0.5, 0.4, ALTO, 1, F.MADEIRA, altas, F.MADEIRA)
	for _, x in { -X, X } do
		for _, v in altas do
			g:janela("z", x, v, F.VIGA, World.quartzo)
		end
	end
	-- ripas em pé e cantos brancos
	for _, z in { 0, Z } do
		local fora = if z == 0 then -1 else 1
		I.nervuras(g, "x", z, fora, { -X, X, 0.4, ALTO }, { portao }, 2.2, F.MADEIRA:Lerp(World.preto, 0.2))
		local a, b = P.lados(fora, 0.5, 0.9)
		for _, x in { -X - 0.5, X - 0.5 } do
			g:enfeite("Canto", x, x + 1, 0.4, ALTO, z + a, z + b, World.quartzo)
		end
		for _, x in { portao[1] - 0.8, portao[2] } do
			g:enfeite("Moldura", x, x + 0.8, 0.4, 14.8, z + a, z + b, World.quartzo)
		end
		g:enfeite("Moldura", portao[1], portao[2], 14, 14.8, z + a, z + b, World.quartzo)
		-- folhas do portão abertas, com o xis de tábua
		for _, s in { -1, 1 } do
			local f =
				g:em(CFrame.new(s * 7.6, 0.5, z + fora * 0.8) * CFrame.Angles(0, if fora == -1 then 0 else math.pi, 0))
			local lado2 = if fora == -1 then s else -s
			local p, q = P.lados(lado2, 0.4, 7.2)
			f:caixa("Folha", p, q, 0, 13.4, -0.4, 0, F.VIGA)
			for _, y in { 0.2, 6.5, 12.6 } do
				f:enfeite("Travessa", p, q, y, y + 0.7, -0.6, -0.4, World.quartzo)
			end
			f:barra("Xis", Vector3.new(p + 0.3, 0.6, -0.5), Vector3.new(q - 0.3, 6.6, -0.5), 0.2, 0.6, World.quartzo)
			f:barra("Xis", Vector3.new(q - 0.3, 7, -0.5), Vector3.new(p + 0.3, 12.8, -0.5), 0.2, 0.6, World.quartzo)
		end
	end
	I.nervuras(
		g,
		"z",
		-X,
		-1,
		{ 0.6, Z - 0.6, 0.4, ALTO },
		{ altas[1], altas[2], lado },
		2.2,
		F.MADEIRA:Lerp(World.preto, 0.2)
	)
	I.nervuras(g, "z", X, 1, { 0.6, Z - 0.6, 0.4, ALTO }, altas, 2.2, F.MADEIRA:Lerp(World.preto, 0.2))
	-- telhado com a cumeeira ao longo de z
	local t = g:em(CFrame.new(0, 0, Z / 2) * CFrame.Angles(0, math.pi / 2, 0))
	B.duasAguas(t, { -Z / 2 - 0.5, Z / 2 + 0.5, -X - 0.5, X + 0.5 }, ALTO, 12, 2, F.TELHA, F.MADEIRA)
	g:enfeite("Porta", -2.4, 2.4, ALTO + 2, ALTO + 6.6, -0.8, -0.5, World.quartzo)
	g:enfeite("Porta", -2, 2, ALTO + 2.4, ALTO + 6.2, -0.95, -0.8, F.VIGA)
	g:enfeite("Viga", -0.4, 0.4, ALTO + 8, ALTO + 8.8, -4.4, 0, F.VIGA)
	-- estrutura e jirau
	for _, z in { 13.5, 27, 40.5 } do
		for _, x in { -12, 12 } do
			g:caixa("Esteio", x - 0.6, x + 0.6, 0.4, ALTO + 4.8, z - 0.6, z + 0.6, F.VIGA)
		end
		g:enfeite("Viga", -X + 0.5, X - 0.5, ALTO - 0.8, ALTO, z - 0.5, z + 0.5, F.VIGA)
	end
	g:caixa("Jirau", -X + 0.5, X - 0.5, 14.6, 15.2, 40, Z - 0.5, F.VIGA, TABUA)
	for i = 0, 6 do
		F.feno(em(g, -16 + i * 5.2, 15.2, 49), false)
		if i % 2 == 0 then
			F.feno(em(g, -13.5 + i * 5.2, 17.2, 49.2), false)
		end
	end
	for _, x in { 17, 18.6 } do
		g:enfeite("Escada", x - 0.12, x + 0.12, 0.4, 18, 39.4, 39.7, F.VIGA)
	end
	for i = 0, 11 do
		g:enfeite("Escada", 17, 18.6, 1.6 + i * 1.3, 1.8 + i * 1.3, 39.4, 39.7, F.VIGA)
	end
	-- baias com feno, ferramentas e sacos
	F.feno(em(g, -15.6, 0.4, 47, 0), true)
	F.feno(em(g, -15.6, 0.4, 41, 0), true)
	for i, q in { { 15.4, 49, 0 }, { 15.4, 46.4, 0 }, { 15.4, 47.6, 2 } } do
		F.feno(em(g, q[1], 0.4 + q[3], q[2], i * 4), false)
	end
	Q.bancada(em(g, 19.4, 0.4, 20, 90), 9, F.VIGA)
	Q.carga(em(g, -16.6, 0.4, 5), "saco", 2.4, 1)
	Q.carga(em(g, -16.6, 0.4, 19, 10), "saco", 3, 2)
	-- enxadas e pás na parede
	for i = 0, 4 do
		local z = 32 + i * 1.5
		g:enfeite("Cabo", 19, 19.3, 1.4, 7.4, z - 0.1, z + 0.1, World.carvalho)
		g:enfeite(
			"Lamina",
			18.8,
			19.4,
			0.5,
			1.5,
			z - 0.5,
			z + 0.5,
			if i % 2 == 0 then World.cinza else World.cinzaClaro
		)
	end
	for _, z in { 12, 32 } do
		g:luminaria(0, ALTO - 0.8, z, 1.4, 1.4, 30, 0.4)
	end
end

-- Moinho de vento: torre de pedra e madeira em três anéis, com o moinho dentro.
function F.moinho(o: Kit.Obra)
	local g = o:grupo("Moinho")
	local n = 10
	local passo = 2 * math.pi / n
	g:coluna("Base", 0, 0, -2, 0.4, 24, F.PEDRA)
	local aneis =
		{ { 10, 0.4, 11, F.PEDRA }, { 8.9, 11, 20, World.quartzo }, { 7.8, 20, 28, World.quartzo } } :: { { any } }
	for k, a in aneis do
		local r, y0, y1, cor = a[1], a[2], a[3], a[4]
		local m = r * math.tan(math.pi / n) + 0.1
		for i = 0, n - 1 do
			local f = g:em(CFrame.Angles(0, i * passo, 0))
			if k == 1 and i == 0 then
				-- a porta, virada para -Z
				f:caixa("Parede", -m, m, 9, y1, -r, -r + 1.2, cor)
				f:enfeite("Verga", -m, m, 8.6, 9.4, -r - 0.3, -r + 1.3, F.VIGA)
			elseif k == 2 and i % 5 == 0 then
				f:caixa("Parede", -m, m, y0, y1, -r, -r + 1, cor)
				f:enfeite("Moldura", -1.5, 1.5, 13.4, 17.6, -r - 0.2, -r, F.VIGA)
				f:enfeite("Janela", -1.1, 1.1, 13.8, 17.2, -r - 0.3, -r - 0.2, World.vidroEscuro)
			else
				f:caixa("Parede", -m, m, y0, y1, -r, -r + 1.1, cor)
			end
			f:enfeite("Cinta", -m - 0.2, m + 0.2, y1 - 0.5, y1 + 0.3, -r - 0.4, -r + 1.1, F.VIGA)
		end
	end
	g:coluna("Forro", 0, 0, 10.6, 11.2, 18.4, F.VIGA)
	P.casca(g, { { 9.2, 28 }, { 5, 33 }, { 0, 37 } }, 12, 0.5, F.TELHA)
	-- pás, com treliça e pano
	g:coluna("Mancal", 0, -7, 26.6, 28.4, 2, F.VIGA, false)
	local eixo = Vector3.new(0, 27, 0)
	Q.deitado(g, "Eixo", "z", 1.4, 6, 0, 27, -9.4, F.VIGA)
	local s = g:grupo("Pas")
	for i = 0, 3 do
		local f = s:em(CFrame.new(eixo + Vector3.new(0, 0, -12)) * CFrame.Angles(0, 0, math.rad(20 + i * 90)))
		f:caixa("Haste", -0.35, 0.35, 0, 20, -0.35, 0.35, F.VIGA, nil, false)
		f:enfeite("Pano", 0.5, 4, 4, 19.4, -0.05, 0.12, World.betula:Lerp(World.quartzo, 0.5))
		f:enfeite("Ripa", 3.9, 4.2, 4, 19.6, -0.2, 0.2, F.VIGA)
		for k = 0, 6 do
			f:enfeite("Ripa", -0.6, 4.2, 4 + k * 2.55, 4.25 + k * 2.55, -0.2, 0.2, F.VIGA)
		end
	end
	s:disco("Cubo", 0, 27, -12.4, 2.6, 1.2, World.cinza)
	-- dentro: a mó, a engrenagem e os sacos de farinha
	g:coluna("Mo", 0, 2, 0.4, 2, 7, F.PEDRA)
	g:coluna("Mo", 0, 2, 2, 3, 6, World.cinzaClaro)
	g:coluna("Eixo", 0, 2, 3, 10.6, 0.9, F.VIGA)
	g:coluna("Engrenagem", 0, 2, 8.4, 9, 5, F.VIGA, false)
	Q.carga(em(g, -5, 0.4, -2.6, 20), "saco", 2, 2)
	Q.carga(em(g, 5.4, 0.4, -1.6, -30), "saco", 2, 3)
	g:luminaria(4, 10.6, -3, 1.2, 1.2, 16, 0.4)
end

-- Estufa de vidro com mudas nas bancadas: 18 x 34, com a porta em -Z.
function F.estufa(o: Kit.Obra)
	local g = o:grupo("Estufa")
	local X, Z, ALTO = 9, 34, 9
	local s = Random.new(62)
	g:caixa("Base", -X - 0.3, X + 0.3, -1.5, 0.3, -0.3, Z + 0.3, F.PEDRA)
	for _, x in { -X, X } do
		g:caixa("Mureta", x - 0.3, x + 0.3, 0.3, 2.2, 0, Z, F.PEDRA)
		g:vidro(x - 0.08, x + 0.08, 2.2, ALTO, 0, Z)
	end
	for _, z in { 0, Z } do
		for _, r in if z == 0 then { { -X, -3 }, { 3, X } } else { { -X, X } } do
			g:caixa("Mureta", r[1], r[2], 0.3, 2.2, z - 0.3, z + 0.3, F.PEDRA)
			g:vidro(r[1], r[2], 2.2, ALTO, z - 0.08, z + 0.08)
		end
	end
	g:enfeite("Verga", -3, 3, 8.6, 9, -0.2, 0.2, World.quartzo)
	for i = 0, 5 do
		local z = Z * i / 5
		for _, l in { -1, 1 } do
			g:caixa("Montante", l * X - 0.22, l * X + 0.22, 0.3, ALTO, z - 0.22, z + 0.22, World.quartzo)
			g:barra("Caibro", Vector3.new(l * X, ALTO, z), Vector3.new(0, ALTO + 4.6, z), 0.4, 0.4, World.quartzo)
		end
	end
	for _, l in { -1, 1 } do
		local a, b = Vector3.new(l * X, ALTO, Z / 2), Vector3.new(0, ALTO + 4.6, Z / 2)
		Pecas.viga(g.pai, "Vidro", g.cf * a, g.cf * b, Z, 0.12, World.vidro, Mat.glass, true)
		g:enfeite("Frechal", l * X - 0.25, l * X + 0.25, ALTO - 0.2, ALTO + 0.2, 0, Z, World.quartzo)
	end
	g:enfeite("Cumeeira", -0.3, 0.3, ALTO + 4.4, ALTO + 4.9, -0.3, Z + 0.3, World.quartzo)
	for _, l in { -1, 1 } do
		local x = l * 5.8
		g:caixa("Bancada", x - 2, x + 2, 2.6, 2.9, 3, Z - 2, World.abeto, TABUA)
		for _, z in { 4, 17, 31 } do
			g:caixa("Pe", x - 1.6, x + 1.6, 0.3, 2.6, z - 0.2, z + 0.2, World.abeto)
		end
		for i = 0, 6 do
			local z = 5.4 + i * 4
			g:enfeite("Bandeja", x - 1.6, x + 1.6, 2.9, 3.3, z - 1.4, z + 1.4, F.TERRA)
			for k = 0, 5 do
				local px, pz = x - 1 + (k % 3), z - 0.6 + math.floor(k / 3) * 1.2
				local h = s:NextNumber(0.4, 1.2)
				local verde = if i % 2 == 0 then World.lima else World.folha
				g:enfeite("Muda", px - 0.24, px + 0.24, 3.3, 3.3 + h, pz - 0.24, pz + 0.24, verde)
			end
		end
	end
	g:luminaria(0, ALTO, 17, 0.8, 8, 20, 0.3)
end

-- Caixa d'água de madeira sobre quatro pernas.
function F.caixaDagua(o: Kit.Obra)
	local g = o:grupo("CaixaDagua")
	for _, x in { -3.6, 3.6 } do
		for _, z in { -3.6, 3.6 } do
			g:caixa("Perna", x - 0.45, x + 0.45, -1.5, 14, z - 0.45, z + 0.45, F.VIGA)
		end
		g:barra("Trava", Vector3.new(x, 1, -3.6), Vector3.new(x, 12, 3.6), 0.35, 0.35, F.VIGA)
		g:barra("Trava", Vector3.new(-3.6, 1, x), Vector3.new(3.6, 12, x), 0.35, 0.35, F.VIGA)
	end
	g:caixa("Estrado", -5, 5, 14, 14.6, -5, 5, F.VIGA)
	g:coluna("Tina", 0, 0, 14.6, 23, 9.4, F.MADEIRA)
	for _, y in { 15.6, 18.6, 21.6 } do
		g:coluna("Cinta", 0, 0, y, y + 0.35, 9.7, World.cinza, false)
	end
	P.casca(g, { { 5.3, 23 }, { 0, 26 } }, 14, 0.4, F.TELHA)
	g:coluna("Cano", 0, 0, 0, 14, 0.8, World.cinza, false)
end

-- Aspersor de irrigação sobre rodas, ao longo de x.
function F.irrigador(o: Kit.Obra, comprimento: number)
	local g = o:grupo("Irrigador")
	local m = comprimento / 2
	Q.deitado(g, "Cano", "x", 0.6, comprimento, 0, 6, 0, World.cinzaClaro)
	local n = math.max(1, math.round(comprimento / 14))
	for i = 0, n do
		local x = -m + comprimento * i / n
		g:barra("Perna", Vector3.new(x, 6, 0), Vector3.new(x, 0.8, -2), 0.3, 0.3, World.cinza)
		g:barra("Perna", Vector3.new(x, 6, 0), Vector3.new(x, 0.8, 2), 0.3, 0.3, World.cinza)
		for _, z in { -2, 2 } do
			Q.deitado(g, "Roda", "x", 1.8, 0.5, x, 0.9, z, World.preto)
		end
	end
	for i = 0, n * 3 - 1 do
		local x = -m + comprimento * (i + 0.5) / (n * 3)
		g:enfeite("Bico", x - 0.12, x + 0.12, 4.6, 6, -0.12, 0.12, World.vermelho)
	end
end

return F
