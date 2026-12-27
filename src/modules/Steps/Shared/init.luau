--!strict
-- Manifesto do módulo Steps (VOX-124): o som de cada passo conforme o piso.
-- Qual piso é qual: Floors. Quando o pé toca o chão: Stride. Os sons: Client/Sounds.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local manifest: Types.Manifest = {
	name = "Steps",
	version = "1.0.0",

	Config = {
		enabled = true,
		walkStuds = 30,
		runStuds = 50,
	},
	ConfigRules = {
		enabled = { description = "Som de passos conforme o piso (desligado, volta o som padrão do Roblox)" },
		walkStuds = { description = "Distância, em studs, em que se ouve alguém andando", min = 0, max = 150 },
		runStuds = { description = "Distância, em studs, em que se ouve alguém correndo", min = 0, max = 150 },
	},

	Permissions = {
		["steps.use"] = { description = "steps.perm.use", default = "default" },
	},

	Commands = {
		steps = {
			description = "steps.cmd.steps",
			icon = "👟",
			permission = "steps.use",
			aliases = { "passos" },
			subcommands = {
				volume = {
					description = "steps.cmd.volume",
					icon = "🔊",
					permission = "steps.use",
					args = { { name = "volume", type = "integer", min = 0, max = 100 } },
				},
			},
		},
	},

	Remotes = {
		Volume = { kind = "event", from = "server", args = { "number" } },
		-- O jogador soltou o controle do volume no celular.
		Save = { kind = "event", from = "client", args = { "integer" }, rateLimit = { limit = 6, per = 3 } },
	},

	DataSchema = {
		version = 1,
		global = { volume = 50 }, -- de 0 a 100; 50 é o normal. Vale em todas as cidades
	},
}

return manifest
