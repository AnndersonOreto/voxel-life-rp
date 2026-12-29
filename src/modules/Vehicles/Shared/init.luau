--!strict
-- Manifesto do módulo Vehicles (VOX-44): dirigir. Os modelos estão em Models e a física, em Physics.
-- De quem é o carro e a chave ficam com o VOX-76; combustível e estrago, com o VOX-77.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Models = require(script.Models)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local TOGGLE = { limit = 8, per = 4 }

local manifest: Types.Manifest = {
	name = "Vehicles",
	version = "1.0.0",

	Config = {
		safeSpeed = 22,
		lethalSpeed = 80,
		leaveSpeed = 20,
		maxCars = 60,
	},
	ConfigRules = {
		safeSpeed = {
			description = "Até esta velocidade (studs/s; 22 são 17 km/h no painel) o carro só empurra quem está a pé",
			min = 5,
			max = 300,
		},
		lethalSpeed = {
			description = "Velocidade (studs/s) em que a batida tira 100 de vida",
			min = 10,
			max = 400,
		},
		leaveSpeed = { description = "Velocidade máxima (studs/s) para sair do carro", min = 1, max = 300 },
		maxCars = { description = "Quantos carros a staff pode criar num servidor", min = 1, max = 300, integer = true },
	},

	Permissions = {
		["vehicles.manage"] = { description = "vehicles.perm.manage", default = "coordenador" },
	},

	Commands = {
		vehicle = {
			description = "vehicles.cmd.vehicle",
			icon = "🚓",
			permission = "vehicles.manage",
			aliases = { "veiculo" },
			subcommands = {
				spawn = {
					description = "vehicles.cmd.spawn",
					icon = "🚗",
					args = {
						{ name = "model", type = "choice", label = "vehicles.arg.model", options = Models.IDS },
					},
					log = true,
				},
				flip = { description = "vehicles.cmd.flip", icon = "🔄" },
				remove = { description = "vehicles.cmd.remove", icon = "🗑️", log = true },
				clear = { description = "vehicles.cmd.clear", icon = "🧹", log = true },
			},
		},
	},

	Remotes = {
		-- O chassi e o número do lugar. Responde { notice? }.
		Enter = { kind = "function", args = { "Instance", "integer" }, rateLimit = { limit = 8, per = 4 } },
		Leave = { kind = "function", args = {}, rateLimit = { limit = 8, per = 4 } },
		Horn = { kind = "event", from = "client", args = { "boolean" }, rateLimit = { limit = 20, per = 4 } },
		Lights = { kind = "event", from = "client", args = {}, rateLimit = TOGGLE },
		-- Só na viatura: as luzes, o toque da sirene (o mesmo de novo desliga) e o padrão (-1 ou 1).
		Beacon = { kind = "event", from = "client", args = {}, rateLimit = TOGGLE },
		Siren = { kind = "event", from = "client", args = { "integer" }, rateLimit = TOGGLE },
		Pattern = { kind = "event", from = "client", args = { "integer" }, rateLimit = TOGGLE },
		Hazard = { kind = "event", from = "client", args = {}, rateLimit = TOGGLE },
		-- Trancar ou destrancar, e tirar os passageiros. Só o motorista. Respondem { notice?, done? }.
		Lock = { kind = "function", args = {}, rateLimit = TOGGLE },
		Eject = { kind = "function", args = {}, rateLimit = TOGGLE },
	},
}

return manifest
