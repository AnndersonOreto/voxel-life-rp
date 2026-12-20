--!strict
-- Locais do /goto: um DataStore só ("LocaisStaff", chave "locais"), compartilhado por todas
-- as cidades (o mapa é o mesmo). Quando a staff cria ou apaga um local, os outros
-- servidores são avisados pelo MessagingService e releem.

local DataStoreService = game:GetService("DataStoreService")
local MessagingService = game:GetService("MessagingService")

local Places = {}

Places.STORE = "LocaisStaff"
Places.KEY = "locais"
Places.TOPIC = "VoxelStaffLocais"
Places.MAX = 100

export type Options = {
	store: any?, -- GlobalDataStore (os testes trocam)
	messaging: any?, -- MessagingService (os testes trocam)
	log: any,
}

function Places.new(options: Options)
	local store = options.store or DataStoreService:GetDataStore(Places.STORE)
	local messaging = options.messaging or MessagingService
	local log = options.log
	local self = {}
	local cache: { [string]: any } = {}

	function self.loadAsync(): boolean
		local ok, value = pcall(store.GetAsync, store, Places.KEY)
		if not ok then
			log:warn("não deu para ler os locais do /goto: %s", tostring(value))
			return false
		end
		cache = if type(value) == "table" then value else {}
		return true
	end

	function self.get(name: string): any?
		return cache[name]
	end

	function self.names(): { string }
		local list = {}
		for name in cache do
			table.insert(list, name)
		end
		table.sort(list)
		return list
	end

	local function announce()
		task.spawn(pcall, messaging.PublishAsync, messaging, Places.TOPIC, "changed")
	end

	-- Cria ou troca um local. Devolve (ok, problema).
	function self.setAsync(name: string, packed: any): (boolean, string?)
		local full = false
		local ok, problem = pcall(store.UpdateAsync, store, Places.KEY, function(current: any)
			local list = if type(current) == "table" then current else {}
			local count = 0
			for _ in list do
				count += 1
			end
			if list[name] == nil and count >= Places.MAX then
				full = true
				return nil
			end
			list[name] = packed
			cache = list
			return list
		end)
		if not ok then
			return false, tostring(problem)
		end
		if full then
			return false, "full"
		end
		announce()
		return true, nil
	end

	-- Apaga um local. Devolve (ok, problema); "missing" se não existia.
	function self.removeAsync(name: string): (boolean, string?)
		local missing = false
		local ok, problem = pcall(store.UpdateAsync, store, Places.KEY, function(current: any)
			local list = if type(current) == "table" then current else {}
			if list[name] == nil then
				missing = true
				return nil
			end
			list[name] = nil
			cache = list
			return list
		end)
		if not ok then
			return false, tostring(problem)
		end
		if missing then
			return false, "missing"
		end
		announce()
		return true, nil
	end

	function self.start()
		self.loadAsync()
		local ok, problem = pcall(messaging.SubscribeAsync, messaging, Places.TOPIC, function()
			self.loadAsync()
		end)
		if not ok then
			log:warn("locais do /goto sem aviso entre servidores: %s", tostring(problem))
		end
	end

	return self
end

return Places
