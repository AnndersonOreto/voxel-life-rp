--!strict
-- Ponto de entrada do servidor. O núcleo de módulos (VOX-4) vai carregar os módulos a partir daqui.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameInfo = require(ReplicatedStorage.Shared.GameInfo)

print(`[{GameInfo.name}] servidor iniciado (v{GameInfo.version})`)
