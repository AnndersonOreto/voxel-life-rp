--!strict
-- Lanchas e peças de oficina naval (VOX-27): a lancha de casco em V, o motor de popa, a hélice,
-- o cavalete e as cintas do guincho. Serve para a Marina e para os barcos que vierem depois.
--
-- Origem da lancha: y = 0 embaixo da quilha, no meio do barco, com a proa em -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local B = require(script.Parent.PraiaPecas)
local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Q = require(script.Parent.EmpresaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em

local L = {}

L.ESCURO = World.preto:Lerp(World.cinza, 0.35)

-- Seções do casco, da popa à proa: { z, meia do convés, y do convés, meia da quina, y da quina,
-- y da quilha }
L.SECOES = {
	{ 14, 4.6, 5, 4, 1.9, 0.6 },
	{ 6, 4.9, 5, 4.2, 1.7, 0.2 },
	{ -2, 4.8, 5.2, 3.9, 1.8, 0 },
	{ -8, 3.9, 5.6, 2.8, 2.4, 0.3 },
	{ -12.5, 2.2, 6.1, 1.3, 3.4, 1.5 },
	{ -16, 0.12, 6.6, 0.06, 5.2, 4.2 },
}

local function tri(o: Kit.Obra, nome: string, a: Vector3, b: Vector3, c: Vector3, cor: Color3)
	Pecas.triangulo(o.pai, nome, o.cf * a, o.cf * b, o.cf * c, 0.24, cor, Mat.built)
end

local function quadro(o: Kit.Obra, nome: string, a: Vector3, b: Vector3, c: Vector3, d: Vector3, cor: Color3)
	tri(o, nome, a, b, c, cor)
	tri(o, nome, b, d, c, cor)
end

-- Motor de popa: a cabeça em y = 0 (na borda do barco), a perna para baixo e a hélice em +Z.
function L.motor(o: Kit.Obra, cor: Color3)
	local g = o:grupo("MotorDePopa")
	g:caixa("Capo", -0.95, 0.95, 0.2, 2.6, -0.5, 2, cor)
	g:enfeite("Capo", -0.75, 0.75, 2.6, 3, -0.2, 1.7, cor)
	g:enfeite("Faixa", -1, 1, 0.9, 1.25, -0.55, 2.05, B.BRANCO)
	g:caixa("Perna", -0.35, 0.35, -4, 0.2, 0.2, 1.4, L.ESCURO)
	g:enfeite("Aba", -0.8, 0.8, -2.9, -2.7, 0, 2, L.ESCURO)
	Q.deitado(g, "Torpedo", "z", 0.8, 2, 0, -3.8, 1, L.ESCURO)
	g:enfeite("Quilha", -0.12, 0.12, -4.9, -4, 0.5, 1.3, L.ESCURO)
	L.helice(em(g, 0, -3.8, 2.15), 0.9)
end

-- Hélice de três pás, no plano XY.
function L.helice(o: Kit.Obra, raio: number)
	local g = o:grupo("Helice")
	g:disco("Cubo", 0, 0, 0, raio * 0.5, 0.4, World.latao)
	for i = 0, 2 do
		local pa = g:em(CFrame.Angles(0, 0, i * math.pi * 2 / 3) * CFrame.Angles(0, 0.45, 0))
		pa:enfeite("Pa", -raio * 0.28, raio * 0.28, raio * 0.15, raio, -0.05, 0.05, World.latao)
	end
end

-- Lancha de 30 studs. `cor`: o costado; `fundo`: a pintura de baixo; `faixa`: a borda.
function L.lancha(o: Kit.Obra, cor: Color3, fundo: Color3, faixa: Color3)
	local g = o:grupo("Lancha")
	local casco = g:grupo("Casco")
	local s = L.SECOES
	for i = 1, #s - 1 do
		local a, b = s[i], s[i + 1]
		for _, k in { -1, 1 } do
			local ca, cb = Vector3.new(k * a[2], a[3], a[1]), Vector3.new(k * b[2], b[3], b[1])
			local qa, qb = Vector3.new(k * a[4], a[5], a[1]), Vector3.new(k * b[4], b[5], b[1])
			local fa, fb = Vector3.new(0, a[6], a[1]), Vector3.new(0, b[6], b[1])
			quadro(casco, "Costado", ca, cb, qa, qb, cor)
			quadro(casco, "Fundo", qa, qb, fa, fb, fundo)
			B.viga(casco, "Borda", ca, cb, 0.5, 0.5, faixa)
			if i <= 2 then
				-- passadiço em volta do cockpit
				local dentro = Vector3.new(-k * 0.5, 0.1, 0)
				B.viga(casco, "Passadico", ca + dentro, cb + dentro, 1.1, 0.24, B.BRANCO, true)
			end
		end
		if i >= 3 then
			quadro(
				casco,
				"Conves",
				Vector3.new(-a[2], a[3], a[1]),
				Vector3.new(a[2], a[3], a[1]),
				Vector3.new(-b[2], b[3], b[1]),
				Vector3.new(b[2], b[3], b[1]),
				B.BRANCO
			)
		end
	end
	local p = s[1]
	casco:caixa("Popa", -4.1, 4.1, 1.9, p[3], p[1] - 0.3, p[1] + 0.05, cor)
	tri(casco, "Popa", Vector3.new(-4, 1.9, 14), Vector3.new(4, 1.9, 14), Vector3.new(0, 0.6, 14), fundo)
	-- cockpit: piso de madeira, painel, bancos e para-brisa
	local c = g:grupo("Cockpit")
	c:caixa("Piso", -4, 4, 2.5, 2.8, -2, 13.7, B.CLARA, Mat.boardwalk)
	c:caixa("Antepara", -4, 4, 2.8, 4, -2.2, -1.9, B.BRANCO)
	c:caixa("Antepara", -4.4, 4.4, 4, 5.2, -2.2, -1.9, B.BRANCO)
	c:caixa("Painel", 0.6, 3.8, 2.8, 5.7, -1.9, -0.7, L.ESCURO)
	c:enfeite("Tela", 1, 2.2, 5.05, 5.55, -0.72, -0.64, World.ciano, Mat.light)
	local v = em(c, 2.9, 5.1, -0.5)
	v:disco("Volante", 0, 0, 0, 1.4, 0.16, World.cinza)
	v:disco("Volante", 0, 0, 0.06, 1, 0.16, L.ESCURO)
	for _, x in { -2.3, 2.3 } do
		B.assento(c:caixa("Banco", x - 1.1, x + 1.1, 4, 4.5, 1.8, 3.9, faixa))
		c:caixa("Pe", x - 0.4, x + 0.4, 2.8, 4, 2.4, 3.2, World.cinzaClaro)
		c:caixa("Encosto", x - 1.1, x + 1.1, 4.5, 6.8, 3.6, 4, faixa)
	end
	B.assento(c:caixa("BancoDeTras", -3.8, 3.8, 2.8, 4.3, 10.6, 12.8, B.BRANCO))
	c:enfeite("Almofada", -3.7, 3.7, 4.3, 4.6, 10.7, 12.7, faixa)
	c:enfeite("Almofada", -3.7, 3.7, 4.6, 6.2, 12.4, 12.8, faixa)
	local vidro = c:em(CFrame.new(0, 5.3, -2.6) * CFrame.Angles(math.rad(28), 0, 0))
	vidro:vidro(-4.1, 4.1, 0, 2.5, -0.08, 0.08)
	for _, x in { -4.1, 0, 4.1 } do
		vidro:enfeite("Montante", x - 0.12, x + 0.12, 0, 2.6, -0.14, 0.14, World.cinzaClaro)
	end
	vidro:enfeite("Montante", -4.2, 4.2, 2.5, 2.7, -0.14, 0.14, World.cinzaClaro)
	-- guarda-mancebo e cunho da proa
	for _, k in { -1, 1 } do
		local a = Vector3.new(k * 3.6, 7.3, -8)
		local b = Vector3.new(k * 2, 7.8, -12.5)
		c:barra("Guarda", a, b, 0.16, 0.16, World.cinzaClaro)
		c:barra("Guarda", b, Vector3.new(0, 8.2, -15.2), 0.16, 0.16, World.cinzaClaro)
		c:barra("Guarda", Vector3.new(k * 3.6, 5.6, -8), a, 0.16, 0.16, World.cinzaClaro)
		c:barra("Guarda", Vector3.new(k * 2, 6.1, -12.5), b, 0.16, 0.16, World.cinzaClaro)
		L.motor(em(g, k * 1.6, 4.7, 14.2), L.ESCURO)
	end
	c:enfeite("Cunho", -0.7, 0.7, 6.5, 6.8, -13.2, -12.9, World.cinzaClaro)
end

-- Cinta do guincho que passa por baixo do casco na seção `n`; `y0`: a quilha; `topo`: a viga.
function L.cinta(o: Kit.Obra, n: number, y0: number, topo: number)
	local a = L.SECOES[n]
	local cor = World.amarelo
	for _, k in { -1, 1 } do
		local x = k * (a[2] + 0.35)
		local quina = Vector3.new(k * (a[4] + 0.3), y0 + a[5] - 0.2, 0)
		o:enfeite("Cinta", x - 0.08, x + 0.08, y0 + a[3], topo, -0.5, 0.5, cor)
		o:barra("Cinta", Vector3.new(x, y0 + a[3], 0), quina, 1, 0.16, cor)
		o:barra("Cinta", quina, Vector3.new(0, y0 + a[6] - 0.25, 0), 1, 0.16, cor)
		o:enfeite("Gancho", x - 0.35, x + 0.35, topo - 2.2, topo - 1.2, -0.6, 0.6, L.ESCURO)
	end
end

-- Cavalete de madeira, ao longo de x, com o apoio em `alto`.
function L.cavalete(o: Kit.Obra, meia: number, alto: number)
	o:caixa("Cavalete", -meia, meia, alto - 0.5, alto, -0.35, 0.35, B.VIGA)
	for _, x in { -meia + 0.4, meia - 0.4 } do
		for _, z in { -1, 1 } do
			o:barra("Perna", Vector3.new(x, alto - 0.3, 0), Vector3.new(x, 0, z), 0.4, 0.4, B.VIGA)
		end
	end
end

return L
