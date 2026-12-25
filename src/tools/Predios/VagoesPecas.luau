--!strict
-- Vagões de carga (VOX-33) e as peças de um pátio de trilhos: linha com dormentes, para-choque
-- de fim de linha e pórtico rolante. O vagão corre ao longo de x, com y = 0 no topo do trilho.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local I = require(script.Parent.IndustriaPecas)
local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em

local V = {}

V.COMPRIMENTO = 34
V.LARGURA = 8

local MEIO = V.COMPRIMENTO / 2
local ESCURO = I.ESCURO

local function deitado(o: Kit.Obra, nome: string, x0: number, x1: number, y: number, d: number, cor: Color3)
	Pecas.cilindro(o.pai, nome, d, x1 - x0, o.cf * CFrame.new((x0 + x1) / 2, y, 0), cor, Mat.built, true)
end

-- Chassi com dois truques de quatro rodas, engates e para-choques.
local function chassi(o: Kit.Obra)
	o:caixa("Chassi", -MEIO, MEIO, 2.6, 3.6, -3.6, 3.6, ESCURO)
	for _, s in { -1, 1 } do
		local x = s * (MEIO - 6)
		for _, l in { -1, 1 } do
			o:caixa("Truque", x - 4, x + 4, 1.1, 2.4, l * 3.2 - 0.3, l * 3.2 + 0.3, World.cinza)
			for _, r in { -2.6, 2.6 } do
				o:disco("Roda", x + r, 1.3, l * 2.6, 2.6, 0.6, World.cinza:Lerp(World.preto, 0.3))
				o:disco("Roda", x + r, 1.3, l * 3.6, 1, 0.3, World.pedra)
			end
		end
		local a, b = P.lados(s, MEIO, MEIO + 1.4)
		o:caixa("Engate", a, b, 2.5, 3.2, -0.5, 0.5, World.cinza)
	end
end

local function escada(o: Kit.Obra, x: number, z: number, y1: number)
	for y = 3.4, y1 - 0.6, 1.1 do
		o:enfeite("Escada", x - 0.7, x + 0.7, y, y + 0.16, z - 0.08, z + 0.08, World.cinzaClaro)
	end
	for _, l in { -0.7, 0.7 } do
		o:enfeite("Escada", x + l - 0.08, x + l + 0.08, 3.2, y1, z - 0.08, z + 0.08, World.cinzaClaro)
	end
end

-- Vagão fechado, de porta corrediça.
function V.fechado(o: Kit.Obra, cor: Color3)
	local g = o:grupo("Vagao")
	chassi(g)
	local lado = cor:Lerp(World.preto, 0.2)
	g:caixa("Caixa", -MEIO, MEIO, 3.6, 12, -4, 4, cor)
	g:caixa("Teto", -MEIO - 0.3, MEIO + 0.3, 12, 12.5, -4.2, 4.2, lado)
	g:enfeite("Passadico", -MEIO, MEIO, 12.5, 12.7, -0.8, 0.8, World.cinzaClaro)
	for _, l in { -1, 1 } do
		local a, b = P.lados(l, 4, 4.18)
		for x = -MEIO + 1.6, MEIO - 1.5, 2.8 do
			if math.abs(x) > 4.6 then
				g:enfeite("Nervura", x - 0.25, x + 0.25, 3.8, 11.8, a, b, lado)
			end
		end
		a, b = P.lados(l, 4, 4.35)
		g:enfeite("Porta", -4, 4, 3.8, 11.4, a, b, cor:Lerp(World.branco, 0.12))
		g:enfeite("Trilho", -4.4, 8.4, 11.4, 11.8, a, b, World.cinza)
		a, b = P.lados(l, 4.35, 4.5)
		g:enfeite("Tranca", -0.2, 0.2, 4.6, 10.6, a, b, World.cinzaClaro)
		escada(g, l * (MEIO - 1.4), l * 4.25, 12)
	end
end

-- Vagão de minério: caçamba aberta, de lados inclinados, cheia até a borda.
function V.minerio(o: Kit.Obra, cor: Color3, carga: Color3)
	local g = o:grupo("Vagao")
	chassi(g)
	g:caixa("Fundo", -MEIO + 1, MEIO - 1, 3.6, 4.4, -2.6, 2.6, cor)
	for _, l in { -1, 1 } do
		I.viga(g, "Lado", Vector3.new(0, 4, l * 2.6), Vector3.new(0, 11, l * 4), V.COMPRIMENTO - 1.4, 0.4, cor)
		local a, b = P.lados(l, 3.7, 4.3)
		g:caixa("Borda", -MEIO + 0.5, MEIO - 0.5, 10.8, 11.3, a, b, cor:Lerp(World.preto, 0.25))
		for x = -MEIO + 2, MEIO - 1.9, 3.8 do
			g:barra(
				"Costela",
				Vector3.new(x, 3.8, l * 2.9),
				Vector3.new(x, 10.9, l * 4.25),
				0.4,
				0.4,
				cor:Lerp(World.preto, 0.25)
			)
		end
		local c, d = P.lados(l, MEIO - 0.9, MEIO - 0.5)
		g:caixa("Ponta", c, d, 3.6, 11.3, -3.8, 3.8, cor)
	end
	local s = Random.new(71)
	g:caixa("Carga", -MEIO + 1, MEIO - 1, 8.6, 10, -3.5, 3.5, carga)
	for i = 0, 9 do
		local c = g:em(
			CFrame.new(-MEIO + 3 + i * 3.1, 10, s:NextNumber(-1, 1))
				* CFrame.Angles(s:NextNumber(-0.4, 0.4), s:NextNumber(0, 3), s:NextNumber(-0.4, 0.4))
		)
		c:enfeite("Carga", -1.9, 1.9, -1, 1, -2, 2, carga:Lerp(World.cinza, (i % 3) * 0.12))
	end
end

-- Vagão-tanque.
function V.tanque(o: Kit.Obra, cor: Color3, faixa: Color3)
	local g = o:grupo("Vagao")
	chassi(g)
	deitado(g, "Tanque", -MEIO + 1.6, MEIO - 1.6, 7.6, 7.6, cor)
	deitado(g, "Tampo", -MEIO + 1, MEIO - 1, 7.6, 6.4, cor:Lerp(World.cinza, 0.3))
	for _, x in { -10, 10 } do
		deitado(g, "Cinta", x - 0.4, x + 0.4, 7.6, 7.8, faixa)
		g:caixa("Berco", x - 0.8, x + 0.8, 3.6, 5, -3, 3, ESCURO)
	end
	g:coluna("Boca", 0, 0, 11, 12.4, 3, cor)
	g:coluna("Boca", 0, 0, 12.4, 12.8, 3.4, faixa, false)
	g:caixa("Passadico", -5, 5, 11.4, 11.6, -2.6, 2.6, World.cinzaClaro, Enum.Material.DiamondPlate)
	for _, l in { -1, 1 } do
		escada(g, 0, l * 4, 11.6)
	end
end

-- Prancha com um ou dois contêineres.
function V.prancha(o: Kit.Obra, cores: { Color3 })
	local g = o:grupo("Vagao")
	chassi(g)
	g:caixa("Prancha", -MEIO, MEIO, 3.6, 4, -4, 4, World.cinza)
	for i, cor in cores do
		local x = if #cores == 1 then 0 else (i * 2 - 3) * 8.2 -- 20 studs não cabem em dobro: encurta
		local c = em(g, x, 4, 0, 90)
		if #cores == 1 then
			I.conteiner(c, cor)
		else
			c:caixa("Caixa", -4, 4, 0, 8.4, -7.8, 7.8, cor)
			for z = -7, 7, 2 do
				for _, l in { -1, 1 } do
					local a, b = P.lados(l, 4, 4.14)
					c:enfeite("Frisos", a, b, 0.4, 8, z - 0.4, z + 0.4, cor:Lerp(World.preto, 0.18))
				end
			end
		end
	end
end

-- Trilhos de x0 a x1 sobre a pedra, com um para-choque em cada ponta. y = 0: topo do trilho.
function V.linha(o: Kit.Obra, x0: number, x1: number, bitola: number)
	local g = o:grupo("Desvio")
	g:caixa("Lastro", x0 - 3, x1 + 3, -2.6, -0.8, -5.9, 5.9, World.pedra, Mat.ballast)
	for x = x0, x1, 5 do
		g:caixa("Dormente", x - 0.6, x + 0.6, -0.9, -0.5, -4, 4, World.abeto)
	end
	for _, l in { -1, 1 } do
		local z = l * bitola / 2
		g:caixa("Trilho", x0 - 1, x1 + 1, -0.5, 0, z - 0.3, z + 0.3, World.cinzaClaro)
	end
	for _, q in { { x0, 1 }, { x1, -1 } } do
		local p = em(g, q[1], 0, 0, if q[2] == 1 then 0 else 180)
		for _, z in { -2.5, 2.5 } do
			p:barra("ParaChoque", Vector3.new(-1, -0.4, z), Vector3.new(1.6, 3, z), 0.6, 0.6, World.cinza)
			p:caixa("ParaChoque", 1.3, 1.9, -0.5, 3.2, z - 0.3, z + 0.3, World.cinza)
		end
		for i = 0, 5 do
			local cor = if i % 2 == 0 then World.vermelho else World.branco
			p:caixa("ParaChoque", 1.4, 2.2, 2.2, 3.6, -3.6 + i * 1.2, -2.4 + i * 1.2, cor)
		end
	end
end

-- Pórtico rolante: corre ao longo de x, com as pernas em z0 e z1. `carga`: x e z do contêiner
-- pendurado. y = 0 é o piso do pátio.
function V.portico(o: Kit.Obra, z0: number, z1: number, alto: number, carga: number, cor: Color3)
	local g = o:grupo("Portico")
	for _, z in { z0, z1 } do
		g:caixa("Base", -9, 9, 1.2, 2.4, z - 0.9, z + 0.9, cor)
		for _, x in { -7.4, 7.4 } do
			g:disco("Roda", x, 0.8, z, 1.6, 1, ESCURO)
			I.viga(g, "Perna", Vector3.new(x, 2.2, z), Vector3.new(math.sign(x) * 3.4, alto, z), 1.2, 1.2, cor)
		end
		g:barra("Travessa", Vector3.new(-6, alto * 0.42, z), Vector3.new(6, alto * 0.42, z), 0.7, 0.7, cor)
	end
	local a, b = math.min(z0, z1) - 6, math.max(z0, z1) + 1.6
	for _, x in { -3.2, 3.2 } do
		g:caixa("Ponte", x - 0.8, x + 0.8, alto, alto + 2.4, a, b, cor)
	end
	for z = a + 0.6, b, 6 do
		g:enfeite("Travessa", -2.4, 2.4, alto + 0.4, alto + 1.2, z - 0.3, z + 0.3, cor)
	end
	-- carro, cabos, espalhador e o contêiner no ar
	g:caixa("Carro", -4.4, 4.4, alto + 2.4, alto + 4.4, carga - 2.6, carga + 2.6, ESCURO)
	local y = alto - 11
	for _, x in { -1.6, 1.6 } do
		for _, z in { carga - 1.6, carga + 1.6 } do
			g:enfeite("Cabo", x - 0.08, x + 0.08, y, alto + 2.4, z - 0.08, z + 0.08, World.preto)
		end
	end
	g:caixa("Espalhador", -8, 8, y - 0.8, y, carga - 3, carga + 3, World.amarelo)
	I.conteiner(em(g, 0, y - 9.2, carga, 90), World.azul:Lerp(World.cinza, 0.25))
	-- cabine do operador e a escada de uma das pernas
	g:caixa("Cabine", 4.4, 8.4, alto - 4.4, alto, z1 - 7, z1 - 2.6, World.quartzo)
	g:enfeite("Vidro", 4.3, 8.5, alto - 3.4, alto - 1, z1 - 7.1, z1 - 3.4, World.azulClaro, Mat.glass)
	for i = 0, 3 do
		g:enfeite("Zebra", -9 + i * 5, -6.6 + i * 5, 1.3, 2.3, z1 + 0.9, z1 + 0.95, ESCURO)
	end
end

return V
