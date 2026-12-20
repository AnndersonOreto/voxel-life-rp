--!strict
-- Testes das regras das cidades: lista, requisitos, ordem da fila e quando ir direto.

local Rules = require(script.Parent.Rules)

return function(t)
	local expect = t.expect

	local GENERAL = { id = "geral-1", kind = "general" } :: Rules.CityDef
	local EXPERIENCED = { id = "experientes-1", kind = "experienced" } :: Rules.CityDef
	local VIP = { id = "vip-1", kind = "vip" } :: Rules.CityDef

	t.test("lista só as cidades válidas", function()
		local list, problems = Rules.cityList({
			GENERAL,
			{ id = "Errada", kind = "general" },
			{ id = "x-1", kind = "praia" },
			GENERAL,
		})
		expect.deepEqual(list, { GENERAL })
		expect.equal(#problems, 3)
	end)

	t.test("requisitos: VIP, horas e staff", function()
		local regular = { hours = 10, vip = false, bypass = false }
		expect.equal(Rules.requirement(GENERAL, regular, 50), nil)
		expect.equal(Rules.requirement(VIP, regular, 50), "cities.need.vip")
		local key, args = Rules.requirement(EXPERIENCED, regular, 50)
		expect.equal(key, "cities.need.hours")
		expect.deepEqual(args, { hours = 50, have = 10 })
		expect.equal(Rules.requirement(EXPERIENCED, { hours = 50, vip = false, bypass = false }, 50), nil)
		expect.equal(Rules.requirement(VIP, { hours = 0, vip = false, bypass = true }, 50), nil)
	end)

	t.test("VIP sempre antes; dentro do grupo, quem chegou antes", function()
		expect.truthy(Rules.sortKey(true, 2000) < Rules.sortKey(false, 1000))
		expect.truthy(Rules.sortKey(false, 1000) < Rules.sortKey(false, 1001))
		expect.truthy(Rules.SKIP_KEY < Rules.sortKey(true, 0))
	end)

	t.test("direto com vaga ou cidade desligada; fila se lotada ou com gente esperando", function()
		local now = 1000
		expect.equal(Rules.decide(nil, now, 20), "direct")
		expect.equal(Rules.decide({ players = 50, max = 50, at = now - 30 }, now, 20), "direct")
		expect.equal(Rules.decide({ players = 10, max = 50, at = now }, now, 20), "direct")
		expect.equal(Rules.decide({ players = 49, max = 50, at = now, pending = 1 }, now, 20), "queue")
		expect.equal(Rules.decide({ players = 10, max = 50, at = now, queueSize = 40 }, now, 20), "queue")
	end)

	t.test("posição na fila e nome mostrado", function()
		expect.equal(Rules.position({ players = 50, max = 50, at = 0, queue = { 7, 3 } }, 3), 2)
		expect.equal(Rules.position(nil, 3), nil)
		expect.equal(Rules.number("experientes-12"), "12")
	end)
end
