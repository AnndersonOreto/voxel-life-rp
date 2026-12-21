--!strict
-- Gerador das ruas, avenidas, calçadão e linha de trem (VOX-25). Roda no Studio, sem Play:
--
--   require(game.ServerStorage.Ferramentas.Ruas).gerar()
--
-- Lê o traçado (Tracado.luau, em px do esboço), calcula o perfil de cada via sobre a ilha
-- planejada (rampa máxima, alturas iguais nos cruzamentos, pontes sobre a água), aplaina o
-- terreno embaixo e monta as peças em Workspace.Ruas: asfalto, calçadas, faixas pintadas,
-- faixas de pedestre, postes (etiqueta LuzNoturna), pontes, trilhos, estações e o túnel.
-- Gerar de novo troca a pasta Ruas inteira e refaz o terreno embaixo das vias.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Altura = require(script.Parent.Ilha.Altura)
local Cruzamentos = require(script.Cruzamentos)
local Geometria = require(script.Geometria)
local Ilha = require(script.Parent.Ilha)
local Mapa = require(script.Parent.Mapa)
local Planta = require(script.Parent.Ilha.Planta)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local Tracado = require(script.Tracado)

local Ruas = {}

Ruas.PASSO = 4 -- studs entre as amostras do perfil
Ruas.ALTURA_MINIMA = 5 -- nenhuma via em terra fica abaixo disso (beira da praia)
Ruas.PONTE_ACIMA = 9 -- altura da ponte sobre a água
Ruas.TAG_ESTACAO = "EstacaoDeTrem"
Ruas.TAG_LUZ = "LuzNoturna"
-- O terreno do Roblox mostra a superfície meio bloco (2 studs) acima da altura usada na
-- planta da ilha: a cidade planejada em Y = 10 aparece em Y = 12. As vias seguem o que se
-- vê. (Medido: um bloco de 4 studs com ocupação o mostra o chão em base + 4 * (o + 0,5).)
Ruas.SUPERFICIE = 2
-- Alturas das peças acima do perfil da via
Ruas.TOPO_MIOLO = 0.62 -- asfalto no miolo dos cruzamentos
Ruas.TOPO_CALCADA = 1.2
Ruas.TOPO_TINTA = 0.67 -- faixas pintadas (acima de todo asfalto)
Ruas.TUNEL_LARGURA = 20 -- vão do túnel, por dentro do revestimento
Ruas.TUNEL_ALTURA = 16
Ruas.TUNEL_FOLGA = 6 -- a rocha é escavada além do revestimento (o terreno não atravessa)
Ruas.RAIO_DAS_DOBRAS = 30 -- raio do meio-fio de dentro numa dobra de via
Ruas.ESTACAO_RETA = 130 -- trecho reto do trilho em cada estação (a plataforma tem 110)

export type Chao = {
	altura: (x: number, z: number) -> number,
	agua: (x: number, z: number) -> number?,
	material: (x: number, z: number) -> string,
}

-- Trecho da via [de, ate] (em s) que não leva a via normal: o miolo de um cruzamento
-- ("no"), uma passagem de nível ("trem") ou o balão do retorno ("retorno").
export type Corte = { de: number, ate: number, tipo: string, emenda: boolean? }

export type Via = {
	nome: string,
	tipo: string,
	t: Tracado.Tipo,
	asfalto: number,
	total: number,
	retorno: boolean,
	am: { Geometria.Amostra },
	ys: { number },
	ponte: { boolean },
	nos: { { nome: string, s: number, i: number } },
	cortes: { Corte },
	vertices: { number },
	comprimento: number,
}

export type Estacao = { nome: string, i: number, lado: number }

export type Trem = {
	am: { Geometria.Amostra },
	ys: { number },
	cruza: { boolean },
	ponte: { boolean },
	tunel: { boolean },
	tunelDe: number,
	tunelAte: number,
	estacoes: { Estacao },
	vertices: { number },
	comprimento: number,
	cruzamentos: number,
}

-- Um cruzamento: o nó, o centro e a geometria (Cruzamentos.calcular). Cada braço tem como
-- id uma tabela { via, s, sentido }.
export type Braco = { via: Via, s: number, sentido: number }
export type Cruzamento = { nome: string, centro: Vector3, geo: Cruzamentos.Resultado }

export type Rede = { vias: { Via }, trem: Trem?, cruzamentos: { Cruzamento } }

-- Largura do asfalto e total (com as calçadas) de um tipo de via.
function Ruas.larguras(t: Tracado.Tipo): (number, number)
	local asfalto = 2 * t.faixas * Tracado.FAIXA + 2 * t.acostamento
	return asfalto, asfalto + 2 * t.calcada
end

-- O chão planejado da ilha (a mesma grade do gerador da ilha).
function Ruas.chaoDaIlha(): Chao
	local g = Ilha.grade()
	return {
		altura = function(x: number, z: number): number
			return Altura.em(g, x, z) + Ruas.SUPERFICIE
		end,
		agua = function(x: number, z: number): number?
			return Altura.aguaEm(g, x, z)
		end,
		material = function(x: number, z: number): string
			return Altura.materialEm(g, x, z)
		end,
	}
end

local function mundoPadrao(px: number, py: number): (number, number)
	return Altura.mundo(Planta, px, py)
end

-- Ponto do perfil a `s` studs do começo: posição (com a altura) e a direção no plano.
function Ruas.pontoEm(am: { Geometria.Amostra }, ys: { number }, s: number): (Vector3, number, number)
	local n = #am
	local passo = am[n].s / math.max(n - 1, 1)
	local f = math.clamp(s / passo, 0, n - 1)
	local i = math.clamp(math.floor(f) + 1, 1, n - 1)
	local t = f - (i - 1)
	local a, b = am[i], am[i + 1]
	return Vector3.new(a.x + (b.x - a.x) * t, ys[i] + (ys[i + 1] - ys[i]) * t, a.z + (b.z - a.z) * t),
		b.x - a.x,
		b.z - a.z
end

local function indicePerto(am: { Geometria.Amostra }, s: number): number
	local n = #am
	local passo = am[n].s / math.max(n - 1, 1)
	return math.clamp(math.floor(s / passo + 0.5) + 1, 1, n)
end

local function direcaoEm(am: { Geometria.Amostra }, i: number): (number, number)
	local a = am[math.max(i - 1, 1)]
	local b = am[math.min(i + 1, #am)]
	local l = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
	if l < 1e-6 then
		return 1, 0
	end
	return (b.x - a.x) / l, (b.z - a.z) / l
end

local function alvoDoChao(chao: Chao, x: number, z: number): (number, boolean)
	local h = chao.altura(x, z)
	local nivel = chao.agua(x, z)
	if nivel ~= nil and h < nivel + 0.5 then
		return nivel + Ruas.PONTE_ACIMA, true
	end
	return math.max(h, Ruas.ALTURA_MINIMA), false
end

local function montarVia(
	def: Tracado.Via,
	nos: { [string]: { number } },
	chao: Chao,
	mundo: (number, number) -> (number, number)
): Via
	local t = Tracado.TIPOS[def.tipo]
	assert(t, "[Ruas] tipo de via desconhecido: " .. tostring(def.tipo))
	local pts: { Geometria.P2 } = {}
	local nomes: { [number]: string } = {}
	for i, p in def.pontos do
		local px, py
		if type(p) == "string" then
			local no = nos[p]
			assert(no, "[Ruas] nó desconhecido: " .. p)
			px, py = no[1], no[2]
			nomes[i] = p
		else
			px, py = p[1], p[2]
		end
		local x, z = mundo(px, py)
		pts[i] = { x, z }
	end
	local linha, idx
	if def.curva then
		linha, idx = Geometria.curva(pts, 6)
	else
		-- dobras fora dos nós viram curvas (o caminhão cabe e a calçada acompanha)
		local fixos = {}
		for i in nomes do
			fixos[i] = true
		end
		local asfalto = Ruas.larguras(t)
		linha, idx = Geometria.arredondar(pts, asfalto / 2 + Ruas.RAIO_DAS_DOBRAS, fixos, 6)
	end
	local am, sv = Geometria.amostrar(linha, Ruas.PASSO)
	local alvo, ponte = {}, {}
	for i, a in am do
		alvo[i], ponte[i] = alvoDoChao(chao, a.x, a.z)
	end
	local listaNos = {}
	for i, nome in nomes do
		local s = sv[idx[i]]
		table.insert(listaNos, { nome = nome, s = s, i = indicePerto(am, s) })
	end
	local asfalto, total = Ruas.larguras(t)
	return {
		nome = def.nome,
		tipo = def.tipo,
		t = t,
		asfalto = asfalto,
		total = total,
		retorno = def.retorno == true,
		am = am,
		ys = Geometria.media(alvo, 8),
		ponte = ponte,
		nos = listaNos,
		cortes = {},
		vertices = {},
		comprimento = am[#am].s,
	}
end

-- Normal esquerda da via (no sentido de s) num ponto.
local function normalDaVia(via: Via, s: number): (number, number)
	local passo = 2
	local a = Ruas.pontoEm(via.am, via.ys, math.max(s - passo, 0))
	local b = Ruas.pontoEm(via.am, via.ys, math.min(s + passo, via.comprimento))
	local dx, dz = b.X - a.X, b.Z - a.Z
	local l = math.sqrt(dx * dx + dz * dz)
	if l < 1e-6 then
		return 0, 1
	end
	return Geometria.normal(dx / l, dz / l)
end

-- Monta os cruzamentos: em cada nó por onde passam duas vias ou mais, um braço por via que
-- sai do nó (uma via que atravessa o nó tem dois braços). O recuo de cada braço vira um
-- corte "no" na via.
local function montarCruzamentos(vias: { Via }): { Cruzamento }
	local porNo: { [string]: { { via: Via, s: number } } } = {}
	local ordem: { string } = {}
	for _, via in vias do
		for _, no in via.nos do
			if not porNo[no.nome] then
				porNo[no.nome] = {}
				table.insert(ordem, no.nome)
			end
			table.insert(porNo[no.nome], { via = via, s = no.s })
		end
	end
	table.sort(ordem)
	local lista: { Cruzamento } = {}
	for _, nome in ordem do
		local ocorrencias = porNo[nome]
		if #ocorrencias >= 2 then
			local primeiro = ocorrencias[1]
			local centro = Ruas.pontoEm(primeiro.via.am, primeiro.via.ys, primeiro.s)
			local bracos: { Cruzamentos.Braco } = {}
			for _, oc in ocorrencias do
				local via, s0 = oc.via, oc.s
				local sentidos = {}
				if s0 > 1 then
					table.insert(sentidos, -1)
				end
				if s0 < via.comprimento - 1 then
					table.insert(sentidos, 1)
				end
				for _, sentido in sentidos do
					local id: Braco = { via = via, s = s0, sentido = sentido }
					local alcance = math.min(10, if sentido > 0 then via.comprimento - s0 else s0)
					local pa = Ruas.pontoEm(via.am, via.ys, s0)
					local pb = Ruas.pontoEm(via.am, via.ys, s0 + sentido * alcance)
					local dx, dz = pb.X - pa.X, pb.Z - pa.Z
					local l = math.max(math.sqrt(dx * dx + dz * dz), 1e-6)
					table.insert(bracos, {
						id = id,
						dx = dx / l,
						dz = dz / l,
						meia = via.asfalto / 2,
						calcada = via.t.calcada,
						ponto = function(t: number, lateral: number): Vector3
							local sp = math.clamp(s0 + sentido * t, 0, via.comprimento)
							local p = Ruas.pontoEm(via.am, via.ys, sp)
							local nx, nz = normalDaVia(via, sp)
							-- esquerda de quem sai do nó = -sentido * normal esquerda da via
							local k = -sentido * lateral
							return Vector3.new(p.X + nx * k, p.Y, p.Z + nz * k)
						end,
					})
				end
			end
			local geo = Cruzamentos.calcular(centro, bracos)
			for _, aviso in geo.avisos do
				warn("[Ruas] cruzamento " .. nome .. ": " .. aviso)
			end
			-- um corte por via neste nó: de onde o braço de trás para até onde o da frente começa
			local porVia: { [Via]: { de: number, ate: number } } = {}
			for _, b in geo.bracos do
				local id = b.id :: Braco
				local t = geo.recuo[id]
				local c = porVia[id.via] or { de = id.s - 0.01, ate = id.s + 0.01 }
				if id.sentido > 0 then
					c.ate = id.s + t
				else
					c.de = id.s - t
				end
				porVia[id.via] = c
			end
			for via, c in porVia do
				-- numa emenda em curva não há faixa de pedestre: a pintura vai até a curva
				table.insert(via.cortes, { de = c.de, ate = c.ate, tipo = "no", emenda = geo.arco ~= nil })
			end
			table.insert(lista, { nome = nome, centro = centro, geo = geo })
		end
	end
	for _, via in vias do
		if via.retorno then
			-- a calçada da rua vai até onde o meio-fio encontra o balão
			local raio = (via.asfalto + 24) / 2
			local encontro = math.sqrt(raio * raio - (via.asfalto / 2) ^ 2)
			table.insert(via.cortes, { de = via.comprimento - encontro, ate = via.comprimento + 1, tipo = "retorno" })
		end
	end
	return lista
end

local function montarTrem(def: any, vias: { Via }, chao: Chao, mundo: (number, number) -> (number, number)): Trem
	local pts: { Geometria.P2 } = {}
	for i, p in def.pontos do
		local x, z = mundo(p[1], p[2])
		pts[i] = { x, z }
	end
	local linha = Geometria.curva(pts, 8, true)
	local am = Geometria.amostrar(linha, Ruas.PASSO)
	local n = #am
	-- Estações em reta: o trilho fica reto ao longo da plataforma (a corda entre as pontas)
	-- e volta para a curva aos poucos, dos dois lados.
	local volta = am[n].s
	for _, e in def.estacoes do
		local ex, ez = mundo(e.trilho[1], e.trilho[2])
		local i0, melhor = 1, math.huge
		for i, a in am do
			local d = Geometria.dist(a.x, a.z, ex, ez)
			if d < melhor then
				melhor, i0 = d, i
			end
		end
		local s0 = am[i0].s
		local meio, transicao = Ruas.ESTACAO_RETA / 2, 60
		local function posicao(ds: number): (number, number)
			local s = (s0 + ds) % volta
			local p = Ruas.pontoEm(am, table.create(n, 0), s)
			return p.X, p.Z
		end
		local ax, az = posicao(-meio)
		local bx, bz = posicao(meio)
		local novos = {}
		for i, a in am do
			local ds = (a.s - s0 + volta / 2) % volta - volta / 2
			local dist = math.abs(ds)
			if dist < meio + transicao then
				local f = (ds + meio) / (2 * meio)
				local cx, cz = ax + (bx - ax) * f, az + (bz - az) * f
				local w = 1
				if dist > meio then
					local q = (dist - meio) / transicao
					w = 1 - q * q * (3 - 2 * q)
				end
				novos[i] = { a.x + (cx - a.x) * w, a.z + (cz - a.z) * w }
			end
		end
		for i, v in novos do
			am[i].x, am[i].z = v[1], v[2]
		end
	end
	-- Cruzamentos com as vias: o trilho fica na altura da rua.
	local caixas = {}
	for _, via in vias do
		local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
		for _, a in via.am do
			x0, x1 = math.min(x0, a.x), math.max(x1, a.x)
			z0, z1 = math.min(z0, a.z), math.max(z1, a.z)
		end
		local m = via.total / 2 + def.lastro
		table.insert(caixas, { via = via, x0 = x0 - m, x1 = x1 + m, z0 = z0 - m, z1 = z1 + m })
	end
	local alvo, cruza, ponte = {}, {}, {}
	local pinos: { Geometria.Pino } = {}
	local fixos: { [number]: boolean } = {}
	local eventos: { [Via]: { { s: number, i: number, ti: number } } } = {}
	for i, a in am do
		local melhor, melhorVia, melhorS, melhorY = math.huge, nil :: Via?, 0, 0
		for _, c in caixas do
			if a.x >= c.x0 and a.x <= c.x1 and a.z >= c.z0 and a.z <= c.z1 then
				local via = c.via
				for k = 1, #via.am - 1 do
					local p, q = via.am[k], via.am[k + 1]
					local d, f = Geometria.distSegmento(a.x, a.z, p.x, p.z, q.x, q.z)
					if d < melhor and d <= via.total / 2 + def.lastro / 2 + 1 then
						melhor, melhorVia = d, via
						melhorS = p.s + (q.s - p.s) * f
						melhorY = via.ys[k] + (via.ys[k + 1] - via.ys[k]) * f
					end
				end
			end
		end
		ponte[i] = false
		if melhorVia then
			cruza[i] = true
			alvo[i] = melhorY
			table.insert(pinos, { s = a.s, y = melhorY })
			fixos[i] = true
			eventos[melhorVia] = eventos[melhorVia] or {}
			table.insert(eventos[melhorVia], { s = melhorS, i = i, ti = i })
		else
			cruza[i] = false
			alvo[i], ponte[i] = alvoDoChao(chao, a.x, a.z)
		end
	end
	local ys = Geometria.media(alvo, 12)
	for _, p in pinos do
		ys[indicePerto(am, p.s)] = p.y
	end
	-- anel fechado: começo e fim na mesma altura
	local inicio = (ys[1] + ys[n]) / 2
	ys[1], ys[n] = inicio, inicio
	fixos[1], fixos[n] = true, true
	ys = Geometria.limitarRampa(ys, am, def.rampa, fixos)
	-- Túnel: reto entre as duas bocas.
	local function maisPerto(px: number, py: number): number
		local x, z = mundo(px, py)
		local melhor, idx = math.huge, 1
		for i, a in am do
			local d = Geometria.dist(a.x, a.z, x, z)
			if d < melhor then
				melhor, idx = d, i
			end
		end
		return idx
	end
	local tunel = table.create(n, false)
	local de, ate = 0, 0
	if def.tunel then
		de, ate = maisPerto(def.tunel.de[1], def.tunel.de[2]), maisPerto(def.tunel.ate[1], def.tunel.ate[2])
		if de > ate then
			de, ate = ate, de
		end
		for i = de, ate do
			ys[i] = ys[de] + (ys[ate] - ys[de]) * (i - de) / math.max(ate - de, 1)
			tunel[i] = true
		end
	end
	-- Estações
	local estacoes = {}
	for _, e in def.estacoes do
		local i = maisPerto(e.trilho[1], e.trilho[2])
		local lx, lz = mundo(e.lado[1], e.lado[2])
		local dx, dz = direcaoEm(am, i)
		local nx, nz = Geometria.normal(dx, dz)
		local lado = if (lx - am[i].x) * nx + (lz - am[i].z) * nz >= 0 then 1 else -1
		table.insert(estacoes, { nome = e.nome, i = i, lado = lado })
	end
	-- Recortes nas vias onde o trilho passa (calçadas e postes param).
	local cruzamentos = 0
	for via, lista in eventos do
		table.sort(lista, function(x, y)
			return x.i < y.i
		end)
		local grupo = {}
		local function fechar()
			if #grupo == 0 then
				return
			end
			local meio = grupo[math.ceil(#grupo / 2)]
			local vi = indicePerto(via.am, meio.s)
			local vx, vz = direcaoEm(via.am, vi)
			local tx, tz = direcaoEm(am, meio.i)
			local seno = math.abs(vx * tz - vz * tx)
			local d = (def.lastro / 2) / math.max(seno, 1 / 3) + 3
			table.insert(via.cortes, { de = meio.s - d, ate = meio.s + d, tipo = "trem" })
			cruzamentos += 1
			grupo = {}
		end
		for _, ev in lista do
			if #grupo > 0 and ev.i > grupo[#grupo].i + 1 then
				fechar()
			end
			table.insert(grupo, ev)
		end
		fechar()
	end
	-- Vértices: o perfil simplificado, mantendo as bordas dos cruzamentos, do túnel e das estações.
	local xs, zs = {}, {}
	for i, a in am do
		xs[i], zs[i] = a.x, a.z
	end
	local manter: { [number]: boolean } = {}
	for i = 2, n do
		if cruza[i] ~= cruza[i - 1] or ponte[i] ~= ponte[i - 1] then
			manter[i], manter[i - 1] = true, true
		end
	end
	if def.tunel then
		manter[de], manter[ate] = true, true
	end
	return {
		am = am,
		ys = ys,
		cruza = cruza,
		ponte = ponte,
		tunel = tunel,
		tunelDe = de,
		tunelAte = ate,
		estacoes = estacoes,
		vertices = Geometria.simplificar(xs, ys, zs, 0.3, manter),
		comprimento = am[n].s,
		cruzamentos = cruzamentos,
	}
end

-- Calcula a rede inteira (sem criar nada). tracado e mundo são para os testes.
function Ruas.montar(chao: Chao, tracado: any?, mundo: ((number, number) -> (number, number))?): Rede
	local tr = tracado or Tracado
	local paraMundo = mundo or mundoPadrao
	local vias: { Via } = {}
	for _, def in tr.VIAS do
		table.insert(vias, montarVia(def, tr.NOS, chao, paraMundo))
	end
	-- Altura de cada nó: a média das vias que passam por ele.
	local somas: { [string]: { number } } = {}
	for _, via in vias do
		for _, no in via.nos do
			local par = somas[no.nome] or { 0, 0 }
			par[1] += via.ys[no.i]
			par[2] += 1
			somas[no.nome] = par
		end
	end
	for _, via in vias do
		local pinos: { Geometria.Pino } = {}
		local fixos: { [number]: boolean } = {}
		for _, no in via.nos do
			local par = somas[no.nome]
			table.insert(pinos, { s = no.s, y = par[1] / par[2] })
		end
		local ys = Geometria.fixar(via.ys, via.am, pinos, 60)
		for k, no in via.nos do
			ys[no.i] = pinos[k].y
			fixos[no.i] = true
		end
		via.ys = Geometria.limitarRampa(ys, via.am, via.t.rampa, fixos)
	end
	local cruzamentos = montarCruzamentos(vias)
	local trem = if tr.TREM then montarTrem(tr.TREM, vias, chao, paraMundo) else nil
	for _, via in vias do
		local xs, zs = {}, {}
		for i, a in via.am do
			xs[i], zs[i] = a.x, a.z
		end
		local manter: { [number]: boolean } = {}
		for _, no in via.nos do
			manter[no.i] = true
		end
		for i = 2, #via.am do
			if via.ponte[i] ~= via.ponte[i - 1] then
				manter[i], manter[i - 1] = true, true
			end
		end
		via.vertices = Geometria.simplificar(xs, via.ys, zs, 0.25, manter)
	end
	return { vias = vias, trem = trem, cruzamentos = cruzamentos }
end

-- Intervalos de [0, L] fora dos cortes. tipos: só os cortes desses tipos (nil: todos).
-- margem: aumenta cada corte; margemNo: a mais nos cortes de cruzamento (faixa de pedestre).
function Ruas.livres(via: Via, tipos: { string }?, margem: number?, margemNo: number?): { { number } }
	local m = margem or 0
	local cortes = {}
	for _, c in via.cortes do
		if tipos == nil or table.find(tipos, c.tipo) then
			local extra = if c.tipo == "no" and not c.emenda then m + (margemNo or 0) else m
			-- a ponta da via que termina no cruzamento não muda (senão sobra um pedaço no meio)
			local de = if c.de <= 0 then c.de else c.de - extra
			local ate = if c.ate >= via.comprimento then c.ate else c.ate + extra
			table.insert(cortes, { de, ate })
		end
	end
	return Geometria.recortar(0, via.comprimento, cortes, 0.5)
end

local function dentro(intervalos: { { number } }, a: number, b: number): boolean
	for _, p in intervalos do
		if a >= p[1] and b <= p[2] then
			return true
		end
	end
	return false
end

---------------------------------------------------------------------------------------
-- Peças

local World = Style.World
local Mat = Style.Material

local function nova(
	pai: Instance,
	nome: string,
	tamanho: Vector3,
	cf: CFrame,
	cor: Color3,
	material: Enum.Material,
	colide: boolean
): Part
	local p = Instance.new("Part")
	p.Name = nome
	p.Anchored = true
	p.Size = tamanho
	p.CFrame = cf
	p.Color = cor
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if not colide then
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
	end
	p.Parent = pai
	return p
end

-- Peça comprida de a até b (no perfil), com o topo `topo` acima da linha, deslocada
-- `lateral` para a esquerda e esticada ext0/ext1 nas pontas.
local function tira(
	pai: Instance,
	nome: string,
	a: Vector3,
	b: Vector3,
	largura: number,
	espessura: number,
	topo: number,
	lateral: number,
	ext0: number,
	ext1: number,
	cor: Color3,
	material: Enum.Material,
	colide: boolean
): Part?
	local d = b - a
	local hz = Vector3.new(d.X, 0, d.Z)
	if hz.Magnitude < 0.05 then
		return nil
	end
	local u = d.Unit
	local h = hz.Unit
	local nrm = Vector3.new(h.Z, 0, -h.X)
	local a2 = a - u * ext0 + nrm * lateral
	local b2 = b + u * ext1 + nrm * lateral
	local len = (b2 - a2).Magnitude
	if len < 0.2 then
		return nil
	end
	local cf = CFrame.lookAt((a2 + b2) / 2, b2) * CFrame.new(0, topo - espessura / 2, 0)
	return nova(pai, nome, Vector3.new(largura, espessura, len), cf, cor, material, colide)
end

local function normalEm(dx: number, dz: number): Vector3
	local nx, nz = Geometria.normal(dx, dz)
	return Vector3.new(nx, 0, nz)
end

local function criarPoste(pai: Instance, base: Vector3, paraRua: Vector3, altura: number)
	local modelo = Instance.new("Model")
	modelo.Name = "Poste"
	local up = Vector3.yAxis
	local haste = nova(
		modelo,
		"Haste",
		Vector3.new(0.8, altura, 0.8),
		CFrame.lookAt(base + up * altura / 2, base + up * altura / 2 + paraRua),
		World.cinza,
		Mat.built,
		true
	)
	local topo = base + up * (altura - 0.25)
	nova(
		modelo,
		"Braco",
		Vector3.new(0.5, 0.5, 4),
		CFrame.lookAt(topo + paraRua * 2, topo + paraRua * 4),
		World.cinza,
		Mat.built,
		false
	)
	local lampada = nova(
		modelo,
		"Lampada",
		Vector3.new(1.4, 0.5, 1.8),
		CFrame.lookAt(topo + paraRua * 3.6 - up * 0.45, topo + paraRua * 5 - up * 0.45),
		World.quartzo,
		Mat.built,
		false
	)
	lampada:SetAttribute("Lampada", true)
	local luz = Instance.new("SpotLight")
	luz.Face = Enum.NormalId.Bottom
	luz.Angle = 120
	luz.Range = 36
	luz.Brightness = 2
	luz.Color = Color3.fromRGB(255, 220, 170)
	luz.Enabled = false
	luz.Parent = lampada
	modelo.PrimaryPart = haste
	CollectionService:AddTag(modelo, Ruas.TAG_LUZ)
	modelo.Parent = pai
end

local function prioridadeTopo(via: Via, k: number): number
	return 0.5 + via.t.prioridade * 0.03 + (k % 2) * 0.015
end

-- Triângulo (a, b, c) com o topo no plano dos três pontos e `espessura` para baixo, feito
-- de duas cunhas (WedgePart).
local function triangulo(
	pai: Instance,
	nome: string,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	espessura: number,
	cor: Color3,
	material: Enum.Material
)
	local ab, ac, bc = b - a, c - a, c - b
	if ab:Cross(ac).Magnitude < 0.05 then
		return
	end
	-- o lado mais comprido fica entre b e c
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		a, c = c, a
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local direita = ac:Cross(ab).Unit
	local cima = bc:Cross(direita).Unit
	local tras = bc.Unit
	local altura = math.abs(ab:Dot(cima))
	-- normal do plano para cima; as cunhas descem meia espessura
	local normal = if direita.Y >= 0 then direita else -direita
	local desce = -normal * (espessura / 2)
	local function cunha(meio: Vector3, comprimento: number, r: Vector3, t: Vector3)
		if altura < 0.02 or comprimento < 0.02 then
			return
		end
		local w = Instance.new("WedgePart")
		w.Name = nome
		w.Anchored = true
		w.Size = Vector3.new(espessura, altura, comprimento)
		w.CFrame = CFrame.fromMatrix(meio + desce, r, cima, t)
		w.Color = cor
		w.Material = material
		w.TopSurface = Enum.SurfaceType.Smooth
		w.BottomSurface = Enum.SurfaceType.Smooth
		w.Parent = pai
	end
	cunha((a + b) / 2, math.abs(ab:Dot(tras)), direita, tras)
	cunha((a + c) / 2, math.abs(ac:Dot(tras)), -direita, -tras)
end

-- Monta uma via (pasta com asfalto, calçadas, faixas, postes e ponte).
local function construirVia(via: Via, pai: Instance)
	local pasta = Instance.new("Folder")
	pasta.Name = via.nome
	pasta:SetAttribute("Tipo", via.tipo)
	local am, ys, vs = via.am, via.ys, via.vertices
	local function P(i: number): Vector3
		return Vector3.new(am[i].x, ys[i], am[i].z)
	end
	local W = via.asfalto
	local cal = via.t.calcada
	local madeira = via.t.madeira == true
	local corPiso = if madeira then World.carvalho else World.cinza
	local matPiso = if madeira then Mat.boardwalk else Mat.street
	-- giro em cada vértice
	local giros, lados = {}, {}
	for k = 2, #vs - 1 do
		local a, b, c = am[vs[k - 1]], am[vs[k]], am[vs[k + 1]]
		giros[k], lados[k] = Geometria.giro(a.x, a.z, b.x, b.z, c.x, c.z)
	end
	-- Um trecho [u, v] dentro do segmento k (entre os vértices vs[k] e vs[k + 1]). Nas pontas
	-- que caem num vértice, estica (ou encolhe) para fechar o canto da dobra: `lateral` é o
	-- deslocamento da peça a partir do eixo.
	local function esticar(k: number, lateral: number, meiaLargura: number): number
		local g = giros[k]
		if not g then
			return 0
		end
		local t = math.tan(g / 2)
		-- do lado de dentro da dobra a peça encolhe; do lado de fora, estica
		local dentroDaDobra = lados[k] * lateral > 0
		local borda = if dentroDaDobra then math.abs(lateral) - meiaLargura else math.abs(lateral) + meiaLargura
		local e = math.min(math.max(borda, 0) * t, 40)
		return if dentroDaDobra then -e else e
	end
	local function trechos(
		livres: { { number } },
		fn: (k: number, u: number, v: number, e0: number?, e1: number?) -> ()
	)
		for k = 1, #vs - 1 do
			local sa, sb = am[vs[k]].s, am[vs[k + 1]].s
			for _, livre in livres do
				local u, v = math.max(sa, livre[1]), math.min(sb, livre[2])
				if v - u > 0.3 then
					fn(k, u, v, if u == sa then k else nil, if v == sb then k + 1 else nil)
				end
			end
		end
	end
	-- asfalto (ou tábuas): para nos cruzamentos, onde começa o miolo
	-- (entra 1,5 stud por baixo do miolo, para não ficar fresta nas vias em curva)
	trechos(Ruas.livres(via, { "no" }, 0, -1.5), function(k, u, v, k0, k1)
		tira(
			pasta,
			"Asfalto",
			Ruas.pontoEm(am, ys, u),
			Ruas.pontoEm(am, ys, v),
			W,
			1.6,
			prioridadeTopo(via, k),
			0,
			if k0 then esticar(k0, 0, W / 2) else 0,
			if k1 then esticar(k1, 0, W / 2) else 0,
			corPiso,
			matPiso,
			true
		)
	end)
	if via.retorno then
		local fim = P(#am)
		local diametro = W + 24
		local disco = nova(
			pasta,
			"Retorno",
			Vector3.new(1.6, diametro, diametro),
			CFrame.new(fim + Vector3.yAxis * (prioridadeTopo(via, 0) - 0.8)) * CFrame.Angles(0, 0, math.pi / 2),
			corPiso,
			matPiso,
			true
		)
		disco.Shape = Enum.PartType.Cylinder
		-- calçada em volta do balão, emendando nas calçadas da rua
		if cal > 0 then
			local _, dx, dz = Ruas.pontoEm(am, ys, via.comprimento)
			local frente = Vector3.new(dx, 0, dz).Unit
			local esquerda = normalEm(dx, dz)
			local r0, r1 = diametro / 2, diametro / 2 + cal
			local limite = math.pi - math.asin(math.min(1, (W / 2) / r0))
			local partes = 28
			local topo = fim + Vector3.yAxis * (Ruas.TOPO_CALCADA + 0.03)
			local function anel(f: number, r: number): Vector3
				return topo + (frente * math.cos(f) + esquerda * math.sin(f)) * r
			end
			for k = 0, partes - 1 do
				local f0 = -limite + 2 * limite * k / partes
				local f1 = -limite + 2 * limite * (k + 1) / partes
				local a, b, c, d = anel(f0, r0), anel(f0, r1), anel(f1, r1), anel(f1, r0)
				triangulo(pasta, "Calcada", a, b, c, 2.4, World.cinzaClaro, Mat.sidewalk)
				triangulo(pasta, "Calcada", a, c, d, 2.4, World.cinzaClaro, Mat.sidewalk)
			end
		end
	end
	-- calçadas
	if cal > 0 then
		for _, lado in { 1, -1 } do
			local lateral = lado * (W / 2 + cal / 2)
			trechos(Ruas.livres(via, nil, 0, -1), function(_k, u, v, k0, k1)
				tira(
					pasta,
					"Calcada",
					Ruas.pontoEm(am, ys, u),
					Ruas.pontoEm(am, ys, v),
					cal,
					2.4,
					Ruas.TOPO_CALCADA,
					lateral,
					if k0 then esticar(k0, lateral, cal / 2) else 0,
					if k1 then esticar(k1, lateral, cal / 2) else 0,
					World.cinzaClaro,
					Mat.sidewalk,
					true
				)
			end)
		end
	end
	-- sinalização: para antes da faixa de pedestre
	local livres = Ruas.livres(via, nil, 0, Cruzamentos.FAIXA_DE_PEDESTRE + 1.5)
	local topoTinta = Ruas.TOPO_TINTA
	local function linhaContinua(lateral: number, cor: Color3)
		trechos(livres, function(_k, u, v, k0, k1)
			tira(
				pasta,
				"Faixa",
				Ruas.pontoEm(am, ys, u),
				Ruas.pontoEm(am, ys, v),
				0.5,
				0.1,
				topoTinta,
				lateral,
				if k0 then esticar(k0, lateral, 0.25) else 0,
				if k1 then esticar(k1, lateral, 0.25) else 0,
				cor,
				Mat.built,
				false
			)
		end)
	end
	local function linhaTracejada(lateral: number, cor: Color3)
		for _, livre in livres do
			-- recomeça o tracejado em cada trecho, para não sobrar um pedaço solto na ponta
			local s = livre[1] + 2
			while s + 8 <= livre[2] - 2 do
				tira(
					pasta,
					"Faixa",
					Ruas.pontoEm(am, ys, s),
					Ruas.pontoEm(am, ys, s + 8),
					0.5,
					0.1,
					topoTinta,
					lateral,
					0,
					0,
					cor,
					Mat.built,
					false
				)
				s += 16
			end
		end
	end
	if via.tipo == "avenida" then
		linhaContinua(0.6, World.amarelo)
		linhaContinua(-0.6, World.amarelo)
		for f = 1, via.t.faixas - 1 do
			linhaTracejada(f * Tracado.FAIXA, World.branco)
			linhaTracejada(-f * Tracado.FAIXA, World.branco)
		end
	elseif via.tipo == "rua" then
		linhaTracejada(0, World.amarelo)
	elseif via.tipo == "estrada" then
		linhaTracejada(0, World.amarelo)
		linhaContinua(W / 2 - 0.8, World.branco)
		linhaContinua(-(W / 2 - 0.8), World.branco)
	end
	-- pontes: guarda-corpo e pilares
	local i = 1
	while i <= #am do
		if via.ponte[i] then
			local j = i
			while j < #am and via.ponte[j + 1] do
				j += 1
			end
			local s0, s1 = am[math.max(i - 1, 1)].s, am[math.min(j + 1, #am)].s
			local borda = W / 2 + cal
			local topoBorda = (if cal > 0 then Ruas.TOPO_CALCADA else prioridadeTopo(via, 0)) + 3
			for _, lado in { 1, -1 } do
				local cortes = { { -math.huge, s0 }, { s1, math.huge } }
				for k = 1, #vs - 1 do
					for _, p in Geometria.recortar(am[vs[k]].s, am[vs[k + 1]].s, cortes, 0.5) do
						tira(
							pasta,
							"GuardaCorpo",
							Ruas.pontoEm(am, ys, p[1]),
							Ruas.pontoEm(am, ys, p[2]),
							1,
							3,
							topoBorda,
							lado * (borda - 0.5),
							0,
							0,
							if madeira then World.abeto else World.cinzaClaro,
							Mat.built,
							true
						)
					end
				end
			end
			local passo = if madeira then 16 else 32
			local s = s0 + passo / 2
			while s < s1 - 4 do
				local p, dx, dz = Ruas.pontoEm(am, ys, s)
				local dir = Vector3.new(dx, 0, dz).Unit
				local topoPilar = p.Y + prioridadeTopo(via, 0) - 1.6
				local fundo = -40
				local altura = topoPilar - fundo
				if madeira then
					local n = normalEm(dx, dz)
					for _, lado in { 1, -1 } do
						local c = Vector3.new(p.X, fundo + altura / 2, p.Z) + n * lado * (borda - 0.8)
						nova(
							pasta,
							"Pilar",
							Vector3.new(1.2, altura, 1.2),
							CFrame.lookAt(c, c + dir),
							World.abeto,
							Mat.built,
							true
						)
					end
				else
					local c = Vector3.new(p.X, fundo + altura / 2, p.Z)
					nova(
						pasta,
						"Pilar",
						Vector3.new(borda * 2 - 4, altura, 4),
						CFrame.lookAt(c, c + dir),
						World.cinzaClaro,
						Mat.built,
						true
					)
				end
				s += passo
			end
			i = j + 1
		else
			i += 1
		end
	end
	-- postes
	local espaco = via.t.postes
	if espaco > 0 then
		local function poste(s: number, lado: number)
			if s < 4 or s > via.comprimento - 4 then
				return
			end
			if not dentro(Ruas.livres(via, nil, 6), s, s) then
				return
			end
			local p, dx, dz = Ruas.pontoEm(am, ys, s)
			local n = normalEm(dx, dz)
			local lateral, base, altura
			if cal > 0 then
				lateral = W / 2 + cal - 1.5
				base = Ruas.TOPO_CALCADA
				altura = 16
			elseif madeira then
				lateral = W / 2 - 0.8
				base = prioridadeTopo(via, 0)
				altura = 10
			else
				lateral = W / 2 + 3
				base = 0
				altura = 16
			end
			local pos = p + n * lado * lateral + Vector3.yAxis * base
			criarPoste(pasta, pos, -n * lado, altura)
		end
		local s = espaco / 2
		local k = 0
		while s < via.comprimento do
			if via.tipo == "avenida" or via.tipo == "calcadao" then
				poste(s, 1)
				poste(s + espaco / 2, -1)
			elseif via.tipo == "rua" then
				poste(s, if k % 2 == 0 then 1 else -1)
			else
				poste(s, -1)
			end
			s += espaco
			k += 1
		end
	end
	pasta.Parent = pai
end

-- Monta o miolo de um cruzamento: asfalto, cantos de calçada e faixas de pedestre.
local function construirCruzamento(cz: Cruzamento, pai: Instance)
	local pasta = Instance.new("Folder")
	pasta.Name = "Cruzamento " .. cz.nome
	local up = Vector3.yAxis
	for _, t in cz.geo.asfalto do
		triangulo(
			pasta,
			"Cruzamento",
			t[1] + up * Ruas.TOPO_MIOLO,
			t[2] + up * Ruas.TOPO_MIOLO,
			t[3] + up * Ruas.TOPO_MIOLO,
			1.6,
			World.cinza,
			Mat.street
		)
	end
	for _, t in cz.geo.calcadas do
		triangulo(
			pasta,
			"Calcada",
			t[1] + up * (Ruas.TOPO_CALCADA + 0.03),
			t[2] + up * (Ruas.TOPO_CALCADA + 0.03),
			t[3] + up * (Ruas.TOPO_CALCADA + 0.03),
			2.4,
			World.cinzaClaro,
			Mat.sidewalk
		)
	end
	-- emenda em curva: a sinalização da via continua pela curva
	local arco, L = cz.geo.arco, cz.geo.comprimentoDoArco
	local primeira = cz.geo.bracos[1] and (cz.geo.bracos[1].id :: Braco).via
	if arco and L and primeira then
		local tipo = primeira.tipo
		local W = primeira.asfalto
		local partes = math.max(4, math.ceil(L / 2))
		local function trecho(lateral: number, w0: number, w1: number, cor: Color3)
			local n = math.max(1, math.ceil((w1 - w0) * partes))
			for k = 0, n - 1 do
				local a = arco(w0 + (w1 - w0) * k / n, lateral)
				local b = arco(w0 + (w1 - w0) * (k + 1) / n, lateral)
				tira(pasta, "Faixa", a, b, 0.5, 0.1, Ruas.TOPO_TINTA, 0, 0.1, 0.1, cor, Mat.built, false)
			end
		end
		local function continua(lateral: number, cor: Color3)
			trecho(lateral, 0, 1, cor)
		end
		local function tracejada(lateral: number, cor: Color3)
			local s = 4
			while s + 8 <= L - 2 do
				trecho(lateral, s / L, (s + 8) / L, cor)
				s += 16
			end
		end
		if tipo == "avenida" then
			continua(0.6, World.amarelo)
			continua(-0.6, World.amarelo)
			for f = 1, primeira.t.faixas - 1 do
				tracejada(f * Tracado.FAIXA, World.branco)
				tracejada(-f * Tracado.FAIXA, World.branco)
			end
		elseif tipo == "rua" then
			tracejada(0, World.amarelo)
		elseif tipo == "estrada" then
			tracejada(0, World.amarelo)
			continua(W / 2 - 0.8, World.branco)
			continua(-(W / 2 - 0.8), World.branco)
		end
	end
	for _, f in cz.geo.pedestres do
		local id = f.id :: Braco
		local via = id.via
		local W = via.asfalto
		local s0 = id.s + id.sentido * f.de
		local s1 = id.s + id.sentido * f.ate
		local a = Ruas.pontoEm(via.am, via.ys, math.clamp(math.min(s0, s1), 0, via.comprimento))
		local b = Ruas.pontoEm(via.am, via.ys, math.clamp(math.max(s0, s1), 0, via.comprimento))
		local listras = math.floor(W / 3.2)
		for j = 1, listras do
			local lateral = -W / 2 + (j - 0.5) * (W / listras)
			tira(
				pasta,
				"FaixaDePedestre",
				a,
				b,
				1.6,
				0.1,
				Ruas.TOPO_TINTA,
				lateral,
				0,
				0,
				World.branco,
				Mat.built,
				false
			)
		end
	end
	pasta.Parent = pai
end

local function construirTrem(trem: Trem, def: any, pai: Instance)
	local pasta = Instance.new("Folder")
	pasta.Name = "Linha de Trem"
	local am, ys, vs = trem.am, trem.ys, trem.vertices
	local function P(i: number): Vector3
		return Vector3.new(am[i].x, ys[i], am[i].z)
	end
	-- trechos sem cruzamento (com lastro e dormentes)
	local cortes = {}
	local i = 1
	while i <= #am do
		if trem.cruza[i] then
			local j = i
			while j < #am and trem.cruza[j + 1] do
				j += 1
			end
			table.insert(cortes, { am[i].s - 1, am[j].s + 1 })
			i = j + 1
		else
			i += 1
		end
	end
	local livres = Geometria.recortar(0, trem.comprimento, cortes, 0.5)
	local meiaBitola = def.bitola / 2
	for k = 1, #vs - 1 do
		local sa, sb = am[vs[k]].s, am[vs[k + 1]].s
		local a, b = P(vs[k]), P(vs[k + 1])
		for _, livre in livres do
			local u, v = math.max(sa, livre[1]), math.min(sb, livre[2])
			if v - u > 0.5 then
				tira(
					pasta,
					"Lastro",
					Ruas.pontoEm(am, ys, u),
					Ruas.pontoEm(am, ys, v),
					def.lastro,
					1.2,
					0.25,
					0,
					0.6,
					0.6,
					World.pedra,
					Mat.ballast,
					true
				)
			end
		end
		local cruzando = trem.cruza[vs[k]] and trem.cruza[vs[k + 1]]
		for _, lado in { 1, -1 } do
			tira(
				pasta,
				"Trilho",
				a,
				b,
				0.6,
				if cruzando then 0.35 else 0.5,
				if cruzando then 0.9 else 1.05,
				lado * meiaBitola,
				0.3,
				0.3,
				World.cinzaClaro,
				Mat.built,
				true
			)
		end
	end
	local s = 2
	while s < trem.comprimento - 2 do
		if dentro(livres, s - 0.6, s + 0.6) then
			tira(
				pasta,
				"Dormente",
				Ruas.pontoEm(am, ys, s - 0.6),
				Ruas.pontoEm(am, ys, s + 0.6),
				8,
				0.4,
				0.55,
				0,
				0,
				0,
				World.abeto,
				Mat.built,
				true
			)
		end
		s += 5
	end
	-- pontes: pilares
	local sp = 12
	while sp < trem.comprimento do
		if trem.ponte[indicePerto(am, sp)] then
			local p, dx, dz = Ruas.pontoEm(am, ys, sp)
			local dir = Vector3.new(dx, 0, dz).Unit
			local fundo = -40
			local altura = p.Y - 0.95 - fundo
			local c = Vector3.new(p.X, fundo + altura / 2, p.Z)
			nova(
				pasta,
				"Pilar",
				Vector3.new(def.lastro - 2, altura, 3),
				CFrame.lookAt(c, c + dir),
				World.cinzaClaro,
				Mat.built,
				true
			)
		end
		sp += 24
	end
	-- túnel: revestimento por dentro (paredes e teto) e as bocas
	if trem.tunelAte > trem.tunelDe then
		local L, H = Ruas.TUNEL_LARGURA, Ruas.TUNEL_ALTURA
		local s0, s1 = am[trem.tunelDe].s, am[trem.tunelAte].s
		for k = 1, #vs - 1 do
			for _, p in Geometria.recortar(am[vs[k]].s, am[vs[k + 1]].s, { { -math.huge, s0 }, { s1, math.huge } }, 0.5) do
				local a, b = Ruas.pontoEm(am, ys, p[1]), Ruas.pontoEm(am, ys, p[2])
				for _, lado in { 1, -1 } do
					tira(
						pasta,
						"Revestimento",
						a,
						b,
						2,
						H + 1,
						H,
						lado * (L / 2 - 1),
						0.5,
						0.5,
						World.cinzaClaro,
						Mat.built,
						true
					)
				end
				tira(pasta, "Revestimento", a, b, L, 1.5, H + 1.5, 0, 0.5, 0.5, World.cinzaClaro, Mat.built, true)
			end
		end
		-- luminárias no teto, sempre acesas
		local sl = s0 + 12
		while sl < s1 - 6 do
			local p, dx, dz = Ruas.pontoEm(am, ys, sl)
			local luminaria = Instance.new("Part")
			luminaria.Name = "Luminaria"
			luminaria.Anchored = true
			luminaria.CanCollide = false
			luminaria.Size = Vector3.new(3, 0.4, 1)
			luminaria.CFrame = CFrame.lookAt(p, p + Vector3.new(dx, 0, dz)) + Vector3.yAxis * (H - 0.2)
			luminaria.Material = Enum.Material.Neon
			luminaria.Color = Color3.fromRGB(255, 226, 180)
			local luz = Instance.new("PointLight")
			luz.Range = 22
			luz.Brightness = 1.2
			luz.Color = luminaria.Color
			luz.Parent = luminaria
			luminaria.Parent = pasta
			sl += 24
		end
		for _, ponta in { { s = s0, para = -1 }, { s = s1, para = 1 } } do
			local p, dx, dz = Ruas.pontoEm(am, ys, ponta.s)
			local dir = Vector3.new(dx, 0, dz).Unit
			local fora = dir * ponta.para -- de dentro do túnel para fora
			local n = normalEm(dx, dz)
			local boca = Instance.new("Model")
			boca.Name = "Boca do Túnel"
			local up = Vector3.yAxis
			local face = p + fora * 1.5
			local function bloco(nome: string, tamanho: Vector3, centro: Vector3, cor: Color3)
				nova(boca, nome, tamanho, CFrame.lookAt(centro, centro + fora), cor, Mat.built, true)
			end
			-- pilares dos lados, a viga em cima do vão e a cornija
			for _, lado in { 1, -1 } do
				bloco(
					"Pilar",
					Vector3.new(6, H + 8, 4),
					face + n * lado * (L / 2 + 3) + up * ((H + 8) / 2 - 1),
					World.cinzaClaro
				)
			end
			bloco("Viga", Vector3.new(L, 8, 4), face + up * (H + 3), World.cinzaClaro)
			bloco("Cornija", Vector3.new(L + 16, 1.5, 5), face + up * (H + 7.75), World.cinza)
			boca:SetAttribute("Tunel", true)
			boca.Parent = pasta
		end
	end
	-- estações
	for _, e in trem.estacoes do
		local p, dx, dz = Ruas.pontoEm(am, ys, am[e.i].s)
		local dir = Vector3.new(dx, 0, dz).Unit
		local n = normalEm(dx, dz)
		local centro = p + n * e.lado * 11.5
		local a, b = centro - dir * 55, centro + dir * 55
		local modelo = Instance.new("Model")
		modelo.Name = "Estação " .. e.nome
		modelo:SetAttribute("Nome", e.nome)
		local plataforma = tira(modelo, "Plataforma", a, b, 12, 3.6, 3, 0, 0, 0, World.cinzaClaro, Mat.sidewalk, true)
		tira(modelo, "FaixaAmarela", a, b, 0.8, 0.1, 3.05, -e.lado * 5.4, 0, 0, World.amarelo, Mat.built, false)
		for _, ao in { -40, 0, 40 } do
			local c = centro + dir * ao + n * e.lado * 4 + Vector3.yAxis * (3 + 5.5)
			nova(modelo, "Coluna", Vector3.new(1, 11, 1), CFrame.lookAt(c, c + dir), World.cinza, Mat.built, true)
		end
		tira(
			modelo,
			"Telhado",
			centro - dir * 50,
			centro + dir * 50,
			14,
			0.8,
			3 + 11.8,
			e.lado * 1,
			0,
			0,
			World.vermelho,
			Mat.built,
			true
		)
		local cPlaca = centro + Vector3.yAxis * (3 + 13.8)
		local placa = nova(
			modelo,
			"Placa",
			Vector3.new(18, 3, 0.4),
			CFrame.lookAt(cPlaca, cPlaca - n * e.lado),
			World.azul,
			Mat.built,
			false
		)
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local gui = Instance.new("SurfaceGui")
			gui.Face = face
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 40
			local texto = Instance.new("TextLabel")
			texto.Size = UDim2.fromScale(1, 1)
			texto.BackgroundTransparency = 1
			texto.Text = "Estação " .. e.nome
			texto.TextScaled = true
			texto.FontFace = Style.Font
			texto.TextColor3 = World.branco
			texto.Parent = gui
			gui.Parent = placa
		end
		if plataforma then
			modelo.PrimaryPart = plataforma
		end
		CollectionService:AddTag(modelo, Ruas.TAG_ESTACAO)
		modelo.Parent = pasta
	end
	pasta.Parent = pai
end

---------------------------------------------------------------------------------------
-- Terreno

local function caixa(
	terrain: Terrain,
	a: Vector3,
	b: Vector3,
	largura: number,
	de: number,
	ate: number,
	material: Enum.Material
)
	local d = b - a
	if Vector3.new(d.X, 0, d.Z).Magnitude < 0.05 then
		return
	end
	local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.new(0, (de + ate) / 2, 0)
	terrain:FillBlock(cf, Vector3.new(largura, ate - de, d.Magnitude + 4), material)
end

local function materialDe(chao: Chao, x: number, z: number): Enum.Material
	local info = (Ilha.MATERIAIS :: any)[chao.material(x, z)]
	return if info then info.material else Enum.Material.Grass
end

-- Aplaina o terreno ao longo de um perfil: corta em degraus o que está acima e aterra
-- embaixo. Só mexe onde o chão planejado está fora da altura da via.
local function aplainar(
	terrain: Terrain,
	chao: Chao,
	am: { Geometria.Amostra },
	ys: { number },
	vs: { number },
	largura: number,
	pular: (number, number) -> boolean,
	tunel: ((number, number) -> boolean)?
)
	for k = 1, #vs - 1 do
		local ia, ib = vs[k], vs[k + 1]
		if not pular(ia, ib) then
			local a = Vector3.new(am[ia].x, ys[ia], am[ia].z)
			local b = Vector3.new(am[ib].x, ys[ib], am[ib].z)
			local m = (a + b) / 2
			local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
			if dir.Magnitude > 0.05 then
				local n = Vector3.new(dir.Unit.Z, 0, -dir.Unit.X)
				local maxAcima, maxAbaixo = -math.huge, -math.huge
				for _, ponto in { a, m, b } do
					for f = -1, 1, 0.5 do
						local q = ponto + n * f * (largura / 2 + 24)
						local h = chao.altura(q.X, q.Z)
						maxAcima = math.max(maxAcima, h - ponto.Y)
						maxAbaixo = math.max(maxAbaixo, ponto.Y - h)
					end
				end
				local mat = materialDe(chao, m.X, m.Z)
				local noTunel = tunel ~= nil and tunel(ia, ib)
				if noTunel then
					caixa(
						terrain,
						a,
						b,
						Ruas.TUNEL_LARGURA + 2 * Ruas.TUNEL_FOLGA,
						-1,
						Ruas.TUNEL_ALTURA + Ruas.TUNEL_FOLGA,
						Enum.Material.Air
					)
				elseif maxAcima > 0.3 then
					caixa(terrain, a, b, largura + 16, 0, 14, Enum.Material.Air)
					if maxAcima > 14 then
						caixa(terrain, a, b, largura + 36, 14, 34, Enum.Material.Air)
					end
					if maxAcima > 34 then
						caixa(terrain, a, b, largura + 60, 34, 94, Enum.Material.Air)
					end
				end
				if maxAbaixo > 0.3 then
					caixa(terrain, a, b, largura + 20, -20, -8, mat)
					caixa(terrain, a, b, largura + 6, -8, 0, mat)
				end
			end
		end
	end
end

type Faixa = {
	ax: number,
	ay: number,
	az: number,
	bx: number,
	by: number,
	bz: number,
	meia: number,
	x0: number,
	x1: number,
	z0: number,
	z1: number,
	livre: number, -- quanto fica sem terreno acima da via (0 no túnel: o teto fica)
	abaixo: number, -- o chão fica isto abaixo do perfil
}

local function faixa(a: Vector3, b: Vector3, meia: number, livre: number?, abaixo: number?): Faixa
	return {
		ax = a.X,
		ay = a.Y,
		az = a.Z,
		bx = b.X,
		by = b.Y,
		bz = b.Z,
		meia = meia,
		x0 = math.min(a.X, b.X) - meia,
		x1 = math.max(a.X, b.X) + meia,
		z0 = math.min(a.Z, b.Z) - meia,
		z1 = math.max(a.Z, b.Z) + meia,
		livre = livre or 14,
		abaixo = abaixo or Ruas.CARIMBO_ABAIXO,
	}
end

Ruas.CARIMBO_ABAIXO = 0.3 -- o chão fica um pouco abaixo da via (o asfalto cobre a borda)

-- Carimba as vias no terreno, coluna por coluna (4 x 4 studs): o chão fica exatamente na
-- altura da via, de terra (Ground, sem tufos de grama que atravessariam o asfalto), e o
-- que estava acima (até 14 studs) sai. O FillBlock arredonda para blocos inteiros de
-- 4 studs; aqui a ocupação de cada bloco é calculada, então a altura fica certa.
local function carimbar(terrain: Terrain, chao: Chao, faixas: { Faixa })
	local V, CHUNK = 4, 256
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, f in faixas do
		x0, x1 = math.min(x0, f.x0), math.max(x1, f.x1)
		z0, z1 = math.min(z0, f.z0), math.max(z1, f.z1)
	end
	local n = CHUNK // V
	local cx = math.floor(x0 / CHUNK) * CHUNK
	while cx < x1 do
		local cz = math.floor(z0 / CHUNK) * CHUNK
		while cz < z1 do
			local lista = {}
			for _, f in faixas do
				if f.x1 >= cx and f.x0 <= cx + CHUNK and f.z1 >= cz and f.z0 <= cz + CHUNK then
					table.insert(lista, f)
				end
			end
			if #lista > 0 then
				local alvo: { [number]: number } = {}
				local livres: { [number]: number } = {}
				local ymin, ymax = math.huge, -math.huge
				for a = 1, n do
					local x = cx + (a - 0.5) * V
					for b = 1, n do
						local z = cz + (b - 0.5) * V
						local melhor, h, livre, abaixo = math.huge, nil :: number?, 14, 0
						for _, f in lista do
							if x >= f.x0 and x <= f.x1 and z >= f.z0 and z <= f.z1 then
								local d, t = Geometria.distSegmento(x, z, f.ax, f.az, f.bx, f.bz)
								if d <= f.meia and d < melhor then
									melhor, h, livre, abaixo = d, f.ay + (f.by - f.ay) * t, f.livre, f.abaixo
								end
							end
						end
						if h then
							local alto = h - abaixo
							alvo[a + (b - 1) * n] = alto
							livres[a + (b - 1) * n] = livre
							ymin, ymax = math.min(ymin, alto), math.max(ymax, alto)
						end
					end
				end
				if ymin < math.huge then
					local y0 = math.floor((ymin - 12) / V) * V
					local y1 = math.ceil((ymax + 14) / V) * V
					local regiao = Region3.new(Vector3.new(cx, y0, cz), Vector3.new(cx + CHUNK, y1, cz + CHUNK))
					local mats, occ = terrain:ReadVoxels(regiao, V)
					local ny = (y1 - y0) // V
					for a = 1, n do
						for b = 1, n do
							local h = alvo[a + (b - 1) * n]
							if h then
								local enchimento = materialDe(chao, cx + (a - 0.5) * V, cz + (b - 0.5) * V)
								for j = 1, ny do
									local base = y0 + (j - 1) * V
									-- ocupação que mostra o chão em h (veja Ruas.SUPERFICIE)
									local o = (h - base) / V - 0.5
									if o >= 1 then
										local m = mats[a][j][b]
										if o < 3 then
											m = Enum.Material.Ground
										elseif m == Enum.Material.Air or m == Enum.Material.Water then
											m = enchimento
										end
										mats[a][j][b], occ[a][j][b] = m, 1
									elseif o > 0 then
										mats[a][j][b], occ[a][j][b] = Enum.Material.Ground, math.max(o, 0.02)
									elseif base < h + livres[a + (b - 1) * n] then
										mats[a][j][b], occ[a][j][b] = Enum.Material.Air, 0
									end
								end
							end
						end
					end
					terrain:WriteVoxels(regiao, V, mats, occ)
				end
			end
			cz += CHUNK
		end
		cx += CHUNK
	end
end

local function terrenoDaRede(rede: Rede, chao: Chao, terrain: Terrain)
	local faixas: { Faixa } = {}
	local trem = rede.trem
	if trem then
		local def = Tracado.TREM
		aplainar(terrain, chao, trem.am, trem.ys, trem.vertices, def.lastro, function(ia, ib)
			return (trem.cruza[ia] and trem.cruza[ib]) or trem.ponte[ia] or trem.ponte[ib]
		end, function(ia, ib)
			return trem.tunel[ia] and trem.tunel[ib]
		end)
		local vs = trem.vertices
		for k = 1, #vs - 1 do
			local ia, ib = vs[k], vs[k + 1]
			if not (trem.ponte[ia] or trem.ponte[ib]) then
				local a = Vector3.new(trem.am[ia].x, trem.ys[ia], trem.am[ia].z)
				local b = Vector3.new(trem.am[ib].x, trem.ys[ib], trem.am[ib].z)
				local dentroDoTunel = trem.tunel[ia] and trem.tunel[ib]
				-- o lastro fica 1 stud acima do chão (o leito de pedra aparece)
				table.insert(faixas, faixa(a, b, def.lastro / 2 + 5, if dentroDoTunel then 0 else nil, 0.8))
			end
		end
		-- Túnel: uma casca de rocha em volta (o "dente" da montanha fica inteiro, mesmo onde
		-- a encosta é fina) e o vão por dentro.
		local function noTunel(f: (a: Vector3, b: Vector3) -> ())
			for k = 1, #vs - 1 do
				local ia, ib = vs[k], vs[k + 1]
				if trem.tunel[ia] and trem.tunel[ib] then
					f(
						Vector3.new(trem.am[ia].x, trem.ys[ia], trem.am[ia].z),
						Vector3.new(trem.am[ib].x, trem.ys[ib], trem.am[ib].z)
					)
				end
			end
		end
		noTunel(function(a, b)
			caixa(
				terrain,
				a,
				b,
				Ruas.TUNEL_LARGURA + 2 * Ruas.TUNEL_FOLGA + 20,
				-4,
				Ruas.TUNEL_ALTURA + Ruas.TUNEL_FOLGA + 12,
				Enum.Material.Rock
			)
		end)
		noTunel(function(a, b)
			caixa(
				terrain,
				a,
				b,
				Ruas.TUNEL_LARGURA + 2 * Ruas.TUNEL_FOLGA,
				-1,
				Ruas.TUNEL_ALTURA + Ruas.TUNEL_FOLGA,
				Enum.Material.Air
			)
		end)
		for _, e in trem.estacoes do
			local p, dx, dz = Ruas.pontoEm(trem.am, trem.ys, trem.am[e.i].s)
			local dir = Vector3.new(dx, 0, dz).Unit
			local n = normalEm(dx, dz)
			local c = p + n * e.lado * 11.5
			caixa(terrain, c - dir * 58, c + dir * 58, 16, 0, 30, Enum.Material.Air)
			table.insert(faixas, faixa(c - dir * 56, c + dir * 56, 7))
		end
	end
	for _, via in rede.vias do
		aplainar(terrain, chao, via.am, via.ys, via.vertices, via.total, function(ia, ib)
			return via.ponte[ia] or via.ponte[ib]
		end)
		local vs = via.vertices
		for k = 1, #vs - 1 do
			local ia, ib = vs[k], vs[k + 1]
			if not (via.ponte[ia] or via.ponte[ib]) then
				local a = Vector3.new(via.am[ia].x, via.ys[ia], via.am[ia].z)
				local b = Vector3.new(via.am[ib].x, via.ys[ib], via.am[ib].z)
				table.insert(faixas, faixa(a, b, via.total / 2 + 2))
			end
		end
		if via.retorno then
			local fim = Vector3.new(via.am[#via.am].x, via.ys[#via.ys], via.am[#via.am].z)
			table.insert(faixas, faixa(fim, fim, (via.asfalto + 24) / 2 + 2))
		end
	end
	carimbar(terrain, chao, faixas)
end

---------------------------------------------------------------------------------------

export type Opcoes = { terreno: boolean?, forcar: boolean?, terrain: Terrain? }

-- Gera tudo. terreno = false: só refaz as peças (não mexe no terreno).
function Ruas.gerar(opcoes: Opcoes?): Rede
	local opts = opcoes or {}
	local terrain = opts.terrain or workspace.Terrain
	local mexerNoTerreno = opts.terreno ~= false
	if mexerNoTerreno and Mapa.retocado(terrain.Parent) and not opts.forcar then
		error(
			"[Ruas] o mapa foi retocado à mão (Workspace."
				.. Mapa.ATRIBUTO
				.. "): aplainar o terreno embaixo das vias pode estragar os retoques. Faça uma cópia antes (Mapa.exportar) e use gerar({ forcar = true }), ou gerar({ terreno = false }) para refazer só as peças.",
			0
		)
	end
	local inicio = os.clock()
	local chao = Ruas.chaoDaIlha()
	local rede = Ruas.montar(chao)
	local raiz = terrain.Parent :: Instance
	local antiga = raiz:FindFirstChild("Ruas")
	if antiga then
		antiga:Destroy()
	end
	if mexerNoTerreno then
		terrenoDaRede(rede, chao, terrain)
	end
	local pasta = Instance.new("Folder")
	pasta.Name = "Ruas"
	if rede.trem then
		construirTrem(rede.trem, Tracado.TREM, pasta)
	end
	for _, via in rede.vias do
		construirVia(via, pasta)
	end
	for _, cz in rede.cruzamentos do
		construirCruzamento(cz, pasta)
	end
	pasta.Parent = raiz
	local pecas = 0
	for _, d in pasta:GetDescendants() do
		if d:IsA("BasePart") then
			pecas += 1
		end
	end
	local metros = 0
	for _, via in rede.vias do
		metros += via.comprimento
	end
	print(
		string.format(
			"[Ruas] %d vias (%.0f studs), trilho de %.0f studs com %d estações e %d passagens de nível; %d peças em %.1f s.",
			#rede.vias,
			metros,
			if rede.trem then rede.trem.comprimento else 0,
			if rede.trem then #rede.trem.estacoes else 0,
			if rede.trem then rede.trem.cruzamentos else 0,
			pecas,
			os.clock() - inicio
		)
	)
	return rede
end

-- Quanto o trilho corta no chão ao longo do anel (para escolher o túnel): imprime os
-- trechos em que o chão fica mais de `limite` studs acima do trilho.
function Ruas.cortesDoTrilho(limite: number?): { { number } }
	local chao = Ruas.chaoDaIlha()
	local rede = Ruas.montar(chao)
	local trem = rede.trem :: Trem
	local lim = limite or 10
	local trechos = {}
	local atual: { number }? = nil
	for i, a in trem.am do
		local acima = chao.altura(a.x, a.z) - trem.ys[i]
		if acima > lim then
			if not atual then
				atual = { a.s, a.s, acima, a.x, a.z }
				table.insert(trechos, atual :: { number })
			end
			local t = atual :: { number }
			t[2] = a.s
			if acima > t[3] then
				t[3], t[4], t[5] = acima, a.x, a.z
			end
		else
			atual = nil
		end
	end
	for _, t in trechos do
		local px = t[4] / Planta.ESCALA + Planta.CENTRO[1]
		local py = t[5] / Planta.ESCALA + Planta.CENTRO[2]
		print(
			string.format(
				"[Ruas] s %.0f–%.0f (%.0f studs): até %.0f acima, perto de px (%.0f, %.0f)",
				t[1],
				t[2],
				t[2] - t[1],
				t[3],
				px,
				py
			)
		)
	end
	return trechos
end

return Ruas
