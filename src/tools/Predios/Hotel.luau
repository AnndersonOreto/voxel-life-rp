--!strict
-- Hotel (VOX-29): torre creme e dourada, com varandas, na Rua do Hotel.
--
--   Subsolo  garagem com 20 vagas (uma por quarto); a rampa sobe para a Rua Leste.
--   Térreo   saguão com recepção e piano, restaurante e cozinha a oeste; bar, gerência e
--            banheiros a leste.
--   2º e 3º  8 quartos em cada andar (201 a 208 e 301 a 308), todos com varanda.
--   4º andar 4 suítes (401 a 404).
--   Terraço  Salão de Jogos e deck (HotelTerraco).
--
-- Lote de 230 x 142, com o meio em (0, 0). z negativo = Rua do Hotel; x positivo = leste do
-- lote. O lado de fora (embarque, piscina, jardins) fica em HotelPatio, os quartos em
-- HotelQuartos e as peças em HotelMoveis.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Elevador = require(script.Parent.Elevador)
local H = require(script.Parent.HospitalMoveis)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local Patio = require(script.Parent.HotelPatio)
local Quartos = require(script.Parent.HotelQuartos)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local Terraco = require(script.Parent.HotelTerraco)

local World = Style.World
local Mat = Style.Material
local MARMORE = Enum.Material.Marble
local TABUA = Enum.Material.WoodPlanks
local TECIDO = Enum.Material.Fabric
local LENHO = Enum.Material.Wood

local Hotel = {}

Hotel.NOME = "VOXEL PALACE"
Hotel.LARGURA = 230
Hotel.FUNDO = 142

local SUB = -12
local PISO = 1
local A2 = 17
local A3 = 30
local A4 = 43
local COB = 57
local LAJE = 1

Hotel.NIVEIS = { garagem = SUB, terreo = PISO, a2 = A2, a3 = A3, a4 = A4, terraco = COB }
Hotel.SUBSOLO = {
	{ -69, 69, SUB - 7, -0.6, -36, 26 }, -- garagem
	{ 60, 113, SUB - 7, 3, -17, 7 }, -- rampa (aberta)
	Patio.BURACO, -- piscina
}
Hotel.AGUA = { Patio.AGUA }

-- Paredes de fora: x = ±64, z = -31 (frente) e 21 (fundos). O núcleo (escada e elevadores)
-- fica entre x = ±17, atrás do corredor (z de -9 a -1).
local X, ZF, ZT, C = 64, -31, 21, 17
local NORTE, SUL = -9, -1
local MEIO = 40.5 -- parede entre os quartos de cada ala
local ESCADA = { 3.5, 16.7, 3.5, 20.5 }
local ELEVADORES = { -8.9, -1.1 }

local CREME, PAREDE, VINHO, OURO = M.CREME, M.PAREDE, M.VINHO, M.OURO
local MADEIRA, BRANCO = M.MADEIRA, M.BRANCO
local em, lados, placa = P.em, P.lados, M.placa

-- Quartos de cada ala: meio e meia largura
local MODULOS = { { x = 28.75, m = 11.35 }, { x = 52.15, m = 11.35 } }
local SUITE = { x = 40.4, m = 23.1 }

local function porta(o: Kit.Obra, eixo: string, pos: number, v: Kit.Vao, inverte: boolean?)
	o:portaNoVao(eixo, pos, v, MADEIRA, OURO, false, inverte)
end

local function vao(a: number, b: number, y: number, altura: number?): Kit.Vao
	return { math.min(a, b), math.max(a, b), y, y + (altura or 8.4) }
end

-- Vidro com montantes dourados num vão da parede.
local function vidraca(o: Kit.Obra, eixo: string, pos: number, v: Kit.Vao, passo: number?)
	local f = o:naParede(eixo, pos, (v[1] + v[2]) / 2)
	local m = (v[2] - v[1]) / 2
	P.azulado(f, -m, m, v[3], v[4], -0.12, 0.12)
	local n = math.max(1, math.floor(m * 2 / (passo or 4.6)))
	for i = 0, n do
		local x = -m + i * m * 2 / n
		f:enfeite("Montante", x - 0.14, x + 0.14, v[3], v[4], -0.35, 0.35, OURO)
	end
	f:enfeite("Montante", -m, m, v[4] - 0.25, v[4], -0.35, 0.35, OURO)
end

---------------------------------------------------------------------------------------------
-- Casca

-- Varanda de um quarto. A obra vem com a rua em -Z, no meio da janela, no piso do andar.
local function varanda(o: Kit.Obra, s: number)
	local d0, d1 = lados(s, -1.7, 2.5)
	for _, r in Kit.recortar(-9, 9, 0, 10, { { d0, d1, 0, 8.6 } }) do
		P.azulado(o, r[1], r[2], r[3], r[4], -0.1, 0.1)
	end
	for _, x in { -9, d0, d1, 9 } do
		o:enfeite("Montante", x - 0.15, x + 0.15, 0, 10, -0.35, 0.35, OURO)
	end
	o:enfeite("Montante", -9, 9, 9.8, 10, -0.35, 0.35, OURO)
	o:enfeite("Montante", d0, d1, 8.6, 8.8, -0.3, 0.3, OURO)
	-- porta de correr, aberta para o lado
	local p0, p1 = d1 + 0.1, d1 + 4
	if s < 0 then
		p0, p1 = d0 - 4, d0 - 0.1
	end
	local folha = o:vidro(p0, p1, 0.2, 8.5, -0.45, -0.3)
	folha.Name = "PortaDeCorrer"
	o:caixa("Varanda", -11.1, 11.1, -1, 0, -6.2, -0.5, BRANCO)
	o:enfeite("Deck", -11, 11, 0, 0.06, -6, -0.5, World.carvalho, TABUA)
	o:guarda("x", -5.9, -11.1, 11.1, 0, OURO)
	M.poltrona(em(o, -s * 6.6, 0, -2.9, -s * 150), World.quartzo)
	o:coluna("Mesinha", -s * 9.4, -3.6, 0, 1.8, 1.8, World.branco)
end

local function casca(o: Kit.Obra)
	o:laje("Base", -X - 0.5, X + 0.5, ZF - 0.5, ZT + 0.5, -1, PISO, World.cinzaClaro, { ESCADA })
	for _, y in { A2, A3, A4 } do
		o:laje("Laje", -X + 0.5, X - 0.5, ZF + 0.5, ZT - 0.5, y - LAJE, y, BRANCO, { ESCADA })
	end
	-- a laje do terraço passa por cima das varandas
	o:laje("Laje", -X - 1.6, X + 1.6, ZF - 6.8, ZT + 6.8, COB - LAJE, COB, BRANCO, { ESCADA })
	o:enfeite("Cornija", -X - 1.9, X + 1.9, COB - 1.2, COB - 0.3, ZF - 7.1, ZF - 6.8, OURO)
	o:enfeite("Cornija", -X - 1.9, X + 1.9, COB - 1.2, COB - 0.3, ZT + 6.8, ZT + 7.1, OURO)
	for _, s in { -1, 1 } do
		local a, b = lados(s, X + 1.6, X + 1.9)
		o:enfeite("Cornija", a, b, COB - 1.2, COB - 0.3, ZF - 6.8, ZT + 6.8, OURO)
	end

	-- térreo
	local entrada = vao(-5, 5, PISO, 9.4)
	local frente = {
		vao(-61.5, -34.5, PISO + 1, 11),
		vao(-30, 30, PISO, 14.4),
		vao(33.4, 44.6, PISO + 7.4, 3.4),
		vao(47.5, 61.5, PISO + 1, 11),
	}
	o:parede("x", ZF, -X - 0.5, X + 0.5, PISO, A2, 1, CREME, frente)
	vidraca(o, "x", ZF, frente[1])
	vidraca(o, "x", ZF, frente[3])
	vidraca(o, "x", ZF, frente[4])
	for _, r in Kit.recortar(-30, 30, PISO, PISO + 14.4, { entrada }) do
		P.azulado(o, r[1], r[2], r[3], r[4], ZF - 0.12, ZF + 0.12)
	end
	for _, x in { -30, -23.8, -17.5, -11.2, -5, 5, 11.2, 17.5, 23.8, 30 } do
		o:enfeite("Montante", x - 0.2, x + 0.2, PISO, PISO + 14.4, ZF - 0.45, ZF + 0.45, OURO)
	end
	o:enfeite("Montante", -30, 30, entrada[4], entrada[4] + 0.5, ZF - 0.4, ZF + 0.4, OURO)
	o:portaNoVao("x", ZF, entrada, OURO, OURO, true)

	local terraco = vao(-8, -2, PISO, 9)
	local oeste = { vao(-29, -10, PISO + 1, 11), vao(1, 19, PISO + 1, 11) }
	o:parede("z", -X, ZF + 0.5, ZT - 0.5, PISO, A2, 1, CREME, { oeste[1], oeste[2], terraco })
	vidraca(o, "z", -X, oeste[1])
	vidraca(o, "z", -X, oeste[2])
	o:portaNoVao("z", -X, terraco, OURO, OURO, true)
	local leste = { vao(-28, -12, PISO + 1, 11), vao(-8, -2, PISO + 1, 11), vao(1, 19, PISO + 1, 11) }
	o:parede("z", X, ZF + 0.5, ZT - 0.5, PISO, A2, 1, CREME, leste)
	for _, v in leste do
		vidraca(o, "z", X, v)
	end

	local servico, piscina, doBar = vao(-26, -22, PISO), vao(18.4, 24.6, PISO, 9.4), vao(43, 49.4, PISO, 9.4)
	local tras = { vao(-61.5, -35, PISO + 1, 11), vao(28.4, 41.4, PISO + 1, 11), vao(51, 61.5, PISO + 1, 11) }
	o:parede("x", ZT, -X - 0.5, X + 0.5, PISO, A2, 1, CREME, { tras[1], tras[2], tras[3], servico, piscina, doBar })
	for _, v in tras do
		vidraca(o, "x", ZT, v)
	end
	porta(o, "x", ZT, servico, true)
	o:portaNoVao("x", ZT, piscina, OURO, OURO, true, true)
	o:portaNoVao("x", ZT, doBar, OURO, OURO, true, true)

	-- andares dos quartos
	for i, y in { A2, A3, A4 } do
		local y1 = if i == 3 then COB - LAJE else y + 13
		local vaos: { Kit.Vao } = {}
		for _, q in MODULOS do
			for _, s in { -1, 1 } do
				table.insert(vaos, vao(s * q.x - 9, s * q.x + 9, y, 10))
			end
		end
		local atras = table.clone(vaos)
		local meio = vao(-15.6, 15.6, y + 0.4, 12)
		table.insert(vaos, meio)
		o:parede("x", ZF, -X - 0.5, X + 0.5, y, y1, 1, CREME, vaos)
		vidraca(o, "x", ZF, meio, 3.9)
		local janelinha = vao(7.6, 12.6, y + 6.6, 5)
		table.insert(atras, janelinha)
		o:parede("x", ZT, -X - 0.5, X + 0.5, y, y1, 1, CREME, atras)
		vidraca(o, "x", ZT, janelinha, 2.5)
		for _, q in MODULOS do
			for _, s in { -1, 1 } do
				-- a porta da varanda acompanha o lado da porta do quarto
				varanda(em(o, s * q.x, y, ZF), if i == 3 then -s else s)
				varanda(em(o, s * q.x, y, ZT, 180), if i == 3 then s else -s)
			end
		end
		for _, s in { -1, 1 } do
			local ponta = vao(NORTE + 1, SUL - 1, y + 1.6, 9)
			o:parede("z", s * X, ZF + 0.5, ZT - 0.5, y, y1, 1, CREME, { ponta })
			vidraca(o, "z", s * X, ponta, 3)
		end
		o:enfeite("Faixa", -C + 0.6, C - 0.6, y - 1, y + 0.4, ZF - 0.9, ZF - 0.5, BRANCO)
	end

	-- pilares entre as varandas, do chão ao terraço
	for _, s in { -1, 1 } do
		for _, x in { C, MEIO, X } do
			local px = s * (if x == X then X - 0.1 else x)
			for _, z in { { ZF - 6.6, ZF - 0.5 }, { ZT + 0.5, ZT + 6.6 } } do
				o:caixa("Pilar", px - 0.6, px + 0.6, A2 - LAJE, COB - LAJE, z[1], z[2], CREME)
				local fora = if z[1] < 0 then z[1] else z[2]
				local dentro = if z[1] < 0 then fora + 1.4 else fora - 1.4
				o:caixa(
					"Coluna",
					px - 0.7,
					px + 0.7,
					0,
					A2 - LAJE,
					math.min(fora, dentro),
					math.max(fora, dentro),
					BRANCO
				)
				o:enfeite("Friso", px - 0.2, px + 0.2, A2, COB - 1, fora - 0.12, fora + 0.12, OURO)
			end
		end
		-- lâminas nas paredes cegas dos lados
		for _, z in { -28, -24.6, -21.2, -17.8, -14.4, 4.4, 7.8, 11.2, 14.6, 18 } do
			local a, b = lados(s, X + 0.5, X + 1.3)
			o:enfeite("Lamina", a, b, A2, COB - 1, z - 0.2, z + 0.2, OURO)
		end
		local a, b = lados(s, X + 0.5, X + 1.1)
		o:enfeite("Faixa", a, b, A2 - 1.2, A2, ZF - 0.5, ZT + 0.5, BRANCO)
	end
	-- painel dos fundos, no meio
	for _, x in { -13, -9.2, -5.4, -1.6, 2.2, 14.8 } do
		o:enfeite("Lamina", x - 0.2, x + 0.2, A2, COB - 1, ZT + 0.5, ZT + 1.3, OURO)
	end
end

---------------------------------------------------------------------------------------------
-- Escada, elevadores e sala de serviço de cada andar

local function escada(o: Kit.Obra, y0: number, y1: number, cheia: boolean)
	local ym = (y0 + y1) / 2
	local base = if cheia then y0 else nil
	o:lance(3.5, 9.8, 3.5, 15.3, y0, ym, base, BRANCO, VINHO)
	o:lance(10.4, 16.7, 15.3, 3.5, ym, y1, base, BRANCO, VINHO)
	o:caixa("Patamar", 3.5, 16.7, if cheia then y0 else ym - 0.8, ym, 15.3, 20.5, BRANCO)
	o:caixa("Divisa", 9.8, 10.4, y0, y1 + 3.4, 4.4, 15.3, PAREDE)
	o:enfeite("Corrimao", 9.6, 10.6, y1 + 3.4, y1 + 3.7, 4.3, 15.4, OURO)
	o:luminaria(10.1, ym + 6.4, 19.6, 5, 0.9, 17, 0.25)
end

local function nucleo(o: Kit.Obra)
	local g = o:grupo("Nucleo")
	local andares = { SUB, PISO, A2, A3, A4, COB }
	local servicos = { "Máquinas", "Malas", "Rouparia", "Rouparia", "Rouparia", "Depósito" }
	for i, y in andares do
		local teto = if y == COB then COB + 13 else andares[i + 1] - (if y == SUB then 2 else LAJE)
		if y ~= COB then
			escada(g:grupo("Escada"), y, andares[i + 1], i == 1)
		end
		if y == COB then
			-- no terraço não há lance subindo: guarda-corpo no vão
			g:guarda("x", 3.7, 3.5, 9.8, y, OURO)
		end
		g:parede("z", -C, SUL, ZT - 0.5, y, teto, 0.6, PAREDE)
		g:parede("z", C, SUL, ZT - 0.5, y, teto, 0.6, PAREDE)
		g:parede("z", 3.1, SUL, ZT - 0.5, y, teto, 0.6, PAREDE)
		-- frente: passagem de serviço, dois elevadores e a escada
		local servico = vao(-16.6, -13.2, y)
		g:parede("x", SUL + 0.3, -C + 0.3, -12.7, y, teto, 0.6, PAREDE, { servico })
		porta(g, "x", SUL + 0.3, servico)
		g:caixa("Parede", -5.1, -4.9, y, teto, SUL, SUL + 0.6, PAREDE)
		g:caixa("Verga", 3.4, 16.7, y + 9.4, teto, SUL, SUL + 0.6, PAREDE)
		placa(g, "Escada", 10, y + 10.4, SUL - 0.05, 0, 6)
		-- sala de serviço atrás dos elevadores
		P.piso(g, -16.7, -12.7, SUL + 0.6, 6, y, World.cinzaClaro, MARMORE)
		P.piso(g, -16.7, 2.8, 6, ZT - 0.5, y, World.cinzaClaro, MARMORE)
		placa(g, servicos[i], -14.9, y + 9.6, SUL - 0.05, 0, 3.6)
		g:luminaria(-7, teto, 13, 6, 0.9, 20, 0.25)
		if y == SUB then
			for k = 0, 2 do
				g:caixa("Boiler", -14 + k * 5, -10.4 + k * 5, y, y + 6, 15.6, 19.6, World.pedra)
				g:enfeite("Cano", -12.4 + k * 5, -12 + k * 5, y + 6, teto, 17.4, 17.8, World.terracota)
			end
		else
			H.armario(em(g, -12.6, y, ZT - 1.4), 6.6, 8)
			H.armario(em(g, -5.6, y, ZT - 1.4), 6.6, 8)
			if y == PISO or y == COB then
				for k = 0, 2 do
					local cor = ({ World.azul, World.vermelho, World.marrom })[k + 1]
					g:caixa("Mala", 0.4, 2.4, y, y + 2.4 + k * 0.5, 8 + k * 3.2, 10.4 + k * 3.2, cor)
				end
			else
				for k = 0, 2 do
					g:caixa("Lavadora", -0.2, 2.7, y, y + 3.6, 7.4 + k * 3.4, 10.4 + k * 3.4, World.branco)
					em(g, -0.2, y, 8.9 + k * 3.4, 90):disco("Tampa", 0, 2, -0.05, 2, 0.12, World.vidroEscuro)
				end
			end
		end
	end
	local lista = {
		{ nome = "Garagem", sigla = "G", y = SUB, teto = -1 },
		{ nome = "Recepção", sigla = "T", y = PISO, teto = A2 - LAJE },
		{ nome = "Quartos 201 a 208", sigla = "2", y = A2, teto = A3 - LAJE },
		{ nome = "Quartos 301 a 308", sigla = "3", y = A3, teto = A4 - LAJE },
		{ nome = "Suítes", sigla = "4", y = A4, teto = COB - LAJE },
		{ nome = "Salão de Jogos", sigla = "S", y = COB, teto = COB + 13 },
	}
	for i, x in ELEVADORES do
		Elevador.construir(em(g, x, 0, SUL + Elevador.FUNDO / 2), `Hotel {i}`, lista, PAREDE)
	end
end

---------------------------------------------------------------------------------------------
-- Térreo

local function saguao(o: Kit.Obra)
	local y, teto = PISO, A2 - LAJE
	P.piso(o, -32, 32, -30.5, SUL, y, World.quartzo, MARMORE)
	P.piso(o, 17.3, 27, SUL, 20.5, y, World.quartzo, MARMORE)
	-- estrela de mármore escuro no meio e tapete da porta
	o:enfeite("Tapete", -4.4, 4.4, y + 0.06, y + 0.12, -30.4, -24, VINHO, TECIDO)
	o:coluna("Mosaico", 0, -16, y + 0.05, y + 0.09, 15, OURO, false)
	o:coluna("Mosaico", 0, -16, y + 0.07, y + 0.11, 14, VINHO, false)
	o:coluna("Mosaico", 0, -16, y + 0.09, y + 0.13, 10.6, World.quartzo, false)
	-- mesa redonda com arranjo de flores
	o:coluna("Mesa", 0, -16, y, y + 2.8, 1.4, OURO)
	o:coluna("Mesa", 0, -16, y + 2.8, y + 3.1, 5, World.quartzo)
	o:coluna("Jarro", 0, -16, y + 3.1, y + 4.6, 1.3, World.ciano, false)
	for i = 0, 6 do
		local t = i * math.pi * 2 / 7
		local x, z = math.cos(t) * 0.9, -16 + math.sin(t) * 0.9
		o:enfeite("Folhagem", x - 0.3, x + 0.3, y + 4.5, y + 5.9, z - 0.3, z + 0.3, World.folha, Enum.Material.Grass)
		local cor = if i % 2 == 0 then World.branco else World.rosa
		o:enfeite("Flor", x - 0.42, x + 0.42, y + 5.8, y + 6.6, z - 0.42, z + 0.42, cor)
	end
	Moveis.lustre(em(o, 0, 0, -16), y + 11.4, teto, 11, 34)

	-- colunas
	for _, s in { -1, 1 } do
		for _, z in { -24, -7 } do
			o:caixa("Coluna", s * 15 - 0.9, s * 15 + 0.9, y, teto, z - 0.9, z + 0.9, BRANCO, MARMORE)
			o:enfeite("Base", s * 15 - 1.2, s * 15 + 1.2, y, y + 0.8, z - 1.2, z + 1.2, OURO)
			o:enfeite("Capitel", s * 15 - 1.2, s * 15 + 1.2, teto - 0.8, teto, z - 1.2, z + 1.2, OURO)
		end
	end

	-- recepção, a leste, de frente para o saguão
	local b = em(o, 23.4, y, -19.6, 90)
	b:caixa("Balcao", -7.5, 7.5, 0, 3.3, -0.9, 0.9, MADEIRA, LENHO)
	b:caixa("Tampo", -7.9, 7.9, 3.3, 3.65, -1.4, 1.2, World.quartzo, MARMORE)
	b:enfeite("Friso", -7.5, 7.5, 0.3, 0.55, -1, -0.9, OURO)
	b:enfeite("Friso", -7.5, 7.5, 2.8, 3.05, -1, -0.9, OURO)
	for _, x in { -4.6, 0, 4.6 } do
		b:enfeite("Tela", x - 1, x + 1, 4.1, 5.4, 0.3, 0.5, World.preto)
		b:enfeite("Tela", x - 0.15, x + 0.15, 3.65, 4.2, 0.3, 0.5, World.cinza)
		b:enfeite("Campainha", x + 1.4, x + 1.9, 3.65, 3.95, -0.7, -0.2, OURO)
	end
	b:ponto("recepcao_do_hotel", 0, 3, -3.6, 180)
	-- parede das chaves
	local k = em(o, 31.7, y, -19.6, 90)
	k:enfeite("Lambri", -9, 9, 0, 14.6, -0.3, 0, MADEIRA, LENHO)
	k:letreiro(Hotel.NOME, 0, 12.4, -0.3, 15, 2.2, MADEIRA, OURO)
	k:caixa("Chaveiro", -5.4, 5.4, 4, 9.6, -0.9, -0.3, World.abeto, LENHO)
	for i = 0, 3 do
		for j = 0, 4 do
			local x, h = -4.6 + j * 2.2, 4.4 + i * 1.3
			k:enfeite("Escaninho", x - 0.9, x + 0.7, h, h + 1, -0.95, -0.9, World.preto)
			k:enfeite("Chave", x - 0.2, x, h + 0.2, h + 0.8, -1.02, -0.95, OURO)
		end
	end
	M.carrinhoDeMalas(em(o, -11, y, -28, 90))
	Moveis.planta(em(o, 30, y, -28.6), 8)
	Moveis.caixaEletronico(em(o, 18.6, y, -28.9, 180))

	-- espera e piano, a oeste
	Moveis.tapete(em(o, -23.4, y, -19), 13, 11, VINHO)
	Moveis.mesaDeCentro(em(o, -23.4, y, -19), 5, 2.8)
	Moveis.sofa(em(o, -23.4, y, -14.6), 8, M.CREME)
	M.poltrona(em(o, -27.8, y, -19, -90), VINHO)
	M.poltrona(em(o, -19, y, -19, 90), VINHO)
	M.piano(em(o, -25.5, y, -27.2, -90))
	Moveis.planta(em(o, -30.2, y, -12.4), 7)
	o:ponto("piano", -18.6, y + 3, -27.2, 90)

	-- paredes dos lados
	local restaurante = vao(-9.4, -2, y, 10)
	o:parede("z", -32, -30.5, SUL, y, teto, 0.6, PAREDE, { restaurante })
	o:portaNoVao("z", -32, restaurante, MADEIRA, OURO, true, true)
	local ala = vao(-8.6, -1.4, y, 10.6)
	o:parede("z", 32, -30.5, SUL, y, teto, 0.6, PAREDE, { ala })
	placa(o, "Restaurante", -31.7, y + 11.4, -5.7, -90, 10)
	placa(o, "Banheiros e gerência", 31.7, y + 12, -5, 90, 9)
	placa(o, "Piscina e bar", 22, y + 11.4, SUL - 0.4, 0, 9)
	o:caixa("Verga", 17.3, 27, y + 10.4, teto, SUL, SUL + 0.6, PAREDE)
	for _, x in { -24, 24 } do
		for _, z in { -24, -7 } do
			o:luminaria(x, teto, z, 6, 1, 24, 0.2)
		end
	end
	o:luminaria(0, teto, -4, 10, 1, 20, 0.2)
	o:luminaria(22, teto, 10, 4, 1, 20, 0.22)
	for _, x in { -14.9, 16.7 } do
		M.arandela(em(o, x, y, SUL), 6.6)
	end
	-- corredor da piscina
	Moveis.quadro(em(o, 17.3, y, 10, -90), 6.6, 6, 3.4, 0)
	Moveis.planta(em(o, 19, y, 18.6), 6)
end

local function restaurante(o: Kit.Obra)
	local y, teto = PISO, A2 - LAJE
	P.piso(o, -63.5, -32.3, -30.5, 20.5, y, World.carvalho, TABUA)
	for _, c in
		{
			{ -57, -24 },
			{ -47.6, -22.8 },
			{ -37.6, -17 },
			{ -57, -13 },
			{ -46, -12 },
			{ -57, 5 },
			{ -46.6, 7.4 },
			{ -57, 15.4 },
		}
	do
		M.mesaPosta(em(o, c[1], y, c[2], 45), M.CREME)
	end
	-- bufê e o balcão que dá para a cozinha
	local b = em(o, -38, y, -27.6)
	b:caixa("Bufe", -4, 4, 0, 3, -1.4, 1.4, MADEIRA, LENHO)
	b:caixa("Tampo", -4.3, 4.3, 3, 3.3, -1.7, 1.7, World.quartzo, MARMORE)
	for i, cor in { World.laranja, World.lima, World.vermelho, World.amarelo } do
		local x = -5 + i * 2
		b:enfeite("Bandeja", x - 0.8, x + 0.8, 3.3, 3.5, -1, 1, World.pedra)
		b:enfeite("Comida", x - 0.65, x + 0.65, 3.5, 3.85, -0.8, 0.8, cor)
	end
	local serve = vao(9.4, 18, y + 3.4, 5)
	local cozinha = vao(1.6, 5.6, y)
	o:parede("z", -32, SUL, 20.5, y, teto, 0.6, PAREDE, { serve, cozinha })
	porta(o, "z", -32, cozinha, true)
	o:caixa("Balcao", -33.4, -31.4, y + 3.1, y + 3.4, 9.2, 18.2, World.quartzo, MARMORE)
	o:enfeite("Lambri", -32.6, -32.3, y, y + 3.1, 9.2, 18.2, MADEIRA, LENHO)
	o:ponto("restaurante", -36.4, y + 3, 13.7, -90)
	em(o, -32.3, y + 10.4, 13.7, 90):letreiro("PEDIDOS", 0, 0, 0, 8, 1.6, VINHO, World.quartzo)
	for i, cor in { World.amarelo, World.laranja, World.lima } do
		o:coluna("Prato", -32.5, 9 + i * 2.3, y + 3.4, y + 3.5, 1.4, World.branco, false)
		o:coluna("Comida", -32.5, 9 + i * 2.3, y + 3.5, y + 3.9, 0.9, cor, false)
	end
	-- lustres pequenos
	for _, x in { -56, -44 } do
		for _, z in { -22, -6, 11 } do
			o:enfeite("Fio", x - 0.06, x + 0.06, y + 11, teto, z - 0.06, z + 0.06, OURO)
			o:coluna("Pendente", x, z, y + 10.2, y + 11, 2.4, OURO, false)
			o:luminaria(x, y + 10.3, z, 1.5, 1.5, 21, 0.24)
		end
	end
	Moveis.quadro(em(o, -32.3, y, -22.6, 90), 7, 6, 3.6, 1)
	for _, p in { { -61.6, -28.6 }, { -61.6, 18.6 }, { -34.4, 18.8 }, { -61.6, 0.4 } } do
		Moveis.planta(em(o, p[1], y, p[2]), 7)
	end
end

local function cozinha(o: Kit.Obra)
	local y, teto = PISO, A2 - LAJE
	local aco = World.pedra
	P.piso(o, -31.7, -17.3, -0.4, 20.5, y, World.cinzaClaro, MARMORE)
	o:parede("x", SUL + 0.3, -31.7, -17.3, y, teto, 0.6, PAREDE)
	-- fogões com coifa, encostados no núcleo
	local f = em(o, -18.6, y, 9, 90)
	f:caixa("Fogao", -5, 5, 0, 3.2, -1.2, 1.2, World.cinza)
	for i = 0, 3 do
		f:coluna("Boca", -3.6 + i * 2.4, -0.1, 3.2, 3.3, 1.4, World.preto, false)
		f:enfeite("Forno", -4.6 + i * 2.4, -2.8 + i * 2.4, 0.6, 2.4, -1.3, -1.2, World.preto)
	end
	f:coluna("Panela", -3.6, -0.1, 3.3, 4.6, 1.5, aco, false)
	f:coluna("Panela", 1.2, -0.1, 3.3, 4.2, 1.6, World.terracota, false)
	f:caixa("Coifa", -5.2, 5.2, 8, 9.4, -1.6, 1.2, aco)
	f:enfeite("Coifa", -1.6, 1.6, 9.4, teto - y, -0.6, 1.2, aco)
	-- bancada do meio, pia e geladeiras
	o:caixa("Bancada", -27, -24, y, y + 3, 6.6, 15.4, aco)
	o:enfeite("Tabua", -26.4, -24.8, y + 3, y + 3.15, 8, 10, World.carvalho)
	o:enfeite("Verdura", -26, -25.2, y + 3.15, y + 3.6, 8.4, 9.4, World.lima)
	H.pia(em(o, -20.4, y, 0.9, 180))
	o:caixa("Geladeira", -27.6, -24.2, y, y + 8, 0, 2.6, aco)
	o:ponto("cozinha", -22.2, y + 3, 9, -90)
	placa(o, "Cozinha", -32.4, y + 9.6, 3.6, 90, 5)
	o:luminaria(-25, teto, 5, 6, 1, 20, 0.28, true)
	o:luminaria(-25, teto, 15, 6, 1, 20, 0.28, true)
end

local function bar(o: Kit.Obra)
	local y, teto = PISO, A2 - LAJE
	P.piso(o, 27, 63.5, SUL, 20.5, y, World.abeto, TABUA)
	-- aberto para o corredor e para a passagem da piscina
	local passa = vao(4, 16, y, 10.4)
	o:parede("z", 27, SUL, 20.5, y, teto, 0.6, PAREDE, { passa })
	-- balcão comprido no fundo, encostado no corredor
	M.garrafas(em(o, 47, y, SUL + 1.3, 180), 22, 10.6)
	local c = em(o, 47, y, 5, 180)
	M.balcaoDeBar(c, 22, 6, MADEIRA, World.preto)
	o:ponto("bar", 47, y + 3, 9.8, 0)
	for _, x in { 32.6, 40 } do
		H.mesaRedonda(em(o, x, y, 15.6, x * 9), VINHO)
	end
	Moveis.sofa(em(o, 61.6, y, 14, 90), 8, VINHO)
	Moveis.mesaDeCentro(em(o, 57.6, y, 14, 90), 4.6, 2.4)
	Moveis.tv(em(o, 63.5, y, 14, 90), 11.8, 5)
	Moveis.planta(em(o, 29, y, 18.6), 7)
	em(o, 47, y + 12.6, SUL + 0.3, 180):letreiro("BAR DO PALACE", 0, 0, 0, 16, 2, VINHO, World.betula)
	for _, x in { 33, 46, 58 } do
		o:luminaria(x, teto, 12, 3, 3, 21, 0.2)
	end
	o:luminaria(47, teto, 2.4, 18, 0.7, 16, 0.2)
end

local function alaLeste(o: Kit.Obra)
	local y, teto = PISO, A2 - LAJE
	P.piso(o, 32.3, 63.5, NORTE, SUL, y, World.quartzo, MARMORE)
	Moveis.tapete(em(o, 48, y, -5), 28, 4, VINHO)
	local fem, masc, ger = vao(34, 37.4, y), vao(40.8, 44.2, y), vao(52, 56, y)
	o:parede("x", NORTE, 32.3, 63.5, y, teto, 0.6, PAREDE, { fem, masc, ger })
	o:parede("x", SUL, 27, 63.5, y, teto, 0.6, PAREDE)
	for _, v in { fem, masc, ger } do
		porta(o, "x", NORTE, v, true)
	end
	o:parede("z", 39.1, -30.5, NORTE, y, teto, 0.6, PAREDE)
	o:parede("z", 46, -30.5, NORTE, y, teto, 0.6, PAREDE)
	for i, x in { 35.6, 42.5 } do
		local x0, x1 = x - 3.2, x + 3.1
		P.piso(o, x0, x1, -30.5, NORTE, y, World.cinzaClaro, MARMORE)
		em(o, if i == 1 then 35.7 else 42.5, y + 9.4, NORTE + 0.3, 180):letreiro(
			if i == 1 then "Feminino" else "Masculino",
			0,
			0,
			0,
			5.4,
			1.3,
			VINHO,
			World.quartzo
		)
		for _, z in { -28.6, -24.4 } do
			M.vaso(em(o, x + 1.7, y, z, 90))
			o:caixa("Divisoria", x - 0.6, x1, y + 0.6, y + 6.6, z + 1.9, z + 2.1, MADEIRA)
		end
		H.pia(em(o, x + 2, y, -18, 90))
		H.pia(em(o, x + 2, y, -13.8, 90))
		o:luminaria(x, teto, -26, 2.4, 1, 14, 0.25)
		o:luminaria(x, teto, -15, 2.4, 1, 14, 0.25)
	end
	-- gerência
	P.piso(o, 46.3, 63.5, -30.5, NORTE, y, World.carvalho, TABUA)
	Moveis.tapete(em(o, 55, y, -20.6), 11, 9, VINHO)
	Moveis.escrivaninha(em(o, 55, y, -23, 180), 8, MADEIRA)
	Moveis.cadeira(em(o, 55, y, -26), World.preto)
	for _, x in { 53, 57 } do
		Moveis.cadeira(em(o, x, y, -18.6), VINHO)
	end
	Moveis.estante(em(o, 47.4, y, -24, -90), 9, 9, MADEIRA)
	Moveis.arquivo(em(o, 60.6, y, -10.6), 2)
	Moveis.planta(em(o, 61.8, y, -28.8), 6.5)
	o:ponto("gerencia", 55, y + 3, -15.4, 0)
	em(o, 54, y + 9.6, NORTE + 0.3, 180):letreiro("Gerência", 0, 0, 0, 6, 1.4, VINHO, World.quartzo)
	o:luminaria(55, teto, -20, 5, 3, 21, 0.24)
	for _, x in { 38, 48, 58 } do
		o:luminaria(x, teto, -5, 3, 1, 16, 0.2)
	end
end

---------------------------------------------------------------------------------------------
-- Andares dos quartos

local function andar(o: Kit.Obra, y: number, teto: number, centena: number, suites: boolean)
	local h = teto - y
	P.piso(o, -63.5, 63.5, NORTE, SUL, y, World.arenito, TECIDO)
	o:enfeite("Passadeira", -63, 63, y + 0.06, y + 0.1, -7.6, -2.4, OURO, TECIDO)
	o:enfeite("Passadeira", -62.8, 62.8, y + 0.06, y + 0.13, -7.3, -2.7, VINHO, TECIDO)

	local lista = {} :: { { x: number, m: number, s: number, frente: boolean } }
	local modulos = if suites then { SUITE } else MODULOS
	for _, frente in { true, false } do
		for _, ala in { -1, 1 } do
			local ordem = table.clone(modulos)
			if ala == -1 and #ordem == 2 then
				ordem = { modulos[2], modulos[1] }
			end
			for _, q in ordem do
				table.insert(lista, {
					x = ala * q.x,
					m = q.m,
					-- a porta do quarto fica do lado de fora da ala; a da suíte, perto do elevador
					s = (if suites then -ala else ala) * (if frente then 1 else -1),
					frente = frente,
				})
			end
		end
	end
	local portas = if suites then Quartos.PORTA_SUITE else Quartos.PORTA
	local norte: { Kit.Vao }, sul: { Kit.Vao } = {}, {}
	for i, q in lista do
		local sinal = q.s * (if q.frente then 1 else -1) -- no quarto dos fundos, x é ao contrário
		local v = vao(q.x + sinal * portas[1], q.x + sinal * portas[2], y)
		table.insert(if q.frente then norte else sul, v)
		local numero = centena + i
		local quarto = o:grupo(`Quarto{numero}`)
		local c = if q.frente then em(quarto, q.x, y, NORTE - 0.3) else em(quarto, q.x, y, SUL + 0.3, 180)
		if suites then
			Quartos.suite(c, q.m, q.s, numero, h)
		else
			Quartos.quarto(c, q.m, q.s, numero, h)
		end
		porta(quarto, "x", if q.frente then NORTE else SUL, v, q.frente)
		local px = v[2] + 1.7
		if q.frente then
			em(o, px, y + 5.6, NORTE + 0.3, 180):letreiro(tostring(numero), 0, 0, 0, 2.2, 1.2, VINHO, World.betula)
		else
			em(o, px, y + 5.6, SUL - 0.3):letreiro(tostring(numero), 0, 0, 0, 2.2, 1.2, VINHO, World.betula)
		end
	end
	for _, s in { -1, 1 } do
		local a, b = lados(s, C, X - 0.5)
		o:parede("x", NORTE, a, b, y, teto, 0.6, PAREDE, norte)
		o:parede("x", SUL, a, b, y, teto, 0.6, PAREDE, sul)
		o:parede("z", s * C, -30.5, NORTE - 0.3, y, teto, 0.6, PAREDE)
		if not suites then
			o:parede("z", s * MEIO, -30.5, NORTE - 0.3, y, teto, 0.6, PAREDE)
			o:parede("z", s * MEIO, SUL + 0.3, 20.5, y, teto, 0.6, PAREDE)
		end
		for _, x in { 24, 40.5, 60 } do
			o:luminaria(s * x, teto, -5, 2.6, 1, 17, 0.17)
			if x ~= 60 then
				M.arandela(em(o, s * x, y, NORTE + 0.3, 180), 7)
			end
		end
	end

	-- hall do elevador, com sala de estar de frente para a rua
	P.piso(o, -16.7, 16.7, -30.5, NORTE, y, World.quartzo, MARMORE)
	Moveis.tapete(em(o, 0, y, -20), 16, 12, VINHO)
	Moveis.mesaDeCentro(em(o, 0, y, -20.4), 5, 2.6)
	Moveis.sofa(em(o, 0, y, -15.6), 8, M.CREME)
	M.poltrona(em(o, -6, y, -20.4, -90), VINHO)
	M.poltrona(em(o, 6, y, -20.4, 90), VINHO)
	for _, x in { -14.8, 14.8 } do
		Moveis.planta(em(o, x, y, -28.6), 7)
	end
	Moveis.quadro(em(o, -16.7, y, -19, -90), 6.4, 6, 3.4, centena / 100)
	H.maquina(em(o, 15.2, y, -20, 90), World.vermelho)
	local q = suites and "Suítes 401 a 404" or `Quartos {centena + 1} a {centena + 8}`
	em(o, 0, y + 10.8, NORTE, 180):letreiro(q, 0, 0, 0, 13, 1.6, VINHO, World.betula)
	for _, x in { -6, 6 } do
		o:enfeite("Tirante", x - 0.08, x + 0.08, y + 11.6, teto, NORTE + 0.1, NORTE + 0.3, OURO)
	end
	o:luminaria(0, teto, -20, 6, 3, 22, 0.2)
	o:luminaria(0, teto, -5, 8, 1, 18, 0.18)
end

---------------------------------------------------------------------------------------------
-- Garagem

local function garagem(o: Kit.Obra)
	local y, teto = SUB, -1
	local PEDRA = World.pedra:Lerp(World.branco, 0.45)
	o:caixa("Piso", -65, 65, y - 1.5, y, -32, 22, World.cinza, Mat.street)
	o:caixa("Parede", -65, 65, y, teto, -32, -30.6, PEDRA)
	o:caixa("Parede", -65, 65, y, teto, 20.6, 22, PEDRA)
	o:caixa("Parede", -65, -63.6, y, teto, -30.6, 20.6, PEDRA)
	o:parede("z", 64.3, -30.6, 20.6, y, teto, 1.4, PEDRA, { { -14, 4, y, teto - 1.4 } })
	for _, r in { { -63.6, 63.6, -30.6, -30.45 }, { -63.6, -17.3, 20.45, 20.6 }, { 17.3, 63.6, 20.45, 20.6 } } do
		o:enfeite("Faixa", r[1], r[2], y + 2, y + 3, r[3], r[4], VINHO)
	end
	local linha = function(x0: number, x1: number, z0: number, z1: number, cor: Color3?)
		o:enfeite("Linha", x0, x1, y, y + 0.05, z0, z1, cor or World.branco)
	end

	-- vagas: 12 na frente e 4 de cada lado do núcleo; a ordem é a dos quartos
	local numeros = {}
	for _, c in { 200, 300 } do
		for i = 1, 8 do
			table.insert(numeros, c + i)
		end
	end
	for i = 1, 4 do
		table.insert(numeros, 400 + i)
	end
	local n = 0
	local function vaga(x: number, frente: boolean)
		n += 1
		local numero = numeros[n]
		local z0, z1 = if frente then -30 else 4.4, if frente then -14.4 else 20
		linha(x - 5.35, x - 5.15, z0, z1)
		linha(x + 5.15, x + 5.35, z0, z1)
		local fundo = if frente then -29.4 else 19.4
		o:caixa("Batente", x - 2.6, x + 2.6, y, y + 0.5, fundo - 0.3, fundo + 0.3, World.amarelo)
		M.pintar(
			o,
			tostring(numero),
			x,
			y + 0.01,
			if frente then -16.4 else 6.4,
			4,
			2,
			if frente then 0 else 180,
			World.cinza,
			World.branco
		)
		local ponto = o:ponto("vaga_do_hotel", x, y + 3, (z0 + z1) / 2, if frente then 0 else 180)
		ponto:SetAttribute("quarto", numero)
	end
	for i = 0, 11 do
		vaga(-57.75 + i * 10.5, true)
	end
	for _, x in { -57.75, -47.25, -36.75, -26.25, 26.25, 36.75, 47.25, 57.75 } do
		vaga(x, false)
	end

	-- pilares na divisa das vagas, com faixa amarela
	for _, x in { -42, -21, 0, 21, 42 } do
		o:caixa("Pilar", x - 0.7, x + 0.7, y, teto, -16.2, -14.6, PEDRA)
		o:enfeite("Faixa", x - 0.75, x + 0.75, y + 1.6, y + 3, -16.25, -14.55, World.amarelo)
	end
	for _, s in { -1, 1 } do
		for _, x in { 31.5, 52.5 } do
			o:caixa("Pilar", s * x - 0.7, s * x + 0.7, y, teto, 5, 6.6, PEDRA)
			o:enfeite("Faixa", s * x - 0.75, s * x + 0.75, y + 1.6, y + 3, 4.95, 6.65, World.amarelo)
		end
		-- setas da pista
		for _, x in { 26, 48 } do
			linha(s * x - 2, s * x + 2, -5.2, -4.8)
			for _, d in { -1, 1 } do
				o:barra(
					"Seta",
					Vector3.new(s * x + 2.2, y + 0.03, -5),
					Vector3.new(s * x + 0.4, y + 0.03, -5 + d * 1.5),
					0.4,
					0.05,
					World.branco
				)
			end
		end
	end
	-- caminho de pedestres até o elevador
	for i = 0, 11 do
		linha(-16.4 + i * 1.7, -15.5 + i * 1.7, -3.8, -1.2, World.amarelo)
	end
	em(o, -5, y + 10, SUL):letreiro("ELEVADORES", 0, 0, 0, 8, 1.3, VINHO, World.quartzo)
	for _, x in { -52, -31, -10, 10, 31, 52 } do
		for _, z in { -22, -7 } do
			o:luminaria(x, teto, z, 7, 0.7, 22, 0.3, true)
		end
	end
	for _, x in { -42, 42 } do
		o:luminaria(x, teto, 13, 7, 0.7, 22, 0.3, true)
	end
	for _, z in { -25, 13 } do
		o:enfeite("Cano", -63, 63, teto - 0.9, teto - 0.4, z - 0.25, z + 0.25, World.vermelho)
	end
end

function Hotel.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	garagem(o:grupo("Garagem"))
	casca(o:grupo("Fachada"))
	nucleo(o)
	local t = o:grupo("Terreo")
	saguao(t:grupo("Saguao"))
	restaurante(t:grupo("Restaurante"))
	cozinha(t:grupo("Cozinha"))
	bar(t:grupo("Bar"))
	alaLeste(t:grupo("AlaLeste"))
	andar(o:grupo("Andar2"), A2, A3 - LAJE, 200, false)
	andar(o:grupo("Andar3"), A3, A4 - LAJE, 300, false)
	andar(o:grupo("Andar4"), A4, COB - LAJE, 400, true)
	Terraco.construir(o:grupo("Terraco"), COB, Hotel.NOME)
	Patio.construir(o:grupo("Patio"), Hotel.NOME)
end

return Hotel
