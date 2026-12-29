--!strict
-- Manifesto do módulo Hospital (VOX-51): quem morre fica caído, desmaia e acorda numa maca do
-- Hospital. A conta e o tempo diminuem com um plano de saúde, vendido no balcão.
--
-- Regras do dono (28/12): 5 segundos caído, 2 minutos na maca; VIP -40 s, Médico -30 s, no mínimo 10 s.
-- Dois planos: Padrão ($900, 3 usos, -30 s) e Max (100 de Cash, 5 usos, -60 s). Os dois zeram a conta.
-- O dinheiro da carteira e os itens só se perdem quando ninguém reanima a tempo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Interaction = require(ReplicatedStorage.Shared.Core.Interaction)
local Rules = require(script.Rules)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local TARGET = { name = "target", type = "player" }

local manifest: Types.Manifest = {
	name = "Hospital",
	version = "1.0.0",
	-- a conta e a carteira; os itens; o plano Max; o tempo do VIP e do Médico; o /revive; os presos
	dependencies = { "Eco", "Inventory", "Cash", "Vip", "Jobs", "Staff", "Punish" },

	Config = {
		downSeconds = 5,
		bedSeconds = 120,
		leastSeconds = 10,
		vipSeconds = 40,
		medicoSeconds = 30,
		bill = 300,
		padraoPrice = 900,
		padraoUses = 3,
		padraoSeconds = 30,
		maxPrice = 100,
		maxUses = 5,
		maxSeconds = 60,
	},
	ConfigRules = {
		downSeconds = { description = "Segundos caído na rua antes de ir para o Hospital", min = 1, max = 300 },
		bedSeconds = { description = "Segundos desmaiado na maca, sem nenhum desconto", min = 1, max = 1800 },
		leastSeconds = { description = "O mínimo na maca, com todos os descontos", min = 1, max = 600 },
		vipSeconds = { description = "Segundos a menos na maca para o VIP", min = 0, max = 1800 },
		medicoSeconds = { description = "Segundos a menos na maca para o Médico", min = 0, max = 1800 },
		bill = {
			description = "Conta do hospital de quem não tem plano, por desmaio",
			min = 0,
			max = 10000000,
			integer = true,
		},
		padraoPrice = {
			description = "Preço do plano Padrão, no saldo do banco",
			min = 0,
			max = 10000000,
			integer = true,
		},
		padraoUses = { description = "Quantos desmaios o plano Padrão cobre", min = 1, max = 100, integer = true },
		padraoSeconds = { description = "Segundos a menos na maca com o plano Padrão", min = 0, max = 1800 },
		maxPrice = { description = "Preço do plano Max, em Cash", min = 0, max = 1000000, integer = true },
		maxUses = { description = "Quantos desmaios o plano Max cobre", min = 1, max = 100, integer = true },
		maxSeconds = { description = "Segundos a menos na maca com o plano Max", min = 0, max = 1800 },
	},

	Permissions = {
		["hospital.use"] = { description = "hospital.perm.use", default = "default" },
		["hospital.check"] = { description = "hospital.perm.check", default = "moderador" },
		["hospital.bed"] = { description = "hospital.perm.bed", default = "coordenador" },
		["hospital.plan"] = { description = "hospital.perm.plan", default = "administrador" },
	},

	Commands = {
		hospital = {
			description = "hospital.cmd.bed",
			icon = "🏥",
			permission = "hospital.bed",
			subcommands = {
				release = {
					description = "hospital.cmd.release",
					icon = "🚶",
					permission = "hospital.bed",
					args = { TARGET },
					log = true,
				},
				time = {
					description = "hospital.cmd.time",
					icon = "⏱️",
					permission = "hospital.bed",
					args = {
						TARGET,
						{
							name = "seconds",
							type = "integer",
							label = "hospital.arg.seconds",
							min = -Rules.MOST,
							max = Rules.MOST,
						},
					},
					log = true,
				},
			},
		},
		healthplan = {
			description = "hospital.cmd.plan",
			icon = "🩺",
			permission = "hospital.use",
			aliases = { "plano" },
			subcommands = {
				check = {
					description = "hospital.cmd.check",
					icon = "🔍",
					permission = "hospital.check",
					args = { TARGET },
				},
				give = {
					description = "hospital.cmd.give",
					icon = "🎁",
					permission = "hospital.plan",
					args = {
						TARGET,
						{ name = "plan", type = "choice", label = "hospital.arg.plan", options = Rules.ids() },
					},
					log = true,
				},
				remove = {
					description = "hospital.cmd.remove",
					icon = "🗑️",
					permission = "hospital.plan",
					args = { TARGET },
					log = true,
				},
			},
		},
	},

	Remotes = {
		-- { phase, till, report, bed?, plan, uses }: como o jogador está e o plano dele.
		State = { kind = "event", from = "server" },
		-- Abre a janela dos planos.
		Desk = { kind = "event", from = "server" },
		-- Contrata. O plano e o preço que o jogador viu. Responde { ok, message }.
		Buy = { kind = "function", args = { "string", "integer" }, rateLimit = { limit = 4, per = 4 } },
	},

	DataSchema = {
		version = 1,
		-- O formato está em Rules.Section. Fica salvo: sair do jogo não tira ninguém da maca.
		player = { phase = "", till = 0, at = {}, report = {}, plan = "", uses = 0 },
	},

	Markers = {
		maca = { description = "hospital.marker.maca", building = "maca", fields = {} },
		-- Os quartos do 2º andar: só quando as macas estão ocupadas.
		leito = { description = "hospital.marker.leito", building = "leito", fields = {} },
		balcao = {
			description = "hospital.marker.balcao",
			building = "plano_de_saude",
			fields = Interaction.fields({ estilo = "npc", cor = "comercio" }),
		},
	},
}

return manifest
