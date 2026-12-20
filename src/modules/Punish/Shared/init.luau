--!strict
-- Manifesto do módulo Punish: advertência, kick, mute, ban (Ban API do Roblox), prisão
-- federal e o histórico de punições de cada jogador. Tudo vale no Lobby e em todas as
-- cidades e funciona com o jogador offline. Só se pune quem tem cargo menor que o seu.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local PLAYER = { name = "target", type = "player" }
local REASON = { name = "reason", type = "text", label = "punish.arg.reason" }
local REASON_OPTIONAL = { name = "reason", type = "text", label = "punish.arg.reason", optional = true }
local DURATION = { name = "duration", type = "duration", min = 60 }
local AMOUNT_OPTIONAL = { name = "amount", type = "integer", min = 1, max = 100, optional = true }

local manifest: Types.Manifest = {
	name = "Punish",
	version = "1.0.0",
	Places = { "lobby", "city" },

	Config = {
		historyLimit = 100,
		historyShown = 15,
		kickWindowSeconds = 60,
		muteNoticeSeconds = 10,
		warnLimit = 3,
		warnBanSeconds = 3600,
	},

	ConfigRules = {
		historyLimit = {
			description = "Quantas punições ficam guardadas por jogador (as mais velhas saem)",
			min = 10,
			max = 500,
			integer = true,
		},
		historyShown = {
			description = "Quantas linhas o /history mostra",
			min = 5,
			max = 50,
			integer = true,
		},
		kickWindowSeconds = {
			description = "Um kick para quem está em outra cidade vale por esse tempo (segundos)",
			min = 10,
			max = 600,
			integer = true,
			private = true,
		},
		muteNoticeSeconds = {
			description = "Intervalo mínimo entre os avisos de mute para quem tenta falar (segundos)",
			min = 2,
			max = 120,
			private = true,
		},
		warnLimit = {
			description = "Advertências ativas que dão o tempban automático (o contador zera depois)",
			min = 1,
			max = 20,
			integer = true,
		},
		warnBanSeconds = {
			description = "Duração do tempban automático por advertências (segundos)",
			min = 60,
			max = 30 * 24 * 3600,
			integer = true,
		},
	},

	-- Os limites de tempo de cada cargo ficam nos grupos (staff.mute.max, staff.jail.max e
	-- staff.tempban.max em src/server/Permissions/Groups.luau).
	Permissions = {
		["punish.history"] = { description = "punish.perm.history", default = "ajudante" },
		["punish.checkwarn"] = { description = "punish.perm.checkwarn", default = "default" },
		["punish.warn"] = { description = "punish.perm.warn", default = "ajudante" },
		["punish.unwarn"] = { description = "punish.perm.unwarn", default = "moderador" },
		["punish.mute"] = { description = "punish.perm.mute", default = "ajudante" },
		["punish.unmute"] = { description = "punish.perm.unmute", default = "ajudante" },
		["punish.kick"] = { description = "punish.perm.kick", default = "moderador" },
		["punish.jail"] = { description = "punish.perm.jail", default = "moderador" },
		["punish.unjail"] = { description = "punish.perm.unjail", default = "moderador" },
		["punish.tempban"] = { description = "punish.perm.tempban", default = "moderador" },
		["punish.ban"] = { description = "punish.perm.ban", default = "administrador" },
		["punish.unban"] = { description = "punish.perm.unban", default = "administrador" },
	},

	Commands = {
		warn = {
			description = "punish.cmd.warn",
			icon = "⚠️",
			permission = "punish.warn",
			aliases = { "advertir" },
			args = { PLAYER, REASON },
			log = true,
		},
		unwarn = {
			description = "punish.cmd.unwarn",
			icon = "🧽",
			permission = "punish.unwarn",
			aliases = { "perdoar" },
			args = { PLAYER, AMOUNT_OPTIONAL },
			log = true,
		},
		checkwarn = {
			description = "punish.cmd.checkwarn",
			icon = "🔎",
			permission = "punish.checkwarn",
			aliases = { "advertencias" },
		},
		kick = {
			description = "punish.cmd.kick",
			icon = "👢",
			permission = "punish.kick",
			aliases = { "expulsar" },
			args = { PLAYER, REASON },
			log = true,
		},
		mute = {
			description = "punish.cmd.mute",
			icon = "🔇",
			permission = "punish.mute",
			aliases = { "mutar" },
			args = { PLAYER, REASON },
			log = true,
		},
		tempmute = {
			description = "punish.cmd.tempmute",
			icon = "🔇",
			permission = "punish.mute",
			aliases = { "mutartemp" },
			args = { PLAYER, DURATION, REASON },
			log = true,
		},
		unmute = {
			description = "punish.cmd.unmute",
			icon = "🔊",
			permission = "punish.unmute",
			aliases = { "desmutar" },
			args = { PLAYER, REASON_OPTIONAL },
			log = true,
		},
		ban = {
			description = "punish.cmd.ban",
			icon = "⛔",
			permission = "punish.ban",
			aliases = { "banir" },
			args = { PLAYER, REASON },
			log = true,
		},
		tempban = {
			description = "punish.cmd.tempban",
			icon = "⏳",
			permission = "punish.tempban",
			aliases = { "banirtemp" },
			args = { PLAYER, DURATION, REASON },
			log = true,
		},
		unban = {
			description = "punish.cmd.unban",
			icon = "✅",
			permission = "punish.unban",
			aliases = { "desbanir" },
			args = { PLAYER, REASON_OPTIONAL },
			log = true,
		},
		jail = {
			description = "punish.cmd.jail",
			icon = "🔒",
			permission = "punish.jail",
			aliases = { "prender" },
			args = { PLAYER, DURATION, REASON },
			log = true,
		},
		unjail = {
			description = "punish.cmd.unjail",
			icon = "🔓",
			permission = "punish.unjail",
			aliases = { "soltar" },
			args = { PLAYER, REASON_OPTIONAL },
			log = true,
		},
		history = {
			description = "punish.cmd.history",
			icon = "📜",
			permission = "punish.history",
			aliases = { "punicoes" },
			args = { PLAYER },
		},
	},

	-- Tudo no perfil global (vale em todas as cidades e no Lobby).
	--   mutedUntil  fim do mute (os.time): 0 = sem mute, -1 = para sempre
	--   jailLeft    segundos de prisão federal que faltam (só correm jogando numa cidade)
	--   warns       advertências ativas (o /unwarn tira; zera no tempban automático)
	--   history     { kind, at, by, byName, reason?, duration? }, mais velho primeiro
	DataSchema = {
		version = 1,
		global = {
			mutedUntil = 0,
			muteReason = "",
			jailLeft = 0,
			jailReason = "",
			warns = 0,
			history = {},
		},
	},

	Remotes = {
		-- Aviso no chat de quem foi punido (mutado tentando falar, fim do mute, saída da
		-- prisão). O texto já vem no idioma do jogador.
		Message = { kind = "event", from = "server", args = { "string" } },
	},
}

return manifest
