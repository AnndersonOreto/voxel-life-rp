--!strict
-- A mata da Estrada da Montanha (VOX-30): pinheiros, pedras e capim dos dois lados da subida,
-- nos vãos entre as Casas da Encosta e no barranco, e o mirante de madeira no fim da estrada.
-- Na encosta debaixo das varandas as árvores são escolhidas para não tapar a vista. Sem texto.
--
-- Tudo em coordenadas do mundo: o chão vem de Chales.solo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Altura = require(script.Parent.Parent.Ilha.Altura)
local C = require(script.Parent.PracaPecas)
local Chales = require(script.Parent.Chales)
local Geometria = require(script.Parent.Parent.Ruas.Geometria)
local J = require(script.Parent.MansaoJardim)
local Kit = require(script.Parent.Kit)
local Lista = require(script.Parent.Parent.Lotes.Lista)
local M = require(script.Parent.HotelMoveis)
local Mansoes = require(script.Parent.Mansoes)
local MataPecas = require(script.Parent.MataPecas)
local Moveis = require(script.Parent.Moveis)
local Parcela = require(script.Parent.Parent.Lotes.Parcela)
local Planta = require(script.Parent.Parent.Ilha.Planta)
local Quintal = require(script.Parent.ChaleQuintal)
local Ruas = require(script.Parent.Parent.Ruas)
local SerraDaIlha = require(script.Parent.Parent.Ilha.Serra)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World

local Mata = {}

-- Trechos da estrada: s0, s1, lado (-1: vale; 1: morro), de quanto a quanto do eixo.
Mata.TRECHOS = {
	{ 40, 328, 1, 21, 78 },
	{ 70, 328, -1, 21, 92 },
	{ 328, 706, 1, 21, 74 },
	{ 328, 706, -1, 21, 108 },
}
Mata.LIMITE = -748 -- z do mundo: daqui para o sul é a mata da Estação Centro
Mata.VISTA = 3 -- as copas debaixo das varandas ficam este tanto abaixo do piso

local function sobre(via: Ruas.Via, s: number, longe: number): (Vector3, Vector3)
	local p = Ruas.pontoEm(via.am, via.ys, s)
	local a = Ruas.pontoEm(via.am, via.ys, math.max(s - 3, 0))
	local b = Ruas.pontoEm(via.am, via.ys, math.min(s + 3, via.comprimento))
	local nx, nz = Geometria.normal(b.X - a.X, b.Z - a.Z)
	local n = Vector3.new(nx, 0, nz)
	return p + n * longe, n
end

-- Rochedo: blocos de pedra meio enterrados.
local function rochedo(o: Kit.Obra, s: Random, r: number)
	for i = 1, s:NextInteger(2, 3) do
		local a, h, b = r * s:NextNumber(0.6, 1), r * s:NextNumber(0.5, 1), r * s:NextNumber(0.6, 1)
		local x, z = if i == 1 then 0 else s:NextNumber(-r, r), if i == 1 then 0 else s:NextNumber(-r, r)
		o:em(
			CFrame.new(x, 0, z)
				* CFrame.Angles(s:NextNumber(-0.25, 0.25), s:NextNumber(0, 6), s:NextNumber(-0.25, 0.25))
		):caixa(
			"Rochedo",
			-a,
			a,
			-r,
			h / i,
			-b,
			b,
			World.pedra:Lerp(World.cinzaClaro, s:NextNumber(0, 0.35)),
			Enum.Material.Rock
		)
	end
end

-- Mirante no fim da estrada, ao lado do balão, do lado do vale.
Mata.MIRANTE = { -13, 13, 27, 66 } -- x0, x1, z0, z1 a partir do meio do balão (z para o vale)

local function mirante(via: Ruas.Via): (CFrame, { { number } })
	local fim = Ruas.pontoEm(via.am, via.ys, via.comprimento)
	local _, n = sobre(via, via.comprimento - 4, 0)
	local base = CFrame.lookAt(fim, fim + n) + Vector3.yAxis * 0.62
	local a = Mata.MIRANTE
	-- a ponta é mais larga que a passarela
	return base, { { -5, 5, a[3], a[4] - 15 }, { a[1], a[2], a[4] - 15, a[4] } }
end

function Mata.construir(modelo: Model, _cf: CFrame)
	local ctx = Chales.contexto()
	local mansoes = Mansoes.contexto()
	local via = ctx.via
	local o = Kit.nova(modelo, CFrame.identity)
	local s = Random.new(4107)
	local base, areas = mirante(via)

	local function dentroDoMirante(p: Vector3, r: number): boolean
		local l = base:PointToObjectSpace(p)
		for _, a in areas do
			if l.X > a[1] - r and l.X < a[2] + r and l.Z > a[3] - r and l.Z < a[4] + r then
				return true
			end
		end
		return false
	end
	-- o piso da casa ou do mirante de onde se olha por cima de `p`
	local function vista(p: Vector3): number?
		for id, q in ctx.parcelas do
			local l = q.cf:PointToObjectSpace(p)
			if l.X > q.esq[2][1] - 4 and l.X < q.dir[2][1] + 4 and l.Z > 40 then
				return q.cf.Position.Y + Chales.FICHAS[id].quintal.sobe
			end
		end
		local l = base:PointToObjectSpace(p)
		if math.abs(l.X) < 26 and l.Z > 30 then
			return base.Position.Y
		end
		return nil
	end
	local function livre(p: Vector3, r: number): boolean
		local _, _, daTrilha = SerraDaIlha.trilha(p.X, p.Z)
		if daTrilha < 4 + r or SerraDaIlha.daAgua(p.X, p.Z) < 2 + r then
			return false
		end
		if p.Z > Mata.LIMITE - r and p.X > -300 then
			return false
		end
		for id, q in ctx.parcelas do
			local l = q.cf:PointToObjectSpace(p)
			if Parcela.dentro(q, l.X, l.Z) > -r then
				return false
			end
			for _, a in Chales.FICHAS[id].quintal.varandas do
				if l.X > a[1] - r and l.X < a[2] + r and l.Z > a[3] - r and l.Z < a[4] + r then
					return false
				end
			end
		end
		for _, q in mansoes.parcelas do
			local l = q.cf:PointToObjectSpace(p)
			if Parcela.dentro(q, l.X, l.Z) > -r - 2 then
				return false
			end
		end
		for _, v in ctx.vias do
			if Mansoes.perto(v.am, p.X, p.Z, v.total / 2 + 1 + r) then
				return false
			end
		end
		if (p - Ruas.pontoEm(via.am, via.ys, via.comprimento)).Magnitude < 30 + r then
			return false
		end
		return not Mansoes.perto(ctx.trilho, p.X, p.Z, 16 + r) and not dentroDoMirante(p, r)
	end

	local verde = o:grupo("Verde")
	local postas: { Vector3 } = {}
	local baixas = { "capim", "arbusto", "capim", "flores", "pedra", "arbusto" }
	for k, t in Mata.TRECHOS do
		for q = t[1], t[2], 8 do
			for longe = t[4], t[5], 8 do
				local p = sobre(via, q + s:NextNumber(-3.5, 3.5), t[3] * (longe + s:NextNumber(-3.5, 3.5)))
				local perto = false
				for _, outra in postas do
					local d = outra - p
					perto = perto or d.X * d.X + d.Z * d.Z < 36
				end
				if perto or not livre(p, 2) then
					continue
				end
				local y = Chales.solo(p.X, p.Z)
				local teto = vista(p)
				local mancha = math.noise(p.X / 30, p.Z / 30, 8.5 + k)
				local g = verde:em(CFrame.new(p.X, y - 0.3, p.Z) * CFrame.Angles(0, s:NextNumber(0, 6), 0))
				-- quanto o pinheiro pode crescer sem entrar na vista
				local cabe = if teto then teto - Mata.VISTA - y else 40
				local alto = math.min(s:NextNumber(17, 27), cabe)
				if mancha > -0.12 and alto > 9 and livre(p, 5) then
					C.pinheiro(g, alto, alto * 0.24, s:NextInteger(1, 3))
				elseif s:NextNumber() < 0.2 and livre(p, 4) then
					rochedo(g, s, s:NextNumber(1.8, 3.6))
				elseif s:NextNumber() < 0.7 then
					J.PLANTAS[baixas[s:NextInteger(1, #baixas)]](g, s)
				elseif s:NextNumber() < 0.25 then
					MataPecas.toco(g, 1.6, s)
				else
					continue
				end
				table.insert(postas, p)
			end
		end
	end

	-- mirante
	local g = o:grupo("Mirante"):em(base)
	local function solo(x: number, z: number): number
		local w = base * Vector3.new(x, 0, z)
		return Chales.solo(w.X, w.Z) - base.Position.Y
	end
	local tora = World.abeto:Lerp(World.carvalho, 0.35)
	Quintal.deque(g, areas, { { -6, 6, 0, Mata.MIRANTE[3] + 0.3 } }, solo, "tora", tora, tora)
	local z1 = Mata.MIRANTE[4]
	for _, x in { -7, 7 } do
		Moveis.bancoDePraca(g:em(CFrame.new(x, 0.03, z1 - 7) * CFrame.Angles(0, math.pi, 0)))
	end
	-- luneta de moeda, apontada para a cidade
	local l = g:em(CFrame.new(0, 0.03, z1 - 2.2))
	l:coluna("Pe", 0, 0, 0, 3.4, 0.5, M.METAL)
	l:coluna("Pe", 0, 0, 0, 0.3, 1.6, M.METAL)
	l:em(CFrame.new(0, 4, 0) * CFrame.Angles(math.rad(8), 0, 0))
		:caixa("Luneta", -0.45, 0.45, -0.4, 0.5, -1.2, 1.2, World.cinzaClaro)
	for _, x in { -Mata.MIRANTE[2] + 2, Mata.MIRANTE[2] - 2 } do
		C.poste(g:em(CFrame.new(x, 0, z1 - 13)))
	end
end

-- A planta para Predios.PLANTAS. Debaixo do mirante o chão desce um pouco e vira terra, para a
-- grama não furar as tábuas. O lote não é girado: basta somar o centro dele.
function Mata.planta(): { [string]: any }
	local pronta: { [string]: any }? = nil
	local function calcular(): { [string]: any }
		local base, areas = mirante(Chales.contexto().via)
		local centro: Vector3? = nil
		for _, l in Lista.LOTES do
			if l.id == "mata-da-encosta" then
				local x, z = Altura.mundo(Planta, l.centro[1], l.centro[2])
				centro = Vector3.new(x, 0, z)
			end
		end
		assert(centro, "o lote mata-da-encosta sumiu da lista")
		local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
		for _, a in areas do
			for _, q in { { a[1], a[3] }, { a[2], a[3] }, { a[1], a[4] }, { a[2], a[4] } } do
				local w = base * Vector3.new(q[1], 0, q[2]) - centro
				x0, x1 = math.min(x0, w.X - 7), math.max(x1, w.X + 7)
				z0, z1 = math.min(z0, w.Z - 4), math.max(z1, w.Z + 4)
			end
		end
		return {
			construir = Mata.construir,
			semChao = true,
			natural = true,
			altura = base.Position.Y,
			faixa = { -48, 24 },
			alem = { { x0, x1, z0, z1 } },
			terreno = function(x: number, z: number): (number?, Enum.Material)
				local w = centro + Vector3.new(x, 0, z)
				local l = base:PointToObjectSpace(w)
				local h = Chales.solo(w.X, w.Z) - base.Position.Y
				for _, a in areas do
					if l.X > a[1] - 4 and l.X < a[2] + 4 and l.Z > a[3] and l.Z < a[4] + 1.5 then
						return math.min(h, -1.7), Enum.Material.Ground
					end
				end
				return nil, Enum.Material.Grass
			end,
		}
	end
	return setmetatable({}, {
		__index = function(_, campo: string): any
			local q = pronta or calcular()
			pronta = q
			return q[campo]
		end,
	}) :: any
end

return Mata
