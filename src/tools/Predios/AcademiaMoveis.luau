--!strict
-- Peças da Academia (VOX-29): catracas, espelho, placas e o halter da marca, mais os aparelhos de
-- enfeite do jardim da casa vigiada (CasaJardim). Os aparelhos em que se treina são do módulo Gym.
-- Origem no piso, no meio da peça, com a frente em -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local P = require(script.Parent.PrefeituraPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light

local A = {}

A.LARANJA = World.laranja
A.GRAFITE = World.preto:Lerp(World.cinza, 0.4)
A.PAREDE = World.quartzo:Lerp(World.cinzaClaro, 0.25)
A.BORRACHA = World.cinza:Lerp(World.pedra, 0.4)
A.MADEIRA = World.betula:Lerp(World.carvalho, 0.45)

local em = P.em
local LARANJA, GRAFITE = A.LARANJA, A.GRAFITE
local ACO, PRETO = World.pedra, World.preto

function A.placa(o: Kit.Obra, texto: string, x: number, y: number, z: number, graus: number, largura: number)
	em(o, x, y, z, graus):letreiro(texto, 0, 0, 0, largura, 1.4, LARANJA, World.preto)
end

-- Ponto de treino: `aparelho` diz qual é.
function A.treino(o: Kit.Obra, aparelho: string, x: number, z: number, graus: number?, alto: number?)
	o:ponto("treino", x, 3 + (alto or 0), z, graus):SetAttribute("aparelho", aparelho)
end

-- Halter grande de enfeite (letreiro e parede), ao longo de x, de frente para -Z.
function A.halter(o: Kit.Obra, comprimento: number, altura: number, cor: Color3, barra: Color3)
	local m = comprimento / 2
	o:enfeite("Halter", -m * 0.55, m * 0.55, -altura * 0.09, altura * 0.09, -0.5, -0.1, barra)
	for _, s in { -1, 1 } do
		for i, t in { { 0.55, 0.72, 1 }, { 0.74, 0.88, 0.74 }, { 0.9, 1, 0.4 } } do
			local a, b = P.lados(s, m * t[1], m * t[2])
			local h = altura / 2 * t[3]
			o:enfeite("Halter", a, b, -h, h, -0.6 + i * 0.05, 0, cor)
		end
	end
end

---------------------------------------------------------------------------------------------
-- Cardio

function A.esteira(o: Kit.Obra)
	H.esteira(o)
	A.treino(o, "esteira", 0, -0.6, 180, 0.6)
end

-- Bicicleta ergométrica: quem pedala olha para +Z. `spinning`: sem painel nem ponto próprio.
function A.bicicleta(o: Kit.Obra, spinning: boolean)
	o:enfeite("Base", -1.1, 1.1, 0, 0.3, -2.2, -1.8, PRETO)
	o:enfeite("Base", -1.1, 1.1, 0, 0.3, 1.9, 2.3, PRETO)
	o:caixa("Quadro", -0.25, 0.25, 0.3, 0.7, -2, 2.1, GRAFITE)
	o:enfeite("Quadro", -0.2, 0.2, 0.7, 3.2, -1.3, -0.9, GRAFITE)
	o:enfeite("Selim", -0.55, 0.55, 3.2, 3.5, -1.9, -0.5, PRETO)
	o:enfeite("Quadro", -0.2, 0.2, 0.7, 3.8, 1.2, 1.6, GRAFITE)
	o:enfeite("Guidao", -0.9, 0.9, 3.8, 4, 0.8, 1.5, PRETO)
	Pecas.cilindro(o.pai, "Roda", 2.1, 0.3, o.cf * CFrame.new(0, 1.4, 1.2), LARANJA, Mat.built, false)
	for _, s in { -1, 1 } do
		o:enfeite("Pedal", s * 0.5 - 0.2, s * 0.5 + 0.2, 1.3 + s * 0.4, 1.45 + s * 0.4, -0.2, 0.4, PRETO)
	end
	if not spinning then
		o:enfeite("Painel", -0.7, 0.7, 4, 5, 1.5, 1.7, PRETO)
		o:enfeite("Painel", -0.5, 0.5, 4.2, 4.8, 1.45, 1.5, World.lima, LUZ)
		A.treino(o, "bicicleta", -1.9, -0.6, 180)
	end
end

---------------------------------------------------------------------------------------------
-- Musculação

local function anilhas(o: Kit.Obra, x: number, y: number, z: number, d: number)
	for _, s in { -1, 1 } do
		for i = 0, 1 do
			local cf = o.cf * CFrame.new(s * (x + i * 0.42), y, z)
			local cor = if i == 0 then PRETO else LARANJA
			Pecas.cilindro(o.pai, "Anilha", d - i * 0.6, 0.36, cf, cor, Mat.built, false)
		end
	end
end

-- Supino: o banco vai de -Z (pés) a +Z (cabeça).
function A.supino(o: Kit.Obra)
	o:caixa("Banco", -0.8, 0.8, 1.2, 1.7, -3, 2.4, PRETO)
	o:enfeite("Pe", -0.6, 0.6, 0, 1.2, -2.6, 2, ACO)
	for _, s in { -1, 1 } do
		o:caixa("Suporte", s * 2 - 0.15, s * 2 + 0.15, 0, 4.4, 1.6, 1.9, LARANJA)
		o:enfeite("Suporte", s * 2 - 0.2, s * 2 + 0.2, 0, 0.2, 0.6, 2.9, LARANJA)
	end
	o:enfeite("Barra", -3.9, 3.9, 4.35, 4.55, 1.65, 1.85, World.branco)
	anilhas(o, 2.9, 4.45, 1.75, 2.4)
	A.treino(o, "supino", 0, -4.6, 0)
end

-- Suporte comprido de halteres, encostado em +Z.
function A.halteres(o: Kit.Obra, largura: number)
	local m = largura / 2
	for k = 0, 2 do
		local y = 0.9 + k * 1.6
		o:caixa("Suporte", -m, m, y - 0.2, y, -1.6 + k * 0.45, -0.4 + k * 0.45, GRAFITE)
		local n = math.floor(largura / 1.5)
		for i = 0, n - 1 do
			local x = -m + (i + 0.5) * largura / n
			local r = 0.24 + (n - i) / n * 0.2
			local z = -1 + k * 0.45
			for _, s in { -1, 1 } do
				o:enfeite("Halter", x + s * 0.4 - 0.16, x + s * 0.4 + 0.16, y, y + r * 2, z - r, z + r, PRETO)
			end
			o:enfeite("Halter", x - 0.24, x + 0.24, y + r - 0.08, y + r + 0.08, z - 0.08, z + 0.08, ACO)
		end
	end
	for _, x in { -m, m } do
		o:caixa("Suporte", x - 0.15, x + 0.15, 0, 4.6, -1.6, 0.4, LARANJA)
	end
	A.treino(o, "halteres", 0, -4, 180)
end

---------------------------------------------------------------------------------------------
-- Recepção e paredes

-- Catraca: um braço de cada lado do corredor de passagem (x = 0 é o meio da peça).
function A.catraca(o: Kit.Obra)
	o:caixa("Catraca", -0.45, 0.45, 0, 3.4, -1.4, 1.4, GRAFITE)
	o:enfeite("Catraca", -0.47, 0.47, 3.4, 3.55, -1.45, 1.45, ACO)
	o:enfeite("Visor", -0.3, 0.3, 3.55, 3.62, -1.1, -0.5, World.lima, LUZ)
	for i = 0, 2 do
		local a = o:em(CFrame.new(0.45, 2.7, 0) * CFrame.Angles(i * 2 * math.pi / 3, 0, 0))
		a:enfeite("Braco", 0, 0.9, 0, 0.16, -0.08, 0.08, ACO)
	end
end

-- Espelho grande na parede (+Z).
function A.espelho(o: Kit.Obra, largura: number, y0: number, y1: number)
	local e = o:enfeite("Espelho", -largura / 2, largura / 2, y0, y1, -0.15, 0, World.vidro, Mat.glass)
	e.Reflectance = 0.35
	o:enfeite("Moldura", -largura / 2, largura / 2, y1, y1 + 0.2, -0.2, 0, GRAFITE)
end

return A
