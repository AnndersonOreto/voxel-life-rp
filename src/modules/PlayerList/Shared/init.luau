--!strict
-- Manifesto do módulo PlayerList (VOX-125): a lista de jogadores do Tab, no lugar da do Roblox.
-- Cada linha é [cargo ou VIP] [nível] nome.
--
-- Tudo vem dos atributos que o servidor escreve no Player. As etiquetas e o nome são os do Chat, e
-- o nome da cidade e a lotação são do Cities.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local manifest: Types.Manifest = {
	name = "PlayerList",
	version = "1.0.0",
	dependencies = { "Chat", "Cities", "Level" },

	Remotes = {
		-- O aparelho do jogador (Rules.DEVICES), ao entrar e quando muda.
		Device = { kind = "event", from = "client", args = { "string" }, rateLimit = { limit = 6, per = 10 } },
	},
}

return manifest
