--!strict
-- Peças do lado de fora dos prédios (VOX-29): gramado, cerca-viva, asfalto, faixa pintada,
-- entrada de carros e luz de poste. O chão fica em y = 0 (a altura da calçada).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Pecas = require(script.Parent.Parent.Ruas.Pecas)
local Style = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Style")) :: any

local World = Style.World
local Mat = Style.Material
local GRAMA = Enum.Material.Grass

local PatioPecas = {}

-- Luz só de noite: marca a lâmpada e põe o ponto de luz; `noite` põe a etiqueta no grupo.
function PatioPecas.luz(peca: BasePart, alcance: number, brilho: number)
	peca:SetAttribute("Lampada", true)
	local luz = Instance.new("PointLight")
	luz.Range = alcance
	luz.Brightness = brilho
	luz.Color = Color3.fromRGB(240, 246, 255)
	luz.Enabled = false
	luz.Parent = peca
end

function PatioPecas.noite(grupo: Kit.Obra)
	CollectionService:AddTag(grupo.pai, Kit.TAG_LUZ)
end

function PatioPecas.gramado(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number)
	o:caixa("Meio-fio", x0, x1, -0.6, 0.3, z0, z1, World.cinzaClaro)
	o:enfeite("Gramado", x0 + 0.4, x1 - 0.4, 0, 0.42, z0 + 0.4, z1 - 0.4, World.lima, GRAMA)
end

function PatioPecas.cerca(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number)
	o:caixa("CercaViva", x0, x1, 0.2, 2.4, z0, z1, World.folha, GRAMA)
end

function PatioPecas.asfalto(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number)
	o:caixa("Asfalto", x0, x1, -1, 0.03, z0, z1, World.cinza, Mat.street)
end

function PatioPecas.linha(o: Kit.Obra, x0: number, x1: number, z0: number, z1: number, cor: Color3?)
	o:enfeite("Linha", x0, x1, 0.03, 0.07, z0, z1, cor or World.branco)
end

-- Entrada de carros: a obra vem na beira do lote, com a rua em -Z. `calcada`: distância da
-- beira do lote até o meio-fio da rua.
function PatioPecas.entrada(o: Kit.Obra, meia: number, calcada: number)
	o:caixa("Entrada", -meia, meia, -1, 0.03, -4, 0, World.cinza, Mat.street)
	o:enfeite("Entrada", -meia, meia, -0.02, 0.03, -calcada, -4, World.cinzaClaro, Mat.sidewalk)
	Pecas.cunha(
		o.pai,
		"GuiaRebaixada",
		Vector3.new(meia * 2, 0.7, 3),
		o.cf * CFrame.new(0, -0.33, -calcada - 1.5),
		World.cinzaClaro,
		Mat.sidewalk,
		true
	)
end

return PatioPecas
