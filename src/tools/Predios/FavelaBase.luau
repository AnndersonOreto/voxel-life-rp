--!strict
-- Base da facção (VOX-28): o prédio de tijolo e cimento, de quatro andares, no fim da viela mais alta da Favela.
-- Térreo com garagem e a oficina onde se fabricam armas; depósito; alojamento; e, no último, a
-- sala do Chefe, com o painel da facção e varanda para a cidade. Na laje, o posto do vigia.
-- y = 0 é o piso do térreo; a frente é -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Casa = require(script.Parent.FavelaCasa)
local Kit = require(script.Parent.Kit)
local LixoPecas = require(script.Parent.LixoPecas)
local Mapa = require(script.Parent.FavelaMapa)
local Moveis = require(script.Parent.Moveis)
local Q = require(script.Parent.FavelaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local TABUA = Enum.Material.WoodPlanks

local Base = {}

Base.ALTO = 12
Base.ANDARES = 4

local ALTO, LAJE, G = Base.ALTO, 0.8, 0.9
local W2, D2 = Mapa.BASE.largura / 2, Mapa.BASE.fundo / 2
local TIJOLO = World.terracota:Lerp(World.laranja, 0.12)
local CIMENTO = World.pedra:Lerp(World.arenito, 0.14)
local DENTRO = World.arenito:Lerp(World.pedra, 0.35)
local PEDRA = Q.PEDRA
-- a escada fica no fundo, à esquerda
local E0, E1 = -W2 + G + 3.2, -W2 + G + 3.2 + 11.5
local EZ0, EZ1 = D2 - G - 4.2, D2 - G

local function casca(o: Kit.Obra)
	local fundo = 0
	for _, q in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 }, { 0, 1 }, { 1, 0 }, { -1, 0 } } do
		local p = o.cf * Vector3.new(q[1] * (W2 + 3), 0, q[2] * (D2 + 3))
		fundo = math.min(fundo, Mapa.solo(p.X, p.Z) - o.cf.Position.Y)
	end
	o:caixa("Embasamento", -W2 - 0.5, W2 + 0.5, fundo - 6, -LAJE, -D2 - 0.5, D2 + 0.5, PEDRA)
	o:caixa("Laje", -W2 - 0.3, W2 + 0.3, -LAJE, 0, -D2 - 0.3, D2 + 0.3, PEDRA:Lerp(World.cinza, 0.15))
	for i = 0, Base.ANDARES - 1 do
		local y, topo = i * ALTO, (i + 1) * ALTO - LAJE
		local cor = if i == 0 then PEDRA:Lerp(World.cinza, 0.2) elseif i % 2 == 1 then TIJOLO else CIMENTO
		local dentro = if i == 0 then cor else DENTRO
		local frente: { Kit.Vao }
		if i == 0 then
			frente = { { -14, -3, y, y + 9.4 }, { 6, 9, y + 4.5, y + 7 }, { 12, 15, y + 4.5, y + 7 } }
		elseif i == 3 then
			frente = { { -13, -8, y, y + 8 }, { -5, 14, y + 2, y + 8.4 } }
		else
			frente = { { -10.4, -6, y, y + 7.6 }, { -1.5, 3.5, y + 3, y + 7.2 }, { 9, 14, y + 3, y + 7.2 } }
		end
		o:parede("x", -D2 + G / 2, -W2, W2, y, topo, G, cor, frente, dentro)
		for k, v in frente do
			if v[3] > y + 0.1 then
				Q.janela(o, "x", -D2 + G / 2, v, World.quartzo, -1)
			elseif i > 0 or k > 1 then
				o:portaNoVao("x", -D2 + G / 2, v, Q.ESCURA, World.quartzo)
			end
		end
		for _, lado in { -1, 1 } do
			local v: { Kit.Vao } = if i == 0 then {} else { { -8, -3.6, y + 3, y + 7.2 }, { 2, 6, y + 3, y + 7.2 } }
			local fora, outra = if lado < 0 then cor else dentro, if lado < 0 then dentro else cor
			o:parede("z", lado * (W2 - G / 2), -D2 + G, D2 - G, y, topo, G, fora, v, outra)
			for _, q in v do
				Q.janela(o, "z", lado * (W2 - G / 2), q, World.quartzo, lado)
			end
		end
		o:parede("x", D2 - G / 2, -W2, W2, y, topo, G, dentro, nil, cor)
		-- a escada vai até a laje
		Casa.lance(o, E0, E1, EZ0, EZ1, y, ALTO)
		o:laje(
			"Laje",
			-W2 - 0.3,
			W2 + 0.3,
			-D2 - 0.3,
			D2 + 0.3,
			topo,
			y + ALTO,
			PEDRA:Lerp(World.cinza, 0.15),
			{ { E0 + 2.2, E1, EZ0, EZ1 } }
		)
		o:caixa("Guarda", E0 + 2.2, E1 - 0.6, y + ALTO + 2.7, y + ALTO + 3, EZ0 - 0.3, EZ0, Q.ESCURA)
		o:enfeite("Balaustre", E0 + 2.2, E0 + 2.5, y + ALTO, y + ALTO + 3, EZ0 - 0.3, EZ0, Q.ESCURA)
		if i > 0 then
			Q.varanda(o:em(CFrame.new(0, y, -D2)), -W2 + 1, W2 - 1, 4.4, 0.15)
		end
		for _, x in { -9.5, 9.5 } do
			o:luminaria(x, topo, -4, 2.4, 1, 22, 0.4)
		end
		o:luminaria(4, topo, 9, 2.4, 1, 18, 0.34)
	end
	for _, x in { -W2 + 0.5, W2 - 0.5 } do
		for _, z in { -D2 + 0.5, D2 - 0.5 } do
			o:enfeite("PilarDeCanto", x - 0.7, x + 0.7, 0, Base.ANDARES * ALTO - LAJE, z - 0.7, z + 0.7, PEDRA)
		end
	end
	-- portão de correr, aberto
	o:caixa("Portao", -2.6, 7.6, 0, 9.4, -D2 - 0.75, -D2 - 0.35, World.cinza:Lerp(World.vermelho, 0.25))
	o:enfeite("TrilhoDoPortao", -14.4, 8, 9.4, 9.9, -D2 - 0.85, -D2, World.cinza)
	-- pátio até a viela, com um degrau
	o:caixa("Patio", -W2, W2, -5, -1, -D2 - 9, -D2, PEDRA:Lerp(World.arenito, 0.3), Enum.Material.Concrete)
	o:caixa("Degrau", -15, -2, -1, -0.45, -D2 - 2.4, -D2 - 0.3, PEDRA)
end

local function terreo(o: Kit.Obra)
	-- divisória: à esquerda a garagem e a escada; à direita, a oficina
	o:parede("z", 2, -D2 + G, D2 - G, 0, ALTO - LAJE, 0.6, World.tijolo, { { 1, 6, 0, 8 } })
	Q.moto(o:em(CFrame.new(-15.4, 0, -7) * CFrame.Angles(0, 0.2, 0)), World.vermelho)
	Q.moto(o:em(CFrame.new(-15.4, 0, 0) * CFrame.Angles(0, -0.15, 0)), World.preto)
	LixoPecas.tambor(o:em(CFrame.new(-0.4, 0, -11.6)), false)
	Q.caixote(o:em(CFrame.new(-0.2, 0, 11.4)), 3)
	Q.caixote(o:em(CFrame.new(-0.1, 2.4, 11.6) * CFrame.Angles(0, 0.3, 0)), 2.2)
	-- oficina: duas bancadas com painel de ferramentas, tornos e o estoque de peças
	for k, z in { -8.4, 0.2 } do
		local b = o:em(CFrame.new(W2 - G, 0, z) * CFrame.Angles(0, math.pi / 2, 0))
		b:caixa("Bancada", -3.6, 3.6, 2.8, 3.2, -2.8, 0, Q.MADEIRA, TABUA)
		b:caixa("Pe", -3.4, -2.8, 0, 2.8, -2.6, -0.2, World.cinza)
		b:caixa("Pe", 2.8, 3.4, 0, 2.8, -2.6, -0.2, World.cinza)
		b:enfeite("PainelDeFerramentas", -3.4, 3.4, 4.2, 8, -0.3, 0, World.cinza)
		for i = 0, 5 do
			local x = -2.8 + i * 1.1
			b:enfeite("Ferramenta", x - 0.15, x + 0.15, 4.8 + (i % 2) * 0.5, 7.2, -0.45, -0.3, World.cinzaClaro)
		end
		b:caixa("Torno", -2.8, -1.2, 3.2, 4.4, -2.2, -1, World.azul)
		b:enfeite("Cano", -0.6, 2.6, 3.25, 3.5, -1.8, -1.5, World.preto)
		b:enfeite("Peca", 0.4, 1.4, 3.22, 3.6, -1.1, -0.7, Q.ESCURA)
		b:enfeite("Luz", -1.6, 1.6, 8.3, 8.6, -1.4, -0.9, World.betula, Style.Material.light)
		b:ponto("bancada_de_armas", 0, 3, -4.4, 180):SetAttribute("numero", k)
	end
	o:caixa("Prensa", 5, 8.4, 0, 6.4, D2 - G - 3, D2 - G, World.verde:Lerp(World.cinza, 0.3))
	o:enfeite("Embolo", 6.2, 7.2, 3.4, 5.4, D2 - G - 3.4, D2 - G - 2.8, World.cinzaClaro)
	Q.engradado(o:em(CFrame.new(12.6, 0, D2 - G - 1.4)), World.verde)
	Q.engradado(o:em(CFrame.new(12.4, 1.5, D2 - G - 1.4)), Q.MADEIRA)
	LixoPecas.tambor(o:em(CFrame.new(16.4, 0, D2 - G - 1.8)), false)
end

local function deposito(o: Kit.Obra, y: number)
	local g = o:em(CFrame.new(0, y, 0))
	for _, x in { 6.5, 13.5 } do
		g:caixa("Estante", x - 1.2, x + 1.2, 0, 0.4, -9, 4, Q.ESCURA)
		for n = 1, 3 do
			g:caixa("Prateleira", x - 1.2, x + 1.2, n * 2.6 - 0.2, n * 2.6, -9, 4, Q.MADEIRA, TABUA)
		end
		for _, z in { -8.8, 3.8 } do
			g:caixa("Montante", x - 1.2, x + 1.2, 0, 8.6, z - 0.2, z + 0.2, Q.ESCURA)
		end
		for n = 0, 2 do
			for k = 0, 2 do
				local cor = ({ World.verde, Q.MADEIRA, World.cinza, World.marrom })[(n + k + x // 1) % 4 + 1]
				g:enfeite("Volume", x - 1, x + 1, n * 2.6 + 0.4, n * 2.6 + 2, -8 + k * 4, -5 + k * 4, cor)
			end
		end
	end
	for i = 0, 2 do
		Q.engradado(g:em(CFrame.new(-15, i * 1.5, -8) * CFrame.Angles(0, math.pi / 2, 0)), World.verde)
	end
	Q.engradado(g:em(CFrame.new(-15, 0, -2) * CFrame.Angles(0, math.pi / 2, 0)), Q.MADEIRA)
	g:caixa("Mesa", -1.6, 3, 2.6, 2.9, 7, 10, Q.MADEIRA, TABUA)
	g:enfeite("Pe", 0.4, 1, 0, 2.6, 8.2, 8.8, Q.ESCURA)
	g:enfeite("Balanca", 0, 1.4, 2.9, 3.5, 8, 9, World.cinzaClaro)
	g:ponto("deposito_da_faccao", 0.7, 3, 4.6, 180)
end

local function alojamento(o: Kit.Obra, y: number)
	local g = o:em(CFrame.new(0, y, 0))
	for k, z in { -9.5, -2.5, 4.5 } do
		local b = g:em(CFrame.new(W2 - G - 3.4, 0, z))
		for _, h in { 1, 5.2 } do
			b:caixa("Cama", -3.2, 3.2, h, h + 0.5, -1.7, 1.7, Q.MADEIRA, TABUA)
			b:enfeite("Colchao", -3.1, 3.1, h + 0.5, h + 1.1, -1.6, 1.6, World.quartzo)
			b:enfeite(
				"Colcha",
				-3.15,
				1.2,
				h + 0.6,
				h + 1.2,
				-1.65,
				1.65,
				Casa.CORES[(k * 3 + h // 1) % #Casa.CORES + 1]
			)
		end
		for _, x in { -3.1, 3.1 } do
			b:caixa("Montante", x - 0.2, x + 0.2, 0, 7.4, -1.8, 1.8, Q.ESCURA)
		end
	end
	for i = 0, 3 do
		g:caixa(
			"Armario",
			-W2 + G,
			-W2 + G + 1.8,
			0,
			7,
			-10 + i * 2.2,
			-7.9 + i * 2.2,
			World.cinza:Lerp(World.azul, 0.2)
		)
	end
	g:caixa("Mesa", -4, 3, 2.6, 2.9, -2.4, 1.4, Q.MADEIRA, TABUA)
	g:enfeite("Pe", -1.2, 0.2, 0, 2.6, -1, 0, Q.ESCURA)
	for _, q in { { -2.4, -4, 0 }, { 1.4, -4, 0 }, { -2.4, 3, 180 }, { 1.4, 3, 180 } } do
		Moveis.cadeira(g:em(CFrame.new(q[1], 0, q[2]) * CFrame.Angles(0, math.rad(q[3] + 180), 0)), Q.MADEIRA)
	end
end

local function chefe(o: Kit.Obra, y: number)
	local g = o:em(CFrame.new(0, y, 0))
	local vinho = World.vermelho:Lerp(World.preto, 0.25)
	g:caixa("Assoalho", -W2 + G, W2 - G, 0, 0.06, -D2 + G, EZ0 - 0.4, World.abeto, TABUA)
	Moveis.tapete(g:em(CFrame.new(7, 0.06, 0)), 17, 13, vinho)
	-- a mesa do Chefe olha para a escada; atrás dela, a cidade
	local m = g:em(CFrame.new(8, 0.06, -5.4) * CFrame.Angles(0, math.pi, 0))
	m:caixa("Mesa", -5, 5, 3, 3.5, -1.8, 1.8, Q.ESCURA, Enum.Material.Wood)
	m:caixa("Painel", -4.6, 4.6, 0, 3, -1.5, -1, World.marrom)
	m:caixa("Gaveteiro", -4.6, -2.6, 0, 3, -1, 1.5, World.marrom)
	m:caixa("Gaveteiro", 2.6, 4.6, 0, 3, -1, 1.5, World.marrom)
	m:enfeite("Friso", -4.6, 4.6, 2.5, 2.7, -1.6, -1.5, World.latao)
	m:enfeite("Tela", -1.6, 1.6, 4, 6, 0.2, 0.4, World.preto)
	m:enfeite("Suporte", -0.3, 0.3, 3.5, 4, 0.1, 0.5, World.cinza)
	m:caixa("Poltrona", -1.8, 1.8, 0.9, 2, 3, 5.6, vinho)
	m:caixa("Poltrona", -1.8, 1.8, 2, 7, 5.2, 6, vinho)
	m:enfeite("Moldura", -2, 2, 7, 7.4, 5.1, 6.1, World.latao)
	for _, x in { -2, 2 } do
		m:caixa("Braco", x - 0.4, x + 0.4, 2, 3.2, 3, 5.4, vinho:Lerp(World.preto, 0.3))
	end
	g:ponto("painel_da_faccao", 8, 3.2, -1.4, 0)
	for _, x in { 4.6, 11.4 } do
		Moveis.cadeira(g:em(CFrame.new(x, 0.06, 0.6)), Q.ESCURA)
	end
	-- mapa da ilha na parede do fundo, com alfinetes
	local q = g:em(CFrame.new(8, 0, D2 - G))
	q:enfeite("Quadro", -7, 7, 2.6, 9.4, -0.35, 0, World.marrom)
	q:enfeite("Mar", -6.6, 6.6, 3, 9, -0.42, -0.3, World.azulClaro:Lerp(World.cinza, 0.3))
	for _, t in
		{
			{ -5, 4.4, 3.8, 7.6 },
			{ -3.8, 5.2, 4.6, 8.4 },
			{ -1, 3, 3.4, 4.2 },
		}
	do
		q:enfeite("Ilha", t[1], t[2], t[3], t[4], -0.5, -0.38, World.verde:Lerp(World.arenito, 0.3))
	end
	for i, t in { { -3, 5 }, { -0.4, 6.4 }, { 2.2, 4.6 }, { 3.4, 7.4 } } do
		q:enfeite(
			"Alfinete",
			t[1] - 0.2,
			t[1] + 0.2,
			t[2] - 0.2,
			t[2] + 0.2,
			-0.75,
			-0.45,
			if i == 4 then World.amarelo else World.vermelho
		)
	end
	Moveis.sofa(g:em(CFrame.new(-W2 + G + 1.8, 0.06, -5) * CFrame.Angles(0, math.pi / 2, 0)), 8, vinho)
	Moveis.mesaDeCentro(g:em(CFrame.new(-11.4, 0.06, -5) * CFrame.Angles(0, math.pi / 2, 0)), 5, 2.4)
	g:caixa("Cofre", W2 - G - 3, W2 - G, 0, 4.4, 8.4, 11.6, World.cinza)
	g:enfeite("Volante", W2 - G - 3.2, W2 - G - 3, 1.8, 2.8, 9.5, 10.5, World.latao)
	g:ponto("cofre_da_faccao", W2 - G - 5, 3, 10, -90)
	Moveis.planta(g:em(CFrame.new(W2 - 2.8, 0, -11.6)), 5)
end

local function laje(o: Kit.Obra)
	local g = o:em(CFrame.new(0, Base.ANDARES * ALTO, 0))
	for _, q in { { "x", -D2 }, { "x", D2 } } do
		g:parede(q[1] :: string, q[2] :: number, -W2, W2, 0, 3.4, 0.8, TIJOLO)
	end
	for _, x in { -W2, W2 } do
		g:parede("z", x, -D2, D2, 0, 3.4, 0.8, TIJOLO)
	end
	-- posto do vigia: cobertura de telha e sacos de areia
	for _, x in { 4, 15 } do
		for _, z in { -12.6, -4 } do
			g:caixa("Esteio", x - 0.3, x + 0.3, 0, 8, z - 0.3, z + 0.3, Q.MADEIRA, Enum.Material.Wood)
		end
	end
	Q.telhado(g:em(CFrame.new(9.5, 0, -8.3)), 12, 9, 7.2, -5)
	for i = 0, 5 do
		local x = 4.6 + i * 1.9
		g:caixa("SacoDeAreia", x - 0.9, x + 0.9, 3.4, 4.2, -D2 - 0.6, -D2 + 0.6, World.arenito)
	end
	Q.caixaDagua(g:em(CFrame.new(15.4, 0, 9)))
	Q.caixaDagua(g:em(CFrame.new(15.4, 0, 4)))
	Q.antena(g:em(CFrame.new(9.6, 0, 11)))
	g:ponto("vigia_da_faccao", 9.6, 3, -9.6, 0)
end

function Base.construir(modelo: Model, _cf: CFrame)
	local b = Mapa.BASE
	local o = Kit.nova(modelo, CFrame.new(b.x, b.y, b.z) * CFrame.Angles(0, b.angulo, 0))
	casca(o:grupo("Paredes"))
	terreo(o:grupo("Terreo"))
	deposito(o:grupo("Deposito"), ALTO)
	alojamento(o:grupo("Alojamento"), ALTO * 2)
	chefe(o:grupo("SalaDoChefe"), ALTO * 3)
	laje(o:grupo("Vigia"))
end

-- Lugares a que se chega a pé, em coordenadas do mundo.
function Base.lugares(): { [string]: Vector3 }
	local b = Mapa.BASE
	local cf = CFrame.new(b.x, b.y, b.z) * CFrame.Angles(0, b.angulo, 0)
	return {
		base_garagem = cf * Vector3.new(-8, 0, -6),
		base_oficina = cf * Vector3.new(8, 0, -4),
		base_deposito = cf * Vector3.new(0, ALTO, 0),
		base_alojamento = cf * Vector3.new(6, ALTO * 2, 8),
		base_chefe = cf * Vector3.new(8, ALTO * 3, 4),
		base_vigia = cf * Vector3.new(9, ALTO * 4, 0),
	}
end

return Base
