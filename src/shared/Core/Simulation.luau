--!strict
-- Simulação compartilhada (Server Authority): a ÚNICA chamada a RunService:BindToSimulation
-- do jogo. O servidor roda o jogo de verdade; o cliente prevê os próximos passos e volta
-- atrás quando o servidor discorda. Assim speed, fly e teleporte do personagem padrão não
-- funcionam, sem anti-trapaça próprio.
--
-- Um módulo com mecânica de jogo (andar, veículo, arma...) coloca um "grupo" em
-- src/modules/<Nome>/Shared/Simulation.luau (vira ReplicatedStorage.Modules.<Nome>.Simulation).
-- O carregador junta os grupos dos módulos carregados, na ordem das dependências, e chama
-- Simulation.start nos dois lados. Um grupo devolve uma tabela com:
--   Actions          ações de input do grupo: { Name, Type, Keys }; o servidor cria todas num
--                    único InputContext "GameplayContext" debaixo de cada jogador
--   Start()          preparação, nos dois lados, FORA da simulação (sem restrições)
--   SimulatePlayer(player, humanoid, root, context, deltaTime)
--                    a cada passo, para cada jogador previsto. DENTRO da simulação
--   Simulate(deltaTime)
--                    a cada passo, uma vez, para o que não é jogador. DENTRO da simulação
--
-- Dentro da simulação: estado em atributos do HumanoidRootPart (nunca do Player nem em
-- variáveis), time() em vez de os.time/tick, Random com semente em vez de math.random,
-- nada de task.wait/WaitForChild, Health, Destroy, Sound:Play nem RemoteEvents.
-- Detalhes: skill rbx-server-authority e src/modules/README.md.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Simulation = {}

Simulation.CONTEXT_NAME = "GameplayContext"

-- Nomes das ações que já vêm nos controles padrão do Roblox: não podem ser reusados.
Simulation.BUILT_IN_ACTIONS = { JumpAction = true }

export type ActionSpec = {
	Name: string,
	Type: Enum.InputActionType,
	Keys: { Enum.KeyCode },
}

export type Group = {
	Actions: { ActionSpec }?,
	Start: (() -> ())?,
	SimulatePlayer: ((player: Player, humanoid: Humanoid, root: BasePart, context: Instance, deltaTime: number) -> ())?,
	Simulate: ((deltaTime: number) -> ())?,
}

export type Named = { name: string, group: Group }

-- Confere os grupos antes de começar. Devolve o problema ou nil.
function Simulation.validate(groups: { Named }): string?
	local seen: { [string]: string } = {}
	for _, entry in groups do
		local group = entry.group
		if type(group) ~= "table" then
			return `{entry.name}: Simulation precisa devolver uma tabela`
		end
		for key in group :: any do
			if key ~= "Actions" and key ~= "Start" and key ~= "SimulatePlayer" and key ~= "Simulate" then
				return `{entry.name}: Simulation.{tostring(key)} não existe (use Actions, Start, SimulatePlayer, Simulate)`
			end
		end
		for _, spec in group.Actions or {} do
			if type(spec.Name) ~= "string" or not string.match(spec.Name, "Action$") then
				return `{entry.name}: o nome da ação precisa terminar em Action ({tostring(spec.Name)})`
			end
			if Simulation.BUILT_IN_ACTIONS[spec.Name] then
				return `{entry.name}: {spec.Name} é uma ação dos controles padrão do Roblox; use outro nome`
			end
			if seen[spec.Name] then
				return `{entry.name}: a ação {spec.Name} já é de {seen[spec.Name]}`
			end
			if typeof(spec.Type) ~= "EnumItem" or type(spec.Keys) ~= "table" then
				return `{entry.name}: a ação {spec.Name} precisa de Type (Enum.InputActionType) e Keys`
			end
			seen[spec.Name] = entry.name
		end
	end
	return nil
end

-- Servidor: o InputContext com as ações de todos os grupos, debaixo do jogador.
local function ensureInputContext(player: Player, groups: { Named })
	local context = player:FindFirstChild(Simulation.CONTEXT_NAME)
	local isNew = context == nil
	if context == nil then
		context = Instance.new("InputContext")
		context.Name = Simulation.CONTEXT_NAME
	end
	assert(context ~= nil, "InputContext não foi criado")
	for _, entry in groups do
		for _, spec in entry.group.Actions or {} do
			if context:FindFirstChild(spec.Name) == nil then
				local action = Instance.new("InputAction")
				action.Name = spec.Name
				action.Type = spec.Type
				for _, key in spec.Keys do
					local binding = Instance.new("InputBinding")
					binding.KeyCode = key
					binding.Parent = action
				end
				action.Parent = context
			end
		end
	end
	if isNew then
		context.Parent = player
	end
end

-- Começa a simulação. Sem grupos, não faz nada. Devolve se começou e o motivo se não.
function Simulation.start(groups: { Named }, log: any?): (boolean, string?)
	if #groups == 0 then
		return false, "nenhum módulo tem Simulation"
	end
	local problem = Simulation.validate(groups)
	if problem then
		if log then
			log:error("simulação não começou: %s", problem)
		end
		return false, problem
	end
	if workspace.AuthorityMode ~= Enum.AuthorityMode.Server and log then
		log:warn("Workspace.AuthorityMode não é Server: nada é previsto nem protegido pelo servidor")
	end
	for _, entry in groups do
		if entry.group.Start then
			entry.group.Start()
		end
	end
	if RunService:IsServer() then
		Players.PlayerAdded:Connect(function(player)
			ensureInputContext(player, groups)
		end)
		for _, player in Players:GetPlayers() do
			ensureInputContext(player, groups)
		end
	end
	local ok, bindProblem = pcall(function()
		RunService:BindToSimulation(function(deltaTime: number)
			for _, player in Players:GetPlayers() do
				local character = player.Character
				if character == nil then
					continue
				end
				local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
				local humanoid = character:FindFirstChildOfClass("Humanoid")
				local context = player:FindFirstChild(Simulation.CONTEXT_NAME)
				if root == nil or humanoid == nil or context == nil then
					continue
				end
				if RunService:GetPredictionStatus(root) == Enum.PredictionStatus.None then
					continue
				end
				for _, entry in groups do
					local simulatePlayer = entry.group.SimulatePlayer
					if simulatePlayer then
						simulatePlayer(player, humanoid, root, context, deltaTime)
					end
				end
			end
			for _, entry in groups do
				local simulate = entry.group.Simulate
				if simulate then
					simulate(deltaTime)
				end
			end
		end)
	end)
	if not ok then
		if log then
			log:error("BindToSimulation falhou (Server Authority ligado?): %s", tostring(bindProblem))
		end
		return false, tostring(bindProblem)
	end
	return true, nil
end

return Simulation
