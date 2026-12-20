--!strict
-- Onde as cidades, a fila e os ingressos ficam (compartilhado entre todos os servidores):
--
--   MemoryStore "Cidades" (mapa ordenado): o sinal de vida de cada cidade (lotação, fila).
--   MemoryStore "Fila_<cidade>" (mapa ordenado): quem espera, pela nota da fila (VIP antes).
--   MemoryStore "Ingressos" (mapa): quem foi chamado da fila e para qual cidade.
--   DataStore "Cidades": o servidor reservado de cada cidade ("cidade:<id>" -> GUID) e o
--     caminho de volta ("servidor:<GUID>" -> id), que a cidade lê ao iniciar.
--
-- O servidor reservado de cada cidade é sempre o mesmo GUID: todo teleporte com ele cai no
-- mesmo servidor, e se ele fechou, o próximo teleporte abre outro com o mesmo GUID. Assim
-- nunca existem dois servidores da mesma cidade, e o primeiro a entrar cria.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local ServerScriptService = game:GetService("ServerScriptService")

local City = require(ServerScriptService.Server.City)

local Registry = {}

Registry.CITIES_MAP = "Cidades"
Registry.QUEUE_PREFIX = "Fila_"
Registry.TICKETS_MAP = "Ingressos"

export type Options = {
	memory: any?, -- MemoryStoreService (os testes trocam)
	store: any?, -- DataStore "Cidades" (os testes trocam)
	newId: (() -> string)?,
}

export type QueueItem = { userId: number, vip: boolean, at: number, sortKey: number }

local function retry<T...>(fn: () -> T...): (boolean, any)
	local ok, result
	for attempt = 1, 3 do
		ok, result = pcall(fn)
		if ok then
			return true, result
		end
		if attempt < 3 then
			task.wait(attempt * 0.5)
		end
	end
	return false, result
end

function Registry.new(options: Options?)
	local opts = options or {}
	local memory = opts.memory or MemoryStoreService
	local newId = opts.newId or function(): string
		return HttpService:GenerateGUID(false)
	end
	local cities = memory:GetSortedMap(Registry.CITIES_MAP)
	local tickets = memory:GetHashMap(Registry.TICKETS_MAP)
	local queues: { [string]: any } = {}
	local reserved: { [string]: string } = {}

	local function store(): any
		return opts.store or DataStoreService:GetDataStore(City.STORE)
	end

	local function queueOf(cityId: string): any
		queues[cityId] = queues[cityId] or memory:GetSortedMap(Registry.QUEUE_PREFIX .. cityId)
		return queues[cityId]
	end

	local self = {}

	-- Sinal de vida de todas as cidades: id -> entrada. nil se a leitura falhou.
	function self.readAllAsync(): { [string]: any }?
		local ok, items = retry(function()
			return cities:GetRangeAsync(Enum.SortDirection.Ascending, 50)
		end)
		if not ok then
			return nil
		end
		local result = {}
		for _, item in items do
			result[item.key] = item.value
		end
		return result
	end

	function self.beatAsync(cityId: string, entry: any, ttl: number): boolean
		return (retry(function()
			cities:SetAsync(cityId, entry, ttl)
		end))
	end

	function self.dropAsync(cityId: string)
		retry(function()
			cities:RemoveAsync(cityId)
		end)
	end

	-- O GUID do servidor reservado da cidade (cria na primeira vez, com os dois sentidos gravados).
	function self.reservedIdAsync(cityId: string): (string?, string?)
		if reserved[cityId] then
			return reserved[cityId], nil
		end
		local ok, id = retry(function()
			return store():UpdateAsync(City.cityKey(cityId), function(old: any)
				if type(old) == "string" and old ~= "" then
					return old
				end
				return newId()
			end)
		end)
		if not ok or type(id) ~= "string" then
			return nil, tostring(id)
		end
		local linked, problem = retry(function()
			store():UpdateAsync(City.serverKey(id), function(old: any)
				if old == cityId then
					return nil -- já está certo: não grava de novo
				end
				return cityId
			end)
		end)
		if not linked then
			return nil, tostring(problem)
		end
		reserved[cityId] = id
		return id, nil
	end

	-- Fila
	function self.enqueueAsync(
		cityId: string,
		userId: number,
		vip: boolean,
		at: number,
		ttl: number,
		sortKey: number
	): boolean
		return (
			retry(function()
				queueOf(cityId):SetAsync(tostring(userId), { vip = vip, at = at }, ttl, sortKey)
			end)
		)
	end

	-- Renova o prazo de quem continua esperando (mantém a posição).
	function self.renewAsync(cityId: string, userId: number, ttl: number): boolean
		return (
			retry(function()
				queueOf(cityId):UpdateAsync(tostring(userId), function(value: any, sortKey: any)
					if value == nil then
						return nil
					end
					return value, sortKey
				end, ttl)
			end)
		)
	end

	function self.dequeueAsync(cityId: string, userId: number)
		retry(function()
			queueOf(cityId):RemoveAsync(tostring(userId))
		end)
	end

	-- Os primeiros da fila, em ordem. nil se a leitura falhou.
	function self.headAsync(cityId: string, count: number): { QueueItem }?
		local ok, items = retry(function()
			return queueOf(cityId):GetRangeAsync(Enum.SortDirection.Ascending, math.clamp(count, 1, 200))
		end)
		if not ok then
			return nil
		end
		local list = {}
		for _, item in items do
			local userId = tonumber(item.key)
			if userId and type(item.value) == "table" then
				table.insert(list, {
					userId = userId,
					vip = item.value.vip == true,
					at = item.value.at or 0,
					sortKey = item.sortKey or 0,
				})
			end
		end
		return list
	end

	-- Põe o jogador na frente da fila em que ele está. Devolve a cidade, ou nil se não está em nenhuma.
	function self.skipAsync(cityIds: { string }, userId: number, ttl: number, sortKey: number): string?
		for _, cityId in cityIds do
			local ok, moved = retry(function()
				return queueOf(cityId):UpdateAsync(tostring(userId), function(value: any)
					if value == nil then
						return nil
					end
					return value, sortKey
				end, ttl)
			end)
			if ok and moved ~= nil then
				return cityId
			end
		end
		return nil
	end

	-- Ingressos: quem foi chamado da fila
	function self.giveTicketAsync(userId: number, cityId: string, ttl: number): boolean
		return (retry(function()
			tickets:SetAsync(tostring(userId), cityId, ttl)
		end))
	end

	-- Pega (e apaga) o ingresso do jogador. Devolve a cidade, ou nil.
	function self.takeTicketAsync(userId: number): string?
		local ok, cityId = retry(function()
			return tickets:GetAsync(tostring(userId))
		end)
		if not ok or type(cityId) ~= "string" then
			return nil
		end
		retry(function()
			tickets:RemoveAsync(tostring(userId))
		end)
		return cityId
	end

	return self
end

return Registry
