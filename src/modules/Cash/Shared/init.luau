--!strict
-- Manifesto do módulo Cash (VOX-42): a moeda comprada com Robux e a loja dela.
--
-- O Cash fica no perfil global: vale em todas as cidades e não zera na temporada. Não existe
-- comando nem API que passe Cash de um jogador para outro, nem que o troque por dinheiro.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(script.Rules)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local TARGET = { name = "target", type = "player" }
local AMOUNT = { name = "amount", type = "integer", label = "cash.arg.amount", min = 1, max = 1000000 }
local REASON = { name = "reason", type = "text", label = "cash.arg.reason", optional = true }
local ITEM = { name = "item", type = "choice", label = "cash.arg.item", options = Rules.ids() }

local manifest: Types.Manifest = {
	name = "Cash",
	version = "1.0.0",
	-- Os itens da loja vão para o inventário; a stamina do energético e a cura do kit são da Vitals.
	dependencies = { "Inventory", "Vitals" },

	Config = {
		energeticoPrice = 25,
		energeticoMinutes = 15,
		energeticoMaxMinutes = 60,
		energeticoTimes = 2,
		energeticoSeconds = 2,
		kitPrice = 30,
		kitWaitMinutes = 10,
	},
	ConfigRules = {
		energeticoPrice = { description = "Preço do Energético, em Cash", min = 1, max = 100000, integer = true },
		energeticoMinutes = { description = "Minutos de jogo que um Energético dura", min = 1, max = 1440 },
		energeticoSeconds = { description = "Segundos para tomar um Energético", min = 0, max = 10 },
		energeticoMaxMinutes = {
			description = "Até quantos minutos dá para juntar tomando vários Energéticos",
			min = 1,
			max = 1440,
		},
		energeticoTimes = {
			description = "Quantas vezes mais rápido a stamina recupera com o Energético",
			min = 1,
			max = 10,
		},
		kitPrice = { description = "Preço do Kit médico premium, em Cash", min = 1, max = 100000, integer = true },
		kitWaitMinutes = {
			description = "Minutos de espera entre um Kit médico premium e outro",
			min = 0,
			max = 1440,
		},
	},

	Permissions = {
		["cash.use"] = { description = "cash.perm.use", default = "default" },
		["cash.edit"] = { description = "cash.perm.edit", default = "administrador" },
		["cash.shop"] = { description = "cash.perm.shop" }, -- só o dono
	},

	Commands = {
		store = {
			description = "cash.cmd.store",
			icon = "🛒",
			permission = "cash.use",
			aliases = { "loja" },
		},
		cash = {
			description = "cash.cmd.cash",
			icon = "🪙",
			permission = "cash.use",
			subcommands = {
				give = {
					description = "cash.cmd.give",
					icon = "➕",
					permission = "cash.edit",
					args = { TARGET, AMOUNT, REASON },
					log = true,
				},
				take = {
					description = "cash.cmd.take",
					icon = "➖",
					permission = "cash.edit",
					args = { TARGET, AMOUNT, REASON },
					log = true,
				},
				history = {
					description = "cash.cmd.history",
					icon = "🧾",
					permission = "cash.edit",
					args = { TARGET },
				},
			},
		},
		cashshop = {
			description = "cash.cmd.shop",
			icon = "🛒",
			permission = "cash.shop",
			subcommands = {
				item = {
					description = "cash.cmd.shop",
					permission = "cash.shop",
					subcommands = {
						enable = {
							description = "cash.cmd.enable",
							icon = "✅",
							permission = "cash.shop",
							args = { ITEM },
							log = true,
						},
						disable = {
							description = "cash.cmd.disable",
							icon = "⛔",
							permission = "cash.shop",
							args = { ITEM },
							log = true,
						},
					},
				},
			},
		},
	},

	DataSchema = {
		version = 1,
		-- O formato está em Rules.Section.
		global = { cash = 0, history = {}, effects = {}, used = {} },
	},

	Remotes = {
		-- { cash, effects = { item -> segundos }, off = { item -> true } }
		State = { kind = "event", from = "server", args = { "table" } },
		-- /store
		Open = { kind = "event", from = "server" },
		-- O id do item e o preço que o jogador viu. Responde { ok, message }.
		Buy = { kind = "function", args = { "string", "integer" }, rateLimit = { limit = 6, per = 6 } },
	},
}

return manifest
