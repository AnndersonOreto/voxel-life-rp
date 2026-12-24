--!strict
-- Base jump (VOX-26): a plataforma de metal no topo da montanha, na beira do paredão, com a
-- prancha de salto por cima do vazio, o abrigo dos equipamentos e, lá embaixo no platô, o alvo de
-- pouso. Chega-se de carro pela Estrada do Pico ou a pé pela trilha.
--
-- Coordenadas: -Z é o lado do salto (sul); y = 0 no chão do topo; x = 0 no meio do lote.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local G = require(script.Parent.MontanhaPecas)
local Kit = require(script.Parent.Kit)
local Mapa = require(script.Parent.MontanhaMapa)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local GRADE = Enum.Material.DiamondPlate
local em = P.em

local B = {}

B.ALTURA = 212.1 -- o chão do topo, no mundo
B.CONVES = 10 -- altura da plataforma
B.PRANCHA = -25 -- z da ponta da prancha
B.MEIA = 3.6 -- meia largura da prancha

local PISO = World.cinzaClaro
local FERRO = G.FERRO
local AVISO = World.amarelo

-- Biruta: mastro com a manga listrada.
local function biruta(o: Kit.Obra, alto: number)
	local g = o:grupo("Biruta")
	g:coluna("Mastro", 0, 0, -1, alto, 0.4, World.quartzo)
	for i = 0, 4 do
		local d = 1.7 - i * 0.2
		local cor = if i % 2 == 0 then World.laranja else World.quartzo
		local a = Vector3.new(0.3 + i * 1.1, alto - 0.8 - i * 0.12, 0)
		local b = Vector3.new(0.3 + (i + 1) * 1.1, alto - 0.8 - (i + 1) * 0.12, 0)
		G.tubo(g, "Manga", a, b, d, cor, Style.Material.built, false)
	end
end

local function plataforma(o: Kit.Obra)
	local g = o:grupo("Plataforma")
	local h, m = B.CONVES, B.MEIA
	g:caixa("Conves", -8, 8, h - 0.6, h, 4, 20, PISO, GRADE)
	g:caixa("Prancha", -m, m, h - 0.6, h, B.PRANCHA, 4, PISO, GRADE)
	-- pilares, travas em X e as longarinas da prancha
	for _, x in { -7.4, 7.4 } do
		for _, z in { 4.6, 19.4 } do
			g:caixa("Pilar", x - 0.5, x + 0.5, -6, h - 0.6, z - 0.5, z + 0.5, FERRO)
			g:caixa("Sapata", x - 1.2, x + 1.2, -6, 0.3, z - 1.2, z + 1.2, World.pedra, Enum.Material.Concrete)
		end
		G.viga(g, "Trava", Vector3.new(x, 0.6, 4.6), Vector3.new(x, h - 1, 19.4), 0.35, 0.35, FERRO)
		G.viga(g, "Trava", Vector3.new(x, 0.6, 19.4), Vector3.new(x, h - 1, 4.6), 0.35, 0.35, FERRO)
	end
	for _, l in { -1, 1 } do
		local x = l * (m - 0.4)
		g:caixa("Longarina", x - 0.35, x + 0.35, h - 1.8, h - 0.6, B.PRANCHA + 0.6, 19, FERRO)
		-- a mão-francesa que segura a prancha no paredão
		G.viga(g, "MaoFrancesa", Vector3.new(x, -7, 5), Vector3.new(x, h - 1.6, -15), 0.9, 0.9, FERRO)
		for i = 0, 3 do
			local z = 2 - i * 4.6
			local y = -7 + (5 - z) / 20 * (h + 5.4)
			G.viga(g, "Trava", Vector3.new(x, y, z), Vector3.new(x, h - 1.4, z - 2), 0.3, 0.3, FERRO)
		end
	end
	for z = -14, 2, 5 do
		g:enfeite("Travessa", -m, m, h - 1.4, h - 0.9, z - 0.25, z + 0.25, FERRO)
	end
	-- guarda-corpo, aberto na escada e nos últimos studs da prancha
	local fim = B.PRANCHA + 6
	for _, t in
		{
			{ -8, 20, 8, 20 },
			{ -8, 4, -8, 20 },
			{ 8, 4, 8, 14.5 },
			{ 8, 19.5, 8, 20 },
			{ -8, 4, -m, 4 },
			{ m, 4, 8, 4 },
			{ -m, fim, -m, 4 },
			{ m, fim, m, 4 },
			{ 8, 19.5, 13, 19.5 },
			{ 8, 14.5, 13, 14.5 },
		}
	do
		G.corrimao(g, Vector3.new(t[1], h, t[2]), Vector3.new(t[3], h, t[4]), true)
	end
	-- faixa zebrada e a marca de salto na ponta
	for i = 0, 6 do
		local x = -m + i * (2 * m / 7)
		local cor = if i % 2 == 0 then AVISO else World.preto
		g:enfeite("Zebrado", x, x + 2 * m / 7, h, h + 0.05, fim - 0.6, fim + 0.6, cor)
	end
	g:enfeite("Borda", -m, m, h, h + 0.08, B.PRANCHA, B.PRANCHA + 0.7, World.vermelho)
	for _, l in { -1, 1 } do
		g:enfeite(
			"Pegada",
			l * 0.9 - 0.45,
			l * 0.9 + 0.45,
			h,
			h + 0.05,
			B.PRANCHA + 1.4,
			B.PRANCHA + 3.2,
			World.quartzo
		)
	end
	-- letreiro voltado para quem chega
	local t = em(g, 0, 0, 20.4, 180)
	t:letreiroGrande("BASE JUMP", 0, h - 2.4, 0, 14, 2.8, World.preto, AVISO)
	-- luzes: balizas nos cantos e na ponta
	local noite = g:grupo("Balizas")
	for _, q in { { -8, 4 }, { 8, 4 }, { -8, 20 }, { 8, 20 }, { -m, fim }, { m, fim } } do
		local l =
			noite:enfeite("Lampada", q[1] - 0.3, q[1] + 0.3, h + 3.4, h + 4, q[2] - 0.3, q[2] + 0.3, World.quartzo)
		PatioPecas.luz(l, 18, 0.7)
	end
	PatioPecas.noite(noite)
	biruta(em(g, -7, h, 5.4, 20), 12)
	g:ponto("salto", 0, h + 3, B.PRANCHA + 4, 0)
end

-- Abrigo com as mochilas de paraquedas e os capacetes.
local function abrigo(o: Kit.Obra)
	local g = em(o:grupo("Abrigo"), -17, 0, 17)
	g:caixa("Laje", -6, 6, -2, 0.3, -5, 5, World.pedra, Enum.Material.Concrete)
	for _, x in { -5.4, 5.4 } do
		for _, z in { -4.4, 4.4 } do
			g:caixa("Pilar", x - 0.3, x + 0.3, 0.3, if z < 0 then 10 else 8.8, z - 0.3, z + 0.3, FERRO)
		end
	end
	G.viga(g, "Telhado", Vector3.new(0, 10.6, -6), Vector3.new(0, 9, 6), 13.4, 0.5, World.vermelho, nil, true)
	g:caixa("Parede", -5.4, 5.4, 0.3, 8.8, 4.4, 4.8, World.cinza)
	g:caixa("Prateleira", -5, 5, 5.6, 5.9, 2.8, 4.4, FERRO)
	for i = 0, 4 do
		local x = -4 + i * 2
		local cor = ({ World.laranja, World.azulClaro, World.vermelho, World.lima, World.amarelo })[i + 1]
		g:caixa("Mochila", x - 0.75, x + 0.75, 2.6, 5, 3.3, 4.4, cor)
		g:enfeite("Alca", x - 0.6, x - 0.35, 2.8, 5, 3.2, 3.3, World.preto)
		g:enfeite("Alca", x + 0.35, x + 0.6, 2.8, 5, 3.2, 3.3, World.preto)
		g:coluna("Capacete", x, 3.6, 5.9, 6.7, 1.3, cor, false)
	end
	local banco = g:caixa("Banco", -4.6, 4.6, 1.6, 2, -0.8, 0.8, G.TORA, Enum.Material.Wood)
	banco:AddTag("Assento")
	for _, x in { -3.8, 3.8 } do
		g:caixa("Pe", x - 0.2, x + 0.2, 0.3, 1.6, -0.6, 0.6, FERRO)
	end
	local noite = g:grupo("Luz")
	PatioPecas.luz(noite:enfeite("Lampada", -1.4, 1.4, 9.1, 9.3, -0.3, 0.3, World.quartzo), 20, 0.6)
	PatioPecas.noite(noite)
end

-- O alvo de pouso no platô, com a biruta e um banco.
local function pouso(o: Kit.Obra)
	local g = o:grupo("Pouso")
	for i, d in { 24, 17.5, 11, 4.5 } do
		local cor = if i % 2 == 0 then World.quartzo else World.vermelho
		g:coluna("Alvo", 0, 0, -1.4, i * 0.06, d, cor)
	end
	biruta(em(g, 15, 0, -6, 200), 13)
	for _, x in { -15, 15 } do
		G.refletor(em(g, x, -0.1, 7, if x < 0 then 60 else -60), 34, 0.9)
	end
	local b = em(g, -17, 0, 0, 90)
	b:caixa("Banco", -3, 3, 1.6, 2, -0.8, 0.8, G.TORA, Enum.Material.Wood):AddTag("Assento")
	for _, x in { -2.4, 2.4 } do
		b:caixa("Pe", x - 0.25, x + 0.25, -1, 1.6, -0.6, 0.6, G.ESCURA, Enum.Material.Wood)
	end
	g:ponto("pouso", 0, 3, 0, 0)
end

function B.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	plataforma(o)
	local function solo(x: number, z: number): number
		local w = cf * Vector3.new(x, 0, z)
		return Mapa.solo(w.X, w.Z) - cf.Y
	end
	local nos = { Vector3.new(27, 0.15, 17), Vector3.new(10.5, B.CONVES, 17) }
	G.escadaria(o:grupo("Escada"), nos, { metal = true, largura = 5 }, solo)
	abrigo(o)
	-- o alvo fica no mundo, longe do lote
	pouso(Kit.nova(modelo, CFrame.new(Mapa.POUSO)))
end

function B.alvos(): { [string]: Vector3 }
	return {
		conves = Vector3.new(0, B.CONVES, 12),
		ponta = Vector3.new(0, B.CONVES, B.PRANCHA + 3),
		abrigo = Vector3.new(-17, 0.3, 14.4),
	}
end

function B.planta(): { [string]: any }
	return {
		construir = B.construir,
		semChao = true,
		natural = true,
		altura = B.ALTURA,
		-- terra batida em volta do alvo de pouso, para o mato não cobrir a pintura
		esculpir = function(_cf: CFrame, terrain: Terrain)
			local c = Mapa.POUSO
			for x = -16, 16, 4 do
				local meia = math.sqrt(18 ^ 2 - x ^ 2)
				local regiao = Region3.new(c + Vector3.new(x - 1, -10, -meia), c + Vector3.new(x + 1, 6, meia))
				for _, verde in { Enum.Material.Grass, Enum.Material.LeafyGrass } do
					terrain:ReplaceMaterial(regiao:ExpandToGrid(4), 4, verde, Enum.Material.Ground)
				end
			end
		end,
	}
end

return B
