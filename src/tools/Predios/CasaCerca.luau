--!strict
-- Frente e cercas das casas do Residencial (VOX-30): o gramado aberto ou com cerca baixa, a
-- caixa de correio na beira da calçada e a cerca que fecha só o quintal dos fundos. Tudo em
-- coordenadas da parcela, com y = 0 no piso da casa e o gramado em GRAMADO.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local J = require(script.Parent.MansaoJardim)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local P = require(script.Parent.PrefeituraPecas)
local Parcela = require(script.Parent.Parent.Lotes.Parcela)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local LENHO = Enum.Material.Wood
local GRAMA = Enum.Material.Grass
local em = P.em

local Cerca = {}

Cerca.GRAMADO = -0.35
Cerca.FRENTE = 1 -- da beira da calçada até a cerca baixa da frente

export type Ficha = {
	frente: string, -- aberta, estacas, sebe ou tijolo
	fundos: string, -- tabuas, sebe ou ripas
	cor: Color3,
	de: number, -- z onde começa a cerca dos fundos
	lados: { [string]: boolean }?, -- só os lados que esta casa faz (o vizinho faz o outro)
	correio: Color3?,
}

-- Um trecho de cerca de a até b.
local function trecho(
	o: Kit.Obra,
	a: Vector3,
	b: Vector3,
	f: (g: Kit.Obra, meio: number, k: number) -> (),
	passo: number
)
	local d = b - a
	if d.Magnitude < 0.8 then
		return
	end
	local n = math.max(1, math.floor(d.Magnitude / passo + 0.5))
	for i = 1, n do
		local meio = a:Lerp(b, (i - 0.5) / n)
		f(o:em(CFrame.fromMatrix(meio, d.Unit, Vector3.yAxis)), d.Magnitude / n / 2, i)
	end
end

local function deTras(estilo: string, cor: Color3): ((Kit.Obra, number, number) -> (), number)
	local y = Cerca.GRAMADO
	if estilo == "sebe" then
		return function(g: Kit.Obra, m: number, k: number)
			local alto = 5 + (k * 5) % 3 * 0.25
			g:caixa("CercaViva", -m, m, y - 0.8, alto, -0.9, 0.9, M.VERDES[k % 3 + 1], GRAMA)
		end,
			6
	elseif estilo == "ripas" then
		return function(g: Kit.Obra, m: number, _k: number)
			g:caixa("Mourao", -m, -m + 0.5, y - 1, 5.2, -0.25, 0.25, cor:Lerp(World.preto, 0.25), LENHO)
			for i = 0, 4 do
				g:caixa("Ripa", -m, m, 0.1 + i, 0.9 + i, -0.12, 0.12, cor, LENHO)
			end
		end,
			8
	end
	return function(g: Kit.Obra, m: number, _k: number)
		g:caixa("Cerca", -m, m, y - 0.4, 5, -0.12, 0.12, cor, LENHO)
		g:enfeite("Travessa", -m, m, 5, 5.25, -0.25, 0.25, cor:Lerp(World.preto, 0.12), LENHO)
		g:caixa("Mourao", -m - 0.3, -m + 0.3, y - 1, 5.7, -0.3, 0.3, cor:Lerp(World.preto, 0.12), LENHO)
	end,
		7
end

-- `vaos`: trechos { x0, x1 } da frente que ficam abertos (caminho e carros). `casa`: as
-- áreas do chão ocupadas pela casa.
function Cerca.construir(
	o: Kit.Obra,
	p: Parcela.Parcela,
	c: Ficha,
	vaos: { { number } },
	casa: { { number } },
	portao: number,
	rua: number,
	numero: number
)
	local g = o:grupo("Cercas")
	local lados = c.lados or { e = true, d = true, t = true }
	local faz, passo = deTras(c.fundos, c.cor)
	local e0, d0 = Parcela.divisas(p, c.de)
	local be, bd = p.esq[2], p.dir[2]
	local function ponto(x: number, z: number): Vector3
		return Vector3.new(x, 0, z)
	end
	if lados.e then
		trecho(g, ponto(e0 + 0.2, c.de), ponto(be[1] + 0.2, be[2] - 0.3), faz, passo)
	end
	if lados.d then
		trecho(g, ponto(d0 - 0.2, c.de), ponto(bd[1] - 0.2, bd[2] - 0.3), faz, passo)
	end
	trecho(g, ponto(be[1] + 0.5, be[2] - 0.3), ponto(bd[1] - 0.5, bd[2] - 0.3), faz, passo)
	-- da casa até as divisas, menos onde passa a entrada dos carros
	local x0, x1 = math.huge, -math.huge
	for _, a in casa do
		if c.de > a[3] - 0.1 and c.de < a[4] + 0.1 then
			x0, x1 = math.min(x0, a[1]), math.max(x1, a[2])
		end
	end
	for _, t in { { e0 + 0.5, x0 }, { x1, d0 - 0.5 } } do
		if x0 < x1 and t[2] - t[1] > 0.8 and t[2] - t[1] < 12.5 then
			trecho(g, ponto(t[1], c.de), ponto(t[2], c.de), faz, passo)
		end
	end

	-- a frente
	if c.frente ~= "aberta" then
		local a = Parcela.divisas(p, Cerca.FRENTE) + 0.5
		local _, b = Parcela.divisas(p, Cerca.FRENTE)
		b -= 0.5
		local furos = {}
		for _, v in vaos do
			table.insert(furos, { v[1], v[2], 0, 1 })
		end
		for _, r in Kit.recortar(a, b, 0, 1, furos) do
			local za, zb = Parcela.frente(p, r[1]) + Cerca.FRENTE, Parcela.frente(p, r[2]) + Cerca.FRENTE
			local y = Cerca.GRAMADO
			if c.frente == "estacas" then
				trecho(g, ponto(r[1], za), ponto(r[2], zb), function(h: Kit.Obra, m: number, _k: number)
					h:caixa("Mourao", -m - 0.25, -m + 0.25, y - 1, 3.2, -0.25, 0.25, World.quartzo)
					h:caixa("Mourao", m - 0.25, m + 0.25, y - 1, 3.2, -0.25, 0.25, World.quartzo)
					for _, t in { 0.6, 1.9 } do
						h:caixa("Travessa", -m, m, t, t + 0.35, -0.08, 0.12, World.quartzo)
					end
					local n = math.max(1, math.floor((m * 2 - 0.5) / 1))
					for i = 1, n do
						local x = -m + 0.25 + (i - 0.5) * (m * 2 - 0.5) / n
						h:enfeite("Estaca", x - 0.3, x + 0.3, 0, 2.7, -0.2, -0.08, World.quartzo)
					end
				end, 7)
			elseif c.frente == "sebe" then
				trecho(g, ponto(r[1], za + 0.4), ponto(r[2], zb + 0.4), function(h: Kit.Obra, m: number, k: number)
					local alto = 1.9 + k % 2 * 0.2
					h:caixa("CercaViva", -m, m, y - 0.8, alto, -0.8, 0.8, M.VERDES[k % 3 + 1], GRAMA)
				end, 5)
			else
				trecho(g, ponto(r[1], za), ponto(r[2], zb), function(h: Kit.Obra, m: number, _k: number)
					h:caixa("Mureta", -m, m, y - 1, 1.7, -0.45, 0.45, World.tijolo)
					h:enfeite("Tampo", -m, m, 1.7, 1.95, -0.6, 0.6, World.quartzo)
				end, 14)
			end
		end
	end

	-- caixa de correio com o número da casa, ao lado do caminho
	local s = if portao > 0 then -1 else 1
	local x = portao + s * 4.2
	local q = em(g, x, rua, Parcela.frente(p, x) + 0.1, 0)
	q:caixa("Poste", -0.2, 0.2, -1, 3, 0.2, 0.6, World.quartzo)
	q:caixa("Correio", -0.6, 0.6, 3, 4, -0.5, 1.3, c.correio or M.METAL)
	q:enfeite("Tampa", -0.62, 0.62, 3.9, 4.25, -0.3, 1.1, c.correio or M.METAL)
	q:enfeite("Bandeirinha", 0.62, 0.74, 3.6, 4.7, 0.6, 0.9, World.vermelho)
	em(q, 0, 3.5, -0.52, 0):letreiro(tostring(numero), 0, 0, 0, 1, 0.8, c.correio or M.METAL, World.quartzo)
	-- patamar entre a calçada e o caminho
	local piso = J.PISOS.concreto
	g:caixa("Patamar", portao - 2.4, portao + 2.4, rua - 2, rua + 0.03, -0.3, 2.6, piso[1], piso[2])
end

return Cerca
