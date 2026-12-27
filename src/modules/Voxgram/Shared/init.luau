--!strict
-- Manifesto do módulo Voxgram (VOX-61): o app de fotos do celular. Publicar, curtir e ver as
-- publicações de alguém. Sem comentários (escolha do dono).
--
-- Cada cidade tem o próprio feed, que vive só na memória do servidor: quando ele fecha, tudo some
-- (também escolha do dono).
--
-- A foto é tirada no jogo e enviada pelo próprio Roblox (CaptureService), que a analisa. Quem não
-- pode enviar imagens publica uma cena com o personagem, e quem não pode ver fotos dos outros
-- (PolicyService.IsContentSharingAllowed) vê a cena no lugar delas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local TARGET = { name = "target", type = "player" }

local manifest: Types.Manifest = {
	name = "Voxgram",
	version = "1.0.0",
	dependencies = { "Chat", "Contacts", "Phone" },

	Config = {
		postSeconds = 300,
		feedSize = 100,
		keepPosts = 500,
	},
	ConfigRules = {
		postSeconds = {
			description = "Segundos entre duas publicações do mesmo jogador (o mínimo é regra do Roblox)",
			min = 60,
			max = 86400,
			integer = true,
		},
		feedSize = { description = "Quantas publicações o Voxgram mostra", min = 10, max = 200, integer = true },
		keepPosts = {
			description = "Quantas publicações o servidor guarda até fechar (as mais velhas saem)",
			min = 10,
			max = 2000,
			integer = true,
		},
	},

	Permissions = {
		["voxgram.delete"] = { description = "voxgram.perm.delete", default = "moderador" },
		["voxgram.ban"] = { description = "voxgram.perm.ban", default = "moderador" },
	},

	Commands = {
		phone = {
			description = "voxgram.cmd.phone",
			icon = "📱",
			permission = "voxgram.delete",
			aliases = { "celular" },
			subcommands = {
				posts = { description = "voxgram.cmd.posts", icon = "🖼️", args = { TARGET } },
				deletepost = {
					description = "voxgram.cmd.deletepost",
					icon = "🗑️",
					args = { { name = "id", type = "integer", label = "voxgram.arg.id", min = 1 } },
					log = true,
				},
				ban = {
					description = "voxgram.cmd.ban",
					icon = "🚫",
					permission = "voxgram.ban",
					args = { TARGET, { name = "duration", type = "duration" } },
					log = true,
				},
				unban = {
					description = "voxgram.cmd.unban",
					icon = "✅",
					permission = "voxgram.ban",
					args = { TARGET },
					log = true,
				},
			},
		},
	},

	-- Vale em todas as cidades. postedAt: a última publicação dele. bannedUntil: até quando a staff
	-- não deixa publicar.
	DataSchema = {
		version = 1,
		global = { postedAt = 0, bannedUntil = 0 },
	},

	Remotes = {
		-- Antes de abrir a câmera: { message } se não dá para publicar agora; senão { share } (pode
		-- enviar fotos?).
		Status = { kind = "function", args = {}, rateLimit = { limit = 8, per = 10 } },
		-- Tirou a foto: o nome do lugar onde ele está, ou nil.
		Where = { kind = "function", args = {}, rateLimit = { limit = 8, per = 10 } },
		-- As publicações, da mais nova à mais velha (Rules.Shown), ou { message }.
		Feed = { kind = "function", args = {}, rateLimit = { limit = 8, per = 10 } },
		Posts = { kind = "function", args = { "integer" }, rateLimit = { limit = 12, per = 10 } },
		-- { asset?, view?, caption, showPlace, period }. Responde { ok, message }.
		Publish = { kind = "function", args = { "table" }, rateLimit = { limit = 3, per = 10 } },
		Delete = { kind = "function", args = { "integer" }, rateLimit = { limit = 6, per = 10 } },
		Like = {
			kind = "event",
			from = "client",
			args = { "integer", "boolean" },
			rateLimit = { limit = 20, per = 10 },
		},
		Report = { kind = "function", args = { "integer" }, rateLimit = { limit = 4, per = 10 } },
	},
}

return manifest
