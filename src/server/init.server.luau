--!strict
-- Ponto de entrada do servidor: carrega todos os módulos pelo núcleo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameInfo = require(ReplicatedStorage.Shared.GameInfo)
local Loader = require(ReplicatedStorage.Shared.Core.Loader)
local ModuleSwitches = require(ReplicatedStorage.Shared.ModuleSwitches)

print(`[{GameInfo.name}] servidor iniciado (v{GameInfo.version})`)

Loader.run({
	side = "Server",
	manifests = ReplicatedStorage.Modules,
	runtimes = ServerScriptService.Modules,
	switches = ModuleSwitches,
})
