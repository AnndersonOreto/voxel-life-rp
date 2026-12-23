--!strict
-- Bastidores do Teatro (VOX-29), atrás do palco: corredor, dois camarins, sala de figurino e
-- oficina de cenários. Coordenadas do Teatro.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local D = require(script.Parent.TeatroMedidas)
local E = require(script.Parent.EstudiosPecas)
local Galeria = require(script.Parent.Galeria)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local TECIDO = Enum.Material.Fabric
local TABUA = Enum.Material.WoodPlanks

local em, vx = P.em, P.vx
local vao = M.vao

local Bastidores = {}

local PISO, ZB, ZT, MX = D.PISO, D.ZB, D.ZT - 1, D.MX - 1
local ZR = 59.6 -- parede das salas
local XC = 20 -- os dois camarins vão de -XC a XC
local TETO = PISO + 15

function Bastidores.construir(o: Kit.Obra)
	local q = em(o, 0, PISO, 0)
	local alto = TETO - PISO
	-- palco | corredor
	local saidas = { vx(-1, 35, 41, PISO, PISO + 10), vx(1, 35, 41, PISO, PISO + 10) }
	o:parede("x", ZB, -MX, MX, PISO, TETO, 1, E.ESCURO, saidas, D.DENTRO)
	for _, v in saidas do
		o:portaNoVao("x", ZB, v, D.MADEIRA, D.OURO, false, true) -- abre para a coxia: o corredor é estreito
	end
	q:enfeite("Piso", -MX, MX, 0, 0.06, ZB + 0.5, ZR - 0.3, World.carvalho, TABUA)
	-- corredor | salas: oficina, dois camarins e figurino
	local portas = { vao(-34, -28, PISO, 10), vao(-9, -5, PISO), vao(5, 9, PISO), vao(28, 32, PISO) }
	o:parede("x", ZR, -MX, MX, PISO, TETO, 0.6, D.DENTRO, portas)
	for _, v in portas do
		M.porta(o, "x", ZR, v)
	end
	for _, x in { -XC, 0, XC } do
		o:parede("z", x, ZR + 0.3, ZT, PISO, TETO, 0.6, D.DENTRO)
	end
	for i, n in { "Oficina de cenários", "Camarim 1", "Camarim 2", "Figurino" } do
		local v = portas[i]
		D.placa(q, n, (v[1] + v[2]) / 2, if i == 1 then 11.4 else 9.8, ZR - 0.3, 0, if i == 1 then 8 else 5.4)
	end
	for _, x in { -38, -13, 13, 38 } do
		q:luminaria(x, alto, 57, 3, 1, 22, 0.3)
	end
	D.cartaz(em(q, 0, 0, ZR - 0.3), 3, 3, 5)

	-- camarins
	for _, s in { -1, 1 } do
		q:enfeite(
			"Carpete",
			math.min(s * 0.3, s * (XC - 0.3)),
			math.max(s * 0.3, s * (XC - 0.3)),
			0,
			0.06,
			ZR + 0.3,
			ZT,
			D.VINHO,
			TECIDO
		)
		E.camarim(em(q, s * (XC - 0.3), 0, 64.6, s * 90), 8, 3)
		Moveis.sofa(em(q, s * 6, 0, ZT - 2), 7, D.VINHO)
		Galeria.arara(em(q, s * 2, 0, 64, 90), 5, if s > 0 then 3 else 6)
		q:luminaria(s * 10, alto, 64.6, 4, 2, 24, 0.36)
	end
	-- figurino: araras, manequins e a máquina de costura
	local f = q:grupo("Figurino")
	f:enfeite("Piso", XC + 0.3, MX, 0, 0.06, ZR + 0.3, ZT, World.arenito, TECIDO)
	for i = 0, 1 do
		Galeria.arara(em(f, 26 + i * 10, 0, ZT - 1.8), 8, 2 + i * 3)
	end
	Galeria.manequim(em(f, 22.4, 0, 62.4), World.roxo, World.preto)
	Galeria.manequim(em(f, 25.4, 0, 61.6), World.vermelho, World.latao)
	f:caixa("Mesa", MX - 3, MX, 2.7, 3, 61, 67.6, World.carvalho)
	f:caixa("Pe", MX - 2.8, MX - 2.5, 0, 2.7, 61.2, 67.4, World.carvalho)
	f:enfeite("MaquinaDeCostura", MX - 2.2, MX - 1.2, 3, 3.3, 62.6, 65, World.preto)
	f:enfeite("MaquinaDeCostura", MX - 2, MX - 1.4, 3.3, 4.8, 64.4, 65, World.preto)
	f:enfeite("MaquinaDeCostura", MX - 2, MX - 1.4, 4.3, 4.8, 62.6, 64.4, World.preto)
	for i, cor in { World.vermelho, World.azul, World.amarelo } do
		f:enfeite("Tecido", MX - 2.4, MX - 0.8, 3 + (i - 1) * 0.35, 3.3 + (i - 1) * 0.35, 65.6, 67.2, cor, TECIDO)
	end
	f:ponto("figurino", 37, 3, 63.4, 180)
	f:luminaria(34, alto, 64.6, 5, 2, 24, 0.34)
	-- oficina: bancada, tintas e painéis prontos
	local c = q:grupo("Oficina")
	c:enfeite("Piso", -MX, -XC - 0.3, 0, 0.06, ZR + 0.3, ZT, World.cinzaClaro)
	c:caixa("Bancada", -MX, -MX + 3, 2.8, 3.2, 61, 68.2, World.abeto, TABUA)
	c:caixa("Pe", -MX + 0.3, -MX + 2.6, 0, 2.8, 61.4, 62, World.abeto)
	c:caixa("Pe", -MX + 0.3, -MX + 2.6, 0, 2.8, 67.2, 67.8, World.abeto)
	c:enfeite("Serra", -MX + 0.6, -MX + 2.2, 3.2, 3.5, 62.6, 63.6, World.pedra)
	for i, cor in { World.vermelho, World.amarelo, World.azul, World.lima, World.quartzo } do
		c:coluna("Tinta", -43 + i * 1.5, ZT - 1, 0, 1.4, 1.2, World.cinzaClaro, false)
		c:coluna("Tinta", -43 + i * 1.5, ZT - 1, 1.4, 1.5, 1, cor, false)
	end
	for i, cor in { World.verde, World.terracota, World.azulClaro } do
		local p = c:caixa("Painel", -26 + i * 1.1, -25.6 + i * 1.1, 0.4, 9, 63.2, 68.8, cor)
		p.CFrame *= CFrame.Angles(0, 0, math.rad(6))
	end
	c:ponto("oficina_de_cenarios", -42.6, 3, 64.4, 90)
	c:luminaria(-34, alto, 64.6, 5, 2, 24, 0.32, true)
end

return Bastidores
