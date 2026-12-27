--!strict
-- O desenho e o texto do que a loja de Cash mostra: os itens (no formato do Inventory, que os
-- registra) e as pilhas de moedas dos pacotes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Items = require(ReplicatedStorage.Modules.Inventory.Items)

local Goods = {}

local GOLD, GOLD_DARK, GOLD_LIGHT = "#ffc619", "#c9880d", "#ffe07a"
local BLACK, WHITE, BRASS = "#1b1f28", "#f1f3f5", "#e0ac3c"

-- id do item da loja -> item do inventário.
Goods.items = {
	energetico = {
		name = "cash.item.energetico",
		info = "cash.item.energetico.short",
		stack = 16,
		pieces = {
			{ shape = "cilindro", size = { 0.46, 0.06, 0.46 }, at = { 0, 0.03, 0 }, color = "#aeb6bd" },
			{ shape = "cilindro", size = { 0.52, 0.98, 0.52 }, at = { 0, 0.55, 0 }, color = BLACK },
			{ shape = "cilindro", size = { 0.53, 0.14, 0.53 }, at = { 0, 0.18, 0 }, color = GOLD },
			{ shape = "cilindro", size = { 0.53, 0.05, 0.53 }, at = { 0, 0.94, 0 }, color = GOLD },
			{ shape = "cilindro", size = { 0.44, 0.06, 0.44 }, at = { 0, 1.07, 0 }, color = "#c9d0d6" },
			-- O raio, virado para a câmera do ícone.
			{ size = { 0.1, 0.3, 0.05 }, at = { -0.08, 0.7, -0.25 }, turn = { 0, 29, 24 }, color = GOLD },
			{ size = { 0.26, 0.08, 0.05 }, at = { -0.124, 0.57, -0.226 }, turn = { 0, 29, 0 }, color = GOLD },
			{ size = { 0.1, 0.3, 0.05 }, at = { -0.168, 0.44, -0.202 }, turn = { 0, 29, 24 }, color = GOLD },
		},
	},
	kit_premium = {
		name = "cash.item.kit_premium",
		info = "cash.item.kit_premium.short",
		stack = 4,
		pieces = {
			{ size = { 1.3, 0.86, 0.5 }, at = { 0, 0.43, 0 }, color = WHITE },
			{ size = { 1.34, 0.1, 0.54 }, at = { 0, 0.05, 0 }, color = BRASS },
			{ size = { 1.34, 0.1, 0.54 }, at = { 0, 0.81, 0 }, color = BRASS },
			{ size = { 0.18, 0.5, 0.06 }, at = { 0, 0.43, -0.26 }, color = BRASS },
			{ size = { 0.5, 0.18, 0.06 }, at = { 0, 0.43, -0.26 }, color = BRASS },
			{ size = { 0.08, 0.18, 0.12 }, at = { -0.24, 0.95, 0 }, color = "cinza" },
			{ size = { 0.08, 0.18, 0.12 }, at = { 0.24, 0.95, 0 }, color = "cinza" },
			{ size = { 0.56, 0.08, 0.12 }, at = { 0, 1.05, 0 }, color = "cinza" },
		},
	},
} :: { [string]: Items.Item }

-- Pilhas de moedas: quantas, e onde (x, z).
local PILES: { [string]: { { number } } } = {
	cash_100 = { { 2, 0, 0 } },
	cash_550 = { { 4, -0.42, 0.2 }, { 2, 0.42, -0.1 } },
	cash_1200 = { { 6, 0, 0.5 }, { 4, -0.62, -0.15 }, { 2, 0.35, -0.35 } },
	cash_2600 = { { 9, -0.45, 0.6 }, { 7, 0.45, 0.55 }, { 5, -0.85, -0.2 }, { 3, 0.05, -0.35 }, { 4, 0.9, -0.2 } },
}
local COIN = 0.16 -- a altura de uma moeda na pilha

local function coins(piles: { { number } }): Items.Item
	local pieces: { Items.Piece } = {}
	local function round(width: number, height: number, x: number, y: number, z: number, color: string)
		table.insert(pieces, {
			shape = "cilindro",
			size = { width, height, width },
			at = { x, y, z },
			color = color,
		})
	end
	for _, pile in piles do
		local count, x, z = pile[1], pile[2], pile[3]
		for index = 0, count - 1 do
			-- Um pouco fora do lugar, como uma pilha feita à mão.
			local off = x + math.sin(index * 2.3) * 0.03
			round(0.78, 0.13, off, index * COIN + 0.065, z, GOLD)
			round(0.7, 0.03, off, index * COIN + 0.145, z, GOLD_DARK)
			if index == count - 1 then
				round(0.56, 0.03, off, index * COIN + 0.165, z, GOLD_LIGHT)
			end
		end
	end
	return { name = "cash.name", stack = 1, pieces = pieces }
end

-- chave do pacote -> o desenho dele.
Goods.packs = {} :: { [string]: Items.Item }
for key, piles in PILES do
	Goods.packs[key] = coins(piles)
end

return Goods
