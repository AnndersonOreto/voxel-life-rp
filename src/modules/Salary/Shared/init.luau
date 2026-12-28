--!strict
-- Manifesto do módulo Salary (VOX-41 e VOX-47): o dinheiro que cai no banco a cada nível ganho
-- jogando (1 nível por hora ativa): o salário da profissão, sem o imposto, e o extra do VIP.
--
-- Quanto cada profissão paga está no Config do Jobs, e o extra, no do Vip (`salary`), que também o
-- mostra na janela do /vip. O imposto começa em 0%: quem vai poder aumentar é o presidente eleito,
-- quando houver governo. Vai para o Tesouro da cidade; o extra do VIP não paga.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local manifest: Types.Manifest = {
	name = "Salary",
	version = "1.1.0",
	dependencies = { "Eco", "Jobs", "Level", "Vip" },

	Config = { tax = 0 },
	ConfigRules = {
		tax = { description = "Imposto sobre o salário da profissão, em % (vai para o Tesouro)", min = 0, max = 100 },
	},

	Permissions = {
		-- Sem default: só o dono.
		["salary.tick"] = { description = "salary.perm.tick" },
	},

	Commands = {
		salary = {
			description = "salary.cmd.salary",
			icon = "💵",
			permission = "salary.tick",
			subcommands = {
				tick = {
					description = "salary.cmd.tick",
					icon = "⏩",
					args = { { name = "target", type = "player", optional = true } },
					log = true,
				},
			},
		},
	},
}

return manifest
