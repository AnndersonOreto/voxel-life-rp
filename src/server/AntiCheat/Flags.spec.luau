--!strict
-- Testes da lista de sinalizações: junta repetidas, corta o detalhe e guarda só as últimas.

local Flags = require(script.Parent.Flags)

return function(t)
	local expect = t.expect

	t.test("sinalização igual em pouco tempo soma na anterior", function()
		local list = {}
		Flags.add(list, "spam", "Hello.RequestGreeting: rateLimit", 100)
		local entry = Flags.add(list, "spam", "Hello.RequestGreeting: rateLimit", 130)
		expect.equal(#list, 1)
		expect.equal(entry.count, 2)
		expect.equal(entry.firstAt, 100)
		expect.equal(entry.lastAt, 130)
	end)

	t.test("depois da janela, ou com outro detalhe, vira outra", function()
		local list = {}
		Flags.add(list, "spam", "a", 100)
		Flags.add(list, "spam", "a", 100 + Flags.MERGE_WINDOW + 1)
		Flags.add(list, "spam", "b", 100 + Flags.MERGE_WINDOW + 2)
		expect.equal(#list, 3)
	end)

	t.test("guarda só as últimas e corta detalhe comprido", function()
		local list = {}
		for index = 1, Flags.MAX + 5 do
			Flags.add(list, "speed", tostring(index), index * 1000, "geral-1", "Veiculos")
		end
		expect.equal(#list, Flags.MAX)
		expect.equal(list[1].detail, "6")
		expect.equal(list[1].city, "geral-1")
		local long = Flags.add(list, "money", string.rep("x", 500), 10 ^ 7)
		expect.equal(#long.detail, Flags.MAX_DETAIL)
	end)
end
