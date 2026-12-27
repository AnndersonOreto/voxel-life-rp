--!strict
-- Manifesto do módulo Messages (VOX-61): o app Mensagens do celular, a dois e em grupo, só entre
-- quem está na mesma cidade.
--
-- O texto vai pelo chat oficial do Roblox (um TextChannel por conversa), que filtra, respeita a
-- idade e aceita denúncias. Nada é gravado: quem sai da cidade perde o histórico.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local manifest: Types.Manifest = {
	name = "Messages",
	version = "1.0.0",
	dependencies = { "Chat", "Contacts", "Phone" },

	Config = {
		groupMax = 10,
		groupsEach = 3,
	},
	ConfigRules = {
		groupMax = { description = "Quantas pessoas cabem num grupo", min = 3, max = 30, integer = true },
		groupsEach = { description = "Quantos grupos cada jogador pode ter criado", min = 1, max = 10, integer = true },
	},

	Remotes = {
		-- Uma conversa minha, nova ou mudada: { id (o nome do TextChannel), direct, name, owner, members }.
		-- members: { { userId, name } }.
		Talk = { kind = "event", from = "server", args = { "table" } },
		-- A conversa acabou: o id.
		Gone = { kind = "event", from = "server", args = { "string" } },
		-- Todas respondem { id } ou { message }.
		Open = { kind = "function", args = { "integer" }, rateLimit = { limit = 10, per = 10 } },
		Create = { kind = "function", args = { "string", "table" }, rateLimit = { limit = 3, per = 10 } },
		Add = { kind = "function", args = { "string", "table" }, rateLimit = { limit = 6, per = 10 } },
		-- Sair (o próprio UserId) ou, para quem criou, tirar alguém.
		Leave = { kind = "function", args = { "string", "integer" }, rateLimit = { limit = 8, per = 10 } },
	},
}

return manifest
