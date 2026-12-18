--!strict
-- DataStoreService falso, em memória, para testar regras de salvamento sem servidor real.
--
--   local service = FakeDataStoreService.new()
--   local store = service:GetDataStore("Players")
--   store:SetAsync("u_1", { money = 10 })
--   service:failNext("UpdateAsync", "502: API Services rejected request")  -- simula falha
--   service:peek("Players", "u_1")                                         -- lê o que ficou salvo
--
-- Como no Roblox: os valores são copiados ao salvar e ao ler, só aceitam tipos salváveis
-- (texto, número finito, booleano e tabelas desses), e UpdateAsync cancela se a função devolver nil.

export type KeyInfo = {
	Version: string,
	CreatedTime: number,
	UpdatedTime: number,
	GetUserIds: (self: KeyInfo) -> { number },
	GetMetadata: (self: KeyInfo) -> { [string]: any },
}

type Entry = {
	value: any,
	version: number,
	createdTime: number,
	updatedTime: number,
	userIds: { number },
	metadata: { [string]: any },
}

export type Call = { store: string, method: string, key: string }

local function checkSavable(value: any, path: string)
	local kind = type(value)
	if kind == "nil" or kind == "boolean" or kind == "string" then
		return
	end
	if kind == "number" then
		assert(
			value == value and math.abs(value) ~= math.huge,
			`{path}: número inválido (NaN ou infinito) não pode ser salvo`
		)
		return
	end
	if kind == "table" then
		local hasArray = #value > 0
		for key, item in value do
			if hasArray then
				assert(type(key) == "number", `{path}: tabela mista (lista e dicionário) não pode ser salva`)
			else
				assert(type(key) == "string", `{path}: chaves de dicionário precisam ser texto`)
			end
			checkSavable(item, `{path}.{tostring(key)}`)
		end
		return
	end
	error(`{path}: {typeof(value)} não pode ser salvo num DataStore`)
end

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

local function makeKeyInfo(entry: Entry): KeyInfo
	local info = {
		Version = tostring(entry.version),
		CreatedTime = entry.createdTime,
		UpdatedTime = entry.updatedTime,
	} :: KeyInfo
	function info.GetUserIds(_: KeyInfo): { number }
		return table.clone(entry.userIds)
	end
	function info.GetMetadata(_: KeyInfo): { [string]: any }
		return copy(entry.metadata)
	end
	return info
end

local FakeDataStoreService = {}

function FakeDataStoreService.new(now: (() -> number)?)
	local clock = now or function(): number
		return os.time() * 1000
	end

	local stores: { [string]: any } = {}
	local data: { [string]: { [string]: Entry } } = {}
	local failures: { { method: string, store: string?, message: string } } = {}

	local service = {
		calls = {} :: { Call },
	}

	local function consumeFailure(storeName: string, method: string)
		for index, failure in failures do
			if failure.method == method and (failure.store == nil or failure.store == storeName) then
				table.remove(failures, index)
				error(failure.message, 3)
			end
		end
	end

	-- A próxima chamada de "method" (em qualquer store, ou só na "storeName") vai falhar.
	function service.failNext(_: any, method: string, message: string?, storeName: string?)
		table.insert(
			failures,
			{ method = method, store = storeName, message = message or "DataStore falso: falha simulada" }
		)
	end

	-- Lê o que está salvo, sem contar como chamada.
	function service.peek(_: any, name: string, key: string, scope: string?): any
		local bucket = data[`{name}/{scope or "global"}`]
		local entry = bucket and bucket[key]
		return if entry then copy(entry.value) else nil
	end

	function service.GetDataStore(_: any, name: string, scope: string?)
		local id = `{name}/{scope or "global"}`
		if stores[id] then
			return stores[id]
		end
		data[id] = {}
		local bucket = data[id]
		local store = {}

		local function record(method: string, key: string)
			table.insert(service.calls, { store = name, method = method, key = key })
			consumeFailure(name, method)
		end

		local function write(key: string, value: any, userIds: { number }?, metadata: { [string]: any }?): Entry
			checkSavable(value, key)
			local time = clock()
			local entry = bucket[key]
			if entry == nil then
				entry =
					{ value = nil, version = 0, createdTime = time, updatedTime = time, userIds = {}, metadata = {} }
				bucket[key] = entry
			end
			entry.value = copy(value)
			entry.version += 1
			entry.updatedTime = time
			entry.userIds = if userIds then table.clone(userIds) else entry.userIds
			entry.metadata = if metadata then copy(metadata) else entry.metadata
			return entry
		end

		function store.GetAsync(_: any, key: string): (any, KeyInfo?)
			record("GetAsync", key)
			local entry = bucket[key]
			if entry == nil then
				return nil, nil
			end
			return copy(entry.value), makeKeyInfo(entry)
		end

		function store.SetAsync(_: any, key: string, value: any, userIds: { number }?, options: any?): string
			record("SetAsync", key)
			local metadata = if options and options.GetMetadata then options:GetMetadata() else nil
			return tostring(write(key, value, userIds, metadata).version)
		end

		function store.UpdateAsync(
			_: any,
			key: string,
			transform: (any, KeyInfo?) -> (any, { number }?, any?)
		): (any, KeyInfo?)
			record("UpdateAsync", key)
			local entry = bucket[key]
			local current = if entry then copy(entry.value) else nil
			local newValue, userIds, metadata = transform(current, if entry then makeKeyInfo(entry) else nil)
			if newValue == nil then
				return nil, nil -- cancelado
			end
			local written = write(key, newValue, userIds, metadata)
			return copy(written.value), makeKeyInfo(written)
		end

		function store.IncrementAsync(_: any, key: string, delta: number?, userIds: { number }?): number
			record("IncrementAsync", key)
			local entry = bucket[key]
			local current = if entry then entry.value else 0
			assert(type(current) == "number", `IncrementAsync: o valor de {key} não é número`)
			local written = write(key, current + (delta or 1), userIds, nil)
			return written.value
		end

		function store.RemoveAsync(_: any, key: string): (any, KeyInfo?)
			record("RemoveAsync", key)
			local entry = bucket[key]
			if entry == nil then
				return nil, nil
			end
			bucket[key] = nil
			return copy(entry.value), makeKeyInfo(entry)
		end

		stores[id] = store
		return store
	end

	return service
end

return FakeDataStoreService
