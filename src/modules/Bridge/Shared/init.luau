--!strict
-- Manifesto do módulo Bridge: a ponte de içamento da ilha do aeroporto (VOX-25). A staff sobe e desce
-- o vão com /bridge up e /bridge down: as cancelas fecham, os sinais piscam e o vão só sobe
-- vazio. Quando os barcos existirem, eles chamam a mesma API (Bridge.raise e Bridge.lower).
-- O modelo vem do gerador de ruas (src/tools/Ruas/Levadica.luau), nos nomes do Layout.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local manifest: Types.Manifest = {
	name = "Bridge",
	version = "1.0.0",
	dependencies = {},

	Config = {
		gateSeconds = 6,
		liftSeconds = 15,
		clearSeconds = 20,
		blinkSeconds = 0.5,
	},
	ConfigRules = {
		gateSeconds = { description = "Segundos para as cancelas fecharem (ou abrirem)", min = 2, max = 30 },
		liftSeconds = { description = "Segundos para o vão subir (ou descer) inteiro", min = 4, max = 120 },
		clearSeconds = {
			description = "Quanto esperar o vão ficar vazio antes de desistir de subir",
			min = 5,
			max = 120,
		},
		blinkSeconds = { description = "Intervalo do pisca-pisca dos sinais", min = 0.2, max = 2 },
	},

	Permissions = {
		["bridge.operate"] = { description = "bridge.perm.operate", default = "moderador" },
	},

	Commands = {
		bridge = {
			description = "bridge.cmd.bridge",
			icon = "🌉",
			permission = "bridge.operate",
			aliases = { "ponte" },
			subcommands = {
				up = { description = "bridge.cmd.up", icon = "⬆️", log = true },
				down = { description = "bridge.cmd.down", icon = "⬇️", log = true },
			},
		},
	},
}

return manifest
