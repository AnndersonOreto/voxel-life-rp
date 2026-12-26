--!strict
-- Manifesto do módulo Tags (VOX-49): em cima da cabeça, a profissão e, embaixo dela, o cargo, a
-- tag especial, o VIP, o nível e o nome.
--
-- O texto, a cor e a ordem das etiquetas vêm do Chat (Shared/Marks.luau). Aqui fica o desenho em
-- cima da cabeça e a tag especial, que a staff dá com /tag.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local TARGET = { name = "target", type = "player" }

local manifest: Types.Manifest = {
	name = "Tags",
	version = "1.0.0",
	dependencies = { "Chat", "Level" },

	Config = {
		distance = 60,
	},
	ConfigRules = {
		distance = { description = "Até quantos studs se vê o nome em cima da cabeça", min = 5, max = 300 },
	},

	Permissions = {
		["tags.edit"] = { description = "tags.perm.edit", default = "administrador" },
	},

	Commands = {
		tag = {
			description = "tags.cmd.tag",
			icon = "🏷️",
			permission = "tags.edit",
			subcommands = {
				set = {
					description = "tags.cmd.set",
					icon = "✏️",
					args = { TARGET, { name = "text", type = "text", label = "tags.arg.text" } },
					log = true,
				},
				reset = {
					description = "tags.cmd.reset",
					icon = "🧹",
					args = { TARGET },
					log = true,
				},
			},
		},
	},

	-- Vale em todas as cidades. text: a tag como a staff escreveu (o filtro roda a cada entrada).
	DataSchema = {
		version = 1,
		global = { text = "" },
	},
}

return manifest
