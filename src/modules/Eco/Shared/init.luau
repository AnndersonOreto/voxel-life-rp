--!strict
-- Manifesto do módulo Eco (VOX-40 e VOX-45): o dinheiro do jogador, no banco (seguro) e na carteira
-- (para pagar em mãos), os caixas eletrônicos, o atendimento da agência e as transferências.
--
-- O dinheiro é por cidade e temporada. Nenhum outro módulo mexe nos valores: todos usam a API
-- do servidor (Eco.add, Eco.take e Eco.move), que confere e anota cada movimentação.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Interaction = require(ReplicatedStorage.Shared.Core.Interaction)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local TARGET = { name = "target", type = "player" }
local AMOUNT = { name = "amount", type = "integer", label = "eco.arg.amount", min = 1 }

local manifest: Types.Manifest = {
	name = "Eco",
	version = "1.1.0",
	dependencies = {},

	Config = {
		startingBank = 500,
		deathLoss = 50,
		reach = 14,
		transferLimit = 1500,
		handReach = 12,
		handLimit = false,
	},
	ConfigRules = {
		startingBank = {
			description = "Dinheiro no banco de quem entra na cidade pela primeira vez na temporada",
			min = 0,
			max = 1000000,
			integer = true,
		},
		deathLoss = { description = "Quanto da carteira se perde ao morrer, em %", min = 0, max = 100 },
		reach = {
			description = "Até quantos studs de um caixa dá para sacar e depositar",
			min = 5,
			max = 60,
		},
		transferLimit = {
			description = "Quanto cada jogador pode transferir com /pay por hora",
			min = 0,
			max = 1000000000,
			integer = true,
		},
		handReach = { description = "Até quantos studs dá para pagar em mãos", min = 3, max = 60 },
		handLimit = { description = "O pagamento em mãos também conta no limite por hora" },
	},

	Permissions = {
		["eco.use"] = { description = "eco.perm.use", default = "default" },
		["eco.history"] = { description = "eco.perm.history", default = "coordenador" },
		["eco.top"] = { description = "eco.perm.top", default = "administrador" },
	},

	Commands = {
		balance = {
			description = "eco.cmd.balance",
			icon = "💰",
			permission = "eco.use",
			aliases = { "saldo" },
		},
		withdraw = {
			description = "eco.cmd.withdraw",
			icon = "💵",
			permission = "eco.use",
			aliases = { "sacar" },
			args = { AMOUNT },
		},
		deposit = {
			description = "eco.cmd.deposit",
			icon = "🏦",
			permission = "eco.use",
			aliases = { "depositar" },
			args = { AMOUNT },
		},
		pay = {
			description = "eco.cmd.pay",
			icon = "💸",
			permission = "eco.use",
			aliases = { "pagar", "transferir" },
			args = { TARGET, AMOUNT },
			log = true,
		},
		hand = {
			description = "eco.cmd.hand",
			icon = "🤝",
			permission = "eco.use",
			aliases = { "entregar" },
			args = { TARGET, AMOUNT },
			log = true,
		},
		eco = {
			description = "eco.cmd.eco",
			icon = "💰",
			permission = "eco.top",
			subcommands = {
				top = { description = "eco.cmd.top", icon = "🏆" },
				history = {
					description = "eco.cmd.history",
					icon = "🧾",
					permission = "eco.history",
					args = { TARGET },
				},
			},
		},
	},

	-- Os pontos já nascem com os prédios.
	Markers = {
		caixa_eletronico = {
			description = "eco.marker.atm",
			building = "atm",
			fields = Interaction.fields({ estilo = "botao", cor = "comercio" }),
		},
		atendente = {
			description = "eco.marker.teller",
			building = "caixa",
			fields = Interaction.fields({ estilo = "npc", cor = "comercio" }),
		},
	},

	DataSchema = {
		version = 1,
		-- started: já recebeu o dinheiro inicial. history: a mais nova primeiro (Rules.Entry).
		-- sent: o que transferiu na última hora (Rules.Sent).
		player = { started = false, bank = 0, wallet = 0, history = {}, sent = {} },
		-- Os mais ricos da cidade, também quem está fora: { { id, name, total } }.
		city = { top = {} },
	},

	Remotes = {
		-- O dinheiro mudou: { bank, wallet, history }.
		State = { kind = "event", from = "server", args = { "table" } },
		-- Usou um caixa: o tipo do ponto.
		Open = { kind = "event", from = "server", args = { "string" } },
		-- "withdraw" ou "deposit" e o valor (0 = tudo). Responde { ok, message }.
		Move = { kind = "function", args = { "string", "integer" }, rateLimit = { limit = 8, per = 4 } },
	},
}

return manifest
