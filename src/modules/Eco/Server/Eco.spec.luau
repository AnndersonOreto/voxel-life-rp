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
