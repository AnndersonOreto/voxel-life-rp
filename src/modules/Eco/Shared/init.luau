--!strict
-- Manifesto do módulo Eco (VOX-40): o dinheiro do jogador, no banco (seguro) e na carteira
-- (para pagar em mãos), os caixas eletrônicos e o atendimento da agência.
--
-- O dinheiro é por cidade e temporada. Nenhum outro módulo mexe nos valores: todos usam a API
-- do servidor (Eco.add, Eco.take e Eco.move), que confere e anota cada movimentação.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Interaction = require(ReplicatedStorage.Shared.Core.Interaction)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local AMOUNT = { name = "amount", type = "integer", label = "eco.arg.amount", min = 1 }

local manifest: Types.Manifest = {
	name = "Eco",
	version = "1.0.0",
	dependencies = {},

	Config = {
		startingBank = 500,
		deathLoss = 50,
		reach = 14,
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
	},

	Permissions = {
		["eco.use"] = { description = "eco.perm.use", default = "default" },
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
		eco = {
			description = "eco.cmd.eco",
			icon = "💰",
			permission = "eco.top",
			subcommands = {
				top = { description = "eco.cmd.top", icon = "🏆" },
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
		player = { started = false, bank = 0, wallet = 0, history = {} },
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
