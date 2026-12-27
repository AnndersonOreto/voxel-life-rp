--!strict
-- Testes do Cash (VOX-42): pacotes, compras na loja, tempo dos efeitos, liga/desliga e staff.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Goods = require(ReplicatedStorage.Modules.Cash.Goods)
	local Items = require(ReplicatedStorage.Modules.Inventory.Items)
	local Rules = require(ReplicatedStorage.Modules.Cash.Rules)
	local manifest = require(ReplicatedStorage.Modules.Cash) :: any

	local function setup(saved: any?)
		local Cash = Helpers.requireFresh(script.Parent)
		local ana = Helpers.fakePlayer({ UserId = 1, Name = "Ana" })
		local world = {
			now = 1000,
			life = 40,
			boosts = {} :: { number },
			stored = saved,
			fails = false,
			room = 1,
			bag = {} :: { [string]: number },
			defined = {} :: { [string]: any },
			uses = {} :: { [string]: any },
			checks = {} :: { [string]: any },
		}
		local vitals = {
			setStaminaBoost = function(_: any, times: number)
				table.insert(world.boosts, times)
			end,
			heal = function(_: any, amount: number): boolean
				if world.life >= 100 then
					return false
				end
				world.life = math.min(100, world.life + amount)
				return true
			end,
		}
		local inventory = {
			room = function(): number
				return world.room
			end,
			give = function(_: any, id: string, amount: number): number
				world.bag[id] = (world.bag[id] or 0) + amount
				return 0
			end,
			define = function(id: string, item: any)
				expect.equal(Items.check(id, item), nil)
				world.defined[id] = item
			end,
			onUse = function(id: string, use: any, options: any)
				world.uses[id] = use
				world.checks[id] = options and options.check
			end,
		}
		local ctx: any = Helpers.makeContext(manifest, {
			getModule = function(name: string)
				return if name == "Inventory" then inventory else vitals
			end,
		})
		Cash.services = {
			now = function()
				return world.now
			end,
			players = function()
				return { ana }
			end,
			store = {
				GetAsync = function()
					if world.fails then
						error("fora")
					end
					return world.stored
				end,
				UpdateAsync = function(_: any, _key: string, fn: any)
					if world.fails then
						error("fora")
					end
					world.stored = fn(world.stored)
					return world.stored
				end,
			},
		}
		ctx.data.online[1] = ana
		Cash.init(ctx)
		return Cash, ctx, ana, world
	end

	local function target(player: any): any
		return { name = player.Name, userId = player.UserId, player = player }
	end

	t.describe("contas", function()
		t.test("nunca fica negativo nem passa do teto, e guarda as últimas movimentações", function()
			local section = { cash = 10, history = {}, effects = {}, used = {} } :: any
			expect.falsy(Rules.apply(section, { n = -11, at = 1, key = "x" }))
			expect.falsy(Rules.apply(section, { n = Rules.MAX, at = 1, key = "x" }))
			expect.equal(#section.history, 0)
			expect.truthy(Rules.apply(section, { n = -11, at = 1, key = "x", upTo = true }))
			expect.equal(section.cash, 0)
			expect.equal(section.history[1].n, -10)
			for index = 1, 60 do
				Rules.apply(section, { n = 1, at = index, key = "x" })
			end
			expect.equal(#section.history, Rules.HISTORY)
			expect.equal(section.history[1].at, 60)
		end)

		t.test("relógio e espera", function()
			expect.equal(Rules.clock(754), "12:34")
			expect.equal(Rules.clock(0.2), "0:01")
			expect.equal(Rules.clock(3661), "1:01:01")
			expect.equal(Rules.wait(nil, 50, 10), 0)
			expect.equal(Rules.wait(100, 160, 10), 540)
			expect.equal(Rules.wait(100, 9999, 10), 0)
		end)
	end)

	t.test("cada pacote dá o seu Cash, e a mesma compra não soma duas vezes", function()
		local Cash, ctx, ana = setup()
		local total = 0
		for _, pack in Rules.PACKS do
			expect.equal(ctx.purchases.buy(ana, pack.key), true)
			total += pack.amount
			expect.equal(Cash.get(ana), total)
		end
		expect.equal(total, 4450)
		expect.equal(ctx.data.sent[1].options.notice.args.amount, 100)
		local grant = ctx.purchases.products.cash_100.grant
		grant(ana, { PurchaseId = "igual" })
		grant(ana, { PurchaseId = "igual" })
		expect.equal(Cash.get(ana), total + 100)
		ctx.data.sendFails = true
		expect.equal(ctx.purchases.buy(ana, "cash_100"), false)
	end)

	t.test("comprar cobra e põe no inventário, sem usar; cheio, não cobra", function()
		local Cash, ctx, ana, world = setup()
		local section = ctx.data.global(ana)
		section.cash = 100
		expect.deepEqual({ Cash.buy(ana, "energetico", 25) }, { true, "cash.bought" })
		expect.deepEqual({ Cash.buy(ana, "kit_premium", 30) }, { true, "cash.bought" })
		expect.deepEqual(world.bag, { energetico = 1, kit_premium = 1 })
		expect.equal(section.cash, 45)
		expect.equal(section.history[1].n, -30)
		expect.equal(next(section.effects), nil)
		expect.equal(world.life, 40)
		world.room = 0
		expect.deepEqual({ Cash.buy(ana, "energetico", 25) }, { false, "cash.err.full" })
		expect.equal(section.cash, 45)
		expect.equal(world.bag.energetico, 1)
	end)

	t.test("todo item da loja existe no inventário e faz alguma coisa", function()
		local _, _, _, world = setup()
		for _, item in Rules.ITEMS do
			expect.truthy(world.defined[item.id])
			expect.truthy(world.uses[item.id])
		end
		for _, pack in Rules.PACKS do
			expect.equal(Items.check(pack.key, Goods.packs[pack.key]), nil)
		end
	end)

	t.test("energético: soma o tempo até o máximo, conta só jogando e acaba", function()
		local Cash, ctx, ana, world = setup()
		local section = ctx.data.global(ana)
		local drink = world.uses.energetico
		expect.truthy((drink(ana)))
		expect.equal(section.effects.energetico, 900)
		expect.deepEqual(world.boosts, { 2 })
		for _ = 1, 3 do
			expect.truthy((drink(ana)))
		end
		for _, try in { drink, world.checks.energetico } do
			expect.deepEqual({ try(ana) }, { false, "cash.err.energeticoMax", { minutes = 60 } })
		end
		expect.equal(section.effects.energetico, 3600)
		world.now += 86400 -- fora do jogo o tempo não passa
		Cash.tick(ana, 3000)
		expect.equal(section.effects.energetico, 600)
		Cash.tick(ana, 600)
		expect.equal(section.effects.energetico, nil)
		expect.equal(world.boosts[#world.boosts], 1)
		expect.equal(ctx.hud.labels[1][3], "cash.ended.energetico")
	end)

	t.test("kit premium: cura tudo, espera 10 minutos e não gasta com a vida cheia", function()
		local _, _, ana, world = setup()
		local use = world.uses.kit_premium
		expect.truthy((use(ana)))
		expect.equal(world.life, 100)
		world.now += 599
		world.life = 10
		expect.deepEqual({ use(ana) }, { false, "cash.err.kitWait", { time = "0:01" } })
		world.now += 1
		world.life = 100
		expect.deepEqual({ use(ana) }, { false, "cash.err.kitFull" })
		world.life = 10
		expect.truthy((use(ana)))
	end)

	t.test("recusa sem saldo, item que não existe, preço antigo e dados carregando", function()
		local Cash, ctx, ana = setup()
		ctx.data.global(ana).cash = 24
		expect.deepEqual({ Cash.buy(ana, "energetico", 25) }, { false, "cash.err.poor", { missing = 1 } })
		expect.equal(select(2, Cash.buy(ana, "energetico", 1)), "cash.err.price")
		expect.equal(select(2, Cash.buy(ana, "nada", 1)), "cash.err.item")
		expect.equal(ctx.data.global(ana).cash, 24)
		ctx.data.unready(ana)
		expect.equal(select(2, Cash.buy(ana, "energetico", 25)), "cash.err.loading")
	end)

	t.test("quem volta com energético continua com o efeito", function()
		local Cash, ctx, ana, world = setup()
		ctx.data.global(ana).effects.energetico = 120
		Cash.start(ctx)
		ctx.data.ready:Fire(ana)
		expect.equal(world.boosts[1], 2)
		local fired = ctx.net.fired[#ctx.net.fired]
		expect.equal(fired[1], "State")
		expect.equal(fired[3].effects.energetico, 120)
	end)

	t.test("/cashshop item disable tira da loja em todas as cidades e enable devolve", function()
		local Cash, ctx, ana, world = setup()
		ctx.data.global(ana).cash = 100
		expect.equal(ctx.commands.run(ana, "cashshop item disable", { item = "energetico" })[1].key, "cash.staff.off")
		expect.deepEqual(world.stored, { energetico = true })
		expect.equal(select(2, Cash.buy(ana, "energetico", 25)), "cash.err.off")
		world.stored = {} -- outra cidade ligou de novo
		Cash.refreshAsync()
		expect.truthy((Cash.buy(ana, "energetico", 25)))
		world.fails = true
		expect.equal(ctx.commands.run(ana, "cashshop item disable", { item = "energetico" })[1].key, "cash.err.staff")
		Cash.refreshAsync()
		expect.truthy((Cash.buy(ana, "energetico", 25)))
	end)

	t.test("/cash give e take: aqui e fora do jogo, com cargo e saldo conferidos", function()
		local Cash, ctx, ana = setup()
		local bia = Helpers.fakePlayer({ UserId = 2, Name = "Bia" })
		local run = ctx.commands.run
		local reply = run(ana, "cash give", { target = target(ana), amount = 50, reason = "evento" })[1]
		expect.equal(reply.key, "cash.staff.done")
		expect.equal(reply.args.amount, 50)
		expect.equal(Cash.get(ana), 50)
		expect.equal(run(ana, "cash take", { target = target(ana), amount = 60 })[1].key, "cash.err.targetPoor")
		run(ana, "cash take", { target = target(ana), amount = 20 })
		expect.equal(Cash.get(ana), 30)
		-- Bia nunca jogou, depois jogou e está fora.
		expect.equal(run(ana, "cash give", { target = target(bia), amount = 5 })[1].key, "cash.err.stranger")
		ctx.data.stored.global[2] = { cash = 10, history = {}, effects = {}, used = {} }
		local replies = run(ana, "cash give", { target = target(bia), amount = 5 })
		expect.equal(replies[1].args.amount, 15)
		expect.equal(replies[2].key, "cash.staff.later")
		ctx.perms.ranks[1] = { 10 }
		ctx.perms.ranks[2] = { 80 }
		expect.equal(run(ana, "cash take", { target = target(bia), amount = 5 })[1].key, "cash.err.rank")
		ctx.data.peekFails = true
		expect.equal(run(ana, "cash give", { target = target(bia), amount = 5 })[1].key, "cash.err.read")
	end)

	t.test("/cash history mostra o saldo, o motivo e o sinal", function()
		local _, ctx, ana = setup()
		ctx.commands.run(ana, "cash give", { target = target(ana), amount = 50, reason = "evento" })
		local replies = ctx.commands.run(ana, "cash history", { target = target(ana) })
		expect.equal(replies[1].args.amount, 50)
		expect.equal(replies[2].args.what, "Dado pela staff (evento)")
		expect.equal(replies[2].args.amount, "+50")
	end)
end
