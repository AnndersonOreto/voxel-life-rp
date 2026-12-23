--!strict
-- Teatro Voxel (VOX-29): teatro antigo na Rua do Sul, ao lado da Delegacia, para os jogadores
-- atuarem. Foyer de dois andares com bilheteria e café, plateia em rampa, dois balcões, doze
-- camarotes, palco vazio com coxias e cortina, sala de ensaio, camarins, figurino e oficina.
--
-- Lote de 128 x 140, com a frente (a rua) em -Z. O foyer, o palco e os bastidores ficam na
-- mesma altura (PISO); a plateia desce do fundo até a frente do palco.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Bastidores = require(script.Parent.TeatroBastidores)
local C = require(script.Parent.PracaPecas)
local D = require(script.Parent.TeatroMedidas)
local E = require(script.Parent.EstudiosPecas)
local Ensaio = require(script.Parent.TeatroEnsaio)
local Fachada = require(script.Parent.TeatroFachada)
local Foyer = require(script.Parent.TeatroFoyer)
local Kit = require(script.Parent.Kit)
local M = require(script.Parent.HotelMoveis)
local Moveis = require(script.Parent.Moveis)
local P = require(script.Parent.PrefeituraPecas)
local PatioPecas = require(script.Parent.PatioPecas)
local Sala = require(script.Parent.TeatroSala)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local em = P.em

local Teatro = {}

Teatro.LARGURA, Teatro.FUNDO = 128, 140
Teatro.ALEM = { { -64, 64, -76, 70 } }

local PISO, MX, ZF, ZT = D.PISO, D.MX, D.ZF, D.ZT
local CALCADA = 10.5 -- da beira do lote até o meio-fio, no acesso de carga

local function fora(o: Kit.Obra)
	-- o piso passa um pouco por baixo da calçada, que faz uma curva leve
	o:laje(
		"Largo",
		-64,
		64,
		-73,
		ZT,
		-1.6,
		-0.03,
		World.arenito:Lerp(World.cinzaClaro, 0.62),
		{ { -MX, MX, ZF, ZT } },
		Mat.plaza
	)
	-- acesso de carga: o caminhão entra pela rua e encosta na doca do palco
	local v = o:grupo("Carga")
	v:caixa("Asfalto", -63.6, -54.4, -1, 0.03, -70, 56, World.cinza, Mat.street)
	v:caixa("Asfalto", -54.4, -MX - 0.6, -1, 0.02, -50, 22, World.cinza, Mat.street)
	PatioPecas.entrada(em(v, -58.6, 0.02, -70), 4.8, CALCADA)
	v:caixa("Doca", -54.2, -MX, 0, PISO, D.CARGA[1] - 1.6, D.CARGA[2] + 1.6, World.cinzaClaro)
	v:enfeite("Faixa", -54.3, -54.2, PISO - 0.6, PISO, D.CARGA[1] - 1.6, D.CARGA[2] + 1.6, World.amarelo)
	v:lance(-54, -MX - 0.6, D.CARGA[1] - 7, D.CARGA[1] - 1.6, 0, PISO, 0, World.cinzaClaro)
	E.caixas(em(v, -56, 0, D.CARGA[2] + 10))
	-- terraço do café e jardim no lado norte
	local j = o:grupo("Jardim")
	j:caixa("Terraco", MX, 62, -1, PISO, -47, -26, D.PEDRA, Mat.plaza)
	j:guarda("z", 61.8, -47, -26, PISO, D.FERRO)
	j:guarda("x", -46.8, MX + 0.6, 61.8, PISO, D.FERRO)
	j:guarda("x", -26.2, MX + 0.6, 61.8, PISO, D.FERRO)
	for _, z in { -42.4, -30.6 } do
		M.mesaPosta(em(j, 57.4, PISO, z), D.VINHO)
	end
	for i, z in { -22, 8, 38 } do
		PatioPecas.gramado(j, 51.4, 63, z, z + 28)
		for k = 0, 2 do
			C.frondosa(em(j, 57.6 + k % 2, 0.2, z + 5 + k * 9, k * 40 + z), 17 + (k + i) % 3 * 2, 9, M.VERDES[k + 1])
			C.hortensia(em(j, 53.6, 0.5, z + 8 + k * 7), k * 3 + i)
		end
	end
	-- frente: árvores em jardineiras, bancos e postes
	for _, x in { -46, -30 } do
		M.jardineira(em(o, x, 0, -66), 5, 13, 7.4)
	end
	Moveis.bancoDePraca(em(o, -38, 0, -66))
	for _, x in { -52, 52 } do
		C.poste(em(o, x, 0, -67))
	end
end

function Teatro.construir(modelo: Model, cf: CFrame)
	local o = Kit.nova(modelo, cf)
	-- base cheia, com o buraco da plateia
	o:laje("Base", -MX, MX, ZF, ZT, -1.4, PISO, World.cinzaClaro, { { -D.HX, D.HX, D.ZC, D.ZA } })
	Fachada.construir(o:grupo("Fachada"))
	fora(o:grupo("Fora"))
	Foyer.construir(o:grupo("Foyer"))
	Sala.construir(o:grupo("Sala"))
	Ensaio.construir(o:grupo("SalaDeEnsaio"))
	Bastidores.construir(o:grupo("Bastidores"))
	-- móveis do kit do Hotel: o estofado verde-azulado vira vinho
	local alvo = M.DESTAQUE
	for _, d in modelo:GetDescendants() do
		-- a cor da peça é arredondada pelo Roblox, por isso a folga
		if
			d:IsA("BasePart")
			and math.abs(d.Color.R - alvo.R) + math.abs(d.Color.G - alvo.G) + math.abs(d.Color.B - alvo.B) < 0.02
		then
			d.Color = D.VINHO
		end
	end
end

return Teatro
