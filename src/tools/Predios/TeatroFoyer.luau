--!strict
-- Foyer do Teatro (VOX-29): saguão de pé-direito duplo com bilheteria, café, as duas escadas
-- para a galeria e o lustre. Coordenadas do Teatro.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local D = require(script.Parent.TeatroMedidas)
local Galeria = require(script.Parent.Galeria)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local TECIDO = Enum.Material.Fabric
local MARMORE = Enum.Material.Marble

local em, vx = P.em, P.vx

local Foyer = {}

local PISO, ANDAR = D.PISO, D.ANDAR
local MX, ZF, ZS = D.MX - 1, D.ZF + 1, D.ZS
local ZG = -36 -- beira da galeria
local OURO, VINHO = D.OURO, D.VINHO

function Foyer.construir(o: Kit.Obra)
	local q = em(o, 0, PISO, 0)
	P.piso(q, -MX, MX, ZF, ZS - 0.5, 0, World.quartzo, MARMORE)
	for i = 0, 6 do
		q:enfeite("Losango", -13.4 + i * 4, -12 + i * 4, 0.07, 0.1, -44.7, -43.3, VINHO, MARMORE)
	end
	q:enfeite("Tapete", -4, 4, 0.07, 0.13, ZF, ZS - 0.6, VINHO, TECIDO)
	q:enfeite("Tapete", -15, 15, 0.075, 0.14, -30, ZS - 0.6, VINHO, TECIDO)

	-- parede da sala: portas da plateia, do corredor e, em cima, do balcão e dos camarotes
	local vaos = {}
	for _, y in { PISO, ANDAR } do
		for _, s in { -1, 1 } do
			table.insert(vaos, vx(s, 9, 15, y, y + 9.4))
			table.insert(vaos, vx(s, 32.6, 36.6, y, y + 8.6))
		end
	end
	o:parede("x", ZS, -MX, MX, PISO, D.TETO, 1, D.DENTRO, vaos, VINHO)
	for i, v in vaos do
		o:portaNoVao("x", ZS, v, World.marrom, OURO, false, i % 2 == 0)
	end
	for _, y in { PISO, ANDAR } do
		for _, s in { -1, 1 } do
			M.placa(o, if y == PISO then "Plateia" else "Balcão", s * 12, y + 10.8, ZS - 0.5, 0, 5)
			M.placa(o, if y == PISO then "Bastidores" else "Camarotes", s * 34.6, y + 10, ZS - 0.5, 0, 6)
		end
	end
	local f = em(o, 0, PISO, ZS - 0.5)
	f:letreiroGrande("TEATRO VOXEL", 0, 9.4, 0, 14, 2.2, D.DENTRO, OURO)
	D.mascara(em(f, -2.2, 5.6, 0), 1.7, true, OURO)
	D.mascara(em(f, 2.2, 5.6, 0), 1.7, false, OURO)

	-- galeria e escadas
	o:laje("Galeria", -MX, MX, ZG, ZS - 0.5, ANDAR - 0.8, ANDAR, D.DENTRO, {})
	o:enfeite("Carpete", -MX, MX, ANDAR, ANDAR + 0.06, ZG, ZS - 0.5, VINHO, TECIDO)
	o:guarda("x", ZG + 0.2, -30.6, 30.6, ANDAR, OURO)
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, 31, MX)
		o:lance(a, b, -48.6, ZG, PISO, ANDAR, PISO, World.quartzo, VINHO)
		for i = 0, 6 do
			local t = i / 6
			local y, z = PISO + (ANDAR - PISO) * t, -48.6 + 12.6 * t
			o:enfeite("Balaustre", s * 31 - 0.15, s * 31 + 0.15, y, y + 3.4, z - 0.15, z + 0.15, OURO)
		end
		o:barra(
			"Corrimao",
			Vector3.new(s * 31, PISO + 3.4, -48.6),
			Vector3.new(s * 31, ANDAR + 3.4, ZG),
			0.4,
			0.4,
			OURO
		)
		for _, x in { 7, 23 } do
			o:coluna("Coluna", s * x, ZG + 1, PISO, ANDAR - 0.8, 1.6, World.quartzo)
			o:coluna("Coluna", s * x, ZG + 1, PISO, PISO + 0.8, 2.3, OURO, false)
			o:coluna("Coluna", s * x, ZG + 1, ANDAR - 1.6, ANDAR - 0.8, 2.3, OURO, false)
		end
		for _, z in { -44.6, -32 } do
			Moveis.quadro(em(o, s * MX, 0, z, s * 90), ANDAR + 8, 7, 6, if z < -40 then 1 else 3)
		end
		Moveis.sofa(em(o, s * 20, ANDAR, ZS - 2.4), 6, VINHO)
		Moveis.planta(em(o, s * 27.4, ANDAR, ZS - 2.4), 6)
		D.cartaz(em(o, s * 24, PISO, ZS - 0.5), if s > 0 then 2 else 4, 1.6, 7.4)
	end
	-- bilheteria (sul) e café (norte)
	local b = em(q, -25.4, 0, -42.6, -90)
	Galeria.balcao(b, 8, World.marrom, "bilheteria_do_teatro")
	b:enfeite("Friso", -4.4, 4.4, 9, 9.4, -0.6, 0.6, OURO)
	for _, x in { -4.2, 4.2 } do
		b:enfeite("Haste", x - 0.12, x + 0.12, 0, 9, -0.12, 0.12, OURO)
	end
	b:letreiro("BILHETERIA", 0, 10.2, -0.2, 7, 1.5, World.marrom, OURO)
	local c = em(q, 25.4, 0, -42.6, 90)
	M.balcaoDeBar(c, 8, 4, World.marrom, World.quartzo)
	c:caixa("Cafeteira", -3, -1, 3.95, 5.6, -0.4, 0.6, World.vermelho)
	c:vidro(0.4, 3.4, 3.95, 5.4, -0.6, 0.5)
	for i = 0, 3 do
		c:enfeite("Doce", 0.7 + i * 0.7, 1.2 + i * 0.7, 4, 4.5, -0.3, 0.2, ({ World.rosa, World.marrom })[i % 2 + 1])
	end
	c:letreiro("CAFÉ", 0, 10.2, -0.2, 7, 1.5, World.marrom, OURO)
	c:enfeite("Friso", -4.4, 4.4, 9, 9.4, -0.6, 0.6, OURO)
	for _, x in { -4.2, 4.2 } do
		c:enfeite("Haste", x - 0.12, x + 0.12, 0, 9, -0.12, 0.12, OURO)
	end
	c:ponto("cafe_do_teatro", 0, 3, -5.4, 180)

	-- paredes: rodapé de madeira, pilastras douradas e luzes
	P.lambri(o, "x", ZF, 1, -MX, -17, PISO, 3, {})
	P.lambri(o, "x", ZF, 1, 17, MX, PISO, 3, {})
	local topo = D.TETO
	for _, x in { -MX + 0.3, MX - 0.3 } do
		for _, z in { ZF + 0.6, ZS - 1.2 } do
			o:caixa("Pilastra", x - 0.3, x + 0.3, PISO, topo, z - 0.7, z + 0.7, OURO)
		end
	end
	o:enfeite("Forro", -MX, MX, topo - 0.2, topo - 0.05, ZF, ZS - 0.5, D.DENTRO)
	for _, z in { ZF, ZS - 0.9 } do
		o:enfeite("Sanca", -MX, MX, topo - 1, topo - 0.2, z, z + 0.5, OURO)
	end
	P.anel(em(o, 0, 0, -43.4), 7, topo - 0.5, 0.3, 0.6, 20, OURO)
	Moveis.lustre(em(o, 0, 0, -43.4), 25, topo, 9, 40)
	for _, x in { -26, 0, 26 } do
		o:luminaria(x, ANDAR - 0.8, -31, 4, 2, 22, 0.32)
		o:luminaria(x, topo - 0.2, -31, 4, 2, 26, 0.3)
	end
	for _, x in { -27, 27 } do
		o:luminaria(x, topo - 0.2, -44, 4, 2, 36, 0.34)
	end
end

return Foyer
