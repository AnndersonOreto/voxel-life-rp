--!strict
-- Manifesto do módulo Sprint (VOX-122): correr gastando stamina. A conta roda na simulação
-- (Simulation) e a stamina é do Vitals.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local manifest: Types.Manifest = {
	name = "Sprint",
	version = "1.0.0",
	dependencies = { "Vitals" }, -- a stamina

	Config = {
		boost = 60,
		runSeconds = 20,
		minimum = 15,
	},
	ConfigRules = {
		-- Acima disso o anti-trapaça sinalizaria quem para de correr entre duas amostras.
		boost = { description = "Quanto correr é mais rápido que andar, em %", min = 10, max = 90 },
		runSeconds = { description = "Segundos de corrida com 100 de stamina", min = 1, max = 600 },
		minimum = {
			description = "Stamina para voltar a correr depois que ela acaba",
			min = 1,
			max = 100,
		},
	},

	Permissions = {
		["sprint.use"] = { description = "sprint.perm.use", default = "default" },
	},

	Commands = {
		sprint = {
			description = "sprint.cmd.sprint",
			icon = "🏃",
			permission = "sprint.use",
			aliases = { "corrida" },
			subcommands = {
				camera = {
					description = "sprint.cmd.camera",
					icon = "🎥",
					permission = "sprint.use",
				},
			},
		},
	},

	Remotes = {
		Camera = { kind = "event", from = "server", args = { "boolean" } },
	},

	DataSchema = {
		version = 1,
		player = { camera = true }, -- a câmera abre um pouco ao correr
	},
}

return manifest
