--!strict
-- A casa vigiada dos Estúdios Voxel (VOX-29): palco da eliminação com plateia, casa com sala,
-- cozinha, dois quartos, banheiro, despensa, confessionário, quarto do líder no andar de cima,
-- corredor das câmeras atrás dos espelhos, central da produção e o jardim com piscina.
--
-- Coordenadas da obra: 115 x 130, frente (público) em -Z, que no mapa é o oeste; x positivo =
-- norte. O buraco da piscina vem do terreno dos estúdios (EstudiosTerreno.PISCINA).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local D = require(script.Parent.DelegaciaMoveis)
local E = require(script.Parent.EstudiosPecas)
local Jardim = require(script.Parent.CasaJardim)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local MercadoMoveis = require(script.Parent.MercadoMoveis)
local Moveis = require(script.Parent.Moveis)
local Nomes = require(script.Parent.EstudiosNomes)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local LUZ = Mat.light
local TECIDO = Enum.Material.Fabric
local LENHO = Enum.Material.WoodPlanks

local em, lados, cx, vx = P.em, P.lados, P.cx, P.vx
local vao = M.vao

local Casa = {}

Casa.LARGURA, Casa.FUNDO = 115, 130
Casa.PISO = 0.4
Casa.ANDAR = 12.4 -- piso do quarto do líder
local PISO = Casa.PISO
local MX, FRENTE, TRAS = 57.5, -26, 22 -- a casa em si
local ZE = -19 -- parede dos espelhos
local TETO = 11.6

local BRANCO = World.quartzo
local GRAFITE = E.GRAFITE
local AZUL = World.azulClaro
local ROSA = World.magenta
local AMARELO = World.amarelo

---------------------------------------------------------------------------------------------
-- Palco da eliminação

-- Olho: anéis coloridos com a lente no meio, de frente para -Z.
local function olho(o: Kit.Obra, y: number, d: number)
	for i, c in
		{ { 1, AZUL }, { 0.86, BRANCO }, { 0.72, World.lima }, { 0.56, AMARELO }, { 0.4, ROSA }, { 0.26, World.preto } } :: { any }
	do
		o:disco("Olho", 0, y, -0.1 - i * 0.14, d * c[1], 0.24, c[2])
	end
	o:disco("Olho", d * 0.05, y + d * 0.05, -1.1, d * 0.07, 0.1, BRANCO).Material = LUZ
end

local function palco(o: Kit.Obra)
	local q = o:grupo("Palco")
	q:caixa("Piso", -MX, MX, -1.4, 0.02, -65, FRENTE, World.cinzaClaro, Mat.plaza)
	-- muro da frente, com a entrada do público
	q:parede("x", -64.5, -MX, MX, 0, 14, 1, GRAFITE, { { -9, 9, 0, 11 } })
	for _, s in { -1, 1 } do
		cx(q, s, "Muro", MX - 1, MX, 0, 14, -64, FRENTE, GRAFITE)
		for k = 0, 4 do
			local cor = ({ AZUL, World.lima, AMARELO, World.laranja, ROSA })[k + 1]
			cx(q, s, "Faixa", 12 + k * 9, 20 + k * 9, 2, 12, -65.15, -65, cor, nil, false)
		end
	end
	local f = em(q, 0, 0, -65)
	f:caixa("Portico", -13, 13, 11, 18, -1, 1, World.preto)
	f:letreiroGrande(Nomes.casa, 0, 14.6, -1, 24, 4, World.preto, BRANCO)
	for _, s in { -1, 1 } do
		cx(f, s, "Portico", 9, 13, 0, 11, -1, 1, World.preto)
		cx(f, s, "Luz", 9.2, 9.5, 0.5, 10.8, -1.1, -1, AZUL, LUZ, false)
	end
	-- passarela da porta da casa até o palco redondo
	local c = em(q, 0, 0, -45)
	c:coluna("Tablado", 0, 0, 0, 1, 19, World.preto)
	P.anel(c, 9.4, 0.4, 0.3, 0.3, 24, AZUL, LUZ)
	q:caixa("Passarela", -4, 4, 0, 0.96, -38, FRENTE, World.preto)
	for _, s in { -1, 1 } do
		cx(q, s, "Luz", 3.9, 4.1, 0.4, 0.7, -37, FRENTE, ROSA, LUZ, false)
	end
	for i, a in { { -4.5, 25 }, { 4.5, -25 } } do
		M.poltrona(em(c, a[1], 1, 1.6, a[2]), if i == 1 then BRANCO else AZUL)
	end
	c:coluna("Mesinha", 0, 2, 1, 2.6, 2, BRANCO)
	c:ponto("apresentador", 0, 4, -3, 0)
	c:ponto("eliminado", 0, 4, 5.4, 0)
	-- plateia dos dois lados
	for _, s in { -1, 1 } do
		E.arquibancada(em(q, s * 15, 0, -45, s * 90), 32, 5, if s > 0 then AZUL else ROSA, 3.6)
		E.camera(em(q, s * 11.4, 0, -35, s * 40))
		for _, z in { -62, -28 } do
			-- torres de luz
			local x = s * 36.5
			q:caixa("Torre", x - 0.7, x + 0.7, 0, 20, z - 0.7, z + 0.7, E.ACO)
		end
		E.trelica(em(q, s * 36.5, 0, -45, 90), -17, 17, 19, 6, AZUL)
	end
	for _, z in { -61, -29 } do
		E.trelica(em(q, 0, 0, z, if z < -45 then 180 else 0), -36.5, 36.5, 19, 9, ROSA)
	end
	for _, z in { -54, -36 } do
		E.trelica(em(q, 0, 0, z), -36.5, 36.5, 18.3, 0)
	end
	local n = q:grupo("LuzDoPalco")
	for _, x in { -22, 0, 22 } do
		for _, z in { -54, -36 } do
			PatioPecas.luz(n:enfeite("Lampada", x - 1.4, x + 1.4, 17.8, 18.1, z - 0.6, z + 0.6, BRANCO), 34, 0.8)
		end
	end
	PatioPecas.noite(n)
	-- canteiros atrás da plateia do lado norte
	for i = 0, 3 do
		M.jardineira(em(q, 52, 0, -60 + i * 8.6, i * 90), 4.4, 11, 6)
	end
	-- porta da casa: o olho em cima e o telão dos dois lados
	local p = em(q, 0, 0, FRENTE)
	p:caixa("Painel", -13, 13, 10.4, 26, -0.8, 0, World.preto)
	olho(em(p, 0, 0, -0.8), 18.2, 13.6)
	for _, s in { -1, 1 } do
		local t = em(p, s * 24, 0, -0.1)
		t:enfeite("Telao", -8.4, 8.4, 3, 12.6, -0.6, 0, World.preto)
		t:enfeite("Telao", -8, 8, 3.4, 12.2, -0.7, -0.6, if s > 0 then ROSA else AZUL, LUZ)
		t:disco("Silhueta", 0, 8.6, -0.75, 3, 0.1, World.preto)
		t:enfeite("Silhueta", -2.6, 2.6, 3.4, 6.6, -0.8, -0.7, World.preto)
	end
	E.tela(p, "votacao", "PAREDÃO", 24, 14, -0.7, 14, 1.8, World.preto, AMARELO)
	E.tela(p, "votacao", "AO VIVO", -24, 14, -0.7, 14, 1.8, World.preto, World.quartzo)
end

---------------------------------------------------------------------------------------------
-- Paredes da casa

local function paredes(o: Kit.Obra)
	local g = o:grupo("Paredes")
	g:caixa("Base", -MX, MX, -1.4, PISO, FRENTE, TRAS, World.cinzaClaro)
	local entrada = vao(-4, 4, PISO, 9)
	-- frente, com as portas da equipe nas pontas
	local equipe = { vao(-54, -50, PISO), vao(50, 54, PISO) }
	g:parede("x", FRENTE + 0.5, -MX, MX, 0, 13, 1, BRANCO, { entrada, equipe[1], equipe[2] }, E.ESCURO)
	M.portaDeVidro(g:comPortas({ Acesso = "reality" }), "x", FRENTE + 0.5, entrada)
	for i, v in equipe do
		-- a do norte abre para fora: para dentro ela fecharia o corredor
		D.porta(g:comPortas({ Acesso = "estudio" }), "x", FRENTE + 0.5, v, i == 2)
	end
	M.placa(g, "Só equipe", -52, 10.2, FRENTE, 0, 6)
	M.placa(g, "Só equipe", 52, 10.2, FRENTE, 0, 6)
	for _, s in { -1, 1 } do
		local a, b = if s > 0 then BRANCO else GRAFITE, if s > 0 then GRAFITE else BRANCO
		g:parede("z", s * (MX - 0.5), FRENTE + 1, TRAS, 0, 13, 1, a, {}, b)
		-- hall da entrada, que separa o corredor das câmeras em dois
		g:parede("z", s * 4.3, FRENTE + 1, ZE, 0, TETO, 0.6, BRANCO)
	end
	-- espelhos: do lado do corredor dá para ver a casa
	local vaos = { vao(-4, 4, PISO, 9) }
	for _, s in { -1, 1 } do
		for _, e in { { 8, 18 }, { 24, 35 }, { 42, 53 } } do
			table.insert(vaos, vx(s, e[1], e[2], 3.4, 9))
		end
	end
	g:parede("x", ZE, -MX + 1, MX - 1, 0, TETO, 0.6, E.ESCURO, vaos, BRANCO)
	for i, v in vaos do
		if i > 1 then
			local m = g:caixa("Espelho", v[1], v[2], v[3], v[4], ZE - 0.1, ZE + 0.1, World.vidro, Mat.glass)
			m.Transparency = 0.45
			m.Reflectance = 0.25
			local f = em(g, (v[1] + v[2]) / 2, 0, ZE + 0.3, 180)
			local w = (v[2] - v[1]) / 2
			f:enfeite("Moldura", -w - 0.3, w + 0.3, 8.9, 9.3, -0.2, 0, World.latao)
			f:enfeite("Moldura", -w - 0.3, w + 0.3, 3.1, 3.5, -0.2, 0, World.latao)
			E.camera(em(g, (v[1] + v[2]) / 2, PISO, ZE - 1.8, 180))
		end
	end
	-- fundos: vidro para o jardim na sala e na cozinha; janelas no resto
	local vidros = { -17, 17, PISO, 10 }
	local altas = { { -34, -24, 6, 9.6 }, { 26, 36, 6, 9.6 } }
	local lado = vao(42, 47, PISO, 9)
	g:parede("x", TRAS - 0.5, -MX, MX, 0, 13, 1, BRANCO, { vidros, altas[1], altas[2], lado }, BRANCO)
	M.vidraca(g, "x", TRAS - 0.5, vidros, 4.8, { vao(-12, -4, PISO, 9), vao(4, 12, PISO, 9) })
	M.vidraca(g, "x", TRAS - 0.5, altas[1], 5)
	M.vidraca(g, "x", TRAS - 0.5, altas[2], 5)
	M.portaDeVidro(g, "x", TRAS - 0.5, lado, true)
	-- divisórias: sala e cozinha no meio, uma ala de cada lado com corredor
	for _, s in { -1, 1 } do
		local passagem = vao(2.4, 6.6, PISO, 9)
		local laterais = { passagem }
		if s < 0 then
			table.insert(laterais, vao(13, 17, PISO)) -- cozinha e despensa
		end
		g:parede("z", s * 20, ZE + 0.3, TRAS - 1, 0, TETO, 0.6, BRANCO, laterais)
		local a, b = lados(s, 20.3, MX - 1)
		local quarto = vx(s, 30, 34, PISO, 8.8)
		g:parede("x", 2, a, b, 0, TETO, 0.6, BRANCO, { quarto })
		M.porta(g, "x", 2, quarto, true)
		local fundos = if s > 0 then { vao(27, 31, PISO), vao(40, 44, PISO) } else { vao(-50, -46, PISO) }
		g:parede("x", 7, a, b, 0, TETO, 0.6, BRANCO, fundos)
		for _, v in fundos do
			M.porta(g, "x", 7, v)
		end
		g:parede("z", s * 38, 7.3, TRAS - 1, 0, TETO, 0.6, BRANCO)
	end
	M.porta(g, "z", -20, vao(13, 17, PISO), true)
	-- lajes: a do andar de cima tem o furo da escada
	g:laje("Laje", -MX, MX, FRENTE, TRAS, TETO, Casa.ANDAR, BRANCO, { { 50, 56.5, 7, 20 } })
	g:caixa("Platibanda", -MX, MX, 12.4, 13.4, FRENTE, FRENTE + 0.6, BRANCO)
	g:caixa("Platibanda", -MX, -MX + 0.6, 12.4, 13.4, FRENTE + 0.6, TRAS, BRANCO)
	g:caixa("Platibanda", MX - 0.6, MX, 12.4, 13.4, FRENTE + 0.6, -8, BRANCO)
	g:caixa("Platibanda", -MX + 0.6, 26, 12.4, 13.4, TRAS - 0.6, TRAS, BRANCO)
end

---------------------------------------------------------------------------------------------
-- Sala e cozinha

local function sala(o: Kit.Obra)
	local q = o:grupo("Sala")
	q:enfeite("Piso", -19.7, 19.7, 0, 0.06, ZE + 0.3, TRAS - 1, World.carvalho, LENHO)
	q:enfeite("Piso", -4, 4, 0, 0.07, FRENTE + 1, ZE + 0.3, World.preto)
	q:enfeite("Tapete", 5, 19, 0.06, 0.12, -17, -1, World.roxo:Lerp(BRANCO, 0.25), TECIDO)
	-- TV grande onde sai o paredão e o sofá em U
	local t = em(q, 19.7, 0, -9, 90)
	t:enfeite("Painel", -8.4, 8.4, 0.4, 11, -0.3, 0, ROSA:Lerp(World.preto, 0.35))
	t:enfeite("Luz", -8.4, 8.4, 2.6, 2.8, -0.4, -0.3, AMARELO, LUZ)
	t:enfeite("TV", -5.4, 5.4, 3.6, 9.8, -0.6, -0.3, World.preto)
	E.tela(t, "tv_da_casa", "OLÁ, CASA!", 0, 6.7, -0.6, 10.2, 5.6, World.azul, BRANCO)
	Moveis.sofa(em(q, 7.6, 0, -9, -90), 11, AMARELO)
	Moveis.sofa(em(q, 13.4, 0, -16.6, 180), 7, AZUL)
	Moveis.sofa(em(q, 13.4, 0, -1.4), 7, ROSA)
	Moveis.mesaDeCentro(em(q, 13.4, 0, -9), 4, 3)
	q:ponto("sofa_da_sala", 11, 3, -9, -90)
	-- fotos de quem está na casa
	local f = em(q, -19.7, 0, -9.6, -90)
	f:enfeite("Painel", -8.2, 8.2, 1.4, 11, -0.2, 0, AZUL:Lerp(World.azul, 0.5))
	local cores = { ROSA, AMARELO, World.lima, World.laranja, World.ciano, World.vermelho }
	for i = 0, 11 do
		local x, y = -6.6 + i % 6 * 2.64, 3 + i // 6 * 3.9
		f:enfeite("Foto", x - 1.1, x + 1.1, y - 1.2, y + 1.9, -0.34, -0.2, cores[i % 6 + 1], LUZ)
		f:enfeite("Rosto", x - 0.45, x + 0.45, y + 0.3, y + 1.3, -0.4, -0.34, World.betula)
		f:enfeite("Rosto", x - 0.8, x + 0.8, y - 1.2, y + 0.2, -0.4, -0.34, World.preto)
	end
	for i, p in { { -14.6, -14 }, { -10.6, -11.4 }, { -14.4, -7.6 }, { -10.8, -5.4 } } do
		q:coluna("Pufe", p[1], p[2], 0, 1.6, 3, cores[i])
	end
	Moveis.planta(em(q, -17.6, 0, -0.4), 7)
	Moveis.planta(em(q, 17.6, 0, 7.6), 7)
	-- cozinha: bancada na parede, ilha com fogão e geladeira
	local b = em(q, -19.7, 0, 9.9, -90)
	b:caixa("Bancada", -2.5, 2.5, 0, 3, -2, 0, World.lima)
	b:caixa("Tampo", -2.6, 2.6, 3, 3.3, -2.2, 0, BRANCO, Enum.Material.Marble)
	b:enfeite("Pia", -1.2, 1.2, 3.3, 3.36, -1.6, -0.5, E.ACO)
	b:enfeite("Torneira", -0.1, 0.1, 3.3, 4.6, -0.5, -0.3, E.ACO)
	b:caixa("Armario", -2.5, 2.5, 6.6, 9.4, -1.4, 0, BRANCO)
	local g = em(q, -19.7, 0, 19, -90)
	g:caixa("Geladeira", -1.8, 1.8, 0, 7.6, -2.6, 0, E.ACO)
	g:enfeite("Geladeira", -1.85, 1.85, 4.6, 4.7, -2.7, -2.6, World.cinza)
	for _, y in { 3, 5.4 } do
		g:enfeite("Puxador", 1.2, 1.4, y, y + 1.2, -2.85, -2.6, World.cinza)
	end
	local i = em(q, -11.6, 0, 9)
	i:caixa("Ilha", -3.6, 3.6, 0, 3, -1.4, 1.4, World.laranja)
	i:caixa("Tampo", -3.9, 3.9, 3, 3.3, -1.7, 1.7, BRANCO, Enum.Material.Marble)
	i:enfeite("Fogao", -2.8, 0.4, 3.3, 3.38, -1.1, 1.1, World.preto)
	for _, x in { -2, -0.4 } do
		for _, z in { -0.55, 0.55 } do
			i:coluna("Boca", x, z, 3.38, 3.5, 0.8, World.cinza, false)
		end
	end
	i:caixa("Coifa", -2.8, 0.4, 7.8, 8.8, -1.2, 1.2, E.ACO)
	i:enfeite("Coifa", -1.7, -0.7, 8.8, TETO - PISO, -0.5, 0.5, E.ACO)
	i:ponto("cozinha", 0, 3, 3.8, 0)
	Moveis.mesaDeReuniao(em(q, 9.6, 0, 11.6), 14, 4, BRANCO, World.ciano)
	q:ponto("mesa_da_casa", 9.6, 3, 5.8, 180)
	for _, p in { { -10, -12 }, { 12, -9 }, { 0, -2 }, { -10, 12 }, { 10, 12 } } do
		q:luminaria(p[1], TETO - PISO, p[2], 5, 2, 24, 0.3, true)
	end
	q:luminaria(0, TETO - PISO, -21, 3, 1.4, 12, 0.25, true)
	-- placas dos corredores
	for _, s in { -1, 1 } do
		M.placa(
			q,
			if s > 0 then "Quarto Céu · Banheiro" else "Quarto Selva · Confessionário",
			s * 19.7,
			9.9,
			4.5,
			s * 90,
			7
		)
	end
end

---------------------------------------------------------------------------------------------
-- Alas

local function quarto(o: Kit.Obra, s: number)
	local q = o:grupo(if s > 0 then "QuartoCeu" else "QuartoSelva")
	local manta = if s > 0 then AZUL else World.lima
	local parede = if s > 0 then AZUL:Lerp(BRANCO, 0.45) else World.verde:Lerp(World.folha, 0.3)
	cx(q, s, "Carpete", 20.3, 56.5, 0, 0.06, ZE + 0.3, 1.7, if s > 0 then BRANCO else World.verde, TECIDO, false)
	-- parede das cabeceiras e a do lado da sala pintadas
	cx(q, s, "Pintura", 34.6, 56.5, 0, TETO - PISO, 1.6, 1.7, parede, nil, false)
	cx(q, s, "Pintura", 20.3, 20.4, 0, TETO - PISO, ZE + 0.3, 1.7, parede, nil, false)
	for _, x in { 40.2, 50 } do
		M.cama(em(q, s * x, 0, -2.4), 4.4, manta)
		q:ponto("cama_da_casa", s * x, 3, -8.4, 180)
	end
	for _, z in { -13.4, -4 } do
		M.cama(em(q, s * 24.6, 0, z, -s * 90), 4.4, manta)
		q:ponto("cama_da_casa", s * 30.4, 3, z, -s * 90)
	end
	for _, z in { -14.4, -7 } do
		M.guardaRoupa(em(q, s * 55.4, 0, z, s * 90), 6)
	end
	if s > 0 then
		-- nuvens
		for i, n in { { 38, 9.4 }, { 45.2, 10 }, { 52.6, 9.2 } } do
			for k = -1, 1 do
				local x, y = n[1] + k * 1.4, n[2] + (if k == 0 then 0.5 else 0)
				q:enfeite("Nuvem", x - 1.1, x + 1.1, y - 0.7, y + 0.5, 1.2 - i * 0.05, 1.6, BRANCO)
			end
		end
	else
		M.jardimVertical(em(q, -45, 0, 1.6), 20, 6, TETO - PISO - 0.4)
		for _, x in { -36.4, -54.6 } do
			Moveis.planta(em(q, x, 0, -17), 8)
		end
	end
	for _, x in { 28, 40, 50 } do
		q:luminaria(s * x, TETO - PISO, -9, 4, 1.6, 22, 0.28, s > 0)
	end
	-- corredor da ala
	cx(q, s, "Piso", 20.3, 56.5, 0, 0.06, 2.3, 6.7, World.carvalho, LENHO, false)
	for _, x in { 27, 46 } do
		q:luminaria(s * x, TETO - PISO, 4.5, 4, 1, 16, 0.26, true)
	end
	Moveis.quadro(em(q, s * 56.5, 0, 4.5, s * 90), 5.6, 3, 4, 2)
	M.placa(q, if s > 0 then "Quarto Céu" else "Quarto Selva", s * 32, 10, 2.3, 180, 6)
end

local function banheiro(o: Kit.Obra)
	local q = o:grupo("Banheiro")
	q:enfeite("Piso", 20.3, 37.7, 0, 0.06, 7.3, TRAS - 1, World.ciano:Lerp(BRANCO, 0.6), Enum.Material.Marble)
	q:enfeite("Azulejo", 37.6, 37.7, 0, TETO - PISO, 7.3, TRAS - 1, World.ciano:Lerp(BRANCO, 0.35))
	for _, z in { 9.8, 14, 18.2 } do
		M.box(em(q, 35.6, 0, z, 90))
	end
	q:ponto("banho", 31.4, 3, 14, 90)
	D.cabines(em(q, 25.4, 0, 18.9), 2)
	local p = em(q, 20.3, 0, 11.4, -90)
	p:caixa("Bancada", -3.2, 3.2, 1.6, 3, -1.8, 0, BRANCO, Enum.Material.Marble)
	for _, x in { -1.6, 1.6 } do
		p:enfeite("Cuba", x - 0.8, x + 0.8, 3, 3.3, -1.5, -0.4, World.branco)
		p:enfeite("Torneira", x - 0.1, x + 0.1, 3.3, 4.2, -0.4, -0.2, E.ACO)
	end
	local e = p:enfeite("Espelho", -3.2, 3.2, 4.4, 9, -0.14, 0, World.vidro, Mat.glass)
	e.Reflectance = 0.45
	q:luminaria(28, TETO - PISO, 13, 6, 1.4, 22, 0.32, true)
	M.placa(o, "Banheiro", 29, 10, 6.7, 0, 5)
end

-- aqui y = 0 é a calçada; o que fica no piso da casa usa `d`, `c` e `q`
local function halls(o: Kit.Obra)
	local p = em(o, 0, PISO, 0)
	-- hall do quarto do líder, com a escada
	local q = p:grupo("HallDoLider")
	q:enfeite("Piso", 38.3, 56.5, 0, 0.06, 7.3, TRAS - 1, World.preto, Enum.Material.Marble)
	q:enfeite("Tapete", 40.5, 47.5, 0.06, 0.12, 8, TRAS - 1.4, AMARELO, TECIDO)
	local l = em(q, 38.3, 0, 14, -90)
	l:enfeite("Painel", -5.6, 5.6, 0.4, 10.6, -0.2, 0, World.preto)
	l:letreiroGrande("LÍDER", 0, 6.4, -0.2, 9, 3, World.preto, AMARELO)
	o:lance(50, 56.5, 18, 7, PISO, Casa.ANDAR, PISO, BRANCO, AMARELO)
	o:barra("Corrimao", Vector3.new(50, 3.8, 18), Vector3.new(50, 15.6, 7), 0.25, 0.25, World.latao)
	q:luminaria(44, TETO - PISO, 14, 4, 2, 22, 0.32, true)
	-- despensa, abastecida pela produção
	local d = p:grupo("Despensa")
	d:enfeite("Piso", -37.7, -20.3, 0, 0.06, 7.3, TRAS - 1, World.cinzaClaro)
	for i, z in { 10.6, 17.8 } do
		MercadoMoveis.prateleira(em(d, -37.6, 0, z, -90), 6, 4, "mercearia", i * 5)
	end
	MercadoMoveis.prateleira(em(d, -29, 0, 7.4, 180), 8, 4, "bebidas", 3)
	d:ponto("despensa", -31, 3, 15, 90)
	d:luminaria(-29, TETO - PISO, 14, 6, 1.4, 22, 0.32, true)
	M.placa(p, "Despensa", -19.7, 9.4, 15, -90, 5)
	-- confessionário: cadeira de frente para o espelho da câmera
	local c = p:grupo("Confessionario")
	c:enfeite("Carpete", -56.5, -38.3, 0, 0.06, 7.3, TRAS - 1, World.roxo:Lerp(World.preto, 0.4), TECIDO)
	o:parede("z", -43, 7.3, TRAS - 1, 0, TETO, 0.6, World.roxo:Lerp(World.preto, 0.4), { { 11, 17, 3, 8 } })
	local m = o:caixa("Espelho", -43.1, -42.9, 3, 8, 11, 17, World.vidro, Mat.glass)
	m.Transparency, m.Reflectance = 0.45, 0.25
	E.camera(em(c, -40.4, 0, 14, 90))
	local f = em(c, -56.5, 0, 14, -90)
	f:enfeite("Painel", -6.6, 6.6, 0, TETO - PISO, -0.3, 0, World.roxo)
	for i = 0, 4 do
		f:enfeite(
			"Luz",
			-6 + i * 3 - 0.2,
			-6 + i * 3 + 0.2,
			0.6,
			10.8,
			-0.4,
			-0.3,
			if i % 2 == 0 then ROSA else AZUL,
			LUZ
		)
	end
	olho(em(f, 0, 0, -0.4), 7.4, 4.6)
	M.poltrona(em(c, -52, 0, 14, -90), World.vermelho)
	c:ponto("confessionario", -48.6, 3, 14, -90)
	c:luminaria(-49, TETO - PISO, 14, 3, 2, 18, 0.3, true)
	M.placa(p, "Confessionário", -48, 10, 6.7, 0, 7)
end

---------------------------------------------------------------------------------------------
-- Quarto do líder e corredor das câmeras

local function lider(o: Kit.Obra)
	local g = o:grupo("QuartoDoLider")
	local a, topo = Casa.ANDAR, 23.4
	local porta = vao(33, 41, a, 9)
	g:parede("x", TRAS - 0.5, 26, MX, a, topo, 1, BRANCO, { { 28, 49, a, 21.6 } }, GRAFITE)
	M.vidraca(g, "x", TRAS - 0.5, { 28, 49, a, 21.6 }, 5.2, { porta })
	g:parede("x", -7.5, 26, MX, a, topo, 1, GRAFITE, {}, BRANCO)
	g:parede("z", 26.5, -7, TRAS - 1, a, topo, 1, GRAFITE, {}, BRANCO)
	g:parede("z", MX - 0.5, -7, TRAS - 1, a, topo, 1, BRANCO, { { 8, 18, a + 3, 20 } }, GRAFITE)
	M.vidraca(g, "z", MX - 0.5, { 8, 18, a + 3, 20 }, 5)
	g:caixa("Cobertura", 25.6, MX + 0.4, topo, topo + 1, -8.4, TRAS + 1.6, BRANCO)
	g:guarda("z", 50, 7, 20, a, World.latao)
	g:guarda("x", 20, 50, 56.5, a, World.latao)
	local q = em(g, 0, a, 0)
	q:laje("Carpete", 27, 56.5, -7, TRAS - 1, 0, 0.06, World.arenito, { { 50, 56.5, 7, 20 } }, TECIDO)
	q:enfeite("Painel", 27, 56.5, 0, topo - a, -7, -6.9, World.marrom, Enum.Material.Wood)
	M.cama(em(q, 40, 0.06, -3, 180), 6, AMARELO)
	q:ponto("lider", 40, 3, 4, 0)
	local c = em(q, 40, 0, -6.9, 180)
	c:letreiroGrande("LÍDER", 0, 8, 0, 9, 2.4, World.marrom, AMARELO)
	-- monitores para espiar a casa
	local t = em(q, 27, 0, 12, -90)
	for i = 0, 5 do
		local x, y = -4 + i % 3 * 4, 4.6 + i // 3 * 2.5
		t:enfeite("Monitor", x - 1.8, x + 1.8, y - 1.1, y + 1.1, -0.3, 0, World.preto)
		t:enfeite(
			"Monitor",
			x - 1.6,
			x + 1.6,
			y - 0.9,
			y + 0.9,
			-0.36,
			-0.3,
			({ AZUL, World.lima, ROSA })[i % 3 + 1],
			LUZ
		)
	end
	t:ponto("monitores_do_lider", 0, 3, -4, 180)
	Moveis.sofa(em(q, 35, 0, 12, 90), 7, BRANCO)
	M.balcaoDeBar(em(q, 53.6, 0, -2.6, 90), 6, 2, World.marrom, BRANCO)
	Moveis.planta(em(q, 28.8, 0, -4.8), 7)
	for _, p in { { 34, 2 }, { 46, 2 }, { 40, 14 } } do
		q:luminaria(p[1], topo - a, p[2], 4, 2, 24, 0.32, true)
	end
end

local function corredor(o: Kit.Obra)
	local q = o:grupo("CorredorDasCameras")
	for _, s in { -1, 1 } do
		cx(q, s, "Carpete", 4.6, 56.5, 0, 0.05, FRENTE + 1, ZE - 0.3, World.preto, TECIDO, false)
		for _, x in { 13, 30, 47 } do
			q:luminaria(s * x, TETO - PISO, -20.6, 3, 0.4, 9, 0.12)
		end
		q:ponto("camera_da_casa", s * 38.6, 3, -23.4, 180)
	end
	-- central da produção, atrás da plateia do lado sul
	local g = o:grupo("Central")
	local c = em(g, 0, -PISO, 0)
	c:caixa("Base", -56.4, -42, -1, PISO, -62, -38, World.cinzaClaro)
	local porta = vao(-52, -48, PISO)
	c:parede("z", -42.5, -62, -38, 0, 11, 1, BRANCO, { { -56, -44, 3.4, 8 } }, GRAFITE)
	M.vidraca(c, "z", -42.5, { -56, -44, 3.4, 8 }, 4)
	c:parede("x", -38.5, -56.4, -43, 0, 11, 1, BRANCO, { porta }, GRAFITE)
	M.porta(c, "x", -38.5, porta) -- abre para fora: a mesa fica logo atrás
	c:parede("x", -61.5, -56.4, -43, 0, 11, 1, GRAFITE, {}, BRANCO)
	c:caixa("Cobertura", -56.4, -41.6, 11, 11.8, -62.4, -37.6, BRANCO)
	M.placa(c, "Produção", -50, 10, -38, 180, 6)
	local d = em(c, 0, PISO, 0)
	E.mesaDeCorte(em(d, -56.4, 0, -50, -90), 20, { AZUL, World.lima, ROSA, BRANCO, AMARELO })
	for _, z in { -56, -50, -44 } do
		Moveis.cadeira(em(d, -49.4, 0, z, 90), World.preto)
	end
	d:ponto("central_do_reality", -46.4, 3, -53, 90)
	d:luminaria(-49, 11 - PISO, -50, 2, 8, 22, 0.3, true)
end

function Casa.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	palco(o)
	paredes(o)
	local q = em(o, 0, PISO, 0)
	sala(q)
	for _, s in { -1, 1 } do
		quarto(q, s)
	end
	banheiro(q)
	corredor(q)
	halls(o)
	lider(o)
	Jardim.construir(o:grupo("Jardim"))
end

return Casa
