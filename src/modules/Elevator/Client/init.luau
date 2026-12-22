--!strict
-- Runtime do Elevator no cliente: escreve o botão de chamar no idioma do jogador.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage.Modules.Elevator.Layout)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Elevator = {}

function Elevator.start(ctx: Types.Context)
	local function translate(prompt: Instance)
		if prompt:IsA("ProximityPrompt") then
			prompt.ActionText = ctx.text("elevator.prompt.call")
			prompt.ObjectText = ctx.text("elevator.prompt.name")
		end
	end
	local function all()
		for _, prompt in CollectionService:GetTagged(Layout.PROMPT) do
			translate(prompt)
		end
	end
	CollectionService:GetInstanceAddedSignal(Layout.PROMPT):Connect(translate)
	ctx.languageChanged:Connect(all)
	all()
end

return Elevator
