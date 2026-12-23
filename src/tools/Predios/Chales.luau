--!strict
-- As 5 Casas da Encosta (VOX-30), na Estrada da Montanha: casas de montanha de madeira e
-- pedra, cada uma diferente, com a varanda sobre estacas virada para a cidade e o mar. Junta a
-- ficha (ChalesFichas) com o terreno (Lotes/EstradaDaMontanha), como Mansoes faz na Rua das
-- Mansões.
--
-- Cada uma: ponto `casa` na porta (classe media, 2 vagas), 2 pontos `garagem` e 1 `cozinha`.

local Andar = require(script.Parent.Andar)
local Casa = require(script.Parent.MansaoCasa)
local EstradaDaMontanha = require(script.Parent.Parent.Lotes.EstradaDaMontanha)
local Fichas = require(script.Parent.ChalesFichas)
local Kit = require(script.Parent.Kit)
local Mansoes = require(script.Parent.Mansoes)
local Parcela = require(script.Parent.Parent.Lotes.Parcela)
local Quintal = require(script.Parent.ChaleQuintal)
local Ruas = require(script.Parent.Parent.Ruas)

local Chales = {}

Chales.FICHAS = Fichas.LISTA

export type Contexto = {
	chao: Ruas.Chao,
	vias: { Ruas.Via },
	via: Ruas.Via,
	trilho: { any },
	parcelas: { [string]: Parcela.Parcela },
}

local guardado: Contexto? = nil

function Chales.contexto(): Contexto
	if guardado then
		return guardado
	end
	local rede = Mansoes.contexto()
	local via: Ruas.Via? = nil
	for _, v in rede.vias do
		if v.nome == EstradaDaMontanha.VIA then
			via = v
		end
	end
	assert(via, "a Estrada da Montanha sumiu do traçado")
	local parcelas = {}
	for _, t in EstradaDaMontanha.TERRENOS do
		parcelas[t.id] = Parcela.doTerreno(via, t)
	end
	local ctx: Contexto = { chao = rede.chao, vias = rede.vias, via = via, trilho = rede.trilho, parcelas = parcelas }
	guardado = ctx
	return ctx
end

-- As áreas do chão ocupadas pela casa, em coordenadas da parcela.
function Chales.areas(id: string): { { number } }
	local lista = {}
	for _, v in Fichas.LISTA[id].casa.volumes do
		if (v.y or 0) == 0 then
			table.insert(lista, { v.x[1] - 0.5, v.x[2] + 0.5, v.z[1] - 0.5, v.z[2] + 0.5 })
		end
	end
	return lista
end

local function piso(id: string): number
	return Chales.contexto().parcelas[id].cf.Position.Y + Fichas.LISTA[id].quintal.sobe
end

-- O morro (sem a casa) em coordenadas da parcela, contado do piso da casa.
local function morro(id: string): Quintal.Morro
	local ctx = Chales.contexto()
	local cf, y = ctx.parcelas[id].cf, piso(id)
	return function(x: number, z: number): number
		local w = cf * Vector3.new(x, 0, z)
		return ctx.chao.altura(w.X, w.Z) - y
	end
end

-- Altura do chão em (x, z) do mundo, já com os terrenos das casas.
function Chales.solo(x: number, z: number): number
	local ctx = Chales.contexto()
	for id, p in ctx.parcelas do
		local l = p.cf:PointToObjectSpace(Vector3.new(x, 0, z))
		if Parcela.dentro(p, l.X, l.Z) >= -0.5 then
			return piso(id) + Quintal.solo(p, Fichas.LISTA[id].quintal, morro(id))(l.X, l.Z)
		end
	end
	return ctx.chao.altura(x, z)
end

function Chales.construir(id: string, modelo: Model, cf: CFrame)
	local p = Chales.contexto().parcelas[id]
	local ficha = Fichas.LISTA[id]
	local numero = tonumber(string.match(id, "%d+$")) or 1
	-- `cf` é o meio do lote; a obra usa a beira da estrada como origem
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -(p.z0 + p.z1) / 2))
	Casa.construir(o:grupo("Casa"), ficha.casa)
	Quintal.construir(o:grupo("Terreno"), p, ficha.quintal, Chales.areas(id), morro(id), numero)
	for _, q in modelo:GetDescendants() do
		if q:GetAttribute("tipo") == "casa" then
			q:SetAttribute("vagas", Casa.vagas(ficha.casa))
		end
	end
end

local function planta(id: string): { [string]: any }
	local p = Chales.contexto().parcelas[id]
	local zc = (p.z0 + p.z1) / 2
	local chao = Quintal.terreno(p, Fichas.LISTA[id].quintal, Chales.areas(id), morro(id))
	local x0 = math.min(p.esq[1][1], p.esq[2][1]) - 4
	local x1 = math.max(p.dir[1][1], p.dir[2][1]) + 4
	local z1 = math.max(p.esq[2][2], p.dir[2][2]) + 4
	return {
		construir = function(modelo: Model, cf: CFrame)
			Chales.construir(id, modelo, cf)
		end,
		semChao = true,
		natural = true,
		altura = piso(id),
		faixa = { -40, 32 },
		alem = { { x0, x1, -4 - zc, z1 - zc } },
		terreno = function(x: number, z: number): (number?, Enum.Material)
			return chao(x, z + zc)
		end,
	}
end

-- As plantas para Predios.PLANTAS, calculadas só quando alguém as usa.
function Chales.plantas(): { [string]: any }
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
function Chales.livres(id: string): { [string]: Vector3 }
	local p = Chales.contexto().parcelas[id]
	local lugares = {}
	for nome, onde in Casa.livres(Fichas.LISTA[id].casa) do
		lugares[nome] = onde - Vector3.new(0, 0, (p.z0 + p.z1) / 2)
	end
	return lugares
end

-- O que não cabe no terreno (para os testes).
function Chales.conferir(id: string): { string }
	return Quintal.conferir(Chales.contexto().parcelas[id], Fichas.LISTA[id].quintal, Chales.areas(id))
end

-- Aonde não se chega a pé saindo da estrada (com a casa já gerada no Workspace).
function Chales.andar(id: string): { string }
	local p = Chales.contexto().parcelas[id]
	local f = Fichas.LISTA[id]
	local alvos = {}
	for nome, onde in Casa.livres(f.casa) do
		alvos[nome] = onde - Vector3.new(0, 3, 0)
	end
	for i, v in f.casa.volumes do
		if v.garagem then
			alvos["garagem_" .. i] = Vector3.new((v.x[1] + v.x[2]) / 2, 0, (v.z[1] + v.z[2]) / 2)
		end
	end
	for i, a in f.quintal.varandas do
		-- na beira de fora, onde se olha a vista
		alvos["varanda_" .. i] = Vector3.new(a[1] + 2.5, 0, a[4] - 1.8)
	end
	return Andar.perdidos(
		p.cf * CFrame.new(0, f.quintal.sobe, 0),
		Vector3.new(f.quintal.caminho.pontos[1][1], Quintal.ASFALTO - f.quintal.sobe, -2),
		alvos,
		{ math.min(p.esq[1][1], p.esq[2][1]), math.max(p.dir[1][1], p.dir[2][1]), -4, 62 }
	)
end

return Chales
