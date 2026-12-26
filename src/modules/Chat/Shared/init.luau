--!strict
-- Manifesto do módulo Chat (VOX-36): conversa por proximidade, no estilo Minecraft.
--
-- A fala normal só chega a quem está perto. /s sussurra, /g grita, /me descreve uma ação, /f
-- fala com a facção e /sc com a staff. Só o sistema e a staff (/announce, /broadcast) falam
-- com a cidade toda. Tudo passa pelo chat oficial do Roblox (TextChatService), que filtra o
-- texto e aceita denúncias: conversa por outro caminho pode tirar o jogo do ar.
--
-- Os outros módulos põem etiquetas antes do nome (veja o topo de Server/init.luau):
--   ctx.getModule("Chat").setJob(player, "job.medico", cor)
--   ctx.getModule("Chat").setTag(player, "Streamer")
--   ctx.getModule("Chat").setFaction(player, "comando")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local MESSAGE = { name = "message", type = "text", label = "chat.arg.message" }

local manifest: Types.Manifest = {
	name = "Chat",
	version = "1.0.0",
	-- No Lobby não há mapa: a fala chega a todos e só o /sc e o /ignore funcionam.
	Places = { "lobby", "city" },

	Config = {
		sayDistance = 70,
		whisperDistance = 15,
		shoutDistance = 140,
		bubbleSeconds = 10,
		tagOrder = "staff,job,tag,vip",
	},
	ConfigRules = {
		sayDistance = { description = "Alcance da fala normal e do /me, em studs", min = 5, max = 1000 },
		whisperDistance = { description = "Alcance do sussurro (/s), em studs", min = 3, max = 1000 },
		shoutDistance = { description = "Alcance do grito (/g), em studs", min = 5, max = 2000 },
		bubbleSeconds = { description = "Segundos que o balão fica em cima da cabeça", min = 2, max = 60 },
		tagOrder = {
			description = "Ordem das etiquetas no chat e em cima da cabeça: staff, job (profissão), tag (especial) e vip. Quem ficar de fora não aparece",
		},
	},

	Permissions = {
		["chat.talk"] = { description = "chat.perm.talk", default = "default" },
		["chat.staff"] = { description = "chat.perm.staff", default = "ajudante" },
		["chat.bypass"] = { description = "chat.perm.bypass", default = "ajudante" },
		["chat.clear"] = { description = "chat.perm.clear", default = "moderador" },
		["chat.slow"] = { description = "chat.perm.slow", default = "moderador" },
		["chat.nick"] = { description = "chat.perm.nick", default = "administrador" },
	},

	Commands = {
		-- Os de conversa são chatOnly: quem envia é o cliente, pelo canal do Roblox.
		s = {
			description = "chat.cmd.whisper",
			icon = "🤫",
			permission = "chat.talk",
			aliases = { "sussurrar" },
			args = { MESSAGE },
			chatOnly = true,
		},
		g = {
			description = "chat.cmd.shout",
			icon = "📢",
			permission = "chat.talk",
			aliases = { "gritar" },
			args = { MESSAGE },
			chatOnly = true,
		},
		me = {
			description = "chat.cmd.me",
			icon = "🎭",
			permission = "chat.talk",
			aliases = { "eu" },
			args = { { name = "message", type = "text", label = "chat.arg.action" } },
			chatOnly = true,
		},
		f = {
			description = "chat.cmd.faction",
			icon = "🏴",
			permission = "chat.talk",
			aliases = { "faccao" },
			args = { MESSAGE },
			chatOnly = true,
		},
		sc = {
			description = "chat.cmd.staff",
			icon = "💬",
			permission = "chat.staff",
			aliases = { "staffchat" },
			args = { MESSAGE },
			chatOnly = true,
		},
		ignore = {
			description = "chat.cmd.ignore",
			icon = "🙉",
			permission = "chat.talk",
			aliases = { "ignorar" },
			args = { { name = "target", type = "player", optional = true } },
		},
		chat = {
			description = "chat.cmd.chat",
			icon = "💬",
			permission = "chat.clear",
			subcommands = {
				clear = { description = "chat.cmd.clear", icon = "🧹", permission = "chat.clear", log = true },
				slow = {
					description = "chat.cmd.slow",
					icon = "🐢",
					permission = "chat.slow",
					args = { { name = "seconds", type = "integer", label = "chat.arg.seconds", min = 0, max = 300 } },
					log = true,
				},
			},
		},
		nick = {
			description = "chat.cmd.nick",
			icon = "🏷️",
			permission = "chat.nick",
			aliases = { "apelido" },
			args = {
				{ name = "target", type = "player" },
				{ name = "nick", type = "text", label = "chat.arg.nick", optional = true },
			},
			log = true,
		},
	},

	-- Perfil global (todas as cidades).
	--   nick     apelido dado pela staff, sem filtro (o filtro roda de novo a cada entrada)
	--   ignored  quem o jogador ignora: UserId (texto) -> nome
	DataSchema = {
		version = 1,
		global = { nick = "", ignored = {} },
	},

	Remotes = {
		-- Uma linha do sistema no chat, já no idioma do jogador: (texto, "info" | "ok" | "error" | "warn").
		Line = { kind = "event", from = "server", args = { "string", "string" } },
		-- A staff limpou o chat: (linha que fica no lugar).
		Clear = { kind = "event", from = "server", args = { "string" } },
	},
}

return manifest
