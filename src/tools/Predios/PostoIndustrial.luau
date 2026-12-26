--!strict
-- Posto 2 (VOX-34), na Avenida Industrial: o maior dos três. Na frente, a cobertura dos carros
-- com 8 bombas; atrás dela, a cobertura alta dos caminhões com 4 bombas de diesel; no fundo, a
-- lanchonete. O pátio dos caminhões fica atrás da Empresa 1 (lote "posto-2-patio").
--
-- Mão do posto: entra pela avenida (oeste), passa pelas bombas e sai pelo leste, já na alça que
-- sobe para a via expressa.
-- Coordenadas: o meio do lote (84 x 116) em (0, 0); z negativo = a avenida; x positivo = leste.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local I = require(script.Parent.IndustriaPecas)
local Kit = require(script.Parent.Kit)
local L = require(script.Parent.LixoPecas)
local Lanchonete = require(script.Parent.LanchoneteDaEstrada)
local MataPecas = require(script.Parent.MataPecas)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local PostoPecas = require(script.Parent.PostoPecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any
local T = require(script.Parent.CaminhoesPecas)

local World = Style.World
local Mat = Style.Material

local Posto = {}

Posto.LARGURA = 84
Posto.FUNDO = 116
Posto.CALCADA = 14 -- da beira do lote até o meio-fio da avenida
Posto.VAGAS = 3
Posto.CAMINHOES = 2
Posto.ENTRADAS = { -33, 33 } -- x; 9 studs para cada lado
Posto.PATIO = { -78, -42, 26, 58 }
Posto.ALEM = { { -42, 42, -62, -58 }, { -78, -42, 25, 59 } }

local CARROS = { -22, 22, -49, -10 }
local CAMINHOES = { -24, 24, -4, 22 }

local em = P.em
local asfalto, linha, gramado = PatioPecas.asfalto, PatioPecas.linha, PatioPecas.gramado
local ESCURO = PostoPecas.ESCURO

local function chao(o: Kit.Obra)
	local g = o:grupo("Patio")
	local p = Posto.PATIO
	g:caixa("Chao", -42, 42, -1.2, -0.05, -62, 58, World.cinzaClaro, Mat.sidewalk)
	g:caixa("Chao", p[1] - 1, p[2], -1.2, -0.05, p[3] - 1, p[4] + 1, World.cinzaClaro, Mat.sidewalk)
	asfalto(g, -40, 42, -50, 26.6)
	asfalto(g, -40, -25, 26.6, 58)
	asfalto(g, p[1], -40, p[3], p[4])
	for _, x in Posto.ENTRADAS do
		asfalto(g, x - 9, x + 9, -58, -50)
		PatioPecas.entrada(em(g, x, 0, -58), 9, Posto.CALCADA)
	end
	-- piso de concreto embaixo das coberturas
	for _, c in { CARROS, CAMINHOES } do
		g:enfeite("PisoDasBombas", c[1], c[2], 0, 0.045, c[3] + 0.5, c[4] - 0.5, I.CONCRETO, Mat.sidewalk)
	end
	-- setas: entra, vira para as bombas e sai
	for _, q in
		{
			{ -33, -53, 180 },
			{ -27, -30, 180 },
			{ -27, 0, 180 },
			{ -33, 36, 180 },
			{ 33, 14, 0 },
			{ 33, -14, 0 },
			{ 33, -53, 0 },
		}
	do
		PostoPecas.seta(em(g, q[1], 0, q[2], q[3]))
	end
	-- vagas de carro ao longo da entrada, para quem vai à lanchonete
	local n = Posto.VAGAS
	for i = 0, n do
		linha(g, -40, -31.6, -44.2 + i * 21, -43.8 + i * 21)
	end
	linha(g, -32, -31.6, -44, -44 + n * 21)
	for i = 1, n do
		g:ponto("vaga", -36, 1, -44 + (i - 0.5) * 21, 180)
	end
	-- faixa de pedestres da pista dos caminhões até a lanchonete
	for i = 0, 5 do
		linha(g, -6.6 + i * 2.4, -5.2 + i * 2.4, 22.4, 26.4)
	end
	-- manchas de óleo e as tampas dos tanques subterrâneos
	for i, q in { { -14, -30, 3 }, { 8, 4, 4 }, { -9, 15, 5 }, { 31, 2, 3 }, { -60, 38, 4 }, { -33, 46, 3 } } do
		g:coluna("Oleo", q[1], q[2], 0.03, 0.05 + i * 0.002, q[3], ESCURO, false)
	end
	for i, cor in { World.vermelho, World.amarelo, World.preto } do
		g:coluna("TampaDoTanque", 27.4 + i * 3.4, -44, 0.03, 0.08, 2.2, World.pedra, false)
		g:coluna("TampaDoTanque", 27.4 + i * 3.4, -44, 0.08, 0.1, 1.4, cor, false)
	end
end

-- Pátio atrás da Empresa 1: vagas de caminhão numeradas, cercadas, com um tanque parado.
local function patio(o: Kit.Obra)
	local g = o:grupo("PatioDosCaminhoes")
	local p = Posto.PATIO
	local passo = (p[4] - p[3] - 1) / 3
	for i = 0, 3 do
		local z = p[3] + 0.5 + i * passo
		linha(g, p[1] + 2, p[2], z - 0.2, z + 0.2, World.amarelo)
	end
	for i = 1, 3 do
		local z = p[3] + 0.5 + (i - 0.5) * passo
		g:caixa("Batente", p[1] + 2.4, p[1] + 3, 0, 0.7, z - 3, z + 3, World.amarelo)
		if i <= Posto.CAMINHOES then
			g:ponto("vaga_de_caminhao", -60, 3, z, 90):SetAttribute("numero", i)
			I.numero(em(g, -46, 0, z, -90), tostring(i), 0, 0, 5, World.amarelo)
		else
			T.tanque(em(g, -61, 0.03, z, 90), World.branco, World.vermelho, World.branco)
		end
	end
	local function cerca(x0: number, z0: number, x1: number, z1: number)
		I.alambrado(g, Vector3.new(x0, 0, z0), Vector3.new(x1, 0, z1), 8)
	end
	cerca(p[1], p[4], p[1], p[3])
	cerca(p[2], p[3], p[1], p[3])
	cerca(p[1], p[4], -24, p[4])
	I.poste(em(g, -76.6, 0, 42, -90), 18, false)
	I.poste(em(g, -40.6, 0, 27.4, 45), 18, false)
	-- canto do borracheiro: pneus, tambores e paletes
	for i, q in { { -29, 55.4 }, { -26.8, 53.6 }, { -27.6, 56 } } do
		for k = 0, 3 - i do
			L.pneu(em(g, q[1], 0.03 + k * 0.75, q[2], i * 40 + k * 25))
		end
	end
	L.tambor(em(g, -33, 0.03, 55.8), false)
	L.palete(em(g, -37.6, 0.03, 55, 8))
end

local function beiras(o: Kit.Obra)
	local g = o:grupo("Beiras")
	local s = Random.new(3402)
	-- canteiro da frente, com o totem lido dos dois sentidos da avenida
	gramado(g, -23.4, 23.4, -57.6, -50.6)
	PostoPecas.totem(em(g, 0, 0.3, -54, 90))
	for i, x in { -20, -15.4, -10.6, 10.6, 15.4, 20 } do
		MataPecas.arbusto(em(g, x, 0.4, -54 + i % 2, i * 50), 1.5 + i % 2 * 0.3, s)
	end
	-- divisa com a Empresa 1 e cerca do lado do viaduto
	gramado(g, -42, -40, -58, 25.6)
	PatioPecas.cerca(g, -41.6, -40.4, -57, 25)
	I.alambrado(g, Vector3.new(41.4, 0, -49), Vector3.new(41.4, 0, 30), 5)
	for _, z in { -30, 8 } do
		I.poste(em(g, 40.4, 0, z, 90), 20, false)
	end
	-- respiros dos tanques
	for i = 0, 2 do
		g:coluna("Respiro", 39.6, -44 + i * 1.6, 0, 13 + i * 0.6, 0.4, World.branco, false)
		g:coluna("Respiro", 39.6, -44 + i * 1.6, 13 + i * 0.6, 13.6 + i * 0.6, 0.8, World.vermelho, false)
	end
	PostoPecas.calibrador(em(g, 21, 0.03, 25.2))
end

function Posto.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	chao(o)
	patio(o)
	beiras(o)
	PostoPecas.cobertura(o, CARROS, PostoPecas.ALTO)
	PostoPecas.luzDasBombas(o, { -13, 0, 13 }, { -40, -29.5, -19 }, PostoPecas.ALTO)
	PostoPecas.ilha(em(o, 0, 0.03, -39), 1)
	PostoPecas.ilha(em(o, 0, 0.03, -20), 5)
	PostoPecas.cobertura(o, CAMINHOES, PostoPecas.ALTO_CAMINHAO)
	PostoPecas.luzDasBombas(o, { -14, 0, 14 }, { 2.5, 15.5 }, PostoPecas.ALTO_CAMINHAO)
	PostoPecas.ilhaDeCaminhao(em(o, 0, 0.03, 9), 9, 11)
	Lanchonete.construir(em(o, 10, 0, 44))
end

function Posto.planta(): any
	return {
		construir = Posto.construir,
		semChao = true,
		altura = 13.2,
		chao = Enum.Material.Ground,
		alem = Posto.ALEM,
		lotes = { "posto-2-patio" },
	}
end

return Posto
