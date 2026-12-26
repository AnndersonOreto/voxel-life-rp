--!strict
-- Heliponto civil (VOX-33), ao lado do Hangar: duas plataformas quadradas de concreto, com as
-- marcações e as luzes verdes, uma salinha de espera de vidro e três vagas de carro.
-- Coordenadas: z = 0 na beira do lote (a Rua do Hangar em -Z), +z para o pátio; y = 0 na calçada.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local A = require(script.Parent.AeroportoPecas)
local Carros = require(script.Parent.CarrosPecas)
local H = require(script.Parent.HospitalMoveis)
local I = require(script.Parent.IndustriaPecas)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local MataPecas = require(script.Parent.MataPecas)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local em = P.em

local S = {}

S.LARGURA = 110
S.FUNDO = 72
S.CENTRO = Vector3.new(370, 13.2, 799)
S.PLATAFORMAS = { { -27, 46 }, { 27, 46 } } -- a primeira é a livre

local MEIA = 21
local Y = 0.6
local PISO = A.CONCRETO:Lerp(World.cinza, 0.35)

local function plataforma(o: Kit.Obra, letra: string)
	o:caixa("Heliponto", -MEIA - 0.8, MEIA + 0.8, -2, Y - 0.1, -MEIA - 0.8, MEIA + 0.8, A.CONCRETO, Mat.sidewalk)
	-- quatro placas, com a junta no meio
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local a, b = P.lados(sx, 0.08, MEIA)
			local c, d = P.lados(sz, 0.08, MEIA)
			o:caixa("Heliponto", a, b, -1, Y, c, d, PISO:Lerp(World.cinza, if sx == sz then 0.08 else 0), Mat.sidewalk)
		end
	end
	local function pinta(x0: number, x1: number, z0: number, z1: number, cor: Color3)
		o:enfeite("Pintura", x0, x1, Y - 0.1, Y + 0.03, z0, z1, cor, Mat.sidewalk)
	end
	for _, s in { -1, 1 } do
		local a, b = P.lados(s, MEIA - 2, MEIA - 1)
		pinta(a, b, -MEIA + 1, MEIA - 1, World.branco)
		pinta(-MEIA + 2, MEIA - 2, a, b, World.branco)
		a, b = P.lados(s, 2.6, 4.6)
		pinta(a, b, -6, 6, World.branco)
	end
	pinta(-2.6, 2.6, -1, 1, World.branco)
	-- círculo amarelo de toque
	local n = 28
	for i = 1, n do
		local f = o:em(CFrame.Angles(0, i * 2 * math.pi / n, 0))
		f:enfeite("Pintura", -1.52, 1.52, Y - 0.1, Y + 0.035 + i % 2 * 0.004, -13.9, -12.8, World.amarelo, Mat.sidewalk)
	end
	local q = o:enfeite("Numero", -1.6, 1.6, Y, Y + 0.05, -1.6, 1.6, PISO)
	q.CFrame = o.cf * CFrame.new(0, Y + 0.02, -10) * CFrame.Angles(0, math.pi, 0)
	Pecas.escrever(q, letra, World.branco, { Enum.NormalId.Top })
	local g = o:grupo("Luzes")
	for lado = 0, 3 do
		local f = g:em(CFrame.Angles(0, lado * math.pi / 2, 0))
		for i = 0, 4 do
			local x = -MEIA + 0.4 + i * (2 * MEIA - 0.8) / 5
			A.foco(f, x, Y, -MEIA + 0.4, 0.7, 0.4, 0.7, A.LUZ.verde, if i % 2 == 0 then 14 else nil, 0.8)
		end
	end
	PatioPecas.noite(g)
end

local function espera(o: Kit.Obra)
	local g = em(o, 26, 0, 11):grupo("SalaDeEspera")
	local x, z, f, y = 9, 5.4, 0.3, 9.6
	g:caixa("Piso", -x - 0.4, x + 0.4, -1.5, f, -z - 0.4, z + 0.4, A.CONCRETO, Mat.plaza)
	local porta: Kit.Vao = { -8, -4, f, f + 8 }
	local tras: Kit.Vao = { -2, 2, f, f + 8 }
	M.vidraca(g, "x", -z, { -x, x, f, y }, 4.5, { porta })
	M.vidraca(g, "x", z, { -x, x, f, y }, 4.5, { tras })
	M.vidraca(g, "z", -x, { -z, z, f, y }, 5)
	g:parede("z", x, -z, z, f, y, 0.6, A.BRANCO, nil, A.AZUL)
	M.portaDeVidro(g, "x", -z, porta)
	M.portaDeVidro(g, "x", z, tras)
	g:caixa("Telhado", -x - 1.6, x + 1.6, y, y + 0.7, -z - 1.6, z + 1.6, A.BRANCO)
	g:enfeite("Faixa", -x - 1.7, x + 1.7, y + 0.1, y + 0.45, -z - 1.7, z + 1.7, A.AZUL)
	H.balcao(em(g, 6, f, 0, 90), 6, 1, A.AZUL)
	g:ponto("embarque_de_helicoptero", 2.6, f + 3, 0, -90)
	H.longarina(em(g, -7, f, 0.8, -90), 3, World.azul:Lerp(World.cinza, 0.3))
	g:luminaria(0, y, 0, 3, 1.6, 18, 0.3)
	M.clarear(g, 0.7)
end

function S.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * CFrame.new(0, 0, -S.FUNDO / 2))
	for i, p in S.PLATAFORMAS do
		local q = em(o, p[1], 0, p[2])
		plataforma(q, tostring(i))
		if i == 1 then
			q:ponto("spawn_de_helicoptero", 0, Y + 3, 0, 180):SetAttribute("numero", 1)
		else
			A.helicoptero(em(q, 0, Y, 0, 150), World.vermelho, World.branco)
		end
	end
	espera(o)
	local g = o:grupo("Entrada")
	-- carros
	PatioPecas.asfalto(g, -44, 12, 0, 20)
	PatioPecas.entrada(em(g, 0, 0, 0), 9.6, 11)
	for _, s in { -1, 1 } do -- da calçada até o lote
		local x0, x1 = P.lados(s, 9.6, 55)
		PatioPecas.gramado(g, x0, x1, -5.6, 0)
	end
	for i = 0, 2 do
		local x = -18 - i * 10
		I.vaga(em(g, x, 0, 1.6), 5, 17, World.branco)
		if i == 1 then
			Carros.carro(em(g, x, 0.03, 10, 180), "aurora", World.preto)
		else
			g:ponto("vaga", x, 3, 9, 0):SetAttribute("numero", i // 2 + 1)
		end
	end
	-- caminhos até as plataformas
	local piso = World.pedra:Lerp(World.quartzo, 0.4)
	g:caixa("Caminho", 12, 40, -1.4, 0.08, 1, 5, piso, Mat.plaza)
	g:caixa("Caminho", 12, 16.4, -1.4, 0.08, 5, 21.4, piso, Mat.plaza)
	g:caixa("Caminho", -30, 30, -1.4, 0.07, 20, 24.6, piso, Mat.plaza)
	A.biruta(em(g, 0, 0, 62), 11)
	Moveis.bancoDePraca(em(g, 40.6, 0, 8, 90))
	-- cerca da frente, com a passagem dos carros e das pessoas
	for _, q in { { -55, -11 }, { 41, 55 } } do
		I.alambrado(g, Vector3.new(q[1], 0, -0.4), Vector3.new(q[2], 0, -0.4), 9)
	end
	I.poste(em(g, -46, 0, 12, -90), 15, false)
	I.poste(em(g, 48, 0, 14, 90), 15, false)
	local s = Random.new(55)
	for i, q in { { 46, 4 }, { 51, 16 }, { -51, 6 }, { -50, 19 }, { 0, 34 }, { 0, 50 }, { 3, 42 }, { -2, 56 } } do
		MataPecas.arbusto(em(g, q[1], -0.4, q[2], i * 50), s:NextNumber(1.2, 2), s)
	end
	for i = 1, 26 do
		local x = ({ 0, 52, -52 })[i % 3 + 1] + s:NextNumber(-2.4, 2.4)
		MataPecas.capim(em(g, x, -0.5, s:NextNumber(26, 70)), s:NextNumber(0.8, 1.6), s)
	end
	PatioPecas.noite(g)
end

S.INICIO = Vector3.new(0, 0, -2)
S.LIMITES = { -55, 55, -4, 70 }
function S.alvos(): { [string]: Vector3 }
	return {
		espera = Vector3.new(24, 0.3, 11),
		plataforma_1 = Vector3.new(-27, Y, 40),
		plataforma_2 = Vector3.new(14, Y, 34),
	}
end

function S.planta(): any
	return {
		construir = S.construir,
		semChao = true,
		natural = true,
		altura = S.CENTRO.Y,
		faixa = { -12, 16 },
		alem = { { -55, 55, -42, 36 } },
		terreno = function(x: number, z0: number): (number?, Enum.Material)
			local z = z0 + S.FUNDO / 2
			for _, p in S.PLATAFORMAS do
				if math.abs(x - p[1]) < MEIA + 3 and math.abs(z - p[2]) < MEIA + 3 then
					return -1.4, Enum.Material.Ground
				end
			end
			if z < 27 and x > -47 and x < 43 then
				return -1.2, Enum.Material.Ground
			end
			return -0.5, Enum.Material.Grass
		end,
	}
end

return S
