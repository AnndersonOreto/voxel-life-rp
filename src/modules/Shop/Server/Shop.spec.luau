--!strict
-- Testes do Shop (VOX-48): as medidas das prateleiras, a compra e os preços da staff.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Catalog = require(ReplicatedStorage.Modules.Shop.Catalog)
	local Items = require(ReplicatedStorage.Modules.Inventory.Items)
	local Layout = require(ReplicatedStorage.Modules.Shop.Layout)
	local Style = require(ReplicatedStorage.Shared.Style)
	local manifest = require(ReplicatedStorage.Modules.Shop) :: any

	local function setup(saved: any?)
		local Shop = Helpers.requireFresh(script.Parent)
		local player = Helpers.fakePlayer()
		local world = {
			stored = saved,
			fails = false,
			room = 5,
			frozen = false,
			money = { wallet = 100, bank = 1000 } :: { [string]: number }?,
			bag = {} :: { [string]: number },
			entries = {} :: { string },
		}
		local eco = {
			get = function()
				return world.money
			end,
			frozen = function()
				return world.frozen
			end,
			take = function(_: any, account: string, amount: number, key: string): boolean
				local money = world.money :: { [string]: number }
				expect.truthy(money[account] >= amount)
				money[account] -= amount
				table.insert(world.entries, `{account}:{amount}:{key}`)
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
		}
		local ctx: any = Helpers.makeContext(manifest, {
			getModule = function(name: string)
				return if name == "Eco" then eco else inventory
			end,
		})
		Shop.services.store = {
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
		}
		ctx.markers = ctx.markers or {}
		ctx.markers.get = function()
			return {}
		end
		Shop.init(ctx)
		return Shop, ctx, player, world
	end

	t.describe("prateleira", function()
		t.test("todo produto é um item, com cor da paleta, e enche a prateleira sem encostar", function()
			for id, product in Catalog.LIST do
				local item = Items.BASE[id]
				expect.truthy(item)
				expect.truthy((Style.World :: any)[product.color])
				local plan = Layout.plan(item)
				local width, height = Layout.extents(item)
				width, height = width * plan.scale, height * plan.scale
				expect.truthy(#plan.spots >= 4)
				for a, spot in plan.spots do
					expect.truthy(math.abs(spot.X) + width / 2 <= 2.3)
					expect.truthy(spot.Y >= Layout.FLOOR and spot.Y + height <= Layout.TOP)
					for b = a + 1, #plan.spots do
						local apart = plan.spots[b] - spot
						expect.truthy(math.abs(apart.X) >= width or math.abs(apart.Y) >= height)
					end
				end
			end
		end)

		t.test("o móvel fica à frente do ponto, no chão, virado para quem compra", function()
			local point = CFrame.new(10, 8, 20) * CFrame.Angles(0, math.rad(-90), 0) -- olha para +X
			local base = Layout.base(point, 5)
			expect.near(base.X, 10 + Layout.DISTANCE, 0.001)
			expect.near(base.Y, 5, 0.001)
			expect.near(base.Z, 20, 0.001)
			expect.near(base.LookVector.X, -1, 0.001)
		end)
	end)

	t.describe("compra", function()
		t.test("paga na hora com a carteira e entrega um", function()
			local _, ctx, player, world = setup()
			expect.equal(ctx.interact.use(player, "prateleira", { produto = "agua" }), nil)
			expect.deepEqual(world.money, { wallet = 92, bank = 1000 })
			expect.deepEqual(world.bag, { agua = 1 })
			expect.deepEqual(world.entries, { "wallet:8:shop.entry.buy" })
			expect.equal(ctx.hud.labels[1][3], "shop.bought.wallet")
		end)

		t.test("sem o bastante na carteira usa o cartão, menos com a conta congelada", function()
			local Shop, _, player, world = setup()
			local ok, key = Shop.buy(player, "kit_medico")
			expect.truthy(ok)
			expect.equal(key, "shop.bought.bank")
			expect.deepEqual(world.money, { wallet = 100, bank = 800 })
			world.frozen = true
			local again, why = Shop.buy(player, "kit_medico")
			expect.falsy(again)
			expect.equal(why, "shop.err.poor")
			expect.deepEqual(world.bag, { kit_medico = 1 })
		end)

		t.test("sem dinheiro, sem espaço ou sem dados não cobra nem entrega", function()
			local Shop, _, player, world = setup()
			expect.falsy((Shop.buy(player, "mochila")))
			world.room = 0
			local _, full = Shop.buy(player, "agua")
			expect.equal(full, "shop.err.full")
			expect.deepEqual(world.money, { wallet = 100, bank = 1000 })
			world.money = nil
			local _, loading = Shop.buy(player, "agua")
			expect.equal(loading, "shop.err.loading")
			expect.deepEqual(world.bag, {})
			expect.deepEqual(world.entries, {})
		end)
	end)

	t.describe("staff", function()
		t.test("/shop price muda o preço de todas as prateleiras e fica salvo", function()
			local _, ctx, player, world = setup()
			local replies = ctx.commands.run(player, "shop price", { item = "agua", amount = 15 })
			expect.equal(replies[1].key, "shop.staff.price")
			expect.deepEqual(world.stored, { agua = { price = 15 } })
			expect.equal(ctx.interact.refreshed, 1)
			expect.equal(ctx.interact.specs.prateleira.view({ produto = "agua" }).args.price, 15)
			ctx.interact.use(player, "prateleira", { produto = "agua" })
			expect.equal((world.money :: any).wallet, 85)
			-- O preço padrão não fica guardado.
			ctx.commands.run(player, "shop price", { item = "agua", amount = 8 })
			expect.deepEqual(world.stored, {})
		end)

		t.test("produto desligado não vende e volta com enable", function()
			local Shop, ctx, player, world = setup()
			ctx.commands.run(player, "shop disable", { item = "refrigerante" })
			expect.falsy(ctx.interact.specs.prateleira.view({ produto = "refrigerante" }).active)
			local _, why = Shop.buy(player, "refrigerante")
			expect.equal(why, "shop.err.off")
			ctx.commands.run(player, "shop enable", { item = "refrigerante" })
			expect.truthy((Shop.buy(player, "refrigerante")))
			expect.deepEqual(world.stored, {})
		end)

		t.test("se o banco falhar, avisa e nada muda", function()
			local _, ctx, player, world = setup()
			world.fails = true
			local replies = ctx.commands.run(player, "shop price", { item = "agua", amount = 15 })
			expect.equal(replies[1].key, "shop.err.save")
			expect.equal(ctx.interact.specs.prateleira.view({ produto = "agua" }).args.price, 8)
		end)

		t.test("dado salvo estragado vira o padrão", function()
			local Prices = require(script.Parent.Prices)
			local prices = Prices.new({
				GetAsync = function()
					return {
						agua = { price = -5, off = "sim" },
						refrigerante = 7,
						pao = { price = 30 },
						suco = { price = 5 },
					}
				end,
			})
			expect.truthy((prices.loadAsync()))
			expect.equal(prices.priceOf("agua"), 8)
			expect.falsy(prices.isOff("agua"))
			expect.equal(prices.priceOf("pao"), 30)
			expect.falsy((prices.loadAsync())) -- igual: nada mudou
		end)
	end)
end
