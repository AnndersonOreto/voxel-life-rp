--!strict
-- Testes dos dublês: eles precisam se comportar como os serviços do Roblox nos pontos que importam.

local Clock = require(script.Parent.Clock)
local FakeDataStoreService = require(script.Parent.DataStoreService)
local FakeMarketplaceService = require(script.Parent.MarketplaceService)
local FakeMemoryStoreService = require(script.Parent.MemoryStoreService)

return function(t)
	local expect = t.expect

	t.describe("DataStoreService", function()
		-- O que se salva volta igual, mas como cópia: mexer no original não muda o salvo.
		t.test("salva e lê uma cópia", function()
			local store = FakeDataStoreService.new():GetDataStore("Players")
			local data = { money = 10 }
			store:SetAsync("u_1", data)
			data.money = 999
			expect.deepEqual(store:GetAsync("u_1"), { money = 10 })
		end)

		-- UpdateAsync recebe o valor atual; devolver nil cancela.
		t.test("UpdateAsync atualiza e cancela", function()
			local service = FakeDataStoreService.new()
			local store = service:GetDataStore("Players")
			store:SetAsync("u_1", 5)
			store:UpdateAsync("u_1", function(old)
				return old + 1
			end)
			store:UpdateAsync("u_1", function()
				return nil
			end)
			expect.equal(service:peek("Players", "u_1"), 6)
		end)

		-- Funções, Instances, NaN e tabelas mistas não podem ser salvos.
		t.test("recusa valores que o Roblox não salva", function()
			local store = FakeDataStoreService.new():GetDataStore("Players")
			expect.throws(function()
				store:SetAsync("a", { f = function() end })
			end)
			expect.throws(function()
				store:SetAsync("b", 0 / 0)
			end)
			expect.throws(function()
				-- selene: allow(mixed_table)
				store:SetAsync("c", { 1, 2, x = 3 })
			end)
		end)

		-- failNext faz a próxima chamada daquele tipo falhar, só uma vez.
		t.test("simula falha uma vez", function()
			local service = FakeDataStoreService.new()
			local store = service:GetDataStore("Players")
			service:failNext("GetAsync", "502: falhou")
			expect.throws(function()
				store:GetAsync("u_1")
			end, "502")
			expect.equal(store:GetAsync("u_1"), nil)
		end)

		-- A versão sobe a cada escrita, e os userIds ficam guardados (para o direito ao esquecimento).
		t.test("guarda versão e userIds", function()
			local store = FakeDataStoreService.new():GetDataStore("Players")
			store:SetAsync("u_7", 1, { 7 })
			store:SetAsync("u_7", 2)
			local _, info = store:GetAsync("u_7")
			expect.equal(info.Version, "2")
			expect.deepEqual(info:GetUserIds(), { 7 })
		end)
	end)

	t.describe("MemoryStoreService", function()
		-- Itens somem quando o tempo de expiração passa.
		t.test("expira com o tempo", function()
			local clock = Clock.new()
			local map = FakeMemoryStoreService.new(clock.now):GetSortedMap("Cities")
			map:SetAsync("geral-1", { players = 10 }, 30)
			clock.advance(29)
			expect.deepEqual(map:GetAsync("geral-1"), { players = 10 })
			clock.advance(2)
			expect.equal(map:GetAsync("geral-1"), nil)
		end)

		-- GetRangeAsync devolve em ordem de chave.
		t.test("lista em ordem", function()
			local map = FakeMemoryStoreService.new(Clock.new().now):GetSortedMap("Cities")
			map:SetAsync("vip-1", 1, 60)
			map:SetAsync("geral-1", 2, 60)
			local range = map:GetRangeAsync(Enum.SortDirection.Ascending, 10)
			expect.equal(range[1].key, "geral-1")
			expect.equal(range[2].key, "vip-1")
		end)

		-- Com sortKey, a ordem segue a sortKey (e a chave desempata), como no Roblox.
		t.test("ordena pela sortKey", function()
			local map = FakeMemoryStoreService.new(Clock.new().now):GetSortedMap("Fila")
			map:SetAsync("3", true, 60, 20)
			map:SetAsync("1", true, 60, 10)
			map:SetAsync("2", true, 60, 10)
			map:SetAsync("0", true, 60)
			local keys = {}
			for _, item in map:GetRangeAsync(Enum.SortDirection.Ascending, 10) do
				table.insert(keys, item.key)
			end
			expect.deepEqual(keys, { "1", "2", "3", "0" })
		end)

		-- A fila entrega por prioridade, esconde o que foi lido e só apaga com RemoveAsync.
		t.test("fila com prioridade e invisibilidade", function()
			local clock = Clock.new()
			local queue = FakeMemoryStoreService.new(clock.now):GetQueue("Lobby", 10)
			queue:AddAsync("comum", 60, 0)
			queue:AddAsync("vip", 60, 10)
			local items, readId = queue:ReadAsync(1)
			expect.deepEqual(items, { "vip" })
			expect.deepEqual(queue:ReadAsync(1), { "comum" })
			queue:RemoveAsync(readId :: string)
			clock.advance(11)
			expect.deepEqual(queue:ReadAsync(5), { "comum" })
		end)

		-- Expiração acima de 45 dias é erro, como no Roblox.
		t.test("recusa expiração acima do limite", function()
			local map = FakeMemoryStoreService.new():GetHashMap("X")
			expect.throws(function()
				map:SetAsync("k", 1, 3888001)
			end)
		end)
	end)

	t.describe("MarketplaceService", function()
		-- O jogo pode perguntar se o jogador tem o passe.
		t.test("controla posse de game pass", function()
			local market = FakeMarketplaceService.new()
			market:grantGamePass(1, 555)
			expect.truthy(market:UserOwnsGamePassAsync(1, 555))
			expect.falsy(market:UserOwnsGamePassAsync(2, 555))
		end)

		-- simulatePurchase chama o ProcessReceipt do jogo; redeliver manda o mesmo recibo de novo.
		t.test("entrega recibos ao ProcessReceipt", function()
			local market = FakeMarketplaceService.new()
			local seen = {}
			market.ProcessReceipt = function(receipt)
				table.insert(seen, receipt.PurchaseId)
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
			local decision, receipt = market:simulatePurchase(1, 100, 49)
			market:redeliver(receipt)
			expect.equal(decision, Enum.ProductPurchaseDecision.PurchaseGranted)
			expect.deepEqual(seen, { receipt.PurchaseId, receipt.PurchaseId })
		end)

		-- Os pedidos de compra mostrados ao jogador ficam registrados.
		t.test("registra os prompts", function()
			local market = FakeMarketplaceService.new()
			market:PromptProductPurchase({ UserId = 3 }, 100)
			expect.deepEqual(market.prompts, { { kind = "product", userId = 3, id = 100 } })
		end)
	end)
end
