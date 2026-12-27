--!strict
-- Os produtos vendidos por Robux (produtos de desenvolvedor), por experiência: cada uma tem os
-- seus no Creator Hub (Monetização › Produtos de desenvolvedor). 0 = ainda não foi criado.
-- O preço mora no Roblox, não aqui: a tela lê o preço de lá.

local Products = {}

export type Key = "vip" | "cash_100" | "cash_550" | "cash_1200" | "cash_2600"

Products.IDS = {
	[10789906154] = {
		vip = 3753540465,
		cash_100 = 3753566693,
		cash_550 = 3753566700,
		cash_1200 = 3753566707,
		cash_2600 = 3753566714,
	}, -- DEV
	[10775558128] = { vip = 0, cash_100 = 0, cash_550 = 0, cash_1200 = 0, cash_2600 = 0 }, -- oficial
} :: { [number]: { [string]: number } }

-- O ID de um produto nesta experiência, ou nil se ele ainda não existe.
function Products.id(key: string, gameId: number?): number?
	local ids = Products.IDS[gameId or game.GameId]
	local id = ids and ids[key]
	return if id and id > 0 then id else nil
end

return Products
