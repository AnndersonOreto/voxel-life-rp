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
local ZR = 54 -- parede das salas
local TETO = PISO + 15

function Bastidores.construir(o: Kit.Obra)
	local q = em(o, 0, PISO, 0)
	local alto = TETO - PISO
	-- palco | corredor
	local saidas = { vx(-1, 28, 34, PISO, PISO + 10), vx(1, 28, 34, PISO, PISO + 10) }
	o:parede("x", ZB, -MX, MX, PISO, TETO, 1, E.ESCURO, saidas, D.DENTRO)
	for _, v in saidas do
		o:portaNoVao("x", ZB, v, World.marrom, D.OURO)
	end
	q:enfeite("Piso", -MX, MX, 0, 0.06, ZB + 0.5, ZR - 0.3, World.carvalho, TABUA)
	-- corredor | salas: oficina, dois camarins e figurino
	local portas = { vao(-27, -21, PISO, 10), vao(-7.4, -3.4, PISO), vao(5, 9, PISO), vao(24, 28, PISO) }
	o:parede("x", ZR, -MX, MX, PISO, TETO, 0.6, D.DENTRO, portas)
	for _, v in portas do
		M.porta(o, "x", ZR, v)
	end
	for _, x in { -15, 0, 15 } do
		o:parede("z", x, ZR + 0.3, ZT, PISO, TETO, 0.6, D.DENTRO)
	end
	for i, n in { "Oficina de cenários", "Camarim 1", "Camarim 2", "Figurino" } do
		local v = portas[i]
		M.placa(q, n, (v[1] + v[2]) / 2, if i == 1 then 11.4 else 9.8, ZR - 0.3, 0, if i == 1 then 8 else 5.4)
	end
	for _, x in { -28, -9, 9, 28 } do
		q:luminaria(x, alto, 51, 3, 1, 20, 0.3)
	end
	Moveis.quadro(em(q, 0, 0, ZR - 0.3), 6, 5, 3.4, 2)

	-- camarins
	for _, s in { -1, 1 } do
		q:enfeite(
			"Carpete",
			math.min(s * 0.3, s * 14.7),
			math.max(s * 0.3, s * 14.7),
			0,
			0.06,
			ZR + 0.3,
			ZT,
			D.VINHO,
			TECIDO
		)
		E.camarim(em(q, s * 14.7, 0, 59.6, s * 90), 7.6, 2)
		Moveis.sofa(em(q, s * 5, 0, ZT - 2), 6, D.VINHO)
		Galeria.arara(em(q, s * 2, 0, 58.4, 90), 5, if s > 0 then 3 else 6)
		q:luminaria(s * 7.5, alto, 59.4, 4, 2, 20, 0.34)
	end
	-- figurino: araras, manequins e a máquina de costura
	local f = q:grupo("Figurino")
	f:enfeite("Piso", 15.3, MX, 0, 0.06, ZR + 0.3, ZT, World.arenito, TECIDO)
	for i = 0, 1 do
		Galeria.arara(em(f, 20.4 + i * 9, 0, ZT - 1.8), 7, 2 + i * 3)
	end
	Galeria.manequim(em(f, 17.4, 0, 57), World.roxo, World.preto)
	Galeria.manequim(em(f, 21, 0, 56.6), World.vermelho, World.latao)
	f:caixa("Mesa", MX - 3, MX, 2.7, 3, 55.4, 62, World.carvalho)
	f:caixa("Pe", MX - 2.8, MX - 2.5, 0, 2.7, 55.6, 61.8, World.carvalho)
	f:enfeite("MaquinaDeCostura", MX - 2.2, MX - 1.2, 3, 3.3, 57, 59.4, World.preto)
	f:enfeite("MaquinaDeCostura", MX - 2, MX - 1.4, 3.3, 4.8, 58.8, 59.4, World.preto)
	f:enfeite("MaquinaDeCostura", MX - 2, MX - 1.4, 4.3, 4.8, 57, 58.8, World.preto)
	for i, cor in { World.vermelho, World.azul, World.amarelo } do
		f:enfeite("Tecido", MX - 2.4, MX - 0.8, 3 + (i - 1) * 0.35, 3.3 + (i - 1) * 0.35, 60, 61.6, cor, TECIDO)
	end
	f:ponto("figurino", 29, 3, 58, 180)
	f:luminaria(27, alto, 59.4, 5, 2, 24, 0.34)
	-- oficina: bancada, tintas e painéis prontos
	local c = q:grupo("Oficina")
	c:enfeite("Piso", -MX, -15.3, 0, 0.06, ZR + 0.3, ZT, World.cinzaClaro)
	c:caixa("Bancada", -MX, -MX + 3, 2.8, 3.2, 55.4, 62.6, World.abeto, TABUA)
	c:caixa("Pe", -MX + 0.3, -MX + 2.6, 0, 2.8, 55.8, 56.4, World.abeto)
	c:caixa("Pe", -MX + 0.3, -MX + 2.6, 0, 2.8, 61.6, 62.2, World.abeto)
	c:enfeite("Serra", -MX + 0.6, -MX + 2.2, 3.2, 3.5, 57, 58, World.pedra)
	for i, cor in { World.vermelho, World.amarelo, World.azul, World.lima, World.quartzo } do
		c:coluna("Tinta", -34 + i * 1.5, ZT - 1, 0, 1.4, 1.2, World.cinzaClaro, false)
		c:coluna("Tinta", -34 + i * 1.5, ZT - 1, 1.4, 1.5, 1, cor, false)
	end
	for i, cor in { World.verde, World.terracota, World.azulClaro } do
		local p = c:caixa("Painel", -23 + i * 1.1, -22.6 + i * 1.1, 0.4, 9, 57.6, 63.4, cor)
		p.CFrame *= CFrame.Angles(0, 0, math.rad(6))
	end
	c:ponto("oficina_de_cenarios", -33, 3, 59, 90)
	c:luminaria(-27, alto, 59.4, 5, 2, 24, 0.32, true)
end

return Bastidores
