--!strict
-- Onde este servidor está: no Lobby ou numa Cidade, e qual cidade (e temporada).
--
-- Lugar: pelo PlaceId (os lugares Lobby e Cidade de cada experiência). Um lugar que não é
-- nenhum dos dois (um arquivo local, um teste) conta como Cidade.
--
-- Cidade, nesta ordem:
--   1. atributos CityId/Season no Workspace (testes);
--   2. servidor reservado: o PrivateServerId leva à cidade pelo registro (o Lobby grava
--      os dois sentidos ao criar o servidor da cidade; veja src/modules/Cities);
--   3. no Studio, "studio";
--   4. servidor público da Cidade (não deveria existir com o acesso seguro): "geral-1".
-- Temporada: a do banco (chave "temporada:<id>", que o /season reset aumenta); 1 se não há.
-- O atributo Season vence (testes). No Studio, a cidade "studio" fica na temporada 1.

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Keys = require(script.Parent.Data.Keys)

local City = {}

export type Info = { id: string, season: number }
export type Place = "lobby" | "city"

City.DEFAULT_SEASON = 1

-- Banco com o servidor reservado de cada cidade (chave "cidade:<id>") e o caminho de volta
-- (chave "servidor:<PrivateServerId>" -> id da cidade).
City.STORE = "Cidades"

-- Lugares de cada experiência (GameId = ID da experiência).
City.PLACES = {
	[10789906154] = { lobby = 106045728904385, city = 108817727480495 }, -- DEV
	[10775558128] = { lobby = 129629934376998, city = 90574132654458 }, -- oficial
}

-- Lugar inicial (Lobby) das duas experiências.
City.LOBBY_PLACES = {
	[106045728904385] = true, -- DEV
	[129629934376998] = true, -- oficial
}

export type Environment = {
	placeId: number,
	gameId: number,
	privateServerId: string,
	studio: boolean,
	attributes: { CityId: any, Season: any },
	-- Lê uma chave do banco das cidades (pode esperar). nil se não existe ou falhou.
	lookup: (key: string) -> any,
}

local function realEnvironment(): Environment
	return {
		placeId = game.PlaceId,
		gameId = game.GameId,
		privateServerId = game.PrivateServerId,
		studio = RunService:IsStudio(),
		attributes = { CityId = workspace:GetAttribute("CityId"), Season = workspace:GetAttribute("Season") },
		lookup = function(key: string): any
			for attempt = 1, 3 do
				local ok, value = pcall(function()
					return DataStoreService:GetDataStore(City.STORE):GetAsync(key)
				end)
				if ok then
					return value
				end
				warn(`[City] não consegui ler {key} (tentativa {attempt}): {value}`)
				task.wait(attempt)
			end
			return nil
		end,
	}
end

function City.serverKey(privateServerId: string): string
	return "servidor:" .. privateServerId
end

function City.cityKey(cityId: string): string
	return "cidade:" .. cityId
end

function City.seasonKey(cityId: string): string
	return "temporada:" .. cityId
end

-- "lobby" ou "city".
function City.place(env: Environment?): Place
	local environment = env or realEnvironment()
	return if City.LOBBY_PLACES[environment.placeId] then "lobby" else "city"
end

-- Os lugares Lobby e Cidade desta experiência (nil fora das duas experiências, como num arquivo local).
function City.placesOf(gameId: number?): { lobby: number, city: number }?
	return City.PLACES[gameId or game.GameId]
end

-- A cidade deste servidor, ou nil no Lobby. Pode esperar (lê o banco num servidor reservado).
function City.current(env: Environment?): Info?
	local environment = env or realEnvironment()
	local forced = environment.attributes.Season
	local season = if Keys.validSeason(forced) then forced :: number else City.DEFAULT_SEASON
	if City.place(environment) == "lobby" then
		return nil
	end
	local id = environment.attributes.CityId
	if Keys.validCity(id) then
		return { id = id :: string, season = season }
	end
	-- A temporada guardada da cidade (o atributo vence).
	local function seasonOf(cityId: string): number
		if Keys.validSeason(forced) then
			return season
		end
		local stored = environment.lookup(City.seasonKey(cityId))
		return if Keys.validSeason(stored) then stored :: number else City.DEFAULT_SEASON
	end
	if environment.privateServerId ~= "" then
		local found = environment.lookup(City.serverKey(environment.privateServerId))
		if Keys.validCity(found) then
			return { id = found :: string, season = seasonOf(found) }
		end
		warn(`[City] servidor reservado {environment.privateServerId} sem cidade no registro`)
	end
	if environment.studio then
		return { id = "studio", season = season }
	end
	return { id = "geral-1", season = seasonOf("geral-1") }
end

return City
