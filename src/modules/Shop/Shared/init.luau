--!strict
-- Manifesto do módulo Shop (VOX-48): lojas sem caixa e sem menu.
--
-- Cada produto fica à mostra na própria prateleira ou freezer. O jogador chega perto, segura E e
-- pronto: o dinheiro sai na hora e o item vai para o inventário (decisões do dono em 28/12). Tudo o
-- que aparece numa loja está à venda: produto desligado deixa a prateleira vazia, com "Em falta".
--
-- O móvel não faz parte do prédio: nasce no ponto "prateleira". Assim a staff cria, move e troca o
-- produto de uma prateleira dentro do jogo, com /pontos edit e /pontos set.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(script.Catalog)
local Interaction = require(ReplicatedStorage.Shared.Core.Interaction)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local ITEM = { name = "item", type = "choice", label = "shop.arg.item", options = Catalog.ids() }

local manifest: Types.Manifest = {
	name = "Shop",
	version = "1.0.0",
	dependencies = { "Eco", "Inventory" },

	Config = {
		holdSeconds = 0.2,
	},
	ConfigRules = {
		holdSeconds = {
			description = "Segundos segurando o botão para comprar",
			min = 0,
			max = 5,
			restart = true,
		},
	},

	Permissions = {
		["shop.edit"] = { description = "shop.perm.edit", default = "administrador" },
	},

	Commands = {
		shop = {
			description = "shop.cmd.shop",
			icon = "🛒",
			permission = "shop.edit",
			subcommands = {
				list = {
					description = "shop.cmd.list",
					icon = "📋",
					permission = "shop.edit",
				},
				price = {
					description = "shop.cmd.price",
					icon = "🏷️",
					permission = "shop.edit",
					args = {
						ITEM,
						{ name = "amount", type = "integer", label = "shop.arg.amount", min = 1, max = 10000000 },
					},
					log = true,
				},
				enable = {
					description = "shop.cmd.enable",
					icon = "✅",
					permission = "shop.edit",
					args = { ITEM },
					log = true,
				},
				disable = {
					description = "shop.cmd.disable",
					icon = "⛔",
					permission = "shop.edit",
					args = { ITEM },
					log = true,
				},
			},
		},
	},

	Markers = {
		prateleira = {
			description = "shop.marker.shelf",
			building = "prateleira",
			fields = Interaction.fields({ estilo = "botao", cor = "comercio" }, {
				produto = { type = "choice", options = Catalog.ids(), default = "agua" },
			}),
		},
	},
}

return manifest
