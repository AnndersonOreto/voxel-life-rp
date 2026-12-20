--!strict
-- Ponto de entrada do cliente: carrega os módulos que o servidor carregou.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CommandsClient = require(ReplicatedStorage.Shared.Core.Commands.Client)
local GameInfo = require(ReplicatedStorage.Shared.GameInfo)
local Loader = require(ReplicatedStorage.Shared.Core.Loader)
local Logger = require(ReplicatedStorage.Shared.Core.Logger)
local ModuleSwitches = require(ReplicatedStorage.Shared.ModuleSwitches)
local Notices = require(ReplicatedStorage.Shared.Core.Notices)

print(`[{GameInfo.name}] cliente iniciado (v{GameInfo.version})`)

-- Avisos do servidor (vendas, pagamentos e punições feitos enquanto o jogador estava fora).
task.spawn(Notices.client, Logger.new("Notices"))

-- Respostas dos comandos "/" e sugestões do chat só com o que o jogador pode usar.
task.spawn(CommandsClient.start, Logger.new("Commands"))

Loader.run({
	side = "Client",
	manifests = ReplicatedStorage:WaitForChild("Modules"),
	runtimes = script.Parent:WaitForChild("Modules"),
	switches = ModuleSwitches,
})
