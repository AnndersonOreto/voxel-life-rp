--!strict
-- Lotes das construções (VOX-25, fase 3): uma peça para cada construção do esboço, com o
-- nome, o tipo e a frente virada para a rua. Daí em diante, quem constrói (VOX-26 a VOX-34)
-- lê a posição e o tamanho de cada construção destas peças, no lugar, e não do código. Se
-- uma rua for mexida à mão, é só arrastar o lote junto.
--
-- No Studio do lugar Cidade, SEM dar Play, na barra de comandos:
--   local Lotes = require(game.ServerStorage.Ferramentas.Lotes)
--   Lotes.gerar()                    -- cria os lotes que faltam (os que já existem ficam onde estão)
--   Lotes.gerar({ refazer = true })  -- refaz todos a partir da lista (desfaz o que foi arrastado)
--   Lotes.conferir()                 -- confere os lotes como estão no lugar: ruas, trilho, água,
--                                    -- desnível e lotes encavalados
--   Lotes.ler()                      -- a lista dos lotes do lugar (para quem constrói)
--
-- Os lotes ficam em Workspace.Lotes/<distrito>/<id>, com a etiqueta "Lote". No jogo, o
-- servidor os tira do Workspace logo ao iniciar (ninguém os vê). Guia em src/tools/README.md.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Altura = require(script.Parent.Ilha.Altura)
local Geometria = require(script.Parent.Ruas.Geometria)
local Lista = require(script.Lista)
local Parcela = require(script.Parcela)
local Planta = require(script.Parent.Ilha.Planta)
local Ruas = require(script.Parent.Ruas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local Lotes = {}

Lotes.TAG = "Lote"
Lotes.PASTA = "Lotes"
Lotes.RECUO = 4 -- da calçada até a frente do lote
Lotes.ESPESSURA = 1
Lotes.DESNIVEL = 6 -- acima disso, o conferidor avisa (a construção vai precisar de base)
Lotes.SEM_RUA = 60 -- lote solto a mais que isso da via mais perto: aviso
Lotes.FOLGA_TRILHO = 9 -- do eixo do trilho (metade do lastro e um pouco)
Lotes.FOLGA_ESTACAO = 40 -- do eixo do trilho, perto das estações (plataforma e bilheteria)
Lotes.FOLGA_ESTACAO_PROPRIA = 18 -- estação feita em Predios: só a plataforma; o prédio tem lote
Lotes.TRECHO_ESTACAO = 70 -- quanto do trilho, de cada lado do meio da estação, conta como estação
Lotes.PASSO_FACHADA = 4 -- onde uma fachada não cabe, tenta de novo um pouco adiante
Lotes.FRENTE_MINIMA = 24 -- fachada mais estreita (nas esquinas)
Lotes.FUNDO_MINIMO = 30 -- fachada mais rasa
Lotes.FUNDO_MAXIMO = 140 -- até onde uma fachada cresce para o miolo da quadra
Lotes.PASSO_FUNDO = 10
Lotes.LARGURA_MAXIMA = 90 -- até onde uma fachada alarga para fechar frestas
Lotes.PASSO_LADO = 4

Lotes.CORES = {
	Centro = Style.World.azulClaro,
	["Comércio"] = Style.World.magenta,
	Empresas = Style.World.roxo,
	["Mansões"] = Style.World.amarelo,
	Encosta = Style.World.laranja,
	Residencial = Style.World.lima,
	Costa = Style.World.ciano,
	Montanha = Style.World.marrom,
	Favela = Style.World.vermelho,
	Industrial = Style.World.cinzaClaro,
	Rural = Style.World.verde,
	Aeroporto = Style.World.branco,
	Postos = Style.World.rosa,
} :: { [string]: Color3 }

export type Lote = {
	id: string,
	nome: string,
	tipo: string,
	distrito: string,
	historia: string,
	pino: number?,
	nota: string?,
	area: boolean, -- área (floresta, fazendas, Favela): pode ter ruas e lotes dentro
	agua: boolean, -- pode ficar sobre a água
	via: string?, -- a via para a qual o lote está virado (nil: solto)
	cf: CFrame, -- meio do lote, no chão; LookVector = para onde a frente olha
	largura: number, -- ao longo da frente (X da peça)
	fundo: number, -- da frente para os fundos (Z da peça)
}

export type Relatorio = { erros: { string }, avisos: { string }, total: number }

type Mundo = (px: number, py: number) -> (number, number)

local function mundoPadrao(px: number, py: number): (number, number)
	return Altura.mundo(Planta, px, py)
end

local function viaPorNome(rede: Ruas.Rede, nome: string): Ruas.Via?
	for _, v in rede.vias do
		if v.nome == nome then
			return v
		end
	end
	return nil
end

-- s (studs desde o começo da via) do ponto da via mais perto de (x, z).
function Lotes.projetar(via: Ruas.Via, x: number, z: number): number
	local am = via.am
	local melhor, melhorS = math.huge, 0
	for i = 1, #am - 1 do
		local a, b = am[i], am[i + 1]
		local dx, dz = b.x - a.x, b.z - a.z
		local l2 = dx * dx + dz * dz
		local t = if l2 > 1e-9 then math.clamp(((x - a.x) * dx + (z - a.z) * dz) / l2, 0, 1) else 0
		local px, pz = a.x + dx * t, a.z + dz * t
		local d = (x - px) ^ 2 + (z - pz) ^ 2
		if d < melhor then
			melhor = d
			melhorS = a.s + (b.s - a.s) * t
		end
	end
	return melhorS
end

-- Ponto e normal (esquerda, unitária) da via em s.
local function pontoENormal(via: Ruas.Via, s: number): (Vector3, number, number)
	local passo = 3
	local p = Ruas.pontoEm(via.am, via.ys, s)
	local a = Ruas.pontoEm(via.am, via.ys, math.max(s - passo, 0))
	local b = Ruas.pontoEm(via.am, via.ys, math.min(s + passo, via.comprimento))
	local nx, nz = Geometria.normal(b.X - a.X, b.Z - a.Z)
	return p, nx, nz
end

-- De que lado da via fica (x, z), visto do ponto s: 1 (esquerda) ou -1.
local function ladoDe(via: Ruas.Via, s: number, x: number, z: number): number
	local p, nx, nz = pontoENormal(via, s)
	return if (x - p.X) * nx + (z - p.Z) * nz >= 0 then 1 else -1
end

-- CFrame de um lote encostado na via em s, do lado `lado`.
function Lotes.naVia(via: Ruas.Via, s: number, lado: number, fundo: number, chao: Ruas.Chao, recuo: number?): CFrame
	local p, nx, nz = pontoENormal(via, s)
	local d = via.total / 2 + (recuo or Lotes.RECUO) + fundo / 2
	local cx, cz = p.X + nx * lado * d, p.Z + nz * lado * d
	local centro = Vector3.new(cx, chao.altura(cx, cz), cz)
	return CFrame.lookAt(centro, centro + Vector3.new(-nx * lado, 0, -nz * lado))
end

-- CFrame de um lote solto: frente olhando para `angulo` (0 = norte, 90 = leste).
function Lotes.solto(x: number, z: number, angulo: number, chao: Ruas.Chao): CFrame
	local a = math.rad(angulo)
	local centro = Vector3.new(x, chao.altura(x, z), z)
	return CFrame.lookAt(centro, centro + Vector3.new(math.sin(a), 0, -math.cos(a)))
end

local function novoLote(def: any, id: string, nome: string, cf: CFrame, via: string?): Lote
	return {
		id = id,
		nome = nome,
		tipo = def.tipo,
		distrito = def.distrito,
		historia = def.historia,
		pino = def.pino,
		nota = def.nota,
		area = def.area == true,
		agua = def.agua == true,
		via = via,
		cf = cf,
		largura = def.frente,
		fundo = def.fundo,
	}
end

-- Calcula os lotes da lista sobre a rede (sem criar nada). Devolve os lotes e os
-- problemas da própria lista (via que não existe, id repetido).
function Lotes.calcular(rede: Ruas.Rede, chao: Ruas.Chao, lista: { any }?, mundo: Mundo?): ({ Lote }, { string })
	local defs = lista or Lista.LOTES
	local paraMundo = mundo or mundoPadrao
	local lotes: { Lote } = {}
	local problemas: { string } = {}
	local vistos: { [string]: boolean } = {}
	local function guardar(lote: Lote)
		if vistos[lote.id] then
			table.insert(problemas, `id repetido: {lote.id}`)
		end
		vistos[lote.id] = true
		table.insert(lotes, lote)
	end
	for _, def in defs do
		if def.fileira then
			local f = def.fileira
			local via = viaPorNome(rede, f.via)
			if not via then
				table.insert(problemas, `{def.id}: via {f.via} não existe`)
				continue
			end
			local x0, z0 = paraMundo(f.de[1], f.de[2])
			local x1, z1 = paraMundo(f.ate[1], f.ate[2])
			local lx, lz = paraMundo(f.lado[1], f.lado[2])
			local s0, s1 = Lotes.projetar(via, x0, z0), Lotes.projetar(via, x1, z1)
			local lado = ladoDe(via, (s0 + s1) / 2, lx, lz)
			for k = 1, f.n do
				local s = s0 + (k - 0.5) * (s1 - s0) / f.n
				local numero = (def.inicio or 1) + k - 1
				local cf = Lotes.naVia(via, s, lado, def.fundo, chao, def.recuo)
				guardar(novoLote(def, string.format(def.id, numero), string.format(def.nome, numero), cf, f.via))
			end
		elseif def.via then
			local via = viaPorNome(rede, def.via)
			if not via then
				table.insert(problemas, `{def.id}: via {def.via} não existe`)
				continue
			end
			if def.terreno then
				local p = Parcela.doTerreno(via, def.terreno)
				local meio = p.cf * CFrame.new(0, 0, (p.z0 + p.z1) / 2)
				local y = chao.altura(meio.X, meio.Z)
				local medidas = table.clone(def)
				medidas.frente, medidas.fundo = p.meia * 2, p.z1 - p.z0
				guardar(novoLote(medidas, def.id, def.nome, meio + Vector3.yAxis * (y - meio.Y), def.via))
				continue
			end
			local x, z = paraMundo(def.em[1], def.em[2])
			local s = Lotes.projetar(via, x, z)
			local cf = Lotes.naVia(via, s, ladoDe(via, s, x, z), def.fundo, chao, def.recuo)
			guardar(novoLote(def, def.id, def.nome, cf, def.via))
		else
			local x, z = paraMundo(def.centro[1], def.centro[2])
			guardar(novoLote(def, def.id, def.nome, Lotes.solto(x, z, def.angulo or 0, chao), nil))
		end
	end
	return lotes, problemas
end

-- Distância de (x, z) até o retângulo do lote (0 se estiver dentro).
function Lotes.distancia(lote: Lote, x: number, z: number): number
	local c = lote.cf.Position
	local r, l = lote.cf.RightVector, lote.cf.LookVector
	local dx, dz = x - c.X, z - c.Z
	local u = math.abs(dx * r.X + dz * r.Z) - lote.largura / 2
	local v = math.abs(dx * l.X + dz * l.Z) - lote.fundo / 2
	u, v = math.max(u, 0), math.max(v, 0)
	return math.sqrt(u * u + v * v)
end

-- Os quatro cantos do lote no plano (x, z).
local function cantos(lote: Lote): { { number } }
	local c = lote.cf.Position
	local r, l = lote.cf.RightVector, lote.cf.LookVector
	local w, f = lote.largura / 2, lote.fundo / 2
	local lista = {}
	for _, s in { { 1, 1 }, { 1, -1 }, { -1, -1 }, { -1, 1 } } do
		table.insert(lista, { c.X + r.X * w * s[1] + l.X * f * s[2], c.Z + r.Z * w * s[1] + l.Z * f * s[2] })
	end
	return lista
end

-- Dois lotes se sobrepõem? (eixos separadores; encostar não conta)
function Lotes.sobrepoem(a: Lote, b: Lote): boolean
	local ca, cb = cantos(a), cantos(b)
	for _, lote in { a, b } do
		for _, eixo in { lote.cf.RightVector, lote.cf.LookVector } do
			local mina, maxa, minb, maxb = math.huge, -math.huge, math.huge, -math.huge
			for _, p in ca do
				local v = p[1] * eixo.X + p[2] * eixo.Z
				mina, maxa = math.min(mina, v), math.max(maxa, v)
			end
			for _, p in cb do
				local v = p[1] * eixo.X + p[2] * eixo.Z
				minb, maxb = math.min(minb, v), math.max(maxb, v)
			end
			if maxa <= minb + 0.01 or maxb <= mina + 0.01 then
				return false
			end
		end
	end
	return true
end

-- Pontos para amostrar o chão do lote: uma grade de 4 x 4.
local function amostras(lote: Lote): { { number } }
	local c = lote.cf.Position
	local r, l = lote.cf.RightVector, lote.cf.LookVector
	local lista = {}
	for i = 0, 3 do
		for k = 0, 3 do
			local u = (i / 3 - 0.5) * (lote.largura - 1)
			local v = (k / 3 - 0.5) * (lote.fundo - 1)
			table.insert(lista, { c.X + r.X * u + l.X * v, c.Z + r.Z * u + l.Z * v })
		end
	end
	return lista
end

-- Onde não pode ter lote: as amostras das vias (com a meia largura) e do trilho (com a
-- folga; perto das estações, a folga maior vale só do lado da plataforma), numa grade para
-- achar depressa as que ficam perto de um lote.
type Obstaculo = { x: number, z: number, meia: number, oque: string, nx: number?, nz: number? }
export type Contexto = { celula: number, grade: { [number]: { Obstaculo } }, maior: number, vias: { Ruas.Via } }

local CELULA = 40

local function chave(i: number, k: number): number
	return i * 65536 + k
end

function Lotes.contexto(rede: Ruas.Rede): Contexto
	local ctx: Contexto = { celula = CELULA, grade = {}, maior = 0, vias = rede.vias }
	local function por(o: Obstaculo)
		local c = chave(math.floor(o.x / CELULA), math.floor(o.z / CELULA))
		local lista = ctx.grade[c]
		if not lista then
			lista = {}
			ctx.grade[c] = lista
		end
		table.insert(lista, o)
		ctx.maior = math.max(ctx.maior, o.meia)
	end
	for _, via in rede.vias do
		for _, a in via.am do
			por({ x = a.x, z = a.z, meia = via.total / 2, oque = "a " .. via.nome })
		end
	end
	local trem = rede.trem
	if trem then
		local estacoes = {}
		for _, e in trem.estacoes do
			local a = trem.am[math.max(e.i - 1, 1)]
			local b = trem.am[math.min(e.i + 1, #trem.am)]
			local nx, nz = Geometria.normal(b.x - a.x, b.z - a.z)
			table.insert(estacoes, {
				s = trem.am[e.i].s,
				nx = nx * e.lado,
				nz = nz * e.lado,
				folga = if e.propria then Lotes.FOLGA_ESTACAO_PROPRIA else Lotes.FOLGA_ESTACAO,
			})
		end
		for _, a in trem.am do
			local o: Obstaculo = { x = a.x, z = a.z, meia = Lotes.FOLGA_TRILHO, oque = "o trilho" }
			for _, e in estacoes do
				if math.abs(a.s - e.s) <= Lotes.TRECHO_ESTACAO then
					o.meia, o.oque, o.nx, o.nz = e.folga, "uma estação de trem", e.nx, e.nz
					break
				end
			end
			por(o)
		end
	end
	return ctx
end

-- O que o lote invade (via, trilho, estação) e quanto, em studs.
local function invasoes(lote: Lote, ctx: Contexto): { [string]: number }
	local c = lote.cf.Position
	local raio = math.sqrt(lote.largura ^ 2 + lote.fundo ^ 2) / 2 + ctx.maior
	local pior: { [string]: number } = {}
	for i = math.floor((c.X - raio) / ctx.celula), math.floor((c.X + raio) / ctx.celula) do
		for k = math.floor((c.Z - raio) / ctx.celula), math.floor((c.Z + raio) / ctx.celula) do
			local lista = ctx.grade[chave(i, k)]
			if not lista then
				continue
			end
			for _, o in lista do
				local meia, oque = o.meia, o.oque
				if o.nx and (c.X - o.x) * o.nx + (c.Z - o.z) * (o.nz :: number) <= 0 then
					-- do outro lado da plataforma: só a folga do trilho
					meia, oque = Lotes.FOLGA_TRILHO, "o trilho"
				end
				local entra = meia - Lotes.distancia(lote, o.x, o.z)
				if entra > (pior[oque] or 0) then
					pior[oque] = entra
				end
			end
		end
	end
	return pior
end

-- Chão do lote: se alguma parte fica na água e o desnível (maior - menor altura).
local function chaoDoLote(lote: Lote, chao: Ruas.Chao): (boolean, number)
	local naAgua, minY, maxY = false, math.huge, -math.huge
	for _, p in amostras(lote) do
		if chao.agua(p[1], p[2]) then
			naAgua = true
		end
		local y = chao.altura(p[1], p[2])
		minY, maxY = math.min(minY, y), math.max(maxY, y)
	end
	return naAgua, maxY - minY
end

local function perto(a: Lote, b: Lote): boolean
	local d = (a.cf.Position - b.cf.Position).Magnitude
	return d < (math.sqrt(a.largura ^ 2 + a.fundo ^ 2) + math.sqrt(b.largura ^ 2 + b.fundo ^ 2)) / 2
end

-- Confere os lotes: lote em cima de via, do trilho ou de uma estação, lotes encavalados,
-- lote na água (erros); desnível grande e lote solto longe de qualquer via (avisos).
-- As áreas (area = true) só são conferidas quanto à água.
function Lotes.verificar(lotes: { Lote }, rede: Ruas.Rede, chao: Ruas.Chao, contexto: Contexto?): Relatorio
	local erros, avisos = {}, {}
	local ctx = contexto or Lotes.contexto(rede)
	for _, lote in lotes do
		local naAgua, desnivel = chaoDoLote(lote, chao)
		if naAgua and not lote.agua then
			table.insert(erros, `{lote.id}: parte do lote fica na água`)
		end
		if lote.area then
			continue
		end
		if desnivel > Lotes.DESNIVEL then
			table.insert(avisos, string.format("%s: desnível de %.0f studs no lote", lote.id, desnivel))
		end
		local pior = invasoes(lote, ctx)
		local nomes = {}
		for oque, entra in pior do
			if entra > 0.5 then
				table.insert(nomes, oque)
			end
		end
		table.sort(nomes)
		for _, oque in nomes do
			table.insert(erros, string.format("%s: invade %s (%.0f studs)", lote.id, oque, pior[oque]))
		end
		if lote.via == nil then
			local maisPerto = math.huge
			for _, via in ctx.vias do
				for _, a in via.am do
					maisPerto = math.min(maisPerto, Lotes.distancia(lote, a.x, a.z) - via.total / 2)
				end
			end
			if maisPerto > Lotes.SEM_RUA then
				table.insert(
					avisos,
					string.format("%s: sem rua (a via mais perto fica a %.0f studs)", lote.id, maisPerto)
				)
			end
		end
	end
	-- lotes encavalados (as áreas podem ter lotes dentro)
	for i = 1, #lotes do
		local a = lotes[i]
		if a.area then
			continue
		end
		for k = i + 1, #lotes do
			local b = lotes[k]
			if not b.area and perto(a, b) and Lotes.sobrepoem(a, b) then
				table.insert(erros, `{a.id} e {b.id} se sobrepõem`)
			end
		end
	end
	return { erros = erros, avisos = avisos, total = #lotes }
end

export type Regra = {
	via: string,
	fundo: number,
	frentes: { number },
	distrito: string,
	historia: string,
	nota: string?,
	fundoMin: number?, -- fundo mais raso aceito (padrão Lotes.FUNDO_MINIMO); `fundo` é o mais fundo
	fundoMax: number?, -- até onde cresce para o miolo da quadra (padrão Lotes.FUNDO_MAXIMO)
	larguraMax: number?, -- até onde alarga para fechar frestas (padrão Lotes.LARGURA_MAXIMA)
	lado: { number }?, -- só o lado deste ponto (px); sem: os dois lados
	desde: { number }?, -- só daqui (px) em diante, no sentido da via
	ate: { number }?, -- só até aqui (px)
}

-- Enche as quadras: ao longo de cada via das regras, dos dois lados, põe prédios de
-- fachada colados um no outro (larguras de `frentes`, em rodízio), onde couberem: sem
-- invadir via, trilho ou estação, sem água, sem desnível grande e sem encostar em nenhum
-- lote que já existe (nem nas áreas). Devolve os lotes novos, numerados a partir de `inicio`.
function Lotes.preencher(
	rede: Ruas.Rede,
	chao: Ruas.Chao,
	existentes: { Lote },
	regras: { Regra },
	inicio: number?,
	mundo: Mundo?,
	contexto: Contexto?
): { Lote }
	local ctx = contexto or Lotes.contexto(rede)
	local paraMundo = mundo or mundoPadrao
	local todos = table.clone(existentes)
	local novos: { Lote } = {}
	local limites: { [Lote]: { number } } = {} -- fundo e largura máximos de cada fachada
	local n = inicio or 1
	local function cabe(lote: Lote): boolean
		local naAgua, desnivel = chaoDoLote(lote, chao)
		if naAgua or desnivel > Lotes.DESNIVEL then
			return false
		end
		for _, entra in invasoes(lote, ctx) do
			if entra > 0 then
				return false
			end
		end
		for _, outro in todos do
			if perto(lote, outro) and Lotes.sobrepoem(lote, outro) then
				return false
			end
		end
		return true
	end
	for _, r in regras do
		local via = viaPorNome(rede, r.via)
		if not via then
			continue
		end
		local lados = { 1, -1 }
		if r.lado then
			local lx, lz = paraMundo(r.lado[1], r.lado[2])
			lados = { ladoDe(via, Lotes.projetar(via, lx, lz), lx, lz) }
		end
		local comeco, final = 0, via.comprimento
		if r.desde then
			comeco = Lotes.projetar(via, paraMundo(r.desde[1], r.desde[2]))
		end
		if r.ate then
			final = Lotes.projetar(via, paraMundo(r.ate[1], r.ate[2]))
		end
		for _, lado in lados do
			local s, k = comeco, 0
			local fundoMin = r.fundoMin or Lotes.FUNDO_MINIMO
			while s + Lotes.FRENTE_MINIMA <= final do
				-- a largura da vez; se não couber (esquina, curva), tenta mais estreito. Para
				-- cada largura, o fundo mais comprido que couber (enche a quadra até o meio).
				local achado: Lote? = nil
				local w = r.frentes[(k % #r.frentes) + 1]
				while w >= Lotes.FRENTE_MINIMA and not achado do
					if s + w <= final then
						local f = r.fundo
						while f >= fundoMin do
							local lote = novoLote({
								tipo = "fachada",
								distrito = r.distrito,
								historia = r.historia,
								nota = r.nota,
								frente = w,
								fundo = f,
							}, `fachada-{n}`, `Fachada {n}`, Lotes.naVia(via, s + w / 2, lado, f, chao), via.nome)
							if cabe(lote) then
								achado = lote
								break
							end
							f -= 10
						end
					end
					w -= 8
				end
				if achado then
					table.insert(todos, achado)
					table.insert(novos, achado)
					limites[achado] = { r.fundoMax or Lotes.FUNDO_MAXIMO, r.larguraMax or Lotes.LARGURA_MAXIMA }
					n += 1
					k += 1
					s += achado.largura
				else
					s += Lotes.PASSO_FACHADA
				end
			end
		end
	end
	-- Enche o miolo das quadras: as fachadas crescem para os fundos, todas juntas (10 studs
	-- por rodada), até encostarem umas nas outras, num lote da lista, numa rua ou no limite.
	local parouFundo: { [Lote]: boolean } = {}
	local cresceu = true
	while cresceu do
		cresceu = false
		for idx, lote in novos do
			if parouFundo[lote] or lote.fundo + Lotes.PASSO_FUNDO > limites[lote][1] then
				continue
			end
			local f = lote.fundo + Lotes.PASSO_FUNDO
			local maior = table.clone(lote)
			maior.fundo = f
			maior.cf = lote.cf * CFrame.new(0, 0, Lotes.PASSO_FUNDO / 2) -- a frente fica; cresce para trás (+Z)
			-- confere contra todos menos ele mesmo
			local antes = table.find(todos, lote)
			if antes then
				table.remove(todos, antes)
			end
			if cabe(maior) then
				novos[idx] = maior
				limites[maior] = limites[lote]
				table.insert(todos, maior)
				cresceu = true
			else
				parouFundo[lote] = true
				table.insert(todos, lote)
			end
		end
	end
	-- Fecha as frestas entre vizinhos: cada fachada alarga para os lados (4 studs por vez,
	-- um lado de cada vez) até encostar em alguém ou chegar a LARGURA_MAXIMA.
	local parado: { [Lote]: { [number]: boolean } } = {}
	cresceu = true
	while cresceu do
		cresceu = false
		for idx, lote in novos do
			for _, lado in { 1, -1 } do
				local trava = parado[lote]
				if (trava and trava[lado]) or lote.largura + Lotes.PASSO_LADO > limites[lote][2] then
					continue
				end
				local maior = table.clone(lote)
				maior.largura = lote.largura + Lotes.PASSO_LADO
				maior.cf = lote.cf * CFrame.new(lado * Lotes.PASSO_LADO / 2, 0, 0)
				local antes = table.find(todos, lote)
				if antes then
					table.remove(todos, antes)
				end
				if cabe(maior) then
					novos[idx] = maior
					parado[maior] = trava
					limites[maior] = limites[lote]
					table.insert(todos, maior)
					lote = maior
					cresceu = true
				else
					table.insert(todos, lote)
					trava = trava or {}
					trava[lado] = true
					parado[lote] = trava
				end
			end
		end
	end
	return novos
end

-- Os lotes da lista e as fachadas que enchem as quadras em volta deles.
function Lotes.completo(rede: Ruas.Rede, chao: Ruas.Chao): ({ Lote }, { string })
	local ctx = Lotes.contexto(rede)
	local lotes, problemas = Lotes.calcular(rede, chao)
	for _, f in Lotes.preencher(rede, chao, lotes, Lista.PREENCHER, 1, nil, ctx) do
		table.insert(lotes, f)
	end
	return lotes, problemas
end

function Lotes.resumo(rel: Relatorio): string
	local linhas = { string.format("[Lotes] %d lotes: %d erros, %d avisos", rel.total, #rel.erros, #rel.avisos) }
	for _, e in rel.erros do
		table.insert(linhas, "  ERRO  " .. e)
	end
	for _, a in rel.avisos do
		table.insert(linhas, "  aviso " .. a)
	end
	return table.concat(linhas, "\n")
end

-- Peça de um lote: uma placa fina e meio transparente no chão, com o nome em cima e uma
-- faixa branca na borda da frente.
local function criarPeca(lote: Lote, pai: Instance): Part
	local p = Instance.new("Part")
	p.Name = lote.id
	p.Size = Vector3.new(lote.largura, Lotes.ESPESSURA, lote.fundo)
	p.CFrame = lote.cf * CFrame.new(0, Lotes.ESPESSURA / 2 + 0.1, 0)
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	-- fachadas em cinza; as construções da lista na cor do distrito
	p.Color = if lote.tipo == "fachada"
		then Style.World.cinzaClaro
		else Lotes.CORES[lote.distrito] or Style.World.branco
	p.Transparency = if lote.area then 0.75 elseif lote.tipo == "fachada" then 0.5 else 0.3
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute("id", lote.id)
	p:SetAttribute("nome", lote.nome)
	p:SetAttribute("tipo", lote.tipo)
	p:SetAttribute("distrito", lote.distrito)
	p:SetAttribute("historia", lote.historia)
	p:SetAttribute("pino", lote.pino)
	p:SetAttribute("nota", lote.nota)
	p:SetAttribute("area", lote.area)
	p:SetAttribute("agua", lote.agua)
	p:SetAttribute("via", lote.via)
	CollectionService:AddTag(p, Lotes.TAG)

	local gui = Instance.new("SurfaceGui")
	gui.Name = "Rotulo"
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 6
	gui.LightInfluence = 0
	gui.Parent = p
	local frente = Instance.new("Frame")
	frente.Name = "Frente"
	frente.BorderSizePixel = 0
	frente.BackgroundColor3 = Color3.new(1, 1, 1)
	-- no rótulo de cima (Top), a borda direita do SurfaceGui é a frente da peça (-Z)
	frente.Size = UDim2.new(0, 12, 1, 0)
	frente.Position = UDim2.new(1, -12, 0, 0)
	frente.Parent = gui
	local texto = Instance.new("TextLabel")
	texto.Name = "Nome"
	texto.BackgroundTransparency = 1
	texto.Size = UDim2.fromScale(0.9, 0.5)
	texto.Position = UDim2.fromScale(0.05, 0.25)
	texto.TextScaled = true
	texto.FontFace = Style.FontBold
	texto.TextColor3 = Color3.new(1, 1, 1)
	texto.TextStrokeTransparency = 0
	texto.Text = if lote.pino then `{lote.nome} ({lote.pino})` else lote.nome
	texto.Parent = gui

	p.Parent = pai
	return p
end

-- Lê os lotes que estão no lugar (com as mudanças feitas à mão).
function Lotes.ler(pasta: Instance?): { Lote }
	local raiz = pasta or workspace:FindFirstChild(Lotes.PASTA)
	local lista: { Lote } = {}
	if not raiz then
		return lista
	end
	for _, p in raiz:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("id") then
			table.insert(
				lista,
				{
					id = p:GetAttribute("id"),
					nome = p:GetAttribute("nome") or p.Name,
					tipo = p:GetAttribute("tipo") or "",
					distrito = p:GetAttribute("distrito") or "",
					historia = p:GetAttribute("historia") or "",
					pino = p:GetAttribute("pino"),
					nota = p:GetAttribute("nota"),
					area = p:GetAttribute("area") == true,
					agua = p:GetAttribute("agua") == true,
					via = p:GetAttribute("via"),
					cf = p.CFrame * CFrame.new(0, -p.Size.Y / 2, 0),
					largura = p.Size.X,
					fundo = p.Size.Z,
				} :: Lote
			)
		end
	end
	table.sort(lista, function(a, b)
		return a.id < b.id
	end)
	return lista
end

export type Opcoes = { refazer: boolean?, pasta: Instance? }

local function pastaDe(pai: Instance, nome: string): Instance
	local f = pai:FindFirstChild(nome)
	if not f then
		f = Instance.new("Folder")
		f.Name = nome
		f.Parent = pai
	end
	return f :: Instance
end

-- Cria em Workspace.Lotes os lotes da lista que faltam e enche as quadras com fachadas
-- onde ainda há espaço. Os lotes que já existem (mesmo id, inclusive fachadas) ficam onde
-- estão; com refazer = true, apaga todos e faz de novo. Depois confere tudo no Output.
function Lotes.gerar(opcoes: Opcoes?): Relatorio
	local opts = opcoes or {}
	local inicio = os.clock()
	local chao = Ruas.chaoDaIlha()
	local rede = Ruas.montar(chao)
	local ctx = Lotes.contexto(rede)
	local lotes, problemas = Lotes.calcular(rede, chao)
	for _, p in problemas do
		warn("[Lotes] " .. p)
	end
	local pasta = opts.pasta or pastaDe(workspace, Lotes.PASTA)
	if opts.refazer then
		pasta:ClearAllChildren()
	end
	local existentes: { [string]: boolean } = {}
	for _, l in Lotes.ler(pasta) do
		existentes[l.id] = true
	end
	local criados, mantidos = 0, 0
	for _, lote in lotes do
		if existentes[lote.id] then
			mantidos += 1
			continue
		end
		criarPeca(lote, pastaDe(pasta, lote.distrito))
		criados += 1
	end
	-- fachadas: em volta de tudo o que já está no lugar, numeradas depois da última
	local noLugar = Lotes.ler(pasta)
	local ultima = 0
	for _, l in noLugar do
		local n = tonumber(string.match(l.id, "^fachada%-(%d+)$"))
		if n then
			ultima = math.max(ultima, n)
		end
	end
	local fachadas = Lotes.preencher(rede, chao, noLugar, Lista.PREENCHER, ultima + 1, nil, ctx)
	local pastaFachadas = pastaDe(pasta, "Fachadas")
	for _, f in fachadas do
		criarPeca(f, pastaDe(pastaFachadas, f.distrito))
	end
	print(
		string.format(
			"[Lotes] %d criados, %d fachadas novas, %d mantidos onde estavam (%.1f s)",
			criados,
			#fachadas,
			mantidos,
			os.clock() - inicio
		)
	)
	local rel = Lotes.verificar(Lotes.ler(pasta), rede, chao, ctx)
	print(Lotes.resumo(rel))
	return rel
end

-- Esconde (ou mostra) a placa de um lote, para não atravessar o prédio construído nele. A
-- peça continua no lugar: posição, tamanho e atributos valem do mesmo jeito.
function Lotes.esconder(id: string, sim: boolean, pasta: Instance?)
	local raiz = pasta or workspace:FindFirstChild(Lotes.PASTA)
	if not raiz then
		return
	end
	for _, p in raiz:GetDescendants() do
		if p:IsA("BasePart") and p:GetAttribute("id") == id then
			p.Transparency = if sim
				then 1
				elseif p:GetAttribute("area") then 0.75
				elseif p:GetAttribute("tipo") == "fachada" then 0.5
				else 0.3
			local rotulo = p:FindFirstChild("Rotulo")
			if rotulo and rotulo:IsA("SurfaceGui") then
				rotulo.Enabled = not sim
			end
		end
	end
end

-- Confere os lotes como estão no lugar (com as mudanças feitas à mão).
function Lotes.conferir(pasta: Instance?): Relatorio
	local chao = Ruas.chaoDaIlha()
	local rel = Lotes.verificar(Lotes.ler(pasta), Ruas.montar(chao), chao)
	print(Lotes.resumo(rel))
	return rel
end

return Lotes
