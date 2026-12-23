--!strict
-- Foyer do Teatro (VOX-29): saguão de pé-direito duplo, em madeira escura, mármore e bronze,
-- com bilheteria, café, as duas escadas para a galeria e o lustre. Coordenadas do Teatro.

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
local LENHO = Enum.Material.Wood

local em, vx, cx = P.em, P.vx, P.cx

local Foyer = {}

local PISO, ANDAR = D.PISO, D.ANDAR
local MX, ZF, ZS = D.MX - 1, D.ZF + 1, D.ZS
local ZG = -40 -- beira da galeria
local ZE = -54.5 -- pé das escadas
local TOPO = D.ANDAR2 - 1 -- forro
local XE = 41 -- lado de dentro das escadas
local OURO, VINHO, MADEIRA = D.OURO, D.VINHO, D.MADEIRA

-- Painéis de madeira na parede: `lado` 1 sai para +pos.
local function paineis(
	o: Kit.Obra,
	eixo: string,
	pos: number,
	lado: number,
	a0: number,
	a1: number,
	y: number,
	altura: number,
	vaos: { Kit.Vao }?
)
	for _, r in Kit.recortar(a0, a1, y, y + altura, vaos or {}) do
		local f = o:naParede(eixo, pos, (r[1] + r[2]) / 2)
		local m = (r[2] - r[1]) / 2
		local z0, z1 = P.lados(lado, 0, 0.2)
		f:enfeite("Painel", -m, m, r[3], r[4], z0, z1, MADEIRA, LENHO)
		if r[4] > y + altura - 0.01 then
			z0, z1 = P.lados(lado, 0, 0.4)
			f:enfeite("Friso", -m, m, r[4], r[4] + 0.3, z0, z1, OURO)
		end
	end
end

local function balcoes(o: Kit.Obra)
	for _, c in { { -33, -90, "BILHETERIA" }, { 33, 90, "CAFÉ" } } do
		local b = em(o, c[1] :: number, PISO, -48, c[2] :: number)
		if c[3] == "CAFÉ" then
			M.balcaoDeBar(b, 11, 5, MADEIRA, World.quartzo)
			b:caixa("Cafeteira", -4, -2, 3.95, 5.8, -0.4, 0.6, World.cinzaClaro)
			b:enfeite("Cafeteira", -4.1, -1.9, 5.8, 6.1, -0.5, 0.7, OURO)
			b:vidro(0.6, 4.6, 3.95, 5.4, -0.6, 0.5)
			for i = 0, 4 do
				b:enfeite("Doce", 1 + i * 0.7, 1.5 + i * 0.7, 4, 4.5, -0.3, 0.2, World.marrom)
			end
			b:ponto("cafe_do_teatro", 0, 3, -5.4, 180)
		else
			Galeria.balcao(b, 11, MADEIRA, "bilheteria_do_teatro")
			for _, x in { -1.9, 1.9 } do
				b:enfeite("Haste", x - 0.12, x + 0.12, 3.7, 9, -0.12, 0.12, OURO)
			end
		end
		for _, x in { -5.6, 5.6 } do
			b:caixa("Coluna", x - 0.4, x + 0.4, 0, 9, -0.5, 0.5, MADEIRA, LENHO)
		end
		b:enfeite("Verga", -6.2, 6.2, 9, 11.4, -0.8, 0.8, MADEIRA, LENHO)
		b:enfeite("Friso", -6.4, 6.4, 11.4, 11.8, -1, 1, OURO)
		b:letreiro(c[3] :: string, 0, 10.2, -0.8, 7, 1.5, MADEIRA, OURO)
	end
end

local function escada(o: Kit.Obra, s: number)
	local a, b = P.lados(s, XE, MX)
	o:lance(a, b, ZE, ZG, PISO, ANDAR, PISO, D.PEDRA, VINHO)
	local n = 12
	for i = 0, n do
		local t = i / n
		local y, z = PISO + (ANDAR - PISO) * t, ZE + (ZG - ZE) * t
		o:enfeite("Balaustre", s * XE - 0.13, s * XE + 0.13, y, y + 3.4, z - 0.13, z + 0.13, OURO)
	end
	local p = s * XE
	o:barra("Corrimao", Vector3.new(p, PISO + 3.4, ZE), Vector3.new(p, ANDAR + 3.4, ZG), 0.5, 0.4, MADEIRA)
	-- pilar de pedra no pé da escada, com um globo
	o:caixa("Pilar", p - 0.8, p + 0.8, PISO, PISO + 4, ZE - 1.6, ZE, D.PEDRA)
	local l =
		o:enfeite("Globo", p - 0.8, p + 0.8, PISO + 4.2, PISO + 5.8, ZE - 1.6, ZE, World.betula, Style.Material.light)
	l.Shape = Enum.PartType.Ball
	-- lateral da escada em madeira, em degraus largos
	for i = 0, 4 do
		local z0 = ZE + (ZG - ZE) * i / 5
		local z1 = ZE + (ZG - ZE) * (i + 1) / 5
		local topo = PISO + (ANDAR - PISO) * i / 5
		if topo > PISO + 0.5 then
			cx(o, s, "Painel", XE - 0.15, XE, PISO, topo, z0, z1, MADEIRA, LENHO, false)
		end
	end
end

function Foyer.construir(o: Kit.Obra)
	local q = em(o, 0, PISO, 0)
	-- mármore em xadrez, com moldura escura e a passadeira até as portas
	P.piso(q, -MX, MX, ZF, ZS - 0.5, 0, World.quartzo, MARMORE)
	local escuro = World.cinza:Lerp(World.marrom, 0.2)
	local lado = 4.4
	for i = -9, 8 do
		for k = 0, 5 do
			if (i + k) % 2 == 0 then
				local x, z = i * lado + lado / 2, ZF + 0.3 + k * lado
				q:enfeite("Xadrez", x - lado / 2, x + lado / 2, 0.05, 0.09, z, z + lado, escuro, MARMORE)
			end
		end
	end
	q:enfeite("Tapete", -5, 5, 0.09, 0.15, ZF, ZS - 0.6, VINHO, TECIDO)
	q:enfeite("Tapete", -17, 17, 0.095, 0.16, -36.4, ZS - 0.6, VINHO, TECIDO)

	-- parede da sala: portas da plateia, do corredor e, em cima, do balcão e dos camarotes
	local vaos = {}
	local c = D.CORREDOR
	for _, y in { PISO, ANDAR } do
		for _, s in { -1, 1 } do
			table.insert(vaos, vx(s, 10.6, 17, y, y + 9.4))
			table.insert(vaos, vx(s, c[1], c[2], y, y + 8.6))
		end
	end
	o:parede("x", ZS, -MX, MX, PISO, D.ANDAR2 - 1, 1, D.DENTRO, vaos, VINHO)
	for i, v in vaos do
		o:portaNoVao("x", ZS, v, MADEIRA, OURO, false, i % 2 == 0)
	end
	for _, y in { PISO, ANDAR } do
		paineis(o, "x", ZS - 0.5, -1, -MX, MX, y, 5, vaos)
		for _, s in { -1, 1 } do
			D.placa(o, if y == PISO then "Plateia" else "1º balcão", s * 13.8, y + 10.6, ZS - 0.5, 0, 6)
			D.placa(
				o,
				if y == PISO then "Bastidores" else "Camarotes e 2º balcão",
				s * 42.4,
				y + 10,
				ZS - 0.5,
				0,
				if y == PISO then 6 else 10
			)
		end
	end
	D.espelho(em(o, 0, PISO, ZS - 0.5), 1.4, 9, 9)

	-- galeria e escadas
	o:laje("Galeria", -MX, MX, ZG, ZS - 0.5, ANDAR - 0.8, ANDAR, D.DENTRO, {})
	o:enfeite("Friso", -XE, XE, ANDAR - 1.2, ANDAR + 0.1, ZG - 0.3, ZG, MADEIRA, LENHO)
	o:enfeite("Friso", -XE, XE, ANDAR - 0.7, ANDAR - 0.4, ZG - 0.4, ZG - 0.3, OURO)
	o:enfeite("Carpete", -MX, MX, ANDAR, ANDAR + 0.06, ZG, ZS - 0.5, VINHO, TECIDO)
	o:guarda("x", ZG + 0.2, -XE + 0.4, XE - 0.4, ANDAR, OURO)
	for _, s in { -1, 1 } do
		escada(o, s)
		for _, x in { 9, 21, 33 } do
			o:caixa("Coluna", s * x - 0.9, s * x + 0.9, PISO, ANDAR - 0.8, ZG + 0.2, ZG + 2, D.PEDRA)
			o:enfeite("Base", s * x - 1.2, s * x + 1.2, PISO, PISO + 1.6, ZG - 0.1, ZG + 2.3, MADEIRA)
			o:enfeite("Capitel", s * x - 1.2, s * x + 1.2, ANDAR - 2, ANDAR - 0.8, ZG - 0.1, ZG + 2.3, OURO)
		end
		Moveis.sofa(em(o, s * 27, ANDAR, ZS - 2.4), 7, VINHO)
		D.cartaz(em(o, s * 27, PISO, ZS - 0.5), if s > 0 then 3 else 4, 5.8, 6)
		D.cartaz(em(o, s * 27, ANDAR, ZS - 0.5), if s > 0 then 2 else 1, 5.6, 5)
		Moveis.bancoDePraca(em(o, s * 27, PISO, ZS - 2))
		for _, y in { PISO + 8, ANDAR + 6 } do
			D.arandela(em(o, s * 21.4, 0, ZS - 0.5), y)
			D.arandela(em(o, s * 33, 0, ZS - 0.5), y)
		end
	end
	balcoes(o)

	-- frente: painéis entre as portas e as janelas
	local frente = {}
	for _, x in { -12, 0, 12 } do
		table.insert(frente, { x - 4.6, x + 4.6, PISO, ANDAR })
	end
	for _, x in { -40, -27, 27, 40 } do
		table.insert(frente, { x - 3.4, x + 3.4, PISO + 2, ANDAR })
	end
	paineis(o, "x", ZF, 1, -MX, MX, PISO, 5, frente)
	for _, x in { -18.4, -6, 6, 18.4 } do
		D.arandela(em(o, x, 0, ZF, 180), PISO + 8)
	end

	-- forro com vigas de madeira e o lustre
	o:enfeite("Forro", -MX, MX, TOPO - 0.2, TOPO, ZF, ZS - 0.5, D.DENTRO)
	for _, x in { -40, -27, -13.5, 13.5, 27, 40 } do
		o:enfeite("Viga", x - 0.7, x + 0.7, TOPO - 1.4, TOPO - 0.2, ZF, ZS - 0.5, MADEIRA, LENHO)
	end
	for _, z in { ZF, ZG - 0.7, ZS - 1.4 } do
		o:enfeite("Viga", -MX, MX, TOPO - 1.2, TOPO - 0.2, z, z + 0.9, MADEIRA, LENHO)
	end
	P.anel(em(o, 0, 0, -49.6), 7.4, TOPO - 0.6, 0.4, 0.8, 24, OURO)
	Moveis.lustre(em(o, 0, 0, -49.6), 23, TOPO, 11, 46)
	for _, x in { -33, 0, 33 } do
		o:luminaria(x, ANDAR - 0.8, -36, 4, 1.6, 22, 0.2)
		o:luminaria(x * 0.61, TOPO - 0.2, -36, 4, 1.6, 26, 0.18)
	end
	for _, x in { -33, 33 } do
		o:luminaria(x, TOPO - 0.2, -49.6, 4, 2, 38, 0.2)
	end
end

return Foyer
