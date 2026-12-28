--!strict
-- Manifesto do módulo Jobs (VOX-47): o motor de profissões. Guarda a profissão de cada um, a
-- experiência e o cargo nela, abre as vagas nos expositores da Agência de Empregos e diz quem pode
-- pegar cada uma. O salário é pago pelo módulo Salary.
--
-- Cada profissão é um módulo que depende deste e chama Jobs.define no init. Sem isso ela aparece
-- como "Em breve". Desempregado e Aposentado não têm atividade: já vêm prontas aqui.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(script.Catalog)
local Interaction = require(ReplicatedStorage.Shared.Core.Interaction)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local TARGET = { name = "target", type = "player" }
local JOB = { name = "job", type = "choice", options = Catalog.IDS, label = "jobs.arg.job" }
local RANK = { name = "rank", type = "string", label = "jobs.arg.rank" }

local Config: { [string]: any } = {
	cooldownMinutes = 10,
	reach = 16,
}
local ConfigRules: { [string]: Types.ConfigRule } = {
	cooldownMinutes = {
		description = "Minutos de espera entre pegar uma profissão e pegar outra (sair pode sempre)",
		min = 0,
		max = 1440,
	},
	reach = { description = "Até quantos studs do expositor dá para pegar a vaga", min = 5, max = 60 },
}
for _, job in Catalog.LIST do
	local salary, level = Catalog.configKey("salary", job.id), Catalog.configKey("level", job.id)
	Config[salary], Config[level] = job.salary, job.level
	ConfigRules[salary] = {
		description = `Salário por hora ativa, profissão: {job.id}`,
		min = 0,
		max = 1000000,
		integer = true,
	}
	ConfigRules[level] = {
		description = `Nível exigido, profissão: {job.id}`,
		min = 0,
		max = 1000,
		integer = true,
	}
end

local manifest: Types.Manifest = {
	name = "Jobs",
	version = "1.0.0",
	dependencies = { "Chat", "Level", "Vip" },

	Config = Config,
	ConfigRules = ConfigRules,

	Permissions = {
		["jobs.use"] = { description = "jobs.perm.use", default = "default" },
		["jobs.list"] = { description = "jobs.perm.list", default = "ajudante" },
		["jobs.edit"] = { description = "jobs.perm.edit", default = "administrador" },
		["jobs.ban"] = { description = "jobs.perm.ban", default = "moderador" },
	},

	Commands = {
		job = {
			description = "jobs.cmd.job",
			icon = "💼",
			permission = "jobs.use",
			aliases = { "profissao" },
			subcommands = {
				quit = { description = "jobs.cmd.quit", icon = "🚪" },
				list = { description = "jobs.cmd.list", icon = "📋", permission = "jobs.list" },
				set = {
					description = "jobs.cmd.set",
					icon = "✏️",
					permission = "jobs.edit",
					args = { TARGET, JOB, { name = "rank", type = "string", label = "jobs.arg.rank", optional = true } },
					log = true,
				},
				remove = {
					description = "jobs.cmd.remove",
					icon = "➖",
					permission = "jobs.edit",
					args = { TARGET },
					log = true,
				},
				xp = {
					description = "jobs.cmd.xp",
					icon = "⭐",
					permission = "jobs.edit",
					subcommands = {
						set = {
							description = "jobs.cmd.xp.set",
							icon = "✏️",
							args = {
								TARGET,
								{ name = "value", type = "integer", label = "jobs.arg.xp", min = 0, max = 1e9 },
							},
							log = true,
						},
						add = {
							description = "jobs.cmd.xp.add",
							icon = "➕",
							args = {
								TARGET,
								{ name = "value", type = "integer", label = "jobs.arg.xp", min = -1e9, max = 1e9 },
							},
							log = true,
						},
					},
				},
				rank = {
					description = "jobs.cmd.rank",
					icon = "🎖️",
					permission = "jobs.edit",
					subcommands = {
						set = {
							description = "jobs.cmd.rank.set",
							icon = "✏️",
							args = { TARGET, RANK },
							log = true,
						},
					},
				},
				cooldown = {
					description = "jobs.cmd.cooldown",
					icon = "⏳",
					permission = "jobs.edit",
					subcommands = {
						reset = {
							description = "jobs.cmd.cooldown.reset",
							icon = "♻️",
							args = { TARGET },
							log = true,
						},
					},
				},
				ban = {
					description = "jobs.cmd.ban",
					icon = "⛔",
					permission = "jobs.ban",
					args = { TARGET, JOB, { name = "duration", type = "duration", min = 60 } },
					log = true,
				},
				unban = {
					description = "jobs.cmd.unban",
					icon = "✅",
					permission = "jobs.ban",
					args = { TARGET, JOB },
					log = true,
				},
			},
		},
	},

	-- Os pontos já nascem com os expositores da Agência.
	Markers = {
		vaga = {
			description = "jobs.marker.vaga",
			building = "vagas",
			fields = Interaction.fields({ estilo = "botao", cor = "trabalho" }, {
				profissao = { type = "string", default = "", max = 40 },
			}),
		},
	},

	DataSchema = {
		version = 1,
		-- takenAt: quando pegou a última profissão (para a espera). xp e rank: por profissão, e
		-- continuam guardados quando ele troca. bans: profissão -> até quando está proibido.
		player = { job = "desempregado", takenAt = 0, xp = {}, rank = {}, bans = {} },
	},

	Remotes = {
		-- Tudo que a janela mostra do jogador: { job, takenAt, bans, open, xp, rank }.
		State = { kind = "event", from = "server", args = { "table" } },
		-- Usou o ponto de um expositor: a profissão dele.
		Open = { kind = "event", from = "server", args = { "string" } },
		-- Pegar a vaga (ou pedir demissão, com "desempregado"). Responde { ok, message }.
		Take = { kind = "function", args = { "string" }, rateLimit = { limit = 4, per = 4 } },
	},
}

return manifest
