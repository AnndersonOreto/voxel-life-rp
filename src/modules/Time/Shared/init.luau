--!strict
-- Manifesto do módulo Time: o relógio da cidade (ciclo de dia e noite), a luz e o céu
-- de cada hora, os postes que acendem à noite e o comando /time.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local manifest: Types.Manifest = {
	name = "Time",
	version = "1.0.0",
	dependencies = {},

	-- Ciclo de 24 min: dia das 5h às 21h em 16 min, noite das 21h às 5h em 8 min.
	Config = {
		dawn = 5,
		dusk = 21,
		dayMinutes = 16,
		nightMinutes = 8,
	},
	ConfigRules = {
		dawn = { description = "Hora em que amanhece (0 a 23)", min = 0, max = 23 },
		dusk = { description = "Hora em que anoitece (1 a 24)", min = 1, max = 24 },
		dayMinutes = { description = "Minutos reais do dia (do amanhecer ao anoitecer)", min = 1, max = 240 },
		nightMinutes = { description = "Minutos reais da noite", min = 1, max = 240 },
	},

	Permissions = {
		["time.view"] = { description = "time.perm.view", default = "default" },
		["time.set"] = { description = "time.perm.set", default = "administrador" },
	},

	Commands = {
		time = {
			description = "time.cmd.time",
			icon = "🕒",
			permission = "time.view",
			aliases = { "hora" },
			subcommands = {
				set = {
					description = "time.cmd.set",
					icon = "⏩",
					permission = "time.set",
					args = { { name = "hour", type = "string", label = "time.arg.hour" } },
					log = true,
				},
				freeze = { description = "time.cmd.freeze", icon = "⏸️", permission = "time.set", log = true },
				unfreeze = { description = "time.cmd.unfreeze", icon = "▶️", permission = "time.set", log = true },
			},
		},
	},

	-- A hora de cada cidade fica salva nela (sobrevive ao restart). offset: segundos somados
	-- ao relógio do servidor; frozen/frozenHour: relógio parado pelo /time freeze.
	DataSchema = {
		version = 1,
		city = { offset = 0, frozen = false, frozenHour = 12 },
	},
}

return manifest
