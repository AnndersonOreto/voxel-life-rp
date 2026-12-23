--!strict
-- Lado de fora do Teatro (VOX-29): prédio antigo de tijolo escuro sobre um térreo de pedra,
-- com portas e janelas em arco, sacadas e marquise de ferro, cornija pesada e mansarda de
-- ardósia. Pedido do dono: antigo e sério, sem cara de banco nem de sede de governo (nada de
-- colunata, frontão ou cúpula). Coordenadas do Teatro.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local C = require(script.Parent.PracaPecas)
local D = require(script.Parent.TeatroMedidas)
local E = require(script.Parent.EstacaoPecas)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local em, cx = P.em, P.cx

local Fachada = {}

local PISO, ANDAR, ANDAR2, TETO, TORRE = D.PISO, D.ANDAR, D.ANDAR2, D.TETO, D.TORRE
local MX, ZF, ZP, ZB, ZT = D.MX, D.ZF, D.ZP, D.ZB, D.ZT
local TIJOLO, PEDRA, PEDRA2, FERRO, DENTRO = D.TIJOLO, D.PEDRA, D.PEDRA2, D.FERRO, D.DENTRO
local FUNDOS = PISO + 16 -- laje dos bastidores

local MEIO = { -12, 0, 12 } -- os três vãos da entrada
local LADOS = { -40, -27, 27, 40 }

-- janela em arco da frente: { centro, raio, peitoril, começo do arco, cor da parede }
type Arco = { c: number, r: number, y0: number, y: number, cor: Color3 }

local function arcos(): { Arco }
	local t: { Arco } = {}
	for _, x in LADOS do
		table.insert(t, { c = x, r = 3, y0 = PISO + 3, y = PISO + 8, cor = PEDRA })
		table.insert(t, { c = x, r = 3, y0 = ANDAR + 1.6, y = ANDAR + 8, cor = TIJOLO })
	end
	for _, x in MEIO do
		table.insert(t, { c = x, r = 4, y0 = ANDAR + 0.4, y = ANDAR + 7.6, cor = TIJOLO })
	end
	return t
end

-- Cantos do arco, de uma cor para a rua e outra para dentro.
local function cantos(o: Kit.Obra, a: Arco)
	E.arco(o, "x", ZF + 0.25, a.c, a.r, a.y, 0.5, a.cor, 6)
	E.arco(o, "x", ZF + 0.75, a.c, a.r, a.y, 0.5, DENTRO, 6)
end

local function janelaEmArco(o: Kit.Obra, a: Arco)
	cantos(o, a)
	local f = em(o, a.c, 0, ZF + 0.5)
	P.azulado(f, -a.r, a.r, a.y0, a.y + a.r, -0.1, 0.1)
	for _, x in { -a.r / 3, a.r / 3 } do
		f:enfeite("Caixilho", x - 0.12, x + 0.12, a.y0, a.y + a.r * 0.94, -0.2, 0.2, D.MADEIRA)
	end
	for _, y in { a.y0 + (a.y - a.y0) * 0.5, a.y } do
		f:enfeite("Caixilho", -a.r, a.r, y - 0.14, y + 0.14, -0.22, 0.22, D.MADEIRA)
	end
	f:enfeite("Peitoril", -a.r - 0.9, a.r + 0.9, a.y0 - 0.7, a.y0, -1.1, 0.8, PEDRA)
	E.moldura(o, "x", ZF + 0.45, a.c, a.r, a.y0, a.y, 1.5, PEDRA, 6)
end

local function portal(o: Kit.Obra, c: number)
	local a: Arco = { c = c, r = 4, y0 = PISO, y = PISO + 8, cor = PEDRA }
	cantos(o, a)
	E.moldura(o, "x", ZF + 0.4, c, 4, PISO, a.y, 1.8, PEDRA, 8)
	local f = em(o, c, 0, ZF + 0.5)
	for _, s in { -1, 1 } do
		cx(f, s, "Batente", 3, 4, PISO, a.y, -0.4, 0.4, D.MADEIRA)
	end
	P.azulado(f, -4, 4, a.y + 0.6, a.y + 4, -0.1, 0.1)
	for _, g in { 45, 90, 135 } do
		local t = math.rad(g)
		f:barra(
			"Caixilho",
			Vector3.new(0, a.y + 0.6, 0),
			Vector3.new(math.cos(t) * 4, a.y + math.sin(t) * 4, 0),
			0.3,
			0.24,
			D.MADEIRA
		)
	end
	o:portaNoVao("x", ZF + 0.5, { c - 3, c + 3, PISO, a.y }, D.MADEIRA, D.MADEIRA, true)
end

-- Sacada de ferro na frente de uma janela.
local function sacada(o: Kit.Obra, c: number, m: number, y: number)
	local f = em(o, c, y, ZF)
	f:caixa("Sacada", -m, m, -0.7, 0, -2.6, 0, PEDRA)
	for _, s in { -1, 1 } do
		cx(f, s, "Consolo", m - 1.5, m - 0.6, -2.2, -0.7, -1.7, 0, PEDRA2, nil, false)
		cx(f, s, "Grade", m - 0.25, m - 0.05, 2.7, 2.95, -2.5, 0, FERRO, nil, false)
	end
	f:enfeite("Grade", -m, m, 2.7, 2.95, -2.55, -2.3, FERRO)
	f:enfeite("Grade", -m, m, 0.25, 0.4, -2.5, -2.35, FERRO)
	local n = math.floor(m * 2 / 0.9)
	for i = 0, n do
		local x = -m + 0.1 + i * (m * 2 - 0.2) / n
		f:enfeite("Grade", x - 0.07, x + 0.07, 0, 2.7, -2.5, -2.36, FERRO)
	end
end

local function frente(o: Kit.Obra)
	local todos = arcos()
	local baixo: { Kit.Vao }, cima: { Kit.Vao } = {}, {}
	for _, c in MEIO do
		table.insert(baixo, E.vaoEmArco(c, 4, PISO, PISO + 8))
	end
	for _, a in todos do
		table.insert(if a.cor == PEDRA then baixo else cima, E.vaoEmArco(a.c, a.r, a.y0, a.y))
	end
	local retas = {}
	for _, x in { -40, -27, -12, 0, 12, 27, 40 } do
		local v = { x - 2.4, x + 2.4, ANDAR2 + 2.6, ANDAR2 + 10 }
		table.insert(retas, v)
		table.insert(cima, v)
	end
	local faixa = ANDAR - 1
	o:parede("x", ZF + 0.5, -MX, MX, 0, faixa, 1, PEDRA, baixo, DENTRO)
	o:parede("x", ZF + 0.5, -MX, MX, faixa, TETO, 1, TIJOLO, cima, DENTRO)
	-- juntas da pedra do térreo
	for i = 0, 5 do
		local y = PISO + 0.4 + i * 2.4
		for _, r in Kit.recortar(-MX, MX, y, y + 0.16, baixo) do
			o:enfeite("Junta", r[1], r[2], r[3], r[4], ZF - 0.03, ZF + 0.02, PEDRA2)
		end
	end
	o:enfeite("Embasamento", -MX - 0.5, -20, -1, PISO - 0.6, ZF - 0.5, ZF, PEDRA2)
	o:enfeite("Embasamento", 20, MX + 0.5, -1, PISO - 0.6, ZF - 0.5, ZF, PEDRA2)
	for _, c in MEIO do
		portal(o, c)
	end
	for _, a in todos do
		janelaEmArco(o, a)
	end
	for _, v in retas do
		o:janela("x", ZF + 0.5, v, D.MADEIRA, PEDRA)
	end
	for _, c in MEIO do
		sacada(o, c, 4.8, ANDAR + 0.2)
	end
	-- pilastras rasas de pedra e cunhais nas esquinas
	for _, x in { -33.5, -19.5, -6, 6, 19.5, 33.5 } do
		o:enfeite("Pilastra", x - 1, x + 1, faixa + 0.8, TETO - 5, ZF - 0.55, ZF, PEDRA)
		o:enfeite("Capitel", x - 1.4, x + 1.4, TETO - 6.2, TETO - 5, ZF - 0.85, ZF, PEDRA)
		o:enfeite("Base", x - 1.4, x + 1.4, faixa + 0.8, faixa + 2.2, ZF - 0.85, ZF, PEDRA)
	end
	for _, s in { -1, 1 } do
		for i = 0, 11 do
			local y = faixa + 0.9 + i * 2.32
			local l = if i % 2 == 0 then 3 else 2
			cx(o, s, "Cunhal", MX - l, MX + 0.35, y, y + 2.1, ZF - 0.35, ZF, PEDRA, nil, false)
			cx(o, s, "Cunhal", MX, MX + 0.35, y, y + 2.1, ZF, ZF + 5 - l, PEDRA, nil, false)
		end
	end
	-- faixas entre os andares e a cornija, com os dentes por baixo
	for _, f in { { faixa, 0.9, 0.9 }, { ANDAR2 - 1.2, 0.8, 0.6 } } do
		o:enfeite("Faixa", -MX - f[3], MX + f[3], f[1], f[1] + f[2], ZF - f[3], ZF, PEDRA)
	end
	o:enfeite("Friso", -MX - 0.6, MX + 0.6, TETO - 5, TETO - 0.6, ZF - 0.6, ZF, PEDRA)
	for i = 0, 24 do
		local x = -MX + 1 + i * (MX * 2 - 2) / 24
		o:enfeite("Dente", x - 0.5, x + 0.5, TETO - 0.6, TETO + 0.4, ZF - 1.7, ZF, PEDRA2)
	end
	em(o, 0, 0, ZF - 0.6):letreiroGrande("TEATRO VOXEL", 0, TETO - 2.8, 0, 44, 4, PEDRA, D.MADEIRA)
	o:caixa("Cornija", -MX - 2, MX + 2, TETO + 0.4, TETO + 1.4, ZF - 2.2, ZF + 1, PEDRA)
end

-- Face inclinada entre quatro pontos.
local function face(o: Kit.Obra, a: Vector3, b: Vector3, c: Vector3, d: Vector3)
	for _, t in { { a, b, c }, { a, c, d } } do
		Pecas.triangulo(
			o.pai,
			"Mansarda",
			o.cf:PointToWorldSpace(t[1]),
			o.cf:PointToWorldSpace(t[2]),
			o.cf:PointToWorldSpace(t[3]),
			0.5,
			D.ARDOSIA,
			Mat.built
		)
	end
end

local function mansarda(o: Kit.Obra)
	local y0, y1, rec = TETO + 1.4, TETO + 11, 5
	local x, z0, z1 = MX + 0.8, ZF - 0.8, D.ZS + 1
	local function canto(sx: number, z: number, alto: boolean): Vector3
		if not alto then
			return Vector3.new(sx * x, y0, z)
		end
		return Vector3.new(sx * (x - rec), y1, if z == z0 then z + rec else z - rec)
	end
	face(o, canto(-1, z0, false), canto(1, z0, false), canto(1, z0, true), canto(-1, z0, true))
	face(o, canto(1, z1, false), canto(-1, z1, false), canto(-1, z1, true), canto(1, z1, true))
	for _, s in { -1, 1 } do
		face(o, canto(s, z0, false), canto(s, z1, false), canto(s, z1, true), canto(s, z0, true))
		-- chaminés de tijolo
		local c = em(o, s * 36, y1 - 3, z1 - 7)
		c:caixa("Chamine", -2.4, 2.4, 0, 9, -1.4, 1.4, TIJOLO)
		c:enfeite("Chamine", -2.8, 2.8, 8, 9, -1.8, 1.8, PEDRA)
		for _, cx0 in { -1.2, 1.2 } do
			c:coluna("Chamine", cx0, 0, 9, 10.6, 1.1, World.terracota, false)
		end
	end
	o:caixa("Cobertura", -x + rec, x - rec, y1 - 0.4, y1 + 0.1, z0 + rec, z1 - rec, D.ARDOSIA)
	o:enfeite("Calha", -x + rec - 0.4, x - rec + 0.4, y1 - 0.2, y1 + 0.6, z0 + rec - 0.4, z0 + rec + 0.4, PEDRA)
	-- grade de ferro no alto
	o:enfeite("Cumeeira", -x + rec, x - rec, y1 + 1.7, y1 + 1.85, z0 + rec - 0.08, z0 + rec + 0.08, FERRO)
	for i = 0, 30 do
		local px = -x + rec + i * (x - rec) * 2 / 30
		o:enfeite("Cumeeira", px - 0.08, px + 0.08, y1 + 0.6, y1 + 2.4, z0 + rec - 0.08, z0 + rec + 0.08, FERRO)
	end
	-- águas-furtadas
	for _, px in { -36, -18, 0, 18, 36 } do
		local f = em(o, px, y0 + 0.8, z0 + 0.5)
		f:caixa("AguaFurtada", -2.6, 2.6, 0, 5.4, 0, 4, PEDRA)
		f:enfeite("Janela", -1.6, 1.6, 0.8, 4.6, -0.1, 0, World.vidroEscuro, Mat.glass)
		f:enfeite("Caixilho", -0.1, 0.1, 0.8, 4.6, -0.2, -0.1, D.MADEIRA)
		f:enfeite("Caixilho", -1.6, 1.6, 2.9, 3.1, -0.2, -0.1, D.MADEIRA)
		f:frontao(-3.1, 3.1, 5.4, 7.2, -0.5, 4.4, D.ARDOSIA)
	end
end

local function lados(o: Kit.Obra)
	local carga = { D.CARGA[1], D.CARGA[2], PISO, PISO + 13 }
	local terraco = M.vao(-39, -33.5, PISO, 8.6)
	for _, s in { -1, 1 } do
		local function parede(z0: number, z1: number, y1: number, vaos: { Kit.Vao }, dentro: Color3)
			local a, b = if s > 0 then dentro else TIJOLO, if s > 0 then TIJOLO else dentro
			o:parede("z", s * (MX - 0.5), z0, z1, 0, y1, 1, a, vaos, b)
		end
		local vaos: { Kit.Vao } = {}
		for _, z in { -21, -9, 3, 15 } do
			for _, y in { PISO + 3, ANDAR + 2.4, ANDAR2 + 2.4 } do
				table.insert(vaos, { z - 2.2, z + 2.2, y, y + 7 })
			end
		end
		-- a do patamar da escada e a da sala de ensaio
		table.insert(vaos, { -51.2, -46.8, ANDAR + 2.4, ANDAR + 9.4 })
		table.insert(vaos, { -51.2, -46.8, ANDAR2 + 2.4, ANDAR2 + 9.4 })
		cx(o, s, "VaoCego", MX, MX + 0.12, PISO + 3, PISO + 11, -51.4, -46.6, D.TIJOLO2, nil, false)
		cx(o, s, "Peitoril", MX, MX + 0.8, PISO + 2.3, PISO + 3, -52, -46, PEDRA, nil, false)
		for _, v in vaos do
			o:janela("z", s * (MX - 0.5), v, D.MADEIRA, PEDRA)
		end
		if s > 0 then
			table.insert(vaos, terraco)
		end
		parede(ZF + 1, ZP, TETO, vaos, DENTRO)
		parede(ZP, ZB, TORRE, if s < 0 then { carga } else {}, World.preto)
		parede(ZB, ZT, FUNDOS - 1, {}, DENTRO)
		cx(o, s, "Embasamento", MX, MX + 0.5, -1, PISO - 0.6, ZF, ZT, PEDRA2, nil, false)
		for _, f in { { ANDAR - 1, 0.9 }, { ANDAR2 - 1.2, 0.8 } } do
			cx(o, s, "Faixa", MX, MX + 0.6, f[1], f[1] + f[2], ZF, ZP, PEDRA, nil, false)
		end
		for _, z in { -40.5, -27.4, -15, -3, 9, 21, 28 } do
			cx(o, s, "Pilastra", MX, MX + 0.6, PISO - 0.6, TETO - 0.6, z - 0.8, z + 0.8, D.TIJOLO2, nil, false)
		end
		-- vãos cegos na caixa do palco
		for _, z in { 35, 48 } do
			local y0 = if s < 0 then ANDAR + 4 else PISO + 4
			cx(o, s, "VaoCego", MX, MX + 0.12, y0, TORRE - 9, z - 3.4, z + 3.4, D.TIJOLO2, nil, false)
			cx(o, s, "Peitoril", MX, MX + 0.8, y0 - 0.7, y0, z - 4, z + 4, PEDRA, nil, false)
			cx(o, s, "Verga", MX, MX + 0.6, TORRE - 9, TORRE - 8, z - 4, z + 4, PEDRA, nil, false)
		end
		for _, c in { { TETO, ZF, ZP }, { TORRE, ZP - 1, ZB + 1 }, { FUNDOS, ZB + 1, ZT } } do
			cx(o, s, "Cornija", MX - 0.8, MX + 1.2, c[1] - 0.4, c[1] + 1.4, c[2], c[3], PEDRA)
		end
	end
	M.portaDeVidro(o, "z", MX - 0.5, terraco, true)
	-- a porta de carga corre para o lado
	o:caixa("PortaDeCarga", -MX - 1, -MX - 0.3, PISO, PISO + 13.4, D.CARGA[2] + 0.2, D.CARGA[2] + 10.6, World.abeto)
	o:enfeite("Trilho", -MX - 1.1, -MX, PISO + 13.4, PISO + 13.9, D.CARGA[1], D.CARGA[2] + 10.8, FERRO)
	-- letreiro pintado no tijolo, gasto pelo tempo
	local fantasma = TIJOLO:Lerp(DENTRO, 0.5)
	em(o, MX, 0, 41.5, -90):letreiroGrande("TEATRO", 0, TORRE - 4.4, 0.25, 22, 4.6, TIJOLO, fantasma)
end

local function fundos(o: Kit.Obra)
	local janelas = {}
	for _, x in { -34, -10, 10, 34 } do
		table.insert(janelas, { x - 2.5, x + 2.5, PISO + 5, PISO + 9.4 })
	end
	o:parede("x", ZT - 0.5, -MX + 1, MX - 1, 0, FUNDOS - 1, 1, DENTRO, janelas, TIJOLO)
	for _, v in janelas do
		o:janela("x", ZT - 0.5, v, D.MADEIRA, PEDRA)
	end
	o:enfeite("Embasamento", -MX, MX, -1, PISO - 0.6, ZT, ZT + 0.5, PEDRA2)
	o:caixa("Cornija", -MX, MX, FUNDOS - 0.4, FUNDOS + 1.4, ZT - 1, ZT + 0.6, PEDRA)
	-- caixa do palco e coberturas
	o:parede("x", ZP - 0.5, -MX + 1, MX - 1, TETO, TORRE, 1, TIJOLO, {}, World.preto)
	o:parede("x", ZB + 0.5, -MX + 1, MX - 1, FUNDOS - 1, TORRE, 1, World.preto, {}, TIJOLO)
	for _, x in { -30, -10, 10, 30 } do
		o:enfeite("VaoCego", x - 5, x + 5, FUNDOS + 6, TORRE - 8, ZB + 1, ZB + 1.12, D.TIJOLO2)
		o:enfeite("Verga", x - 5.6, x + 5.6, TORRE - 8, TORRE - 7, ZB + 1, ZB + 1.5, PEDRA)
	end
	for _, z in { ZP - 1.6, ZB } do
		o:caixa("Cornija", -MX - 1, MX + 1, TORRE - 0.4, TORRE + 1.4, z, z + 1.6, PEDRA)
	end
	o:caixa("Cobertura", -MX, MX, TETO, TETO + 1, ZF, ZP, D.PEDRA2)
	o:frontao(-MX + 1, MX - 1, TETO + 1, TETO + 7.4, D.ZS + 0.6, ZP - 1, D.ARDOSIA)
	o:caixa("Cobertura", -MX, MX, TORRE, TORRE + 1, ZP - 1, ZB + 1, D.ARDOSIA)
	o:caixa("Cobertura", -MX, MX, FUNDOS - 1, FUNDOS, ZB + 1, ZT, D.ARDOSIA)
end

-- Lanterna de ferro na parede (+Z), acesa à noite.
local function lanterna(o: Kit.Obra)
	o:enfeite("Haste", -0.3, 0.3, -1.6, 1.8, -0.25, 0, FERRO)
	o:enfeite("Haste", -0.12, 0.12, 1.3, 1.55, -1.5, 0, FERRO)
	o:enfeite("Haste", -0.7, 0.7, 0.9, 1.2, -2.2, -0.8, FERRO)
	PatioPecas.luz(o:enfeite("Lampada", -0.5, 0.5, -0.8, 0.9, -2, -1, World.betula), 18, 0.2)
	o:enfeite("Haste", -0.6, 0.6, -1, -0.8, -2.1, -0.9, FERRO)
end

local function entrada(o: Kit.Obra)
	-- patamar, escadaria de pedra e rampa
	o:caixa("Patamar", -20, 20, -1, PISO, ZF - 7, ZF, PEDRA)
	o:lance(-18, 18, ZF - 12, ZF - 7, 0, PISO, -1, PEDRA)
	for _, s in { -1, 1 } do
		cx(o, s, "Mureta", 18, 20, -1, PISO + 0.8, ZF - 12.4, ZF - 7, PEDRA2)
		cx(o, s, "Mureta", 17.8, 20.2, PISO + 0.8, PISO + 1.3, ZF - 12.6, ZF - 7, PEDRA, nil, false)
		C.poste(em(o, s * 19, PISO + 1.3, ZF - 11.2))
	end
	local z0, z1 = ZF - 6.6, ZF - 0.6
	o:caixa("Patamar", 20, 24, -1, PISO, z0, ZF, PEDRA)
	o:caixa("Mureta", 20, 24, PISO, PISO + 3, z0 - 0.4, z0, FERRO).Transparency = 1
	local comp = 20
	local meia = math.sqrt(comp * comp + PISO * PISO) / 2
	local r = o:em(CFrame.new(24 + comp / 2, PISO / 2, (z0 + z1) / 2) * CFrame.Angles(0, 0, -math.atan2(PISO, comp)))
	r:caixa("RampaDeAcesso", -meia, meia, -0.6, 0, -3, 3, World.cinzaClaro, Mat.sidewalk)
	for _, bz in { -3, 2.8 } do
		r:enfeite("Corrimao", -meia, meia, 3, 3.25, bz, bz + 0.2, FERRO)
		for i = 0, 8 do
			local x = -meia + 0.2 + i * (meia * 2 - 0.4) / 8
			r:enfeite("Balaustre", x - 0.09, x + 0.09, 0, 3, bz, bz + 0.2, FERRO)
		end
	end
	o:enfeite("Corrimao", 20, 24, PISO + 3, PISO + 3.25, z0 - 0.1, z0 + 0.1, FERRO)
	-- marquise de ferro e vidro, pendurada por tirantes
	local y, m = PISO + 13.2, 18.4
	local g = o:grupo("Marquise")
	local v = g:vidro(-m, m, y + 0.3, y + 0.45, ZF - 9, ZF)
	v.CanCollide = false
	for i = 0, 6 do
		local x = -m + i * m / 3
		g:enfeite("Viga", x - 0.15, x + 0.15, y - 0.3, y + 0.3, ZF - 9, ZF, FERRO)
	end
	g:enfeite("Viga", -m - 0.3, m + 0.3, y - 0.9, y + 0.9, ZF - 9.4, ZF - 9, FERRO)
	for _, s in { -1, 1 } do
		cx(g, s, "Viga", m, m + 0.3, y - 0.9, y + 0.9, ZF - 9, ZF, FERRO, nil, false)
	end
	for i = 0, 18 do
		local x = -m + 0.5 + i * (m * 2 - 1) / 18
		g:enfeite("Lambrequim", x - 0.55, x + 0.55, y - 1.5, y - 0.9, ZF - 9.35, ZF - 9.1, FERRO)
	end
	g:enfeite("Friso", -m - 0.35, m + 0.35, y + 0.6, y + 0.9, ZF - 9.5, ZF - 9.4, D.OURO)
	for _, x in { -18, -6, 6, 18 } do
		g:barra("Tirante", Vector3.new(x, y + 0.6, ZF - 8.6), Vector3.new(x, y + 7, ZF - 0.5), 0.2, 0.2, FERRO)
	end
	local l = o:grupo("LuzDaEntrada")
	for _, x in { -12, 0, 12 } do
		local p = l:enfeite("Lampada", x - 0.8, x + 0.8, y - 1.4, y - 0.3, ZF - 5.4, ZF - 3.8, World.betula)
		PatioPecas.luz(p, 24, 0.16)
	end
	for _, x in { -18, -6, 6, 18, -33.5, 33.5 } do
		lanterna(em(l, x, PISO + 7, ZF - 0.1))
	end
	PatioPecas.noite(l)
	for _, s in { -1, 1 } do
		D.cartaz(em(o, s * 20.6, 0, ZF - 0.05), if s > 0 then 1 else 2, PISO + 2, 6.4)
	end
end

function Fachada.construir(o: Kit.Obra)
	frente(o:grupo("Frente"))
	mansarda(o:grupo("Mansarda"))
	lados(o:grupo("Lados"))
	fundos(o:grupo("Fundos"))
	entrada(o:grupo("Entrada"))
end

return Fachada
