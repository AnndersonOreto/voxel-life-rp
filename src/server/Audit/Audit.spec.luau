--!strict
-- Testes do histórico com DataStore e relógio falsos: gravação em lotes, consulta com
-- filtros, falha do Roblox, comandos da staff, eventos de módulos e retenção.

local ServerStorage = game:GetService("ServerStorage")

local Audit = require(script.Parent)
local AuditCommands = require(script.Parent.Commands)

return function(t)
	local expect = t.expect
	local Clock = require(ServerStorage.Tests.Mocks.Clock)
	local FakeDataStoreService = require(ServerStorage.Tests.Mocks.DataStoreService)

	-- 20/12/2026 12:00 UTC
	local NOON = 1797768000

	local silent = { info = function() end, warn = function() end, error = function() end }

	local function world(config: any?)
		local clock = Clock.new(NOON)
		local service = FakeDataStoreService.new(clock.now)
		local function make(server: string)
			return Audit.new({
				store = service:GetDataStore(Audit.STORE),
				now = clock.now,
				server = server,
				city = "geral-1",
				config = config,
				log = silent,
			})
		end
		return { clock = clock, service = service, make = make, audit = make("geral-1-aaaa") }
	end

	local ana = { UserId = 1, Name = "Ana" }
	local bia = { UserId = 2, Name = "Bia" }

	t.test("grava em lotes e lê do mais novo para o mais velho", function()
		local w = world()
		w.audit.recordCommand(ana, "perm user", { target = { userId = 2, name = "Bia" }, action = "set" }, nil, "ok")
		w.clock.advance(60)
		w.audit.forModule("Economy").record("transferencia", { player = bia, target = ana, amount = 50000 })
		w.audit.flushAsync()
		expect.equal(#w.audit.buffer, 0)
		local day = os.date("!%Y-%m-%d", NOON)
		expect.truthy(w.service:peek(Audit.STORE, `{day}/geral-1-aaaa/1`))
		expect.truthy(w.service:peek(Audit.STORE, Audit.INDEX_KEY)[day])

		-- Outro servidor lê o que este gravou.
		local entries, partial = w.make("lobby-bbbb").queryAsync({ days = 1 })
		expect.falsy(partial)
		expect.equal(#entries, 2)
		expect.equal(entries[1].module, "Economy")
		expect.equal(entries[1].amount, 50000)
		expect.equal(entries[2].action, "perm user")
		expect.equal(entries[2].target, 2)
		expect.equal(entries[2].city, "geral-1")
	end)

	t.test("filtra por jogador (autor ou alvo), módulo e horário", function()
		local w = world()
		w.audit.recordCommand(ana, "kick", { target = { userId = 3, name = "Caio" } }, nil, "ok")
		w.clock.advance(3600)
		w.audit.forModule("Housing").record("venda", { player = bia, target = { UserId = 3, Name = "Caio" } })
		w.audit.flushAsync()
		expect.equal(#w.audit.queryAsync({ player = 3 }), 2)
		expect.equal(#w.audit.queryAsync({ player = 1 }), 1)
		expect.equal(#w.audit.queryAsync({ module = "staff" }), 1)
		expect.equal(#w.audit.queryAsync({ module = "housing" }), 1)
		expect.equal(#w.audit.queryAsync({ since = w.clock.now() - 60 }), 1)
	end)

	t.test("o que ainda não foi gravado também aparece na consulta", function()
		local w = world()
		w.audit.recordCommand(ana, "config set", {}, nil, "error")
		local entries = w.audit.queryAsync({})
		expect.equal(#entries, 1)
		expect.equal(entries[1].result, "error")
	end)

	t.test("Roblox fora do ar: as linhas esperam o próximo lote", function()
		local w = world()
		w.audit.recordCommand(ana, "kick", {}, nil, "ok")
		w.service:failNext("SetAsync", "502: API Services rejected request")
		w.audit.flushAsync()
		expect.equal(#w.audit.buffer, 1)
		w.audit.recordCommand(ana, "ban", {}, nil, "ok")
		w.audit.flushAsync()
		expect.equal(#w.audit.buffer, 0)
		expect.equal(#w.make("lobby-bbbb").queryAsync({}), 2)
	end)

	t.test("lote grande vira várias chaves, e linhas de dias diferentes ficam no dia certo", function()
		local w = world()
		for i = 1, Audit.PAGE_SIZE + 5 do
			w.audit.forModule("Economy").record("pagamento", { amount = i })
		end
		w.clock.advance(86400)
		w.audit.forModule("Economy").record("pagamento", { amount = 0 })
		w.audit.flushAsync()
		local reader = w.make("lobby-bbbb")
		expect.equal(#reader.queryAsync({ days = 1, limit = 1000 }), 1)
		expect.equal(#reader.queryAsync({ days = 2, limit = 1000 }), Audit.PAGE_SIZE + 6)
	end)

	t.test("comando da staff: alvo, motivo e detalhe saem dos argumentos", function()
		local w = world()
		w.audit.recordCommand(
			ana,
			"ban",
			{ target = { userId = 2, name = "Bia" }, reason = "abuso", duration = 3600 },
			"vip-1",
			"ok"
		)
		local entry = w.audit.buffer[1]
		expect.equal(entry.by, 1)
		expect.equal(entry.byName, "Ana")
		expect.equal(entry.targetName, "Bia")
		expect.equal(entry.reason, "abuso")
		expect.equal(entry.city, "vip-1")
		expect.contains(entry.detail :: string, "duration=3600")
		expect.contains(AuditCommands.format(entry), "/ban")
		expect.contains(AuditCommands.format(entry), "Ana → Bia")
	end)

	t.test("retenção: tira só os dias vencidos, uma vez por dia", function()
		local w = world({ retentionDays = 30 })
		w.audit.forModule("Economy").record("velho", {})
		w.audit.flushAsync()
		w.clock.advance(40 * 86400)
		w.audit.forModule("Economy").record("novo", {})
		w.audit.flushAsync()
		local removed = w.audit.purgeAsync()
		expect.equal(removed, 1)
		expect.equal(w.audit.purgeAsync(), 0)
		local entries = w.audit.queryAsync({ days = 7 })
		expect.equal(#entries, 1)
		expect.equal(entries[1].action, "novo")
		local oldDay = os.date("!%Y-%m-%d", NOON)
		expect.equal(w.service:peek(Audit.STORE, Audit.INDEX_KEY)[oldDay], nil)
		expect.equal(w.service:peek(Audit.STORE, Audit.DAY_INDEX_PREFIX .. oldDay), nil)
	end)

	t.test("ajuste inválido no painel fica no padrão", function()
		local w = world({ retentionDays = 1, maxQueryDays = 3 })
		expect.equal(w.audit.settings.retentionDays, 90)
		expect.equal(w.audit.settings.maxQueryDays, 3)
	end)
end
