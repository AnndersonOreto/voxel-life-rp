--!strict
-- As casas da Favela (VOX-28): empilhadas, de tijolo à vista e de cimento, de 1 a 4 andares,
-- todas abertas por dentro, com escada até o último andar. Cada casa sai do número dela: o
-- acabamento de cada andar, varanda, telhado de telha ondulada ou laje, caixa d'água, móveis. y = 0 é o piso do térreo
-- e a frente é -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Mapa = require(script.Parent.FavelaMapa)
local Q = require(script.Parent.FavelaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local TABUA = Enum.Material.WoodPlanks

local Casa = {}

Casa.ALTO = 10 -- de piso a piso
Casa.LAJE = 0.6
Casa.ESCADA = { corre = 9, largura = 3.4 }

local ALTO, LAJE = Casa.ALTO, Casa.LAJE
local G = 0.7 -- parede
local CORRE, LARGO = Casa.ESCADA.corre, Casa.ESCADA.largura

-- Panos, motos e caixotes. As paredes são só tijolo, cimento e reboco velho (pedido do dono).
Casa.CORES = {
	World.ciano,
	World.azulClaro:Lerp(World.ciano, 0.5),
	World.amarelo:Lerp(World.laranja, 0.25),
	World.vermelho,
	World.magenta:Lerp(World.vermelho, 0.3),
	World.laranja:Lerp(World.marrom, 0.4),
	World.verde:Lerp(World.lima, 0.3),
	World.rosa:Lerp(World.magenta, 0.25),
	World.amarelo:Lerp(World.arenito, 0.3),
	World.azul:Lerp(World.ciano, 0.45),
}
local REBOCO = Q.PEDRA
Casa.TIJOLOS = {
	World.terracota:Lerp(World.laranja, 0.2),
	World.tijolo:Lerp(World.terracota, 0.5),
	World.terracota:Lerp(World.marrom, 0.22),
	World.tijolo:Lerp(World.laranja, 0.12),
}
Casa.CIMENTOS = {
	World.pedra:Lerp(World.arenito, 0.14),
	World.cinzaClaro:Lerp(World.branco, 0.12),
	World.pedra:Lerp(World.branco, 0.32),
	World.cinzaClaro:Lerp(World.arenito, 0.3),
}
Casa.VELHO = World.branco:Lerp(World.arenito, 0.45):Lerp(World.pedra, 0.22) -- reboco pintado há anos
Casa.PORTAS = {
	World.abeto,
	World.marrom:Lerp(World.carvalho, 0.35),
	World.cinzaClaro:Lerp(World.cinza, 0.3),
	World.verde:Lerp(World.cinza, 0.35),
	World.azul:Lerp(World.cinza, 0.65),
	World.quartzo:Lerp(World.pedra, 0.35),
}
local TIJOLO = Casa.TIJOLOS[1]

-- O piso da escada: x onde começa e onde termina.
local function escada(w: number): (number, number)
	local de = -w / 2 + G + 2.4
	return de, de + CORRE
end

-- Escada de tábua de um andar ao outro, de x0 a x1, entre z0 e z1.
function Casa.lance(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number, y: number, alto: number)
	local n = math.round(alto / 2)
	local passo = (x1 - x0) / n
	for i = 1, n do
		local x = x0 + (i - 1) * passo
		local topo = y + alto * i / n
		o:enfeite("Degrau", x, x + passo + 0.2, topo - 0.4, topo, z0, z1, Q.MADEIRA, TABUA)
	end
	o:barra("Longarina", Vector3.new(x0, y + 0.4, z0), Vector3.new(x1, y + alto - 0.6, z0), 0.35, 0.9, Q.ESCURA)
	-- rampa invisível: o personagem sobe liso
	local a, b = Vector3.new(x0 - 0.6, y, (z0 + z1) / 2), Vector3.new(x1, y + alto, (z0 + z1) / 2)
	local l, m = (z1 - z0) / 2, (b - a).Magnitude / 2
	local r = o:caixa("Rampa", -l, l, -0.2, 0.2, -m, m, REBOCO)
	r.CFrame = o.cf * CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, -0.2, 0)
	r.Transparency = 1
	r.CastShadow = false
end

-- Móveis: o que ocupa mais fica do lado oposto ao da porta, e tudo para antes do corredor da
-- escada, que corre no fundo da casa.
local CORREDOR = 3
local function moveis(o: Kit.Obra, w: number, d: number, y: number, tipo: number, porta: number, s: Random)
	local e, dir = -w / 2 + G, w / 2 - G
	local f0 = -d / 2 + G
	local base = o:em(CFrame.new(0, y, 0))
	local cabe = d - G * 2 - LARGO - CORREDOR
	-- `g` desenha como se a porta ficasse à direita, e aperta em z o que não cabe
	local vira = (porta < 0) ~= (tipo == 5) -- o balcão da venda fica longe da porta
	local function peca(tipoDePeca: string, nome, x0, x1, y0, y1, z0, z1, cor, material): BasePart
		local k = math.min(1, cabe / 11)
		local a, b = f0 + (z0 - f0) * k, f0 + (z1 - f0) * k
		local e0, e1 = if vira then -x1 else x0, if vira then -x0 else x1
		if tipoDePeca == "enfeite" then
			return base:enfeite(nome, e0, e1, y0, y1, a, b, cor, material)
		end
		return base:caixa(nome, e0, e1, y0, y1, a, b, cor, material)
	end
	local g = {}
	function g.caixa(_: any, nome, x0, x1, y0, y1, z0, z1, cor, material: any?): BasePart
		return peca("caixa", nome, x0, x1, y0, y1, z0, z1, cor, material)
	end
	function g.enfeite(_: any, nome, x0, x1, y0, y1, z0, z1, cor, material: any?): BasePart
		return peca("enfeite", nome, x0, x1, y0, y1, z0, z1, cor, material)
	end
	function g.em(_: any, x: number, alto: number, z: number, gira: number): Kit.Obra
		local k = math.min(1, cabe / 11)
		return base:em(CFrame.new(if vira then -x else x, alto, f0 + (z - f0) * k) * CFrame.Angles(0, gira, 0))
	end
	local pano = Casa.CORES[s:NextInteger(1, #Casa.CORES)]:Lerp(World.cinza, 0.25)
	if tipo == 1 then
		-- sala com cozinha
		g:caixa("Pia", dir - 2, dir, 0, 3, f0 + 0.4, f0 + 6.4, World.branco)
		g:enfeite("Cuba", dir - 1.6, dir - 0.4, 2.95, 3.05, f0 + 1.2, f0 + 2.8, World.cinzaClaro)
		g:caixa("Fogao", dir - 2, dir, 0, 3.1, f0 + 6.5, f0 + 8.6, World.cinza)
		g:caixa("Geladeira", dir - 2.1, dir, 0, 5.8, f0 + 8.8, f0 + 10.9, World.quartzo)
		g:caixa("Sofa", e, e + 2.4, 0.3, 1.6, f0 + 1, f0 + 7, pano)
		g:caixa("Sofa", e, e + 0.8, 1.6, 3.2, f0 + 1, f0 + 7, pano:Lerp(World.preto, 0.15))
		g:enfeite("Tapete", e + 3, e + 7, 0, 0.08, f0 + 2, f0 + 6.4, pano:Lerp(World.arenito, 0.4))
	elseif tipo == 2 then
		-- quarto
		g:caixa("Cama", e, e + 6.4, 0.4, 1.7, f0 + 0.8, f0 + 5, World.quartzo)
		g:enfeite("Colcha", e + 1.8, e + 6.5, 1.65, 1.85, f0 + 0.7, f0 + 5.1, pano)
		g:enfeite("Travesseiro", e + 0.3, e + 1.5, 1.7, 2.1, f0 + 1.5, f0 + 4.3, World.branco)
		g:caixa("GuardaRoupa", dir - 1.8, dir, 0, 6.6, f0 + 5.6, f0 + 10.2, Q.MADEIRA:Lerp(World.marrom, 0.35))
		g:enfeite("Puxador", dir - 1.9, dir - 1.8, 2.8, 4.2, f0 + 7.7, f0 + 8.1, World.latao)
	elseif tipo == 3 then
		-- sala com TV e mesa
		g:caixa("Rack", dir - 1.6, dir, 0, 1.7, f0 + 2, f0 + 7.4, Q.MADEIRA)
		g:enfeite("TV", dir - 0.9, dir - 0.6, 2, 4.8, f0 + 2.6, f0 + 6.8, World.preto)
		g:caixa("Mesa", e + 1, e + 5, 2.5, 2.8, f0 + 1.6, f0 + 4.8, Q.MADEIRA, TABUA)
		g:enfeite("Pe", e + 2.7, e + 3.3, 0, 2.5, f0 + 2.9, f0 + 3.5, Q.ESCURA)
		for _, z in { f0 + 0.9, f0 + 5.5 } do
			g:caixa("Banquinho", e + 2.2, e + 3.8, 0, 1.6, z - 0.6, z + 0.6, pano)
		end
	elseif tipo == 5 then
		-- venda escondida: balcão, engradados e a prateleira atrás
		g:caixa("Balcao", 0.6, dir, 0, 3, f0 + 5.4, f0 + 6.8, Q.MADEIRA:Lerp(World.marrom, 0.4), TABUA)
		g:caixa("Estante", dir - 1.2, dir, 0, 6.4, f0 + 7.4, f0 + 11, Q.ESCURA, TABUA)
		Q.engradado(g:em(e + 1.3, 0, f0 + 7.6, math.pi / 2), World.verde)
		Q.engradado(g:em(e + 1.3, 1.5, f0 + 7.8, math.pi / 2), Q.MADEIRA)
	else
		-- depósito
		for i = 1, 2 do
			Q.caixote(g:em(e + 1.5, 0, f0 - 1 + i * 4, 0), 2.2 + i * 0.2, nil)
		end
		g:caixa("Estante", dir - 1.4, dir, 0, 6, f0 + 2, f0 + 8, Q.MADEIRA:Lerp(World.marrom, 0.2), TABUA)
	end
end

-- Dá para ver o céu daquele lado? (sem barranco nem casa colada)
local function aberto(c: Mapa.Casa, lx: number, lz: number, y: number): boolean
	local p = Mapa.cf(c) * Vector3.new(lx, 0, lz)
	for _, outra in Mapa.casas() do
		if outra.n ~= c.n and math.abs(outra.x - p.X) < 22 and math.abs(outra.z - p.Z) < 22 then
			local ox, oz = Mapa.naCasa(outra, p.X, p.Z)
			if
				math.abs(ox) < outra.largura / 2
				and math.abs(oz) < outra.fundo / 2
				and outra.y + outra.andares * ALTO > c.y + y + 2
				and outra.y < c.y + y + 6
			then
				return false
			end
		end
	end
	return Mapa.solo(p.X, p.Z) < c.y + y + 2.4
end

-- Altura da viela na porta, em relação ao piso da casa.
function Casa.soleira(c: Mapa.Casa, x: number): number
	local p = Mapa.cf(c) * Vector3.new(x, 0, -c.fundo / 2 - 3)
	local _, a = Mapa.perto(Mapa.via(c.via), p.X, p.Z)
	return a.y - c.y
end

-- x do meio da porta da frente: do lado em que a viela está mais perto do piso.
function Casa.porta(c: Mapa.Casa): number
	local longe = math.min(c.largura * 0.24, c.largura / 2 - G - 3)
	local a, b = Casa.soleira(c, -longe), Casa.soleira(c, longe)
	local da, db = math.abs(a + 0.5), math.abs(b + 0.5)
	if math.abs(da - db) < 0.15 then
		return if c.n % 2 == 0 then -longe else longe
	end
	return if da < db then -longe else longe
end

-- Mancha na parede: reboco falhado no tijolo, ou tijolo à mostra no cimento. (a, y) é o meio;
-- `f` é a parede vista de fora (-Z para fora, z = 0 na face).
local function mancha(f: Kit.Obra, a: number, y: number, l: number, h: number, cor: Color3, s: Random)
	f:enfeite("Mancha", a - l, a + l, y - h, y + h, -0.07, 0, cor)
	-- um pedaço em degrau, mais para um canto: nunca em cruz
	local vira = if s:NextNumber() < 0.5 then -1 else 1
	local x0, x1 = a + vira * l * 0.1, a + vira * (l + 0.7)
	f:enfeite("Mancha", math.min(x0, x1), math.max(x0, x1), y - h - 0.8, y + h * 0.2, -0.05, 0, cor)
end

-- Tijolos mais escuros, soltos na parede.
local function tijolos(f: Kit.Obra, de: number, ate: number, y: number, cor: Color3, s: Random)
	for _ = 1, 3 do
		local a, b = s:NextNumber(de + 0.6, ate - 0.6), y + s:NextInteger(1, 16) * 0.5
		f:enfeite("Tijolo", a - 0.55, a + 0.55, b, b + 0.45, -0.04, 0, cor)
	end
end

-- O acabamento de cada andar: { cor, é tijolo? }
local function acabamento(c: Mapa.Casa, i: number, s: Random): (Color3, boolean)
	local sorte = s:NextNumber()
	local base = c.n % 5
	-- em cima quase sempre fica no tijolo: a obra nunca acaba
	if i > 1 and sorte < 0.35 or base == 0 or base == 2 or base == 4 and i > 1 then
		return Casa.TIJOLOS[(c.n + (if sorte < 0.2 then 1 else 0)) % #Casa.TIJOLOS + 1], true
	elseif base == 3 and c.n % 2 == 0 then
		return Casa.VELHO, false
	end
	return Casa.CIMENTOS[(c.n // 2 + (if sorte > 0.7 then 1 else 0)) % #Casa.CIMENTOS + 1], false
end

function Casa.construir(pai: Kit.Obra, c: Mapa.Casa)
	local s = Random.new(c.n * 7919)
	local o = Kit.nova(pai.pai, Mapa.cf(c)):grupo("Casa")
	local w, d = c.largura, c.fundo
	local w2, d2 = w / 2, d / 2
	local porta = Casa.porta(c)
	local janela = -porta
	local batente = if c.n % 3 == 0 then World.quartzo else Q.ESCURA
	local pinta = Random.new(c.n * 131)
	local cor, algumTijolo = REBOCO, false
	local ex0, ex1 = escada(w)

	-- embasamento de pedra até o barranco
	local fundo = 0
	for _, q in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 }, { 0, 1 }, { 0, -1 }, { 1, 0 }, { -1, 0 } } do
		local p = o.cf * Vector3.new(q[1] * (w2 + 2), 0, q[2] * (d2 + 2))
		fundo = math.min(fundo, Mapa.solo(p.X, p.Z) - c.y)
	end
	o:caixa("Embasamento", -w2 - 0.3, w2 + 0.3, fundo - 3, -LAJE, -d2 - 0.3, d2 + 0.3, REBOCO)
	o:caixa("Laje", -w2 - 0.2, w2 + 0.2, -LAJE, 0, -d2 - 0.2, d2 + 0.2, REBOCO:Lerp(World.arenito, 0.35))

	-- a calçadinha e os degraus da porta
	local rua = Casa.soleira(c, porta)
	local fora = 0.6
	if rua < -0.7 then
		local n = math.ceil(-rua / 0.8) - 1
		for i = 1, n do
			local topo = rua + -rua * i / (n + 1)
			local z = -d2 - (n + 1 - i) * 0.95
			o:caixa("Degrau", porta - 2.6, porta + 2.6, rua - 2, topo, z, -d2, REBOCO)
			fora = math.max(fora, (n + 1 - i) * 0.95)
		end
	end
	o:caixa(
		"Calcadinha",
		-w2,
		w2,
		math.min(rua, fundo) - 3,
		math.min(rua - 0.05, -0.05),
		-d2 - 2.2,
		-d2,
		REBOCO:Lerp(World.cinza, 0.1)
	)

	-- na curva a viela se afasta: a calçadinha da porta vai até ela
	local ate = 2.2
	while ate < 7 do
		local p = o.cf * Vector3.new(porta, 0, -d2 - ate)
		if (Mapa.beira(p.X, p.Z)) < -0.4 then
			break
		end
		ate += 0.4
	end
	if ate > 2.4 then
		local topo = math.min(rua - 0.08, -0.08)
		o:caixa(
			"Calcadinha",
			porta - 2.4,
			porta + 2.4,
			math.min(rua, fundo) - 3,
			topo,
			-d2 - ate,
			-d2,
			REBOCO:Lerp(World.cinza, 0.1)
		)
	end

	for i = 1, c.andares do
		local y = (i - 1) * ALTO
		local topo = y + ALTO - LAJE
		local tinta, deTijolo = acabamento(c, i, pinta)
		cor = tinta
		algumTijolo = algumTijolo or deTijolo
		local varanda = i > 1 and (i == 2 or s:NextNumber() < 0.6)

		-- frente
		local vaoPorta: Kit.Vao = { porta - 1.9, porta + 1.9, y, y + 7.2 }
		local vaoJanela: Kit.Vao = { janela - 1.7, janela + 1.7, y + 3, y + 6.6 }
		local vaos: { Kit.Vao } = { vaoJanela }
		if i == 1 or varanda then
			table.insert(vaos, vaoPorta)
		else
			table.insert(vaos, { porta - 1.7, porta + 1.7, y + 3, y + 6.6 })
		end
		o:parede("x", -d2 + G / 2, -w2, w2, y, topo, G, tinta, vaos)
		for _, v in vaos do
			if v[3] > y + 0.1 then
				Q.janela(o, "x", -d2 + G / 2, v, batente, -1)
			end
		end
		if i == 1 then
			o:portaNoVao("x", -d2 + G / 2, vaoPorta, Casa.PORTAS[(c.n * 5) % #Casa.PORTAS + 1], batente)
		end
		if varanda then
			Q.varanda(o:em(CFrame.new(0, y, -d2)), -w2 + 0.4, w2 - 0.4, 3.3, s:NextNumber(0, 0.4))
		end

		-- lados e fundo
		for _, lado in { -1, 1 } do
			local v: { Kit.Vao } = {}
			local zj = -d2 + G + 5
			if aberto(c, lado * (w2 + 2.5), zj, y) and s:NextNumber() < 0.75 then
				v = { { zj - 1.6, zj + 1.6, y + 3, y + 6.4 } }
			end
			o:parede("z", lado * (w2 - G / 2), -d2 + G, d2 - G, y, topo, G, tinta, v)
			for _, q in v do
				Q.janela(o, "z", lado * (w2 - G / 2), q, batente, lado)
			end
		end
		local v: { Kit.Vao } = {}
		if aberto(c, w2 - 4, d2 + 2.5, y) then
			v = { { w2 - 5.2, w2 - 2, y + 3, y + 6.4 } }
		end
		o:parede("x", d2 - G / 2, -w2, w2, y, topo, G, tinta, v)
		for _, q in v do
			Q.janela(o, "x", d2 - G / 2, q, batente, 1)
		end

		-- manchas e tijolos soltos, onde não há porta nem janela
		local outra = if deTijolo then REBOCO else Casa.TIJOLOS[c.n % #Casa.TIJOLOS + 1]
		local escuro = tinta:Lerp(World.marrom, 0.35)
		local frente = o:em(CFrame.new(0, 0, -d2))
		if pinta:NextNumber() < 0.6 then
			mancha(frente, pinta:NextNumber(-0.8, 0.8), y + pinta:NextNumber(1.8, 6), 1.3, 1.1, outra, pinta)
		end
		if deTijolo then
			tijolos(frente, -2.8, 2.8, y, escuro, pinta)
		end
		for _, lado in { -1, 1 } do
			local f = o:em(CFrame.new(lado * w2, 0, 0) * CFrame.Angles(0, -lado * math.pi / 2, 0))
			-- no lado, a janela fica perto da frente: a mancha vai para o fundo
			local a = lado * (d2 - 4.2)
			if pinta:NextNumber() < 0.45 then
				mancha(f, a, y + pinta:NextNumber(2, 6), 1.7, 1.2, outra, pinta)
			elseif deTijolo then
				tijolos(f, a - 3, a + 3, y, escuro, pinta)
			end
		end

		-- laje de cima, com o vão da escada
		local furos: { Kit.Vao } = {}
		if i < c.andares then
			furos = { { ex0 + 1.8, ex1, d2 - G - LARGO, d2 - G } }
			Casa.lance(o, ex0, ex1, d2 - G - LARGO, d2 - G, y, ALTO)
			-- guarda do vão
			o:em(CFrame.new(0, y + ALTO, 0))
				:caixa("Guarda", ex0 + 1.8, ex1 - 0.4, 2.6, 2.9, d2 - G - LARGO - 0.3, d2 - G - LARGO, Q.ESCURA)
		end
		o:laje("Laje", -w2 - 0.25, w2 + 0.25, -d2 - 0.25, d2 + 0.25, topo, y + ALTO, REBOCO, furos)
		o:luminaria(0, topo, -1, 1, 1, 15, 0.42)
		local tipo = if i == 1
			then (if c.andares == 1 then 1 else ({ 1, 1, 3, 4 })[s:NextInteger(1, 4)])
			else (if i == 2 then 2 else s:NextInteger(2, 4))
		if i == 1 and c.venda then
			tipo = 5
			o:ponto(c.venda, -porta, 3, -d2 + G + 1.8, 180)
		end
		moveis(o, w, d, y, tipo, porta, s)
		if i > 1 and s:NextNumber() < 0.45 then
			Q.arCondicionado(o:em(CFrame.new(janela + (if janela > 0 then -3.6 else 3.6), y + 7.4, -d2)))
		end
	end

	-- em cima: telhado de telha ondulada, ou laje com caixa d'água, varal e ferros à espera
	local alto = c.andares * ALTO
	-- pilares de concreto nos cantos de quem está no tijolo
	if algumTijolo then
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				local a, b = x * (w2 - 0.45), z * (d2 - 0.45)
				o:enfeite("PilarDeCanto", a - 0.6, a + 0.6, 0, alto - LAJE, b - 0.6, b + 0.6, REBOCO)
			end
		end
	end
	if c.n % 5 == 2 or c.n % 5 == 4 then
		o:parede("x", -d2 + 0.2, -w2, w2, alto, alto + 2.6, 0.5, TIJOLO)
		o:parede("x", d2 - 0.2, -w2, w2, alto, alto + 2.6, 0.5, TIJOLO)
		o:parede("z", -w2 + 0.2, -d2, d2, alto, alto + 2.6, 0.5, TIJOLO)
		o:parede("z", w2 - 0.2, -d2, d2, alto, alto + 2.6, 0.5, TIJOLO)
		Q.caixaDagua(o:em(CFrame.new(w2 - 3.4, alto, d2 - 3.4)))
		if c.n % 3 == 0 then
			Q.caixaDagua(o:em(CFrame.new(w2 - 8.2, alto, d2 - 3.4)))
		end
		Q.varal(o, Vector3.new(-w2 + 0.5, alto + 4.9, -d2 + 2), Vector3.new(w2 - 0.5, alto + 4.9, -d2 + 2), s)
		for _, x in { -w2 + 0.5, w2 - 0.5 } do
			o:enfeite("Ferro", x - 0.1, x + 0.1, alto + 2.6, alto + 5.2, d2 - 0.4, d2 - 0.2, World.marrom)
			o:enfeite("Ferro", x - 0.1, x + 0.1, alto, alto + 5.2, -d2 + 1.9, -d2 + 2.1, World.marrom)
		end
	else
		local tomba = if c.n % 2 == 0 then -5 else 5
		local sobe = math.sin(math.rad(5)) * d2
		local z = if tomba < 0 then d2 else -d2
		-- a parede do lado alto fecha até a telha
		o:caixa("Oitao", -w2, w2, alto, alto + 1.1 + sobe, math.min(z, z * 0.95), math.max(z, z * 0.95), cor)
		Q.telhado(o, w, d, alto, tomba)
		if c.n % 3 == 0 then
			Q.torreDagua(o:em(CFrame.new(-w2 + 3.4, alto, 0)), 3.6 + c.n % 2, TIJOLO)
		end
		if c.n % 4 == 1 then
			Q.antena(o:em(CFrame.new(w2 - 2, alto + 1.9, 0) * CFrame.Angles(0, c.n, 0)))
		end
	end
end

return Casa
