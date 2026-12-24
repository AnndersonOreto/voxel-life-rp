--!strict
-- Monta uma casa da Rua das Mansões (VOX-30) a partir de uma ficha: os volumes (caixas com
-- paredes, janelas e telhado), a escada, a cozinha, os banheiros e a garagem. Cada casa da
-- rua tem a própria ficha (MansoesFichas), então nenhuma sai igual à outra.
--
-- Coordenadas da ficha: x ao longo da rua, z para dentro do terreno (0 = beira da calçada) e
-- y = 0 no piso da casa. As medidas dos volumes são o meio das paredes (1 stud de espessura).
-- Volumes que se encostam ganham passagem sozinhos; garagem com casa ganha porta.
-- Lados: "f" = frente (-Z), "t" = trás (+Z), "e" = -X, "d" = +X.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local P = require(script.Parent.PrefeituraPecas)
local Q = require(script.Parent.MansaoPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local MARMORE = Enum.Material.Marble
local LENHO = Enum.Material.Wood
local em = P.em

local Casa = {}

Casa.ANDAR = 12

export type Cores = {
	parede: Color3,
	base: Color3,
	madeira: Color3,
	caixilho: Color3?,
	moldura: Color3?,
	piso: Color3?,
	cozinha: Color3?,
	portao: Color3?,
	porta: Color3?,
	faixa: Color3?,
	telha: Color3?, -- casas de montanha
	forro: Color3?,
}

export type Volume = {
	x: { number },
	z: { number },
	y: number?, -- piso (0, 12, 24)
	h: number?, -- altura até a laje de cima (12; 24 = pé-direito duplo)
	cor: string?, -- "parede" (padrão), "base" ou "madeira"
	-- janelas de cada lado: altas, grandes, janelas, venezianas, estreitas, fita, altinha,
	-- porta (vidro inteiro com porta para o quintal) ou cega
	f: string?,
	t: string?,
	e: string?,
	d: string?,
	acab: { [string]: string }?, -- revestimento de um lado: "pedra", "ripa" ou "tora"
	teto: string?, -- reto (padrão), terraco, quatro, duasx, duasz (cumeeira em x ou em z)
	beiral: number?, -- quanto a laje reta passa da parede
	inclina: number?,
	garagem: { lado: string, n: number }?,
	aberto: boolean?, -- varanda: só laje e pilares
	-- casas de montanha: teto "agua" (uma água só, subindo de z[1] para z[2], para alpendres);
	-- vao: sem laje, com o telhado à vista e tesouras de madeira; avanco e ponta: quanto o
	-- telhado passa da parede nas beiras e nos oitões; oitao: "vidro" ou "ripa" em cada lado
	vao: boolean?,
	tirante: number?, -- quanto a linha das tesouras fica acima das paredes (chalé em A)
	avanco: number?,
	ponta: number?,
	oitao: { [string]: string }?,
	pedra: boolean?, -- piso de mármore em vez de tábua
}

export type Ficha = {
	cores: Cores,
	volumes: { Volume },
	-- escadas: sobem de z[1] para z[2]
	-- (solta: chega num mezanino, sem o guarda-corpo do buraco na laje)
	escadas: { { x: { number }, z: { number }, y: number, solta: boolean? } }?,
	mezaninos: { { x: { number }, z: { number }, y: number, escada: { number } } }?,
	cozinha: { v: number, lado: string, a: number, largura: number, ilha: number? },
	banheiros: {
		{
			v: number,
			x: { number },
			z: { number },
			parede: string,
			porta: string,
			em: number,
			banheira: boolean?,
		}
	},
	paredes: { { eixo: string, pos: number, a: { number }, y: number, portas: { number }, inverte: boolean? } }?,
	porta: { v: number, lado: string, a: number, largura: number?, vidro: boolean?, cobertura: string? },
	servico: number?, -- onde fica a porta da garagem para a casa (z ou x, ao longo da parede)
	sacadas: { { v: number, lado: string, a: { number }, fundo: number } }?,
	chamines: { { number } }?, -- { x, z, altura, começo? } (começo: só a parte de cima do telhado)
	classe: string?, -- classe do imóvel (padrão: luxo)
	extra: ((Kit.Obra, Cores) -> ())?,
}

local VAO: { [string]: { number } } = { -- largura, intervalo, de y a y
	grandes = { 8, 3.4, 1.8, 9.6 },
	janelas = { 4, 4.2, 2.8, 9 },
	venezianas = { 4, 6, 2.6, 9 },
	estreitas = { 1.8, 2.8, 1.2, 9.8 },
	altinha = { 5, 3.4, 7, 9.4 },
}

local OPOSTO = { f = "t", t = "f", e = "d", d = "e" } :: { [string]: string }
local GIRO = { f = 0, t = 180, e = 90, d = -90 } :: { [string]: number }

local function baixo(v: Volume): number
	return v.y or 0
end
local function alto(v: Volume): number
	return baixo(v) + (v.h or Casa.ANDAR)
end

-- Um lado do volume: a linha da parede e o trecho dela.
local function linha(v: Volume, lado: string): (number, number, number)
	if lado == "f" then
		return v.z[1], v.x[1], v.x[2]
	elseif lado == "t" then
		return v.z[2], v.x[1], v.x[2]
	elseif lado == "e" then
		return v.x[1], v.z[1], v.z[2]
	end
	return v.x[2], v.z[1], v.z[2]
end

-- A obra vista de fora de uma parede: x corre por ela, -Z aponta para fora. `sinal`: o x da
-- obra nova é a posição ao longo da parede vezes ele.
local function deFora(o: Kit.Obra, lado: string, pos: number): (Kit.Obra, number)
	if lado == "f" or lado == "t" then
		return em(o, 0, 0, pos, GIRO[lado]), if lado == "f" then 1 else -1
	end
	return em(o, pos, 0, 0, GIRO[lado]), if lado == "d" then 1 else -1
end

local function vira(s: number, a: number, b: number): (number, number)
	return math.min(s * a, s * b), math.max(s * a, s * b)
end

-- O vizinho encostado neste lado, entre u e v: o trecho em comum.
local function vizinhos(ficha: Ficha, i: number, lado: string): { { any } }
	local v = ficha.volumes[i]
	local pos, a, b = linha(v, lado)
	local lista = {}
	for k, w in ficha.volumes do
		if k == i or w.aberto then
			continue
		end
		local p, c, d = linha(w, OPOSTO[lado])
		if math.abs(p - pos) > 0.01 or math.min(alto(v), alto(w)) - math.max(baixo(v), baixo(w)) < 1 then
			continue
		end
		local u0, u1 = math.max(a, c), math.min(b, d)
		if u1 - u0 > 0.5 then
			-- a parede em comum é de quem é mais alto (empate: do primeiro)
			local meu = alto(v) > alto(w) or (alto(v) == alto(w) and i < k)
			table.insert(lista, { u0, u1, w, meu, k })
		end
	end
	return lista
end

-- A passagem entre dois volumes vizinhos.
local function passagem(ficha: Ficha, v: Volume, w: Volume, u0: number, u1: number): Kit.Vao?
	if baixo(v) ~= baixo(w) then
		return nil
	end
	local y = baixo(v)
	if v.garagem or w.garagem then
		if v.garagem and w.garagem then
			return nil
		end
		local m = ficha.servico or (u0 + u1) / 2
		if m - 2 < u0 + 0.5 or m + 2 > u1 - 0.5 then
			return nil
		end
		return Q.vao(m - 2, m + 2, y, y + 8.4)
	end
	local largura = math.min(u1 - u0 - 3, if y > 0 then 8 else 12)
	if largura < 3.5 then
		return nil
	end
	local m = (u0 + u1) / 2
	return Q.vao(m - largura / 2, m + largura / 2, y, y + 9.6)
end

-- Um cômodo encosta nesta parede? (coordenada quase igual)
local function igual(a: number, b: number): boolean
	return math.abs(a - b) < 0.05
end

-- Trechos da parede de um volume que não podem ter janela comum: { a, b, tipo }.
local function reservas(ficha: Ficha, i: number, lado: string): { { any } }
	local v = ficha.volumes[i]
	local pos = linha(v, lado)
	local lista: { { any } } = {}
	local k = ficha.cozinha
	if k.v == i and k.lado == lado then
		table.insert(lista, { k.a - k.largura / 2 - 0.4, k.a + k.largura / 2 + 0.4, "cozinha" })
	end
	for _, b in ficha.banheiros do
		if b.v ~= i then
			continue
		end
		local r = { f = { b.z[1], b.x }, t = { b.z[2], b.x }, e = { b.x[1], b.z }, d = { b.x[2], b.z } }
		local q = r[lado] :: { any }
		if igual(q[1], pos) then
			table.insert(lista, { q[2][1], q[2][2], "banheiro" })
		end
	end
	local p = ficha.porta
	if p.v == i and p.lado == lado then
		local m = (p.largura or 6) / 2
		table.insert(lista, { p.a - m - 1.4, p.a + m + 1.4, "porta" })
	end
	for _, w in ficha.paredes or {} do
		-- parede de dentro que chega nesta: sem janela em cima dela
		if w.y == baixo(v) and (w.eixo == "x") == (lado == "e" or lado == "d") then
			if igual(w.a[1], pos) or igual(w.a[2], pos) then
				table.insert(lista, { w.pos - 0.6, w.pos + 0.6, "nada" })
			end
		end
	end
	return lista
end

-- Distribui janelas do estilo num trecho livre. Devolve os vãos (e a porta, se houver).
local function janelas(estilo: string, u: number, v: number, y: number, topo: number): ({ Kit.Vao }, Kit.Vao?)
	local vaos: { Kit.Vao } = {}
	local vao = VAO[estilo]
	if estilo == "cega" then
		return vaos, nil
	elseif vao then
		local w = vao[1]
		local livre = v - u - 1.6
		if livre < w then
			return vaos, nil
		end
		local n = math.max(1, math.floor((livre + vao[2]) / (w + vao[2])))
		for y0 = y, topo - 11, Casa.ANDAR do
			for i = 1, n do
				local m = u + (i - 0.5) * (v - u) / n
				table.insert(vaos, Q.vao(m - w / 2, m + w / 2, y0 + vao[3], y0 + vao[4]))
			end
		end
		return vaos, nil
	end
	local a, b = u + 1.1, v - 1.1
	if b - a < 2.6 then
		return vaos, nil
	end
	if estilo == "fita" then
		for y0 = y, topo - 11, Casa.ANDAR do
			table.insert(vaos, Q.vao(a, b, y0 + 5.2, y0 + 9))
		end
		return vaos, nil
	end
	if estilo == "servico" or (estilo == "fundos" and b - a < 7.4) then
		-- uma porta simples, no meio do trecho
		if b - a < 4.2 then
			return vaos, nil
		end
		local m, w = (a + b) / 2, math.min(b - a, 5) / 2
		table.insert(vaos, Q.vao(m - w, m + w, y, y + 8.6))
		return vaos, nil
	end
	-- altas e porta: do chão ao teto, em panos de até 24 studs
	local n = math.max(1, math.ceil((b - a) / 24))
	local porta: Kit.Vao? = nil
	for i = 1, n do
		local c = a + (i - 1) * (b - a) / n + (if i > 1 then 0.6 else 0)
		local d = a + i * (b - a) / n - (if i < n then 0.6 else 0)
		local comPorta = (estilo == "porta" or estilo == "fundos")
			and porta == nil
			and d - c >= 7.4
			and i >= (n + 1) / 2
		table.insert(vaos, Q.vao(c, d, if comPorta then y else y + 0.5, topo - 1.4))
		if comPorta then
			local m = (c + d) / 2
			porta = Q.vao(m - 3.3, m + 3.3, y, y + 8.6)
		end
	end
	return vaos, porta
end

local function corDe(v: Volume, c: Cores): Color3
	if v.cor == "base" then
		return c.base
	elseif v.cor == "madeira" then
		return c.madeira
	end
	return c.parede
end

local function revestir(
	f: Kit.Obra,
	u: number,
	v: number,
	y0: number,
	y1: number,
	vaos: { Kit.Vao },
	tipo: string,
	c: Cores
)
	for _, r in Kit.recortar(u, v, y0, y1, vaos) do
		if r[2] - r[1] < 0.3 or r[4] - r[3] < 0.3 then
			continue
		end
		if tipo == "pedra" then
			Q.pedras(f, r[1], r[2], r[3], r[4], -0.5, c.base)
		elseif tipo == "tora" then
			Q.toras(f, r[1], r[2], r[3], r[4], -0.5, c.madeira, y0)
		else
			Q.ripado(f, r[1], r[2], r[3], r[4], -0.5, c.madeira)
		end
	end
end

-- Portões da garagem ao longo da parede (a..b, já no x de quem olha de fora).
local function portoes(a: number, b: number, n: number): { Kit.Vao }
	local w = math.min(10, (b - a - 1 - (n + 1) * 1.1) / n)
	local vaos = {}
	for i = 1, n do
		local m = a + (i - 0.5) * (b - a) / n
		table.insert(vaos, Q.vao(m - w / 2, m + w / 2, 0, 9.4))
	end
	return vaos
end

local function parede(o: Kit.Obra, ficha: Ficha, i: number, lado: string)
	local v, c = ficha.volumes[i], ficha.cores
	local pos, a, b = linha(v, lado)
	local f, s = deFora(o, lado, pos)
	local y0, y1 = baixo(v), alto(v) - 1
	local cor = corDe(v, c)
	-- os cantos ficam com as paredes da frente e dos fundos
	local canto = if lado == "f" or lado == "t" then 0.5 else -0.5
	local viz = vizinhos(ficha, i, lado)
	local cortes = { a, b }
	for _, w in viz do
		table.insert(cortes, w[1])
		table.insert(cortes, w[2])
	end
	table.sort(cortes)
	for k = 1, #cortes - 1 do
		local u0, u1 = cortes[k], cortes[k + 1]
		if u1 - u0 < 0.05 then
			continue
		end
		local meio = (u0 + u1) / 2
		-- quem encosta neste trecho, de baixo para cima
		local donos: { { any } } = {}
		local outro = false
		for _, w in viz do
			if meio > w[1] and meio < w[2] then
				table.insert(donos, w)
				outro = outro or not w[4]
			end
		end
		local p0, p1 = vira(s, if igual(u0, a) then a - canto else u0, if igual(u1, b) then b + canto else u1)
		if outro then
			continue -- a parede é do vizinho
		end
		if #donos > 0 then
			table.sort(donos, function(x: { any }, y: { any }): boolean
				return baixo(x[3]) < baixo(y[3])
			end)
			local feita = y0
			for _, dono in donos do
				local w = dono[3] :: Volume
				local vao = passagem(ficha, v, w, dono[1], dono[2])
				local m0, m1 = math.max(y0, baixo(w)), math.min(y1, alto(w) - 1)
				local vaos = {}
				if vao then
					local q0, q1 = vira(s, vao[1], vao[2])
					vaos[1] = Q.vao(q0, q1, vao[3], vao[4])
				end
				if m0 > feita + 0.05 then
					Q.fora(f, "x", 0, -1, p0, p1, feita, m0, cor)
				end
				f:parede("x", 0, p0, p1, m0, m1, 1, Q.INTERNA, vaos)
				if vao and (v.garagem or w.garagem) then
					-- abre para dentro da casa
					M.porta(f, "x", 0, vaos[1], v.garagem ~= nil)
				end
				feita = m1
			end
			if y1 > feita + 0.05 then
				Q.fora(f, "x", 0, -1, p0, p1, feita, y1, cor)
			end
			continue
		end
		-- parede de fora
		local vaos: { Kit.Vao } = {}
		if v.garagem and v.garagem.lado == lado then
			vaos = portoes(p0, p1, v.garagem.n)
			Q.fora(f, "x", 0, -1, p0, p1, y0, y1, cor, vaos)
			for _, q in vaos do
				f:enfeite("Batente", q[1] - 0.4, q[1], 0, q[4] + 0.4, -0.62, -0.4, c.caixilho or M.METAL)
				f:enfeite("Batente", q[2], q[2] + 0.4, 0, q[4] + 0.4, -0.62, -0.4, c.caixilho or M.METAL)
				f:enfeite("Batente", q[1], q[2], q[4], q[4] + 0.4, -0.62, -0.4, c.caixilho or M.METAL)
			end
		else
			local estilo = (v :: any)[lado] or "cega"
			local ocupados = {}
			for _, r in reservas(ficha, i, lado) do
				local r0, r1 = vira(s, r[1], r[2])
				table.insert(ocupados, { r0, r1, r[3] })
			end
			table.sort(ocupados, function(x: { any }, y: { any }): boolean
				return x[1] < y[1]
			end)
			local vidros: { { any } } = {}
			local cursor = p0 + 0.6
			local function livre(ate: number)
				if ate - cursor > 1.5 then
					local lista, porta = janelas(estilo, cursor, ate, y0, y1)
					if #lista == 1 and lista[1][3] == y0 and not porta and estilo ~= "altas" then
						local vp = lista[1]
						table.insert(vaos, vp)
						f:portaNoVao("x", 0, vp, c.porta or c.madeira, c.caixilho or M.METAL, estilo == "fundos", true)
						return
					end
					for n, j in lista do
						table.insert(vaos, j)
						local tem = porta and porta[1] > j[1] and porta[2] < j[2]
						table.insert(
							vidros,
							{ j, if VAO[estilo] then estilo else "vidro", if tem then porta else nil, n }
						)
					end
				end
			end
			for _, r in ocupados do
				if r[2] <= p0 or r[1] >= p1 then
					continue
				end
				livre(math.min(r[1], p1))
				local q0, q1 = math.max(r[1], p0 + 0.6), math.min(r[2], p1 - 0.6)
				local j: Kit.Vao? = nil
				if r[3] == "cozinha" and q1 - q0 > 6 then
					j = Q.vao(q0 + 4.4, q1 - 4.4, y0 + 4.4, y0 + 8.6)
				elseif r[3] == "banheiro" and q1 - q0 > 5 then
					local m = (q0 + q1) / 2
					j = Q.vao(m - 1.8, m + 1.8, y0 + 8.4, y0 + 10)
				elseif r[3] == "porta" then
					local w = (ficha.porta.largura or 6) / 2
					local m = s * ficha.porta.a
					local vp = Q.vao(m - w, m + w, y0, y0 + 8.8)
					table.insert(vaos, vp)
					f:portaNoVao("x", 0, vp, c.porta or c.madeira, c.caixilho or M.METAL, ficha.porta.vidro == true)
				end
				if j then
					table.insert(vaos, j)
					table.insert(vidros, { j, "vidro" })
				end
				cursor = math.max(cursor, math.min(r[2], p1))
			end
			livre(p1 - 0.6)
			Q.fora(f, "x", 0, -1, p0, p1, y0, y1, cor, vaos)
			for _, g in vidros do
				local j = g[1] :: Kit.Vao
				if g[2] == "janelas" or g[2] == "venezianas" then
					f:janela("x", 0, j, c.caixilho or World.quartzo, c.moldura or World.quartzo)
					if g[2] == "venezianas" then
						for _, x in { j[1] - 2, j[2] + 0.6 } do
							f:enfeite("Veneziana", x, x + 1.4, j[3], j[4], -0.68, -0.5, c.porta or c.madeira)
							for h = j[3] + 0.6, j[4] - 0.6, 0.9 do
								f:enfeite("Ripa", x + 0.15, x + 1.25, h, h + 0.2, -0.76, -0.68, c.porta or c.madeira)
							end
						end
					end
				else
					Q.vidraca(f, "x", 0, j, g[3], true) -- a porta abre para fora
				end
			end
			local acab = v.acab and v.acab[lado]
			if acab then
				revestir(f, p0, p1, y0, y1, vaos, acab, c)
			end
		end
	end
end

-- Trechos da beira de cima (lado) sem outro andar encostado ou por cima.
local function beiraLivre(ficha: Ficha, i: number, lado: string): { { number } }
	local v = ficha.volumes[i]
	local pos, a, b = linha(v, lado)
	local topo = alto(v)
	local furos = {}
	for k, w in ficha.volumes do
		if k ~= i and alto(w) > topo + 0.5 and baixo(w) <= topo + 0.5 then
			local p0, _, _ = linha(w, if lado == "f" or lado == "t" then "f" else "e")
			local p1, c, d = linha(w, if lado == "f" or lado == "t" then "t" else "d")
			if pos >= p0 - 0.05 and pos <= p1 + 0.05 then
				table.insert(furos, { c, d, 0, 1 })
			end
		end
	end
	local livres = {}
	for _, r in Kit.recortar(a, b, 0, 1, furos) do
		table.insert(livres, { r[1], r[2] })
	end
	return livres
end

local function furosDaEscada(ficha: Ficha, y: number): { Kit.Vao }
	local furos = {}
	for _, e in ficha.escadas or {} do
		if igual(e.y + Casa.ANDAR, y) then
			table.insert(furos, { e.x[1], e.x[2], math.min(e.z[1], e.z[2]), math.max(e.z[1], e.z[2]) })
		end
	end
	return furos
end

-- Até onde o telhado passa da parede numa ponta: beiral ("livre"); até a parede de um volume
-- mais alto ("colado"); ou para dentro do telhado do vizinho da mesma altura ("emenda").
local function pontaDoTelhado(ficha: Ficha, i: number, lado: string, fora: number, r: number): (number, string)
	local v = ficha.volumes[i]
	local pos, a, b = linha(v, lado)
	local topo = alto(v)
	local como = "livre"
	for k, w in ficha.volumes do
		if k == i or w.aberto then
			continue
		end
		local p, c, d = linha(w, OPOSTO[lado])
		if math.abs(p - pos) > 0.05 or math.min(b, d) - math.max(a, c) < (b - a) * 0.5 then
			continue
		end
		if alto(w) > topo + 0.5 and baixo(w) <= topo + 0.5 then
			return -0.5, "colado"
		end
		local teto = w.teto or "reto"
		if igual(alto(w), topo) and (teto == "quatro" or (teto ~= v.teto and string.sub(teto, 1, 4) == "duas")) then
			como = "emenda"
		end
	end
	return if como == "emenda" then r else fora, como
end

local function telhado(o: Kit.Obra, ficha: Ficha, i: number)
	local v, c = ficha.volumes[i], ficha.cores
	local x0, x1, z0, z1 = v.x[1], v.x[2], v.z[1], v.z[2]
	local topo = alto(v)
	local tipo = v.teto or "reto"
	local g = o:grupo("Telhado")
	if tipo == "agua" then
		local incl = v.inclina or 0.25
		Q.agua(g, x0 - 1.4, x1 + 1.4, z0 - 1.6, z1 - 0.5, topo - 0.4, incl, c.telha, c.forro)
		return
	end
	local sobra = if tipo == "reto" or tipo == "terraco" then math.max(v.beiral or 0.5, 0.5) else 0.5
	local faixa = c.faixa or World.quartzo
	-- a laje cobre o volume; o beiral só passa onde não há vizinho mais alto
	if v.vao then
		-- só a cinta em cima das paredes; o telhado fica à vista
		for _, r in Kit.recortar(x0 - 0.5, x1 + 0.5, z0 - 0.5, z1 + 0.5, { { x0 + 0.5, x1 - 0.5, z0 + 0.5, z1 - 0.5 } }) do
			g:caixa("Cinta", r[1], r[2], topo - 1, topo, r[3], r[4], c.madeira, LENHO)
		end
	else
		g:laje("Laje", x0 - 0.5, x1 + 0.5, z0 - 0.5, z1 + 0.5, topo - 1, topo, faixa, furosDaEscada(ficha, topo))
	end
	if tipo == "quatro" or tipo == "duasx" or tipo == "duasz" then
		local incl = v.inclina or 0.5
		local fora = v.avanco or 1.8
		local y = topo + 0.25 - (fora - 0.5) * incl
		-- a cumeeira corre ao longo de z? (quatro águas: ao longo do lado maior)
		local quatro = tipo == "quatro"
		local aoLongo = tipo == "duasz" or (quatro and z1 - z0 > x1 - x0)
		-- `r`: meia largura do telhado, de beiral a beiral
		local meia = (if aoLongo then x1 - x0 else z1 - z0) / 2
		local a, b = if aoLongo then "f" else "e", if aoLongo then "t" else "d"
		local ponta = v.ponta or fora
		local ea, comoA = pontaDoTelhado(ficha, i, a, ponta, meia + fora)
		local eb, comoB = pontaDoTelhado(ficha, i, b, ponta, meia + fora)
		local esq, dir = quatro and comoA == "livre", quatro and comoB == "livre"
		local cume = topo + (meia + 0.5) * incl - 0.1
		-- visto de lado: o x novo é o z da casa e o z novo é -x
		local l = em(g, 0, 0, 0, -90)
		if aoLongo then
			Q.telhado(l, z0 - ea, z1 + eb, -x1 - fora, -x0 + fora, y, incl, esq, dir, c.telha, c.forro)
		else
			Q.telhado(g, x0 - ea, x1 + eb, z0 - fora, z1 + fora, y, incl, esq, dir, c.telha, c.forro)
		end
		for k, como in { comoA, comoB } do
			if quatro or como ~= "livre" then
				continue
			end
			local estilo = v.oitao and v.oitao[if k == 1 then a else b]
			local vidro = estilo == "vidro"
			local grosso = if vidro then 0.15 else 0.5
			-- a obra do oitão, com a cara para fora em -Z
			local w: Kit.Obra
			local u0, u1
			if aoLongo then
				w = em(g, 0, 0, if k == 1 then z0 else z1, if k == 1 then 0 else 180)
				u0, u1 = if k == 1 then x0 else -x1, if k == 1 then x1 else -x0
			else
				w = em(g, if k == 1 then x0 else x1, 0, 0, if k == 1 then 90 else -90)
				u0, u1 = if k == 1 then -z1 else z0, if k == 1 then -z0 else z1
			end
			Q.oitao(w, u0 - 0.5, u1 + 0.5, topo, cume, -grosso, grosso, corDe(v, c), vidro)
			if estilo == "ripa" or estilo == "tora" then
				Q.oitaoDeMadeira(w, u0 - 0.5, u1 + 0.5, topo, cume, -0.5, c.madeira, estilo == "tora")
			end
		end
		if v.vao then
			-- tesouras: linha, pendural e pernas, com uma luminária em cada
			local p0, p1 = if aoLongo then z0 else x0, if aoLongo then z1 else x1
			local q0, q1 = if aoLongo then x0 else z0, if aoLongo then x1 else z1
			local n = math.max(1, math.floor((p1 - p0) / 11 + 0.5))
			for k = 1, n do
				local p = p0 + (k - 0.5) * (p1 - p0) / n
				-- de frente para o comprimento: x é a largura
				local w = if aoLongo then em(g, 0, 0, p, 0) else em(g, p, 0, 0, -90)
				local m = (q0 + q1) / 2
				local sobe = v.tirante or 0
				local y0 = topo - 0.95 + sobe
				local mi = (q1 - q0) / 2 - 0.4 - sobe / incl
				w:enfeite("Tesoura", m - mi, m + mi, y0, y0 + 0.8, -0.35, 0.35, c.madeira, LENHO)
				w:enfeite("Tesoura", m - 0.3, m + 0.3, y0 + 0.8, cume - 0.9, -0.3, 0.3, c.madeira, LENHO)
				if sobe == 0 then
					for _, s in { -1, 1 } do
						local alto2 = Vector3.new(m + s * (q1 - q0) / 4, topo + (q1 - q0) / 4 * incl, 0)
						w:barra("Tesoura", Vector3.new(m, topo, 0), alto2, 0.45, 0.45, c.madeira)
					end
				end
				w:luminaria(m, y0, 0, 2.2, 0.8, 26, 0.42)
			end
		end
		return
	end
	for _, lado in { "f", "t", "e", "d" } do
		local pos = linha(v, lado)
		local f, s = deFora(g, lado, pos)
		for _, t in beiraLivre(ficha, i, lado) do
			local p0, p1 = vira(s, t[1], t[2])
			if sobra > 0.5 then
				f:enfeite("Beiral", p0 - sobra, p1 + sobra, topo - 0.9, topo + 0.02, -sobra, -0.5, faixa)
				f:enfeite(
					"Forro",
					p0 - sobra + 0.3,
					p1 + sobra - 0.3,
					topo - 1,
					topo - 0.9,
					-sobra + 0.3,
					-0.5,
					c.madeira,
					LENHO
				)
			end
			if tipo == "terraco" then
				f:guarda("x", 0, p0, p1, topo, c.caixilho or M.METAL)
			else
				f:caixa("Platibanda", p0 - 0.5, p1 + 0.5, topo, topo + 1.1, -0.5, 0.2, corDe(v, c))
				f:enfeite("Rufo", p0 - 0.6, p1 + 0.6, topo + 1.1, topo + 1.3, -0.65, 0.35, c.caixilho or M.METAL)
			end
		end
	end
	if tipo == "terraco" then
		-- piso do terraço, só onde não há andar em cima
		local furos = {}
		for k, w in ficha.volumes do
			if k ~= i and igual(baixo(w), topo) then
				table.insert(furos, { w.x[1], w.x[2], w.z[1], w.z[2] })
			end
		end
		for _, r in Kit.recortar(x0, x1, z0, z1, furos) do
			g:enfeite("PisoDoTerraco", r[1], r[2], topo, topo + 0.07, r[3], r[4], c.madeira, Enum.Material.WoodPlanks)
		end
	end
end

local function volume(o: Kit.Obra, ficha: Ficha, i: number)
	local v, c = ficha.volumes[i], ficha.cores
	local x0, x1, z0, z1 = v.x[1], v.x[2], v.z[1], v.z[2]
	local y = baixo(v)
	local g = o:grupo(if v.garagem then "AlaDaGaragem" else "Volume" .. i)
	if y == 0 then
		g:caixa("Piso", x0 - 0.5, x1 + 0.5, -1.6, 0, z0 - 0.5, z1 + 0.5, World.quartzo)
	else
		-- a parte em balanço precisa do próprio chão
		local furos = furosDaEscada(ficha, y)
		for _, w in ficha.volumes do
			if igual(alto(w), y) then
				table.insert(furos, { w.x[1] - 0.5, w.x[2] + 0.5, w.z[1] - 0.5, w.z[2] + 0.5 })
			end
		end
		g:laje("Laje", x0 - 0.5, x1 + 0.5, z0 - 0.5, z1 + 0.5, y - 1, y, c.faixa or World.quartzo, furos)
	end
	if v.aberto and v.teto == "agua" then
		-- alpendre: pilares de madeira na beira de fora, viga e mãos-francesas
		local n = math.max(1, math.floor((x1 - x0) / 9 + 0.5))
		local topo = alto(v) - 0.6
		for k = 0, n do
			local x = x0 + 0.5 + (x1 - x0 - 1) * k / n
			g:caixa("Pilar", x - 0.45, x + 0.45, y, topo - 0.8, z0 + 0.1, z0 + 1, c.madeira, LENHO)
			g:caixa("Base", x - 0.8, x + 0.8, y, y + 1.4, z0 - 0.25, z0 + 1.35, c.base)
			for _, s in { -1, 1 } do
				if (k > 0 or s > 0) and (k < n or s < 0) then
					local de, ate = Vector3.new(x, topo - 3, z0 + 0.55), Vector3.new(x + s * 2, topo - 0.9, z0 + 0.55)
					g:barra("MaoFrancesa", de, ate, 0.4, 0.4, c.madeira)
				end
			end
		end
		g:enfeite("Viga", x0 - 0.6, x1 + 0.6, topo - 0.8, topo, z0 + 0.1, z0 + 1, c.madeira, LENHO)
		g:enfeite(
			"Tabuas",
			x0 - 0.5,
			x1 + 0.5,
			0,
			0.05,
			z0 - 0.5,
			z1 - 0.5,
			c.piso or c.madeira,
			Enum.Material.WoodPlanks
		)
		telhado(o, ficha, i)
		return
	end
	if v.aberto then
		for _, x in { x0, x1 } do
			for _, z in { z0, z1 } do
				g:caixa("Pilar", x - 0.5, x + 0.5, y, alto(v) - 1, z - 0.5, z + 0.5, corDe(v, c))
			end
		end
		telhado(o, ficha, i)
		return
	end
	for _, lado in { "f", "t", "e", "d" } do
		parede(g, ficha, i, lado)
	end
	if v.garagem then
		local l = v.garagem.lado
		local pos, a, b = linha(v, l)
		local f, s = deFora(o, l, pos)
		local p0, p1 = vira(s, a, b)
		local fundo = if l == "f" or l == "t" then z1 - z0 else x1 - x0
		Q.garagem(f, p0 + 0.5, p1 - 0.5, -0.5, fundo - 0.5, portoes(p0 - 0.5, p1 + 0.5, v.garagem.n), c.portao)
	else
		local furos = furosDaEscada(ficha, y)
		for _, r in Kit.recortar(x0 + 0.5, x1 - 0.5, z0 + 0.5, z1 - 0.5, furos) do
			if v.pedra then
				P.piso(g, r[1], r[2], r[3], r[4], y, World.branco, MARMORE)
			else
				Q.tabua(g, r[1], r[2], r[3], r[4], y, c.piso or c.madeira)
			end
		end
		local topo = alto(v) - 1
		if v.vao then
			telhado(o, ficha, i)
			return
		end
		local nx, nz = math.max(1, math.floor((x1 - x0) / 17 + 0.5)), math.max(1, math.floor((z1 - z0) / 17 + 0.5))
		for a = 1, nx do
			for b = 1, nz do
				local x, z = x0 + (a - 0.5) * (x1 - x0) / nx, z0 + (b - 0.5) * (z1 - z0) / nz
				local cai = if (v.h or 12) > 12 then 5 else 0
				if cai > 0 then
					g:enfeite("Fio", x - 0.05, x + 0.05, topo - cai, topo, z - 0.05, z + 0.05, M.METAL)
				end
				g:luminaria(x, topo - cai, z, if cai > 0 then 3 else 2.4, if cai > 0 then 3 else 0.7, 22, 0.36)
			end
		end
	end
	telhado(o, ficha, i)
end

local function escadas(o: Kit.Obra, ficha: Ficha)
	for _, e in ficha.escadas or {} do
		local g = o:grupo("Escada")
		local topo = e.y + Casa.ANDAR
		local x0, x1, za, zb = e.x[1], e.x[2], e.z[1], e.z[2]
		g:lance(x0, x1, za, zb, e.y, topo, if e.y == 0 then 0 else nil, ficha.cores.piso or ficha.cores.madeira)
		-- guarda-corpo onde a escada não encosta numa parede do andar de cima
		local z0, z1 = math.min(za, zb), math.max(za, zb)
		for _, x in { x0, x1 } do
			local encosta = false
			for _, v in ficha.volumes do
				if igual(baixo(v), topo) and (math.abs(v.x[1] - x) < 1.2 or math.abs(v.x[2] - x) < 1.2) then
					encosta = encosta or (z0 >= v.z[1] and z1 <= v.z[2])
				end
			end
			if e.solta then
				g:barra("Corrimao", Vector3.new(x, e.y + 3.4, za), Vector3.new(x, topo + 3.4, zb), 0.25, 0.35, M.METAL)
				continue
			end
			if not encosta then
				local fora = if x == x0 then -0.15 else 0.15
				g:guarda("z", x + fora, z0, z1, topo, M.METAL)
				g:barra("Corrimao", Vector3.new(x, e.y + 3.4, za), Vector3.new(x, topo + 3.4, zb), 0.25, 0.35, M.METAL)
			end
		end
		if e.solta then
			continue
		end
		local continua = false
		for _, outra in ficha.escadas or {} do
			continua = continua or (igual(outra.y, topo) and igual(outra.x[1], x0) and igual(outra.z[1], za))
		end
		if not continua then
			g:guarda("x", za + (if zb > za then -0.15 else 0.15), x0, x1, topo, M.METAL)
		end
	end
end

-- Mezanino: laje com tábuas e guarda-corpo na beira de z[2], menos no fim da escada.
local function mezaninos(o: Kit.Obra, ficha: Ficha)
	for _, m in ficha.mezaninos or {} do
		local g = o:grupo("Mezanino")
		local c = ficha.cores
		local x0, x1, z0, z1 = m.x[1], m.x[2], m.z[1], m.z[2]
		g:caixa("Laje", x0, x1, m.y - 0.8, m.y, z0, z1, c.madeira, LENHO)
		Q.tabua(g, x0, x1, z0, z1, m.y, c.piso or c.madeira)
		for _, t in { { x0, m.escada[1] }, { m.escada[2], x1 } } do
			if t[2] - t[1] > 0.6 then
				g:guarda("x", z1 - 0.3, t[1], t[2], m.y, M.METAL)
			end
		end
		g:luminaria((x0 + x1) / 2, m.y - 0.8, (z0 + z1) / 2, 2, 0.6, 18, 0.35)
	end
end

local function banheiros(o: Kit.Obra, ficha: Ficha)
	for _, b in ficha.banheiros do
		local v = ficha.volumes[b.v]
		local y = baixo(v)
		local teto = y + 11
		local g = o:grupo("BanheiroComParedes")
		local x0, x1, z0, z1 = b.x[1], b.x[2], b.z[1], b.z[2]
		local lados = {
			f = { "x", z0, x0, x1, v.z[1] },
			t = { "x", z1, x0, x1, v.z[2] },
			e = { "z", x0, z0, z1, v.x[1] },
			d = { "z", x1, z0, z1, v.x[2] },
		} :: { [string]: { any } }
		for lado, q in lados do
			if igual(q[2], q[5]) then
				continue
			end
			local vaos = {}
			if b.porta == lado then
				vaos = { Q.vao(b.em - 2, b.em + 2, y, y + 8.4) }
			end
			Q.dentro(g, q[1], q[2], q[3], q[4], y, teto, vaos)
			if #vaos > 0 then
				-- abre para fora do banheiro
				M.porta(g, q[1], q[2], vaos[1], lado == "f" or lado == "e")
			end
		end
		P.piso(g, x0 + 0.4, x1 - 0.4, z0 + 0.4, z1 - 0.4, y + 0.03, World.branco, MARMORE)
		if v.vao then
			g:caixa("Forro", x0, x1, teto, teto + 0.4, z0, z1, ficha.cores.madeira, LENHO)
		end
		-- as peças encostam na parede do fundo
		local w, d = x1 - x0 - 1, z1 - z0
		local base = if b.parede == "t"
			then em(g, (x0 + x1) / 2, y, z1 - 0.5, 0)
			else em(g, (x0 + x1) / 2, y, z0 + 0.5, 180)
		Q.banheiro(base, {
			pia = -w / 2 + 2,
			larguraDaPia = 3.4,
			vaso = -w / 2 + 5.2,
			box = w / 2 - 2.1,
			banheira = if b.banheira and d >= 12 then { w / 2 - 2.8, -d + 3.6, 5, 3.4 } else nil,
		}, ficha.cores.cozinha or ficha.cores.madeira)
		g:luminaria((x0 + x1) / 2, teto, (z0 + z1) / 2, 1.4, 1.4, 14, 0.35, true)
	end
end

-- A obra da cozinha: +Z para a parede dela.
local function naCozinha(o: Kit.Obra, ficha: Ficha): (Kit.Obra, number)
	local k = ficha.cozinha
	local v = ficha.volumes[k.v]
	local pos = linha(v, k.lado)
	local y = baixo(v)
	if k.lado == "t" then
		return em(o, k.a, y, pos - 1.5, 0), v.z[2] - v.z[1]
	elseif k.lado == "f" then
		return em(o, k.a, y, pos + 1.5, 180), v.z[2] - v.z[1]
	elseif k.lado == "d" then
		return em(o, pos - 1.5, y, k.a, 90), v.x[2] - v.x[1]
	end
	return em(o, pos + 1.5, y, k.a, -90), v.x[2] - v.x[1]
end

Casa.ILHA = 6.4 -- do balcão até a ilha

local function cozinha(o: Kit.Obra, ficha: Ficha)
	local k, c = ficha.cozinha, ficha.cores
	local g, fundo = naCozinha(o, ficha)
	local comVizinho = false
	for _, w in vizinhos(ficha, k.v, k.lado) do
		comVizinho = comVizinho or (w[1] < k.a + k.largura / 2 and w[2] > k.a - k.largura / 2)
	end
	local cor = c.cozinha or c.madeira
	Q.cozinha(g, k.largura, cor, not comVizinho)
	local ilha = k.ilha or 0
	if ilha > 0 then
		assert(fundo >= 16, "cozinha rasa demais para uma ilha com banquetas")
		Q.ilha(em(g, 0, 0, -Casa.ILHA), ilha, cor)
		Q.pendentes(em(g, 0, 0, -Casa.ILHA), ilha - 1, 11, math.max(2, math.floor(ilha / 3.5)))
	end
	g:ponto("cozinha", 0, 3, -3.2, 180)
end

local function entrada(o: Kit.Obra, ficha: Ficha)
	local p, c = ficha.porta, ficha.cores
	local pos = linha(ficha.volumes[p.v], p.lado)
	local f, s = deFora(o, p.lado, pos)
	local x = s * p.a
	local m = (p.largura or 6) / 2
	f:caixa("Soleira", x - m - 2, x + m + 2, -1.6, 0.04, -5.5, -0.5, c.base)
	local cob = p.cobertura
	if cob == "marquise" then
		f:caixa("Marquise", x - m - 3, x + m + 3, 9.8, 10.6, -7, -0.5, c.faixa or c.base)
		f:enfeite("Forro", x - m - 2.6, x + m + 2.6, 9.7, 9.8, -6.6, -0.5, c.madeira, LENHO)
		f:luminaria(x, 9.7, -3.6, 1.2, 1.2, 12, 0.2)
	elseif cob == "portico" then
		-- colunas brancas de dois andares
		for _, k in { -m - 3.4, -m - 0.2, m + 0.2, m + 3.4 } do
			f:coluna("Coluna", x + k, -6, 0.04, 20.6, 1.6, World.quartzo)
			f:caixa("Base", x + k - 1.1, x + k + 1.1, 0, 0.9, -7.1, -4.9, World.quartzo)
			f:enfeite("Capitel", x + k - 1.1, x + k + 1.1, 19.9, 20.6, -7.1, -4.9, World.quartzo)
		end
		f:caixa("Entablamento", x - m - 5, x + m + 5, 20.6, 22, -7.6, -0.5, World.quartzo)
		f:frontao(x - m - 5, x + m + 5, 22, 26, -7.4, -0.5, World.quartzo)
		f:caixa("Soleira", x - m - 5, x + m + 5, -1.6, 0.03, -7.6, -0.5, World.quartzo)
		f:luminaria(x, 20.6, -3.6, 1.6, 1.6, 22, 0.25)
	elseif cob == "colunas" then
		-- varanda baixa com telhadinho reto e duas colunas
		for _, k in { -m - 2.2, m + 2.2 } do
			f:coluna("Coluna", x + k, -6, 0.04, 9.8, 1.2, World.quartzo)
		end
		f:caixa("Marquise", x - m - 3.2, x + m + 3.2, 9.8, 11, -7, -0.5, World.quartzo)
		f:guarda("x", -6.6, x - m - 3, x + m + 3, 11, c.caixilho or M.METAL)
		f:luminaria(x, 9.8, -3.6, 1.2, 1.2, 12, 0.2)
	elseif cob == "pergola" then
		for _, k in { -m - 2.6, m + 2.6 } do
			f:caixa("Pilar", x + k - 0.4, x + k + 0.4, 0, 9.6, -7.6, -6.8, c.madeira, LENHO)
			f:enfeite("Viga", x + k - 0.3, x + k + 0.3, 9.6, 10.3, -8.4, -0.5, c.madeira, LENHO)
		end
		for k = 0, 6 do
			local z = -8 + k * 1.15
			f:enfeite("Ripa", x - m - 3.6, x + m + 3.6, 10.3, 10.8, z, z + 0.35, c.madeira, LENHO)
		end
	elseif cob == "oitao" then
		-- telhadinho de duas águas sobre dois pilares
		for _, k in { -m - 1.8, m + 1.8 } do
			f:caixa("Pilar", x + k - 0.5, x + k + 0.5, 0, 10, -6.6, -5.6, c.madeira, LENHO)
		end
		f:caixa("Viga", x - m - 2.6, x + m + 2.6, 10, 10.7, -6.8, -0.5, c.madeira, LENHO)
		f:frontao(x - m - 2.4, x + m + 2.4, 10.7, 10.7 + (m + 2.4) * 0.6, -6.4, -5.8, c.parede)
		local l = em(f, 0, 0, 0, -90)
		Q.telhado(l, -7.6, -0.6, -x - m - 3.6, -x + m + 3.6, 10.1, 0.6, false, false, c.telha, c.forro)
	end
	if cob ~= "portico" then
		for _, k in { -m - 1.3, m + 1.3 } do
			Q.arandela(em(f, x + k, 6.8, -0.5))
		end
	end
	local pt = f:ponto("casa", x, 3, -3.5, 180)
	pt:SetAttribute("classe", ficha.classe or "luxo")
end

local function sacadas(o: Kit.Obra, ficha: Ficha)
	for _, b in ficha.sacadas or {} do
		local v = ficha.volumes[b.v]
		local pos = linha(v, b.lado)
		local f, s = deFora(o, b.lado, pos)
		local y = baixo(v)
		local a0, a1 = vira(s, b.a[1], b.a[2])
		f:caixa("Sacada", a0, a1, y - 0.9, y + 0.02, -b.fundo - 0.5, -0.5, ficha.cores.faixa or World.quartzo)
		local cor = ficha.cores.caixilho or M.METAL
		f:guarda("x", -b.fundo - 0.3, a0, a1, y, cor)
		f:guarda("z", a0 + 0.2, -b.fundo - 0.3, -0.5, y, cor)
		f:guarda("z", a1 - 0.2, -b.fundo - 0.3, -0.5, y, cor)
	end
end

function Casa.construir(o: Kit.Obra, ficha: Ficha)
	for i in ficha.volumes do
		volume(o, ficha, i)
	end
	escadas(o, ficha)
	mezaninos(o, ficha)
	banheiros(o, ficha)
	for _, w in ficha.paredes or {} do
		local vaos = {}
		for _, p in w.portas do
			table.insert(vaos, Q.vao(p - 2, p + 2, w.y, w.y + 8.4))
		end
		local g = o:grupo("Divisoria")
		Q.dentro(g, w.eixo, w.pos, w.a[1], w.a[2], w.y, w.y + 11, vaos)
		Q.portas(g, w.eixo, w.pos, vaos, w.inverte)
	end
	cozinha(o, ficha)
	entrada(o, ficha)
	sacadas(o, ficha)
	for _, q in ficha.chamines or {} do
		local cor = ficha.cores.base
		o:caixa("Chamine", q[1] - 2, q[1] + 2, q[4] or 0, q[3], q[2] - 1.5, q[2] + 1.5, cor)
		if ficha.cores.telha then
			-- casa de montanha: chaminé de pedra, mais larga embaixo
			local g = em(o, q[1], 0, q[2])
			for k = 0, 3 do
				local l = if k % 2 == 0 then 2 else 1.5
				local a = if k % 2 == 0 then 1.5 else 2
				Q.pedras(em(g, 0, 0, 0, k * 90), -l - 0.2, l + 0.2, q[4] or 0, q[3], -a, cor)
			end
			if not q[4] then
				g:caixa("Base", -2.8, 2.8, -1.6, 3.4, -2.2, 2.2, cor:Lerp(World.cinza, 0.15))
			end
		end
		o:enfeite("Chamine", q[1] - 2.4, q[1] + 2.4, q[3], q[3] + 0.6, q[2] - 1.9, q[2] + 1.9, World.cinza)
	end
	if ficha.extra then
		ficha.extra(o, ficha.cores)
	end
end

-- Quantos carros cabem na garagem.
function Casa.vagas(ficha: Ficha): number
	local n = 0
	for _, v in ficha.volumes do
		if v.garagem then
			n += v.garagem.n
		end
	end
	return n
end

-- Onde uma pessoa precisa caber (para os testes): portas, passagens, cozinha, banheiros,
-- pé e alto das escadas. As medidas são do meio do corpo.
function Casa.livres(ficha: Ficha): { [string]: Vector3 }
	local lugares: { [string]: Vector3 } = {}
	local o = Kit.nova(workspace, CFrame.identity)
	local function onde(g: Kit.Obra, x: number, y: number, z: number): Vector3
		return (g.cf * CFrame.new(x, y, z)).Position
	end
	local p = ficha.porta
	local f, s = deFora(o, p.lado, (linha(ficha.volumes[p.v], p.lado)))
	lugares.fora_da_porta = onde(f, s * p.a, 3, -4)
	lugares.porta = onde(f, s * p.a, 3, 0)
	lugares.dentro_da_porta = onde(f, s * p.a, 3, 4)
	local k = naCozinha(o, ficha)
	lugares.cozinha = onde(k, 0, 3, -3.2)
	if ficha.cozinha.ilha then
		-- atrás das banquetas dá para passar
		lugares.atras_das_banquetas = onde(k, 0, 3, -Casa.ILHA - 5.2)
	end
	for i, v in ficha.volumes do
		if v.aberto then
			continue
		end
		for _, lado in { "f", "t", "e", "d" } do
			local pos = linha(v, lado)
			for _, w in vizinhos(ficha, i, lado) do
				if not w[4] then
					continue
				end
				local vao = passagem(ficha, v, w[3], w[1], w[2])
				if vao then
					local g, t = deFora(o, lado, pos)
					local m = t * (vao[1] + vao[2]) / 2
					for _, z in { -2.4, 0, 2.4 } do
						lugares[`passagem_{i}_{w[5]}_{z}`] = onde(g, m, baixo(v) + 3, z)
					end
				end
			end
		end
	end
	for i, b in ficha.banheiros do
		local y = baixo(ficha.volumes[b.v]) + 3
		local dentroX = { e = b.x[1], d = b.x[2] }
		local dentroZ = { f = b.z[1], t = b.z[2] }
		for _, longe in { -2.6, 0, 2.6 } do
			local x = dentroX[b.porta] or b.em
			local z = dentroZ[b.porta] or b.em
			if dentroX[b.porta] then
				x += longe
			else
				z += longe
			end
			lugares[`banheiro_{i}_{longe}`] = Vector3.new(x, y, z)
		end
	end
	for i, e in ficha.escadas or {} do
		local m = (e.x[1] + e.x[2]) / 2
		local d = if e.z[2] > e.z[1] then 1 else -1
		lugares[`pe_da_escada_{i}`] = Vector3.new(m, e.y + 3, e.z[1] - d * 2.2)
		lugares[`alto_da_escada_{i}`] = Vector3.new(m, e.y + 15, e.z[2] + d * 1.6)
		lugares[`meio_da_escada_{i}`] = Vector3.new(m, e.y + 11.2, (e.z[1] + e.z[2]) / 2)
	end
	for i, w in ficha.paredes or {} do
		for n, a in w.portas do
			for _, longe in { -2, 0, 2 } do
				lugares[`divisoria_{i}_{n}_{longe}`] = if w.eixo == "x"
					then Vector3.new(a, w.y + 3, w.pos + longe)
					else Vector3.new(w.pos + longe, w.y + 3, a)
			end
		end
	end
	return lugares
end

return Casa
