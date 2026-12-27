--!strict
-- Manifesto do módulo Salary (VOX-41): o dinheiro que cai no banco a cada nível ganho jogando
-- (1 nível por hora ativa).
--
-- Hoje paga só o salário extra do VIP; o valor fica na config do Vip (`salary`), que também o
-- mostra na janela do /vip. O salário das profissões entra aqui com a Agência de Empregos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local manifest: Types.Manifest = {
	name = "Salary",
	version = "1.0.0",
	dependencies = { "Eco", "Level", "Vip" },
}

return manifest
