--!strict
-- As casas da Rua das Mansões (VOX-30): junta a ficha de cada casa (MansoesFichas) com o
-- terreno dela na beira da rua (Lotes/Parcela) e monta casa (MansaoCasa) e quintal
-- (MansaoQuintal). Nenhuma casa repete a outra; a maior fica no fim da rua.
--
-- Cada uma: ponto `casa` na porta (o id dele, mansao-1-casa-1, é o da propriedade, com o
-- número de vagas), um ponto `garagem` por vaga e 1 `cozinha`.

local Andar = require(script.Parent.Andar)
local Casa = require(script.Parent.MansaoCasa)
local Fichas = require(script.Parent.MansoesFichas)
local Kit = require(script.Parent.Kit)
local Parcela = require(script.Parent.Parent.Lotes.Parcela)
local Quintal = require(script.Parent.MansaoQuintal)
local RuaDasMansoes = require(script.Parent.Parent.Lotes.RuaDasMansoes)
local Ruas = require(script.Parent.Parent.Ruas)

local Mansoes = {}

Mansoes.FICHAS = Fichas.LISTA
Mansoes.BARRANCO = 44 -- até onde o morro em volta é acertado com o terreno
Mansoes.INCLINA = 0.9

export type Contexto = {
	chao: Ruas.Chao,
	vias: { Ruas.Via },
	via: Ruas.Via,
	trilho: { any },
	parcelas: { [string]: Parcela.Parcela },
}

local guardado: Contexto? = nil

-- A rua e os terrenos (calculados uma vez só, na primeira casa).
function Mansoes.contexto(): Contexto
	if guardado then
		return guardado
	end
	local chao = Ruas.chaoDaIlha()
	local rede = Ruas.montar(chao)
	local via: Ruas.Via? = nil
	for _, v in rede.vias do
		if v.nome == RuaDasMansoes.VIA then
			via = v
		end
	end
	assert(via, "a Rua das Mansões sumiu do traçado")
	local parcelas = {}
	for _, t in RuaDasMansoes.TERRENOS do
		parcelas[t.id] = Parcela.doTerreno(via, t)
	end
	local ctx: Contexto = {
		chao = chao,
		vias = rede.vias,
		via = via,
		trilho = if rede.trem then rede.trem.am else {},
		parcelas = parcelas,
	}
	guardado = ctx
	return ctx
end

-- As áreas do chão ocupadas pela casa, em coordenadas da parcela.
function Mansoes.areas(id: string): { { number } }
	local lista = {}
	for _, v in Fichas.LISTA[id].casa.volumes do
		if (v.y or 0) == 0 then
			table.insert(lista, { v.x[1] - 0.5, v.x[2] + 0.5, v.z[1] - 0.5, v.z[2] + 0.5 })
		end
	end
	return lista
end

function Mansoes.perto(am: { any }, x: number, z: number, longe: number): boolean
	for i = 1, #am, 2 do
		local a = am[i]
		if (a.x - x) ^ 2 + (a.z - z) ^ 2 < longe * longe then
			return true
		end
	end
	return false
end

-- O chão do terreno e o barranco em volta dele, para o morro não subir por cima do muro nem
-- cair a pique atrás da casa.
local function terreno(id: string, zc: number, piso: number): (number, number) -> (number?, Enum.Material)
	local ctx = Mansoes.contexto()
	local p = ctx.parcelas[id]
	local f = Fichas.LISTA[id].quintal
	local dentro = Quintal.terreno(p, f, Mansoes.areas(id))
	return function(x: number, zl: number): (number?, Enum.Material)
		local z = zl + zc
		local d = Parcela.dentro(p, x, z)
		if d >= -0.5 then
			return dentro(x, z)
		end
		if d < -Mansoes.BARRANCO or z < Parcela.frente(p, x) then
			return nil, Enum.Material.Grass
		end
		local w = p.cf * Vector3.new(x, 0, z)
		local natural = ctx.chao.altura(w.X, w.Z) + Ruas.SUPERFICIE - piso
		local n = if f.nivel and z > f.nivel.z then f.nivel.y else 0
		local h = math.clamp(natural, n - 1 + d * Mansoes.INCLINA, n + 2 - d * Mansoes.INCLINA)
		if math.abs(h - natural) < 0.3 then
			return nil, Enum.Material.Grass
		end
		for outro, q in ctx.parcelas do
			if outro ~= id then
				local r = q.cf:PointToObjectSpace(w)
				if Parcela.dentro(q, r.X, r.Z) > -1 then
					return nil, Enum.Material.Grass
				end
			end
		end
		if Mansoes.perto(ctx.via.am, w.X, w.Z, ctx.via.total / 2 + 12) or Mansoes.perto(ctx.trilho, w.X, w.Z, 20) then
			return nil, Enum.Material.Grass
		end
		return h, Enum.Material.Grass
	end
end

-- Altura do chão em (x, z) do mundo, já com os terrenos das casas e os barrancos em volta.
local chaos: { [string]: (number, number) -> (number?, Enum.Material) } = {}
function Mansoes.solo(x: number, z: number): number
	local ctx = Mansoes.contexto()
	for id, p in ctx.parcelas do
		local l = p.cf:PointToObjectSpace(Vector3.new(x, 0, z))
		if Parcela.dentro(p, l.X, l.Z) > -Mansoes.BARRANCO then
			local piso = p.cf.Position.Y + Fichas.LISTA[id].quintal.sobe
			local f = chaos[id] or terreno(id, 0, piso)
			chaos[id] = f
			local h = f(l.X, l.Z)
			if h then
				return piso + h
			end
		end
	end
	return ctx.chao.altura(x, z) -- já é a altura que se vê (chaoDaIlha soma Ruas.SUPERFICIE)
end

function Mansoes.construir(id: string, modelo: Model, cf: CFrame)
	local p = Mansoes.contexto().parcelas[id]
	local ficha = Fichas.LISTA[id]
	local numero = tonumber(string.match(id, "%d+$")) or 1
	-- `cf` é o meio do lote; a obra usa a beira da calçada como origem
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -(p.z0 + p.z1) / 2))
	Casa.construir(o:grupo("Casa"), ficha.casa)
	Quintal.construir(o:grupo("Terreno"), p, ficha.quintal, Mansoes.areas(id), numero)
	for _, q in modelo:GetDescendants() do
		if q:GetAttribute("tipo") == "casa" then
			q:SetAttribute("vagas", Casa.vagas(ficha.casa))
		end
	end
end

local function planta(id: string): { [string]: any }
	local p = Mansoes.contexto().parcelas[id]
	local f = Fichas.LISTA[id].quintal
	local zc = (p.z0 + p.z1) / 2
	local piso = p.cf.Position.Y + f.sobe
	local function noLote(caixas: { { number } }): { { number } }
		local lista = {}
		for _, c in caixas do
			table.insert(lista, { c[1], c[2], c[3], c[4], c[5] - zc, c[6] - zc })
		end
		return lista
	end
	local buracos, agua = Quintal.cavar(f)
	local b = Mansoes.BARRANCO
	local x0 = math.min(p.esq[1][1], p.esq[2][1]) - b
	local x1 = math.max(p.dir[1][1], p.dir[2][1]) + b
	local z1 = math.max(p.esq[2][2], p.dir[2][2]) + b
	return {
		construir = function(modelo: Model, cf: CFrame)
			Mansoes.construir(id, modelo, cf)
		end,
		semChao = true,
		natural = true,
		altura = piso,
		faixa = { -52, 60 },
		subsolo = noLote(buracos),
		agua = noLote(agua),
		alem = { { x0, x1, -14 - zc, z1 - zc } },
		terreno = terreno(id, zc, piso),
	}
end

-- As plantas para Predios.PLANTAS. Cada uma só é calculada quando alguém a usa: os terrenos
-- dependem do traçado da rua.
function Mansoes.plantas(): { [string]: any }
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
function Mansoes.livres(id: string): { [string]: Vector3 }
	local p = Mansoes.contexto().parcelas[id]
	local lugares = {}
	for nome, onde in Casa.livres(Fichas.LISTA[id].casa) do
		lugares[nome] = onde - Vector3.new(0, 0, (p.z0 + p.z1) / 2)
	end
	return lugares
end

-- O que não cabe no terreno (para os testes).
function Mansoes.conferir(id: string): { string }
	return Quintal.conferir(Mansoes.contexto().parcelas[id], Fichas.LISTA[id].quintal, Mansoes.areas(id))
end

-- Aonde não se chega a pé saindo da calçada (com a casa já gerada no Workspace).
function Mansoes.andar(id: string): { string }
	local p = Mansoes.contexto().parcelas[id]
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
	local q = f.quintal.piscina
	if q then
		local n = f.quintal.nivel
		alvos.piscina = Vector3.new(q.x, if n and q.z > n.z then n.y else 0, q.deck[3] + 1)
	end
	local x0, x1 = math.min(p.esq[1][1], p.esq[2][1]), math.max(p.dir[1][1], p.dir[2][1])
	return Andar.perdidos(
		p.cf * CFrame.new(0, f.quintal.sobe, 0),
		Vector3.new(f.quintal.portao, 0.2 - f.quintal.sobe, 0),
		alvos,
		{ x0, x1, 0, math.max(p.esq[2][2], p.dir[2][2]) }
	)
end

return Mansoes
