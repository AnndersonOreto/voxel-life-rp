--!strict
-- Gare da Estação Centro (VOX-29): plataformas dos dois lados dos trilhos, cobertura em arco
-- de ferro e vidro, passarela por cima da linha e a extensão ao ar livre, com marquise.
-- Mesmas coordenadas de EstacaoCentro: trilhos em z = 0, rua em +z.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local E = require(script.Parent.EstacaoPecas)
local HotelMoveis = require(script.Parent.HotelMoveis)
local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em

local Gare = {}

Gare.MEIA = 142 -- a gare vai de x = -MEIA a MEIA
Gare.FIM = 300 -- fim das plataformas, na extensão
Gare.BEIRA = 5.5 -- do eixo do trilho à beira da plataforma
Gare.PAREDE = 22 -- meio das paredes dos dois lados
Gare.PASSARELA = { 60, 67 } -- x da passarela
Gare.TAG_BARREIRA = "BarreiraDoTrilho"
-- portais { centro, meia largura } em cada parede (os mesmos de EstacaoPredio): na frente
-- deles o arco nasce de uma mísula na parede, sem coluna no caminho
Gare.PORTAIS = {
	[1] = { { -125, 4.5 }, { -95, 4 }, { -58, 4 }, { -16, 5 }, { 0, 5 }, { 16, 5 }, { 86, 4 }, { 125, 4 } },
	[-1] = { { -46, 4.5 }, { -16, 4.5 }, { 10, 4.5 }, { 26, 4.5 } },
}
Gare.DESCIDA = { 214, 224 } -- escada da plataforma para o jardim

local PISO = E.PLATAFORMA
local MEIA, FIM, BEIRA = Gare.MEIA, Gare.FIM, Gare.BEIRA
local NASCE, RAIO, SOBE = 20, 21.6, 13 -- onde o arco nasce, meia largura e altura dele
local GOMOS = 12
local VAOS = 16
local TABULEIRO = 16.2

local function no(i: number): (number, number)
	local a = math.pi * i / GOMOS
	return -RAIO * math.cos(a), NASCE + SOBE * math.sin(a)
end

---------------------------------------------------------------------------------------------
-- Plataformas

local function plataforma(o: Kit.Obra, s: number)
	local g = o:grupo("Plataforma")
	local function faixa(
		nome: string,
		x0: number,
		x1: number,
		a: number,
		b: number,
		y0: number,
		y1: number,
		cor: Color3,
		mat: Enum.Material?,
		enfeite: boolean?
	)
		local z0, z1 = P.lados(s, a, b)
		g:caixa(nome, x0, x1, y0, y1, z0, z1, cor, mat, not enfeite)
	end
	faixa("Plataforma", -MEIA, FIM, BEIRA, 21.5, -2.6, PISO, E.PISO, Mat.plaza)
	faixa("Beira", -MEIA, FIM, BEIRA - 0.25, BEIRA + 1.3, PISO - 0.5, PISO + 0.04, E.PEDRA)
	faixa("PisoTatil", -MEIA, FIM, BEIRA + 1.7, BEIRA + 2.9, PISO, PISO + 0.07, World.amarelo, nil, true)
	faixa("Friso", -MEIA, MEIA, 20.6, 21.5, PISO, PISO + 0.05, E.PEDRA2, nil, true)
end

local function mobilia(o: Kit.Obra, s: number)
	local g = o:grupo("MobiliaDaPlataforma")
	-- gare: bancos, placas e lixeiras (longe da passarela e das portas)
	local bancos = if s > 0 then { -112, -78, -34, 34, 104 } else { -108, -76, -31, 0, 90, 122 }
	for _, x in bancos do
		E.bancoDuplo(em(g, x, PISO, s * 15), 9)
		E.lixeira(em(g, x + 6.4, PISO, s * 15))
	end
	for _, x in { -92, 112 } do
		E.placa(em(g, x, PISO, s * 18.6), "CENTRO")
	end
	-- extensão
	for i, x in { 160, 178, 196, 238, 256, 274, 290 } do
		if i % 2 == 1 then
			E.bancoDuplo(em(g, x, PISO, s * 17.6), 8)
		else
			E.placa(em(g, x, PISO, s * 19), "CENTRO")
		end
	end
	for _, x in { 187, 247 } do
		E.relogio(em(g, x, PISO + 8.6, s * 13.5 - 3), 2.6)
		E.lixeira(em(g, x, PISO, s * 18))
	end
	if s > 0 then
		HotelMoveis.carrinhoDeMalas(em(g, -40, PISO, 18.5, 90))
	end
	for i, x in { -120, -60, 0, 80, 170, 250 } do
		local p = g:ponto("embarque", x, PISO + 3, s * 10, if s > 0 then 0 else 180)
		p:SetAttribute("plataforma", if s > 0 then 1 else 2)
		p:SetAttribute("lugar", i)
	end
end

---------------------------------------------------------------------------------------------
-- Cobertura em arco

local function arcos(o: Kit.Obra)
	local g = o:grupo("Cobertura")
	local passo = 2 * MEIA / VAOS
	for k = 0, VAOS do
		local x = -MEIA + k * passo
		local ponta = k == 0 or k == VAOS
		local grosso = if ponta then 1.8 else 0.8
		for i = 0, GOMOS - 1 do
			local z0, y0 = no(i)
			local z1, y1 = no(i + 1)
			g:barra("Arco", Vector3.new(x, y0 - 0.6, z0), Vector3.new(x, y1 - 0.6, z1), grosso, 1.3, E.FERRO)
		end
		-- tirante e pendurais
		local z3, y3 = no(2)
		g:barra("Tirante", Vector3.new(x, y3 - 0.8, z3), Vector3.new(x, y3 - 0.8, -z3), 0.22, 0.22, E.FERRO)
		for _, i in { 4, 6, 8 } do
			local z, y = no(i)
			g:barra("Tirante", Vector3.new(x, y3 - 0.8, z), Vector3.new(x, y - 1, z), 0.18, 0.18, E.FERRO)
		end
		for _, s in { -1, 1 } do
			local livre = true
			for _, p in Gare.PORTAIS[s] do
				livre = livre and math.abs(x - p[1]) > p[2] + 1.2
			end
			if not livre then
				local z0, z1 = P.lados(s, 20.2, 21.5)
				g:caixa("Misula", x - 0.7, x + 0.7, 18.6, NASCE + 0.3, z0, z1, E.PEDRA)
				z0, z1 = P.lados(s, 20.8, 21.5)
				g:enfeite("Misula", x - 0.5, x + 0.5, 17.2, 18.6, z0, z1, E.PEDRA)
				continue
			end
			g:caixa("Base", x - 0.7, x + 0.7, PISO, PISO + 1.8, s * 20.8 - 0.7, s * 20.8 + 0.7, E.PEDRA)
			g:coluna("Coluna", x, s * 20.8, PISO + 1.8, NASCE, 0.8, E.FERRO)
			g:coluna("Capitel", x, s * 20.8, 14.6, 15.2, 1.3, E.FERRO, false)
			g:barra("MaoFrancesa", Vector3.new(x, 15, s * 20.8), Vector3.new(x, 24.2, s * 17.4), 0.4, 0.5, E.FERRO)
		end
	end
	for i = 0, GOMOS - 1 do
		local z0, y0 = no(i)
		local z1, y1 = no(i + 1)
		local de, ate = Vector3.new(0, y0, z0), Vector3.new(0, y1, z1)
		local vidro = i >= 3 and i < GOMOS - 3
		local p = Pecas.nova(
			g.pai,
			if vidro then "Vidraca" else "Telha",
			Vector3.new(2 * MEIA, 0.35, (ate - de).Magnitude + 0.05),
			g.cf * CFrame.lookAt((de + ate) / 2, ate),
			if vidro then World.vidro else World.cinza,
			if vidro then Mat.glass else Mat.built,
			true
		)
		if vidro then
			p.Transparency = 0.55
			p.CastShadow = false
		end
	end
	-- terças: correm a gare inteira, nas emendas
	for i = 1, GOMOS - 1 do
		local z, y = no(i)
		g:enfeite("Terca", -MEIA - 0.4, MEIA + 0.4, y - 0.35, y + 0.35, z - 0.25, z + 0.25, E.FERRO)
	end
	-- caixilhos do vidro, entre um arco e outro
	for k = 0, VAOS - 1 do
		local x = -MEIA + (k + 0.5) * passo
		for i = 3, GOMOS - 4 do
			local z0, y0 = no(i)
			local z1, y1 = no(i + 1)
			g:barra("Caixilho", Vector3.new(x, y0, z0), Vector3.new(x, y1, z1), 0.2, 0.55, E.FERRO)
		end
	end
	for _, s in { -1, 1 } do
		g:enfeite("Calha", -MEIA, MEIA, NASCE - 0.3, NASCE + 0.6, s * 22 - 0.7, s * 22 + 0.7, E.FERRO)
	end
end

-- Leque de vidro numa ponta da gare, acima da viga; por baixo passam o trem e as pessoas.
local function leque(o: Kit.Obra, x: number)
	local g = o:grupo("Leque")
	local base = 17.6
	g:caixa("Viga", x - 0.7, x + 0.7, 16, base, -21.6, 21.6, E.FERRO)
	local function vidro(p: BasePart)
		p.Transparency = 0.5
		p.CastShadow = false
	end
	for i = 0, GOMOS - 1 do
		local z0, y0 = no(i)
		local z1, y1 = no(i + 1)
		local lo, hi = math.min(y0, y1), math.max(y0, y1)
		vidro(g:caixa("Vidro", x - 0.1, x + 0.1, base, lo, z0, z1, World.vidro, Mat.glass))
		local s = if y1 > y0 then 1 else -1
		vidro(
			Pecas.cunha(
				g.pai,
				"Vidro",
				Vector3.new(0.2, hi - lo, z1 - z0),
				g.cf * CFrame.new(x, (lo + hi) / 2, (z0 + z1) / 2) * CFrame.Angles(0, if s > 0 then 0 else math.pi, 0),
				World.vidro,
				Mat.glass,
				true
			)
		)
	end
	for i = 1, GOMOS - 1 do
		local z, y = no(i)
		g:barra("Caixilho", Vector3.new(x, base, z * 0.16), Vector3.new(x, y - 0.6, z), 0.35, 0.35, E.FERRO)
	end
	for _, r in { 0.4, 0.72 } do
		for i = 0, GOMOS - 1 do
			local z0, y0 = no(i)
			local z1, y1 = no(i + 1)
			local a = Vector3.new(x, base + (y0 - base) * r, z0 * r)
			local b = Vector3.new(x, base + (y1 - base) * r, z1 * r)
			g:barra("Caixilho", a, b, 0.35, 0.35, E.FERRO)
		end
	end
end

-- Paredes da ponta oeste: fecham as plataformas e deixam só o vão do trem.
local function pontaOeste(o: Kit.Obra)
	local g = o:grupo("PontaOeste")
	for _, s in { -1, 1 } do
		local z0, z1 = P.lados(s, 7.6, 22.5)
		local c = s * 15
		g:parede("z", -MEIA, z0, z1, -2.6, 16, 1.2, E.TIJOLO, { E.vaoEmArco(c, 3.4, 5, 10) })
		E.janela(g, "z", -MEIA, c, 3.4, 5, 10, E.TIJOLO)
		z0, z1 = P.lados(s, 6.8, 8.8)
		g:caixa("Pilar", -MEIA - 1.1, -MEIA + 1.1, -2.6, 16, z0, z1, E.PEDRA)
		z0, z1 = P.lados(s, 20.6, 23)
		g:caixa("Pilar", -MEIA - 1.1, -MEIA + 0.8, -2.6, NASCE + 1, z0, z1, E.PEDRA)
		z0, z1 = P.lados(s, 8.8, 20.6)
		g:enfeite("Rodape", -MEIA - 0.9, -MEIA + 0.9, -2.6, 3.6, z0, z1, E.PEDRA2)
	end
end

---------------------------------------------------------------------------------------------
-- Passarela

local function passarela(o: Kit.Obra)
	local g = o:grupo("Passarela")
	local x0, x1 = Gare.PASSARELA[1], Gare.PASSARELA[2]
	local de = x0 - 24
	g:caixa("Tabuleiro", x0, x1, TABULEIRO - 0.6, TABULEIRO, -21, 21, E.MADEIRA, Mat.boardwalk)
	for _, x in { x0, x1 } do
		g:enfeite("Viga", x - 0.3, x + 0.3, TABULEIRO - 1.5, TABULEIRO + 0.2, -21, 21, E.FERRO)
	end
	E.guarda(em(g, x1, 0, 21, 90), 42, TABULEIRO)
	E.guarda(em(g, x0, 0, 15.6, 90), 31.2, TABULEIRO)
	for _, s in { -1, 1 } do
		E.guarda(em(g, x0, 0, s * 21), x1 - x0, TABULEIRO)
		em(g, de, 0, s * 18.3, 90):lance(-2.7, 2.7, 0, 24, PISO, TABULEIRO, nil, E.PEDRA2)
		-- corrimãos inclinados dos dois lados da escada
		for _, z in { 15.5, 21 } do
			local a, b = Vector3.new(de, PISO, s * z), Vector3.new(x0, TABULEIRO, s * z)
			for _, h in { 1.9, 3.5 } do
				g:barra("Corrimao", a + Vector3.new(0, h, 0), b + Vector3.new(0, h, 0), 0.25, 0.25, E.FERRO)
			end
			g:barra("Banzo", a - Vector3.new(0, 0.4, 0), b - Vector3.new(0, 0.4, 0), 0.4, 1.5, E.FERRO)
			for i = 0, 6 do
				local p = a:Lerp(b, i / 6)
				g:enfeite("Balaustre", p.X - 0.14, p.X + 0.14, p.Y, p.Y + 3.5, p.Z - 0.14, p.Z + 0.14, E.FERRO)
			end
			local folha = Pecas.viga(
				g.pai,
				"Folha",
				g.cf:PointToWorldSpace(a + Vector3.new(0, 2.4, 0)),
				g.cf:PointToWorldSpace(b + Vector3.new(0, 2.4, 0)),
				0.2,
				2.8,
				E.FERRO,
				Mat.built,
				true
			)
			if folha then
				folha.Transparency = 1
				folha.CastShadow = false
			end
		end
		-- pilares de ferro que seguram o tabuleiro
		for _, x in { x0 + 0.5, x1 - 0.5 } do
			for _, z in { 10.8, 20.6 } do
				g:coluna("Pilar", x, s * z, PISO, TABULEIRO - 0.6, 0.7, E.FERRO)
			end
		end
	end
end

---------------------------------------------------------------------------------------------
-- Extensão ao ar livre

local function extensao(o: Kit.Obra)
	local g = o:grupo("Extensao")
	for _, s in { -1, 1 } do
		E.marquise(em(g, 0, 0, s * 13.5), MEIA + 2, FIM - 2, 7, PISO)
	end
	-- plataforma da rua: guarda-corpo, com a escada para o jardim
	local a, b = Gare.DESCIDA[1], Gare.DESCIDA[2]
	E.guarda(em(g, MEIA + 0.6, 0, 21.2), a - MEIA - 0.6, PISO)
	E.guarda(em(g, b, 0, 21.2), FIM - b, PISO)
	em(g, 0, 0, 0):lance(a, b, 21.5, 25.1, PISO, E.CHAO, -2.6, E.PEDRA2)
	-- plataforma do norte: muro e grade nas costas
	E.grade(em(g, MEIA + 0.5, 0, -21.4), FIM - MEIA, -2.6, 3.4, 8.4)
	-- fim das plataformas
	E.grade(em(g, FIM + 0.7, 0, 53, 90), 44.8, -2.6, 3.4, 8.4)
	E.grade(em(g, FIM + 0.7, 0, -8.2, 90), 13.2, -2.6, 3.4, 8.4)
end

-- Folha invisível atravessada nos trilhos, nas duas pontas: fecha a estação para quem anda
-- pela linha. A história do trem desliga a colisão dela para quem está a bordo.
local function barreiras(o: Kit.Obra)
	for _, x in { -MEIA, FIM + 0.7 } do
		local p = o:caixa("BarreiraDoTrilho", x - 0.5, x + 0.5, -2, 16, -7, 7, World.branco)
		p.Transparency = 1
		p.CastShadow = false
		p.CanQuery = false
		CollectionService:AddTag(p, Gare.TAG_BARREIRA)
	end
end

local function luzes(o: Kit.Obra)
	local g = o:grupo("LuzesDaGare")
	for _, s in { -1, 1 } do
		for k = 0, 7 do
			local x = -MEIA + 17.75 + k * 35.5
			E.pendente(g, x, 14.6, s * 13, 9.5, 30, 0.35)
		end
		for k = 0, 5 do
			local x = MEIA + 14 + k * 25
			E.pendente(g, x, 11.8, s * 13.5 - 3.5, 1.4, 24, 0.35)
		end
	end
	PatioPecas.noite(g)
end

function Gare.construir(o: Kit.Obra)
	for _, s in { -1, 1 } do
		plataforma(o, s)
		mobilia(o, s)
	end
	arcos(o)
	leque(o, -MEIA)
	leque(o, MEIA)
	pontaOeste(o)
	passarela(o)
	extensao(o)
	barreiras(o)
	luzes(o)
end

return Gare
