--!strict
-- Testes dos nós de permissão: formato, curingas e o mais específico primeiro.

local Nodes = require(script.Parent.Nodes)

return function(t)
	local expect = t.expect

	t.test("formato dos nós", function()
		expect.truthy(Nodes.valid("eco.give"))
		expect.truthy(Nodes.valid("eco.give.others"))
		expect.truthy(Nodes.valid("eco.*"))
		expect.truthy(Nodes.valid("*"))
		expect.falsy(Nodes.valid("Eco.give"))
		expect.falsy(Nodes.valid("eco..give"))
		expect.falsy(Nodes.valid("eco.*.give"))
		expect.falsy(Nodes.valid(""))
		expect.falsy(Nodes.valid(nil))
	end)

	t.test("do mais específico para o mais geral", function()
		expect.deepEqual(Nodes.candidates("eco.give.others"), { "eco.give.others", "eco.give.*", "eco.*", "*" })
		expect.deepEqual(Nodes.candidates("eco.*"), { "eco.*", "*" })
		expect.deepEqual(Nodes.candidates("*"), { "*" })
	end)

	t.test("o nó exato vence o curinga, e false nega", function()
		local entries = { ["eco.*"] = true, ["eco.give"] = false }
		expect.deepEqual({ Nodes.lookup(entries, "eco.give") }, { false, "eco.give" })
		expect.deepEqual({ Nodes.lookup(entries, "eco.take") }, { true, "eco.*" })
		expect.deepEqual({ Nodes.lookup(entries, "eco.give.others") }, { true, "eco.*" })
		expect.equal(Nodes.lookup(entries, "job.set"), nil)
	end)
end
