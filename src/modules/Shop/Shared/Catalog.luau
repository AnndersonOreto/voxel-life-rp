--!strict
-- O que as lojas vendem (VOX-48): cada produto é um item do Inventory, com o preço padrão e o móvel
-- em que ele aparece. A staff muda o preço ou desliga um produto com /shop.
--
-- Para vender um item novo: ponha uma linha aqui e uma prateleira com esse produto no mapa. O
-- desenho, o nome e quantos cabem na prateleira vêm do próprio item (Inventory/Shared/Items).

local Catalog = {}

export type Product = {
	price: number,
	shelf: string, -- "freezer" ou "prateleira" (as medidas estão em Layout)
	color: string, -- da placa: um nome de Style.World
}

Catalog.LIST = {
	agua = { price = 8, shelf = "freezer", color = "azulClaro" },
	refrigerante = { price = 15, shelf = "freezer", color = "vermelho" },
	biscoito = { price = 10, shelf = "prateleira", color = "laranja" },
	pao = { price = 35, shelf = "prateleira", color = "marrom" },
	bandagem = { price = 50, shelf = "prateleira", color = "ciano" },
	kit_medico = { price = 200, shelf = "prateleira", color = "ciano" },
	mochila = { price = 3500, shelf = "prateleira", color = "azul" },
} :: { [string]: Product }

function Catalog.ids(): { string }
	local list = {}
	for id in Catalog.LIST do
		table.insert(list, id)
	end
	table.sort(list)
	return list
end

return Catalog
