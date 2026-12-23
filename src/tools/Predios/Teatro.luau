--!strict
-- Teatro Voxel (VOX-29): teatro clássico na Rua do Comércio, ao lado da Delegacia, para os
-- jogadores atuarem. Foyer de dois andares com bilheteria e café, plateia em rampa, balcão,
-- camarotes, palco com coxias e cortina, camarins, figurino e oficina de cenários.
--
-- Lote de 110 x 130, com a frente (a rua) em -Z. O foyer, o palco e os bastidores ficam na
-- mesma altura (PISO); a plateia desce do fundo até a frente do palco.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bastidores = require(script.Parent.TeatroBastidores)
local C = require(script.Parent.PracaPecas)
local E = require(script.Parent.EstudiosPecas)
local Foyer = require(script.Parent.TeatroFoyer)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Medidas = require(script.Parent.TeatroMedidas)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Sala = require(script.Parent.TeatroSala)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local em, cx = P.em, P.cx
local vao = M.vao

local Teatro = {}

Teatro.LARGURA, Teatro.FUNDO = 110, 130
Teatro.ALEM = { { -55, 55, -70, 65 } }

local D = Medidas
local PISO, ANDAR = D.PISO, D.ANDAR
local MX, ZF, ZP, ZB, ZT = D.MX, D.ZF, D.ZP, D.ZB, D.ZT
local FORA, DENTRO, OURO, VINHO = D.FORA, D.DENTRO, D.OURO, D.VINHO
local TETO = D.TETO

local function casca(o: Kit.Obra)
	-- base cheia, com o buraco da plateia
	o:laje("Base", -MX, MX, ZF, ZT, -1.4, PISO, World.cinzaClaro, { { -30, 30, D.ZC, D.ZA } })
	-- frente: três portas e as janelas altas em arco
	local portas = { vao(-15, -9, PISO, 10), vao(-3, 3, PISO, 10), vao(9, 15, PISO, 10) }
	local vaos = table.clone(portas)
	local janelas = {}
	for _, x in { -12, 0, 12 } do
		table.insert(janelas, { x - 3, x + 3, ANDAR + 1, ANDAR + 10 })
	end
	for _, x in { -31, 31 } do
		table.insert(janelas, { x - 3, x + 3, PISO + 3, PISO + 10 })
		table.insert(janelas, { x - 3, x + 3, ANDAR + 1, ANDAR + 9 })
	end
	for _, j in janelas do
		table.insert(vaos, j)
	end
	o:parede("x", ZF + 0.5, -MX, MX, 0, TETO, 1, FORA, vaos, DENTRO)
	for _, v in portas do
		M.portaDeVidro(o, "x", ZF + 0.5, v)
	end
	for _, j in janelas do
		o:janela("x", ZF + 0.5, j, OURO, World.quartzo)
	end
	-- lados: janelas falsas por fora, a porta de carga no palco e a saída do café
	local carga = { D.CARGA[1], D.CARGA[2], PISO, PISO + 13 }
	local terraco = vao(-45, -39, PISO, 9)
	for _, s in { -1, 1 } do
		local v = if s < 0 then { carga } else { terraco }
		local a, b = if s > 0 then DENTRO else FORA, if s > 0 then FORA else DENTRO
		o:parede("z", s * (MX - 0.5), ZF + 1, ZP, 0, TETO, 1, a, if s > 0 then v else {}, b)
		o:parede("z", s * (MX - 0.5), ZP, ZB, 0, D.TORRE, 1, a, if s < 0 then v else {}, b)
		o:parede("z", s * (MX - 0.5), ZB, ZT, 0, PISO + 15, 1, a, {}, b)
		local f = em(o, s * MX, 0, 0, -s * 90)
		for _, z in { -30, -18, -6, 6, 18 } do
			local x = s * z
			for _, y in { PISO + 3, ANDAR + 2 } do
				if s > 0 and z == -30 and y < ANDAR then
					continue
				end
				f:enfeite("Moldura", x - 2.9, x + 2.9, y - 0.5, y + 8, -0.4, 0, World.quartzo)
				f:enfeite("Janela", x - 2.3, x + 2.3, y, y + 7.4, -0.5, -0.4, World.vidroEscuro, Mat.glass)
			end
		end
		for _, z in { -36, -24, -12, 0, 12 } do
			cx(o, s, "Pilastra", MX, MX + 0.7, 0, TETO, z - 0.9, z + 0.9, World.quartzo)
		end
		cx(o, s, "Embasamento", MX, MX + 0.5, -1, PISO, ZF, ZT, World.cinzaClaro)
	end
	M.portaDeVidro(o, "z", MX - 0.5, terraco, true)
	o:caixa("PortaDeCarga", -MX - 0.9, -MX - 0.2, PISO, PISO + 13.4, D.CARGA[2] + 0.2, D.CARGA[2] + 5.6, World.abeto)
	-- fundos
	o:parede(
		"x",
		ZT - 0.5,
		-MX + 1,
		MX - 1,
		0,
		PISO + 15,
		1,
		DENTRO,
		{ { -10, -5, PISO + 5, PISO + 9 }, { 5, 10, PISO + 5, PISO + 9 } },
		FORA
	)
	for _, x in { -7.5, 7.5 } do
		o:janela("x", ZT - 0.5, { x - 2.5, x + 2.5, PISO + 5, PISO + 9 }, OURO)
	end
	-- coberturas: foyer e sala, torre do palco e bastidores
	o:caixa("Cobertura", -MX, MX, TETO, TETO + 1, ZF, ZP, FORA)
	o:parede("x", ZP - 0.5, -MX + 1, MX - 1, TETO, D.TORRE, 1, FORA, {}, DENTRO)
	o:parede("x", ZB + 0.5, -MX + 1, MX - 1, PISO + 15, D.TORRE, 1, DENTRO, {}, FORA)
	o:caixa("Cobertura", -MX, MX, D.TORRE, D.TORRE + 1, ZP - 1, ZB + 1, FORA)
	o:caixa("Cobertura", -MX, MX, PISO + 15, PISO + 16, ZB + 1, ZT, FORA)
	for _, c in { { TETO + 1, ZF, ZP - 1 }, { D.TORRE + 1, ZP - 1, ZB + 1 }, { PISO + 16, ZB + 1, ZT } } do
		for _, s in { -1, 1 } do
			cx(o, s, "Cornija", MX - 0.8, MX + 0.8, c[1] - 1.4, c[1] + 0.9, c[2], c[3], World.quartzo)
		end
	end
	o:caixa("Cornija", -MX - 0.8, MX + 0.8, TETO - 0.4, TETO + 1.9, ZF - 0.8, ZF + 0.8, World.quartzo)
	o:caixa("Cornija", -MX - 0.8, MX + 0.8, D.TORRE - 0.4, D.TORRE + 1.9, ZP - 1.8, ZP - 0.2, World.quartzo)
	-- faixa entre os andares, na frente
	o:enfeite("Faixa", -MX - 0.3, MX + 0.3, ANDAR - 1.4, ANDAR - 0.4, ZF - 0.5, ZF, World.quartzo)
	for _, x in { -39, -24.5, 24.5, 39 } do
		o:enfeite("Pilastra", x - 1, x + 1, 0, TETO - 0.4, ZF - 0.7, ZF, World.quartzo)
	end
end

local function portico(o: Kit.Obra)
	local z = ZF - 5
	-- escadaria larga até o pórtico e rampa no lado norte
	o:caixa("Patamar", -22, 22, -1, PISO, ZF - 7, ZF, World.quartzo, Enum.Material.Marble)
	o:lance(-20, 20, ZF - 12.4, ZF - 7.4, 0, PISO, -1, World.quartzo, VINHO)
	for _, s in { -1, 1 } do
		cx(o, s, "Mureta", 20, 22, -1, PISO + 0.6, ZF - 12.8, ZF - 7, World.quartzo)
		local l = em(o, s * 21, PISO + 0.6, ZF - 11.6)
		local g = l:grupo("Lampiao")
		g:coluna("Haste", 0, 0, 0, 6, 0.4, OURO, false)
		for _, x in { -0.9, 0, 0.9 } do
			local p = g:enfeite("Lampada", x - 0.5, x + 0.5, 6 - math.abs(x), 7 - math.abs(x), -0.5, 0.5, World.betula)
			p.Shape = Enum.PartType.Ball
			if x == 0 then
				PatioPecas.luz(p, 20, 0.2)
			end
		end
		PatioPecas.noite(g)
	end
	o:caixa("Patamar", 22, 26, -1, PISO, ZF - 7, ZF, World.quartzo)
	local comp = 20
	local r = o:em(CFrame.new(26 + comp / 2, PISO / 2, ZF - 3.5) * CFrame.Angles(0, 0, -math.atan2(PISO, comp)))
	local meia = math.sqrt(comp * comp + PISO * PISO) / 2
	r:caixa("RampaDeAcesso", -meia, meia, -0.6, 0, -3, 3, World.cinzaClaro, Mat.sidewalk)
	for _, bz in { -3, 2.8 } do
		r:enfeite("Corrimao", -meia, meia, 3, 3.3, bz, bz + 0.2, OURO)
		for i = 0, 4 do
			local x = -meia + 0.2 + i * (meia * 2 - 0.4) / 4
			r:enfeite("Balaustre", x - 0.1, x + 0.1, 0, 3, bz, bz + 0.2, OURO)
		end
	end
	-- seis colunas, entablamento com o nome e frontão com as máscaras
	for _, x in { -20, -12, -5.4, 5.4, 12, 20 } do
		o:caixa("Plinto", x - 1.7, x + 1.7, PISO, PISO + 1, z - 1.7, z + 1.7, World.quartzo)
		o:coluna("Coluna", x, z, PISO + 1, ANDAR + 9, 2.4, World.quartzo)
		o:caixa("Capitel", x - 1.6, x + 1.6, ANDAR + 9, ANDAR + 10, z - 1.6, z + 1.6, OURO)
	end
	o:caixa("Entablamento", -22.4, 22.4, ANDAR + 10, ANDAR + 14, z - 2, ZF, FORA)
	em(o, 0, 0, z - 2):letreiroGrande("TEATRO VOXEL", 0, ANDAR + 12, 0, 40, 3.9, FORA, VINHO)
	o:caixa("Cornija", -23.2, 23.2, ANDAR + 14, ANDAR + 14.8, z - 2.8, ZF, World.quartzo)
	o:frontao(-23, 23, ANDAR + 14.8, ANDAR + 21, z - 2, ZF, FORA)
	for _, s in { -1, 1 } do
		D.mascara(em(o, s * 3.4, ANDAR + 17, z - 2.05), 2, s > 0, OURO)
	end
	-- cúpula verde de cobre atrás do frontão
	local d = em(o, 0, TETO + 1, ZF + 14)
	d:coluna("Tambor", 0, 0, 0, 5, 24, FORA)
	d:coluna("Tambor", 0, 0, 5, 5.8, 25.4, World.quartzo)
	for i = 0, 11 do
		local f = d:em(CFrame.Angles(0, i * math.pi / 6, 0))
		f:enfeite("Janela", -1, 1, 1, 4.2, -12.2, -11.8, World.vidroEscuro, Mat.glass)
	end
	local cobre = World.verde:Lerp(World.ciano, 0.45):Lerp(World.quartzo, 0.3)
	P.casca(em(d, 0, 5.8, 0), { { 12, 0 }, { 11, 4 }, { 7.6, 7.6 }, { 2.4, 9.6 } }, 16, 0.4, cobre)
	d:coluna("Lanternim", 0, 0, 15.2, 18.4, 4, World.quartzo)
	P.casca(em(d, 0, 18.4, 0), { { 2.6, 0 }, { 0, 3 } }, 10, 0.3, cobre)
	-- marquise de luz sobre as portas e cartazes da temporada
	local g = o:grupo("LuzDoPortico")
	for _, x in { -16, -8.6, 0, 8.6, 16 } do
		PatioPecas.luz(
			g:enfeite("Lampada", x - 0.8, x + 0.8, ANDAR + 9.4, ANDAR + 9.9, ZF - 3, ZF - 2, World.betula),
			26,
			0.12
		)
	end
	PatioPecas.noite(g)
	for _, s in { -1, 1 } do
		for k = 0, 1 do
			D.cartaz(em(o, s * (19.4 + k * 17), PISO - 0.4, ZF - 0.05), k + (if s > 0 then 1 else 3), 2.4, 8)
		end
	end
end

local function fora(o: Kit.Obra)
	o:laje(
		"Largo",
		-55,
		55,
		-70,
		65,
		-1.4,
		0.02,
		World.arenito:Lerp(World.cinzaClaro, 0.4),
		{ { -MX, MX, ZF, ZT } },
		Mat.plaza
	)
	-- acesso de carga: o caminhão entra pela rua e encosta na doca do palco
	local v = o:grupo("Carga")
	v:caixa("Asfalto", -54.4, -47, -1, 0.05, -65, 46, World.cinza, Mat.street)
	v:caixa("Asfalto", -47, -MX - 0.6, -1, 0.045, -52, 20, World.cinza, Mat.street)
	PatioPecas.entrada(em(v, -48, 0.02, -65), 6.4, 13)
	v:caixa("Doca", -46.8, -MX, 0, PISO, D.CARGA[1] - 1.6, D.CARGA[2] + 1.6, World.cinzaClaro)
	v:enfeite("Faixa", -46.9, -46.8, PISO - 0.6, PISO, D.CARGA[1] - 1.6, D.CARGA[2] + 1.6, World.amarelo)
	v:lance(-45.4, -MX - 0.4, D.CARGA[1] - 7, D.CARGA[1] - 1.6, 0, PISO, 0, World.cinzaClaro)
	E.caixas(em(v, -44.6, PISO, D.CARGA[2] - 0.4))
	-- jardim com mesas do café no lado norte
	local j = o:grupo("Jardim")
	for _, z in { -20, 8, 36 } do
		PatioPecas.gramado(j, 42.4, 54, z, z + 24)
		for k = 0, 2 do
			C.frondosa(em(j, 48 + k % 2 * 2, 0.2, z + 4 + k * 8, k * 40 + z), 15 + k, 8.4, M.VERDES[k + 1])
			C.hortensia(em(j, 44.4, 0.5, z + 6 + k * 6), k * 3 + 1)
		end
	end
	j:caixa("Terraco", MX, 53, -1, PISO, -47, -28, World.quartzo, Mat.plaza)
	j:guarda("z", 52.8, -47, -28, PISO, OURO)
	j:guarda("x", -46.8, MX + 0.6, 52.8, PISO, OURO)
	j:guarda("x", -28.2, MX + 0.6, 52.8, PISO, OURO)
	for _, z in { -34, -42 } do
		M.mesaPosta(em(j, 47.4, PISO, z), World.quartzo)
	end
	-- frente: árvores, bancos e postes
	for _, x in { -36, 50 } do
		M.jardineira(em(o, x, 0.02, -61), 5, 12, 7)
	end
	for _, x in { -30, 30 } do
		Moveis.bancoDePraca(em(o, x, 0.02, -61))
	end
	for _, x in { -40.6, -25, 25, 36 } do
		C.poste(em(o, x, 0.02, -63))
	end
end

function Teatro.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	casca(o:grupo("Casca"))
	portico(o:grupo("Portico"))
	fora(o:grupo("Fora"))
	Foyer.construir(o:grupo("Foyer"))
	Sala.construir(o:grupo("Sala"))
	Bastidores.construir(o:grupo("Bastidores"))
end

return Teatro
