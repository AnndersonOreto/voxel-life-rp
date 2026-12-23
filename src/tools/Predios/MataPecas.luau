--!strict
-- Vegetação solta da mata da Rua Norte (VOX-29): árvores tortas, árvore seca, tronco caído,
-- toco, arbustos, capim alto, taboas e flores do mato. Nada igual a nada: cada peça recebe
-- um sorteio (`s`), sempre o mesmo para o mesmo lugar. y = 0 é o chão.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local FOLHA = Enum.Material.Grass
local LENHO = Enum.Material.Wood

local M = {}

M.CASCA = World.marrom:Lerp(World.abeto, 0.55)
M.SECA = World.cinzaClaro:Lerp(World.abeto, 0.35)
M.VERDES = {
	World.folha,
	World.folha:Lerp(World.verde, 0.55),
	World.verde:Lerp(World.folha, 0.25),
	World.lima:Lerp(World.folha, 0.6),
	World.folha:Lerp(World.betula, 0.25),
}
M.CAPINS = {
	World.folha:Lerp(World.lima, 0.4),
	World.folha:Lerp(World.betula, 0.3),
	World.betula:Lerp(World.folha, 0.4),
}

local function galho(o: Kit.Obra, nome: string, a: Vector3, b: Vector3, grosso: number, cor: Color3, colide: boolean)
	Pecas.viga(o.pai, nome, o.cf:PointToWorldSpace(a), o.cf:PointToWorldSpace(b), grosso, grosso, cor, LENHO, colide)
end

local function tufo(o: Kit.Obra, p: Vector3, r: number, achatado: number, cor: Color3, s: Random)
	local c =
		o:em(CFrame.new(p) * CFrame.Angles(s:NextNumber(-0.25, 0.25), s:NextNumber(0, 6), s:NextNumber(-0.25, 0.25)))
	c:enfeite("Folhas", -r, r, -r * achatado, r * achatado, -r * 0.9, r * 0.9, cor, FOLHA)
end

-- Árvore de tronco torto, com galhos e copa em tufos desiguais.
function M.arvore(o: Kit.Obra, altura: number, copa: number, s: Random)
	local g = o:grupo("Arvore")
	local cor = M.VERDES[s:NextInteger(1, #M.VERDES)]
	local grosso = 0.75 + altura * 0.04
	local torto = s:NextNumber(0.3, 1.1)
	local meio = Vector3.new(torto, altura * 0.38, s:NextNumber(-0.6, 0.6))
	local alto = Vector3.new(torto * s:NextNumber(-0.4, 1.1), altura * 0.7, s:NextNumber(-1, 1))
	galho(g, "Tronco", Vector3.new(0, -2, 0), meio, grosso, M.CASCA, true)
	galho(g, "Tronco", meio:Lerp(Vector3.zero, 0.12), alto, grosso * 0.84, M.CASCA, true)
	tufo(g, alto + Vector3.yAxis * copa * 0.16, copa * 0.4, 0.62, cor, s)
	local n = s:NextInteger(3, 4)
	for i = 1, n do
		local a = i / n * math.pi * 2 + s:NextNumber(-0.5, 0.5)
		local longe = copa * s:NextNumber(0.26, 0.42)
		local ponta = alto + Vector3.new(math.cos(a) * longe, altura * s:NextNumber(-0.16, 0.1), math.sin(a) * longe)
		galho(g, "Galho", meio:Lerp(alto, 0.55), ponta, grosso * 0.35, M.CASCA, false)
		tufo(g, ponta, copa * s:NextNumber(0.2, 0.32), s:NextNumber(0.55, 0.8), cor:Lerp(World.verde, 0.12 * i), s)
	end
end

function M.seca(o: Kit.Obra, altura: number, s: Random)
	local g = o:grupo("ArvoreSeca")
	local topo = Vector3.new(1.2, altura, 0.5)
	galho(g, "Tronco", Vector3.new(0, -2, 0), topo, 1.1, M.SECA, true)
	for i = 1, 6 do
		local base = topo * (0.35 + i * 0.1)
		local a = i * 2.3 + s:NextNumber(-0.4, 0.4)
		local l = altura * s:NextNumber(0.18, 0.32)
		local ponta = base + Vector3.new(math.cos(a) * l, l * s:NextNumber(0.3, 0.8), math.sin(a) * l)
		galho(g, "Galho", base, ponta, 0.4, M.SECA, false)
		galho(g, "Galho", base:Lerp(ponta, 0.6), ponta + Vector3.new(0.9, 1.3, -0.8), 0.22, M.SECA, false)
	end
end

-- Árvore que caiu: tronco deitado em x (raiz em -x), a cova da raiz e musgo.
function M.tombada(o: Kit.Obra, comprimento: number, s: Random)
	local g = o:grupo("TroncoCaido")
	local m = comprimento / 2
	local a, b = Vector3.new(-m, 1.1, 0), Vector3.new(m, 0.5, 0.8)
	galho(g, "Tronco", a, b, 1.7, M.CASCA, true)
	for i = 0, 8 do
		local r = i / 9 * math.pi * 2
		local l = s:NextNumber(1.8, 3.2)
		local ponta = a + Vector3.new(-s:NextNumber(0.6, 1.6), math.cos(r) * l, math.sin(r) * l)
		galho(g, "Raiz", a, ponta, 0.5, World.marrom, false)
	end
	for _, t in { 0.25, 0.48, 0.66 } do
		local p = a:Lerp(b, t)
		local c = g:em(CFrame.new(p) * CFrame.Angles(0, s:NextNumber(-0.1, 0.1), 0))
		c:enfeite("Musgo", -1.1, 1.1, 0.4, 0.95, -0.95, 0.9, M.VERDES[2], FOLHA)
	end
	for i = 1, 4 do
		local p = a:Lerp(b, 0.55 + i * 0.1)
		local lado = if i % 2 == 0 then 1 else -1
		galho(g, "Galho", p, p + Vector3.new(1.6, s:NextNumber(1, 2.6), lado * 2.2), 0.4, M.CASCA, false)
	end
end

function M.toco(o: Kit.Obra, diametro: number, s: Random)
	local g = o:grupo("Toco")
	local alto = s:NextNumber(1, 1.9)
	g:coluna("Toco", 0, 0, -1.2, alto, diametro, M.CASCA)
	g:coluna("Corte", 0, 0, alto, alto + 0.05, diametro * 0.84, World.betula, false)
	for i = 1, 4 do
		local a = i * 1.57 + s:NextNumber(-0.4, 0.4)
		local p = Vector3.new(math.cos(a), 0, math.sin(a))
		galho(
			g,
			"Raiz",
			p * diametro * 0.35 + Vector3.yAxis * 0.5,
			p * diametro * 1.1 - Vector3.yAxis * 0.4,
			0.5,
			M.CASCA,
			false
		)
	end
end

-- Arbusto: dá para atravessar.
function M.arbusto(o: Kit.Obra, raio: number, s: Random)
	local g = o:grupo("Arbusto")
	local cor = M.VERDES[s:NextInteger(1, #M.VERDES)]
	for i = 1, 3 do
		local a = i * 2.1 + s:NextNumber(-0.5, 0.5)
		local r = raio * s:NextNumber(0.5, 0.85)
		local longe = raio * 0.42
		tufo(
			g,
			Vector3.new(math.cos(a) * longe, r * 0.45, math.sin(a) * longe),
			r,
			0.7,
			cor:Lerp(World.verde, i * 0.1),
			s
		)
	end
end

-- Touceira de capim alto: folhas finas que abrem para fora.
function M.capim(o: Kit.Obra, altura: number, s: Random)
	local g = o:grupo("Capim")
	local cor = M.CAPINS[s:NextInteger(1, #M.CAPINS)]
	for i = 1, 6 do
		local a = i * 1.05 + s:NextNumber(-0.3, 0.3)
		local alto = altura * s:NextNumber(0.6, 1)
		local fora = altura * s:NextNumber(0.14, 0.42)
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		Pecas.viga(
			g.pai,
			"Folha",
			g.cf:PointToWorldSpace(d * 0.15 - Vector3.yAxis * 0.4),
			g.cf:PointToWorldSpace(d * fora + Vector3.yAxis * alto),
			0.13,
			0.06,
			cor:Lerp(World.folha, i % 3 * 0.15),
			Style.Material.built,
			false
		)
	end
end

-- Taboas da beira da poça.
function M.taboa(o: Kit.Obra, s: Random)
	local g = o:grupo("Taboa")
	for i = 1, 5 do
		local a = i * 1.3 + s:NextNumber(-0.3, 0.3)
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local alto = s:NextNumber(3.4, 5.4)
		local base, ponta = d * 0.35 - Vector3.yAxis * 1.2, d * 0.9 + Vector3.yAxis * alto
		galho(g, "Haste", base, ponta, 0.12, World.folha, false)
		if i % 2 == 1 then
			local e = (ponta - base).Unit
			galho(g, "Espiga", ponta - e * 1.3, ponta - e * 0.3, 0.34, World.marrom, false)
		end
	end
end

local PETALAS =
	{ World.amarelo, World.quartzo, World.roxo:Lerp(World.quartzo, 0.35), World.laranja:Lerp(World.amarelo, 0.5) }

function M.flores(o: Kit.Obra, s: Random)
	local g = o:grupo("Flores")
	local cor = PETALAS[s:NextInteger(1, #PETALAS)]
	for _ = 1, 6 do
		local x, z, alto = s:NextNumber(-1.3, 1.3), s:NextNumber(-1.3, 1.3), s:NextNumber(0.7, 1.5)
		g:enfeite("Haste", x - 0.05, x + 0.05, -0.4, alto, z - 0.05, z + 0.05, World.folha)
		g:enfeite("Flor", x - 0.14, x + 0.14, alto, alto + 0.12, z - 0.14, z + 0.14, cor)
	end
end

function M.pedrinha(o: Kit.Obra, r: number, s: Random)
	local p = o:caixa("Pedra", -r, r, -r * 0.5, r * 0.55, -r * 0.8, r * 0.8, World.pedra, Enum.Material.Rock)
	p.CFrame *= CFrame.Angles(s:NextNumber(-0.3, 0.3), s:NextNumber(0, 6), s:NextNumber(-0.3, 0.3))
end

return M
