--!strict
-- Onde ficam os grupos criados e as permissões de grupo ajustadas pela staff
-- (/perm group ...). Valem em todos os servidores: ficam num DataStore e, quando mudam,
-- os outros servidores são avisados pelo MessagingService (e releem a cada 5 minutos).

local DataStoreService = game:GetService("DataStoreService")
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Shared.Core.Signal)

local Schema = require(script.Parent.Parent.Data.Schema)

local GroupStore = {}

GroupStore.STORE = "Permissoes"
GroupStore.KEY = "Grupos"
GroupStore.TOPIC = "Permissoes"
GroupStore.REFRESH = 300

export type Stored = {
	custom: { [string]: { weight: number, parents: { string } } },
	nodes: { [string]: { [string]: boolean } },
}

export type Store = {
	-- Lê o que está salvo (vazio se nada).
	loadAsync: (self: Store) -> Stored,
	-- Muda o que está salvo. fn devolve o novo valor, ou nil e o motivo para desistir.
	updateAsync: (self: Store, fn: (Stored) -> (Stored?, string?)) -> (boolean, string?, Stored?),
	-- Dispara (Stored) quando outro servidor mudou ou na releitura periódica.
	changed: any,
	-- Para de escutar (testes).
	stop: (self: Store) -> (),
}

local function normalize(value: any): Stored
	local stored = if type(value) == "table" then value else {}
	if type(stored.custom) ~= "table" then
		stored.custom = {}
	end
	if type(stored.nodes) ~= "table" then
		stored.nodes = {}
	end
	return stored :: Stored
end
GroupStore.normalize = normalize

-- O de verdade: DataStore + MessagingService.
function GroupStore.new(log: any): Store
	local dataStore = DataStoreService:GetDataStore(GroupStore.STORE)
	local changed = Signal.new()
	local running = true
	local subscription: RBXScriptConnection? = nil

	local store = { changed = changed } :: any

	function store.loadAsync(_self: Store): Stored
		local ok, value = pcall(dataStore.GetAsync, dataStore, GroupStore.KEY)
		if not ok then
			log:error("não consegui ler os grupos de permissão: %s", tostring(value))
			return normalize(nil)
		end
		return normalize(value)
	end

	function store.updateAsync(_self: Store, fn: (Stored) -> (Stored?, string?)): (boolean, string?, Stored?)
		local reason: string? = nil
		local result: Stored? = nil
		local ok, problem = pcall(dataStore.UpdateAsync, dataStore, GroupStore.KEY, function(current: any)
			local nextValue, why = fn(normalize(current))
			reason = why
			result = nextValue
			return nextValue
		end)
		if not ok then
			return false, tostring(problem), nil
		end
		if result == nil then
			return false, reason, nil
		end
		task.spawn(pcall, MessagingService.PublishAsync, MessagingService, GroupStore.TOPIC, "changed")
		return true, nil, result
	end

	function store.stop(_self: Store)
		running = false
		if subscription then
			subscription:Disconnect()
		end
	end

	task.spawn(function()
		local ok, connection = pcall(MessagingService.SubscribeAsync, MessagingService, GroupStore.TOPIC, function()
			changed:Fire(store:loadAsync())
		end)
		if ok then
			subscription = connection
		else
			log:warn("sem aviso entre servidores para os grupos (%s); relendo a cada 5 min", tostring(connection))
		end
	end)
	task.spawn(function()
		while running do
			task.wait(GroupStore.REFRESH)
			if running then
				changed:Fire(store:loadAsync())
			end
		end
	end)

	return store :: Store
end

-- Em memória, para os testes.
function GroupStore.memory(initial: Stored?): Store
	local value = normalize(Schema.deepCopy(initial))
	local store = { changed = Signal.new(), writes = 0 } :: any
	function store.loadAsync(_self: Store): Stored
		return Schema.deepCopy(value)
	end
	function store.updateAsync(_self: Store, fn: (Stored) -> (Stored?, string?)): (boolean, string?, Stored?)
		local nextValue, reason = fn(normalize(Schema.deepCopy(value)))
		if nextValue == nil then
			return false, reason, nil
		end
		value = nextValue
		store.writes += 1
		return true, nil, nextValue
	end
	function store.stop(_self: Store) end
	return store :: Store
end

return GroupStore
