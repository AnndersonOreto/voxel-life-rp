--!strict
-- Compras com Robux (produtos de desenvolvedor): um só lugar recebe os recibos do Roblox, entrega
-- o que foi comprado e guarda o histórico no perfil global do jogador.
--
-- Como uma compra não se perde nem vale duas vezes:
--   1. o recibo só é aceito com o jogador aqui e os dados dele carregados;
--   2. a entrega e o registro do PurchaseId mudam o mesmo perfil, no mesmo instante;
--   3. o Roblox só recebe "Processed" depois que essa mudança foi mesmo gravada.
-- Caiu antes de gravar: nada foi salvo, o Roblox reenvia e a compra é entregue. Caiu depois: o
-- Roblox reenvia, o PurchaseId já está no perfil e nada é entregue de novo.
--
-- O serviço liga antes dos módulos e em todos os lugares. Sem ninguém para receber um recibo, o
-- Roblox daria a compra como entregue; aqui, um produto desconhecido fica esperando.
--
-- Um módulo entrega o seu produto (id em src/shared/Products.luau):
--   ctx.purchases.product("vip", { name = "vip.product", grant = function(player, receipt)
--       return true -- entregue; sem esperar (task.wait) no meio
--   end })

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.Core.Logger)
local Products = require(ReplicatedStorage.Shared.Products)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Purchases = {}

-- Nome da seção no perfil global.
Purchases.SECTION = "Purchases"
Purchases.HISTORY_MAX = 300
-- Quanto esperar os dados do jogador e a gravação, em segundos.
Purchases.LOAD_TIMEOUT = 120
Purchases.SAVE_TIMEOUT = 60

export type Receipt = {
	PurchaseId: string,
	PlayerId: number,
	ProductId: number,
	CurrencySpent: number,
}

export type Entry = { id: string, product: string, robux: number, at: number }

export type Product = {
	name: string, -- chave de texto
	grant: (player: any, receipt: Receipt) -> boolean?,
}

export type Options = {
	data: any,
	audit: any?,
	log: Types.Logger?,
	-- Os testes trocam.
	market: any?,
	players: any?,
	clock: (() -> number)?,
	ids: ((key: string) -> number?)?,
}

local function find(section: any, purchaseId: string): Entry?
	for _, entry in section.history do
		if entry.id == purchaseId then
			return entry
		end
	end
	return nil
end

function Purchases.new(options: Options)
	local log = options.log or Logger.new("Compras")
	local market: any = options.market or MarketplaceService
	local playerService = options.players or Players
	local clock = options.clock or os.time
	local idOf = options.ids or Products.id
	local history = options.audit and options.audit.forModule("Compras")

	local self = {}
	local products: { [string]: Product } = {}
	local keys: { [number]: string } = {}
	local opened = false

	local storage = options.data.forModule(Purchases.SECTION, {
		version = 1,
		global = { history = {} },
	})

	-- Trata um recibo. true: entregue e gravado; false: o Roblox manda de novo depois.
	function self.processAsync(receipt: Receipt): boolean
		local player = playerService:GetPlayerByUserId(receipt.PlayerId)
		if player == nil then
			return false
		end
		while not opened do
			task.wait()
		end
		if not storage.waitForPlayer(player, Purchases.LOAD_TIMEOUT) then
			return false
		end
		local section = storage.global(player)
		if section == nil then
			return false
		end
		local purchaseId = tostring(receipt.PurchaseId)
		if find(section, purchaseId) == nil then
			local key = keys[receipt.ProductId]
			if key == nil then
				log:error(
					"%s comprou o produto %d, que nenhum módulo entrega: a compra fica esperando",
					player.Name,
					receipt.ProductId
				)
				return false
			end
			local ok, granted = pcall(products[key].grant, player, receipt)
			if not ok or granted ~= true then
				log:error("a compra de %s (%s) não foi entregue: %s", player.Name, key, tostring(granted))
				return false
			end
			table.insert(
				section.history,
				{ id = purchaseId, product = key, robux = receipt.CurrencySpent or 0, at = clock() }
			)
			while #section.history > Purchases.HISTORY_MAX do
				table.remove(section.history, 1)
			end
			if history then
				history.record("compra", { player = player, detail = `{key}, {receipt.CurrencySpent or 0} Robux` })
			end
		end
		local saved = storage.savedAsync(player, "global", function(stored: any): boolean
			return find(stored, purchaseId) ~= nil
		end, Purchases.SAVE_TIMEOUT)
		if not saved then
			log:warn("a compra de %s foi entregue, mas ainda não foi gravada: o Roblox manda de novo", player.Name)
		end
		return saved
	end

	-- As compras de qualquer jogador, da mais nova para a mais antiga. nil: nunca jogou. Erro se o
	-- banco falhar.
	function self.historyAsync(userId: number): { Entry }?
		local section = storage.peekAsync("global", userId)
		if section == nil then
			return nil
		end
		local list = {}
		for index = #section.history, 1, -1 do
			table.insert(list, section.history[index])
		end
		return list
	end

	-- A chave de texto do nome de um produto (nil se nenhum módulo cuida dele agora).
	function self.nameOf(key: string): string?
		return products[key] and products[key].name
	end

	function self.forModule(moduleName: string)
		local api = {}

		-- Quem entrega um produto de src/shared/Products.luau. Chame no init.
		function api.product(key: string, product: Product)
			if products[key] then
				error(`{moduleName}: o produto {key} já tem quem entregue`, 2)
			end
			products[key] = product
			local id = idOf(key)
			if id then
				keys[id] = key
			else
				log:info("o produto %s ainda não existe nesta experiência (src/shared/Products.luau)", key)
			end
		end

		-- O produto já existe nesta experiência?
		function api.available(key: string): boolean
			return idOf(key) ~= nil
		end

		return table.freeze(api)
	end

	-- Recebe os recibos. Chame antes de carregar os módulos; eles esperam por open().
	function self.bind()
		market:BindReceiptHandler(Enum.ReceiptType.DeveloperProduct, function(receipt: Receipt): Enum.ReceiptDecision
			local ok, done = pcall(self.processAsync, receipt)
			if not ok then
				log:error("erro ao tratar uma compra: %s", tostring(done))
			end
			return if ok and done then Enum.ReceiptDecision.Processed else Enum.ReceiptDecision.NotProcessedYet
		end)
	end

	-- Os módulos já carregaram: pode entregar.
	function self.open()
		opened = true
	end

	return self
end

return Purchases
