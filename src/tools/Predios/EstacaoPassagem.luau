--!strict
-- Passagem da Estação Centro (VOX-29): duas faixas de pedestres na Rua Norte (uma no portão
-- do parque, outra no calçadão do spawn), uma alameda entre a rua e os trilhos e duas
-- passagens de nível até as escadas da plataforma.
-- Coordenadas do desenho: x = mundo - 66, z = mundo + 640. z positivo = Rua Norte; os trilhos
-- passam perto de z = 0 e a plataforma fica depois deles, em x de -53 a 57. O lote tem a
-- frente na calçada da Rua Norte (é dela que vem a altura): `ORIGEM` leva de um ao outro.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local PracaPecas = require(script.Parent.PracaPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local TABUA = Enum.Material.WoodPlanks

local Passagem = {}

Passagem.LARGURA = 160
Passagem.FUNDO = 100
Passagem.FAIXAS = { -17, 42 } -- meio de cada faixa de pedestres
-- passagens de nível: { x0, x1, z do lado da plataforma }
Passagem.NIVEIS = { { -73, -62, -13 }, { 65, 76, -9 } }
Passagem.TRILHO = -0.2 -- piso das passagens: abaixo do topo do trilho (-0.15), o trem passa
Passagem.ORIGEM = CFrame.new(0, 0, -25) * CFrame.Angles(0, math.pi, 0)
-- no lote: o aterro da alameda e os dois patamares
Passagem.ALEM = { { -80, 80, -54, -32 }, { 54, 76, -14, 0 }, { -80, -58, -18, -4 } }

local CALCADA, GUIA = 27, 36 -- beiras da calçada norte
local RUA_SUL = 64
local ALAMEDA = { 14, 22 }
local BEIRA = 8 -- fim do aterro, no lado dos trilhos

local em = P.em
local gramado = PatioPecas.gramado
local ESCURO = World.preto:Lerp(World.cinza, 0.4)

local function travessia(o: Kit.Obra, x: number)
	local g = em(o, x, 0, 0):grupo("Travessia")
	for i = 0, 6 do
		local z = 41.2 + i * 2.7
		g:enfeite("FaixaDePedestre", -4, 4, -0.62, -0.5, z, z + 1.6, World.branco)
	end
	for _, r in { { GUIA, 180 }, { RUA_SUL, 0 } } do
		local c = em(g, 0, 0, r[1], r[2])
		Pecas.cunha(
			c.pai,
			"GuiaRebaixada",
			Vector3.new(8, 0.7, 3),
			c.cf * CFrame.new(0, -0.33, -1.5),
			World.cinzaClaro,
			Mat.sidewalk,
			true
		)
		c:enfeite("PisoTatil", -4, 4, 0, 0.05, 0.6, 2, World.amarelo)
	end
end

-- Sinal da passagem de nível: cruz e duas luzes, de frente para -Z.
local function sinal(o: Kit.Obra)
	o:caixa("Base", -0.7, 0.7, -0.4, 0.5, -0.7, 0.7, World.pedra)
	o:coluna("Haste", 0, 0, 0.5, 11, 0.45, World.quartzo)
	for i = 0, 2 do
		o:coluna("Haste", 0, 0, 2 + i * 3, 3.4 + i * 3, 0.5, ESCURO, false)
	end
	for _, s in { -1, 1 } do
		local b = o:em(CFrame.new(0, 10, -0.35) * CFrame.Angles(0, 0, s * math.rad(35)))
		b:enfeite("Cruz", -2.4, 2.4, -0.4, 0.4, -0.12 - (if s > 0 then 0.06 else 0), 0, World.quartzo)
		for _, k in { -1.9, 1.9 } do
			b:enfeite("Cruz", k - 0.4, k + 0.4, -0.41, 0.41, -0.2, 0, World.vermelho)
		end
		o:disco("Luz", s * 1.1, 7.4, -0.35, 1.5, 0.3, ESCURO, false)
		o:disco("Luz", s * 1.1, 7.4, -0.55, 1, 0.15, World.vermelho:Lerp(World.preto, 0.35), false)
	end
	o:enfeite("Luz", -1.1, 1.1, 7.25, 7.55, -0.3, 0, ESCURO)
end

local function deNivel(o: Kit.Obra, n: { number })
	local g = o:grupo("PassagemDeNivel")
	local x0, x1, norte = n[1], n[2], n[3]
	local y = Passagem.TRILHO
	-- pranchas entre os trilhos e o aterro
	g:caixa("Piso", x0, x1, y - 0.75, y, norte, BEIRA, World.carvalho:Lerp(World.abeto, 0.4), TABUA)
	for _, x in { x0, x1 - 0.5 } do
		g:enfeite("Borda", x, x + 0.5, y, y + 0.03, norte, BEIRA, World.amarelo)
	end
	g:enfeite("PisoTatil", x0 + 0.5, x1 - 0.5, y, y + 0.06, BEIRA - 1.4, BEIRA, World.amarelo)
	sinal(em(g, x0 - 1.6, 0, BEIRA + 1.4, 180))
	sinal(em(g, x1 + 1.4, y, norte - 1.4, 0))
end

-- Aterro no pé das duas escadas da plataforma; cobre os dois primeiros degraus.
local function patamares(o: Kit.Obra)
	local y = Passagem.TRILHO
	for _, r in { { -74, -56.7, -24, -12.9 }, { 60.6, 77.6, -20, -8.9 } } do
		o:caixa("Patamar", r[1], r[2], -2.6, y, r[3], r[4], PracaPecas.GRANITO, Mat.plaza)
	end
end

-- Cerca baixa de ferro ao longo dos trilhos.
local function cerca(o: Kit.Obra, x0: number, x1: number)
	local n = math.ceil((x1 - x0) / 8)
	for i = 0, n do
		local x = x0 + (x1 - x0) * i / n
		o:caixa("Mourao", x - 0.25, x + 0.25, -0.4, 4.2, BEIRA + 0.5, BEIRA + 1, ESCURO)
	end
	for _, y in { 1, 2.4, 3.8 } do
		o:caixa("Travessa", x0, x1, y - 0.12, y + 0.12, BEIRA + 0.65, BEIRA + 0.85, ESCURO)
	end
end

local function alameda(o: Kit.Obra)
	local g = o:grupo("Alameda")
	g:caixa("Chao", -78, 78, -2.6, -0.05, BEIRA, CALCADA + 1.5, World.cinzaClaro, Mat.sidewalk)
	local function piso(x0: number, x1: number, z0: number, z1: number)
		g:enfeite("Caminho", x0, x1, -0.05, 0.03, z0, z1, PracaPecas.TIJOLO, Enum.Material.Brick)
	end
	piso(-73, 76, ALAMEDA[1], ALAMEDA[2])
	for _, x in Passagem.FAIXAS do
		piso(x - 5, x + 5, ALAMEDA[2], CALCADA)
	end
	for _, n in Passagem.NIVEIS do
		piso(n[1], n[2], BEIRA, ALAMEDA[1])
	end
	-- canteiros do lado da rua e do lado dos trilhos
	for _, r in { { -77.6, -22.6 }, { -11.4, 36.4 }, { 47.6, 77.6 } } do
		gramado(g, r[1], r[2], ALAMEDA[2] + 0.4, CALCADA - 0.4)
	end
	local w, e = Passagem.NIVEIS[1][2] + 0.6, Passagem.NIVEIS[2][1] - 0.6
	gramado(g, w, e, BEIRA + 0.2, ALAMEDA[1] - 0.4)
	cerca(g, w, e)
	for i, x in { -54, -42, -30, 0, 12, 24, 54 } do
		Moveis.arvore(em(g, x, 0.3, 24.6, i * 37), 14 + i % 3, 6)
	end
	for i = 0, 11 do
		PracaPecas.hortensia(em(g, -56 + i * 10.4, 0.3, 11.6, i * 50), i)
	end
	for _, x in { -66, 64, 72 } do
		PracaPecas.hortensia(em(g, x, 0.3, 24.6), math.abs(x) // 8)
	end
	for _, x in { -46, -26, 4, 26, 54 } do
		-- de costas para os trilhos, virado para a rua e o parque
		g:caixa("Base", x - 3.4, x + 3.4, 0, 0.42, 11.6, 13.6, World.cinzaClaro)
		Moveis.bancoDePraca(em(g, x, 0.42, 12.6, 180))
	end
	for _, x in { -60, -36, -8, 16, 34, 60 } do
		PracaPecas.poste(em(g, x, 0.3, 23.4))
	end
	-- placas para quem atravessa
	for _, x in Passagem.FAIXAS do
		local p = em(g, x + 7.6, 0.3, 25, 180)
		p:caixa("Placa", -3.4, -3, 0, 4.4, -0.2, 0.2, ESCURO)
		p:caixa("Placa", 3, 3.4, 0, 4.4, -0.2, 0.2, ESCURO)
		p:letreiro("ESTAÇÃO CENTRO", 0, 3.6, 0.2, 7, 1.7, World.azul, World.branco)
	end
end

function Passagem.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf * Passagem.ORIGEM)
	alameda(o)
	patamares(o)
	for _, x in Passagem.FAIXAS do
		travessia(o, x)
	end
	for _, n in Passagem.NIVEIS do
		deNivel(o, n)
	end
end

return Passagem
