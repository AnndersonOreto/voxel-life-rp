--!strict
-- Manifesto do módulo Elevator: os elevadores dos prédios (VOX-29; o primeiro é o da
-- Prefeitura). O jogador chama pelo botão de fora e escolhe o andar no painel da cabine.
-- A staff desliga e liga todos com /elevator off e /elevator on. O modelo vem do gerador
-- (src/tools/Predios/Elevador.luau), nos nomes do Layout.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local manifest: Types.Manifest = {
	name = "Elevator",
	version = "1.0.0",
	dependencies = {},

	Config = {
		doorSeconds = 1,
		openSeconds = 5,
		floorSeconds = 1.2,
		reach = 10,
	},
	ConfigRules = {
		doorSeconds = { description = "Segundos para a porta abrir (ou fechar)", min = 0.3, max = 5 },
		openSeconds = { description = "Segundos com a porta aberta em cada parada", min = 2, max = 30 },
		floorSeconds = { description = "Segundos de viagem por andar", min = 0.3, max = 10 },
		reach = { description = "Distância máxima para apertar um botão, em studs", min = 4, max = 20 },
	},

	Permissions = {
		["elevator.operate"] = { description = "elevator.perm.operate", default = "moderador" },
	},

	Commands = {
		elevator = {
			description = "elevator.cmd.elevator",
			icon = "🛗",
			permission = "elevator.operate",
			aliases = { "elevador" },
			subcommands = {
				on = { description = "elevator.cmd.on", icon = "✅", log = true },
				off = { description = "elevator.cmd.off", icon = "⛔", log = true },
			},
		},
	},
}

return manifest
