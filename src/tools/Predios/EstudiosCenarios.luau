--!strict
-- Cenários ao ar livre dos Estúdios Voxel (VOX-29): a cidade cenográfica (uma rua colonial só
-- de fachadas, com as escoras aparecendo por trás) e a arena das provas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local E = require(script.Parent.EstudiosPecas)
local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local PracaPecas = require(script.Parent.PracaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light
local LENHO = Enum.Material.WoodPlanks

local em, cx = P.em, P.cx

local Cenarios = {}

---------------------------------------------------------------------------------------------
-- Cidade cenográfica: 104 x 48, a rua corre em x

type Casa = { largura: number, altura: number, parede: Color3, cor: Color3, tipo: string }

local CAL = World.quartzo
local NORTE: { Casa } = {
	{ largura = 18, altura = 15, parede = CAL, cor = World.azul, tipo = "sobrado" },
	{ largura = 14, altura = 10, parede = World.amarelo:Lerp(CAL, 0.35), cor = World.verde, tipo = "casa" },
	{ largura = 22, altura = 18, parede = World.rosa:Lerp(CAL, 0.45), cor = World.quartzo, tipo = "teatro" },
	{ largura = 14, altura = 10.6, parede = CAL, cor = World.vermelho, tipo = "casa" },
	{ largura = 18, altura = 15.4, parede = World.azulClaro:Lerp(CAL, 0.5), cor = World.azul, tipo = "sobrado" },
}
local SUL: { Casa } = {
	{ largura = 16, altura = 10, parede = World.laranja:Lerp(CAL, 0.4), cor = World.marrom, tipo = "venda" },
	{ largura = 18, altura = 15, parede = CAL, cor = World.verde, tipo = "sobrado" },
	{ largura = 16, altura = 10.4, parede = World.lima:Lerp(CAL, 0.5), cor = World.quartzo, tipo = "casa" },
	{ largura = 18, altura = 15.2, parede = World.amarelo:Lerp(CAL, 0.45), cor = World.vermelho, tipo = "sobrado" },
	{ largura = 16, altura = 10, parede = CAL, cor = World.azulClaro, tipo = "venda" },
}

local function abertura(o: Kit.Obra, x: number, y: number, l: number, h: number, cor: Color3, porta: boolean)
	local m = l / 2
	o:enfeite("Moldura", x - m - 0.35, x + m + 0.35, y - (if porta then 0 else 0.35), y + h + 0.4, -0.25, 0, cor)
	o:enfeite(
		if porta then "PortaFalsa" else "JanelaFalsa",
		x - m,
		x + m,
		y,
		y + h,
		-0.35,
		-0.25,
		cor:Lerp(World.preto, if cor == World.quartzo then 0.55 else 0.35),
		LENHO
	)
	o:enfeite("Folha", x - 0.08, x + 0.08, y, y + h, -0.42, -0.35, cor)
end

-- Uma fachada de cenário: parede fina na frente, escoras de madeira atrás (+Z).
local function fachada(o: Kit.Obra, c: Casa)
	local m, h = c.largura / 2, c.altura
	o:caixa("Fachada", -m, m, 0, h, 0, 0.6, c.parede)
	o:caixa("Compensado", -m + 0.1, m - 0.1, 0, h - 0.1, 0.6, 0.8, World.betula, LENHO)
	o:enfeite("Rodape", -m, m, 0, 1.6, -0.15, 0, c.cor)
	for _, x in { -m, m - 0.7 } do
		o:enfeite("Cunhal", x, x + 0.7, 0, h, -0.2, 0, c.cor)
	end
	-- beiral com telhas, só a ponta do telhado
	if c.tipo == "teatro" then
		o:frontao(-m, m, h, h + 5, 0, 0.6, c.parede)
		o:enfeite("Cornija", -m - 0.3, m + 0.3, h - 0.6, h + 0.1, -0.7, 0.6, c.cor)
	else
		local t = o:em(CFrame.new(0, h + 0.7, 0.4) * CFrame.Angles(math.rad(24), 0, 0))
		t:caixa("Telhado", -m - 0.2, m + 0.2, -0.3, 0.2, -2.2, 2.4, World.terracota)
		for i = 0, math.floor(c.largura / 1.5) do
			local x = -m + i * 1.5
			t:enfeite("Telha", x - 0.3, x + 0.3, 0.2, 0.5, -2.3, 2.4, World.terracota:Lerp(World.laranja, 0.25))
		end
	end
	local n = if c.largura > 17 then 3 else 2
	local passo = c.largura / n
	for i = 1, n do
		local x = -m + (i - 0.5) * passo
		local porta = if c.tipo == "venda" then true else i == math.ceil(n / 2 + 0.01)
		if porta then
			abertura(o, x, 0.1, if c.tipo == "venda" then 4.6 else 3.6, 7.4, c.cor, true)
		else
			abertura(o, x, 2.8, 3, 4.4, c.cor, false)
		end
		if h > 14 then
			abertura(o, x, 9.6, 2.8, 4.2, c.cor, false)
			if c.tipo == "sobrado" then
				o:enfeite("Sacada", x - 2.2, x + 2.2, 9, 9.3, -1.7, 0, CAL)
				o:enfeite("Grade", x - 2.2, x + 2.2, 11.4, 11.6, -1.7, -1.5, World.preto)
				for k = 0, 5 do
					local bx = x - 2.1 + k * 0.84
					o:enfeite("Grade", bx - 0.06, bx + 0.06, 9.3, 11.4, -1.66, -1.54, World.preto)
				end
			end
		end
	end
	if c.tipo == "venda" then
		o:toldo(-m + 1, m - 1, 9.8, 3.4, c.cor, World.quartzo)
	end
	-- escoras
	for i = 0, n do
		local x = -m + 0.6 + i * (c.largura - 1.2) / n
		o:caixa("Escora", x - 0.25, x + 0.25, 0, h - 0.6, 0.8, 1.3, World.abeto)
		o:barra("Escora", Vector3.new(x, 0.2, 5.6), Vector3.new(x, h * 0.72, 1.1), 0.4, 0.4, World.abeto)
		o:barra("Escora", Vector3.new(x, 0.2, 1), Vector3.new(x, 0.2, 5.8), 0.4, 0.4, World.abeto)
		o:caixa("Peso", x - 0.8, x + 0.8, 0, 1, 5, 6.2, World.cinza)
	end
	for _, y in { 3, h * 0.62 } do
		o:enfeite("Travessa", -m + 0.4, m - 0.4, y, y + 0.4, 1.3, 1.6, World.abeto)
	end
end

function Cenarios.cidade(o: Kit.Obra)
	o:caixa("Terreiro", -52, 52, -1.4, 0, -24, 24, World.arenito:Lerp(World.cinzaClaro, 0.5), Mat.plaza)
	o:enfeite("RuaDePedra", -52, 52, 0, 0.08, -7, 7, World.pedra, Enum.Material.Cobblestone)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 7, 14)
		o:caixa("Calcada", -47, 47, 0, 0.6, a, b, World.arenito, Mat.sidewalk)
	end
	for i, lista in { NORTE, SUL } do
		-- a fileira do norte olha para o sul
		local s = if i == 1 then -1 else 1
		local total = 0
		for _, c in lista do
			total += c.largura
		end
		local x = -total / 2
		for _, c in lista do
			fachada(em(o, x + c.largura / 2, 0, s * 14, if s < 0 then 180 else 0), c)
			x += c.largura
		end
	end
	-- lampiões, chafariz no fim da rua e as coisas da filmagem
	for _, x in { -36, -12, 12, 36 } do
		for _, s in { -1, 1 } do
			PracaPecas.poste(em(o, x, 0.6, s * 8.2))
		end
	end
	for _, x in { -24, 24 } do
		Moveis.bancoDePraca(em(o, x, 0.6, -9.6, 180))
		Moveis.bancoDePraca(em(o, x, 0.6, 9.6))
	end
	-- trilho com a câmera, fundo verde e as cadeiras
	local t = em(o, -20, 0.08, 0)
	for _, z in { -1.1, 1.1 } do
		t:enfeite("Trilho", -9, 9, 0, 0.3, z - 0.12, z + 0.12, E.ACO)
	end
	for i = 0, 8 do
		t:enfeite("Dormente", -9 + i * 2.2, -8.5 + i * 2.2, 0, 0.14, -1.5, 1.5, World.abeto)
	end
	t:caixa("Carro", -1.6, 1.6, 0.3, 0.8, -1.4, 1.4, E.GRAFITE)
	E.camera(em(t, 0, 0.8, 0, 0))
	E.cadeiraDeDiretor(em(o, -13, 0.08, 4.4, 20), "DIREÇÃO")
	E.cadeiraDeDiretor(em(o, -9.6, 0.08, 4.6, 0), "ELENCO")
	E.refletor(em(o, -30, 0.08, 4, 30))
	E.refletor(em(o, -6, 0.08, -3, -20))
	o:ponto("set_de_filmagem", -20, 3.1, 4, 0)
	local v = em(o, 49.4, 0, 0, 90)
	v:caixa("FundoVerde", -10, 10, 0, 15, 0, 0.4, World.lima)
	v:enfeite("FundoVerde", -10, 10, 0.09, 0.16, -5, 0, World.lima)
	for _, x in { -9.6, 0, 9.6 } do
		v:barra("Escora", Vector3.new(x, 0.2, 4.6), Vector3.new(x, 11, 0.5), 0.35, 0.35, E.GRAFITE)
	end
	E.caixas(em(o, 40, 0.08, 3.6, 40))
end

---------------------------------------------------------------------------------------------
-- Arena das provas: 68 x 88, entrada em -Z

local function pista(o: Kit.Obra, x: number, cor: Color3)
	local q = em(o, x, 0, 0)
	q:enfeite("Faixa", -8.6, 8.6, 0.06, 0.12, -27, 30, cor:Lerp(World.quartzo, 0.35))
	q:enfeite("Linha", -8.6, 8.6, 0.12, 0.16, -26, -25, World.quartzo)
	-- largada
	q:caixa("Largada", -3, 3, 0, 0.6, -30.6, -27.4, cor)
	q:ponto("prova_largada", 0, 3.6, -29, 180)
	-- pneus
	for i = 0, 3 do
		for k = 0, 1 do
			q:coluna("Pneu", (k - 0.5) * 3.4 + (i % 2 - 0.5) * 0.8, -20.6 + i * 2.6, 0.1, 0.9, 2.5, World.preto)
			q:coluna("Pneu", (k - 0.5) * 3.4 + (i % 2 - 0.5) * 0.8, -20.6 + i * 2.6, 0.9, 0.94, 1.4, cor, false)
		end
	end
	-- trave de equilíbrio em cima da piscina de espuma
	q:caixa("Borda", -5, 5, 0, 1.2, -9, -8.4, cor)
	q:caixa("Borda", -5, 5, 0, 1.2, 3.4, 4, cor)
	for _, s in { -1, 1 } do
		cx(q, s, "Borda", 4.4, 5, 0, 1.2, -8.4, 3.4, cor)
	end
	for i = 0, 5 do
		for k = 0, 6 do
			local c = ({ World.azulClaro, World.amarelo, World.magenta, World.lima })[(i + k * 3) % 4 + 1]
			local px, pz = -4.2 + i * 1.44, -8.2 + k * 1.64
			q:enfeite("Espuma", px, px + 1.3, 0.1, 0.8 + (i * 3 + k) % 3 * 0.15, pz, pz + 1.5, c)
		end
	end
	q:caixa("Trave", -0.7, 0.7, 1.8, 2.3, -9.4, 4.4, World.quartzo)
	for _, z in { { -12.6, 1 }, { 7.6, -1 } } do
		for i = 0, 1 do
			local a = z[1] + z[2] * i * 1.6
			local b = z[1] + z[2] * 3.3
			q:caixa("Degrau", -1.6, 1.6, 0, 1.15 + i * 1.15, math.min(a, b), math.max(a, b), cor)
		end
	end
	-- muro com rampa dos dois lados
	q:lance(-3, 3, 11, 15, 0, 5, 0, cor)
	q:caixa("Muro", -3, 3, 0, 5, 15, 17, World.quartzo)
	q:lance(-3, 3, 17, 21, 5, 0, 0, cor)
	-- quebra-cabeça e botão da chegada
	q:caixa("Mesa", -3, 3, 0, 2.8, 24, 25.6, World.quartzo)
	for i = 0, 5 do
		local c = if i % 2 == 0 then cor else World.amarelo
		q:enfeite("Peca", -2.7 + i * 0.94, -2 + i * 0.94, 2.8, 3.2, 24.4 + i % 3 * 0.2, 25 + i % 3 * 0.2, c)
	end
	q:caixa("Totem", -0.7, 0.7, 0, 3, 28.6, 30, cor)
	q:coluna("Botao", 0, 29.3, 3, 3.5, 1.2, World.vermelho, false).Material = LUZ
	q:ponto("prova_chegada", 3.4, 3, 29.3, 90)
end

function Cenarios.arena(o: Kit.Obra)
	o:caixa("Piso", -34, 34, -1.4, 0.06, -44, 44, World.lima, Enum.Material.Grass)
	o:enfeite("Piso", -20, 20, 0.05, 0.08, -32, 32, World.arenito, Enum.Material.Sand)
	pista(o, -10, World.vermelho)
	pista(o, 10, World.azul)
	-- cerca baixa em volta, aberta na entrada
	for _, s in { -1, 1 } do
		cx(o, s, "Mureta", 33.2, 34, 0, 3, -44, 44, World.quartzo)
		cx(o, s, "Mureta", 6, 33.2, 0, 3, -44, -43.2, World.quartzo)
		for i = 0, 5 do
			local c = ({ World.azulClaro, World.magenta, World.amarelo })[i % 3 + 1]
			cx(o, s, "Placa", 33.1, 33.2, 0.4, 2.6, -40 + i * 14, -28 + i * 14, c, nil, false)
		end
	end
	o:caixa("Mureta", -34, 34, 0, 3, 43.2, 44, World.quartzo)
	-- pórtico
	for _, s in { -1, 1 } do
		cx(o, s, "Portico", 5, 7, 0, 12, -44.4, -42.8, World.preto)
	end
	o:caixa("Portico", -9, 9, 12, 15.4, -44.6, -42.6, World.preto)
	o:letreiroGrande("ARENA DAS PROVAS", 0, 13.7, -44.6, 17, 2.4, World.preto, World.amarelo)
	-- plateia do lado oeste e o placar no fundo
	E.arquibancada(em(o, -21.4, 0, 0, -90), 40, 3, World.amarelo, 3.6, World.cinza)
	E.arquibancada(em(o, 21.4, 0, 0, 90), 40, 3, World.azulClaro, 3.6, World.cinza)
	local p = em(o, 0, 0, 42)
	for _, x in { -11, 11 } do
		p:caixa("Poste", x - 0.6, x + 0.6, 0, 16, -0.6, 0.6, E.GRAFITE)
	end
	p:caixa("Placar", -13, 13, 7, 16.6, -0.8, 0, World.preto)
	E.tela(p, "prova", "PROVA DO LÍDER", 0, 14.6, -0.8, 22, 2.2, World.preto, World.amarelo)
	E.tela(p, "placar_azul", "0", 6, 10.4, -0.8, 7, 4.6, World.azul, World.quartzo)
	E.tela(p, "placar_vermelho", "0", -6, 10.4, -0.8, 7, 4.6, World.vermelho, World.quartzo)
	p:ponto("prova_apresentador", 0, 3, -4.2, 180)
	-- pódios da prova de resistência
	for i = 0, 7 do
		local x = -14 + i * 4
		o:coluna("Podio", x, 34, 0, 1, 2.6, if i % 2 == 0 then World.magenta else World.amarelo)
		o:ponto("prova_resistencia", x, 4, 34, 180)
	end
	local g = o:grupo("RefletoresDaArena")
	for _, x in { -32, 32 } do
		for _, z in { -36, 36 } do
			g:coluna("Poste", x, z, 0, 24, 0.9, E.ACO)
			local r = g:em(CFrame.new(x, 24, z) * CFrame.Angles(0, math.atan2(x, z), 0))
			PatioPecas.luz(r:enfeite("Lampada", -2.4, 2.4, -1, 1.4, -0.8, -0.2, World.branco), 60, 1.1)
			r:enfeite("Refletor", -2.7, 2.7, -1.3, 1.7, -0.2, 0.4, E.GRAFITE)
		end
	end
	PatioPecas.noite(g)
end

return Cenarios
