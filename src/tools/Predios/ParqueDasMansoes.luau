--!strict
-- O verde da Rua das Mansões (VOX-30): as palmeiras da calçada, o parque de dentro da curva
-- (com um caminho de degraus que liga a parte de baixo da rua à de cima), os terrenos vazios
-- com árvores e a encosta entre as casas. Sem construção e sem texto.
--
-- Tudo em coordenadas do mundo: o chão vem de Mansoes.solo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.PracaPecas)
local E = require(script.Parent.EstudiosPecas)
local Geometria = require(script.Parent.Parent.Ruas.Geometria)
local J = require(script.Parent.MansaoJardim)
local Kit = require(script.Parent.Kit)
local Mansoes = require(script.Parent.Mansoes)
local Moveis = require(script.Parent.Moveis)
local Parcela = require(script.Parent.Parent.Lotes.Parcela)
local Ruas = require(script.Parent.Parent.Ruas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local TrilhaOeste = require(script.Parent.TrilhaOeste)

local World = Style.World

local Parque = {}

Parque.PALMEIRAS = 33 -- studs entre as palmeiras da calçada
Parque.LARGURA = 5 -- do caminho
-- o caminho sobe da parte de baixo (s = 716) à de cima (s = 936), em curva
Parque.CAMINHO = { 716, 936 }

-- Trechos da rua com beira verde: s0, s1, lado e até onde entra.
Parque.TRECHOS = {
	{ 404, 500, 1, 90 }, -- entrada do bairro
	{ 652, 984, -1, 130 }, -- dentro da curva
	{ 852, 872, 1, 110 }, -- passagem
	{ 1040, 1064, 1, 110 }, -- terreno vazio
	{ 1240, 1278, 1, 100 }, -- dos lados do balão de retorno
	{ 1240, 1278, -1, 100 },
	{ 500, 1278, 1, 170 }, -- a encosta atrás das casas de fora
	{ 410, 650, -1, 125 }, -- a encosta atrás das casas de baixo
}

local function sobre(via: Ruas.Via, s: number, lado: number, longe: number): (Vector3, Vector3)
	local p = Ruas.pontoEm(via.am, via.ys, s)
	local a = Ruas.pontoEm(via.am, via.ys, math.max(s - 3, 0))
	local b = Ruas.pontoEm(via.am, via.ys, math.min(s + 3, via.comprimento))
	local d = Vector3.new(b.X - a.X, 0, b.Z - a.Z).Unit
	-- mesma normal de Parcela: esquerda da via
	local nx, nz = Geometria.normal(d.X, d.Z)
	local n = Vector3.new(nx, 0, nz) * lado
	return p + n * longe, n
end

-- Os pontos do meio do caminho, a cada 2.6 studs, no plano.
local function caminho(via: Ruas.Via): { Vector3 }
	local fora = via.total / 2
	local a, na = sobre(via, Parque.CAMINHO[1], -1, fora)
	local b, nb = sobre(via, Parque.CAMINHO[2], -1, fora)
	local longe = (b - a).Magnitude * 0.45
	local c, d = a + na * longe, b + nb * longe
	local pontos = {}
	local n = math.ceil((b - a).Magnitude * 1.12 / 2.6)
	for i = 0, n do
		local t = i / n
		local u = 1 - t
		table.insert(pontos, a * u ^ 3 + c * 3 * u * u * t + d * 3 * u * t * t + b * t ^ 3)
	end
	return pontos
end
Parque.caminho = caminho

function Parque.construir(modelo: Model, _cf: CFrame)
	local ctx = Mansoes.contexto()
	local via = ctx.via
	local o = Kit.nova(modelo, CFrame.identity)
	local s = Random.new(3021)
	local function solo(p: Vector3): number
		return Mansoes.solo(p.X, p.Z)
	end
	local trilha = caminho(via)
	local oeste = TrilhaOeste.caminho()

	-- longe o bastante das casas, das ruas, do trilho e do caminho?
	local function livre(p: Vector3, r: number): boolean
		for _, q in ctx.parcelas do
			local l = q.cf:PointToObjectSpace(p)
			if Parcela.dentro(q, l.X, l.Z) > -r then
				return false
			end
		end
		for _, v in ctx.vias do
			if Mansoes.perto(v.am, p.X, p.Z, v.total / 2 + r) then
				return false
			end
		end
		if (p - Ruas.pontoEm(via.am, via.ys, via.comprimento)).Magnitude < 37 + r then
			return false
		end
		if Mansoes.perto(ctx.trilho, p.X, p.Z, 14 + r) then
			return false
		end
		if TrilhaOeste.longe(oeste, p.X, p.Z) < 5.5 + r then
			return false -- a trilha da Estação Oeste
		end
		for i = 1, #trilha, 2 do
			local d = trilha[i] - p
			if d.X * d.X + d.Z * d.Z < (Parque.LARGURA / 2 + r) ^ 2 then
				return false
			end
		end
		return true
	end

	-- palmeiras na calçada, dos dois lados, fora da frente dos portões
	local calcada = o:grupo("PalmeirasDaRua")
	for lado = -1, 1, 2 do
		for t = 28, via.comprimento - 46, Parque.PALMEIRAS do
			local em, n = sobre(via, t + (lado + 1) * 8, lado, via.total / 2 - 6)
			local pode = true
			for _, v in ctx.vias do
				if v ~= via and Mansoes.perto(v.am, em.X, em.Z, v.total / 2 + 8) then
					pode = false
				end
			end
			pode = pode and not Mansoes.perto(ctx.trilho, em.X, em.Z, 24)
			for id, q in ctx.parcelas do
				local l = q.cf:PointToObjectSpace(em)
				if l.Z < -20 or l.Z > 8 then
					continue
				end
				local f = Mansoes.FICHAS[id].quintal
				pode = pode and math.abs(l.X - f.portao) > 4.5
				for _, c in f.carros do
					pode = pode and math.abs(l.X - c.x) > c.w / 2 + 2.5
				end
			end
			if pode then
				local base = CFrame.lookAt(em, em + n) + Vector3.yAxis * Ruas.TOPO_CALCADA
				local g = calcada:em(base)
				g:enfeite("Canteiro", -1.7, 1.7, -0.4, 0.06, -1.7, 1.7, World.cinza)
				g:enfeite("Terra", -1.4, 1.4, 0, 0.1, -1.4, 1.4, World.marrom, Enum.Material.Ground)
				E.palmeira(g:em(CFrame.Angles(0, s:NextNumber(0, 6), 0)), s:NextNumber(20, 25))
			end
		end
	end

	-- o caminho: lajes que acompanham o chão, com bancos e postes
	local trilho = o:grupo("Caminho")
	-- as pontas ficam na altura da calçada; no meio segue o chão, com degraus que dão para
	-- subir andando
	local total = #trilha - 1
	local ys = {}
	for i = 1, total do
		local ponta = if i <= 2 then trilha[1].Y elseif i >= total - 1 then trilha[#trilha].Y else nil
		ys[i] = if ponta then ponta + Ruas.TOPO_CALCADA - 0.05 else solo((trilha[i] + trilha[i + 1]) / 2) + 0.25
	end
	for i = 2, total - 2 do
		ys[i] = math.clamp(ys[i], ys[i - 1] - 0.9, ys[i - 1] + 0.9)
	end
	for i = total - 2, 2, -1 do
		ys[i] = math.clamp(ys[i], ys[i + 1] - 0.9, ys[i + 1] + 0.9)
	end
	for i = 1, total do
		local a, b = trilha[i], trilha[i + 1]
		local meio = (a + b) / 2
		local y = ys[i]
		local base = CFrame.lookAt(Vector3.new(meio.X, y, meio.Z), Vector3.new(b.X, y, b.Z))
		local l = (b - a).Magnitude / 2 + 0.35
		local g = trilho:em(base)
		g:caixa("Laje", -2.5, 2.5, -2.4, 0, -l, l, World.arenito:Lerp(World.quartzo, 0.4), Enum.Material.Slate)
		if i % 14 == 7 then
			local lado = if i % 28 == 7 then 1 else -1
			C.poste(g:em(CFrame.new(lado * 4, 0, 0)))
			g:caixa("Base", -lado * 5.4 - 2.6, -lado * 5.4 + 2.6, -4, 0, -3.4, 3.4, World.arenito, Enum.Material.Slate)
			Moveis.bancoDePraca(g:em(CFrame.new(-lado * 5.6, 0, 0) * CFrame.Angles(0, math.rad(-lado * 90), 0)))
		end
	end

	-- pilares de pedra na entrada do bairro
	for lado = -1, 1, 2 do
		local p, n = sobre(via, 406, lado, via.total / 2 + 1.6)
		local y = p.Y + Ruas.TOPO_CALCADA
		C.pilar(o:em(CFrame.lookAt(Vector3.new(p.X, y, p.Z), Vector3.new(p.X + n.X, y, p.Z + n.Z))), 7)
	end

	-- árvores, arbustos e pedras, em manchas
	local mata = o:grupo("Verde")
	local postas: { Vector3 } = {}
	local arvores = { "copada", "frondosa", "pinheiro", "jacaranda", "palmeira", "copada", "oliveira", "pinheiro" }
	local plantas = { "arbusto", "capim", "flores", "pedra", "arbusto", "lavanda", "agave", "capim" }
	for k, t in Parque.TRECHOS do
		local passo = 9
		for q = t[1], t[2], passo do
			for longe = via.total / 2 + 5, via.total / 2 + t[4], passo do
				local em = sobre(via, q + s:NextNumber(-4, 4), t[3], longe + s:NextNumber(-4, 4))
				local mancha = math.noise(em.X / 34, em.Z / 34, 5.5 + k)
				local arvore = mancha > -0.02
				local perto = false
				for _, p in postas do
					local d = p - em
					perto = perto or d.X * d.X + d.Z * d.Z < 38
				end
				if perto or not livre(em, if arvore then 4.6 else 2.2) then
					continue
				end
				local y = solo(em) - 0.5
				local g = mata:em(CFrame.new(em.X, y, em.Z) * CFrame.Angles(0, s:NextNumber(0, 6), 0))
				if arvore then
					J.ARVORES[arvores[math.floor((mancha + 0.5) * 11 + s:NextInteger(0, 2)) % #arvores + 1]](g, s)
				elseif s:NextNumber() < 0.62 then
					J.PLANTAS[plantas[s:NextInteger(1, #plantas)]](g, s)
				else
					continue
				end
				table.insert(postas, em)
			end
		end
	end
end

return Parque
