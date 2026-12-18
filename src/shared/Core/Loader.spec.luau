--!strict
-- Testes do carregador, com os módulos de exemplo de ServerStorage.Tests.Fixtures.Loader:
--   Economy (falha no init), Jobs (depende de Economy), Chat (falha no start),
--   Spy (depende de Chat; tenta usar Mail sem declarar), Off (desligado),
--   Wrong (nome errado), Orphan (runtime sem manifesto), CycleA/CycleB (ciclo), Ghost (depende de Missing).

local ServerStorage = game:GetService("ServerStorage")

local Loader = require(script.Parent.Loader)

return function(t)
	local expect = t.expect
	local fixtures = ServerStorage.Tests.Fixtures.Loader

	local function load(switches: { [string]: boolean }?)
		return Loader.run({
			side = "Server",
			manifests = fixtures.Manifests,
			runtimes = fixtures.Runtimes,
			switches = switches,
			publishState = false,
		})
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
end
