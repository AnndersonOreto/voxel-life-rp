--!strict
-- Manifesto do módulo Staff: utilidades para a staff investigar e resolver qualquer situação.
--
--   Movimento e observação  /tp, /bring, /goto e /locais (locais salvos), /spectate, /vanish,
--                           /freeze, /unfreeze, /fly, /speed
--   Jogador                 /heal, /kill, /revive, /whois, /seen
--   Comunicação             /announce (aviso na tela), /broadcast (no chat) e /sc (chat da
--                           staff), entre cidades
--
-- O /fly, o /speed e o /freeze rodam na simulação do Server Authority (Simulation.luau):
-- o servidor marca atributos no HumanoidRootPart e a simulação aplica, nos dois lados.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local PLAYER = { name = "target", type = "player" }
local MESSAGE = { name = "message", type = "text", label = "staff.arg.message" }
local PLACE_NAME = { name = "name", type = "string", label = "staff.arg.place" }

local manifest: Types.Manifest = {
	name = "Staff",
	version = "1.0.0",
	Places = { "lobby", "city" },

	Config = {
		announceSeconds = 8,
		maxSpeed = 150,
		seenTickSeconds = 60,
	},

	ConfigRules = {
		announceSeconds = {
			description = "Quanto tempo o /announce fica na tela (segundos)",
			min = 3,
			max = 30,
		},
		maxSpeed = {
			description = "Maior velocidade que o /speed aceita (studs/s; o normal é 16)",
			min = 16,
			max = 500,
			integer = true,
		},
		seenTickSeconds = {
			description = "De quanto em quanto tempo a última vez visto é atualizada (segundos)",
			min = 15,
			max = 600,
			integer = true,
			private = true,
		},
	},

	Permissions = {
		["staff.tp"] = { description = "staff.perm.tp", default = "ajudante" },
		["staff.tp.others"] = { description = "staff.perm.tpOthers", default = "coordenador" },
		["staff.bring"] = { description = "staff.perm.bring", default = "coordenador" },
		["staff.goto"] = { description = "staff.perm.goto", default = "ajudante" },
		["staff.goto.manage"] = { description = "staff.perm.gotoManage", default = "coordenador" },
		["staff.spectate"] = { description = "staff.perm.spectate", default = "moderador" },
		["staff.vanish"] = { description = "staff.perm.vanish", default = "moderador" },
		["staff.freeze"] = { description = "staff.perm.freeze", default = "moderador" },
		["staff.fly"] = { description = "staff.perm.fly", default = "moderador" },
		["staff.speed"] = { description = "staff.perm.speed", default = "moderador" },
		["staff.heal"] = { description = "staff.perm.heal", default = "coordenador" },
		["staff.kill"] = { description = "staff.perm.kill", default = "coordenador" },
		["staff.revive"] = { description = "staff.perm.revive", default = "coordenador" },
		["staff.whois"] = { description = "staff.perm.whois", default = "ajudante" },
		["staff.seen"] = { description = "staff.perm.seen", default = "ajudante" },
		["staff.announce"] = { description = "staff.perm.announce", default = "moderador" },
		["staff.announce.global"] = { description = "staff.perm.announceGlobal", default = "coordenador" },
		["staff.broadcast"] = { description = "staff.perm.broadcast", default = "coordenador" },
		["staff.sc"] = { description = "staff.perm.sc", default = "ajudante" },
	},

	Commands = {
		tp = {
			description = "staff.cmd.tp",
			icon = "🧭",
			permission = "staff.tp",
			aliases = { "ir" },
			args = { PLAYER, { name = "destination", type = "player", optional = true } },
			log = true,
		},
		bring = {
			description = "staff.cmd.bring",
			icon = "🧲",
			permission = "staff.bring",
			aliases = { "puxar" },
			args = { PLAYER },
			log = true,
		},
		["goto"] = {
			description = "staff.cmd.goto",
			icon = "📍",
			permission = "staff.goto",
			aliases = { "local" },
			args = { PLACE_NAME },
			log = true,
		},
		-- Sem subcomando, lista. O /goto tem argumento próprio, então criar e apagar ficam aqui.
		locais = {
			description = "staff.cmd.gotoList",
			icon = "📋",
			permission = "staff.goto",
			aliases = { "warps" },
			subcommands = {
				set = {
					description = "staff.cmd.gotoSet",
					icon = "📌",
					permission = "staff.goto.manage",
					args = { PLACE_NAME },
					log = true,
				},
				del = {
					description = "staff.cmd.gotoDel",
					icon = "🗑️",
					permission = "staff.goto.manage",
					args = { PLACE_NAME },
					log = true,
				},
			},
		},
		spectate = {
			description = "staff.cmd.spectate",
			icon = "👁️",
			permission = "staff.spectate",
			aliases = { "assistir" },
			args = { { name = "target", type = "player", optional = true } },
			log = true,
		},
		vanish = {
			description = "staff.cmd.vanish",
			icon = "👻",
			permission = "staff.vanish",
			aliases = { "sumir" },
			log = true,
		},
		freeze = {
			description = "staff.cmd.freeze",
			icon = "🧊",
			permission = "staff.freeze",
			aliases = { "congelar" },
			args = { PLAYER },
			log = true,
		},
		unfreeze = {
			description = "staff.cmd.unfreeze",
			icon = "🔥",
			permission = "staff.freeze",
			aliases = { "descongelar" },
			args = { PLAYER },
			log = true,
		},
		fly = {
			description = "staff.cmd.fly",
			icon = "🕊️",
			permission = "staff.fly",
			aliases = { "voar" },
			log = true,
		},
		speed = {
			description = "staff.cmd.speed",
			icon = "💨",
			permission = "staff.speed",
			aliases = { "velocidade" },
			args = { { name = "value", type = "integer", min = 0, max = 500, label = "staff.arg.speed" } },
			log = true,
		},
		heal = {
			description = "staff.cmd.heal",
			icon = "❤️",
			permission = "staff.heal",
			aliases = { "curar" },
			args = { PLAYER },
			log = true,
		},
		kill = {
			description = "staff.cmd.kill",
			icon = "💀",
			permission = "staff.kill",
			aliases = { "matar" },
			args = { PLAYER },
			log = true,
		},
		revive = {
			description = "staff.cmd.revive",
			icon = "✨",
			permission = "staff.revive",
			aliases = { "reviver" },
			args = { PLAYER },
			log = true,
		},
		whois = {
			description = "staff.cmd.whois",
			icon = "🪪",
			permission = "staff.whois",
			aliases = { "quem" },
			args = { PLAYER },
		},
		seen = {
			description = "staff.cmd.seen",
			icon = "🕒",
			permission = "staff.seen",
			aliases = { "visto" },
			args = { PLAYER },
		},
		announce = {
			description = "staff.cmd.announce",
			icon = "📢",
			permission = "staff.announce",
			aliases = { "anunciar" },
			args = { MESSAGE },
			city = true,
			log = true,
		},
		broadcast = {
			description = "staff.cmd.broadcast",
			icon = "📣",
			permission = "staff.broadcast",
			aliases = { "transmitir" },
			args = { MESSAGE },
			log = true,
		},
		sc = {
			description = "staff.cmd.sc",
			icon = "💬",
			permission = "staff.sc",
			aliases = { "staffchat" },
			args = { MESSAGE },
		},
	},

	-- Perfil global (vale em todas as cidades e no Lobby).
	--   vanished  a staff continua invisível ao trocar de cidade
	--   seenAt    última vez que o jogador foi visto jogando (os.time, atualizado sempre)
	--   lastPlace onde ele estava (id da cidade ou "lobby")
	DataSchema = {
		version = 1,
		global = {
			vanished = false,
			seenAt = 0,
			lastPlace = "",
		},
	},

	Remotes = {
		-- Aviso grande na tela: (texto já filtrado, quem mandou).
		Announce = { kind = "event", from = "server", args = { "string", "string" } },
		-- Uma linha no chat (broadcast, chat da staff), já no idioma do jogador.
		Chat = { kind = "event", from = "server", args = { "string" } },
		-- Câmera do /spectate: UserId de quem assistir (0 = voltar para si).
		Spectate = { kind = "event", from = "server", args = { "number" } },
	},
}

return manifest
