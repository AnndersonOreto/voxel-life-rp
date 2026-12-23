--!strict
-- Sala de ensaio do Teatro (VOX-29), no andar de cima do foyer: tablado, parede de espelhos
-- com barra, piano e cadeiras encostadas. Chega-se pelos corredores do 2º balcão.
-- Coordenadas do Teatro.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local D = require(script.Parent.TeatroMedidas)
local E = require(script.Parent.EstudiosPecas)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local P = require(script.Parent.PrefeituraPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local LENHO = Enum.Material.Wood
local TABUA = Enum.Material.WoodPlanks

local em, vx = P.em, P.vx

local Ensaio = {}

function Ensaio.construir(o: Kit.Obra)
	local Y, X, ZF, ZS = D.ANDAR2, D.MX - 1, D.ZF + 1, D.ZS
	local c = D.CORREDOR
	local portas = { vx(-1, c[1], c[2], Y, Y + 8.6), vx(1, c[1], c[2], Y, Y + 8.6) }
	o:caixa("Laje", -X, X, Y - 1, Y, ZF, ZS + 0.5, D.DENTRO)
	o:enfeite("Tablado", -X, X, Y, Y + 0.08, ZF, ZS - 0.5, World.carvalho:Lerp(World.marrom, 0.25), TABUA)
	o:parede("x", ZS, -X, X, Y, D.TETO, 1, D.DENTRO, portas, D.VINHO)
	for _, v in portas do
		o:portaNoVao("x", ZS, v, D.MADEIRA, D.OURO, false, true) -- as duas abrem para dentro da sala, longe da porta do balcão
		D.placa(em(o, 0, 0, 0), "Sala de ensaio", (v[1] + v[2]) / 2, Y + 10, ZS + 0.5, 180, 8)
	end
	-- espelhos com a barra
	for i = -3, 3 do
		local e = em(o, i * 8, Y, ZS - 0.5)
		D.espelho(e, 1.2, 7.2, 8)
	end
	o:enfeite("Barra", -28, 28, Y + 3.4, Y + 3.7, ZS - 1.6, ZS - 1.3, D.MADEIRA, LENHO)
	for i = -3, 4 do
		o:enfeite("Suporte", i * 8 - 4.12, i * 8 - 3.88, Y + 3.4, Y + 3.6, ZS - 1.4, ZS - 0.5, D.FERRO)
	end
	M.piano(em(o, -35, Y, -49, 60))
	for _, x in { -20, -17, -14, 14, 17, 20 } do
		E.assento(em(o, x * 1, Y, ZF + 2, 180), D.VINHO)
	end
	-- mesa do diretor
	o:caixa("Mesa", 31, 39, Y + 2.7, Y + 3, -52, -48.6, D.MADEIRA, LENHO)
	for _, x in { 31.4, 38.2 } do
		o:caixa("Pe", x, x + 0.4, Y, Y + 2.7, -51.6, -49, D.MADEIRA, LENHO)
	end
	for i = 0, 2 do
		o:enfeite("Roteiro", 32 + i * 2.2, 33.2 + i * 2.2, Y + 3, Y + 3.12, -51, -49.6, World.quartzo)
	end
	for _, x in { 33.4, 36.6 } do
		E.assento(em(o, x, Y, -53.6, 180), D.VINHO)
	end
	o:enfeite("Rodape", -X, X, Y, Y + 0.9, ZF, ZF + 0.2, D.MADEIRA, LENHO)
	-- vigas do telhado à vista
	o:enfeite("Forro", -X, X, D.TETO - 0.2, D.TETO, ZF, ZS - 0.5, D.DENTRO)
	for i = -3, 3 do
		o:enfeite("Viga", i * 14 - 0.7, i * 14 + 0.7, D.TETO - 1.6, D.TETO - 0.2, ZF, ZS - 0.5, D.MADEIRA, LENHO)
	end
	for _, x in { -35, -7, 21 } do
		o:luminaria(x, D.TETO - 0.2, -46, 5, 2, 36, 0.42)
	end
	o:luminaria(42, D.TETO - 0.2, -46, 5, 2, 30, 0.3)
	o:ponto("sala_de_ensaio", 0, Y + 3, -44, 180)
end

return Ensaio
