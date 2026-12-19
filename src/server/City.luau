--!strict
-- Qual cidade este servidor roda (e em qual temporada), para os dados da cidade.
--
-- Ordem: atributos CityId/Season no Workspace (para testes) → no Studio, a cidade
-- "studio" → no lugar Lobby, nenhuma → nos servidores da Cidade, "geral-1" até o
-- registro de cidades do lobby (VOX-13) dizer qual é.
-- Temporada: 1 até o reset de temporadas existir; o atributo Season muda nos testes.

local RunService = game:GetService("RunService")

local Keys = require(script.Parent.Data.Keys)

local City = {}

export type Info = { id: string, season: number }

City.DEFAULT_SEASON = 1

-- Lugar inicial (Lobby) das duas experiências: lá não há dados de cidade.
City.LOBBY_PLACES = {
	[106045728904385] = true, -- DEV
	[129629934376998] = true, -- oficial
}

function City.current(): Info?
	local id = workspace:GetAttribute("CityId")
	local season = workspace:GetAttribute("Season")
	if not Keys.validSeason(season) then
		season = City.DEFAULT_SEASON
	end
	if Keys.validCity(id) then
		return { id = id :: string, season = season :: number }
	end
	if RunService:IsStudio() then
		return { id = "studio", season = season :: number }
	end
	if City.LOBBY_PLACES[game.PlaceId] then
		return nil
	end
	return { id = "geral-1", season = season :: number }
end

return City
