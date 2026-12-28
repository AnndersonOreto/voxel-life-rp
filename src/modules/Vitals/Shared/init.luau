--!strict
-- Manifesto do módulo Vitals (VOX-38): vida, stamina, fome e sede. As regras estão em Rules.
-- Fome e sede não matam e continuam caindo com o jogador ausente ou fora do jogo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local TARGET = { name = "target", type = "player" }

local manifest: Types.Manifest = {
	name = "Vitals",
	version = "1.0.0",
	dependencies = { "Inventory" }, -- comida, bebida, bandagem e kit médico

	Config = {
		foodMinutes = 60,
		drinkMinutes = 40,
		low = 20,
		half = 50,
		lifeSeconds = 2,
		staminaFillSeconds = 10,
		combatSeconds = 10,
		offlineDecay = true,
		respawnFood = 100,
		eatSeconds = 2,
		snackFood = 18, -- os restaurantes matam de 70 a 100 (dono, 28/12)
		mealFood = 100,
		cookieFood = 20,
		breadFood = 40,
		waterDrink = 60,
		sodaDrink = 40,
		juiceDrink = 70,
		bandageHeal = 25,
		medkitHeal = 100,
	},
	ConfigRules = {
		foodMinutes = { description = "Minutos para a fome ir de 100 a 0", min = 1, max = 1440 },
		drinkMinutes = { description = "Minutos para a sede ir de 100 a 0", min = 1, max = 1440 },
		low = {
			description = "Abaixo disto o jogador está com fome (ou sede) e a barra fica vermelha",
			min = 1,
			max = 90,
		},
		half = {
			description = "Até onde a vida regenera com fome, e a stamina com sede",
			min = 1,
			max = 100,
		},
		lifeSeconds = { description = "Segundos para recuperar 1 de vida", min = 0.1, max = 60 },
		staminaFillSeconds = {
			description = "Segundos parado ou andando para encher 100 de stamina",
			min = 1,
			max = 600,
		},
		combatSeconds = {
			description = "Segundos sem levar dano para a vida voltar a regenerar",
			min = 0,
			max = 120,
		},
		offlineDecay = { description = "A fome e a sede continuam caindo com o jogador fora do jogo" },
		respawnFood = { description = "Fome e sede de quem volta depois de morrer", min = 1, max = 100 },
		eatSeconds = { description = "Segundos para comer ou beber", min = 0, max = 10 },
		snackFood = { description = "Quanto de fome o lanche mata", min = 1, max = 100 },
		mealFood = { description = "Quanto de fome a refeição mata", min = 1, max = 100 },
		cookieFood = { description = "Quanto de fome o biscoito mata", min = 1, max = 100 },
		breadFood = { description = "Quanto de fome o pão mata", min = 1, max = 100 },
		waterDrink = { description = "Quanto de sede a água mata", min = 1, max = 100 },
		sodaDrink = { description = "Quanto de sede o refrigerante mata", min = 1, max = 100 },
		juiceDrink = { description = "Quanto de sede o suco mata", min = 1, max = 100 },
		bandageHeal = { description = "Quanto de vida a bandagem recupera", min = 1, max = 200, integer = true },
		medkitHeal = { description = "Quanto de vida o kit médico recupera", min = 1, max = 200, integer = true },
	},

	Permissions = {
		["vitals.use"] = { description = "vitals.perm.use", default = "default" },
		["vitals.check"] = { description = "vitals.perm.check", default = "moderador" },
		["vitals.edit"] = { description = "vitals.perm.edit", default = "administrador" },
	},

	Commands = {
		vitals = {
			description = "vitals.cmd.vitals",
			icon = "❤️",
			permission = "vitals.use",
			aliases = { "vitais" },
			subcommands = {
				check = {
					description = "vitals.cmd.check",
					icon = "🔍",
					permission = "vitals.check",
					args = { TARGET },
				},
				set = {
					description = "vitals.cmd.set",
					icon = "✏️",
					permission = "vitals.edit",
					args = {
						TARGET,
						{
							name = "kind",
							type = "choice",
							label = "vitals.arg.kind",
							options = { "vida", "stamina", "fome", "sede" },
						},
						{ name = "value", type = "integer", label = "vitals.arg.value", min = 0, max = 200 },
					},
					log = true,
				},
				bonus = {
					description = "vitals.cmd.bonus",
					icon = "💪",
					permission = "vitals.edit",
					args = {
						TARGET,
						{
							name = "kind",
							type = "choice",
							label = "vitals.arg.kind",
							options = { "vida", "stamina" },
						},
						{ name = "value", type = "integer", label = "vitals.arg.bonus", min = 0, max = 100 },
					},
					log = true,
				},
				rest = {
					description = "vitals.cmd.rest",
					icon = "🏋️",
					permission = "vitals.edit",
					args = {
						TARGET,
						{ name = "minutes", type = "integer", label = "vitals.arg.minutes", min = 0, max = 60 },
					},
					log = true,
				},
			},
		},
	},

	DataSchema = {
		version = 1,
		-- O formato está em Rules.Section. O bônus é da Academia.
		player = {
			life = 100,
			stamina = 100,
			food = 100,
			drink = 100,
			lifeBonus = 0,
			staminaBonus = 0,
			seenAt = 0,
			restUntil = 0,
			restCut = false,
		},
	},
}

return manifest
