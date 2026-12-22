--!strict
-- Quadra da Prefeitura (VOX-29), fora do prédio: praça de concreto com espelhos d'água e
-- estátuas de frente para a praça central, heliponto num jardim a leste, bosque a oeste e o
-- estacionamento dos funcionários nos fundos (Rua do Hotel). Também tem as peças que o
-- prédio usa: tribuna, bandeira e luz da noite. Coordenadas da obra da Prefeitura.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Estacionamento = require(script.Parent.Estacionamento)
local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local MARMORE = Enum.Material.Marble
local GRAMA = Enum.Material.Grass
local CONCRETO = Mat.sidewalk

local Praca = {}

-- Beira da calçada, em volta da quadra.
local MX, FRENTE, TRAS = 119.2, -87.7, 89.7
local JARDIM = 69.5 -- daqui para fora, jardim (heliponto a leste, bosque a oeste)
local BRONZE = World.latao:Lerp(World.preto, 0.5)
local CLARO = World.quartzo:Lerp(World.cinzaClaro, 0.35)

Praca.HELIPONTO = Vector3.new(95, 1.6, -49)

local function em(o: Kit.Obra, x: number, y: number, z: number, graus: number?): Kit.Obra
	return o:em(CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(graus or 0), 0))
end

local function lados(s: number, a: number, b: number): (number, number)
	return math.min(s * a, s * b), math.max(s * a, s * b)
end

---------------------------------------------------------------------------------------------
-- Peças usadas também dentro do prédio

-- Lâmpada que acende à noite; o grupo dela precisa de Praca.noite.
function Praca.luz(peca: BasePart, alcance: number, brilho: number)
	peca:SetAttribute("Lampada", true)
	local luz = Instance.new("PointLight")
	luz.Range = alcance
	luz.Brightness = brilho
	luz.Color = Color3.fromRGB(255, 226, 180)
	luz.Enabled = false
	luz.Parent = peca
end

function Praca.noite(grupo: Kit.Obra)
	CollectionService:AddTag(grupo.pai, Kit.TAG_LUZ)
end

-- Púlpito com microfones; quem fala fica em +Z.
function Praca.tribuna(o: Kit.Obra)
	o:caixa("Tribuna", -1.5, 1.5, 0, 3.6, -0.6, 0.6, World.marrom, Enum.Material.Wood)
	o:caixa("Tribuna", -1.8, 1.8, 3.6, 3.9, -0.8, 0.9, World.abeto, Enum.Material.Wood)
	o:disco("Brasao", 0, 2.1, -0.65, 1.4, 0.15, World.latao)
	for _, x in { -0.4, 0.4 } do
		o:enfeite("Microfone", x - 0.06, x + 0.06, 3.9, 5, -0.4, -0.28, World.preto)
	end
end

-- Mastro com a bandeira da cidade. `escala` 1 = de sala.
function Praca.bandeira(o: Kit.Obra, altura: number, escala: number?)
	local e = escala or 1
	o:coluna("Mastro", 0, 0, 0, altura, 0.18 * e + 0.08, World.latao, e > 1)
	o:coluna("Mastro", 0, 0, 0, 0.3, 1.1 * e, World.latao, false)
	local w, h = 2.6 * e, 1.8 * e
	local y = altura - 0.3 * e - h
	o:enfeite("Bandeira", 0.1, w, y, y + h, -0.08 * e, 0.08 * e, World.lima)
	local lado = h * 0.52
	local losango = o:em(CFrame.new(w / 2, y + h / 2, 0) * CFrame.Angles(0, 0, math.pi / 4))
	losango:enfeite("Bandeira", -lado / 2, lado / 2, -lado / 2, lado / 2, -0.11 * e, 0.11 * e, World.amarelo)
end

---------------------------------------------------------------------------------------------
-- Estátuas

local function pedestal(o: Kit.Obra, lx: number, lz: number, altura: number, texto: string)
	o:caixa("Pedestal", -lx / 2 - 0.4, lx / 2 + 0.4, 0, 0.6, -lz / 2 - 0.4, lz / 2 + 0.4, CLARO)
	o:caixa("Pedestal", -lx / 2, lx / 2, 0.6, altura, -lz / 2, lz / 2, World.quartzo, MARMORE)
	o:letreiro(texto, 0, altura * 0.55, -lz / 2, lx * 0.86, math.min(1.1, altura * 0.4), BRONZE, World.branco)
end

-- Dois guerreiros esguios abraçados, cada um com a sua haste (homenagem aos Candangos).
local function candangos(o: Kit.Obra)
	pedestal(o, 11, 4, 3, "OS CONSTRUTORES")
	for _, s in { -1, 1 } do
		local f = o:em(CFrame.new(s * 2.3, 3, 0))
		for _, x in { -0.75, 0.75 } do
			f:barra("Bronze", Vector3.new(x * 1.5, 0, 0), Vector3.new(x * 0.5, 7, 0), 0.7, 0.8, BRONZE)
		end
		f:caixa("Bronze", -1.1, 1.1, 6.6, 8, -0.45, 0.45, BRONZE)
		f:caixa("Bronze", -1.6, 1.6, 8, 11, -0.5, 0.5, BRONZE)
		f:enfeite("Bronze", -0.35, 0.35, 11, 11.8, -0.35, 0.35, BRONZE)
		f:caixa("Bronze", -0.8, 0.8, 11.8, 13.6, -0.6, 0.6, BRONZE)
		f:enfeite("Rosto", -0.3, 0.3, 12.3, 13.1, -0.64, -0.5, World.preto)
		-- braço de fora segura a haste; o de dentro abraça o outro
		f:barra("Bronze", Vector3.new(s * 1.5, 10.6, 0), Vector3.new(s * 3.1, 8.4, -0.3), 0.6, 0.6, BRONZE)
		f:barra("Bronze", Vector3.new(-s * 1.4, 10.6, 0), Vector3.new(-s * 2.9, 10, 0.3), 0.6, 0.6, BRONZE)
		f:barra("Haste", Vector3.new(s * 3.1, 0, -0.3), Vector3.new(s * 3.1, 16, -0.3), 0.3, 0.3, BRONZE)
	end
end

-- Figura sentada, de olhos vendados, com a espada no colo.
local function justica(o: Kit.Obra)
	pedestal(o, 9, 6, 2, "A JUSTIÇA")
	local f = o:em(CFrame.new(0, 2, 0))
	local pedra = World.quartzo
	f:caixa("Trono", -2.6, 2.6, 0, 4.4, -0.6, 2.6, pedra)
	f:caixa("Manto", -2, 2, 0, 4.6, -2.6, -0.6, pedra)
	f:caixa("Manto", -2, 2, 4.4, 5.4, -2.8, 1.6, pedra)
	f:caixa("Torso", -1.7, 1.7, 5.4, 10, 0, 1.6, pedra)
	f:caixa("Torso", -2.3, 2.3, 8.6, 10, -0.1, 1.7, pedra)
	for _, s in { -1, 1 } do
		f:barra("Braco", Vector3.new(s * 2.1, 9.4, 0.7), Vector3.new(s * 2.1, 6, -1), 0.8, 0.8, pedra)
	end
	f:enfeite("Pescoco", -0.5, 0.5, 10, 10.6, 0.3, 1.3, pedra)
	f:caixa("Cabeca", -0.95, 0.95, 10.6, 12.8, -0.1, 1.7, pedra)
	f:enfeite("Venda", -1, 1, 11.7, 12.2, -0.17, 1.75, World.cinza)
	f:enfeite("Espada", -4.4, 3, 5.5, 5.8, -1.9, -1.3, BRONZE)
	f:enfeite("Espada", 2.6, 2.9, 5.4, 5.9, -2.6, -0.6, BRONZE)
end

-- Figura histórica em pé, com um gesto diferente em cada uma.
local function figura(o: Kit.Obra, i: number)
	local nomes = { "A Fundadora", "O Engenheiro", "A Professora", "O Médico", "A Jornalista", "O Prefeito" }
	pedestal(o, 2.8, 2.8, 3.2, nomes[(i - 1) % #nomes + 1])
	local f = o:em(CFrame.new(0, 3.2, 0))
	if i % 2 == 1 then
		f:caixa("Bronze", -0.95, 0.95, 0, 3, -0.7, 0.7, BRONZE) -- saia ou casaco comprido
	else
		f:caixa("Bronze", -0.85, -0.1, 0, 3, -0.45, 0.45, BRONZE)
		f:caixa("Bronze", 0.1, 0.85, 0, 3, -0.45, 0.45, BRONZE)
	end
	f:caixa("Bronze", -1, 1, 3, 5.2, -0.5, 0.5, BRONZE)
	f:caixa("Bronze", -0.55, 0.55, 5.3, 6.5, -0.55, 0.55, BRONZE)
	local mao = if i % 3 == 0
		then Vector3.new(2, 6.6, -0.6)
		elseif i % 3 == 1 then Vector3.new(1.5, 4, -1.4)
		else Vector3.new(1.4, 3, 0)
	f:barra("Bronze", Vector3.new(1.2, 5, 0), mao, 0.5, 0.5, BRONZE)
	f:barra("Bronze", Vector3.new(-1.2, 5, 0), Vector3.new(-1.3, 2.9, 0), 0.5, 0.5, BRONZE)
	if i % 3 == 1 then
		f:enfeite("Livro", 0.6, 1.8, 3.7, 4.3, -1.9, -1.2, BRONZE)
	elseif i % 2 == 0 then
		f:enfeite("Chapeu", -0.9, 0.9, 6.4, 6.6, -0.9, 0.9, BRONZE)
		f:enfeite("Chapeu", -0.5, 0.5, 6.6, 7.2, -0.5, 0.5, BRONZE)
	end
end

---------------------------------------------------------------------------------------------
-- Frente: praça de concreto

-- Balizador baixo: ilumina o chão à noite.
local function balizador(g: Kit.Obra, x: number, y: number, z: number)
	g:caixa("Balizador", x - 0.3, x + 0.3, y, y + 2.4, z - 0.3, z + 0.3, World.cinza)
	local l = g:enfeite("Lampada", x - 0.32, x + 0.32, y + 1.8, y + 2.2, z - 0.32, z + 0.32, World.betula)
	Praca.luz(l, 14, 0.6)
end

local function agua(o: Kit.Obra, x0: number, x1: number, y: number, z0: number, z1: number)
	local p = o:enfeite("Agua", x0, x1, y - 0.1, y, z0, z1, World.azulClaro, Mat.glass)
	p.Transparency = 0.25
	p.Reflectance = 0.25
end

local function frente(o: Kit.Obra)
	-- em volta do prédio (por baixo dele descem as escadas para o Congresso)
	for _, r in Kit.recortar(-JARDIM, JARDIM, FRENTE, 48, { { -59, 59, -27, 43.6 } }) do
		o:caixa("Concreto", r[1], r[2], -1.3, 0.05, r[3], r[4], CLARO, CONCRETO)
	end
	-- caminho de mármore até a escadaria
	o:enfeite("Caminho", -11, 11, 0.05, 0.1, FRENTE, -40, World.quartzo, MARMORE)
	for _, s in { -1, 1 } do
		local a, b = lados(s, 11, 11.6)
		o:enfeite("Faixa", a, b, 0.05, 0.12, FRENTE, -40, World.cinza, MARMORE)
	end
	-- juntas do piso
	for i = 1, 3 do
		local z = FRENTE + i * 2.9
		o:enfeite("Junta", -JARDIM, JARDIM, 0.05, 0.08, z, z + 0.15, World.cinzaClaro)
	end
	o:lance(-30, 30, -40, -28, 0, 4.2, -1, World.quartzo)
	local g = o:grupo("Balizadores")
	for _, s in { -1, 1 } do
		-- espelho d'água
		local x0, x1 = lados(s, 17, 66)
		o:caixa("FundoDoEspelho", x0, x1, 0.05, 0.25, -75, -47, World.ciano)
		agua(o, x0 + 0.8, x1 - 0.8, 0.95, -74.2, -47.8)
		o:caixa("Borda", x0, x1, 0.05, 1.3, -75, -74.2, World.quartzo, MARMORE)
		o:caixa("Borda", x0, x1, 0.05, 1.3, -47.8, -47, World.quartzo, MARMORE)
		o:caixa("Borda", x0, x0 + 0.8, 0.05, 1.3, -74.2, -47.8, World.quartzo, MARMORE)
		o:caixa("Borda", x1 - 0.8, x1, 0.05, 1.3, -74.2, -47.8, World.quartzo, MARMORE)
		-- cascata ao lado da escadaria, que desce para o espelho
		for i = 0, 3 do
			local topo = 4.4 - i * 0.95
			local z = -28 - i * 3
			local a, b = lados(s, 30, 36)
			o:caixa("Cascata", a, b, -1, topo - 0.2, z - 3, z, World.quartzo, MARMORE)
			agua(o, a + 0.7, b - 0.7, topo, z - 3, z)
			local queda = o:enfeite("Queda", a + 0.7, b - 0.7, topo - 0.95, topo, z - 3.15, z - 3, World.branco)
			queda.Transparency = 0.4
			for _, m in { { a, a + 0.7 }, { b - 0.7, b } } do
				o:caixa("Cascata", m[1], m[2], -1, topo + 0.5, z - 3, z, World.quartzo, MARMORE)
			end
		end
		local a, b = lados(s, 30, 36)
		o:caixa("Canal", a, b, 0, 0.3, -47, -40, World.ciano)
		agua(o, a + 0.7, b - 0.7, 0.9, -47.8, -40)
		o:caixa("Canal", a, a + 0.7, 0, 1.3, -47, -40, World.quartzo, MARMORE)
		o:caixa("Canal", b - 0.7, b, 0, 1.3, -47, -40, World.quartzo, MARMORE)
		-- canteiros de flores encostados no terraço
		a, b = lados(s, 38, 58)
		Moveis.canteiro(em(o, (a + b) / 2, 0.05, -31), 19, 4, { World.amarelo, World.magenta, World.branco })
		o:caixa("CercaViva", a, b, 0.05, 2.6, -29, -28.1, World.folha, GRAMA)
		-- figuras históricas na beira do caminho
		for i = 0, 2 do
			figura(em(o, s * 14.2, 0.05, -71 + i * 10, s * 90), i * 2 + (if s > 0 then 2 else 1))
			balizador(g, s * 12.6, 0.1, -76 + i * 10)
		end
		balizador(g, s * 12.6, 0.1, -46)
		for _, z in { -84, -44 } do
			balizador(g, s * 67.6, 0.1, z)
		end
		for _, x in { 26, 58 } do
			Moveis.bancoDePraca(em(o, s * x, 0.05, -78.4))
		end
		Praca.bandeira(em(o, s * 62, 0.05, -42), 26, 3)
	end
	Praca.noite(g)
	candangos(em(o, -42, 0.05, -81.5))
	justica(em(o, 42, 0.05, -81.5))
end

---------------------------------------------------------------------------------------------
-- Lados: heliponto e bosque

local function gramado(o: Kit.Obra, s: number)
	local a, b = lados(s, JARDIM, MX)
	o:caixa("Gramado", a, b, -1.3, 0.35, FRENTE, 48, World.lima, GRAMA)
	local function cerca(x0: number, x1: number, z0: number, z1: number)
		local p, q = lados(s, x0, x1)
		o:caixa("CercaViva", p, q, 0.3, 2.8, z0, z1, World.folha, GRAMA)
	end
	-- a cerca-viva separa o jardim da praça da entrada
	cerca(JARDIM + 0.6, JARDIM + 2, FRENTE + 1, if s > 0 then -22 else -63)
	if s < 0 then
		cerca(JARDIM + 0.6, JARDIM + 2, -51, -22)
	end
	cerca(JARDIM + 2, MX - 0.6, FRENTE + 1, FRENTE + 2.4)
	cerca(MX - 2, MX - 0.6, FRENTE + 2.4, 46)
	-- caminho até a escada lateral do prédio
	local p, q = lados(s, 68.6, 99)
	o:caixa("Caminho", p, q, -1.2, 0.42, 12, 20, CLARO, CONCRETO)
	for i, t in { { 78, 4 }, { 88, 28 }, { 108, 26 }, { 80, 38 }, { 100, 41 }, { 111, 8 } } do
		Moveis.arvore(em(o, s * t[1], 0.35, t[2], i * 50), 15 + i % 3 * 2, 9)
	end
	Moveis.canteiro(em(o, s * 78, 0.35, 24), 12, 3, { World.amarelo, World.branco })
	Moveis.poste(em(o, s * 86, 0.35, 10.6), 10)
	Moveis.poste(em(o, s * 70.6, 0.35, 21.6), 10)
end

local function heliponto(o: Kit.Obra)
	local c = em(o, Praca.HELIPONTO.X, 0, Praca.HELIPONTO.Z)
	local y = Praca.HELIPONTO.Y
	local M = 18 -- meia largura da plataforma
	local azul = World.azulClaro
	-- plataforma quadrada, um pouco acima do jardim, com a borda de concreto
	c:caixa("Heliponto", -M - 0.8, M + 0.8, -1, y - 0.1, -M - 0.8, M + 0.8, World.cinzaClaro, CONCRETO)
	c:caixa("Heliponto", -M, M, 0, y, -M, M, azul)
	local function pinta(nome: string, x0: number, x1: number, z0: number, z1: number, cor: Color3)
		c:enfeite(nome, x0, x1, y, y + 0.05, z0, z1, cor)
	end
	-- linha branca da borda
	local b0, b1 = M - 1.7, M - 0.7
	for _, s in { -1, 1 } do
		local a, b = lados(s, b0, b1)
		pinta("Borda", a, b, -b1, b1, World.branco)
		pinta("Borda", -b0, b0, a, b, World.branco)
	end
	-- H
	for _, s in { -1, 1 } do
		local a, b = lados(s, 2, 3.6)
		pinta("H", a, b, -4.4, 4.4, World.branco)
	end
	pinta("H", -2, 2, -0.8, 0.8, World.branco)
	-- triângulo tracejado em volta do H, com a ponta (cheia) para a praça
	local ponta, base = Vector3.new(0, 0, -14.6), { Vector3.new(-13.4, 0, 10.4), Vector3.new(13.4, 0, 10.4) }
	local function traco(de: Vector3, ate: Vector3, t0: number, t1: number)
		local p, q = de:Lerp(ate, t0), de:Lerp(ate, t1)
		local f = c:em(CFrame.lookAt((p + q) / 2, q) + Vector3.new(0, y, 0))
		local m = (q - p).Magnitude / 2
		f:enfeite("Triangulo", -0.5, 0.5, 0, 0.05, -m, m, World.branco)
	end
	for _, canto in base do
		traco(ponta, canto, 0, 0.24)
		traco(ponta, canto, 0.36, 0.58)
		traco(ponta, canto, 0.7, 0.9)
	end
	for i = 0, 4 do
		traco(base[1], base[2], 0.06 + i * 0.19, 0.18 + i * 0.19)
	end
	-- peso máximo, no canto
	local peso = c:enfeite("Peso", 10.6, 15, y - 0.02, y + 0.05, 12.6, 15.4, azul)
	peso.Size = Vector3.new(peso.Size.Z, peso.Size.Y, peso.Size.X)
	peso.CFrame *= CFrame.Angles(0, -math.pi / 2, 0)
	Pecas.escrever(peso, "5 t", World.branco, { Enum.NormalId.Top })
	c:ponto("heliponto", 0, y + 1, 0)

	-- área de segurança no gramado: faixa azul e branca, com luzes nas bases
	local F, n = 21.4, 14
	local passo = 2 * F / n
	for lado = 0, 3 do
		local f = c:em(CFrame.Angles(0, lado * math.pi / 2, 0))
		for i = 0, n - 1 do
			local x = -F + i * passo
			-- a faixa abre para o caminho passar (lado do prédio)
			if lado ~= 2 or math.abs(x + passo / 2) > 4.6 then
				f:enfeite(
					"Faixa",
					x,
					x + passo,
					0.34,
					0.42,
					-F - 0.6,
					-F + 0.6,
					if i % 2 == 0 then azul else World.branco
				)
			end
		end
	end
	local g = c:grupo("LuzDoHeliponto")
	for lado = 0, 3 do
		local f = g:em(CFrame.Angles(0, lado * math.pi / 2, 0))
		for i, x in { -21.4, -12.8, -4.3, 4.3, 12.8 } do
			f:caixa("Base", x - 0.7, x + 0.7, 0.2, 0.62, -F - 0.7, -F + 0.7, World.cinzaClaro, CONCRETO)
			local l = f:enfeite("Lampada", x - 0.3, x + 0.3, 0.62, 1.15, -F - 0.3, -F + 0.3, World.laranja)
			if i == 1 or i == 3 then
				Praca.luz(l, 18, 0.8)
			else
				l:SetAttribute("Lampada", true)
			end
		end
	end
	Praca.noite(g)
	-- caminho de concreto até a lateral do prédio
	local cimento = World.cinzaClaro:Lerp(World.verde, 0.22)
	c:lance(-4, 4, M + 4.4, M + 0.8, 0.4, y, -1, World.cinzaClaro)
	o:caixa("Caminho", 91, 99, -1.2, 0.43, Praca.HELIPONTO.Z + M + 4.4, 12, cimento, CONCRETO)
	-- biruta
	local b = em(o, 113, 0.35, -20)
	b:coluna("Biruta", 0, 0, 0, 14, 0.4, World.branco)
	b:coluna("Biruta", 0, 0, 0, 0.5, 2, World.cinzaClaro, false)
	for i = 0, 3 do
		local r = 1 - i * 0.16
		b:enfeite(
			"Biruta",
			-0.3 - (i + 1) * 1.3,
			-0.3 - i * 1.3,
			13 - r - i * 0.2,
			13 + r - i * 0.2,
			-r,
			r,
			if i == 1 then World.branco else World.laranja
		)
	end
	-- jardim baixo em volta: flores perto da pista, árvores só nos cantos
	for i, t in { { 84, -76 }, { 106, -76 }, { 82, -23.4 }, { 104.6, -23.4 } } do
		Moveis.canteiro(
			em(o, t[1], 0.35, t[2]),
			if i < 3 then 13 else 8,
			2.6,
			if i % 2 == 0 then { World.vermelho, World.amarelo } else { World.magenta, World.branco }
		)
	end
	for i, t in { { 76, -80 }, { 75, -18 }, { 95, -81 }, { 113, -80 }, { 82, -5 }, { 107, -8 } } do
		Moveis.arvore(em(o, t[1], 0.35, t[2], i * 70), 13, 7)
	end
	Moveis.poste(em(o, 89.6, 0.35, -14), 9)
	Moveis.poste(em(o, 100.4, 0.35, -2), 9)
end

local function bosque(o: Kit.Obra)
	-- caminho que sai da praça da frente, contorna a fonte e desce até a lateral do prédio
	o:caixa("Caminho", -88, -69, -1.2, 0.42, -61, -53, CLARO, CONCRETO)
	o:coluna("Caminho", -95, -57, -1, 0.44, 26, CLARO).Material = CONCRETO
	o:caixa("Caminho", -99, -91, -1.2, 0.42, -46, 12, CLARO, CONCRETO)
	Moveis.fonte(em(o, -95, 0.44, -57), 10)
	for _, a in { 45, 135, 225 } do
		local t = math.rad(a)
		local p = Vector3.new(-95 - math.cos(t) * 10.4, 0.44, -57 - math.sin(t) * 10.4)
		Moveis.bancoDePraca(o:em(CFrame.lookAt(p, Vector3.new(-95, 0.44, -57))))
	end
	for i, t in
		{
			{ 76, -80 },
			{ 88, -78 },
			{ 101, -80 },
			{ 112, -72 },
			{ 112, -56 },
			{ 76, -44 },
			{ 84, -34 },
			{ 108, -40 },
			{ 76, -20 },
			{ 86, -12 },
			{ 105, -22 },
			{ 112, -8 },
		}
	do
		Moveis.arvore(em(o, -t[1], 0.35, t[2], i * 65), 15 + i % 4 * 2, 9 + i % 3)
	end
	Moveis.poste(em(o, -89.6, 0.35, -36), 10)
	Moveis.poste(em(o, -100.4, 0.35, -14), 10)
	Moveis.poste(em(o, -80, 0.35, -51), 10)
end

---------------------------------------------------------------------------------------------
-- Fundos: estacionamento dos funcionários

local function estacionamento(o: Kit.Obra)
	-- vista da rua: -Z é a Rua do Hotel
	local q = o:em(CFrame.Angles(0, math.pi, 0))
	q:caixa("Asfalto", -97, 97, -1.3, 0.02, -86.4, -48, World.cinza, Mat.street)
	for _, s in { -1, 1 } do
		local a, b = lados(s, 97, MX)
		q:caixa("Gramado", a, b, -1.3, 0.35, -TRAS, -48, World.lima, GRAMA)
		for i, z in { -54, -68, -82 } do
			Moveis.arvore(em(q, s * 108, 0.35, z, i * 60), 15, 9)
		end
		-- entrada de carros com a guia rebaixada
		a, b = lados(s, 77, 95)
		q:caixa("Entrada", a, b, -1.3, 0.03, -90.6, -86.4, World.cinza, Mat.street)
		q:enfeite("Entrada", a, b, -0.02, 0.03, -98, -90.6, World.cinzaClaro, CONCRETO)
		Pecas.cunha(
			q.pai,
			"GuiaRebaixada",
			Vector3.new(18, 0.7, 3),
			q.cf * CFrame.new(s * 86, -0.33, -99.5),
			World.cinzaClaro,
			CONCRETO,
			true
		)
		-- cancela aberta
		q:caixa("Cancela", s * 96 - 0.6, s * 96 + 0.6, 0, 3.6, -85.6, -84.4, World.amarelo)
		q:barra("Cancela", Vector3.new(s * 96, 3.2, -85), Vector3.new(s * 93.6, 15, -85), 0.4, 0.4, World.vermelho)
		q:ponto("cancela", s * 86, 1, -85)
		-- fileira encostada no prédio
		for i = 0, 8 do
			local x = s * (7 + i * 9.8)
			q:enfeite("Linha", x - 0.2, x + 0.2, 0.02, 0.06, -67, -49, World.branco)
			if i < 8 then
				Estacionamento.vaga(q, x + s * 4.9, -58, 1)
			end
		end
		a, b = lados(s, 0, 75.6)
		q:caixa("CercaViva", a, b, 0, 2.6, -88.6, -87, World.folha, GRAMA)
		q:caixa("Mureta", a, b, -1.3, 0.3, -TRAS, -86.4, CLARO, CONCRETO)
		for _, x in { 28, 60 } do
			Moveis.poste(em(q, s * x, 0.3, -86.6), 11)
		end
	end
	-- guarita
	local g = em(q, 101.5, 0.35, -83)
	g:caixa("Guarita", -2.6, 2.6, 0, 3.4, -2.6, 2.6, World.quartzo)
	g:vidro(-2.5, 2.5, 3.4, 7.4, -2.5, 2.5)
	g:caixa("Guarita", -3.4, 3.4, 7.4, 8, -3.4, 3.4, World.quartzo)
	-- faixa de pedestres até a escada dos fundos
	for i = 0, 5 do
		q:enfeite("Linha", -4, 4, 0.02, 0.06, -84.5 + i * 3, -83 + i * 3, World.branco)
	end
	q:caixa("Totem", 70, 75, 0, 8, -90, -89.4, World.quartzo)
	q:letreiro("P", 72.5, 6, -90, 3.4, 3.2, World.quartzo, World.azul)
	q:letreiro("Só funcionários", 72.5, 2.8, -90, 4.6, 1.4, World.quartzo, World.preto)
end

function Praca.construir(o: Kit.Obra)
	frente(o)
	gramado(o, 1)
	gramado(o, -1)
	heliponto(o:grupo("Heliponto"))
	bosque(o:grupo("Bosque"))
	estacionamento(o:grupo("Estacionamento"))
end

return Praca
