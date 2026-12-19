--!strict
-- Nomes dos bancos (DataStores) e das chaves de cada escopo de dados.
--
-- Todas as chaves de jogador levam o ID do usuário num formato fixo, para o Roblox
-- conseguir apagar os dados sozinho num pedido de exclusão (RTBF). Modelos para
-- cadastrar no Creator Hub → Data stores manager → RTBF Deletion:
--   Standard Key        banco "Jogador", chave "User_{UserId}" (escopo global)
--   Standard Data Store "JogadorCidade_{UserId}"

local Keys = {}

export type Scope = "global" | "player" | "city"

Keys.SCOPES = { "global", "player", "city" } :: { Scope }

Keys.GLOBAL_STORE = "Jogador"
Keys.PLAYER_STORE_PREFIX = "JogadorCidade_"
Keys.CITY_STORE = "Cidade"

-- Limite do Roblox/ProfileStore para nomes de banco e de chave.
Keys.MAX_LENGTH = 50

-- Cidade válida: letras minúsculas, números e hífen ("geral-1", "vip-1", "studio").
function Keys.validCity(cityId: any): boolean
	return type(cityId) == "string" and #cityId > 0 and #cityId <= 24 and string.match(cityId, "^[a-z0-9%-]+$") ~= nil
end

function Keys.validSeason(season: any): boolean
	return type(season) == "number" and season >= 1 and season % 1 == 0 and season < 10000
end

function Keys.validUser(userId: any): boolean
	return type(userId) == "number" and userId % 1 == 0 and userId ~= 0
end

-- "geral-1" na temporada 1 -> "geral-1_T1".
function Keys.cityKey(cityId: string, season: number): string
	assert(Keys.validCity(cityId), `cidade inválida: {tostring(cityId)}`)
	assert(Keys.validSeason(season), `temporada inválida: {tostring(season)}`)
	return `{cityId}_T{season}`
end

-- Banco e chave de um escopo. userId é obrigatório para "global" e "player";
-- cityId e season, para "player" e "city".
function Keys.locate(scope: Scope, userId: number?, cityId: string?, season: number?): (string, string)
	if scope == "global" then
		assert(Keys.validUser(userId), `usuário inválido: {tostring(userId)}`)
		return Keys.GLOBAL_STORE, `User_{userId}`
	elseif scope == "player" then
		assert(Keys.validUser(userId), `usuário inválido: {tostring(userId)}`)
		return `{Keys.PLAYER_STORE_PREFIX}{userId}`, Keys.cityKey(cityId :: string, season :: number)
	elseif scope == "city" then
		return Keys.CITY_STORE, Keys.cityKey(cityId :: string, season :: number)
	end
	error(`escopo desconhecido: {tostring(scope)}`)
end

return Keys
