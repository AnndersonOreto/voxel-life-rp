--!strict
-- Caminhões de enfeite da zona industrial (VOX-32), sem motor: baú, tanque e carro-forte.
-- Origem no chão, no meio do caminhão, com a frente em -Z. Os veículos de verdade (VOX-76)
-- podem usar estas medidas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local ESCURO = World.preto:Lerp(World.cinza, 0.35)
local ACO = World.pedra:Lerp(World.branco, 0.3)
local FAROL = World.betula:Lerp(World.branco, 0.5)

local T = {}

T.PISO_DO_BAU = 3.2 -- a mesma altura da doca

local function rodas(g: Kit.Obra, x: number, eixos: { number }, d: number)
	for _, s in { -1, 1 } do
		for _, z in eixos do
			local r = g.cf * CFrame.new(s * x, d / 2, z)
			Pecas.cilindro(g.pai, "Pneu", d, 1.3, r, World.preto, Mat.built, false)
			Pecas.cilindro(g.pai, "Calota", d * 0.55, 1.42, r, World.cinzaClaro, Mat.built, false)
			g:enfeite("ParaLama", s * x - 0.8, s * x + 0.8, d + 0.1, d + 0.4, z - d * 0.6, z + d * 0.6, ESCURO)
		end
	end
end

-- Cabine avançada, de z = -13 a -6,6.
local function cabine(g: Kit.Obra, cor: Color3)
	g:caixa("Cabine", -4, 4, 1.7, 5.4, -13, -6.6, cor)
	g:caixa("Cabine", -3.9, 3.9, 5.4, 9.8, -11.2, -6.6, cor)
	Pecas.cunha(
		g.pai,
		"ParaBrisa",
		Vector3.new(7.6, 3.8, 1.7),
		g.cf * CFrame.new(0, 7.3, -12.05),
		World.vidroEscuro,
		Mat.glass,
		true
	)
	g:enfeite("Quebrassol", -3.8, 3.8, 9.2, 9.6, -12, -11.2, ESCURO)
	g:enfeite("Janela", -3.96, 3.96, 6, 8.6, -10.6, -7.8, World.vidroEscuro, Mat.glass)
	g:enfeite("Grade", -2.5, 2.5, 2.6, 4.8, -13.1, -13, ESCURO)
	for i = 0, 2 do
		g:enfeite("Friso", -2.4, 2.4, 2.9 + i * 0.65, 3.1 + i * 0.65, -13.18, -13.1, ACO)
	end
	g:caixa("ParaChoque", -4.1, 4.1, 1, 2.2, -13.6, -12.8, World.cinza)
	for _, s in { -1, 1 } do
		g:enfeite("Farol", s * 3.2 - 0.55, s * 3.2 + 0.55, 2.7, 3.6, -13.1, -13, FAROL)
		g:enfeite("Retrovisor", s * 4.4 - 0.25, s * 4.4 + 0.25, 6, 8.2, -12, -11.6, ESCURO)
		g:enfeite("Degrau", s * 4 - 0.3, s * 4 + 0.3, 1.2, 1.5, -10.4, -8.4, ACO)
	end
end

-- Caminhão-baú de 26 studs. `aberto`: sem as portas de trás, para entrar pelo baú na doca.
function T.bau(o: Kit.Obra, cor: Color3, bau: Color3, faixa: Color3, aberto: boolean)
	local g = o:grupo("CaminhaoBau")
	local y = T.PISO_DO_BAU
	g:caixa("Chassi", -2.6, 2.6, 1.6, y - 0.3, -12, 12.8, ESCURO)
	cabine(g, cor)
	g:caixa("PisoDoBau", -4.2, 4.2, y - 0.3, y, -5.6, 13, World.abeto, Mat.boardwalk)
	g:caixa("Teto", -4.2, 4.2, 12, 12.3, -5.6, 13, bau)
	g:caixa("Frente", -4.2, 4.2, y, 12, -5.6, -5.3, bau)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 3.95, 4.2)
		g:caixa("Lado", a, b, y, 12, -5.3, 13, bau)
		a, b = P.lados(s, 4.2, 4.26)
		g:enfeite("Listra", a, b, 5, 6.2, -5.6, 13, faixa)
		g:enfeite("Listra", a, b, 6.6, 7, -5.6, 13, cor)
		g:enfeite("Lanterna", s * 3.4 - 0.5, s * 3.4 + 0.5, 2, 2.6, 13, 13.1, World.vermelho)
	end
	if not aberto then
		g:caixa("Portas", -3.95, 3.95, y, 12, 12.7, 13, bau)
		for _, x in { -2.8, -0.5, 0.5, 2.8 } do
			g:enfeite("Tranca", x - 0.1, x + 0.1, y + 0.2, 11.8, 13, 13.12, ACO)
		end
	end
	rodas(g, 3.5, { -10, 6.4, 10 }, 3.2)
	return g
end

-- Caminhão-tanque de 26 studs, com passarela e bocais em cima.
function T.tanque(o: Kit.Obra, cor: Color3, tanque: Color3, faixa: Color3)
	local g = o:grupo("CaminhaoTanque")
	g:caixa("Chassi", -2.6, 2.6, 1.6, 2.9, -12, 12.8, ESCURO)
	cabine(g, cor)
	local function deitado(nome: string, d: number, z0: number, z1: number, tom: Color3, colide: boolean)
		local cf = g.cf * CFrame.new(0, 6.7, (z0 + z1) / 2) * CFrame.Angles(0, math.pi / 2, 0)
		Pecas.cilindro(g.pai, nome, d, z1 - z0, cf, tom, Mat.built, colide)
	end
	deitado("Tanque", 7.6, -5.2, 12.4, tanque, true)
	deitado("Tampo", 6.6, -5.7, 12.9, tanque:Lerp(World.cinza, 0.3), false)
	for _, z in { -4.8, 0.2, 5.2, 10.2 } do
		deitado("Cinta", 7.8, z, z + 0.5, faixa, false)
	end
	for _, z in { -3.4, 3, 10 } do
		g:caixa("Berco", -3, 3, 2.9, 3.8, z - 0.4, z + 0.4, ESCURO)
	end
	g:caixa("Passarela", -1.1, 1.1, 10.4, 10.7, -4.6, 11.8, World.cinza)
	for _, z in { -2.4, 2.8, 8 } do
		g:coluna("Bocal", 0, z, 10.7, 11.3, 1.5, ACO, false)
	end
	for _, s in { -1, 1 } do
		g:enfeite("Guarda", s * 1.2 - 0.08, s * 1.2 + 0.08, 12, 12.2, -4.6, 11.8, ACO)
		for _, z in { -4.4, 3.6, 11.6 } do
			g:enfeite("Guarda", s * 1.2 - 0.08, s * 1.2 + 0.08, 10.5, 12, z - 0.08, z + 0.08, ACO)
		end
		g:enfeite("Lanterna", s * 2.8 - 0.5, s * 2.8 + 0.5, 2, 2.6, 12.8, 12.9, World.vermelho)
		g:enfeite("Escada", s * 0.7 - 0.08, s * 0.7 + 0.08, 2.4, 11, 13, 13.16, ACO)
	end
	for i = 0, 6 do
		g:enfeite("Escada", -0.7, 0.7, 3 + i * 1.1, 3.15 + i * 1.1, 13, 13.16, ACO)
	end
	-- losango de carga perigosa
	for _, s in { -1, 1 } do
		local l = g:em(CFrame.new(s * 3.9, 6.7, 3) * CFrame.Angles(0, 0, 0) * CFrame.Angles(math.rad(45), 0, 0))
		l:enfeite("Aviso", -0.1, 0.1, -0.9, 0.9, -0.9, 0.9, World.laranja)
	end
	rodas(g, 3.5, { -10, 6.4, 10 }, 3.2)
	return g
end

-- Carro-forte de 19 studs: blindado, de cantos chanfrados e vidros pequenos.
function T.forte(o: Kit.Obra, cor: Color3, faixa: Color3)
	local g = o:grupo("CarroForte")
	local tom = cor:Lerp(World.preto, 0.2)
	g:caixa("Chassi", -3.4, 3.4, 1.2, 2, -9, 9.2, ESCURO)
	g:caixa("Corpo", -4, 4, 2, 9.4, -4.6, 9.4, cor)
	g:caixa("Teto", -3.5, 3.5, 9.4, 9.9, -4.2, 9, tom)
	g:caixa("Capo", -3.7, 3.7, 2, 5.6, -9.4, -4.6, cor)
	Pecas.cunha(g.pai, "ParaBrisa", Vector3.new(7.4, 3.8, 2.4), g.cf * CFrame.new(0, 7.5, -5.8), cor, Mat.built, true)
	for _, s in { -1, 1 } do
		-- vidros grossos do para-brisa, em cima da rampa blindada
		local v = g:em(CFrame.new(s * 1.7, 7.6, -5.95) * CFrame.Angles(math.rad(32.3), 0, 0))
		v:enfeite("Vidro", -1.4, 1.4, -1.5, 1.6, -0.12, 0.12, World.vidroEscuro, Mat.glass)
		local a, b = P.lados(s, 4, 4.08)
		g:enfeite("Vidro", a, b, 6.4, 8.2, -3.8, -1.6, World.vidroEscuro, Mat.glass)
		g:enfeite("Listra", a, b, 4.4, 5.6, -4.6, 9.4, faixa)
		g:enfeite("Porta", a, b + 0.02, 2.2, 8.8, -0.9, -0.75, ESCURO)
		g:enfeite("Seteira", a, b + 0.04, 6.8, 7.3, 2.6, 4, ESCURO)
		g:enfeite("Seteira", a, b + 0.04, 6.8, 7.3, 6, 7.4, ESCURO)
		for i = 0, 5 do
			g:enfeite("Rebite", a, b + 0.06, 9, 9.2, -3.8 + i * 2.4, -3.6 + i * 2.4, tom)
		end
		g:enfeite("Farol", s * 2.8 - 0.5, s * 2.8 + 0.5, 3, 3.8, -9.5, -9.4, FAROL)
		g:enfeite("Lanterna", s * 3.3 - 0.4, s * 3.3 + 0.4, 2.4, 3.2, 9.4, 9.5, World.vermelho)
		g:enfeite("Retrovisor", s * 4.5 - 0.25, s * 4.5 + 0.25, 6, 7.6, -5, -4.6, ESCURO)
	end
	g:enfeite("Grade", -1.8, 1.8, 2.8, 4.8, -9.5, -9.4, ESCURO)
	g:caixa("ParaChoque", -4, 4, 1, 2.3, -10.2, -9.2, ESCURO)
	g:caixa("PortaDeTras", -2.2, 2.2, 2.4, 8.8, 9.4, 9.6, tom)
	g:enfeite("Tranca", -0.2, 0.2, 5, 6.2, 9.6, 9.8, ACO)
	g:enfeite("Giroflex", -1.4, 1.4, 9.9, 10.4, -2.6, -1.8, World.laranja)
	rodas(g, 3.3, { -6.4, 5.6 }, 3.3)
	return g
end

return T
