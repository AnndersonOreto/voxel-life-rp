--!strict
-- Testes do carregador, com os módulos de exemplo de ServerStorage.Tests.Fixtures.Loader:
--   Economy (falha no init), Jobs (depende de Economy), Chat (falha no start),
--   Spy (depende de Chat; tenta usar Mail sem declarar), Off (desligado),
--   Wrong (nome errado), Orphan (runtime sem manifesto), CycleA/CycleB (ciclo), Ghost (depende de Missing),
--   Tuned (configuração com regras), BadRules (ConfigRules com erro) e LobbyOnly (só no Lobby).

local ServerStorage = game:GetService("ServerStorage")

local Loader = require(script.Parent.Loader)

return function(t)
	local expect = t.expect
	local fixtures = ServerStorage.Tests.Fixtures.Loader

	local Helpers = require(ServerStorage.Tests.Helpers)

	local function load(switches: { [string]: boolean }?, configSource: any?)
		return Loader.run({
			side = "Server",
			manifests = fixtures.Manifests,
			runtimes = fixtures.Runtimes,
			switches = switches,
			publishState = false,
			configSource = configSource,
		})
	end

	local function tuned(): any
		return require(fixtures.Runtimes.Tuned)
	end

	-- Um erro no init marca só aquele módulo como "failed", com o motivo.
	t.test("isola erro no init", function()
		local registry = load()
		expect.equal(registry.status.Economy, "failed")
		expect.contains(registry.reasons.Economy, "banco fora do ar")
	end)

	-- Quem depende de um módulo com falha não carrega e diz qual dependência faltou.
	t.test("dependente de módulo com falha não carrega", function()
		local registry = load()
		expect.equal(registry.status.Jobs, "dependencyUnavailable")
		expect.equal(registry.reasons.Jobs, "Economy")
	end)

	-- Um erro no start também marca o módulo como "failed".
	t.test("isola erro no start", function()
		local registry = load()
		expect.equal(registry.status.Chat, "failed")
		expect.contains(registry.reasons.Chat, "start quebrou")
	end)

	-- Um módulo pode usar a API de uma dependência declarada.
	t.test("getModule entrega dependência declarada", function()
		local registry = load()
		expect.equal(registry.status.Spy, "loaded")
		local spy = registry.getModule("Spy") :: any
		expect.truthy(spy.chat and spy.chat.ready)
	end)

	-- Usar um módulo sem declarar em dependencies é bloqueado.
	t.test("getModule bloqueia módulo não declarado", function()
		local registry = load()
		local spy = registry.getModule("Spy") :: any
		expect.falsy(spy.mailAllowed)
	end)

	-- Manifesto com nome diferente da pasta, ou runtime sem manifesto, ficam "invalid".
	t.test("aponta manifesto inválido e runtime sem manifesto", function()
		local registry = load()
		expect.equal(registry.status.Wrong, "invalid")
		expect.equal(registry.status.Orphan, "invalid")
	end)

	-- enabled = false no manifesto desliga; ModuleSwitches vence o manifesto.
	t.test("respeita enabled e ModuleSwitches", function()
		expect.equal(load().status.Off, "disabled")
		expect.equal(load({ Off = true }).status.Off, "loaded")
		expect.equal(load({ Mail = false }).status.Mail, "disabled")
	end)

	-- Places: cada módulo só roda nos lugares que declarou (padrão: só na Cidade).
	t.test("respeita os lugares do módulo", function()
		local function at(place: string)
			return Loader.run({
				side = "Server",
				manifests = fixtures.Manifests,
				runtimes = fixtures.Runtimes,
				publishState = false,
				place = place :: any,
			})
		end
		local city = at("city")
		expect.equal(city.status.LobbyOnly, "disabled")
		expect.equal(city.reasons.LobbyOnly, "só roda no Lobby")
		expect.equal(city.status.Mail, "loaded")
		local lobby = at("lobby")
		expect.equal(lobby.status.LobbyOnly, "loaded")
		expect.equal(lobby.status.Mail, "disabled")
		expect.equal(lobby.reasons.Mail, "não roda no Lobby")
		expect.equal(load().status.LobbyOnly, "loaded")
	end)

	-- Ciclos e dependências ausentes chegam do grafo até o registro.
	t.test("aponta ciclo e dependência ausente", function()
		local registry = load()
		expect.equal(registry.status.CycleA, "cycle")
		expect.equal(registry.status.CycleB, "cycle")
		expect.equal(registry.status.Ghost, "missingDependency")
	end)

	-- Módulos sem problema carregam mesmo com vizinhos quebrados.
	t.test("os outros seguem carregando", function()
		local registry = load()
		expect.equal(registry.status.Mail, "loaded")
	end)

	t.describe("configuração", function()
		-- Os ajustes já valem no init do módulo.
		t.test("aplica ajustes no início", function()
			local registry = load(nil, Helpers.fakeConfigSource({ Tuned = { price = 50 } }))
			expect.equal(registry.config.get("Tuned").price, 50)
			expect.equal(tuned().priceAtInit, 50)
		end)

		-- Ajuste inválido não derruba o módulo: fica o padrão.
		t.test("ajuste inválido mantém o padrão", function()
			local registry = load(nil, Helpers.fakeConfigSource({ Tuned = { price = 500, mode = "x", nope = 1 } }))
			expect.equal(registry.status.Tuned, "loaded")
			expect.deepEqual(registry.config.get("Tuned"), { price = 10, mode = "normal", secret = 7, slots = 4 })
		end)

		-- Um ajuste novo muda ctx.config no lugar e avisa o módulo com as chaves.
		t.test("muda ao vivo e avisa o módulo", function()
			local source = Helpers.fakeConfigSource()
			load(nil, source)
			local config = tuned().ctx.config
			source.data.Tuned = { price = 20 }
			source.changed:Fire()
			expect.equal(config.price, 20)
			expect.deepEqual(tuned().changes, { { "price" } })
		end)

		-- Valor com restart não muda com o servidor rodando.
		t.test("restart não muda ao vivo", function()
			local source = Helpers.fakeConfigSource()
			local registry = load(nil, source)
			source.data.Tuned = { slots = 9 }
			source.changed:Fire()
			expect.equal(registry.config.get("Tuned").slots, 4)
		end)

		-- config.set confere o valor antes de aceitar.
		t.test("config.set valida e aplica", function()
			local registry = load(nil, Helpers.fakeConfigSource())
			expect.truthy(registry.config.set("Tuned", "price", 30))
			expect.equal(registry.config.get("Tuned").price, 30)
			local ok, reason = registry.config.set("Tuned", "price", -1)
			expect.falsy(ok)
			expect.contains(reason, "no mínimo 0")
			expect.falsy(registry.config.set("Tuned", "nope", 1))
			expect.falsy(registry.config.set("Off", "x", 1))
		end)

		-- config.clear e config.reload passam pela fonte.
		t.test("config.clear e reload", function()
			local source = Helpers.fakeConfigSource()
			local registry = load(nil, source)
			registry.config.set("Tuned", "price", 30)
			registry.config.clear("Tuned")
			expect.equal(registry.config.get("Tuned").price, 10)
			registry.config.reload()
			expect.equal(source.refreshes, 1)
		end)

		-- Sem fonte de configuração, os comandos avisam em vez de quebrar.
		t.test("sem fonte só valem os padrões", function()
			local registry = load()
			expect.equal(registry.config.get("Tuned").price, 10)
			local ok, reason = registry.config.set("Tuned", "price", 30)
			expect.falsy(ok)
			expect.contains(reason, "não tem configuração ao vivo")
		end)

		-- ConfigRules com erro deixa o módulo inválido, com o motivo.
		t.test("ConfigRules com erro invalida o módulo", function()
			local registry = load()
			expect.equal(registry.status.BadRules, "invalid")
			expect.contains(registry.reasons.BadRules, "maior que max")
		end)
	end)
end
