--!strict
-- Manifesto do módulo Level (VOX-35): nível, XP e ausência (AFK).
--
-- O XP só mostra o progresso: a cada 10 minutos ativos o jogador ganha 1, e 6 viram 1 nível
-- (1 nível por hora ativa). Quem fica 10 minutos sem fazer nada fica ausente: o tempo para de
-- contar, sem expulsar, e volta em qualquer ação. Nível e XP são por cidade e temporada.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local TARGET = { name = "target", type = "player" }

local manifest: Types.Manifest = {
	name = "Level",
	version = "1.0.0",
	-- As horas globais (de todas as cidades) são do Cities.
	dependencies = { "Cities" },

	Config = {
		minutesPerXp = 10,
		xpPerLevel = 6,
		afkMinutes = 10,
		moveStuds = 6,
	},
	ConfigRules = {
		minutesPerXp = { description = "Minutos ativos para ganhar 1 XP", min = 0.05, max = 600 },
		xpPerLevel = { description = "Quantos XP viram 1 nível", min = 1, max = 100, integer = true },
		afkMinutes = {
			description = "Minutos sem fazer nada até o jogador ficar ausente (o tempo para de contar)",
			min = 0.05,
			max = 120,
		},
		moveStuds = {
			description = "Quantos studs o jogador precisa andar ou dirigir para contar como ativo (pular no lugar não conta)",
			min = 1,
			max = 50,
			private = true,
		},
	},

	Permissions = {
		["level.use"] = { description = "level.perm.use", default = "default" },
		["level.edit"] = { description = "level.perm.edit", default = "administrador" },
		["level.playtime"] = { description = "level.perm.playtime" }, -- só o dono
		["level.afk"] = { description = "level.perm.afk", default = "ajudante" },
	},

	Commands = {
		level = {
			description = "level.cmd.level",
			icon = "⬆️",
			permission = "level.use",
			aliases = { "nivel" },
			subcommands = {
				set = {
					description = "level.cmd.set",
					icon = "✏️",
					permission = "level.edit",
					args = {
						TARGET,
						{ name = "value", type = "integer", label = "level.arg.level", min = 0, max = 1000 },
					},
					log = true,
				},
				add = {
					description = "level.cmd.add",
					icon = "➕",
					permission = "level.edit",
					args = {
						TARGET,
						{ name = "value", type = "integer", label = "level.arg.levels", min = -1000, max = 1000 },
					},
					log = true,
				},
			},
		},
		playtime = {
			description = "level.cmd.playtime",
			icon = "⏱️",
			permission = "level.use",
			aliases = { "horas" },
			subcommands = {
				global = {
					description = "level.cmd.playtime.global",
					icon = "🌎",
					permission = "level.playtime",
					subcommands = {
						set = {
							description = "level.cmd.playtime.set",
							icon = "✏️",
							args = {
								TARGET,
								{ name = "hours", type = "number", label = "level.arg.hours", min = 0, max = 100000 },
							},
							log = true,
						},
					},
				},
			},
		},
		afk = {
			description = "level.cmd.afk",
			icon = "💤",
			permission = "level.afk",
			aliases = { "ausente" },
			subcommands = {
				check = { description = "level.cmd.afk.check", icon = "🔍", args = { TARGET } },
			},
		},
	},

	DataSchema = {
		version = 1,
		-- Nesta cidade: seconds = tempo ativo já contado para o próximo XP; playtime = segundos
		-- ativos no total.
		player = { level = 0, xp = 0, seconds = 0, playtime = 0 },
	},

	Remotes = {
		-- Alguém subiu de nível (UserId): o brilho no personagem e, para ele mesmo, o som.
		LeveledUp = { kind = "event", from = "server", args = { "number" } },
		-- O jogador ganhou XP jogando, sem fechar um nível: toca o som para ele.
		GainedXp = { kind = "event", from = "server", args = {} },
	},
}

return manifest
