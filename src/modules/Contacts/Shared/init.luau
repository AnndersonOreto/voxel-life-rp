--!strict
-- Manifesto do módulo Contacts (VOX-61): os amigos do jogador, os pedidos e os bloqueados, no app
-- Contatos do celular. Vale em todas as cidades, mas as listas só mostram quem está nesta.
--
-- Outros módulos (ctx.getModule("Contacts")):
--   servidor  blocked(player, userId)  o jogador bloqueou esta pessoa
--             hides(player, userId) e hidesIds(userId, userId)  um dos dois bloqueou o outro
--             isFriend(player, userId), here(userId) (o jogador, se está na cidade) e nameOf(player)
--   cliente   veja o topo de Client/init.luau

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local manifest: Types.Manifest = {
	name = "Contacts",
	version = "1.0.0",
	dependencies = { "Chat", "Phone" },

	Config = {
		maxFriends = 200,
		requestDays = 7,
	},
	ConfigRules = {
		maxFriends = { description = "Quantos amigos cada jogador pode ter", min = 10, max = 500, integer = true },
		requestDays = {
			description = "Por quantos dias um pedido de amizade sem resposta fica guardado",
			min = 1,
			max = 60,
		},
	},

	-- Cada lista: UserId (texto) -> { name, at }.
	DataSchema = {
		version = 1,
		global = { friends = {}, sent = {}, received = {}, blocked = {} },
	},

	Remotes = {
		-- As quatro listas: { friends, sent, received, blocked }.
		State = { kind = "event", from = "server", args = { "table" } },
		-- "add", "accept", "decline", "cancel", "remove", "block" ou "unblock", e de quem. Responde
		-- { ok, message }.
		Act = { kind = "function", args = { "string", "integer" }, rateLimit = { limit = 12, per = 10 } },
	},
}

return manifest
