--!strict
-- Estacionamento do Banco e da Agência (VOX-29): 13 vagas em duas fileiras, com corredor no meio, entrada
-- pela rua (guia rebaixada) e caminho de pedestres até o prédio de trás.
-- Lote de 80 x 54; a frente (-Z) é a rua, os fundos encostam no prédio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Moveis = require(script.Parent.Moveis)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material

local Estacionamento = {}

Estacionamento.LARGURA = 80
Estacionamento.FUNDO = 54

local VAGA = 10 -- largura da vaga (o carro tem ~8)
local FUNDO_VAGA = 18
local CAMINHO = { 13.5, 19.5 } -- pedestres, alinhado com a porta dos fundos do banco
local ENTRADA = 9 -- meia largura da entrada de carros

local function linha(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number, cor: Color3?)
	o:enfeite("Linha", x0, x1, 0.02, 0.06, z0, z1, cor or World.branco)
end

-- Uma vaga: as linhas dos lados são da fileira; aqui, o batente das rodas e o ponto.
function Estacionamento.vaga(o: Kit.Obra, x: number, z: number, fundo: number)
	o:caixa(
		"Batente",
		x - 3,
		x + 3,
		0,
		0.5,
		z + fundo * (FUNDO_VAGA / 2 - 2),
		z + fundo * (FUNDO_VAGA / 2 - 1.3),
		World.amarelo
	)
	o:ponto("vaga", x, 1, z, if fundo > 0 then 180 else 0)
end

function Estacionamento.construir(modelo: Model, cf: CFrame, nome: string?)
	local o = Kit.nova(modelo, cf)
	local mw, md = Estacionamento.LARGURA / 2, Estacionamento.FUNDO / 2
	o:caixa("Asfalto", -mw, mw, -1, 0.02, -md, md, World.cinza, Mat.street)
	-- entrada: do asfalto do lote até a rua, com a guia rebaixada
	o:caixa("Entrada", -ENTRADA, ENTRADA, -1, 0.03, -md - 5, -md, World.cinza, Mat.street)
	o:enfeite("Entrada", -ENTRADA, ENTRADA, -0.02, 0.03, -md - 12.4, -md - 5, World.cinzaClaro, Mat.sidewalk)
	Pecas.cunha(
		o:grupo("Guia").pai,
		"GuiaRebaixada",
		Vector3.new(ENTRADA * 2, 0.7, 3),
		cf * CFrame.new(0, -0.33, -md - 14),
		World.cinzaClaro,
		Mat.sidewalk,
		true
	)

	-- fileira dos fundos: 7 vagas e o caminho de pedestres
	local zf = md - FUNDO_VAGA / 2
	local x = -mw + 2
	for _, bloco in { { x, 5 }, { CAMINHO[2] + 0.3, 2 } } do
		for i = 0, bloco[2] do
			local xl = bloco[1] + i * VAGA
			linha(o, xl - 0.2, xl + 0.2, zf - FUNDO_VAGA / 2, md)
			if i < bloco[2] then
				Estacionamento.vaga(o, xl + VAGA / 2, zf, 1)
			end
		end
	end
	-- fileira da frente: 3 vagas de cada lado da entrada
	local zr = -md + FUNDO_VAGA / 2
	for _, s in { -1, 1 } do
		for i = 0, 3 do
			local xl = s * (ENTRADA + i * VAGA)
			linha(o, xl - 0.2, xl + 0.2, -md, zr + FUNDO_VAGA / 2)
			if i < 3 then
				Estacionamento.vaga(o, xl + s * VAGA / 2, zr, -1)
			end
		end
	end
	-- faixa de pedestres no corredor e calçadinha até os fundos do banco
	for i = 0, 5 do
		linha(o, CAMINHO[1], CAMINHO[2], -7.5 + i * 3, -6 + i * 3)
	end
	o:caixa("Calcadinha", CAMINHO[1], CAMINHO[2], -0.5, 0.12, md - FUNDO_VAGA, md + 8, World.quartzo, Mat.sidewalk)
	-- setas do corredor
	for _, sx in { -20, 30 } do
		linha(o, sx - 3, sx + 3, -0.3, 0.3)
	end

	-- cercas-vivas, árvores e postes em volta
	local folhas = Enum.Material.Grass
	for _, s in { -1, 1 } do
		local a, b = math.min(s * (ENTRADA + 1), s * mw), math.max(s * (ENTRADA + 1), s * mw)
		o:caixa("CercaViva", a, b, 0, 2.2, -md - 3.4, -md - 2, World.folha, folhas)
		Moveis.arvore(o:em(CFrame.new(s * (mw - 0.5), 0, -md - 1)), 13, 7)
		Moveis.poste(o:em(CFrame.new(s * (mw - 0.6), 0, 0)), 11)
		Moveis.poste(o:em(CFrame.new(s * (ENTRADA + 1), 0, -md - 1)), 11)
	end
	-- placa da entrada
	o:caixa("Totem", ENTRADA + 2.4, ENTRADA + 6.4, 0, 8, -md - 1.2, -md - 0.6, World.azul)
	o:letreiro("P", ENTRADA + 4.4, 5.8, -md - 1.2, 3.4, 3.4, World.azul, World.branco)
	o:letreiro(nome or "Banco", ENTRADA + 4.4, 2.8, -md - 1.2, 3.6, 1.4, World.azul, World.branco)
end

return Estacionamento
