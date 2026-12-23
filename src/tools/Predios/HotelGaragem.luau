--!strict
-- Garagem do Hotel (VOX-29), no subsolo: 27 vagas de 11 studs (20 dos quartos, com o número
-- pintado, e 7 de visitantes), pista dupla e toda a sinalização no chão. A rampa sobe para a
-- Rua Leste (HotelPatio). Coordenadas do Hotel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local P = require(script.Parent.PrefeituraPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local Garagem = {}

Garagem.Y = -12
local Y = Garagem.Y
local TETO = -1
-- por dentro: x de -110 a 64, z de -42 a 20,6
local X0, X1, Z0, Z1 = -110, 64, -42, 20.6
Garagem.BURACO = { X0 - 6, X1 + 5, Y - 7, -0.6, Z0 - 6, Z1 + 5.4 }
Garagem.VAGA = 11

-- Números dos quartos, na ordem das vagas.
Garagem.QUARTOS = {} :: { number }
for i = 1, 12 do
	table.insert(Garagem.QUARTOS, 300 + i)
end
for i = 1, 6 do
	table.insert(Garagem.QUARTOS, 400 + i)
end
for i = 1, 2 do
	table.insert(Garagem.QUARTOS, 500 + i)
end

local em = P.em
local CLARA = World.pedra:Lerp(World.branco, 0.5)
local SETORES = {
	{ letra = "A", cor = World.azulClaro, x0 = X0, x1 = -50 },
	{ letra = "B", cor = World.verde:Lerp(World.lima, 0.5), x0 = -50, x1 = 8 },
	{ letra = "C", cor = World.laranja, x0 = 8, x1 = X1 },
}

local function setor(x: number): any
	for _, s in SETORES do
		if x < s.x1 then
			return s
		end
	end
	return SETORES[3]
end

local function faixa(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number, cor: Color3?, alto: number?)
	o:enfeite("Linha", x0, x1, Y, Y + (alto or 0.05), z0, z1, cor or World.branco)
end

-- Seta no chão. graus 0: aponta para -Z; -90: +X; 90: -X.
local function seta(o: Kit.Obra, x: number, z: number, graus: number)
	local s = em(o, x, Y, z, graus)
	s:enfeite("Seta", -0.25, 0.25, 0, 0.06, -1.6, 3, World.branco)
	for _, d in { -1, 1 } do
		s:barra("Seta", Vector3.new(0, 0.03, -2.6), Vector3.new(d * 1.7, 0.03, -0.4), 0.5, 0.06, World.branco)
	end
end

local function casca(o: Kit.Obra)
	o:caixa("Piso", X0 - 1.4, X1 + 1, Y - 1.5, Y, Z0 - 1.4, Z1 + 1.4, World.cinza:Lerp(World.pedra, 0.25), Mat.sidewalk)
	o:caixa("Parede", X0 - 1.4, X1 + 1, Y, TETO, Z0 - 1.4, Z0, CLARA)
	o:caixa("Parede", X0 - 1.4, X1 + 1, Y, TETO, Z1, Z1 + 1.4, CLARA)
	o:caixa("Parede", X0 - 1.4, X0, Y, TETO, Z0, Z1, CLARA)
	o:parede("z", X1 + 0.5, Z0, Z1, Y, TETO, 1, CLARA, { { -14, 4, Y, TETO - 1.4 } })
	-- forro onde não há prédio em cima (embarque e jardins)
	o:laje(
		"Forro",
		X0 - 1.4,
		X1 + 1,
		Z0 - 1.4,
		Z1 + 1.4,
		TETO - 1,
		TETO,
		CLARA,
		{ { -100.5, X1 + 1, -31.5, Z1 + 1.4 } }
	)
	-- faixa colorida do setor nas paredes
	for _, s in SETORES do
		o:enfeite("Faixa", s.x0, s.x1, Y + 3, Y + 5, Z0, Z0 + 0.12, s.cor)
		em(o, (s.x0 + s.x1) / 2, Y + 7.6, Z0 + 0.4, 180):letreiro(
			`SETOR {s.letra}`,
			0,
			0,
			0,
			9,
			2.2,
			s.cor,
			World.branco
		)
		if s.letra ~= "B" then
			local a, b = math.max(s.x0, if s.letra == "C" then 17.4 else X0), s.x1
			o:enfeite("Faixa", a, b, Y + 3, Y + 5, Z1 - 0.12, Z1, s.cor)
		end
	end
	o:enfeite("Faixa", -50, -17.4, Y + 3, Y + 5, Z1 - 0.12, Z1, SETORES[2].cor)
end

type Vaga = { x: number, frente: boolean }

local function vagas(): { Vaga }
	local lista: { Vaga } = {}
	for i = 0, 14 do
		table.insert(lista, { x = -104 + i * 11, frente = true })
	end
	for i = 0, 7 do
		table.insert(lista, { x = -23.4 - i * 11, frente = false })
	end
	for i = 0, 3 do
		table.insert(lista, { x = 23.4 + i * 11, frente = false })
	end
	return lista
end

local function pintarVaga(o: Kit.Obra, v: Vaga, i: number)
	local z0, z1 = if v.frente then Z0 + 0.4 else 4, if v.frente then -25.4 else Z1 - 0.4
	local quarto: number? = Garagem.QUARTOS[i]
	local cor = setor(v.x).cor
	for _, d in { -5.5, 5.5 } do
		faixa(o, v.x + d - 0.15, v.x + d + 0.15, z0, z1)
	end
	local fundo = if v.frente then Z0 + 1.6 else Z1 - 1.6
	o:caixa("Batente", v.x - 2.6, v.x + 2.6, Y, Y + 0.5, fundo - 0.3, fundo + 0.3, World.amarelo)
	local boca = if v.frente then z1 - 1.6 else z0 + 1.6
	local giro = if v.frente then 0 else 180
	if quarto then
		M.pintar(o, tostring(quarto), v.x, Y + 0.01, boca, 6, 2.6, giro, cor, World.branco)
		local ponto = o:ponto("vaga_do_hotel", v.x, Y + 3, (z0 + z1) / 2, giro)
		ponto:SetAttribute("quarto", quarto)
		return
	end
	-- visitantes: a mais perto do elevador é reservada
	local reservada = v.x == 23.4
	local texto = if reservada then "PREFERENCIAL" else "VISITANTE"
	if reservada then
		o:enfeite("Reservada", v.x - 5.3, v.x + 5.3, Y, Y + 0.03, z0, z1, World.azulClaro)
	end
	M.pintar(o, texto, v.x, Y + 0.03, boca, 9, 2, giro, if reservada then World.azul else World.cinza, World.branco)
	o:ponto(if reservada then "vaga_reservada" else "vaga", v.x, Y + 3, (z0 + z1) / 2, giro)
end

local function pistas(o: Kit.Obra)
	-- eixo amarelo tracejado e bordas; quem entra anda pelo norte, quem sai, pelo sul
	for i = 0, 27 do
		local x = -104 + i * 6
		if x < -14 or x > 8 then -- na travessia não tem eixo
			faixa(o, x, x + 3.4, -14.7, -14.4, World.amarelo)
		end
	end
	for _, x in { -92, -62, -32, 24 } do
		seta(o, x, -19.8, 90)
	end
	for _, x in { -78, -48, -18, 12, 42 } do
		seta(o, x, -9.6, -90)
	end
	M.pintar(o, "SAÍDA", 29, Y + 0.01, -9.6, 9, 3, -90, World.cinza, World.branco)
	M.pintar(o, "10 km/h", 46, Y + 0.01, -19.8, 8, 2.6, 90, World.cinza, World.branco)
	M.pintar(o, "DEVAGAR", -40, Y + 0.01, -9.6, 10, 2.6, -90, World.cinza, World.branco)
	-- parada antes da rampa
	faixa(o, 60, 61, -13.8, -5.4)
	M.pintar(o, "PARE", 57, Y + 0.01, -9.6, 7, 3, -90, World.cinza, World.branco)
	-- letras dos setores, grandes, na pista
	for i, x in { -86, -26, 36 } do
		M.pintar(o, SETORES[i].letra, x, Y + 0.012, -14.6, 4.6, 5, 0, SETORES[i].cor, World.branco)
	end

	-- caminho verde de pedestres, do fundo das vagas até os elevadores
	local verde = World.verde:Lerp(World.lima, 0.35)
	for _, r in { { -105.6, -17.6 }, { 17.6, 61.8 } } do
		faixa(o, r[1], r[2], -1.2, 3, verde, 0.03)
		faixa(o, r[1], r[2], -1.4, -1.1)
		faixa(o, r[1], r[2], 2.9, 3.2)
	end
	faixa(o, -17.6, 17.6, -4.6, -1.05, verde, 0.03)
	faixa(o, -17.6, 17.6, -4.8, -4.5)
	for _, x in { -70, -45, 40 } do
		M.pintar(o, "PEDESTRES", x, Y + 0.02, 0.9, 9, 1.7, if x > 0 then 90 else -90, verde, World.branco)
	end
	-- travessia zebrada em frente aos elevadores
	for i = 0, 8 do
		faixa(o, -9.6 + i * 2, -8.5 + i * 2, -25, -5)
	end
	-- área zebrada (não estacionar) e motos no canto da rampa
	for i = 0, 5 do
		local s = em(o, 59.8, Y, -24.6 + i * -2.6)
		s:barra("Linha", Vector3.new(-3.6, 0.03, 1.4), Vector3.new(3.6, 0.03, -1.4), 0.5, 0.05, World.amarelo)
	end
	for _, r in { { 55.8, 56, -40, -23.4 }, { 63.6, 63.8, -40, -23.4 } } do
		faixa(o, r[1], r[2], r[3], r[4], World.amarelo)
	end
end

local function pilares(o: Kit.Obra)
	local function pilar(x: number, z0: number, z1: number, livre: boolean)
		local s = setor(x)
		o:caixa("Pilar", x - 0.8, x + 0.8, Y, TETO, z0, z1, CLARA)
		o:enfeite("Faixa", x - 0.86, x + 0.86, Y + 3, Y + 5, z0 - 0.06, z1 + 0.06, s.cor)
		for i = 0, 2 do
			local cor = if i % 2 == 0 then World.amarelo else World.preto
			o:enfeite("Zebrado", x - 0.86, x + 0.86, Y + 0.3 + i * 0.7, Y + 1 + i * 0.7, z0 - 0.06, z1 + 0.06, cor)
		end
		em(o, x, Y + 7, if livre then z0 - 0.05 else z1 + 0.05, if livre then 0 else 180):letreiro(
			s.letra,
			0,
			0,
			0.3,
			1.5,
			1.5,
			s.cor,
			World.branco
		)
	end
	for _, x in { -76.5, -43.5, -10.5, 22.5, 55.5 } do
		pilar(x, -27.2, -25.6, false)
	end
	for _, x in { -83.9, -50.9, 39.9 } do
		pilar(x, 4.2, 5.8, true)
	end
end

function Garagem.construir(o: Kit.Obra)
	casca(o)
	for i, v in vagas() do
		pintarVaga(o, v, i)
	end
	pistas(o)
	pilares(o)
	em(o, -5, Y + 10, -1):letreiro("ELEVADORES", 0, 0, 0, 8, 1.3, M.DESTAQUE, World.quartzo)
	local s = em(o, 63.8, Y + 10.2, -5, 90)
	s:letreiro("SAÍDA  ▶  RUA LESTE", 0, 0, 0, 13, 1.3, M.GRAFITE, World.branco)
	for i = 0, 7 do
		local x = -98 + i * 22
		for _, z in { -33, -12 } do
			o:luminaria(x, if z < -31.5 then TETO - 1 else TETO, z, 9, 0.6, 24, 0.3, true)
		end
	end
	for _, x in { -94, -72, -50, -28, 28, 50 } do
		o:luminaria(x, if x < -100 then TETO - 1 else TETO, 12, 7, 0.6, 22, 0.28, true)
	end
	o:enfeite("Cano", X0 + 1, X1 - 1, TETO - 1.7, TETO - 1.2, -23.2, -22.7, World.vermelho)
end

return Garagem
