--!strict
-- Manifesto do módulo Gym (VOX-50): a Academia. Treinos de força aumentam a vida máxima, e os de
-- stamina, a stamina máxima. As regras são do dono (28/12) e estão em Rules.
--
-- Os aparelhos não fazem parte do prédio: nascem nos pontos "aparelho". Assim a staff cria, move e
-- troca um aparelho dentro do jogo, com /pontos edit e /pontos set.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Interaction = require(ReplicatedStorage.Shared.Core.Interaction)
local Rules = require(script.Rules)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local TARGET = { name = "target", type = "player" }

local manifest: Types.Manifest = {
	name = "Gym",
	version = "1.0.0",
	-- a mensalidade; o bônus, a fome, a sede e o descanso; o Energético à venda na recepção
	dependencies = { "Eco", "Vitals", "Cash" },

	Config = {
		repSeconds = 10,
		strengthDecay = 30,
		cardioSeconds = 25,
		cardioFloor = 25,
		cardioShare = 70,
		cardioDecay = 25,
		restMinutes = 10,
		loseMinutes = 20,
		price = 500,
		passDays = 7,
	},
	ConfigRules = {
		repSeconds = { description = "Segundos para subir o peso em cada repetição", min = 2, max = 60 },
		strengthDecay = {
			description = "Quanto a barra da força desce por segundo, em %",
			min = 0,
			max = 100,
		},
		cardioSeconds = { description = "Duração do treino de stamina, em segundos", min = 5, max = 300 },
		cardioFloor = {
			description = "A partir de quanto a barra da stamina conta, em %",
			min = 1,
			max = 95,
		},
		cardioShare = {
			description = "Quanto do treino de stamina precisa ficar com a barra boa, em %",
			min = 1,
			max = 100,
		},
		cardioDecay = {
			description = "Quanto a barra da stamina desce por segundo, em %",
			min = 1,
			max = 100,
		},
		restMinutes = { description = "Minutos de descanso depois de um treino completo", min = 0, max = 240 },
		loseMinutes = {
			description = "Minutos de jogo sem treinar para perder 1 treino (0: não perde). O /gym loss vale mais que este valor",
			min = 0,
			max = Rules.MAX_LOSE_MINUTES,
		},
		price = { description = "Preço da mensalidade", min = 0, max = 10000000, integer = true },
		passDays = { description = "Dias reais que a mensalidade vale", min = 1, max = 365 },
	},

	Permissions = {
		["gym.use"] = { description = "gym.perm.use", default = "default" },
		["gym.check"] = { description = "gym.perm.check", default = "moderador" },
		["gym.edit"] = { description = "gym.perm.edit", default = "administrador" },
	},

	Commands = {
		gym = {
			description = "gym.cmd.gym",
			icon = "🏋️",
			permission = "gym.use",
			aliases = { "academia" },
			subcommands = {
				check = {
					description = "gym.cmd.check",
					icon = "🔍",
					permission = "gym.check",
					args = { TARGET },
				},
				set = {
					description = "gym.cmd.set",
					icon = "💪",
					permission = "gym.edit",
					args = {
						TARGET,
						{ name = "kind", type = "choice", label = "gym.arg.kind", options = Rules.OPTIONS },
						{ name = "level", type = "integer", label = "gym.arg.level", min = 0, max = Rules.LEVELS },
					},
					log = true,
				},
				pass = {
					description = "gym.cmd.pass",
					icon = "🎫",
					permission = "gym.edit",
					args = {
						TARGET,
						{ name = "days", type = "integer", label = "gym.arg.days", min = 0, max = 365 },
					},
					log = true,
				},
				loss = {
					description = "gym.cmd.loss",
					icon = "⏳",
					permission = "gym.edit",
					args = {
						{
							name = "minutes",
							type = "integer",
							label = "gym.arg.minutes",
							min = 0,
							max = Rules.MAX_LOSE_MINUTES,
							optional = true,
						},
					},
					log = true,
				},
			},
		},
	},

	Remotes = {
		Leave = { kind = "event", from = "client", args = {} },
		-- Abre a janela da mensalidade.
		Desk = { kind = "event", from = "server" },
		-- Assina. O preço que o jogador viu. Responde { ok, message }.
		Subscribe = { kind = "function", args = { "integer" }, rateLimit = { limit = 4, per = 4 } },
	},

	DataSchema = {
		version = 1,
		-- O formato está em Rules.Section.
		player = {
			vida = 0,
			vidaLevel = 0,
			vidaIdle = 0,
			stamina = 0,
			staminaLevel = 0,
			staminaIdle = 0,
			passUntil = 0,
		},
	},

	Markers = {
		aparelho = {
			description = "gym.marker.machine",
			building = "aparelho_da_academia",
			fields = Interaction.fields({ estilo = "botao", cor = "comercio" }, {
				aparelho = { type = "choice", options = Rules.MACHINE_IDS, default = "supino" },
			}),
		},
		mensalidade = {
			description = "gym.marker.pass",
			building = "mensalidade_da_academia",
			fields = Interaction.fields({ estilo = "npc", cor = "comercio" }),
		},
	},
}

return manifest
