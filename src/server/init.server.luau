--!strict
-- Ponto de entrada do servidor: carrega todos os módulos pelo núcleo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local CloudText = require(ReplicatedStorage.Shared.Core.CloudText)
local GameInfo = require(ReplicatedStorage.Shared.GameInfo)
local Loader = require(ReplicatedStorage.Shared.Core.Loader)
local ModuleSwitches = require(ReplicatedStorage.Shared.ModuleSwitches)

local LiveConfig = require(script.LiveConfig)

print(`[{GameInfo.name}] servidor iniciado (v{GameInfo.version})`)

Loader.run({
	side = "Server",
	manifests = ReplicatedStorage.Modules,
	runtimes = ServerScriptService.Modules,
	switches = ModuleSwitches,
	-- Ajustes ao vivo vindos do painel do Roblox (Creator Hub → Configs).
	configSource = LiveConfig.new(),
	-- Textos editados na tabela de localização do Roblox (Creator Hub → Localization).
	textSource = CloudText.new(),
})

-- No Studio, com o atributo RunOnPlay marcado em ServerStorage.Tests, roda os testes a cada Play.
if RunService:IsStudio() then
	local tests = ServerStorage:FindFirstChild("Tests")
	if tests and tests:IsA("ModuleScript") and tests:GetAttribute("RunOnPlay") == true then
		task.defer(function()
			require(tests).run()
		end)
	end
end
