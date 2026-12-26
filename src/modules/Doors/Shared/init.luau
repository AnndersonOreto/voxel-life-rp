--!strict
-- Manifesto do módulo Doors (VOX-116): portas, portões e cancelas da cidade. As portas vêm
-- do mapa (etiqueta "Porta", veja Layout). Abrem com o botão de interação e fecham
-- sozinhas; as de vidro dos prédios abrem para quem chega; as cancelas, para veículos.
-- Os outros módulos dizem quem abre cada tipo de porta trancada com Doors.rule.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Interaction = require(ReplicatedStorage.Shared.Core.Interaction)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local manifest: Types.Manifest = {
	name = "Doors",
	version = "1.0.0",
	dependencies = {},

	Config = {
		closeSeconds = 5,
		gateSeconds = 15,
		autoCloseSeconds = 1.5,
		reach = 7,
		autoDistance = 8,
		vehicleDistance = 24,
	},
	ConfigRules = {
		closeSeconds = { description = "Segundos até uma porta comum fechar sozinha", min = 1, max = 120 },
		gateSeconds = { description = "Segundos até um portão da prisão fechar sozinho", min = 3, max = 300 },
		autoCloseSeconds = {
			description = "Segundos até a porta automática e a cancela fecharem depois que o último sai de perto",
			min = 0.5,
			max = 30,
		},
		reach = { description = "Distância (studs) para abrir uma porta com o botão", min = 3, max = 15 },
		autoDistance = {
			description = "Distância (studs) em que a porta de vidro abre sozinha",
			min = 3,
			max = 20,
		},
		vehicleDistance = {
			description = "Distância (studs) em que a cancela sobe para um veículo",
			min = 8,
			max = 30,
		},
	},

	Remotes = {
		-- O jogador apertou o botão numa folha de porta. Responde { notice? }.
		Use = { kind = "function", args = { "Instance" }, rateLimit = { limit = 8, per = 4 } },
	},

	Permissions = {
		["doors.open"] = { description = "doors.perm.open", default = "moderador" },
		["doors.manage"] = { description = "doors.perm.manage", default = "moderador" },
	},

	Commands = {
		door = {
			description = "doors.cmd.door",
			icon = "🚪",
			permission = "doors.manage",
			aliases = { "porta" },
			subcommands = {
				open = { description = "doors.cmd.open", icon = "🚪", log = true },
				close = { description = "doors.cmd.close", icon = "🚪", log = true },
				lock = { description = "doors.cmd.lock", icon = "🔒", log = true },
				unlock = { description = "doors.cmd.unlock", icon = "🔓", log = true },
				pass = { description = "doors.cmd.pass", icon = "🎫" },
			},
		},
	},

	Markers = {
		controle = {
			description = "doors.marker.controle",
			building = "controle_da_prisao",
			fields = Interaction.fields({ estilo = "botao", cor = "governo" }),
		},
	},
}

return manifest
