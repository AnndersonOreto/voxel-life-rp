--!strict
-- Testes do Report no servidor, com um banco e um mundo falsos: enviar com provas, limites,
-- fila, assumir, fechar com retorno a quem denunciou, e a retenção.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local manifest = require(ReplicatedStorage.Modules.Report)
	local Store = require(script.Parent.Store)

	-- Um DataStore na memória (GetAsync, SetAsync, UpdateAsync, IncrementAsync, RemoveAsync).
	local function fakeDataStore()
		local data: { [string]: any } = {}
		local store = { data = data, fail = false }
		local function check()
			if store.fail then
				error("banco fora (teste)")
			end
		end
		local function copy(value: any): any
			return if type(value) == "table" then table.clone(value) else value
		end
		function store.GetAsync(_self: any, key: string): any
			check()
			return copy(data[key])
		end
		function store.SetAsync(_self: any, key: string, value: any)
			check()
			data[key] = value
		end
		function store.UpdateAsync(_self: any, key: string, fn: (any) -> any): any
			check()
			local result = fn(copy(data[key]))
			if result ~= nil then
				data[key] = result
			end
			return result
		end
		function store.IncrementAsync(_self: any, key: string, delta: number): number
			check()
			data[key] = (data[key] or 0) + delta
			return data[key]
		end
		function store.RemoveAsync(_self: any, key: string)
			check()
			data[key] = nil
		end
		return store
	end

	local function setup()
		local Report = Helpers.requireFresh(script.Parent)
		local reporter = Helpers.fakePlayer({ Name = "Joao", UserId = 10 })
		local target = Helpers.fakePlayer({ Name = "Hacker", UserId = 20 })
		local nearby = Helpers.fakePlayer({ Name = "Vizinho", UserId = 30 })
		local far = Helpers.fakePlayer({ Name = "Longe", UserId = 40 })
		local staff = Helpers.fakePlayer({ Name = "Mod", UserId = 50 })
		local panel = { profile = function() end }
		local ctx: any = Helpers.makeContext(manifest, {
			place = "city",
			city = { id = "geral-1", season = 1 },
			panel = panel,
			audit = { records = {}, record = function() end },
		})
		local records = {}
		ctx.audit.record = function(action: string, fields: any)
			table.insert(records, { action, fields })
		end
		local dataStore = fakeDataStore()
		local world = {
			now = 100000,
			players = { reporter, target, nearby, far, staff },
			positions = {
				[reporter] = Vector3.new(0, 0, 0),
				[target] = Vector3.new(10, 0, 0),
				[nearby] = Vector3.new(30, 0, 0),
				[far] = Vector3.new(500, 0, 0),
				[staff] = Vector3.new(2000, 0, 0),
			},
			published = {},
			filterFails = false,
		}
		Report.services = {
			now = function(): number
				return world.now
			end,
			players = function(): { any }
				return world.players
			end,
			position = function(player: any): Vector3?
				return world.positions[player]
			end,
			filter = function(text: string): string?
				if world.filterFails then
					return nil
				end
				return (string.gsub(text, "palavrao", "########"))
			end,
			publish = function(message: any): boolean
				table.insert(world.published, message)
				return true
			end,
			subscribe = function(): boolean
				return true
			end,
			serverId = "aqui",
			store = Store.new({ store = dataStore }),
		}
		Report.init(ctx)
		local function run(player: any, path: string, args: any?): { any }
			return ctx.commands.run(player, path, args)
		end
		local function arg(player: any): any
			return { userId = player.UserId, name = player.Name, player = player }
		end
		return Report, ctx, world, dataStore, reporter, target, staff, run, arg, records
	end

	t.describe("Report", function()
		t.test("/report guarda o motivo, o chat filtrado dos dois, posições e quem estava perto", function()
			local _, ctx, world, dataStore, reporter, target, _, run, arg, records = setup()
			world.now = 99900
			ctx.chat.say(target, "vou te hackear palavrao")
			world.now = 99950
			ctx.chat.say(reporter, "para com isso")
			ctx.chat.say(reporter, "/report Hacker x") -- comando não conta
			world.now = 100000
			local replies = run(reporter, "report", { target = arg(target), reason = "ameaça e palavrao" })
			expect.equal(replies[1].key, "report.sent")
			expect.equal(replies[1].args.id, 1)
			local record = dataStore.data["r:1"]
			expect.equal(record.reason, "ameaça e ########")
			expect.equal(#record.evidence.chat, 2)
			expect.equal(record.evidence.chat[1].text, "vou te hackear ########")
			expect.equal(record.evidence.chat[2].who, "Joao")
			expect.deepEqual(record.evidence.targetAt, { 10, 0, 0 })
			expect.deepEqual(record.evidence.nearby, { "Vizinho" })
			expect.equal(dataStore.data.abertas["1"].targetName, "Hacker")
			-- O perfil de quem denunciou, a staff avisada aqui e nas outras cidades, o histórico.
			local section = ctx.data.global(reporter)
			expect.equal(section.lastReportAt, 100000)
			expect.equal(section.mine[1].id, 1)
			expect.equal(ctx.commands.notified[1][1], "report.view")
			expect.equal(ctx.commands.notified[1][2], "report.notify.new")
			expect.equal(world.published[1].id, 1)
			expect.equal(records[1][1], "report")
		end)

		t.test("limites: a si mesmo, 1 por minuto, a mesma pessoa, 3 abertas", function()
			local _, ctx, world, _, reporter, target, staff, run, arg = setup()
			expect.equal(run(reporter, "report", { target = arg(reporter), reason = "x" })[1].key, "report.err.self")
			run(reporter, "report", { target = arg(target), reason = "x" })
			expect.equal(run(reporter, "report", { target = arg(staff), reason = "x" })[1].key, "report.err.cooldown")
			world.now += 61
			expect.equal(run(reporter, "report", { target = arg(target), reason = "x" })[1].key, "report.err.same")
			run(reporter, "report", { target = arg(staff), reason = "x" })
			world.now += 61
			run(reporter, "report", { target = { userId = 99, name = "Outro" }, reason = "x" })
			world.now += 61
			local replies = run(reporter, "report", { target = { userId = 98, name = "Mais" }, reason = "x" })
			expect.equal(replies[1].key, "report.err.maxOpen")
			expect.equal(#ctx.data.global(reporter).mine, 3)
		end)

		t.test("denunciado fora do servidor: vai sem as mensagens e a posição dele", function()
			local _, _, _, dataStore, reporter, _, _, run = setup()
			run(reporter, "report", { target = { userId = 77, name = "Sumiu" }, reason = "roubo" })
			local proof = dataStore.data["r:1"].evidence
			expect.equal(proof.targetHere, false)
			expect.equal(proof.targetAt, nil)
		end)

		t.test("filtro fora ou banco fora: nada é gravado", function()
			local _, _, world, dataStore, reporter, target, _, run, arg = setup()
			world.filterFails = true
			expect.equal(run(reporter, "report", { target = arg(target), reason = "x" })[1].key, "report.err.filter")
			world.filterFails = false
			dataStore.fail = true
			expect.equal(run(reporter, "report", { target = arg(target), reason = "x" })[1].key, "report.err.db")
			dataStore.fail = false
			expect.equal(dataStore.data.abertas, nil)
		end)

		t.test("fila, ver, assumir e fechar; quem denunciou recebe a nota", function()
			local _, ctx, world, dataStore, reporter, target, staff, run, arg = setup()
			run(reporter, "report", { target = arg(target), reason = "fly" })
			world.now += 120
			local queue = run(staff, "reports")
			expect.equal(queue[1].key, "report.queue.header")
			expect.equal(queue[2].key, "report.queue.line")
			expect.equal(queue[2].args.ago, "2m")

			local view = run(staff, "reports view", { id = 1 })
			expect.equal(view[1].key, "report.view.header")
			expect.equal(view[3].key, "report.view.open")

			expect.equal(run(staff, "reports claim", { id = 1 })[1].key, "report.claimed")
			expect.equal(run(staff, "reports")[2].key, "report.queue.lineClaimed")
			expect.equal(dataStore.data["r:1"].status, "claimed")

			expect.equal(run(staff, "reports close", { id = 1, note = "banido" })[1].key, "report.closedDone")
			expect.equal(run(staff, "reports")[1].key, "report.queue.none")
			expect.equal(dataStore.data["r:1"].closedBy, "Mod")
			expect.equal(run(staff, "reports close", { id = 1 })[1].key, "report.err.notOpen")
			-- O retorno vai como operação no perfil (com aviso, mesmo offline).
			local sent = ctx.data.sent[1]
			expect.equal(sent.userId, 10)
			expect.equal(sent.body.op, "closed")
			expect.equal(sent.options.notice.key, "report.notice.closedNote")
			expect.equal(sent.options.notice.args.note, "banido")
		end)

		t.test("o fechamento chega ao perfil de quem denunciou", function()
			local _, ctx, _, _, reporter, target, staff, run, arg = setup()
			ctx.data.online[10] = reporter
			run(reporter, "report", { target = arg(target), reason = "fly" })
			run(staff, "reports close", { id = 1, note = "resolvido" })
			local mine = ctx.data.global(reporter).mine
			expect.equal(mine[1].status, "closed")
			expect.equal(mine[1].note, "resolvido")
			local replies = run(reporter, "myreports")
			expect.equal(replies[2].key, "report.mine.closed")
		end)

		t.test("ver uma que não existe", function()
			local _, _, _, _, _, _, staff, run = setup()
			expect.equal(run(staff, "reports view", { id = 42 })[1].key, "report.err.missing")
		end)

		t.test("retenção: apaga as fechadas antigas, uma vez por dia", function()
			local _, _, world, dataStore, reporter, target, staff, run, arg = setup()
			run(reporter, "report", { target = arg(target), reason = "x" })
			run(staff, "reports close", { id = 1 })
			local store = Store.new({ store = dataStore })
			expect.equal(store.purgeAsync(world.now + 10 * 86400, 90), 0)
			expect.equal(store.purgeAsync(world.now + 10 * 86400 + 3600, 90), nil)
			expect.equal(store.purgeAsync(world.now + 92 * 86400, 90), 1)
			expect.equal(dataStore.data["r:1"], nil)
			expect.equal(#dataStore.data.dias, 0)
		end)
	end)
end
