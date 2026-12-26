--!strict
-- Manifesto do módulo Outfit (VOX-120): o corpo padrão dos personagens (R15, um tamanho só,
-- com o rosto, o cabelo e a roupa do avatar de cada um) e os uniformes das profissões. As
-- profissões declaram o uniforme e dizem quem pode vestir (Outfit.define e Outfit.rule);
-- os vestiários do Hospital e da Delegacia já trocam a roupa.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Interaction = require(ReplicatedStorage.Shared.Core.Interaction)
local Types = require(ReplicatedStorage.Shared.Core.Types)

-- Um vestiário do mapa: segurar o botão veste o uniforme do campo `uniforme`, ou tira.
local function locker(uniform: string, description: string): any
	return {
		description = description,
		building = `uniforme_{uniform}`,
		fields = Interaction.fields({ estilo = "botao", cor = "governo" }, {
			uniforme = { type = "string", default = uniform, max = 40 },
		}),
	}
end

local manifest: Types.Manifest = {
	name = "Outfit",
	version = "1.0.0",
	dependencies = {},
	Places = { "lobby", "city" },

	Config = {
		standardBody = true,
		bulkyAccessories = false,
		changeSeconds = 1,
	},
	ConfigRules = {
		standardBody = {
			description = "Todos com o mesmo tamanho e formato de corpo (vale quando o personagem nasce)",
		},
		bulkyAccessories = {
			description = "Deixa usar asas, mochilas, espadas e outros acessórios das costas, da cintura, do ombro e da frente (vale quando o personagem nasce)",
		},
		changeSeconds = {
			description = "Segundos segurando o botão para trocar de roupa no vestiário",
			min = 0,
			max = 10,
			restart = true,
		},
	},

	Permissions = {
		["outfit.any"] = { description = "outfit.perm.any", default = "moderador" },
		["outfit.manage"] = { description = "outfit.perm.manage", default = "moderador" },
	},

	Commands = {
		outfit = {
			description = "outfit.cmd.outfit",
			icon = "👕",
			permission = "outfit.manage",
			aliases = { "roupa" },
			subcommands = {
				set = {
					description = "outfit.cmd.set",
					icon = "👔",
					log = true,
					args = {
						{ name = "target", type = "player" },
						{ name = "uniform", type = "string", label = "outfit.arg.uniform" },
					},
				},
				reset = {
					description = "outfit.cmd.reset",
					icon = "👕",
					log = true,
					args = { { name = "target", type = "player" } },
				},
			},
		},
	},

	Markers = {
		vestiario_medico = locker("medico", "outfit.marker.medico"),
		vestiario_policial = locker("policial", "outfit.marker.policial"),
	},
}

return manifest
