--!strict
-- Testes do liga/desliga de módulos por comando (/module enable|disable|reset).

local ModuleOverrides = require(script.Parent.ModuleOverrides)

return function(t)
	local expect = t.expect

	local function fakeStore(initial: any?, broken: boolean?)
		local store = { value = initial }
		function store.GetAsync(self: any, _key: string): any
			if broken then
				error("sem acesso ao banco")
			end
			return self.value
		end
		function store.UpdateAsync(self: any, _key: string, fn: (any) -> any): any
			if broken then
				error("sem acesso ao banco")
			end
			self.value = fn(self.value)
			return self.value
		end
		return store
	end

	t.test("o salvo vence o padrão do código; reset volta ao padrão", function()
		local store = fakeStore({ Hello = false })
		local overrides = ModuleOverrides.new(store)
		overrides.loadAsync()
		expect.deepEqual(overrides.merge({ Hello = true, Eco = true }), { Hello = false, Eco = true })
		expect.truthy(overrides.setAsync("Eco", false))
		expect.truthy(overrides.setAsync("Hello", nil))
		expect.deepEqual(store.value, { Eco = false })
		expect.deepEqual(overrides.merge({ Hello = true, Eco = true }), { Hello = true, Eco = false })
	end)

	t.test("sem banco: segue com o código e avisa quem tentou salvar", function()
		local overrides = ModuleOverrides.new(fakeStore(nil, true))
		expect.deepEqual(overrides.loadAsync(), {})
		expect.deepEqual(overrides.merge({ Hello = true }), { Hello = true })
		local ok, problem = overrides.setAsync("Hello", false)
		expect.falsy(ok)
		expect.contains(problem :: string, "sem acesso")
	end)
end
