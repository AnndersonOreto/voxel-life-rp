--!strict
-- Terraço do Hotel (VOX-29): Salão de Jogos fechado a oeste e deck aberto a leste, com bar,
-- sofás em volta do fogo e mirante. Coordenadas da obra do Hotel (ver Hotel.luau).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Jogos = require(script.Parent.HotelJogos)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local LUZ = Style.Material.light
local TABUA = Enum.Material.WoodPlanks
local TECIDO = Enum.Material.Fabric

local Terraco = {}

local em = P.em
local ESCURO = Jogos.ESCURO
local OURO, BRANCO, CREME = M.OURO, M.BRANCO, M.CREME

-- Salão: x de -62 a 30, z de -30 a 20,5; pé-direito 13.
local X0, X1, Z0, Z1, ALTURA = -62, 30, -30, 20.8, 13

local function vidraca(o: Kit.Obra, eixo: string, pos: number, v: Kit.Vao)
	local f = o:naParede(eixo, pos, (v[1] + v[2]) / 2)
	local m = (v[2] - v[1]) / 2
	P.azulado(f, -m, m, v[3], v[4], -0.12, 0.12)
	local n = math.max(1, math.floor(m * 2 / 4.6))
	for i = 0, n do
		local x = -m + i * m * 2 / n
		f:enfeite("Montante", x - 0.14, x + 0.14, v[3], v[4], -0.35, 0.35, OURO)
	end
end

local function casca(o: Kit.Obra, y: number, nome: string)
	local y1 = y + ALTURA
	local norte = { { -60, -20, y + 5.6, y + 11 }, { -13, 13, y + 0.6, y + 11.6 } }
	local varanda = { -17.8, -13.8, y, y + 8.6 }
	o:parede("x", Z0, X0 - 0.5, X1 + 0.5, y, y1, 1, CREME, { norte[1], norte[2], varanda }, ESCURO)
	for _, v in norte do
		vidraca(o, "x", Z0, v)
	end
	o:portaNoVao("x", Z0, varanda, OURO, OURO, true, true)
	local oeste = { -28, 1, y + 3, y + 11 }
	o:parede("z", X0, Z0 + 0.5, Z1 - 0.5, y, y1, 1, CREME, { oeste }, ESCURO)
	vidraca(o, "z", X0, oeste)
	local deck, janela = { -10, -1.4, y, y + 9 }, { -27, -21.6, y + 3, y + 9 }
	o:parede("z", X1, Z0 + 0.5, Z1 - 0.5, y, y1, 1, ESCURO, { deck, janela }, CREME)
	o:portaNoVao("z", X1, deck, OURO, OURO, true)
	vidraca(o, "z", X1, janela)
	o:parede("x", Z1, X0 - 0.5, X1 + 0.5, y, y1, 1, ESCURO, nil, CREME)
	o:caixa("Telhado", X0 - 2, X1 + 2, y1, y1 + 1.2, Z0 - 2, Z1 + 2, BRANCO)
	o:enfeite("Cornija", X0 - 2.2, X1 + 2.2, y1 + 0.1, y1 + 0.9, Z0 - 2.2, Z0 - 2, OURO)
	o:enfeite("Cornija", X0 - 2.2, X1 + 2.2, y1 + 0.1, y1 + 0.9, Z1 + 2, Z1 + 2.2, OURO)
	o:enfeite("Cornija", X0 - 2.2, X0 - 2, y1 + 0.1, y1 + 0.9, Z0 - 2, Z1 + 2, OURO)
	o:enfeite("Cornija", X1 + 2, X1 + 2.2, y1 + 0.1, y1 + 0.9, Z0 - 2, Z1 + 2, OURO)

	-- letreiro do hotel no telhado, de frente para a rua: acende à noite
	local l = o:grupo("LetreiroDoHotel")
	local n = #nome
	for i = 1, n do
		local letra = string.sub(nome, i, i)
		if letra ~= " " then
			local x = -16 + (i - (n + 1) / 2) * -6.4
			-- de quem olha da rua, a primeira letra fica do lado de +x
			local p = l:letreiro(letra, x, y1 + 6, Z0 + 1, 5.6, 7.4, M.VINHO, World.betula)
			for _, g in p:GetChildren() do
				if g:IsA("SurfaceGui") then
					g.PixelsPerStud = 12
					g.LightInfluence = 0
				end
			end
			l:enfeite("Moldura", x - 3, x + 3, y1 + 2, y1 + 10, Z0 + 1, Z0 + 1.3, OURO)
			l:enfeite("Suporte", x - 0.15, x + 0.15, y1 + 1.2, y1 + 9, Z0 + 1.3, Z0 + 1.7, World.cinza)
		end
	end
	for _, x in { -40, -16, 8 } do
		PatioPecas.luz(
			l:enfeite("Lampada", x - 1, x + 1, y1 + 1.2, y1 + 1.6, Z0 - 1.4, Z0 - 0.8, World.betula),
			22,
			0.8
		)
	end
	PatioPecas.noite(l)
	for _, x in { -46, -34 } do
		o:caixa("ArCondicionado", x - 4, x + 4, y1 + 1.2, y1 + 5, 6, 13, World.cinzaClaro)
		o:coluna("Ventilador", x - 2, 9.5, y1 + 5, y1 + 5.2, 3.2, World.cinza, false)
		o:coluna("Ventilador", x + 2, 9.5, y1 + 5, y1 + 5.2, 3.2, World.cinza, false)
	end
end

local function salao(o: Kit.Obra, y: number)
	local teto = y + ALTURA
	local azul = World.azul:Lerp(World.preto, 0.35)
	P.piso(o, X0 + 0.5, X1 - 0.5, Z0 + 0.5, -1, y, azul, TECIDO)
	P.piso(o, X0 + 0.5, -17.3, -1, Z1 - 0.5, y, azul, TECIDO)
	P.piso(o, 17.3, X1 - 0.5, -1, Z1 - 0.5, y, azul, TECIDO)
	-- riscos coloridos no carpete
	local cores = { World.magenta, World.ciano, World.amarelo, World.roxo }
	for i = 0, 25 do
		local x, z = -59 + (i * 37 % 87), -28 + (i * 23 % 26)
		local p = o:enfeite("Risco", x - 0.9, x + 0.9, y + 0.06, y + 0.09, z - 0.15, z + 0.15, cores[i % 4 + 1])
		p.CFrame *= CFrame.Angles(0, i * 1.1, 0)
	end
	o:enfeite("Forro", X0 + 0.5, X1 - 0.5, teto - 0.1, teto, Z0 + 0.5, Z1 - 0.5, World.preto)
	-- fitas de luz no forro
	for i, z in { -26, -18, -10, -3 } do
		local cor = if i % 2 == 0 then World.ciano else World.magenta
		o:enfeite("Fita", X0 + 3, X1 - 3, teto - 0.35, teto - 0.1, z - 0.15, z + 0.15, cor, LUZ)
	end

	-- fliperamas: duas fileiras de costas uma para a outra
	local jogos = { "GALÁXIA", "CORRIDA", "NINJA", "BLOCOS", "PIRATA" }
	for i, nome in jogos do
		local x = -56.6 + (i - 1) * 3.7
		Jogos.fliperama(em(o, x, y, -19.6), cores[i % 4 + 1], nome)
		Jogos.fliperama(em(o, x, y, -16.2, 180), cores[(i + 1) % 4 + 1], jogos[(i + 1) % 5 + 1])
	end
	Jogos.hoquei(em(o, -31, y, -15))
	Jogos.hoquei(em(o, -23, y, -15))
	Moveis.sofa(em(o, -28, y, -27.8, 180), 9, World.ciano:Lerp(World.preto, 0.4))
	for i = 0, 2 do
		Jogos.basquete(em(o, -57 + i * 4.8, y, 0.8))
	end
	Jogos.danca(em(o, 12.6, y, -26.8, 180))

	-- Roda da Fortuna no meio, de frente para o elevador
	local palco = em(o, 0, y, -26, 180)
	palco:coluna("Palco", 0, 0, 0, 0.4, 15, World.roxo)
	palco:coluna("Palco", 0, 0, 0.3, 0.45, 13.6, M.VINHO, false)
	P.anel(palco, 7.4, 0.4, 0.15, 0.2, 24, World.amarelo, LUZ)
	Jogos.roda(em(palco, 0, 0.4, 0.4))
	em(o, 0, y + 11.4, Z0 + 9, 180):letreiro("GIRO DIÁRIO GRÁTIS", 0, 0, 0, 15, 1.7, World.roxo, World.amarelo)
	for _, x in { -7, 7 } do
		o:enfeite("Tirante", x - 0.08, x + 0.08, y + 12.2, teto, Z0 + 9, Z0 + 9.2, World.cinza)
	end

	-- prêmios, dardos e sinuca a leste
	local p = em(o, 23.4, y, -24.2, 180)
	p:caixa("Balcao", -4.6, 4.6, 0, 3.2, -0.8, 0.8, World.roxo)
	p:enfeite("Vitrine", -4.4, 4.4, 0.6, 2.8, -0.9, -0.8, World.vidroEscuro, Style.Material.glass)
	p:caixa("Tampo", -4.8, 4.8, 3.2, 3.5, -1.1, 1, World.preto)
	p:ponto("balcao_de_premios", 0, 3, -3.6, 180)
	local e = em(o, 23.4, y, -28.7, 180)
	for i = 0, 2 do
		e:caixa("Prateleira", -5, 5, 1.6 + i * 2.6, 1.9 + i * 2.6, -0.8, 0.8, World.preto)
		for k = 0, 4 do
			local x, h = -4 + k * 2, 1.9 + i * 2.6
			local cor = ({ World.rosa, World.azulClaro, World.amarelo, World.lima, World.laranja })[(k + i * 2) % 5 + 1]
			e:enfeite("Pelucia", x - 0.6, x + 0.6, h, h + 1.1, -0.5, 0.5, cor)
			e:enfeite("Pelucia", x - 0.45, x + 0.45, h + 1.1, h + 1.8, -0.4, 0.4, cor)
		end
	end
	em(o, 23.4, y + 10.6, -28.8, 180):letreiro("PRÊMIOS", 0, 0, 0, 9, 1.8, World.roxo, World.amarelo)
	Jogos.sinuca(em(o, 20, y, -13, 90))

	-- boliche: 3 pistas atrás, com os pinos a oeste
	for i = 0, 2 do
		Jogos.boliche(em(o, -29, y, 7.6 + i * 5, -90), 32, i + 1, ALTURA)
	end
	Jogos.bolas(em(o, -20, y, 2.4))
	Moveis.sofa(em(o, -33, y, 2.6), 9, World.magenta:Lerp(World.preto, 0.4))
	Moveis.mesaDeCentro(em(o, -33, y, -1), 4, 2)
	em(o, -32, y + 10.4, 4.4):letreiro("BOLICHE", 0, 0, 0, 12, 2, World.magenta, World.quartzo)
	for _, x in { -37, -27 } do
		o:enfeite("Tirante", x - 0.08, x + 0.08, y + 11.4, teto, 4.1, 4.3, World.cinza)
	end

	-- lanchonete atrás, a leste do núcleo
	M.balcaoDeBar(em(o, 21.9, y, 12), 8.4, 3, World.roxo, World.preto)
	M.garrafas(em(o, 23.4, y, Z1 - 1.2), 11.6, 9)
	o:ponto("lanchonete_do_salao", 21.9, y + 3, 7, 180)
	em(o, 23.4, y + 11, 11.4):letreiro("LANCHES", 0, 0, 0, 9, 1.6, World.ciano, World.quartzo)
	for _, x in { 20, 26.8 } do
		o:enfeite("Tirante", x - 0.08, x + 0.08, y + 11.8, teto, 11.1, 11.3, World.cinza)
	end
	Jogos.dardos(em(o, X1 - 0.5, y, 2.8, 90))

	for _, x in { -52, -32, -12, 8, 23 } do
		for _, z in { -22, -8 } do
			o:luminaria(x, teto - 0.1, z, 2.4, 2.4, 22, 0.17, true)
		end
	end
	for _, x in { -54, -40, -24 } do
		o:luminaria(x, teto - 0.1, 12, 2.4, 2.4, 20, 0.17, true)
	end
	o:luminaria(23, teto - 0.1, 14, 2.4, 2.4, 17, 0.17, true)
end

local function deck(o: Kit.Obra, y: number)
	o:enfeite("Deck", X1 + 0.5, 65.4, y, y + 0.08, -37.6, 27.6, World.carvalho, TABUA)
	o:enfeite("Deck", -65.4, X1 + 0.5, y, y + 0.08, -37.6, Z0 - 0.5, World.carvalho, TABUA)
	o:enfeite("Deck", -65.4, X1 + 0.5, y, y + 0.08, Z1 + 0.5, 27.6, World.carvalho, TABUA)
	-- guarda-corpo em toda a volta
	for _, z in { -37.2, 27.2 } do
		o:guarda("x", z, -65.2, 65.2, y, OURO)
	end
	for _, x in { -65.2, 65.2 } do
		o:guarda("z", x, -37.2, 27.2, y, OURO)
	end

	-- bar do terraço
	local b = em(o, 48, y, -29.6, 180)
	M.balcaoDeBar(b, 18, 6, M.MADEIRA, World.quartzo)
	M.garrafas(em(o, 48, y, -34.6, 180), 18, 6)
	for _, x in { 38.4, 57.6 } do
		for _, z in { -35.6, -26 } do
			o:caixa("Pilar", x - 0.4, x + 0.4, y, y + 10, z - 0.4, z + 0.4, BRANCO)
		end
	end
	o:caixa("Cobertura", 37, 59, y + 10, y + 10.8, -36.6, -25, BRANCO)
	o:enfeite("Forro", 37.4, 58.6, y + 9.9, y + 10, -36.2, -25.4, World.betula, TABUA)
	em(o, 48, y + 11.8, -25, 180):letreiro("SKY BAR", 0, 0, 0, 10, 1.8, M.VINHO, World.betula)
	o:ponto("bar_do_terraco", 48, y + 3, -24.6, 0)

	-- sofás em volta do fogo
	for _, z in { -10, 10 } do
		local f = em(o, 50, y, z)
		f:caixa("Fogo", -2.2, 2.2, 0, 1.4, -2.2, 2.2, World.pedra)
		f:enfeite("Brasa", -1.6, 1.6, 1.4, 1.5, -1.6, 1.6, World.preto)
		local g = f:grupo("Chama")
		PatioPecas.luz(g:enfeite("Lampada", -0.7, 0.7, 1.5, 2.6, -0.7, 0.7, World.laranja), 18, 0.25)
		g:enfeite("Chama", -0.35, 0.35, 2.6, 3.4, -0.35, 0.35, World.amarelo)
		PatioPecas.noite(g)
		Moveis.sofa(em(f, 0, 0, 5.6), 8, World.quartzo)
		Moveis.sofa(em(f, 0, 0, -5.6, 180), 8, World.quartzo)
		M.poltrona(em(f, 6, 0, 0, 90), M.VINHO)
	end
	for _, z in { -20, 0, 21 } do
		M.vasoDePalmeira(em(o, 61.6, y, z), z * 9)
	end
	M.vasoDePalmeira(em(o, 39.5, y, 22.5), 40)
	M.vasoDePalmeira(em(o, 39.5, y, -17), 200)
	-- mirante: lunetas nas pontas
	for _, p in { { 58, 24.6, 180 }, { -60, -35.4, 0 } } do
		local l = em(o, p[1], y, p[2], p[3])
		l:coluna("Luneta", 0, 0, 0, 3.6, 0.5, World.cinza)
		l:barra("Luneta", Vector3.new(0, 3.6, 0.9), Vector3.new(0, 4.4, -1.3), 0.8, 0.8, World.azul)
		l:ponto("mirante", 0, 3, 2.9, 0)
	end
	-- cordões de lâmpadas
	local g = o:grupo("Cordao")
	for _, x in { 33, 65 } do
		for _, z in { -11.5, 10 } do
			o:enfeite("Mastro", x - 0.15, x + 0.15, y, y + 11, z - 0.15, z + 0.15, World.cinza)
		end
	end
	for _, z in { -11.5, 10 } do
		local antes = Vector3.new(33, y + 11, z)
		for i = 1, 8 do
			local t = i / 8
			local agora = Vector3.new(33 + 32 * t, y + 11 - math.sin(t * math.pi) * 1.8, z)
			g:barra("Fio", antes, agora, 0.08, 0.08, World.preto)
			if i < 8 then
				local l = g:enfeite(
					"Lampada",
					agora.X - 0.25,
					agora.X + 0.25,
					agora.Y - 0.6,
					agora.Y,
					z - 0.25,
					z + 0.25,
					World.betula
				)
				if i == 4 then
					PatioPecas.luz(l, 24, 0.5)
				else
					l:SetAttribute("Lampada", true)
				end
			end
			antes = agora
		end
	end
	PatioPecas.noite(g)
end

function Terraco.construir(o: Kit.Obra, y: number, nome: string)
	casca(o:grupo("CascaDoSalao"), y, nome)
	salao(o:grupo("SalaoDeJogos"), y)
	deck(o:grupo("Deck"), y)
end

return Terraco
