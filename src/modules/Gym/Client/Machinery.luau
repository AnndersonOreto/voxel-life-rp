--!strict
-- As peças que se mexem (a barra, a lona, os pedais) de cada aparelho em uso. O corpo é a simulação
-- que mexe; aqui a peça acompanha o mesmo movimento, só na tela deste jogador.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Body = require(ReplicatedStorage.Modules.Gym.Body)
local Machines = require(ReplicatedStorage.Modules.Gym.Machines)
local Rules = require(ReplicatedStorage.Modules.Gym.Rules)

local Machinery = {}

local FAR_STUDS = 150

local models: { [string]: Model } = {} -- id do ponto -> aparelho que está perto (streaming)
local moved: { [string]: boolean } = {}

local function put(id: string, motion: Machines.Motion?)
	local model = models[id]
	local machine = model and Machines.LIST[model:GetAttribute("Aparelho") :: any]
	if model == nil or machine == nil then
		return
	end
	local base = model.WorldPivot
	for name, at in machine.parts(motion) do
		local piece = model:FindFirstChild(name)
		if piece and piece:IsA("Model") then
			piece:PivotTo(base * at)
		end
	end
	moved[id] = motion ~= nil or nil
end

-- O aparelho do ponto, se ele está carregado.
function Machinery.model(id: any): Model?
	return if type(id) == "string" then models[id] else nil
end

function Machinery.start()
	local function add(model: Instance)
		if model:IsA("Model") then
			models[model.Name] = model
		end
	end
	CollectionService:GetInstanceAddedSignal(Rules.TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Rules.TAG):Connect(function(model)
		if models[model.Name] == model then
			models[model.Name], moved[model.Name] = nil, nil
		end
	end)
	for _, model in CollectionService:GetTagged(Rules.TAG) do
		add(model)
	end

	RunService.PreRender:Connect(function()
		local camera = workspace.CurrentCamera
		local used = {}
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local id = root and root:GetAttribute(Rules.POINT)
			local state = if root and id then Rules.read(root) else nil
			if
				root
				and state
				and models[id]
				and (camera.CFrame.Position - (root :: BasePart).Position).Magnitude < FAR_STUDS
			then
				used[id] = true
				put(id, Body.last(root, state))
			end
		end
		for id in moved do
			if not used[id] then
				put(id, nil)
			end
		end
	end)
end

return Machinery
