--!strict
-- Cabines de caixa eletrônico fora do centro (VOX-34): praia, Residencial e zona industrial.
-- Cada uma tem dois caixas, teto, vidro dos lados e luz acesa; muda o acabamento e o jardim.
-- Na Favela não há caixa eletrônico (pedido do dono em 25/12).
-- Coordenadas: o meio do lote (18 x 12) em (0, 0); z negativo = a rua, com a calçada em -10.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local MataPecas = require(script.Parent.MataPecas)
local Moveis = require(script.Parent.Moveis)
local Orla = require(script.Parent.Parent.Ruas.Orla)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local PracaPecas = require(script.Parent.PracaPecas)
local PraiaPecas = require(script.Parent.PraiaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em

local Cabine = {}

Cabine.LARGURA = 18
Cabine.FUNDO = 12
Cabine.CAIXAS = 2
Cabine.ALEM = { { -9, 9, -10, -6 } }

local PISO, TETO = 0.06, 9.4

type Estilo = {
	piso: Color3,
	base: Color3, -- mureta e parede de trás
	coluna: Color3,
	telhado: Color3,
	jardim: (Kit.Obra, Random) -> (),
}

local ESTILOS: { [string]: Estilo } = {
	["caixa-da-praia"] = {
		piso = Orla.CALCADA,
		base = World.quartzo,
		coluna = PraiaPecas.VIGA,
		telhado = PraiaPecas.DEQUE,
		jardim = function(o: Kit.Obra, s: Random)
			PraiaPecas.coqueiro(em(o, -7.4, 0.3, 3.4, 150), 16, 2)
			PraiaPecas.coqueiro(em(o, 7.5, 0.3, 4.4, 20), 13, 2)
			MataPecas.arbusto(em(o, 7.4, 0.4, -0.6), 1.3, s)
			MataPecas.arbusto(em(o, -7.4, 0.4, -1), 1.2, s)
		end,
	},
	["caixa-do-residencial"] = {
		piso = World.cinzaClaro,
		base = World.tijolo,
		coluna = World.quartzo,
		telhado = World.cinza,
		jardim = function(o: Kit.Obra)
			for i, q in { { -7.4, -1.6 }, { -7.4, 1.4 }, { -7.4, 4.4 }, { 7.4, -1.6 }, { 7.4, 1.4 }, { 7.4, 4.4 } } do
				PracaPecas.hortensia(em(o, q[1], 0.3, q[2], i * 61), i)
			end
		end,
	},
	["caixa-industrial"] = {
		piso = World.pedra,
		base = World.pedra:Lerp(World.cinzaClaro, 0.4),
		coluna = World.cinza,
		telhado = World.cinza,
		jardim = function(o: Kit.Obra, s: Random)
			for i, q in { { -7.4, 0 }, { 7.4, -1 }, { 7.2, 3.8 } } do
				MataPecas.arbusto(em(o, q[1], 0.4, q[2], i * 70), 1.3, s)
			end
			for _, x in { -6, -2, 2, 6 } do
				o:coluna("Balizador", x, -8.8, 0, 3, 0.7, World.amarelo)
				o:coluna("Balizador", x, -8.8, 2, 2.5, 0.75, World.preto, false)
			end
		end,
	},
}

Cabine.IDS = { "caixa-da-praia", "caixa-do-residencial", "caixa-industrial" }

function Cabine.construir(id: string, modelo: Model, cf: CFrame)
	local e = ESTILOS[id]
	local o = Kit.nova(modelo, cf)
	o:caixa("Chao", -9, 9, -1.2, 0, -10, 6, e.piso, Mat.sidewalk)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 5.8, 8.9)
		PatioPecas.gramado(o, a, b, -3, 5.8)
	end
	e.jardim(o:grupo("Jardim"), Random.new(#id * 97))

	local g = o:grupo("Cabine")
	g:caixa("Piso", -5.5, 5.5, -0.4, PISO, -4, 4.4, World.quartzo:Lerp(World.cinzaClaro, 0.35))
	g:caixa("Fundo", -5.5, 5.5, PISO, TETO, 3.8, 4.4, e.base)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 5.1, 5.5)
		g:caixa("Mureta", a, b, PISO, 2.4, -3.4, 3.8, e.base)
		local v = g:vidro(s * 5.3 - 0.08, s * 5.3 + 0.08, 2.4, TETO, -3.4, 3.8)
		v.CanCollide = true
		a, b = P.lados(s, 5, 5.6)
		g:caixa("Coluna", a, b, PISO, TETO, -4, -3.4, e.coluna)
	end
	-- divisória entre os dois caixas, para quem usa ter privacidade
	g:caixa("Divisoria", -0.12, 0.12, PISO, 6.4, 0.2, 3.8, e.coluna)
	g:caixa("Telhado", -6.2, 6.2, TETO, TETO + 0.6, -5, 5, e.telhado)
	g:caixa("Testeira", -6.4, 6.4, TETO + 0.1, TETO + 2.2, -5.4, -5, World.azul)
	g:enfeite("Filete", -6.4, 6.4, TETO - 0.2, TETO + 0.1, -5.45, -5, World.latao)
	g:letreiro("CAIXA ELETRÔNICO", 0, TETO + 1.2, -5.4, 11.6, 1.5, World.azul, World.branco)
	for _, x in { -2.6, 2.6 } do
		Moveis.caixaEletronico(em(g, x, PISO, 2.3))
	end
	g:luminaria(0, TETO, -0.6, 4, 1, 18, 0.36, true)
	-- câmera de segurança no canto do teto
	g:enfeite("Camera", 4.2, 4.9, TETO - 0.8, TETO, -2.4, -1.4, World.branco)
	g:enfeite("Camera", 4.35, 4.75, TETO - 0.65, TETO - 0.25, -1.4, -1.2, World.preto)
	g:caixa("Lixeira", 3.9, 4.9, PISO, 2.6, -2.9, -1.9, World.preto:Lerp(World.cinza, 0.45))
	M.clarear(g)
end

function Cabine.planta(id: string): any
	return {
		construir = function(modelo: Model, cf: CFrame)
			Cabine.construir(id, modelo, cf)
		end,
		semChao = true,
		altura = 13.2,
		chao = Enum.Material.Ground,
		alem = Cabine.ALEM,
	}
end

return Cabine
