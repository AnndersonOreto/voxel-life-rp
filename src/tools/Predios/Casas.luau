--!strict
-- As casas do Residencial (VOX-30): junta a ficha de cada casa (CasasFichas) com o terreno dela
-- na beira da rua (Lotes/RuasDasCasas) e monta a casa (MansaoCasa) e o quintal (MansaoQuintal,
-- com o campo `bairro`). O bairro é plano: só o chão de dentro do terreno é redesenhado.
--
-- Cada uma: ponto `casa` na porta (casa-1-casa-1 é o id da propriedade, com o número de
-- vagas), um ponto `garagem` por vaga e 1 `cozinha`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Andar = require(script.Parent.Andar)
local Casa = require(script.Parent.MansaoCasa)
local Fichas = require(script.Parent.CasasFichas)
local Kit = require(script.Parent.Kit)
local Mansoes = require(script.Parent.Mansoes)
local Parcela = require(script.Parent.Parent.Lotes.Parcela)
local Quintal = require(script.Parent.MansaoQuintal)
local Ruas = require(script.Parent.Parent.Ruas)
local RuasDasCasas = require(script.Parent.Parent.Lotes.RuasDasCasas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World

local Casas = {}

Casas.FICHAS = Fichas.LISTA
Casas.TOTAL = Fichas.TOTAL

export type Contexto = { vias: { Ruas.Via }, parcelas: { [string]: Parcela.Parcela } }

local guardado: Contexto? = nil

-- As ruas e os terrenos (calculados uma vez só, na primeira casa).
function Casas.contexto(): Contexto
	if guardado then
		return guardado
	end
	local vias = Mansoes.contexto().vias
	local porNome = {}
	for _, v in vias do
		porNome[v.nome] = v
	end
	local parcelas = {}
	for _, t in RuasDasCasas.TERRENOS do
		local via = porNome[t.via]
		assert(via, `a {t.via} sumiu do traçado`)
		parcelas[t.id] = Parcela.doTerreno(via, t)
	end
	local ctx: Contexto = { vias = vias, parcelas = parcelas }
	guardado = ctx
	-- a cerca da divisa é de um vizinho só: o de número menor
	for id, p in parcelas do
		local bairro = Fichas.LISTA[id].quintal.bairro
		if not bairro then
			continue
		end
		local lados = { e = true, d = true }
		for lado, q in { e = p.esq, d = p.dir } do
			local fora = if lado == "e" then -2 else 2
			local w = p.cf * Vector3.new((q[1][1] + q[2][1]) / 2 + fora, 0, (q[1][2] + q[2][2]) / 2)
			for outro, r in parcelas do
				local l = r.cf:PointToObjectSpace(w)
				if outro ~= id and Parcela.dentro(r, l.X, l.Z) > 0 then
					lados[lado] = (tonumber(string.match(id, "%d+")) or 0) < (tonumber(string.match(outro, "%d+")) or 0)
				end
			end
		end
		bairro.lados = lados
	end
	return ctx
end

-- As áreas do chão ocupadas pela casa, em coordenadas da parcela.
function Casas.areas(id: string): { { number } }
	local lista = {}
	for _, v in Fichas.LISTA[id].casa.volumes do
		if (v.y or 0) == 0 then
			table.insert(lista, { v.x[1] - 0.5, v.x[2] + 0.5, v.z[1] - 0.5, v.z[2] + 0.5 })
		end
	end
	return lista
end

-- Quinas brancas nos cantos de fora da casa, como nas casas de madeira.
local function quinas(o: Kit.Obra, ficha: Casa.Ficha)
	local g = o:grupo("Quinas")
	for i, v in ficha.volumes do
		if v.aberto then
			continue
		end
		local y0 = v.y or 0
		local y1 = y0 + (v.h or Casa.ANDAR) - 1
		for sx = 1, 2 do
			for sz = 1, 2 do
				local x, z = v.x[sx], v.z[sz]
				local livre = true
				for k, w in ficha.volumes do
					local a, b = w.y or 0, (w.y or 0) + (w.h or Casa.ANDAR)
					if k ~= i and not w.aberto and a < y1 and b > y0 + 0.1 then
						local dentroX = x >= w.x[1] - 0.05 and x <= w.x[2] + 0.05
						livre = livre and not (dentroX and z >= w.z[1] - 0.05 and z <= w.z[2] + 0.05)
					end
				end
				if livre then
					local a = if sx == 1 then x - 0.6 else x - 0.4
					local b = if sz == 1 then z - 0.6 else z - 0.4
					g:enfeite("Quina", a, a + 1, y0, y1, b, b + 1, World.quartzo)
				end
			end
		end
	end
end

function Casas.construir(id: string, modelo: Model, cf: CFrame)
	local p = Casas.contexto().parcelas[id]
	local ficha = Fichas.LISTA[id]
	local numero = tonumber(string.match(id, "%d+$")) or 1
	-- `cf` é o meio do lote; a obra usa a beira da calçada como origem
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -(p.z0 + p.z1) / 2))
	local g = o:grupo("Casa")
	Casa.construir(g, ficha.casa)
	if ficha.planta ~= "moderna" then
		quinas(g, ficha.casa)
	end
	Quintal.construir(o:grupo("Terreno"), p, ficha.quintal, Casas.areas(id), numero)
	for _, q in modelo:GetDescendants() do
		if q:GetAttribute("tipo") == "casa" then
			q:SetAttribute("vagas", Casa.vagas(ficha.casa))
		end
	end
end

local function planta(id: string): { [string]: any }
	local p = Casas.contexto().parcelas[id]
	local f = Fichas.LISTA[id].quintal
	local zc = (p.z0 + p.z1) / 2
	local chao = Quintal.terreno(p, f, Casas.areas(id))
	return {
		construir = function(modelo: Model, cf: CFrame)
			Casas.construir(id, modelo, cf)
		end,
		semChao = true,
		natural = true,
		altura = p.cf.Position.Y + f.sobe,
		faixa = { -16, 12 },
		alem = {
			{
				math.min(p.esq[1][1], p.esq[2][1]) - 1,
				math.max(p.dir[1][1], p.dir[2][1]) + 1,
				-6 - zc,
				math.max(p.esq[2][2], p.dir[2][2]) + 1 - zc,
			},
		},
		terreno = function(x: number, z: number): (number?, Enum.Material)
			return chao(x, z + zc)
		end,
	}
end

-- As plantas para Predios.PLANTAS, calculadas só quando alguém as usa.
function Casas.plantas(): { [string]: any }
	local plantas = {}
	for id in Fichas.LISTA do
		local pronta: { [string]: any }? = nil
		plantas[id] = setmetatable({}, {
			__index = function(_, campo: string): any
				local q = pronta or planta(id)
				pronta = q
				return q[campo]
			end,
		})
	end
	return plantas
end

-- Uma pessoa precisa caber nestes lugares (para os testes), em coordenadas do lote.
function Casas.livres(id: string): { [string]: Vector3 }
	local p = Casas.contexto().parcelas[id]
	local lugares = {}
	for nome, onde in Casa.livres(Fichas.LISTA[id].casa) do
		lugares[nome] = onde - Vector3.new(0, 0, (p.z0 + p.z1) / 2)
	end
	return lugares
end

-- O que não cabe no terreno (para os testes).
function Casas.conferir(id: string): { string }
	return Quintal.conferir(Casas.contexto().parcelas[id], Fichas.LISTA[id].quintal, Casas.areas(id))
end

-- Aonde não se chega a pé saindo da calçada (com a casa já gerada no Workspace).
function Casas.andar(id: string): { string }
	local p = Casas.contexto().parcelas[id]
	local f = Fichas.LISTA[id]
	local alvos = {}
	for nome, onde in Casa.livres(f.casa) do
		alvos[nome] = onde - Vector3.new(0, 3, 0)
	end
	for i, v in f.casa.volumes do
		if v.garagem then
			alvos["garagem_" .. i] = Vector3.new((v.x[1] + v.x[2]) / 2, v.y or 0, (v.z[1] + v.z[2]) / 2)
		end
	end
	for i, a in f.quintal.pisos or {} do
		-- fora do meio, onde a porta dos fundos pode estar aberta
		alvos["patio_" .. i] = Vector3.new(a[1] * 0.75 + a[2] * 0.25, 0, a[4] - 1.6)
	end
	local x0, x1 = math.min(p.esq[1][1], p.esq[2][1]), math.max(p.dir[1][1], p.dir[2][1])
	return Andar.perdidos(
		p.cf * CFrame.new(0, f.quintal.sobe, 0),
		Vector3.new(f.quintal.portao, 0.2 - f.quintal.sobe, 0),
		alvos,
		{ x0, x1, 0, math.max(p.esq[2][2], p.dir[2][2]) }
	)
end

return Casas
