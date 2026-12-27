--!strict
-- Testes das operações com quem não está aqui (VOX-11): caixa de entrada, IDs que não
-- repetem, recusa, avisos ao entrar e transações com volta atrás. ProfileStore simulada.

local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local DataService = require(script.Parent)

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Signal = require(game:GetService("ReplicatedStorage").Shared.Core.Signal)
	local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore) :: any

	local mockStores: { [string]: any } = {}
	local function mockFactory(storeName: string): any
		local store = mockStores[storeName]
		if store == nil then
			store = ProfileStore.New(storeName).Mock
			mockStores[storeName] = store
		end
		return store
	end

	-- Lojas em que a caixa de entrada de um jogador falha (para testar a volta atrás).
	local function brokenInboxFor(userId: number)
		return function(storeName: string): any
			local real = mockFactory(storeName)
			return setmetatable({}, {
				__index = function(_, method: string)
					if method == "MessageAsync" and string.find(storeName, tostring(userId), 1, true) then
						return function()
							error("caixa de entrada fora do ar")
						end
					end
					return function(_self: any, ...)
						return real[method](real, ...)
					end
				end,
			})
		end
	end

	local function newPlayer(): any
		local player = Helpers.fakePlayer({ UserId = math.random(1, 2 ^ 30), Name = "Teste" })
		function player.Kick() end
		return player
	end

	local DEMO = { version = 1, player = { coins = 0 }, global = { cash = 0 } }

	-- Um "servidor" com o módulo Demo: soma moedas e recusa saldo negativo.
	local function server(cityId: string?, stores: any?)
		local players = { PlayerAdded = Signal.new(), PlayerRemoving = Signal.new(), list = {} }
		function players.GetPlayers(): { any }
			return players.list
		end
		local service = DataService.new({
			stores = stores or mockFactory,
			city = if cityId then { id = cityId, season = 1 } else nil,
			players = players,
		})
		local demo = service.forModule("Demo", DEMO)
		local applied = 0
		demo.onMessage(function(_player: any, section: any, body: any, scope: string): any
			local field = if scope == "global" then "cash" else "coins"
			if section[field] + body.add < 0 then
				return "saldo insuficiente"
			end
			section[field] += body.add
			applied += 1
			return nil
		end)
		local notices = {}
		service.noticed:Connect(function(player: any, notice: any)
			table.insert(notices, { player = player, key = notice.key, args = notice.args })
		end)
		service.start()
		local world = { service = service, demo = demo, notices = notices }
		function world.applied(): number
			return applied
		end
		function world.join(player: any)
			table.insert(players.list, player)
			players.PlayerAdded:Fire(player)
			expect.truthy(demo.waitForPlayer(player, 5), "os dados não carregaram")
			task.wait(0.1)
		end
		return world
	end

	local function newCity(): string
		return `offline-{math.random(1, 2 ^ 30)}`
	end

	t.test("offline: a operação espera na caixa de entrada e o aviso aparece ao entrar", function()
		local w = server(newCity())
		local player = newPlayer()
		local ok, problem, id = w.demo.sendAsync(
			"player",
			player.UserId,
			{ add = 30 },
			{ notice = { key = "demo.sold", args = { price = 30 } } }
		)
		expect.truthy(ok, problem)
		expect.equal(type(id), "string")
		w.join(player)
		expect.equal(w.demo.player(player).coins, 30)
		expect.equal(#w.notices, 1)
		expect.equal(w.notices[1].key, "demo.sold")
		expect.equal(w.notices[1].args.price, 30)
		w.service.close()
	end)

	t.test("o mesmo ID não aplica duas vezes (offline e online)", function()
		local w = server(newCity())
		local player = newPlayer()
		w.demo.sendAsync("player", player.UserId, { add = 10 }, { id = "pagamento-1" })
		w.demo.sendAsync("player", player.UserId, { add = 10 }, { id = "pagamento-1" })
		w.join(player)
		expect.equal(w.demo.player(player).coins, 10)
		local ok = w.demo.sendAsync("player", player.UserId, { add = 10 }, { id = "pagamento-1" })
		expect.truthy(ok, "repetir uma operação já feita conta como entregue")
		expect.equal(w.demo.player(player).coins, 10)
		expect.equal(w.applied(), 1)
		w.service.close()
	end)

	t.test("online aqui: aplica na hora, avisa na hora e a recusa volta para quem pediu", function()
		local w = server(newCity())
		local player = newPlayer()
		w.join(player)
		local ok = w.demo.sendAsync("player", player.UserId, { add = 5 }, { notice = { key = "demo.paid" } })
		expect.truthy(ok)
		expect.equal(w.demo.player(player).coins, 5)
		expect.equal(w.notices[1].key, "demo.paid")
		local refused, reason = w.demo.sendAsync("player", player.UserId, { add = -50 })
		expect.falsy(refused)
		expect.equal(reason, "saldo insuficiente")
		expect.equal(w.demo.player(player).coins, 5)
		w.service.close()
	end)

	t.test("outra cidade: a operação e a leitura vão para o perfil e o estado dela", function()
		local hereId, thereId = newCity(), newCity()
		local here, there = server(hereId), server(thereId)
		local other = { id = thereId, season = 1 }
		local player = newPlayer()
		here.join(player)
		expect.equal(here.demo.peekAsync("player", player.UserId, other), nil) -- nunca jogou lá
		expect.truthy(here.demo.sendAsync("player", player.UserId, { add = 40 }, { city = other }))
		expect.equal(here.demo.player(player).coins, 0)
		-- A própria cidade no pedido: vale aqui, na hora.
		here.demo.sendAsync("player", player.UserId, { add = 5 }, { city = { id = hereId, season = 1 } })
		expect.equal(here.demo.player(player).coins, 5)
		expect.throws(function()
			here.demo.peekCityAsync(other) -- o Demo não declarou dados de cidade
		end)
		here.service.close() -- o jogador só está num servidor de cada vez
		there.join(player)
		expect.equal(there.demo.player(player).coins, 40)
		there.service.close()
	end)

	t.test("em outro servidor: chega ao vivo pela caixa de entrada", function()
		local a = server(nil)
		local b = server(nil)
		local player = newPlayer()
		a.join(player)
		local ok = b.demo.sendAsync("global", player.UserId, { add = 7 }, { notice = { key = "demo.gift" } })
		expect.truthy(ok)
		local limit = os.clock() + 4
		while a.demo.global(player).cash == 0 and os.clock() < limit do
			task.wait(0.1)
		end
		expect.equal(a.demo.global(player).cash, 7)
		expect.equal(a.notices[1] and a.notices[1].key, "demo.gift")
		a.service.close()
		b.service.close()
	end)

	t.test("transação: comprador aqui paga, vendedor offline recebe com aviso", function()
		local city = newCity()
		local w = server(city)
		local buyer, seller = newPlayer(), newPlayer()
		w.join(buyer)
		w.demo.sendAsync("player", buyer.UserId, { add = 100 })
		local ok, problem = w.demo.transactAsync({
			{ scope = "player", userId = buyer.UserId, body = { add = -60 }, undo = { add = 60 } },
			{
				scope = "player",
				userId = seller.UserId,
				body = { add = 60 },
				notice = { key = "demo.sold", args = { price = 60 } },
			},
		})
		expect.truthy(ok, problem)
		expect.equal(w.demo.player(buyer).coins, 40)
		w.join(seller)
		expect.equal(w.demo.player(seller).coins, 60)
		expect.equal(w.notices[#w.notices].key, "demo.sold")
		w.service.close()
	end)

	t.test("transação: sem saldo, nada acontece", function()
		local w = server(newCity())
		local buyer, seller = newPlayer(), newPlayer()
		w.join(buyer)
		local ok, problem = w.demo.transactAsync({
			{ scope = "player", userId = buyer.UserId, body = { add = -60 }, undo = { add = 60 } },
			{ scope = "player", userId = seller.UserId, body = { add = 60 } },
		})
		expect.falsy(ok)
		expect.equal(problem, "saldo insuficiente")
		w.join(seller)
		expect.equal(w.demo.player(seller).coins, 0)
		w.service.close()
	end)

	t.test("transação: se a segunda ponta falha, a primeira é desfeita", function()
		local seller = newPlayer()
		local w = server(newCity(), brokenInboxFor(seller.UserId))
		local buyer = newPlayer()
		w.join(buyer)
		w.demo.sendAsync("player", buyer.UserId, { add = 100 })
		local ok, problem = w.demo.transactAsync({
			{ scope = "player", userId = buyer.UserId, body = { add = -60 }, undo = { add = 60 } },
			{ scope = "player", userId = seller.UserId, body = { add = 60 } },
		})
		expect.falsy(ok)
		expect.contains(tostring(problem), "caixa de entrada fora do ar")
		expect.equal(w.demo.player(buyer).coins, 100)
		expect.equal(#w.service.admin.unfinished(), 0)
		w.service.close()
	end)

	t.test("guarda só os IDs mais recentes", function()
		local previous = DataService.OPS_MAX
		DataService.OPS_MAX = 3
		local w = server(newCity())
		local player = newPlayer()
		w.join(player)
		for index = 1, 6 do
			w.demo.sendAsync("player", player.UserId, { add = 1 }, { id = `op-{index}` })
		end
		DataService.OPS_MAX = previous
		local count = 0
		for _ in w.service.sessions[player].profiles.player.Data.ops do
			count += 1
		end
		expect.truthy(count <= 4, `guardou {count} IDs`)
		w.service.close()
	end)
end
