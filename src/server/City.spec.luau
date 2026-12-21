--!strict
-- Testes de onde o servidor está: Lobby ou Cidade, e qual cidade.

local City = require(script.Parent.City)

return function(t)
	local expect = t.expect

	local DEV = 10789906154

	local function env(fields: { [string]: any }): any
		local environment = {
			placeId = 108817727480495,
			gameId = DEV,
			privateServerId = "",
			studio = false,
			attributes = {},
			stored = {},
		}
		for key, value in fields do
			environment[key] = value
		end
		environment.lookup = function(key: string): any
			return environment.stored[key]
		end
		return environment
	end

	t.test("o lugar Lobby não tem cidade", function()
		local lobby = env({ placeId = 106045728904385, studio = true })
		expect.equal(City.place(lobby), "lobby")
		expect.equal(City.current(lobby), nil)
	end)

	t.test("servidor reservado acha a cidade pelo registro", function()
		local server = env({ privateServerId = "abc", stored = { ["servidor:abc"] = "vip-1" } })
		expect.equal(City.place(server), "city")
		expect.deepEqual(City.current(server), { id = "vip-1", season = 1 })
	end)

	t.test("atributos vencem; Studio sem servidor reservado é a cidade studio", function()
		expect.deepEqual(
			City.current(env({ attributes = { CityId = "teste-1", Season = 3 } })),
			{ id = "teste-1", season = 3 }
		)
		expect.deepEqual(City.current(env({ studio = true })), { id = "studio", season = 1 })
		expect.deepEqual(City.current(env({})), { id = "geral-1", season = 1 })
	end)

	t.test("a temporada vem do banco (o atributo vence)", function()
		local stored = { ["servidor:abc"] = "geral-1", ["temporada:geral-1"] = 4 }
		expect.deepEqual(
			City.current(env({ privateServerId = "abc", stored = stored })),
			{ id = "geral-1", season = 4 }
		)
		expect.deepEqual(
			City.current(env({ privateServerId = "abc", stored = stored, attributes = { Season = 2 } })),
			{ id = "geral-1", season = 2 }
		)
		local broken = { ["servidor:abc"] = "geral-1", ["temporada:geral-1"] = "x" }
		expect.deepEqual(
			City.current(env({ privateServerId = "abc", stored = broken })),
			{ id = "geral-1", season = 1 }
		)
	end)

	t.test("lugares de cada experiência", function()
		expect.deepEqual(City.placesOf(DEV), { lobby = 106045728904385, city = 108817727480495 })
		expect.equal(City.placesOf(1), nil)
	end)
end
