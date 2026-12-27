--!strict
-- MarketplaceService falso, para testar compras com Robux (VIP, Cash) sem gastar nada.
--
--   local market = FakeMarketplaceService.new()
--   market:grantGamePass(userId, VIP_PASS_ID)        -- o jogador "tem" o passe
--   market.ProcessReceipt = Monetization.processReceipt   -- ou market:BindReceiptHandler(tipo, fn)
--   local decision = market:simulatePurchase(userId, CASH_100_ID)
--   market:redeliver(receipt)                          -- o Roblox reenviando o mesmo recibo
--   market.prompts                                     -- o que o jogo pediu para mostrar

export type Receipt = {
	PlayerId: number,
	ProductId: number,
	PurchaseId: string,
	CurrencySpent: number,
	CurrencyType: Enum.CurrencyType,
	PlaceIdWherePurchased: number,
}

local FakeMarketplaceService = {}

function FakeMarketplaceService.new()
	local passes: { [string]: boolean } = {}
	local productInfo: { [number]: { [string]: any } } = {}
	local nextPurchase = 0

	local market = {
		ProcessReceipt = nil :: ((Receipt) -> Enum.ProductPurchaseDecision)?,
		handler = nil :: ((Receipt) -> any)?, -- o que foi ligado por BindReceiptHandler
		prompts = {} :: { { kind: string, userId: number, id: number } },
		receipts = {} :: { Receipt },
	}

	function market.grantGamePass(_: any, userId: number, passId: number)
		passes[`{userId}:{passId}`] = true
	end

	function market.revokeGamePass(_: any, userId: number, passId: number)
		passes[`{userId}:{passId}`] = nil
	end

	function market.setProductInfo(_: any, id: number, info: { [string]: any })
		productInfo[id] = info
	end

	function market.UserOwnsGamePassAsync(_: any, userId: number, passId: number): boolean
		return passes[`{userId}:{passId}`] == true
	end

	function market.GetProductInfo(_: any, id: number): { [string]: any }
		local info = productInfo[id]
		assert(info, `MarketplaceService falso: produto {id} sem informação (use setProductInfo)`)
		return table.clone(info)
	end

	-- O jeito novo do Roblox: responde com Enum.ReceiptDecision, e vale antes do ProcessReceipt.
	function market.BindReceiptHandler(_: any, _receiptType: any, handler: (Receipt) -> any)
		assert(market.handler == nil, "MarketplaceService falso: já existe quem receba os recibos")
		market.handler = handler
	end

	local function deliver(receipt: Receipt): any
		local handler: any = market.handler or market.ProcessReceipt
		assert(handler, "MarketplaceService falso: ninguém recebe os recibos")
		return handler(table.clone(receipt))
	end

	function market.PromptProductPurchase(_: any, player: any, productId: number)
		table.insert(market.prompts, { kind = "product", userId = player.UserId, id = productId })
	end

	function market.PromptGamePassPurchase(_: any, player: any, passId: number)
		table.insert(market.prompts, { kind = "gamePass", userId = player.UserId, id = passId })
	end

	-- Simula o Roblox confirmando uma compra: chama quem recebe os recibos e devolve a decisão e o recibo.
	function market.simulatePurchase(_: any, userId: number, productId: number, price: number?): (any, Receipt)
		nextPurchase += 1
		local receipt: Receipt = {
			PlayerId = userId,
			ProductId = productId,
			PurchaseId = `compra-{nextPurchase}`,
			CurrencySpent = price or 0,
			CurrencyType = Enum.CurrencyType.Robux,
			PlaceIdWherePurchased = game.PlaceId,
		}
		table.insert(market.receipts, receipt)
		return deliver(receipt), receipt
	end

	-- Reenvia um recibo já entregue (o Roblox faz isso até receber PurchaseGranted).
	function market.redeliver(_: any, receipt: Receipt): any
		return deliver(receipt)
	end

	return market
end

return FakeMarketplaceService
