--!strict
-- Regras e nomes dos veículos (VOX-44), iguais no servidor e no cliente.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Models = require(script.Parent.Models)

local Rules = {}

Rules.TAG = "VeiculoDoJogo" -- na peça do chassi
Rules.ASSETS = "Veiculos" -- pasta das malhas, em ReplicatedStorage
-- O painel: a velocidade que o jogador sente, e não a conta exata. 50 studs/s são 60 km/h, 70 são 100 e
-- 90 são 146 (ajuste do dono em 29/12).
Rules.KMH_SHARE, Rules.KMH_CURVE = 0.158, 1.518

-- Atributos do chassi. Os três primeiros são da simulação; o resto só o servidor muda.
Rules.GAS = "Gas"
Rules.WISH = "Volante"
Rules.HAND = "FreioDeMao"
Rules.ANGLE = "Roda" -- ângulo da roda da frente
Rules.REST = "Parado" -- onde parou, para não escorregar aos poucos
Rules.MODEL = "Modelo"
Rules.HORN = "Buzina"
Rules.LIGHTS = "Farol"
Rules.BEACON = "Giroflex" -- as luzes de emergência, sem som
Rules.SIREN = "Sirene" -- o toque, de 1 a 3 (Shared/Siren)
Rules.PATTERN = "Padrao" -- como as luzes piscam
Rules.HAZARD = "PiscaAlerta"
Rules.LOCKED = "Trancado"
Rules.HEALTH = "Estado" -- de 0 a 100; o estrago é do VOX-77
Rules.FUEL = "Tanque" -- de 0 a 100; o consumo é do VOX-77
Rules.SEAT = "Lugar" -- no banco: o número dele

Rules.ENTER_REACH = 5.5 -- da porta
Rules.ENTER_SLACK = 5
Rules.BOTTOM = 0.45 -- a caixa do chassi ocupa esta parte da altura

-- O chassi é uma caixa baixa; daqui sai o zero do modelo (no chão, no meio).
function Rules.box(model: Models.Model): (Vector3, CFrame)
	local height = model.size.Y * Rules.BOTTOM
	local size = Vector3.new(model.size.X * 0.92, height, model.size.Z * 0.96)
	return size, CFrame.new(0, model.clearance + height / 2, 0)
end

function Rules.base(chassis: BasePart, model: Models.Model): CFrame
	local _, offset = Rules.box(model)
	return chassis.CFrame * offset:Inverse()
end

-- Onde fica a porta de um banco, em relação ao zero do modelo.
function Rules.door(model: Models.Model, seat: number): Vector3
	local position = model.seats[seat].position
	return Vector3.new(math.sign(position.X) * (model.size.X / 2 + 0.6), position.Y + 0.8, position.Z)
end

-- Vida que uma batida tira de quem está a pé. speed: na direção dele, em studs/s.
function Rules.damage(speed: number, safe: number, lethal: number): number
	if speed <= safe then
		return 0
	end
	local share = (speed - safe) / math.max(lethal - safe, 1)
	return math.ceil(10 + 90 * math.min(share, 1) ^ 1.3)
end

function Rules.kmh(speed: number): number
	return math.floor(Rules.KMH_SHARE * math.abs(speed) ^ Rules.KMH_CURVE + 0.5)
end

-- A malha do modelo, quando já foi importada.
function Rules.asset(model: Models.Model): Model?
	local folder = ReplicatedStorage:FindFirstChild(Rules.ASSETS)
	local found = folder and folder:FindFirstChild(model.asset)
	return if found and found:IsA("Model") then found else nil
end

return Rules
