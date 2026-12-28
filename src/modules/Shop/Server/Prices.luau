--!strict
-- O preço de cada produto e quais estão desligados (/shop). Vale para todas as cidades: fica no
-- DataStore "Lojas", e cada servidor olha de novo de tempos em tempos.

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Modules.Shop.Catalog)

local Prices = {}

Prices.STORE = "Lojas"
Prices.KEY = "produtos"

type Change = { price: number?, off: boolean? }

-- store: os testes trocam.
function Prices.new(store: any?)
	local self = {}
	local changes: { [string]: Change } = {}

	local function getStore(): any
		return store or DataStoreService:GetDataStore(Prices.STORE)
	end

	-- Guarda o que veio do banco. true se mudou alguma coisa.
	local function keep(value: any): boolean
		local new: { [string]: Change } = {}
		local saved = if type(value) == "table" then value else {}
		local different = false
		for id in Catalog.LIST do
			local change = if type(saved[id]) == "table" then saved[id] else {}
			local price = change.price
			new[id] = {
				price = if type(price) == "number" and price >= 1 and price % 1 == 0 then price else nil,
				off = if change.off == true then true else nil,
			}
			local old = changes[id] or {}
			different = different or old.price ~= new[id].price or old.off ~= new[id].off
		end
		changes = new
		return different
	end

	function self.priceOf(id: string): number
		local change = changes[id]
		return change and change.price or Catalog.LIST[id].price
	end

	function self.isOff(id: string): boolean
		local change = changes[id]
		return change ~= nil and change.off == true
	end

	-- Lê de novo. (mudou, problema). Se o banco falhar, continua como estava.
	function self.loadAsync(): (boolean, string?)
		local ok, value = pcall(function()
			return getStore():GetAsync(Prices.KEY)
		end)
		if not ok then
			return false, tostring(value)
		end
		return keep(value), nil
	end

	-- Muda o preço ou liga e desliga. O preço padrão não fica guardado.
	function self.setAsync(id: string, change: Change): (boolean, string?)
		local ok, value = pcall(function()
			return getStore():UpdateAsync(Prices.KEY, function(old: any)
				local map = if type(old) == "table" then old else {}
				local entry = if type(map[id]) == "table" then map[id] else {}
				if change.price then
					entry.price = if change.price == Catalog.LIST[id].price then nil else change.price
				end
				if change.off ~= nil then
					entry.off = if change.off then true else nil
				end
				map[id] = if next(entry) then entry else nil
				return map
			end)
		end)
		if not ok then
			return false, tostring(value)
		end
		keep(value)
		return true, nil
	end

	return self
end

return Prices
