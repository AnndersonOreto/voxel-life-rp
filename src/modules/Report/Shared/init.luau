--!strict
-- Manifesto do módulo Report: denúncias de jogadores, com provas e uma fila para a staff.
--
--   Jogador  /report <jogador> <motivo>  e  /myreports (as próprias e o resultado)
--   Staff    /reports (fila), /reports view|claim|close <id>
--
-- A denúncia leva junto, automaticamente: as últimas mensagens de chat de quem denunciou e
-- do denunciado (já filtradas pelo Roblox), a posição dos dois e quem estava perto. A staff
-- de todas as cidades é avisada na hora, e quem denunciou recebe o resultado com a nota.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local ID = { name = "id", type = "integer", min = 1, label = "report.arg.id" }

local manifest: Types.Manifest = {
	name = "Report",
	version = "1.0.0",
	Places = { "lobby", "city" },

	Config = {
		cooldownSeconds = 60,
		maxOpen = 3,
		sameTargetSeconds = 600,
		chatMessages = 20,
		chatSeconds = 300,
		nearbyStuds = 50,
		retentionDays = 90,
		listSize = 15,
	},

	ConfigRules = {
		cooldownSeconds = {
			description = "Tempo mínimo entre duas denúncias do mesmo jogador (segundos)",
			min = 10,
			max = 3600,
			integer = true,
		},
		maxOpen = {
			description = "Quantas denúncias abertas um jogador pode ter ao mesmo tempo",
			min = 1,
			max = 20,
			integer = true,
		},
		sameTargetSeconds = {
			description = "Tempo para denunciar de novo a mesma pessoa (segundos)",
			min = 0,
			max = 86400,
			integer = true,
		},
		chatMessages = {
			description = "Quantas mensagens de chat de cada um vão como prova",
			min = 0,
			max = 50,
			integer = true,
			private = true,
		},
		chatSeconds = {
			description = "De até quantos segundos atrás vêm as mensagens da prova",
			min = 30,
			max = 1800,
			integer = true,
			private = true,
		},
		nearbyStuds = {
			description = "Distância (studs) para listar quem estava perto",
			min = 0,
			max = 500,
			private = true,
		},
		retentionDays = {
			description = "Por quantos dias as denúncias fechadas ficam guardadas",
			min = 7,
			max = 365,
			integer = true,
			private = true,
		},
		listSize = {
			description = "Quantas denúncias o /reports mostra de uma vez",
			min = 5,
			max = 50,
			integer = true,
			private = true,
		},
	},

	Permissions = {
		["report.use"] = { description = "report.perm.use", default = "default" },
		["report.view"] = { description = "report.perm.view", default = "ajudante" },
		["report.handle"] = { description = "report.perm.handle", default = "ajudante" },
	},

	Commands = {
		report = {
			description = "report.cmd.report",
			icon = "🚩",
			permission = "report.use",
			aliases = { "denunciar" },
			args = {
				{ name = "target", type = "player" },
				{ name = "reason", type = "text", label = "report.arg.reason" },
			},
		},
		myreports = {
			description = "report.cmd.myreports",
			icon = "📨",
			permission = "report.use",
			aliases = { "minhasdenuncias" },
		},
		reports = {
			description = "report.cmd.reports",
			icon = "📋",
			permission = "report.view",
			aliases = { "denuncias" },
			subcommands = {
				view = {
					description = "report.cmd.view",
					icon = "🔍",
					permission = "report.view",
					args = { ID },
				},
				claim = {
					description = "report.cmd.claim",
					icon = "✋",
					permission = "report.handle",
					args = { ID },
					log = true,
				},
				close = {
					description = "report.cmd.close",
					icon = "✅",
					permission = "report.handle",
					args = { ID, { name = "note", type = "text", optional = true, label = "report.arg.note" } },
					log = true,
				},
			},
		},
	},

	-- Perfil global de quem denuncia: o último envio (o limite vale em todas as cidades) e as
	-- últimas denúncias dele, com o resultado quando a staff fecha.
	DataSchema = {
		version = 1,
		global = {
			lastReportAt = 0,
			mine = {}, -- { { id, target, at, status ("open" | "closed"), note } }, as 10 últimas
		},
	},
}

return manifest
