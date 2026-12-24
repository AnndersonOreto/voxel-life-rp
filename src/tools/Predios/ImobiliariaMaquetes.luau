--!strict
-- Maquetes da imobiliária Novo Lar (VOX-31). Saem dos dados da cidade de verdade: as ruas do
-- traçado, os lotes da lista, o relevo da planta da ilha e as fichas das casas. Quando a cidade
-- mudar, basta gerar o prédio de novo.
--
-- Nada aqui colide: a mesa embaixo é que segura o jogador.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Casas = require(script.Parent.Casas)
local Chales = require(script.Parent.ChalesFichas)
local Kit = require(script.Parent.Kit)
local Lotes = require(script.Parent.Parent.Lotes)
local Mansoes = require(script.Parent.Mansoes)
local MansoesFichas = require(script.Parent.MansoesFichas)
local P = require(script.Parent.PrefeituraPecas)
local Parcela = require(script.Parent.Parent.Lotes.Parcela)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local RuaDoRetorno = require(script.Parent.Parent.Lotes.RuaDoRetorno)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local Tracado = require(script.Parent.Parent.Ruas.Tracado)

local World = Style.World
local Mat = Style.Material
local em = P.em

local Q = {}

local AGUA = World.azulClaro:Lerp(World.azul, 0.35)
local GRAMA = World.folha:Lerp(World.quartzo, 0.3)
local ASFALTO = World.cinza:Lerp(World.pedra, 0.3)

-- O pedaço do mundo que aparece numa maquete: o meio (studs), a escala e a meia largura (já na
-- escala da maquete). Quem olha vê o norte em cima.
type Recorte = { x: number, z: number, escala: number, mx: number, mz: number }

-- Ponto do mundo -> ponto da maquete (deitada: x e z).
local function lugar(r: Recorte, x: number, z: number): (number, number)
	return -(x - r.x) * r.escala, -(z - r.z) * r.escala
end

local function dentro(r: Recorte, a: number, b: number, folga: number): boolean
	return math.abs(a) <= r.mx - folga and math.abs(b) <= r.mz - folga
end

-- Retângulos que cobrem as células em que `cheia` vale, juntando as vizinhas.
local function manchas(r: Recorte, celula: number, cheia: (number, number) -> boolean, por: ({ number }) -> ())
	local nx, nz = math.floor(r.mx * 2 / celula + 0.5), math.floor(r.mz * 2 / celula + 0.5)
	local abertas: { [string]: { number } } = {}
	for k = 0, nz do
		local agora: { [string]: { number } } = {}
		local i = 0
		while k < nz and i < nx do
			local function vale(c: number): boolean
				local a, b = -r.mx + (c + 0.5) * celula, -r.mz + (k + 0.5) * celula
				return cheia(r.x - a / r.escala, r.z - b / r.escala)
			end
			if not vale(i) then
				i += 1
				continue
			end
			local j = i
			while j < nx and vale(j) do
				j += 1
			end
			local nome = `{i}_{j}`
			local z1 = -r.mz + (k + 1) * celula
			local m = abertas[nome]
			if m then
				m[4] = z1
				abertas[nome] = nil
			else
				m = { -r.mx + i * celula, -r.mx + j * celula, z1 - celula, z1 }
			end
			agora[nome] = m
			i = j
		end
		for _, m in abertas do
			por(m)
		end
		abertas = agora
	end
end

-- Trechos retos de uma via (junta os pontos enquanto a direção muda pouco).
local function trechos(r: Recorte, am: { any }, por: (Vector2, Vector2) -> ())
	local de: Vector2? = nil
	local dir: Vector2? = nil
	local ate: Vector2? = nil
	for i = 1, #am, 3 do
		local a, b = lugar(r, am[i].x, am[i].z)
		local p = Vector2.new(a, b)
		if not dentro(r, a, b, 0.15) then
			if de and ate then
				por(de, ate)
			end
			de, dir, ate = nil, nil, nil
			continue
		end
		if not de then
			de = p
		elseif not dir then
			if (p - de).Magnitude > 0.05 then
				dir, ate = (p - de).Unit, p
			end
		else
			local v = p - de
			if v.Magnitude > 0.05 and v.Unit:Dot(dir) < 0.9985 and ate then
				por(de, ate)
				de = ate
				local w = p - (ate :: Vector2)
				dir = if w.Magnitude > 0.01 then w.Unit else dir
			end
			ate = p
		end
	end
	if de and ate then
		por(de, ate)
	end
end

local CORES: { [string]: Color3 } = {
	casa = World.quartzo,
	empresa = World.terracota:Lerp(World.quartzo, 0.35),
	servico = World.azulClaro:Lerp(World.quartzo, 0.45),
}
local SEM_PREDIO: { [string]: boolean } = { terreno = true, jardim = true, praca = true, estacionamento = true }

-- A cidade: mesa de `largura` x `fundo`, com o tampo em y = 0.
function Q.cidade(o: Kit.Obra, largura: number, fundo: number)
	local g = o:grupo("MaqueteDaCidade")
	local ctx = Mansoes.contexto()
	local r: Recorte = { x = 330, z = -270, escala = largura / 1900, mx = largura / 2, mz = fundo / 2 }
	g:enfeite("Mar", -r.mx, r.mx, 0, 0.12, -r.mz, r.mz, AGUA)
	-- o relevo em curvas de nível
	local niveis = {
		{ de = -99, y0 = 0.12, y1 = 0.2, cor = GRAMA },
		{ de = 34, y0 = 0.2, y1 = 0.55, cor = GRAMA:Lerp(World.verde, 0.25) },
		{ de = 74, y0 = 0.55, y1 = 1, cor = GRAMA:Lerp(World.pedra, 0.4) },
		{ de = 124, y0 = 1, y1 = 1.5, cor = World.pedra:Lerp(World.quartzo, 0.35) },
	}
	for _, n in niveis do
		manchas(r, 0.4, function(x, z)
			local h, agua = ctx.chao.altura(x, z), ctx.chao.agua(x, z)
			return h >= n.de and not (agua and agua > h)
		end, function(m)
			g:enfeite("Relevo", m[1], m[2], n.y0, n.y1, m[3], m[4], n.cor)
		end)
	end
	local function topo(x: number, z: number): number
		local h = ctx.chao.altura(x, z)
		return if h >= 124 then 1.5 elseif h >= 74 then 1 elseif h >= 34 then 0.55 else 0.2
	end
	-- as ruas
	for _, via in ctx.vias do
		local t = Tracado.TIPOS[via.tipo]
		local w = if t and t.faixas >= 2 then 0.5 else 0.3
		trechos(r, via.am, function(p, q)
			local y = topo(r.x - p.X / r.escala, r.z - p.Y / r.escala) + 0.03
			g:barra("Rua", Vector3.new(p.X, y, p.Y), Vector3.new(q.X, y, q.Y), w, 0.06, ASFALTO)
		end)
	end
	-- os prédios
	local lotes = Lotes.calcular({ vias = ctx.vias } :: any, ctx.chao)
	for i, l in lotes do
		local a, b = lugar(r, l.cf.X, l.cf.Z)
		if l.area or SEM_PREDIO[l.tipo] or not dentro(r, a, b, 0.6) then
			continue
		end
		local y = topo(l.cf.X, l.cf.Z)
		local frente = l.cf.LookVector
		local c = g:em(CFrame.new(a, y, b) * CFrame.lookAt(Vector3.zero, Vector3.new(-frente.X, 0, -frente.Z)))
		local w, d = math.max(l.largura * r.escala * 0.42, 0.14), math.max(l.fundo * r.escala * 0.36, 0.14)
		local baixa = l.tipo == "casa"
		local h = if baixa then 0.3 else 0.5 + i * 7 % 5 * 0.12
		c:enfeite("PredioDaMaquete", -w, w, 0, h, -d, d, CORES[l.tipo] or World.quartzo)
		if baixa then
			c:enfeite("TelhadoDaMaquete", -w * 1.05, w * 1.05, h, h + 0.08, -d * 1.05, d * 1.05, World.tijolo)
		end
		if l.id == "imobiliaria" then
			-- você está aqui
			c:enfeite("Alfinete", -0.03, 0.03, h, h + 1.3, -0.03, 0.03, World.latao)
			local bola = c:enfeite("Alfinete", -0.2, 0.2, h + 1.2, h + 1.6, -0.2, 0.2, World.vermelho)
			bola.Shape = Enum.PartType.Ball
		end
	end
	-- arvorezinhas pelo verde
	local s = Random.new(9)
	for _ = 1, 90 do
		local a, b = s:NextNumber(-r.mx + 0.5, r.mx - 0.5), s:NextNumber(-r.mz + 0.5, r.mz - 0.5)
		local x, z = r.x - a / r.escala, r.z - b / r.escala
		local agua, h = ctx.chao.agua(x, z), ctx.chao.altura(x, z)
		local livre = not (agua and agua > h) and not Mansoes.perto(ctx.trilho, x, z, 30)
		for _, l in lotes do
			livre = livre and (l.area or Lotes.distancia(l, x, z) > 14)
		end
		for _, via in ctx.vias do
			livre = livre and not Mansoes.perto(via.am, x, z, 40)
		end
		if livre then
			local y = topo(x, z)
			g:enfeite("ArvoreDaMaquete", a - 0.16, a + 0.16, y, y + 0.5, b - 0.16, b + 0.16, World.folha)
		end
	end
end

---------------------------------------------------------------------------------------------
-- Casas

-- As 8 maquetes: 5 casas do Residencial, 1 da encosta e 2 mansões.
Q.CASAS = {
	{ "casa-1", "casa" },
	{ "casa-3", "casa" },
	{ "casa-7", "casa" },
	{ "casa-9", "casa" },
	{ "casa-15", "casa" },
	{ "casa-encosta-1", "chale" },
	{ "mansao-1", "mansao" },
	{ "mansao-3", "mansao" },
}

local function fichaDe(id: string, tipo: string): any
	if tipo == "casa" then
		return Casas.FICHAS[id].casa
	end
	return if tipo == "chale" then Chales.LISTA[id].casa else MansoesFichas.LISTA[id].casa
end

-- Maquete de uma casa, numa base quadrada de `lado`, com o tampo em y = 0.
function Q.casa(o: Kit.Obra, i: number, lado: number)
	local id, tipo = Q.CASAS[i][1], Q.CASAS[i][2]
	local ficha = fichaDe(id, tipo)
	local g = o:grupo("MaqueteDeCasa")
	g.pai:SetAttribute("casa", id)
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, v in ficha.volumes do
		x0, x1 = math.min(x0, v.x[1]), math.max(x1, v.x[2])
		z0, z1 = math.min(z0, v.z[1]), math.max(z1, v.z[2])
	end
	local e = (lado - 1) / math.max(x1 - x0, z1 - z0)
	local mx, mz = (x0 + x1) / 2, (z0 + z1) / 2
	local m = lado / 2
	g:enfeite("Base", -m, m, 0, 0.15, -m, m, World.abeto, Enum.Material.Wood)
	g:enfeite("Gramado", -m + 0.12, m - 0.12, 0.15, 0.22, -m + 0.12, m - 0.12, GRAMA)
	local cores = ficha.cores
	local telha = cores.telha or World.cinza
	for _, v in ficha.volumes do
		local a, b = (v.x[1] - mx) * e, (v.x[2] - mx) * e
		local c, d = (v.z[1] - mz) * e, (v.z[2] - mz) * e
		local y0 = 0.22 + (v.y or 0) * e
		local y1 = y0 + (v.h or 12) * e
		local cor = if v.cor == "base" then cores.base elseif v.cor == "madeira" then cores.madeira else cores.parede
		if v.aberto then
			for _, x in { a + 0.04, b - 0.04 } do
				g:enfeite("Pilar", x - 0.04, x + 0.04, y0, y1, c, c + 0.08, cores.moldura or cor)
			end
		else
			g:enfeite("CasaDaMaquete", a, b, y0, y1, c, d, cor)
			-- janelas: uma faixa de vidro por andar, na frente e nos fundos
			for k = 0, math.max(1, math.floor((v.h or 12) / 12 + 0.5)) - 1 do
				local y = y0 + (k * 12 + 4) * e
				if b - a > 0.5 and not v.garagem then
					g:enfeite("Janela", a + 0.18, b - 0.18, y, y + 4.6 * e, c - 0.02, d + 0.02, World.vidroEscuro)
				end
			end
			if v.garagem and v.garagem.lado == "f" then
				g:enfeite("Portao", a + 0.12, b - 0.12, y0, y0 + 8 * e, c - 0.02, c, World.cinzaClaro)
			end
		end
		local teto = v.teto or "reto"
		local beira = 0.1
		if teto == "duasx" or teto == "quatro" or teto == "agua" then
			-- cumeeira ao longo de x (a de uma água sobe da rua para a casa)
			local meio = if teto == "agua" then d else (c + d) / 2
			local alto = (meio - c) * 0.55
			local tam = Vector3.new(b - a + beira * 2, alto, meio - c + beira)
			local za = (c - beira + meio) / 2
			Pecas.cunha(
				g.pai,
				"Telhado",
				tam,
				g.cf * CFrame.new((a + b) / 2, y1 + alto / 2, za),
				telha,
				Mat.built,
				false
			)
			if teto ~= "agua" then
				local zb = (d + beira + meio) / 2
				local cf = g.cf * CFrame.new((a + b) / 2, y1 + alto / 2, zb) * CFrame.Angles(0, math.pi, 0)
				Pecas.cunha(g.pai, "Telhado", tam, cf, telha, Mat.built, false)
			end
		elseif teto == "duasz" then
			local alto = (b - a) / 2 * 0.6
			local tam = Vector3.new(d - c + beira * 2, alto, (b - a) / 2 + beira)
			for _, s in { -1, 1 } do
				local x = (a + b) / 2 + s * tam.Z / 2
				local cf = g.cf * CFrame.new(x, y1 + alto / 2, (c + d) / 2) * CFrame.Angles(0, -s * math.pi / 2, 0)
				Pecas.cunha(g.pai, "Telhado", tam, cf, telha, Mat.built, false)
			end
		else
			g:enfeite("Telhado", a - 0.06, b + 0.06, y1, y1 + 0.08, c - 0.06, d + 0.06, World.quartzo)
		end
	end
	for k, q in { { -0.42, -0.4 }, { 0.42, 0.42 }, { -0.42, 0.4 } } do
		local x, z = q[1] * lado, q[2] * lado
		local h = 0.7 + k * 0.12
		g:enfeite("Tronco", x - 0.04, x + 0.04, 0.2, 0.5, z - 0.04, z + 0.04, World.marrom)
		g:enfeite("ArvoreDaMaquete", x - 0.2, x + 0.2, 0.45, 0.45 + h, z - 0.2, z + 0.2, World.folha)
	end
end

---------------------------------------------------------------------------------------------
-- Mapa dos terrenos

Q.TAMANHOS = { pequeno = World.lima, medio = World.amarelo, grande = World.laranja } :: { [string]: Color3 }

-- Mapa na parede (+Z): a Rua do Retorno e os 15 terrenos com o número, na cor do tamanho. O
-- meio do quadro fica em y = 0. Cada terreno é uma peça com o atributo `terreno`.
function Q.terrenos(o: Kit.Obra, largura: number, altura: number)
	local g = o:grupo("MapaDeTerrenos")
	local ctx = Mansoes.contexto()
	local rua: any = nil
	for _, via in ctx.vias do
		if via.nome == RuaDoRetorno.VIA then
			rua = via
		end
	end
	assert(rua, "a Rua do Retorno sumiu do traçado")
	local lista = {}
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, t in RuaDoRetorno.TERRENOS do
		local p = Parcela.doTerreno(rua, t)
		local meio = p.cf * CFrame.new(0, 0, (p.z0 + p.z1) / 2)
		table.insert(lista, { t = t, p = p, cf = meio })
		x0, x1 = math.min(x0, meio.X - 38), math.max(x1, meio.X + 38)
		z0, z1 = math.min(z0, meio.Z - 38), math.max(z1, meio.Z + 38)
	end
	local e = math.min((largura - 0.6) / (x1 - x0), (altura - 0.6) / (z1 - z0))
	local r: Recorte = { x = (x0 + x1) / 2, z = (z0 + z1) / 2, escala = e, mx = largura / 2, mz = altura / 2 }
	g:enfeite("Moldura", -r.mx - 0.4, r.mx + 0.4, -r.mz - 0.4, r.mz + 0.4, -0.3, 0, World.latao)
	-- em pé: o que na maquete deitada é z aqui é a altura (o norte em cima)
	local q = g:em(CFrame.new(0, 0, -0.3) * CFrame.Angles(math.rad(-90), 0, 0))
	q:enfeite("Mar", -r.mx, r.mx, 0, 0.1, -r.mz, r.mz, AGUA)
	manchas(r, 0.5, function(x, z)
		local h, agua = ctx.chao.altura(x, z), ctx.chao.agua(x, z)
		return not (agua and agua > h)
	end, function(m)
		q:enfeite("Terra", m[1], m[2], 0.1, 0.16, m[3], m[4], GRAMA)
	end)
	for _, via in ctx.vias do
		local w = if Tracado.TIPOS[via.tipo].faixas >= 2 then 76 else 44
		trechos(r, via.am, function(a, b)
			q:barra("Rua", Vector3.new(a.X, 0.18, a.Y), Vector3.new(b.X, 0.18, b.Y), w * e, 0.06, ASFALTO)
		end)
	end
	for i, l in lista do
		local a, b = lugar(r, l.cf.X, l.cf.Z)
		local f = l.cf.LookVector
		local c = q:em(CFrame.new(a, 0.2, b) * CFrame.lookAt(Vector3.zero, Vector3.new(-f.X, 0, -f.Z)))
		local w, d = l.p.meia * e - 0.03, (l.p.z1 - l.p.z0) / 2 * e - 0.03
		local peca = c:enfeite("TerrenoNoMapa", -w, w, 0, 0.12, -d, d, Q.TAMANHOS[l.t.tamanho])
		peca:SetAttribute("terreno", l.t.id)
		local n = g:enfeite("Numero", a - 0.55, a + 0.55, b - 0.4, b + 0.4, -0.72, -0.62, World.quartzo)
		Pecas.escrever(n, tostring(i), World.preto, { Enum.NormalId.Front })
	end
end

-- Legenda dos tamanhos, embaixo do mapa.
function Q.legenda(o: Kit.Obra)
	for i, t in { { "Pequeno", "pequeno" }, { "Médio", "medio" }, { "Grande", "grande" } } do
		local x = (2 - i) * 5.4
		o:enfeite("Legenda", x + 1.4, x + 2.2, -0.4, 0.4, -0.3, 0, Q.TAMANHOS[t[2]])
		em(o, x - 0.4, 0, 0):letreiro(t[1], 0, 0, 0, 3.2, 0.9, World.quartzo, World.preto)
	end
end

return Q
