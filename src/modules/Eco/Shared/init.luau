--!strict
-- Manifesto do módulo Eco (VOX-40, VOX-45 e VOX-46): o dinheiro do jogador, no banco (seguro) e na
-- carteira (para pagar em mãos), os caixas eletrônicos, o atendimento da agência, as transferências,
-- os comandos da staff e o Tesouro da cidade.
--
-- O dinheiro é por cidade e temporada. Nenhum outro módulo mexe nos valores: todos usam a API
-- do servidor (Eco.add, Eco.take e Eco.move), que confere e anota cada movimentação.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Interaction = require(ReplicatedStorage.Shared.Core.Interaction)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local TARGET = { name = "target", type = "player" }
local AMOUNT = { name = "amount", type = "integer", label = "eco.arg.amount", min = 1 }
-- Da staff: a conta (sem ela, o banco) e o motivo, que são opcionais.
local STAFF_AMOUNT = { name = "amount", type = "integer", label = "eco.arg.amount", min = 1, max = 1e12 }
local ACCOUNT = { name = "account", type = "choice", options = { "banco", "carteira" }, optional = true }
local REASON = { name = "reason", type = "text", label = "eco.arg.reason", optional = true }

local manifest: Types.Manifest = {
	name = "Eco",
	version = "1.2.0",
	dependencies = { "Cities" },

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
		["eco.edit"] = { description = "eco.perm.edit", default = "administrador" },
		["eco.freeze"] = { description = "eco.perm.freeze", default = "administrador" },
		-- Sem default: só o dono.
		["eco.reset"] = { description = "eco.perm.reset" },
		["eco.treasury"] = { description = "eco.perm.treasury" },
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
				top = { description = "eco.cmd.top", icon = "🏆", city = true },
				give = {
					description = "eco.cmd.give",
					icon = "➕",
					permission = "eco.edit",
					args = { TARGET, STAFF_AMOUNT, ACCOUNT, REASON },
					city = true,
					log = true,
				},
				take = {
					description = "eco.cmd.take",
					icon = "➖",
					permission = "eco.edit",
					args = { TARGET, STAFF_AMOUNT, ACCOUNT, REASON },
					city = true,
					log = true,
				},
				set = {
					description = "eco.cmd.set",
					icon = "✏️",
					permission = "eco.edit",
					args = {
						TARGET,
						{ name = "amount", type = "integer", label = "eco.arg.amount", min = 0, max = 1e12 },
						ACCOUNT,
						REASON,
					},
					city = true,
					log = true,
				},
				reset = {
					description = "eco.cmd.reset",
					icon = "♻️",
					permission = "eco.reset",
					args = {
						TARGET,
						{ name = "confirm", type = "choice", options = { "confirm" }, optional = true },
						REASON,
					},
					city = true,
					log = true,
				},
				freeze = {
					description = "eco.cmd.freeze",
					icon = "🧊",
					permission = "eco.freeze",
					args = { TARGET, REASON },
					city = true,
					log = true,
				},
				unfreeze = {
					description = "eco.cmd.unfreeze",
					icon = "🔥",
					permission = "eco.freeze",
					args = { TARGET, REASON },
					city = true,
					log = true,
				},
				history = {
					description = "eco.cmd.history",
					icon = "🧾",
					permission = "eco.history",
					args = { TARGET },
					city = true,
				},
			},
		},
		treasury = {
			description = "eco.cmd.treasury",
			icon = "🏛️",
			permission = "eco.use",
			aliases = { "tesouro" },
			city = true,
			subcommands = {
				withdraw = {
					description = "eco.cmd.treasury.withdraw",
					icon = "➖",
					permission = "eco.treasury",
					args = { STAFF_AMOUNT, TARGET, REASON },
					log = true,
				},
				deposit = {
					description = "eco.cmd.treasury.deposit",
					icon = "➕",
					permission = "eco.treasury",
					args = { STAFF_AMOUNT, REASON },
					log = true,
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
		painel_tesouro = {
			description = "eco.marker.treasury",
			building = "painel_tesouro",
			fields = Interaction.fields({ estilo = "botao", cor = "governo" }),
		},
		tesouro = {
			description = "eco.marker.treasurer",
			building = "tesouro",
			fields = Interaction.fields({ estilo = "npc", cor = "governo" }),
		},
	},

	DataSchema = {
		version = 1,
		-- started: já recebeu o dinheiro inicial. history: a mais nova primeiro (Rules.Entry).
		-- sent: o que transferiu na última hora (Rules.Sent). frozen: a staff congelou a conta.
		player = { started = false, bank = 0, wallet = 0, history = {}, sent = {}, frozen = false },
		-- Os mais ricos da cidade, também quem está fora: { { id, name, total } }.
		-- treasury: o Tesouro, a soma dos impostos.
		city = { top = {}, treasury = 0 },
	},

	Remotes = {
		-- O dinheiro mudou: { bank, wallet, history }.
		State = { kind = "event", from = "server", args = { "table" } },
		-- Usou um caixa: o tipo do ponto.
		Open = { kind = "event", from = "server", args = { "string" } },
		-- App do banco. Find: o nome digitado vira { userId, name } ou { message }. Pay: transfere para
		-- este ID este valor, com as regras do /pay, e responde { ok, message }.
		Find = { kind = "function", args = { "string" }, rateLimit = { limit = 6, per = 10 } },
		Pay = { kind = "function", args = { "integer", "integer" }, rateLimit = { limit = 4, per = 4 } },
		-- Os caixas eletrônicos do mapa, para o app do banco: { { place, position } }.
		Machines = { kind = "function", args = {}, rateLimit = { limit = 4, per = 10 } },
		-- "withdraw" ou "deposit" e o valor (0 = tudo). Responde { ok, message }.
		Move = { kind = "function", args = { "string", "integer" }, rateLimit = { limit = 8, per = 4 } },
	},
}

return manifest
