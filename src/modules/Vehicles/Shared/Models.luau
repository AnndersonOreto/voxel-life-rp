--!strict
-- Os modelos de veículo. Um carro novo é uma linha aqui e uma malha em ReplicatedStorage.Veiculos.
--
-- Medidas em studs, com o zero no chão, no meio do carro, e a frente para -Z.

local Physics = require(script.Parent.Physics)

local Models = {}

export type Seat = { position: Vector3, driver: boolean? }

export type Model = Physics.Spec & {
	id: string,
	name: string, -- nome fictício, igual nos dois idiomas
	asset: string, -- a malha em ReplicatedStorage.Veiculos
	size: Vector3, -- largura, altura e comprimento por fora
	clearance: number, -- do chão até o fundo
	density: number, -- o peso, em relação ao tamanho
	seats: { Seat }, -- a altura é a do banco
	siren: boolean,
	headlights: { Vector3 },
	color: Color3, -- da caixa que aparece enquanto a malha não chega
	pitch: { number }, -- velocidade do som do motor, parado e na máxima
}

local M = 3.95 -- studs por metro

local function wheels(x: number, radius: number, front: number, back: number): { Vector3 }
	return {
		Vector3.new(-x, radius, front) * M,
		Vector3.new(x, radius, front) * M,
		Vector3.new(-x, radius, back) * M,
		Vector3.new(x, radius, back) * M,
	}
end

Models.LIST = {
	{
		id = "patroller",
		name = "Vord Patroller",
		asset = "Patroller",
		size = Vector3.new(2.04, 1.64, 4.68) * M,
		clearance = 1.35,
		density = 1.6,
		topSpeed = 90, -- 146 km/h no painel
		reverseSpeed = 26,
		acceleration = 36,
		braking = 105,
		grip = 0.8,
		cornering = 100,
		steer = 36,
		wheels = wheels(0.753, 0.35, -1.3915, 1.295),
		seats = {
			{ position = Vector3.new(-0.31, 0.4, 0.2) * M, driver = true },
			{ position = Vector3.new(0.31, 0.4, 0.2) * M },
			{ position = Vector3.new(-0.31, 0.4, 1.05) * M },
			{ position = Vector3.new(0.31, 0.4, 1.05) * M },
		},
		siren = true,
		headlights = { Vector3.new(-0.72, 0.92, -2.2) * M, Vector3.new(0.72, 0.92, -2.2) * M },
		color = Color3.fromRGB(17, 18, 21),
		pitch = { 0.8, 2.1 },
	},
} :: { Model }

Models.IDS = {} :: { string }
local byId: { [string]: Model } = {}
for _, model in Models.LIST do
	table.insert(Models.IDS, model.id)
	byId[model.id] = model
end

function Models.get(id: any): Model?
	return byId[id]
end

return Models
