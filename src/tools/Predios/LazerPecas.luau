--!strict
-- Peças dos lugares de lazer da praia (VOX-27): peixes, caixas de pescado, aquário, cozinha
-- profissional, sanitários, treliças, luz colorida e cordas de fila. y = 0 é o piso.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local B = require(script.Parent.PraiaPecas)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local P = require(script.Parent.PrefeituraPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light
local em = P.em

local L = {}

L.ACO = World.cinzaClaro:Lerp(World.quartzo, 0.3)
L.ESCURO = World.preto:Lerp(World.cinza, 0.45)
L.PEIXES = {
	World.azulClaro:Lerp(World.cinzaClaro, 0.5),
	World.vermelho:Lerp(World.quartzo, 0.35),
	World.cinzaClaro,
	World.laranja:Lerp(World.quartzo, 0.2),
	World.azul:Lerp(World.cinzaClaro, 0.45),
}

---------------------------------------------------------------------------------------------
-- Peixe

-- Peixe deitado ao longo de x, com `c` de comprimento.
function L.peixe(o: Kit.Obra, c: number, tom: number)
	local cor = L.PEIXES[tom % #L.PEIXES + 1]
	local h = c * 0.13
	o:enfeite("Peixe", -c * 0.4, c * 0.25, 0, h, -c * 0.14, c * 0.14, cor)
	o:enfeite("Peixe", -c * 0.52, -c * 0.4, 0, h * 0.8, -c * 0.09, c * 0.09, cor:Lerp(World.preto, 0.15))
	o:enfeite("Cauda", c * 0.25, c * 0.48, 0, h * 0.6, -c * 0.18, c * 0.18, cor:Lerp(World.preto, 0.1))
end

-- Caixa plástica com gelo e peixes.
function L.caixaDePeixe(o: Kit.Obra, cor: Color3, tom: number, cheia: boolean?)
	o:caixa("CaixaDePescado", -1.6, 1.6, 0, 1, -1.1, 1.1, cor)
	o:enfeite("Borda", -1.7, 1.7, 0.85, 1.05, -1.2, 1.2, cor:Lerp(World.preto, 0.18))
	if cheia ~= false then
		o:enfeite("Gelo", -1.45, 1.45, 1.05, 1.2, -0.95, 0.95, World.quartzo:Lerp(World.azulClaro, 0.12))
		for i, z in { -0.5, 0.45 } do
			L.peixe(em(o, 0, 1.2, z, i * 6), 2.5, tom + i)
		end
	end
end

function L.pilhaDeCaixas(o: Kit.Obra, n: number, cor: Color3, tom: number)
	for i = 0, n - 1 do
		L.caixaDePeixe(
			em(o, 0, i * 1.08, 0),
			if i % 2 == 0 then cor else cor:Lerp(World.quartzo, 0.25),
			tom + i,
			i == n - 1
		)
	end
end

-- Banca de peixe: tampo inclinado de gelo, com o pescado à mostra (frente em -Z).
function L.banca(o: Kit.Obra, largura: number, tom: number)
	local m = largura / 2
	o:caixa("Banca", -m, m, 0, 2.6, -1.8, 1.8, World.quartzo)
	o:enfeite("Faixa", -m - 0.03, m + 0.03, 1.9, 2.3, -1.86, 1.8, World.ciano)
	local g = o:em(CFrame.new(0, 2.7, 0) * CFrame.Angles(math.rad(-9), 0, 0))
	g:caixa("GeloDaBanca", -m, m, -0.3, 0.2, -1.8, 1.8, World.quartzo:Lerp(World.azulClaro, 0.1))
	local n = math.floor(largura / 2.6)
	for i = 0, n - 1 do
		local x = -m + (i + 0.5) * largura / n
		for k, z in { -1.1, 0, 1.1 } do
			L.peixe(em(g, x, 0.2, z, (i * 5 + k * 9) % 14 - 7), 2.2 + (i + k) % 2 * 0.3, tom + i + k * 2)
		end
	end
	for _, x in { -m + 0.15, m - 0.15 } do
		o:enfeite("Aba", x - 0.15, x + 0.15, 2.4, 3.5, -1.8, 1.8, L.ACO)
	end
end

-- Aquário grande, visto dos dois lados: areia, plantas, pedras e peixes.
function L.aquario(
	o: Kit.Obra,
	largura: number,
	base: number,
	alto: number,
	fundo: number,
	cor: Color3,
	semente: number
)
	local m, f = largura / 2, fundo / 2
	local s = Random.new(semente)
	o:caixa("Movel", -m, m, 0, base, -f, f, cor)
	o:caixa("Tampa", -m, m, base + alto, base + alto + 0.7, -f, f, cor)
	local v = o:vidro(-m + 0.1, m - 0.1, base, base + alto, -f + 0.1, f - 0.1)
	v.Color = World.azulClaro
	v.Transparency = 0.68
	for _, x in { -m + 0.15, m - 0.15 } do
		for _, z in { -f + 0.15, f - 0.15 } do
			o:enfeite("Quina", x - 0.15, x + 0.15, base, base + alto, z - 0.15, z + 0.15, cor)
		end
	end
	o:enfeite("Areia", -m + 0.3, m - 0.3, base, base + 0.4, -f + 0.3, f - 0.3, World.arenito)
	for i = 1, math.floor(largura / 1.6) do
		local x = -m + i * 1.5 + s:NextNumber(-0.3, 0.3)
		local z = s:NextNumber(-f * 0.5, f * 0.5)
		if x > m - 0.6 then
			break
		elseif i % 3 == 0 then
			o:enfeite("Coral", x - 0.5, x + 0.5, base + 0.3, base + s:NextNumber(1, 1.8), z - 0.4, z + 0.4, World.rosa)
		else
			local h = s:NextNumber(1.4, alto * 0.7)
			o:enfeite("Alga", x - 0.12, x + 0.12, base + 0.3, base + h, z - 0.2, z + 0.2, World.folha)
			o:enfeite("Alga", x + 0.3, x + 0.5, base + 0.3, base + h * 0.7, z - 0.1, z + 0.3, World.lima)
		end
	end
	local cores = { World.laranja, World.amarelo, World.azul, World.rosa, World.lima, World.vermelho }
	for i = 1, math.floor(largura) do
		local x, z = s:NextNumber(-m + 1, m - 1), s:NextNumber(-f * 0.55, f * 0.55)
		local g = em(o, x, base + s:NextNumber(1.2, alto - 0.6), z, s:NextInteger(0, 1) * 180 + s:NextNumber(-20, 20))
		local c = cores[i % #cores + 1]
		g:enfeite("PeixeVivo", -0.45, 0.3, -0.25, 0.25, -0.1, 0.1, c)
		g:enfeite("PeixeVivo", 0.3, 0.6, -0.32, 0.32, -0.05, 0.05, c:Lerp(World.quartzo, 0.4))
	end
	o:luminaria(0, base + alto - 0.05, 0, largura - 1, 0.5, 14, 0.5, true)
end

---------------------------------------------------------------------------------------------
-- Cozinha de restaurante

-- Linha de fogões com coifa; quem cozinha fica em -Z.
function L.fogoes(o: Kit.Obra, largura: number, teto: number)
	local m = largura / 2
	o:caixa("Fogao", -m, m, 0, 3.1, -1.5, 1.5, L.ACO)
	local n = math.floor(largura / 3)
	for i = 0, n - 1 do
		local x = -m + (i + 0.5) * largura / n
		o:enfeite("Forno", x - 1.15, x + 1.15, 0.7, 2.3, -1.58, -1.5, World.preto)
		o:enfeite("Puxador", x - 1, x + 1, 2.4, 2.55, -1.8, -1.55, World.branco)
		for _, z in { -0.7, 0.6 } do
			o:coluna("Boca", x, z, 3.1, 3.22, 1.3, World.preto, false)
		end
		if i % 2 == 0 then
			o:coluna("Panela", x, 0.6, 3.22, 4.4, 1.4, World.cinza, false)
		else
			o:coluna("Frigideira", x, -0.7, 3.22, 3.5, 1.5, World.preto, false)
			o:enfeite("Cabo", x - 0.1, x + 0.1, 3.35, 3.48, -2.6, -1.4, World.preto)
		end
	end
	o:caixa("Coifa", -m - 0.4, m + 0.4, 7.6, 8.8, -2, 1.7, L.ACO, Mat.built, false)
	o:caixa("Coifa", -m * 0.6, m * 0.6, 8.8, teto, -0.9, 1.2, L.ACO, Mat.built, false)
	o:luminaria(0, 7.6, -0.2, largura - 2, 0.6, 13, 0.4, true)
end

-- Bancada de inox com prateleira, tábua e o que se está preparando.
function L.bancada(o: Kit.Obra, largura: number, tom: number)
	local m = largura / 2
	o:caixa("Tampo", -m, m, 2.9, 3.2, -1.4, 1.4, L.ACO)
	o:caixa("Prateleira", -m + 0.2, m - 0.2, 0.8, 1, -1.2, 1.2, L.ACO)
	for _, x in { -m + 0.25, m - 0.25 } do
		for _, z in { -1.2, 1.2 } do
			o:caixa("Pe", x - 0.15, x + 0.15, 0, 2.9, z - 0.15, z + 0.15, World.cinza)
		end
	end
	for i = 0, math.floor(largura / 2.6) - 1 do
		local x = -m + 1.4 + i * 2.6
		o:enfeite("Tabua", x - 0.9, x + 0.9, 3.2, 3.32, -0.8, 0.6, World.betula)
		if (i + tom) % 2 == 0 then
			L.peixe(em(o, x, 3.32, -0.1), 1.8, tom + i)
		else
			for k = 0, 2 do
				local cor = ({ World.vermelho, World.lima, World.laranja })[(k + tom) % 3 + 1]
				o:enfeite("Legume", x - 0.7 + k * 0.5, x - 0.3 + k * 0.5, 3.32, 3.7, -0.3, 0.1, cor)
			end
		end
		o:coluna("Tigela", x, 0, 1, 1.7, 1.2, World.quartzo, false)
	end
end

function L.geladeiras(o: Kit.Obra, n: number)
	for i = 0, n - 1 do
		local x = (i - (n - 1) / 2) * 4.1
		o:caixa("Geladeira", x - 2, x + 2, 0.3, 8.4, -1.4, 1.4, L.ACO)
		for _, s in { -1, 1 } do
			o:enfeite("Porta", x + s * 0.98 - 0.94, x + s * 0.98 + 0.94, 0.6, 8.1, -1.5, -1.4, World.branco)
			o:enfeite("Puxador", x + s * 0.3 - 0.08, x + s * 0.3 + 0.08, 3.4, 5.8, -1.75, -1.5, World.cinza)
		end
	end
end

---------------------------------------------------------------------------------------------
-- Sanitários

-- Mobília de um banheiro de x0 a x1 e de z0 (porta) a z1: cabines no fundo e pias na parede de
-- `lado` (-1: em x0).
function L.sanitario(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number, cor: Color3, lado: number)
	local n = math.max(1, math.floor((x1 - x0) / 4.4))
	local w = (x1 - x0) / n
	for i = 0, n - 1 do
		local x = x0 + (i + 0.5) * w
		M.vaso(em(o, x, 0, z1 - 1.2))
		if i > 0 then
			o:caixa("Divisoria", x0 + i * w - 0.12, x0 + i * w + 0.12, 0.6, 7, z1 - 5, z1, cor)
		end
		o:caixa("Divisoria", x - w / 2, x - 1.5, 0.6, 7, z1 - 5.2, z1 - 5, cor)
		o:caixa("Divisoria", x + 1.5, x + w / 2, 0.6, 7, z1 - 5.2, z1 - 5, cor)
	end
	local fundo = z1 - z0 - 10 -- a folha da porta abre para dentro
	if fundo > 2.6 then
		local p = em(o, if lado < 0 then x0 else x1, 0, z0 + 4.2 + fundo / 2, if lado < 0 then -90 else 90)
		local m = fundo / 2 - 0.2
		p:caixa("Bancada", -m, m, 2.5, 3, -1.8, 0, World.quartzo, Enum.Material.Marble)
		for i = 0, math.max(1, math.floor(fundo / 3)) - 1 do
			local x = -m + (i + 0.5) * m * 2 / math.max(1, math.floor(fundo / 3))
			p:enfeite("Cuba", x - 0.7, x + 0.7, 3, 3.3, -1.5, -0.4, World.branco)
			p:enfeite("Torneira", x - 0.07, x + 0.07, 3, 4, -0.35, -0.2, World.cinzaClaro)
		end
		local e = p:enfeite("Espelho", -m, m, 4.2, 7.6, -0.12, -0.02, World.vidro, Mat.glass)
		e.Reflectance = 0.25
	end
end

---------------------------------------------------------------------------------------------
-- Festa

-- Ponto de luz colorida, sempre aceso (interior).
function L.luzDeCor(o: Kit.Obra, x: number, y: number, z: number, cor: Color3, alcance: number, brilho: number)
	local p = o:enfeite("LuzDeCor", x - 0.5, x + 0.5, y - 0.6, y, z - 0.5, z + 0.5, cor, LUZ)
	local luz = Instance.new("PointLight")
	luz.Range = alcance
	luz.Brightness = brilho
	luz.Color = cor:Lerp(World.branco, 0.2)
	luz.Parent = p
end

-- Treliça de alumínio entre dois pontos.
function L.trelica(o: Kit.Obra, a: Vector3, b: Vector3, lado: number, cor: Color3)
	local d = (b - a).Unit
	local up = if math.abs(d.Y) > 0.9 then Vector3.zAxis else Vector3.yAxis
	local r = d:Cross(up).Unit
	local u = r:Cross(d).Unit
	local m = lado / 2
	for _, q in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do
		local fora = r * q[1] * m + u * q[2] * m
		B.viga(o, "Trelica", a + fora, b + fora, 0.3, 0.3, cor)
	end
	local c = (b - a).Magnitude
	local n = math.max(1, math.floor(c / (lado * 1.6) + 0.5))
	for i = 0, n - 1 do
		local p, q = a + d * (c * i / n), a + d * (c * (i + 1) / n)
		local s = if i % 2 == 0 then 1 else -1
		B.viga(o, "Trelica", p + r * m * s + u * m, q - r * m * s + u * m, 0.16, 0.16, cor)
		B.viga(o, "Trelica", p + r * m * s - u * m, q - r * m * s - u * m, 0.16, 0.16, cor)
	end
end

-- Refletor pendurado, com o facho para baixo e para a frente (-Z).
function L.refletor(o: Kit.Obra, cor: Color3)
	o:enfeite("Garra", -0.15, 0.15, -0.6, 0.4, -0.15, 0.15, L.ESCURO)
	local g = o:em(CFrame.new(0, -1, 0) * CFrame.Angles(math.rad(38), 0, 0))
	g:enfeite("Refletor", -0.65, 0.65, -0.65, 0.65, -1, 0.7, L.ESCURO)
	g:enfeite("Lente", -0.5, 0.5, -0.5, 0.5, -1.08, -1, cor, LUZ)
end

-- Caixa de som em pé (frente em -Z).
function L.som(o: Kit.Obra, largura: number, alto: number, fundo: number)
	local m = largura / 2
	o:caixa("Som", -m, m, 0, alto, -fundo / 2, fundo / 2, L.ESCURO)
	local d = largura * 0.72
	local n = math.max(1, math.floor(alto / (d + 0.4)))
	for i = 0, n - 1 do
		local y = (i + 0.5) * alto / n
		o:disco("Cone", 0, y, -fundo / 2 - 0.05, d, 0.12, World.cinza)
		o:disco("Cone", 0, y, -fundo / 2 - 0.1, d * 0.4, 0.14, World.preto)
	end
end

-- Mesa de DJ com dois pratos; quem toca fica em +Z.
function L.mesaDeDj(o: Kit.Obra, largura: number, cor: Color3)
	local m = largura / 2
	o:caixa("MesaDeDj", -m, m, 0, 3.4, -1.3, 1, L.ESCURO)
	o:enfeite("Led", -m + 0.2, m - 0.2, 0.4, 3, -1.42, -1.3, cor, LUZ)
	for i = 1, math.floor(largura / 1.4) do
		local x = -m + i * 1.4
		o:enfeite("Risco", x - 0.1, x + 0.1, 0.4, 3, -1.48, -1.42, L.ESCURO)
	end
	for _, x in { -m * 0.55, m * 0.55 } do
		o:enfeite("Prato", x - 1, x + 1, 3.4, 3.65, -0.9, 0.8, World.cinza)
		o:coluna("Disco", x, -0.05, 3.65, 3.75, 1.5, World.preto, false)
		o:coluna("Disco", x, -0.05, 3.75, 3.79, 0.5, cor, false)
	end
	o:enfeite("Mixer", -0.8, 0.8, 3.4, 3.8, -0.8, 0.7, World.preto)
	for i = 0, 3 do
		o:enfeite("Botao", -0.6 + i * 0.36, -0.42 + i * 0.36, 3.8, 3.9, -0.4, 0.3, B.VIVAS[i + 1], LUZ)
	end
	o:enfeite("Notebook", -0.9, 0.9, 4.6, 5.8, -0.9, -0.8, World.cinzaClaro)
	o:enfeite("Suporte", -0.1, 0.1, 3.8, 4.6, -0.9, -0.8, World.cinza)
end

-- Fila com cordas: pilares dourados de z0 a z1, na linha x.
function L.corda(o: Kit.Obra, x: number, z0: number, z1: number)
	local n = math.max(1, math.floor((z1 - z0) / 4 + 0.5))
	for i = 0, n do
		local z = z0 + (z1 - z0) * i / n
		o:coluna("Pedestal", x, z, 0, 0.2, 1.2, World.latao, false)
		o:coluna("Pedestal", x, z, 0.2, 3, 0.25, World.latao)
		o:enfeite("Bola", x - 0.22, x + 0.22, 3, 3.4, z - 0.22, z + 0.22, World.latao)
		if i < n then
			local a, b = Vector3.new(x, 2.8, z), Vector3.new(x, 2.8, z + (z1 - z0) / n)
			local meio = a:Lerp(b, 0.5) - Vector3.yAxis * 0.7
			B.viga(o, "Corda", a, meio, 0.25, 0.25, World.vermelho)
			B.viga(o, "Corda", meio, b, 0.25, 0.25, World.vermelho)
		end
	end
end

return L
