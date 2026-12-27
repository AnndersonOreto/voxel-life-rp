--!strict
-- Quais itens da loja estão desligados (/cashshop item disable). Vale para todas as cidades: fica no
-- DataStore "LojaDeCash", e cada servidor olha de novo de tempos em tempos.

local DataStoreService = game:GetService("DataStoreService")

local Switches = {}

Switches.STORE = "LojaDeCash"
Switches.KEY = "desligados"

-- store: os testes trocam.
function Switches.new(store: any?)
	local self = {}
	local off: { [string]: boolean } = {}

	local function getStore(): any
		return store or DataStoreService:GetDataStore(Switches.STORE)
	end

	-- Guarda o que veio do banco. true se mudou alguma coisa.
	local function keep(value: any): boolean
		local new = {}
		for id, on in if type(value) == "table" then value else {} do
			if on == true then
				new[id] = true
			end
		end
		local different = false
		for id in new do
			different = different or not off[id]
		end
		for id in off do
			different = different or not new[id]
		end
		off = new
		return different
	end

	function self.isOff(id: string): boolean
		return off[id] == true
	end

	function self.list(): { [string]: boolean }
		return table.clone(off)
	end

	-- Lê de novo. (mudou, problema). Se o banco falhar, continua como estava.
	function self.loadAsync(): (boolean, string?)
		local ok, value = pcall(function()
			return getStore():GetAsync(Switches.KEY)
		end)
		if not ok then
			return false, tostring(value)
		end
		return keep(value), nil
	end

	function self.setAsync(id: string, on: boolean): (boolean, string?)
		local ok, value = pcall(function()
			return getStore():UpdateAsync(Switches.KEY, function(old: any)
				local map = if type(old) == "table" then old else {}
				map[id] = if on then nil else true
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

return Switches
