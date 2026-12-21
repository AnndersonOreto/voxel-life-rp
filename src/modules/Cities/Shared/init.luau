--!strict
-- Manifesto do módulo Cities: a lista de cidades, a fila com prioridade VIP, os servidores
-- reservados de cada cidade e as horas globais. Roda no Lobby (tela e fila) e na Cidade
-- (sinal de vida, entrada de quem estava na fila, horas globais, /lobby).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local manifest: Types.Manifest = {
	name = "Cities",
	version = "1.0.0",
	Places = { "lobby", "city" },

	Config = {
		-- Cidades fixas: id (minúsculas, números e "-") e tipo (general, experienced, vip).
		cities = {
			{ id = "geral-1", kind = "general" },
			{ id = "experientes-1", kind = "experienced" },
			{ id = "vip-1", kind = "vip" },
		},
		maxPlayers = 50,
		experiencedHours = 50,
		heartbeatSeconds = 5,
		offlineAfterSeconds = 20,
		lobbyRefreshSeconds = 3,
		queueMinutes = 10,
		ticketSeconds = 60,
		-- Restart: horas depois de abrir (0 = sem restart automático), avisos (segundos antes)
		-- e o último trecho em que compras grandes ficam bloqueadas.
		restartHours = 3,
		restartWarnings = { 600, 300, 60 },
		restartLockSeconds = 60,
		restartKickSeconds = 90,
	},

	ConfigRules = {
		cities = { description = "Cidades fixas: lista de { id, kind } (kind: general, experienced ou vip)" },
		maxPlayers = {
			description = "Lotação de cada cidade (igual ao Max Players do lugar Cidade)",
			min = 1,
			max = 200,
			integer = true,
		},
		experiencedHours = {
			description = "Horas globais para entrar nas cidades Experientes",
			min = 0,
			max = 10000,
		},
		heartbeatSeconds = {
			description = "De quanto em quanto tempo cada cidade avisa que está viva (segundos)",
			min = 2,
			max = 30,
			private = true,
		},
		offlineAfterSeconds = {
			description = "Sem sinal de vida por esse tempo, a cidade conta como desligada (segundos)",
			min = 10,
			max = 120,
			private = true,
		},
		lobbyRefreshSeconds = {
			description = "De quanto em quanto tempo o Lobby atualiza a lista e a fila (segundos)",
			min = 1,
			max = 30,
			private = true,
		},
		queueMinutes = {
			description = "Quanto tempo um lugar na fila vale sem o Lobby renovar (minutos)",
			min = 1,
			max = 60,
			private = true,
		},
		ticketSeconds = {
			description = "Quanto tempo o jogador chamado da fila tem para chegar (segundos)",
			min = 15,
			max = 300,
			private = true,
		},
		restartHours = {
			description = "Horas depois de abrir para a cidade reiniciar (0 = sem restart automático)",
			min = 0,
			max = 48,
		},
		restartWarnings = { description = "Avisos antes do restart, em segundos (ex.: [600, 300, 60])" },
		restartLockSeconds = {
			description = "Nos últimos segundos antes do restart, compras grandes ficam bloqueadas",
			min = 0,
			max = 600,
			integer = true,
		},
		restartKickSeconds = {
			description = "Quem não foi levado ao servidor novo nesse tempo sai do jogo com um aviso (segundos)",
			min = 30,
			max = 600,
			integer = true,
			private = true,
		},
	},

	Permissions = {
		["cities.info"] = { description = "cities.perm.info", default = "default" },
		["cities.vip"] = { description = "cities.perm.vip", default = "vip" },
		["cities.bypass"] = { description = "cities.perm.bypass", default = "moderador" },
		["cities.list"] = { description = "cities.perm.list", default = "moderador" },
		["cities.queue.list"] = { description = "cities.perm.queueList", default = "moderador" },
		["cities.queue.skip"] = { description = "cities.perm.queueSkip", default = "administrador" },
		["cities.restart"] = { description = "cities.perm.restart", default = "administrador" },
	},

	Commands = {
		city = {
			description = "cities.cmd.city",
			icon = "🏙️",
			permission = "cities.info",
			aliases = { "cidade" },
			subcommands = {
				list = { description = "cities.cmd.list", icon = "📋", permission = "cities.list" },
				status = {
					description = "cities.cmd.status",
					icon = "📊",
					permission = "cities.list",
					args = { { name = "city", type = "city" } },
				},
				restart = {
					description = "cities.cmd.restart",
					icon = "🔄",
					permission = "cities.restart",
					args = {
						{ name = "city", type = "city" },
						{
							name = "warning",
							type = "duration",
							min = 10,
							max = 3600,
							optional = true,
							label = "cities.arg.warning",
						},
					},
					log = true,
				},
			},
		},
		lobby = {
			description = "cities.cmd.lobby",
			icon = "🚪",
			permission = "cities.info",
		},
		queue = {
			description = "cities.cmd.queue",
			icon = "⏳",
			permission = "cities.queue.list",
			aliases = { "fila" },
			subcommands = {
				list = {
					description = "cities.cmd.queueList",
					icon = "📋",
					args = { { name = "city", type = "city" } },
				},
				skip = {
					description = "cities.cmd.queueSkip",
					icon = "⏭️",
					permission = "cities.queue.skip",
					args = { { name = "target", type = "player" } },
					log = true,
				},
			},
		},
	},

	DataSchema = {
		version = 1,
		-- Horas globais (segundos jogados em qualquer cidade). Liberam as cidades Experientes.
		global = { playSeconds = 0 },
	},

	Remotes = {
		-- Lobby: a lista de cidades para a tela (lotação, fila, requisito, posição do jogador).
		Cities = { kind = "event", from = "server", args = { "table" } },
		-- Lobby: entrar numa cidade (vai direto ou entra na fila). Devolve { state, text }.
		Join = { kind = "function", args = { "string" }, rateLimit = { limit = 5, per = 10 } },
		-- Cidade: aviso de restart (texto já no idioma do jogador, segundos que faltam; 0 = agora).
		Restart = { kind = "event", from = "server", args = { "string", "number" } },
		-- Lobby: sair da fila.
		LeaveQueue = { kind = "event", from = "client", args = {}, rateLimit = { limit = 5, per = 10 } },
	},
}

return manifest
