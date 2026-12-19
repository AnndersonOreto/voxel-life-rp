--!strict
-- Ponto de entrada do cliente: carrega os módulos que o servidor carregou.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CloudText = require(ReplicatedStorage.Shared.Core.CloudText)
local GameInfo = require(ReplicatedStorage.Shared.GameInfo)
local Loader = require(ReplicatedStorage.Shared.Core.Loader)
local ModuleSwitches = require(ReplicatedStorage.Shared.ModuleSwitches)

print(`[{GameInfo.name}] cliente iniciado (v{GameInfo.version})`)

Loader.run({
	side = "Client",
	manifests = ReplicatedStorage:WaitForChild("Modules"),
	runtimes = script.Parent:WaitForChild("Modules"),
	switches = ModuleSwitches,
	textSource = CloudText.new(),
})
