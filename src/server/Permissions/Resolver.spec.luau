--!strict
-- Testes do resolvedor: herança, ordem dos grupos, negação, temporárias e limites.

local Resolver = require(script.Parent.Resolver)

return function(t)
	local expect = t.expect

	local DEFAULTS = {
		default = { ["hello.use"] = true },
		moderador = { ["staff.kick"] = true },
		administrador = { ["eco.give"] = true },
	}

	local function state(groups: { [string]: number }?, nodes: { [string]: any }?): Resolver.State
		return { groups = groups or {}, nodes = nodes or {} }
	end

	local function check(catalog, s, node, now, extra)
		local direct = Resolver.directGroups(catalog, s, now or 100, extra)
		return Resolver.check(catalog, s, Resolver.chain(catalog, direct), node, now or 100)
	end

	t.test("só cargo maior age sobre cargo menor; o dono sobre todos e só o dono sobre o dono", function()
		expect.equal(Resolver.outranks(40, false, 20, false), true)
		expect.equal(Resolver.outranks(40, false, 40, false), false)
		expect.equal(Resolver.outranks(20, false, 40, false), false)
		expect.equal(Resolver.outranks(100, true, 100, false), true)
		expect.equal(Resolver.outranks(80, false, 100, true), false)
		expect.equal(Resolver.outranks(100, true, 100, true), true)
	end)

	t.test("herança da staff: coordenador tem o do moderador e do default", function()
		local catalog = Resolver.buildCatalog(DEFAULTS)
		local direct = Resolver.directGroups(catalog, state({ coordenador = 0 }), 100)
		expect.deepEqual(direct, { "coordenador", "default" })
		expect.deepEqual(Resolver.chain(catalog, direct), { "coordenador", "moderador", "ajudante", "default" })
		local s = state({ coordenador = 0 })
		expect.deepEqual(check(catalog, s, "staff.kick"), { value = true, source = "moderador", entry = "staff.kick" })
		expect.equal(check(catalog, s, "hello.use").value, true)
		expect.equal(check(catalog, s, "eco.give").value, false)
	end)

	t.test("dono tem tudo pelo curinga", function()
		local catalog = Resolver.buildCatalog(DEFAULTS)
		local verdict = check(catalog, state(), "qualquer.coisa", 100, { "dono" })
		expect.deepEqual(verdict, { value = true, source = "dono", entry = "*" })
	end)

	t.test("permissão do jogador vence a do grupo, e false nega", function()
		local catalog = Resolver.buildCatalog(DEFAULTS)
		local s = state({ administrador = 0 }, { ["eco.give"] = { value = false, expires = 0 } })
		expect.deepEqual(check(catalog, s, "eco.give"), { value = false, source = "jogador", entry = "eco.give" })
	end)

	t.test("ajuste da staff no grupo vence o padrão do módulo", function()
		local catalog = Resolver.buildCatalog(DEFAULTS, {
			custom = {},
			nodes = { moderador = { ["staff.kick"] = false } },
		})
		expect.equal(check(catalog, state({ moderador = 0 }), "staff.kick").value, false)
	end)

	t.test("grupo e nó temporários valem até vencer", function()
		local catalog = Resolver.buildCatalog(DEFAULTS)
		local s = state({ moderador = 150 }, { ["eco.give"] = { value = true, expires = 120 } })
		expect.equal(check(catalog, s, "staff.kick", 100).value, true)
		expect.equal(check(catalog, s, "eco.give", 100).value, true)
		expect.equal(check(catalog, s, "eco.give", 130).value, false)
		expect.equal(check(catalog, s, "staff.kick", 160).value, false)
		expect.equal(Resolver.nextExpiry(s), 120)
		expect.truthy(Resolver.purge(s, 130))
		expect.deepEqual(s, state({ moderador = 150 }))
		expect.falsy(Resolver.purge(s, 140))
	end)

	t.test("grupo desconhecido é ignorado", function()
		local catalog = Resolver.buildCatalog(DEFAULTS)
		expect.deepEqual(Resolver.directGroups(catalog, state({ sumiu = 0 }), 100), { "default" })
	end)

	t.test("limites: vale o maior entre os grupos", function()
		local catalog = Resolver.buildCatalog(DEFAULTS)
		local function limit(group)
			local chain = Resolver.chain(catalog, Resolver.directGroups(catalog, state({ [group] = 0 }), 100))
			return Resolver.meta(catalog, chain, "staff.tempban.max")
		end
		expect.equal(limit("ajudante"), nil)
		expect.equal(limit("moderador"), 86400)
		expect.equal(limit("coordenador"), 30 * 86400)
		expect.equal(limit("administrador"), math.huge)
	end)

	t.test("grupo de cargo e grupo criado entram no catálogo", function()
		local catalog = Resolver.buildCatalog(DEFAULTS, {
			custom = { streamer = { weight = 11, parents = { "vip" } } },
			nodes = { streamer = { ["chat.color"] = true } },
		}, {
			["pm.comandante"] = { weight = 5, parents = {}, nodes = { ["pm.fire"] = true } },
		})
		expect.truthy(catalog.streamer and not catalog.streamer.standard)
		expect.truthy(catalog["pm.comandante"].role)
		local s = state({ streamer = 0 })
		expect.equal(check(catalog, s, "chat.color").value, true)
		expect.equal(check(catalog, s, "pm.fire", 100, { "pm.comandante" }).value, true)
		expect.deepEqual(
			Resolver.chain(catalog, Resolver.directGroups(catalog, s, 100)),
			{ "streamer", "vip", "default" }
		)
	end)
end
