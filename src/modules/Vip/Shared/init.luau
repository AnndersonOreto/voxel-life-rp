--!strict
-- Manifesto do módulo Vip (VOX-41): o VIP de 30 dias, comprado com Robux ou dado pela staff.
--
-- O VIP é o grupo `vip` das permissões, com data para acabar: vale em todas as cidades, e cada
-- módulo decide o que ele dá pelo grupo ou por uma permissão com default "vip" (a fila e a cidade
-- VIP no Cities, a linha a mais no Inventory, a etiqueta no Chat e no Tags, o salário extra no Salary).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local TARGET = { name = "target", type = "player" }
local MAX_DAYS = 3650

local manifest: Types.Manifest = {
	name = "Vip",
	version = "1.0.0",
	Places = { "lobby", "city" },

	Config = {
		days = 30,
		warnDays = 3,
		salary = 2000,
	},
	ConfigRules = {
		days = { description = "Quantos dias uma compra de VIP soma", min = 1, max = 365, integer = true },
		warnDays = {
			description = "Quantos dias antes de acabar o jogador recebe o aviso (0 = sem aviso)",
			min = 0,
			max = 30,
			integer = true,
		},
		salary = {
			description = "Salário extra do VIP, no banco, a cada nível ganho jogando (1 hora ativa)",
			min = 1,
			max = 1000000,
			integer = true,
		},
	},

	Permissions = {
		["vip.use"] = { description = "vip.perm.use", default = "default" },
		["vip.edit"] = { description = "vip.perm.edit", default = "administrador" },
	},

	Commands = {
		vip = {
			description = "vip.cmd.vip",
			icon = "⭐",
			permission = "vip.use",
			subcommands = {
				give = {
					description = "vip.cmd.give",
					icon = "➕",
					permission = "vip.edit",
					args = {
						TARGET,
						{ name = "days", type = "integer", label = "vip.arg.days", min = 1, max = MAX_DAYS },
					},
					log = true,
				},
				take = {
					description = "vip.cmd.take",
					icon = "➖",
					permission = "vip.edit",
					args = {
						TARGET,
						{
							name = "days",
							type = "integer",
							label = "vip.arg.days",
							min = 1,
							max = MAX_DAYS,
							optional = true,
						},
					},
					log = true,
				},
			},
		},
	},

	DataSchema = {
		version = 1,
		-- expires: o último fim visto (para avisar que acabou, mesmo com o jogador fora);
		-- warned: o fim para o qual já foi avisado que falta pouco. 0 = nenhum.
		global = { expires = 0, warned = 0 },
	},

	Remotes = {
		-- { left, days }: quantos segundos faltam (nil = não é VIP, 0 = sem fim) e quantos dias uma
		-- compra soma. State: mudou; Open: abra a janela.
		State = { kind = "event", from = "server", args = { "table" } },
		Open = { kind = "event", from = "server", args = { "table" } },
	},
}

return manifest
