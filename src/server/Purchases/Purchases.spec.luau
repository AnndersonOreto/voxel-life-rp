--!strict
-- Testes das compras com Robux, com os serviços de dados e de permissões de verdade (ProfileStore
-- simulada) e o MarketplaceService falso: entrega uma vez só, mesmo com queda no meio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local DataService = require(script.Parent.Parent.Data)
local Permissions = require(script.Parent.Parent.Permissions) :: any
local PurchaseCommands = require(script.Parent.Commands)
local Purchases = require(script.Parent)

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local FakeMarket = require(ServerStorage.Tests.Mocks.MarketplaceService)
	local Signal = require(ReplicatedStorage.Shared.Core.Signal)
	local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore) :: any

	local PRODUCT = 101
	local DAY = 86400
	local NOW = 5_000_000
	local PROCESSED, LATER = Enum.ReceiptDecision.Processed, Enum.ReceiptDecision.NotProcessedYet

	local mockStores: { [string]: any } = {}
	local function mockFactory(storeName: string): any
		local store = mockStores[storeName]
		if store == nil then
			store = ProfileStore.New(storeName).Mock
			mockStores[storeName] = store
		end
		return store
	end

	-- Um "servidor" com dados, permissões e um módulo que vende o VIP. grants conta as entregas.
	local function server(extra: { grant: any?, ids: any? }?)
		local players = { PlayerAdded = Signal.new(), PlayerRemoving = Signal.new(), list = {} }
		function players.GetPlayers(): { any }
			return players.list
		end
		function players.GetPlayerByUserId(_self: any, userId: number): any
			for _, player in players.list do
				if player.UserId == userId then
					return player
				end
			end
			return nil
		end
		local function clock(): number
			return NOW
		end
		local data = DataService.new({ stores = mockFactory, players = players })
		local perms = Permissions.new({ data = data, players = players, owners = {}, clock = clock })
		local market = FakeMarket.new()
		local purchases = Purchases.new({
			data = data,
			market = market,
			players = players,
			clock = clock,
			ids = extra and extra.ids or function(key: string): number?
				return if key == "vip" then PRODUCT else nil
			end,
		})
		local world: any = { market = market, purchases = purchases, data = data, players = players, grants = 0 }
		world.perms = perms.forModule("Vip", {})
		purchases.bind()
		purchases.forModule("Vip").product("vip", {
			name = "vip.product",
			grant = extra and extra.grant or function(player: any, receipt: any): boolean
				world.grants += 1
				return (world.perms.extendAsync(player.UserId, "vip", 30 * DAY, { id = receipt.PurchaseId }))
			end,
		})
		perms.start()
		data.start()
		function world.join(player: any)
			table.insert(players.list, player)
			players.PlayerAdded:Fire(player)
			expect.truthy(data.forModule("Espera", nil).waitForPlayer(player, 5))
		end
		function world.close()
			perms.stop()
			data.close()
		end
		return world
	end

	local function newPlayer(): any
		local player = Helpers.fakePlayer({ UserId = math.random(1000, 2 ^ 30), Name = "Teste" })
		function player.SetAttribute() end
		function player.Kick() end
		return player
	end

	t.test("a compra é entregue, gravada e aparece no histórico", function()
		local w = server()
		w.purchases.open()
		local player = newPlayer()
		w.join(player)
		local decision, receipt = w.market:simulatePurchase(player.UserId, PRODUCT, 890)
		expect.equal(decision, PROCESSED)
		expect.equal(w.perms.expiresAt(player, "vip"), NOW + 30 * DAY)
		expect.equal(w.market:redeliver(receipt), PROCESSED)
		expect.equal(w.grants, 1)
		expect.equal(w.market:simulatePurchase(player.UserId, PRODUCT, 890), PROCESSED)
		expect.equal(w.perms.expiresAt(player, "vip"), NOW + 60 * DAY)
		local list = w.purchases.historyAsync(player.UserId)
		expect.equal(#list, 2)
		expect.equal(list[1].robux, 890)
		expect.equal(list[1].product, "vip")
		w.close()
		-- Outro servidor, com o Roblox reenviando o mesmo recibo: nada é entregue de novo.
		local other = server()
		other.purchases.open()
		other.join(player)
		expect.equal(other.market.redeliver(other.market, receipt), PROCESSED)
		expect.equal(other.grants, 0)
		expect.equal(other.perms.expiresAt(player, "vip"), NOW + 60 * DAY)
		other.close()
	end)

	t.test("sem o jogador, sem quem entregue ou com erro na entrega, a compra espera", function()
		local w = server()
		w.purchases.open()
		expect.equal(w.market:simulatePurchase(1, PRODUCT, 890), LATER)
		local player = newPlayer()
		w.join(player)
		expect.equal(w.market:simulatePurchase(player.UserId, 999, 50), LATER)
		expect.equal(#w.purchases.historyAsync(player.UserId), 0)
		w.close()

		local broken = server({
			grant = function()
				error("quebrou")
			end,
		})
		broken.purchases.open()
		broken.join(player)
		expect.equal(broken.market:simulatePurchase(player.UserId, PRODUCT, 890), LATER)
		expect.equal(#broken.purchases.historyAsync(player.UserId), 0)
		broken.close()
	end)

	t.test("um recibo que chega antes de os módulos carregarem espera por eles", function()
		local w = server()
		local player = newPlayer()
		w.join(player)
		local decision = nil
		task.spawn(function()
			decision = w.market:simulatePurchase(player.UserId, PRODUCT, 890)
		end)
		task.wait(0.1)
		expect.equal(decision, nil)
		w.purchases.open()
		local limit = os.clock() + 10
		while decision == nil and os.clock() < limit do
			task.wait()
		end
		expect.equal(decision, PROCESSED)
		w.close()
	end)

	t.test("só responde Processed com a prova da gravação", function()
		local w = server()
		w.purchases.open()
		local player = newPlayer()
		w.join(player)
		local profile = w.data.sessions[player].profiles.global
		local realSave = profile.Save
		profile.Save = function() end -- o banco não grava
		local before = Purchases.SAVE_TIMEOUT
		Purchases.SAVE_TIMEOUT = 0.2
		local decision, receipt = w.market:simulatePurchase(player.UserId, PRODUCT, 890)
		expect.equal(decision, LATER)
		-- O Roblox reenvia no mesmo servidor, agora com o banco de volta: grava sem somar de novo.
		profile.Save = realSave
		Purchases.SAVE_TIMEOUT = before
		expect.equal(w.market:redeliver(receipt), PROCESSED)
		expect.equal(w.grants, 1)
		expect.equal(w.perms.expiresAt(player, "vip"), NOW + 30 * DAY)
		w.close()
	end)

	t.test("/purchases lista as compras, e um produto tem um dono só", function()
		local handler: any = nil
		local list: any = nil
		PurchaseCommands.install({
			register = function() end,
			on = function(_module: string, _path: string, fn: any)
				handler = fn
			end,
		}, {
			forModule = function() end,
			admin = {
				declared = function()
					return {}
				end,
			},
		}, {
			historyAsync = function()
				if list == "erro" then
					error("fora")
				end
				return list
			end,
			nameOf = function()
				return "vip.product"
			end,
		})
		local replies = {}
		local function reply(key: string, args: any)
			table.insert(replies, { key, args })
		end
		local call = {
			args = { target = { userId = 1, name = "Ana" } },
			reply = reply,
			fail = reply,
			raw = reply,
			text = function(key: string): string
				return key
			end,
		}
		handler(call)
		expect.equal(replies[1][1], "core.cmd.purchases.none")
		list = "erro"
		handler(call)
		expect.equal(replies[2][1], "core.cmd.purchases.error")
		list = {
			{ id = "b", product = "vip", robux = 890, at = 86400 },
			{ id = "a", product = "vip", robux = 800, at = 0 },
		}
		handler(call)
		expect.deepEqual(replies[3][2], { name = "Ana", count = 2, robux = 1690 })
		expect.contains(replies[4][1], "02/01/1970 00:00 · vip.product · 890 Robux")

		local w = server()
		expect.throws(function()
			w.purchases.forModule("Outro").product("vip", { name = "x", grant = function() end })
		end)
		w.close()
	end)
end
