--!strict
-- Manifesto do módulo Fall (VOX-123): cair de um lugar alto machuca. As contas estão em Rules.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local manifest: Types.Manifest = {
	name = "Fall",
	version = "1.0.0",
	dependencies = { "Sprint" }, -- quem manca não corre

	Config = {
		enabled = true,
		safeStuds = 16,
		lethalStuds = 60,
		limpDamage = 40,
		limpSeconds = 4,
		limpSpeed = 8,
	},
	ConfigRules = {
		enabled = { description = "Cair de um lugar alto machuca" },
		safeStuds = { description = "Até esta altura, em studs, a queda não machuca", min = 8, max = 200 },
		lethalStuds = { description = "Altura, em studs, que tira 100 de vida", min = 10, max = 1000 },
		limpDamage = { description = "A partir deste dano o jogador manca", min = 1, max = 200 },
		limpSeconds = { description = "Segundos mancando", min = 0, max = 60 },
		limpSpeed = { description = "Velocidade de quem manca (a normal é 16)", min = 2, max = 15 },
	},

	Remotes = {
		-- quem caiu, dano
		Impact = { kind = "event", from = "server", args = { "Instance", "number" } },
	},
}

return manifest
