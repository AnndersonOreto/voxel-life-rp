--!strict
-- Grupo da simulação (Server Authority) da Academia: conta os toques na tecla, no servidor e na
-- previsão do cliente, e põe o corpo na pose do exercício. O cliente só manda a tecla.
--
-- Quem põe e tira o jogador do aparelho é o servidor (Server/init).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Body = require(script.Parent.Body)
local Pose = require(ReplicatedStorage.Shared.Core.Pose)
local Rules = require(script.Parent.Rules)

local Simulation = {}

Simulation.Actions = {
	-- No toque, o botão entra pelo cliente.
	{
		Name = "GymPushAction",
		Type = Enum.InputActionType.Bool,
		Keys = { Enum.KeyCode.Space, Enum.KeyCode.ButtonA },
	},
}

function Simulation.SimulatePlayer(_player: Player, _humanoid: Humanoid, root: BasePart, context: Instance, _dt: number)
	local state = Rules.read(root)
	if state == nil then
		return
	end
	local now = time()
	local action = context:FindFirstChild("GymPushAction") :: InputAction?
	Rules.step(state, action ~= nil and action:GetState() == true, now)
	Rules.write(root, state)
	Body.apply(root.Parent :: Instance, root, now)
end

function Simulation.Simulate(_dt: number)
	Pose.others(Body.apply)
end

return Simulation
