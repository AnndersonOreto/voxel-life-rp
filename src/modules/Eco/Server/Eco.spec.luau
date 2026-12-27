--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Helpers = require(ServerStorage.Tests.Helpers)
local Rules = require(ReplicatedStorage.Modules.Eco.Rules)
local manifest = require(ReplicatedStorage.Modules.Eco)

return function(t: any)
	local expect = t.expect

	t.describe("Eco: regras", function()
		t.test("valores inteiros, positivos e até o teto", function()
			for _, good in { 1, 500, Rules.MAX } do
				expect.truthy(Rules.valid(good))
			end
			for _, bad in { 0, -5, 1.5, 0 / 0, math.huge, Rules.MAX + 1, "10" } :: { any } do
				expect.falsy(Rules.valid(bad))
			end
		end)

		t.test("a conta nunca fica negativa nem passa do teto", function()
			local money: Rules.Money = { bank = 100, wallet = 0, history = {} }
			local entry = { at = 0, key = "x", n = 0 }
			expect.falsy(Rules.change(money, "bank", -101, entry))
			expect.falsy(Rules.change(money, "bank", Rules.MAX, entry))
			expect.falsy(Rules.move(money, "bank", 101, entry))
			expect.falsy(Rules.move(money, "wallet", 1, entry))
			expect.deepEqual(money, { bank = 100, wallet = 0, history = {} })
			expect.truthy(Rules.move(money, "bank", 100, entry))
			expect.equal(money.bank, 0)
			expect.equal(money.wallet, 100)
		end)

		t.test("o extrato guarda as mais novas", function()
			local money: Rules.Money = { bank = 0, wallet = 0, history = {} }
			for index = 1, Rules.HISTORY + 5 do
				Rules.change(money, "bank", 1, { at = index, key = "x", n = 1 })
			end
			expect.equal(#money.history, Rules.HISTORY)
			expect.equal(money.history[1].at, Rules.HISTORY + 5)
		end)

		t.test("perda ao morrer arredonda a favor do jogador", function()
			expect.equal(Rules.deathLoss(300, 50), 150)
			expect.equal(Rules.deathLoss(301, 50), 150)
			expect.equal(Rules.deathLoss(1, 50), 0)
			expect.equal(Rules.deathLoss(300, 0), 0)
			expect.equal(Rules.deathLoss(300, 100), 300)
		end)

		t.test("lista dos mais ricos em ordem, sem repetir e com limite", function()
			local list: { Rules.Rich } = {}
			for id = 1, Rules.TOP + 5 do
				Rules.rank(list, id, `J{id}`, id * 10)
			end
			expect.equal(#list, Rules.TOP)
			expect.equal(list[1].id, Rules.TOP + 5)
			Rules.rank(list, Rules.TOP + 5, "J", 0)
			expect.equal(list[1].id, Rules.TOP + 4)
			expect.equal(list[#list].id, Rules.TOP + 5)
		end)

		t.test("o campo do caixa só entende algarismos", function()
			expect.equal(Rules.typed("$1.250"), 1250)
			expect.equal(Rules.typed("$1,250"), 1250)
			expect.equal(Rules.typed("-abc"), 0)
			expect.equal(Rules.typed("99999999999999999999"), Rules.MAX)
		end)
	end)

	t.describe("Eco: regras da transferência", function()
		local function account(bank: number): any
			return { bank = bank, wallet = 0, history = {}, sent = {} }
		end
		local function out(n: number, at: number): Rules.Operation
			return { account = "bank", n = -n, at = at, key = "x", counted = true }
		end

		t.test("a hora anda: o que passou de 60 minutos deixa de contar", function()
			local money = account(5000)
			Rules.apply(money, out(1000, 0))
			Rules.apply(money, out(200, 30)) -- mesmo minuto: um item só
			Rules.apply(money, out(300, 1800))
			expect.equal(#money.sent, 2)
			expect.equal(Rules.sentInHour(money.sent, 3600), 1500)
			expect.equal(Rules.sentInHour(money.sent, 3630), 300)
			expect.equal(Rules.sentInHour(money.sent, 5400), 0)
			expect.equal(#money.sent, 0)
		end)

		t.test("desfazer devolve o dinheiro e o limite", function()
			local money = account(1000)
			Rules.apply(money, out(300, 0))
			Rules.apply(money, out(200, 120))
			local back: Rules.Operation =
				{ account = "bank", n = 400, at = 130, key = "x", counted = true, undo = true }
			expect.equal(Rules.apply(money, back), nil)
			expect.equal(money.bank, 900)
			expect.equal(Rules.sentInHour(money.sent, 130), 100)
		end)

		t.test("sem saldo ou acima do teto, nada muda", function()
			local money = account(100)
			expect.truthy(Rules.apply(money, out(101, 0)))
			expect.truthy(Rules.apply(money, { account = "bank", n = Rules.MAX, at = 0, key = "x" }))
			expect.deepEqual(money, account(100))
		end)
	end)

	t.describe("Eco: servidor", function()
		local function setup()
			local Eco = Helpers.requireFresh(script.Parent)
			local at = { position = Vector3.zero :: Vector3? }
			local point = { kind = "caixa_eletronico", fields = { ativo = true }, part = { Position = Vector3.zero } }
			local ctx: any = Helpers.makeContext(manifest, {
				markers = {
					get = function(kind: string): { any }
						return if kind == "caixa_eletronico" then { point } else {}
					end,
				},
			})
			local ana = Helpers.fakePlayer({ UserId = 1, Name = "Ana" })
			Eco.services = {
				now = function(): number
					return 1000
				end,
				position = function(): Vector3?
					return at.position
				end,
			}
			Eco.init(ctx)
			ctx.data.ready:Fire(ana)
			task.wait()
			return Eco, ctx, ana, at, point
		end

		t.test("começa com $500 no banco, uma vez só", function()
			local Eco, ctx, ana = setup()
			expect.deepEqual(Eco.get(ana), { bank = 500, wallet = 0 })
			ctx.data.ready:Fire(ana)
			task.wait()
			expect.deepEqual(Eco.get(ana), { bank = 500, wallet = 0 })
			expect.equal(ctx.net.fired[1][1], "State")
			expect.equal(ctx.net.fired[1][3].bank, 500)
		end)

		t.test("saca e deposita, por comando e pela tela", function()
			local Eco, ctx, ana = setup()
			expect.equal(ctx.commands.run(ana, "withdraw", { amount = 100 })[1].key, "eco.done.withdraw")
			expect.deepEqual(Eco.get(ana), { bank = 400, wallet = 100 })
			expect.truthy(ctx.net.handlers.Move(ana, "deposit", 30).ok)
			expect.deepEqual(Eco.get(ana), { bank = 430, wallet = 70 })
			expect.truthy(ctx.net.handlers.Move(ana, "withdraw", 0).ok) -- tudo
			expect.deepEqual(Eco.get(ana), { bank = 0, wallet = 500 })
			expect.falsy(ctx.net.handlers.Move(ana, "withdraw", 0).ok) -- nada para sacar
		end)

		t.test("o cliente não inventa dinheiro", function()
			local Eco, ctx, ana = setup()
			local move = ctx.net.handlers.Move
			for _, bad in { { "withdraw", 501 }, { "withdraw", -100 }, { "deposit", 1 }, { "give", 100 } } :: { any } do
				expect.falsy(move(ana, bad[1], bad[2]).ok)
			end
			expect.deepEqual(Eco.get(ana), { bank = 500, wallet = 0 })
		end)

		t.test("só perto de um caixa ligado, e vivo", function()
			local _, ctx, ana, at, point = setup()
			local function key(): string
				return ctx.commands.run(ana, "withdraw", { amount = 10 })[1].key
			end
			at.position = Vector3.new(40, 0, 0)
			expect.equal(key(), "eco.err.far")
			at.position = nil
			expect.equal(key(), "eco.err.far")
			at.position = Vector3.zero
			point.fields.ativo = false
			expect.equal(key(), "eco.err.far")
			point.fields.ativo = true
			expect.equal(key(), "eco.done.withdraw")
		end)

		t.test("morrer tira metade da carteira e não mexe no banco", function()
			local Eco, ctx, ana = setup()
			Eco.died(ana)
			expect.deepEqual(Eco.get(ana), { bank = 500, wallet = 0 })
			Eco.move(ana, "bank", 200)
			Eco.died(ana)
			expect.deepEqual(Eco.get(ana), { bank = 300, wallet = 100 })
			expect.equal(ctx.data.player(ana).history[1].key, "eco.entry.death")
			expect.equal(ctx.data.player(ana).history[1].n, -100)
		end)

		t.test("API: valor errado é erro de quem chamou, falta de saldo é false", function()
			local Eco, _, ana = setup()
			expect.throws(function()
				Eco.add(ana, "bank", -5, "x")
			end)
			expect.throws(function()
				Eco.take(ana, "cofre", 5, "x")
			end)
			expect.falsy(Eco.take(ana, "wallet", 5, "x"))
			expect.truthy(Eco.add(ana, "wallet", 5, "x"))
			expect.truthy(Eco.take(ana, "wallet", 5, "x"))
		end)

		t.test("com os dados carregando, nada muda", function()
			local Eco, ctx, ana = setup()
			ctx.data.unready(ana)
			expect.equal(Eco.get(ana), nil)
			expect.falsy(Eco.add(ana, "bank", 5, "x"))
			expect.equal(ctx.commands.run(ana, "balance")[1].key, "eco.err.loading")
			Eco.died(ana)
		end)

		-- Ana e Bia aqui, com $2.000 no banco de Ana. clock.now anda o relógio.
		local function pair()
			local Eco, ctx, ana = setup()
			local bia = Helpers.fakePlayer({ UserId = 2, Name = "Bia" })
			local clock = { now = 1000 }
			local where = { [ana] = Vector3.zero, [bia] = Vector3.new(5, 0, 0) } :: { [any]: Vector3? }
			Eco.services = {
				now = function(): number
					return clock.now
				end,
				position = function(player: any): Vector3?
					return where[player]
				end,
			}
			ctx.data.ready:Fire(bia)
			task.wait()
			ctx.data.online = { [1] = ana, [2] = bia }
			Eco.add(ana, "bank", 1500, "x")
			local toBia = { userId = 2, name = "Bia", player = bia }
			local function run(command: string, target: any, amount: number): any
				ctx.guard.now += 60
				return ctx.commands.run(ana, command, { target = target, amount = amount })[1]
			end
			return Eco, ctx, ana, bia, toBia, run, clock, where
		end

		t.test("/pay passa de banco para banco, com aviso e extrato dos dois lados", function()
			local Eco, ctx, ana, bia, toBia, run = pair()
			expect.equal(run("pay", toBia, 300).key, "eco.paid")
			expect.equal(Eco.get(ana).bank, 1700)
			expect.equal(Eco.get(bia).bank, 800)
			local out, into = ctx.data.player(ana).history[1], ctx.data.player(bia).history[1]
			expect.deepEqual({ out.key, out.n, out.args.name }, { "eco.entry.paid", -300, "Bia" })
			expect.deepEqual({ into.key, into.n, into.args.name }, { "eco.entry.received", 300, "Ana" })
			local notice = ctx.data.sent[#ctx.data.sent].options.notice
			expect.deepEqual(notice, { key = "eco.notice.received", args = { name = "Ana", amount = { money = 300 } } })
		end)

		t.test("limite por hora: $1.000 e depois $600 é recusado; uma hora depois, passa", function()
			local Eco, _, ana, _, toBia, run, clock = pair()
			expect.equal(run("pay", toBia, 1501).key, "eco.err.limit")
			expect.equal(run("pay", toBia, 1000).key, "eco.paid")
			clock.now += 600
			local refused = run("pay", toBia, 600)
			expect.equal(refused.key, "eco.err.limitUsed")
			expect.equal(refused.args.left, "$500")
			expect.equal(refused.args.minutes, 50)
			expect.equal(Eco.get(ana).bank, 1000)
			expect.equal(run("pay", toBia, 500).key, "eco.paid")
			clock.now += 3000
			Eco.add(ana, "bank", 100, "x")
			expect.equal(run("pay", toBia, 600).key, "eco.paid")
		end)

		t.test("em mãos: da carteira, só de perto, e fora do limite até a config ligar", function()
			local Eco, ctx, ana, bia, toBia, run, _, where = pair()
			expect.equal(run("hand", toBia, 50).key, "eco.err.wallet")
			Eco.move(ana, "bank", 2000)
			expect.equal(run("hand", toBia, 1600).key, "eco.handed")
			expect.equal(Eco.get(bia).wallet, 1600)
			where[bia] = Vector3.new(30, 0, 0)
			expect.equal(run("hand", toBia, 50).key, "eco.err.apart")
			where[bia] = nil -- morta ou sem personagem
			expect.equal(run("hand", toBia, 50).key, "eco.err.apart")
			expect.equal(run("hand", { userId = 9, name = "Longe" }, 50).key, "eco.err.apart")
			where[bia] = Vector3.zero
			ctx.config.handLimit = true
			ctx.config.transferLimit = 100
			expect.equal(run("hand", toBia, 101).key, "eco.err.limit")
			expect.equal(run("hand", toBia, 100).key, "eco.handed")
			expect.equal(run("hand", toBia, 1).key, "eco.err.limitUsed")
		end)

		t.test("quem está fora recebe ao entrar, sem perder o dinheiro inicial", function()
			local Eco, ctx, ana, _, _, run = pair()
			local caio = { userId = 3, name = "Caio" }
			expect.equal(run("pay", caio, 100).key, "eco.err.stranger") -- nunca jogou aqui
			expect.equal(Eco.get(ana).bank, 2000)
			ctx.data.stored.player[3] = { started = false, bank = 0, wallet = 0, history = {}, sent = {} }
			expect.equal(run("pay", caio, 100).key, "eco.paid.later")
			ctx.data.elsewhere[3] = true -- em outro servidor: recebe já
			expect.equal(run("pay", caio, 100).key, "eco.paid")
			expect.equal(Eco.get(ana).bank, 1800)
			local player = Helpers.fakePlayer({ UserId = 3, Name = "Caio" })
			ctx.data.deliver("player", player, ctx.data.sent[#ctx.data.sent].body)
			ctx.data.ready:Fire(player)
			task.wait()
			expect.equal(Eco.get(player).bank, 600)
		end)

		t.test("se não chega, o dinheiro e o limite voltam", function()
			local Eco, ctx, ana, bia, toBia, run = pair()
			ctx.data.player(bia).bank = Rules.MAX
			expect.equal(run("pay", toBia, 400).key, "eco.err.transfer")
			expect.equal(Eco.get(ana).bank, 2000)
			expect.equal(ctx.data.player(ana).history[1].key, "eco.entry.refund")
			expect.equal(#ctx.data.player(ana).sent, 0)
			ctx.data.peekFails = true
			expect.equal(run("pay", { userId = 3, name = "Caio" }, 100).key, "eco.err.transfer")
			expect.equal(Eco.get(ana).bank, 2000)
		end)

		t.test("pagamentos recusados não mexem em nada", function()
			local Eco, ctx, ana, bia, toBia, run = pair()
			expect.equal(run("pay", { userId = 1, name = "Ana", player = ana }, 10).key, "eco.err.self")
			expect.equal(run("pay", toBia, -10).key, "eco.err.amount")
			expect.equal(run("pay", toBia, 1.5).key, "eco.err.amount")
			expect.equal(run("pay", toBia, 2001).key, "eco.err.bank")
			expect.equal(ctx.commands.run(ana, "pay", { target = toBia, amount = 10 })[1].key, "eco.err.wait")
			ctx.data.unready(ana)
			expect.equal(run("pay", toBia, 10).key, "eco.err.loading")
			expect.equal(Eco.get(bia).bank, 500)
		end)

		t.test("/eco history mostra a conta, também de quem está fora", function()
			local _, ctx, ana, _, toBia, run = pair()
			run("pay", toBia, 300)
			local here = ctx.commands.run(ana, "eco history", { target = toBia })
			expect.equal(here[1].args.bank, "$800")
			expect.equal(here[2].args.what, "Recebido de Ana")
			expect.equal(here[2].args.amount, "$300")
			local caio = { userId = 3, name = "Caio" }
			expect.equal(ctx.commands.run(ana, "eco history", { target = caio })[1].key, "eco.err.stranger")
			ctx.data.stored.player[3] = { started = true, bank = 50, wallet = 7, history = {}, sent = {} }
			expect.equal(ctx.commands.run(ana, "eco history", { target = caio })[2].key, "eco.history.empty")
			run("pay", caio, 100) -- ainda na fila dele, mas já aparece
			local away = ctx.commands.run(ana, "eco history", { target = caio })
			expect.deepEqual({ away[1].args.bank, away[1].args.wallet, #away }, { "$150", "$7", 2 })
			ctx.data.peekFails = true
			expect.equal(ctx.commands.run(ana, "eco history", { target = caio })[1].key, "eco.err.lookup")
		end)

		t.test("/eco top soma banco e carteira", function()
			local Eco, ctx, ana = setup()
			local bia = Helpers.fakePlayer({ UserId = 2, Name = "Bia" })
			ctx.data.ready:Fire(bia)
			task.wait()
			Eco.add(bia, "wallet", 50, "x")
			local replies = ctx.commands.run(ana, "eco top")
			expect.equal(#replies, 3)
			expect.equal(replies[2].args.name, "Bia")
			expect.equal(replies[3].args.name, "Ana")
		end)
	end)
end
