--!strict
-- Manifesto do módulo Inventory (VOX-37): 9 espaços na barra, mais 9 no inventário, mais 9
-- com mochila e mais 9 com VIP. Os itens são por cidade e temporada.
--
-- Regras do dono (26/12): quem morre perde tudo; o que é largado no chão fica 2 minutos e
-- qualquer um pega; não existe "dar item", basta largar com Q.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local TARGET = { name = "target", type = "player" }

local manifest: Types.Manifest = {
	name = "Inventory",
	version = "1.0.0",
	dependencies = { "Level" }, -- mexer no inventário conta como estar ativo

	Config = {
		groundSeconds = 120,
		groundMax = 200,
		pickupStuds = 5.5,
		loseOnDeath = true,
		dropOnDeath = false,
		useSeconds = 1,
		bandageHeal = 25,
		medkitHeal = 100,
		snapshots = 8,
	},
	ConfigRules = {
		groundSeconds = {
			description = "Segundos que um item largado fica no chão antes de sumir",
			min = 5,
			max = 3600,
		},
		groundMax = {
			description = "Máximo de itens no chão da cidade. Passou disso, o mais antigo some",
			min = 10,
			max = 1000,
			integer = true,
		},
		pickupStuds = {
			description = "A quantos studs de um item no chão o jogador pega ele",
			min = 1,
			max = 15,
		},
		loseOnDeath = { description = "Quem morre perde todos os itens" },
		dropOnDeath = {
			description = "Os itens de quem morre caem no chão, para qualquer um pegar, em vez de sumir",
		},
		useSeconds = { description = "Segundos entre um uso de item e outro", min = 0, max = 30 },
		bandageHeal = { description = "Quanto de vida a bandagem recupera", min = 1, max = 200, integer = true },
		medkitHeal = { description = "Quanto de vida o kit médico recupera", min = 1, max = 200, integer = true },
		snapshots = {
			description = "Quantos inventários perdidos ficam guardados por jogador, para o /inv restore",
			min = 0,
			max = 20,
			integer = true,
			private = true,
		},
	},

	Permissions = {
		["inventory.see"] = { description = "inventory.perm.see", default = "moderador" },
		["inventory.give"] = { description = "inventory.perm.give", default = "administrador" },
		["inventory.clear"] = { description = "inventory.perm.clear", default = "administrador" },
		["inventory.restore"] = { description = "inventory.perm.restore", default = "administrador" },
	},

	Commands = {
		invsee = {
			description = "inventory.cmd.invsee",
			icon = "🎒",
			permission = "inventory.see",
			args = { TARGET },
			log = true,
		},
		give = {
			description = "inventory.cmd.give",
			icon = "🎁",
			permission = "inventory.give",
			args = {
				TARGET,
				-- As opções são os ids do registro: Inventory.define põe os novos nesta lista.
				{ name = "item", type = "choice", label = "inventory.arg.item", options = { "agua" } },
				{
					name = "amount",
					type = "integer",
					label = "inventory.arg.amount",
					optional = true,
					min = 1,
					max = 9999,
				},
			},
			log = true,
		},
		clearinv = {
			description = "inventory.cmd.clearinv",
			icon = "🗑️",
			permission = "inventory.clear",
			args = { TARGET },
			log = true,
		},
		inv = {
			description = "inventory.cmd.inv",
			icon = "🎒",
			permission = "inventory.restore",
			subcommands = {
				history = { description = "inventory.cmd.history", icon = "🕘", args = { TARGET } },
				restore = {
					description = "inventory.cmd.restore",
					icon = "♻️",
					args = {
						TARGET,
						{
							name = "number",
							type = "integer",
							label = "inventory.arg.snapshot",
							optional = true,
							min = 1,
							max = 20,
						},
					},
					log = true,
				},
				backpack = {
					description = "inventory.cmd.backpack",
					icon = "🎒",
					aliases = { "mochila" },
					args = { TARGET, { name = "on", type = "boolean", label = "inventory.arg.on" } },
					log = true,
				},
			},
		},
	},

	DataSchema = {
		version = 1,
		-- slots: "1" a "36" = { id, n, data? }. history: inventários perdidos, do mais novo ao
		-- mais antigo = { at, why, slots }.
		player = { slots = {}, backpack = false, history = {} },
	},

	Remotes = {
		-- O cliente entrou: devolve o catálogo de itens e o inventário dele.
		Load = { kind = "function", args = {}, rateLimit = { limit = 5, per = 10 } },
		-- (número do pedido, tipo, de, para, quantidade). Tipos em Rules.apply, mais "use" e
		-- "select". Quantidade 0 = a pilha toda.
		Act = {
			kind = "event",
			from = "client",
			args = { "integer", "string", "integer", "integer", "integer" },
			rateLimit = { limit = 25, per = 1 },
		},
		-- { seq, slots, backpack, vip }
		State = { kind = "event", from = "server", args = { "table" } },
		-- (id, quantidade): pegou do chão ou recebeu
		Got = { kind = "event", from = "server", args = { "string", "integer" } },
		-- (UserId de quem pegou, id, onde estava): para todos verem o item ir até ele
		Taken = { kind = "event", from = "server", args = { "integer", "string", "Vector3" } },
		-- Item novo no catálogo depois da entrada: (id, definição)
		Item = { kind = "event", from = "server", args = { "string", "table" } },
		-- /invsee: (nome, { slots, backpack, vip })
		See = { kind = "event", from = "server", args = { "string", "table" } },
	},
}

return manifest
