--!strict
-- Manifesto do módulo Phone (VOX-39): o celular do jogo. Aparelho, tela inicial, Perfil, Ajustes e
-- notificações. Os outros apps são dos módulos donos do assunto (Core.Phone).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(script.Rules)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local manifest: Types.Manifest = {
	name = "Phone",
	version = "1.0.0",
	-- No Lobby não há aparelho, mas valem o idioma e o volume escolhidos.
	Places = { "lobby", "city" },

	Config = {
		noticeSeconds = 5,
	},
	ConfigRules = {
		noticeSeconds = {
			description = "Quantos segundos cada notificação do celular fica na tela",
			min = 2,
			max = 20,
		},
	},

	DataSchema = {
		version = 1,
		-- Vale em todas as cidades. language: "" para quem nunca escolheu (segue o idioma da conta).
		global = {
			language = "",
			sound = Rules.DEFAULTS.sound,
			notify = Rules.DEFAULTS.notify,
			notifySound = Rules.DEFAULTS.notifySound,
		},
	},

	Remotes = {
		-- As configurações salvas: { sound, notify, notifySound }.
		State = { kind = "event", from = "server", args = { "table" } },
		-- O jogador mudou uma: o nome e o valor.
		Set = { kind = "event", from = "client", args = { "string", "any" }, rateLimit = { limit = 12, per = 4 } },
		-- Abriu ou guardou o celular.
		Hold = { kind = "event", from = "client", args = { "boolean" }, rateLimit = { limit = 20, per = 4 } },
	},
}

return manifest
