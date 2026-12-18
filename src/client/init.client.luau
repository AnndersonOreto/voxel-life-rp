--!strict
-- Ponto de entrada do cliente. O núcleo de módulos (VOX-4) vai carregar os módulos a partir daqui.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameInfo = require(ReplicatedStorage.Shared.GameInfo)

print(`[{GameInfo.name}] cliente iniciado (v{GameInfo.version})`)
