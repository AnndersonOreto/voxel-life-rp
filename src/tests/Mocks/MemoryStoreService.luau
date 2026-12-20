--!strict
-- MemoryStoreService falso, em memória, com tempo controlado pelo teste (registro de cidades, filas).
--
--   local clock = Clock.new()
--   local service = FakeMemoryStoreService.new(clock.now)
--   local map = service:GetSortedMap("Cities")
--   map:SetAsync("geral-1", { players = 10 }, 30)  -- expira em 30 s
--   clock.advance(31)                              -- agora sumiu
--   service:failNext("SetAsync")                   -- a próxima escrita falha
--
-- Também tem GetHashMap e GetQueue (AddAsync, ReadAsync, RemoveAsync com invisibilidade).

local MAX_EXPIRATION = 3888000 -- 45 dias, o limite do Roblox

type Item = { value: any, sortKey: any, expiresAt: number }

local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, item in value do
		result[key] = copy(item)
	end
	return result
end

local function checkExpiration(expiration: number)
	assert(type(expiration) == "number" and expiration > 0, "MemoryStore: expiration precisa ser um número positivo")
	assert(expiration <= MAX_EXPIRATION, `MemoryStore: expiration passa do limite de {MAX_EXPIRATION} s`)
end

local FakeMemoryStoreService = {}

function FakeMemoryStoreService.new(now: (() -> number)?)
	local clock = now or os.clock
	local failures: { { method: string, message: string } } = {}
	local maps: { [string]: any } = {}
	local queues: { [string]: any } = {}

	local service = {}

	function service.failNext(_: any, method: string, message: string?)
		table.insert(failures, { method = method, message = message or "MemoryStore falso: falha simulada" })
	end

	local function consumeFailure(method: string)
		for index, failure in failures do
			if failure.method == method then
				table.remove(failures, index)
				error(failure.message, 3)
			end
		end
	end

	local function makeMap(sorted: boolean)
		local items: { [string]: Item } = {}
		local map = {}

		local function live(key: string): Item?
			local item = items[key]
			if item and item.expiresAt <= clock() then
				items[key] = nil
				return nil
			end
			return item
		end

		function map.GetAsync(_: any, key: string): (any, any)
			consumeFailure("GetAsync")
			local item = live(key)
			if item == nil then
				return nil, nil
			end
			return copy(item.value), item.sortKey
		end

		function map.SetAsync(_: any, key: string, value: any, expiration: number, sortKey: any?): boolean
			consumeFailure("SetAsync")
			checkExpiration(expiration)
			local isNew = live(key) == nil
			items[key] = { value = copy(value), sortKey = sortKey, expiresAt = clock() + expiration }
			return isNew
		end

		function map.UpdateAsync(_: any, key: string, transform: (any, any) -> (any, any), expiration: number): any
			consumeFailure("UpdateAsync")
			checkExpiration(expiration)
			local item = live(key)
			local newValue, newSortKey =
				transform(if item then copy(item.value) else nil, if item then item.sortKey else nil)
			if newValue == nil then
				return nil -- cancelado
			end
			items[key] = { value = copy(newValue), sortKey = newSortKey, expiresAt = clock() + expiration }
			return copy(newValue)
		end

		function map.RemoveAsync(_: any, key: string)
			consumeFailure("RemoveAsync")
			items[key] = nil
		end

		if sorted then
			-- Ordem do Roblox: primeiro pela sortKey (números antes de textos; sem sortKey por
			-- último), depois pela chave.
			local function before(a: string, b: string): boolean
				local sa, sb = items[a].sortKey, items[b].sortKey
				if sa ~= sb then
					if sa == nil or sb == nil then
						return sb == nil
					end
					if type(sa) ~= type(sb) then
						return type(sa) == "number"
					end
					return sa < sb
				end
				return a < b
			end

			-- Devolve até "count" itens { key, value, sortKey } nessa ordem.
			function map.GetRangeAsync(_: any, direction: Enum.SortDirection, count: number): { { [string]: any } }
				consumeFailure("GetRangeAsync")
				local keys = {}
				for key in items do
					if live(key) then
						table.insert(keys, key)
					end
				end
				table.sort(keys, before)
				if direction == Enum.SortDirection.Descending then
					local reversed = {}
					for i = #keys, 1, -1 do
						table.insert(reversed, keys[i])
					end
					keys = reversed
				end
				local result = {}
				for i = 1, math.min(count, #keys) do
					local item = items[keys[i]]
					table.insert(result, { key = keys[i], value = copy(item.value), sortKey = item.sortKey })
				end
				return result
			end
		end

		return map
	end

	function service.GetSortedMap(_: any, name: string)
		maps[`sorted/{name}`] = maps[`sorted/{name}`] or makeMap(true)
		return maps[`sorted/{name}`]
	end

	function service.GetHashMap(_: any, name: string)
		maps[`hash/{name}`] = maps[`hash/{name}`] or makeMap(false)
		return maps[`hash/{name}`]
	end

	function service.GetQueue(_: any, name: string, invisibilityTimeout: number?)
		if queues[name] then
			return queues[name]
		end
		local hiddenFor = invisibilityTimeout or 30
		type QueueItem = { id: number, value: any, priority: number, expiresAt: number, hiddenUntil: number }
		local items: { QueueItem } = {}
		local nextId = 0
		local reads: { [string]: { QueueItem } } = {}
		local queue = {}

		function queue.AddAsync(_: any, value: any, expiration: number, priority: number?)
			consumeFailure("AddAsync")
			checkExpiration(expiration)
			nextId += 1
			table.insert(items, {
				id = nextId,
				value = copy(value),
				priority = priority or 0,
				expiresAt = clock() + expiration,
				hiddenUntil = 0,
			})
			-- Maior prioridade primeiro; empate na ordem de chegada.
			table.sort(items, function(a, b)
				if a.priority ~= b.priority then
					return a.priority > b.priority
				end
				return a.id < b.id
			end)
		end

		-- Não espera: devolve o que houver agora (até "count") e um id para RemoveAsync.
		function queue.ReadAsync(_: any, count: number, allOrNothing: boolean?): ({ any }, string?)
			consumeFailure("ReadAsync")
			local time = clock()
			local picked: { QueueItem } = {}
			for _, item in items do
				if #picked >= count then
					break
				end
				if item.expiresAt > time and item.hiddenUntil <= time then
					table.insert(picked, item)
				end
			end
			if #picked == 0 or (allOrNothing and #picked < count) then
				return {}, nil
			end
			local values = {}
			for _, item in picked do
				item.hiddenUntil = time + hiddenFor
				table.insert(values, copy(item.value))
			end
			nextId += 1
			local readId = `read-{nextId}`
			reads[readId] = picked
			return values, readId
		end

		function queue.RemoveAsync(_: any, readId: string)
			consumeFailure("RemoveAsync")
			for _, item in reads[readId] or {} do
				local index = table.find(items, item)
				if index then
					table.remove(items, index)
				end
			end
			reads[readId] = nil
		end

		queues[name] = queue
		return queue
	end

	return service
end

return FakeMemoryStoreService
