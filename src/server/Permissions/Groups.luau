--!strict
-- Grupos padrão, limites por cargo de staff e o dono do jogo.
--
-- Herança (cada um tem tudo do anterior):
--   jogadores: default → vip
--   staff:     default → ajudante → moderador → coordenador → administrador → dono
-- Todo jogador está sempre no default. Os módulos dizem no manifesto qual é o menor
-- grupo que recebe cada permissão (Permissions[nó].default).

local Groups = {}

export type Definition = {
	weight: number,
	parents: { string },
	-- Permissões próprias do grupo (as dos módulos e as ajustadas pela staff entram por cima).
	nodes: { [string]: boolean }?,
	-- Limites numéricos (ex.: tempo máximo de punição, em segundos).
	meta: { [string]: number }?,
	-- Grupo de cargo/profissão: ligado e desligado pelos módulos, não pela staff.
	role: boolean?,
}

local MINUTE, HOUR, DAY = 60, 3600, 86400

-- Contas que são sempre dono (ID do Roblox), em qualquer cidade e servidor.
Groups.OWNER_IDS = {
	[35339538] = true, -- Chumiga
}

Groups.DEFAULT = "default"
Groups.OWNER = "dono"

-- Ordem dos cargos de staff, do menor para o maior.
Groups.STAFF = { "ajudante", "moderador", "coordenador", "administrador", "dono" }

-- Limites por cargo (suposição do Brief › Limites por cargo de staff). Vale o maior
-- entre os grupos do jogador.
--   staff.mute.max     tempo máximo de mute/tempmute
--   staff.jail.max     tempo máximo de prisão federal
--   staff.tempban.max  tempo máximo de tempban (math.huge = sem limite)
Groups.STANDARD = {
	default = { weight = 0, parents = {} },
	vip = { weight = 10, parents = { "default" } },
	ajudante = {
		weight = 20,
		parents = { "default" },
		meta = { ["staff.mute.max"] = 30 * MINUTE },
	},
	moderador = {
		weight = 40,
		parents = { "ajudante" },
		meta = {
			["staff.mute.max"] = DAY,
			["staff.jail.max"] = 60 * MINUTE,
			["staff.tempban.max"] = 24 * HOUR,
		},
	},
	coordenador = {
		weight = 60,
		parents = { "moderador" },
		meta = { ["staff.tempban.max"] = 30 * DAY },
	},
	administrador = {
		weight = 80,
		parents = { "coordenador" },
		meta = {
			["staff.mute.max"] = math.huge,
			["staff.jail.max"] = math.huge,
			["staff.tempban.max"] = math.huge,
		},
	},
	dono = {
		weight = 100,
		parents = { "administrador" },
		nodes = { ["*"] = true },
	},
} :: { [string]: Definition }

-- Nome de grupo válido: letras minúsculas, números, _ e ponto (grupos de cargo: "pm.comandante").
function Groups.validName(name: any): boolean
	return type(name) == "string" and #name > 0 and #name <= 40 and string.match(name, "^[a-z0-9_%.]+$") ~= nil
end

function Groups.isStandard(name: string): boolean
	return Groups.STANDARD[name] ~= nil
end

return Groups
