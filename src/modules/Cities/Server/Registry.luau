--!strict
-- Onde as cidades, a fila e os ingressos ficam (compartilhado entre todos os servidores):
--
--   MemoryStore "Cidades" (mapa ordenado): o sinal de vida de cada cidade (lotação, fila).
--   MemoryStore "Fila_<cidade>" (mapa ordenado): quem espera, pela nota da fila (VIP antes).
--   MemoryStore "Ingressos" (mapa): quem foi chamado da fila e para qual cidade.
--   DataStore "Cidades": o servidor reservado de cada cidade ("cidade:<id>" -> GUID) e o
--     caminho de volta ("servidor:<GUID>" -> id), que a cidade lê ao iniciar; a temporada
--     de cada cidade ("temporada:<id>" -> número); e o estado ("estado": a lista de cidades
--     com o bloqueio, a manutenção e a whitelist).
--
-- O servidor reservado de cada cidade é um GUID: todo teleporte com ele cai no mesmo
-- servidor, e se ele fechou, o próximo teleporte abre outro com o mesmo GUID. Assim nunca
-- existem dois servidores da mesma cidade, e o primeiro a entrar cria. No restart, a cidade
-- troca o GUID (rotateAsync) e leva os jogadores para o servidor novo; quem chegar no
-- antigo é mandado para o novo.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local ServerScriptService = game:GetService("ServerScriptService")

local City = require(ServerScriptService.Server.City)

local Registry = {}

Registry.CITIES_MAP = "Cidades"
Registry.QUEUE_PREFIX = "Fila_"
Registry.TICKETS_MAP = "Ingressos"
-- Por quanto tempo o Lobby confia no GUID que já leu (depois de um restart, ele muda).
Registry.CACHE_SECONDS = 15
Registry.STATE_KEY = "estado"

export type Options = {
	memory: any?, -- MemoryStoreService (os testes trocam)
	store: any?, -- DataStore "Cidades" (os testes trocam)
	newId: (() -> string)?,
	clock: (() -> number)?,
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
	local clock = opts.clock or os.clock
	local reserved: { [string]: { id: string, at: number } } = {}

	local function store(): any
		return opts.store or DataStoreService:GetDataStore(City.STORE)
	end

	local function queueOf(cityId: string): any
		queues[cityId] = queues[cityId] or memory:GetSortedMap(Registry.QUEUE_PREFIX .. cityId)
		return queues[cityId]
	end

	local self = {}

	-- Estado guardado (cru; Rules.state confere). nil se a leitura falhou; {} se não há.
	function self.readStateAsync(): any
		local ok, value = retry(function()
			return store():GetAsync(Registry.STATE_KEY)
		end)
		if not ok then
			return nil
		end
		return if type(value) == "table" then value else {}
	end

	-- Muda o estado: change recebe o guardado (cru, {} se não há) e devolve o novo, ou nil
	-- para não mudar. Devolve (true, o que ficou) ou (false, problema).
	function self.updateStateAsync(change: (any) -> any): (boolean, any)
		local result = nil
		local ok, problem = retry(function()
			store():UpdateAsync(Registry.STATE_KEY, function(old: any)
				local value = change(if type(old) == "table" then old else {})
				result = if value == nil then old else value
				return value
			end)
		end)
		if not ok then
			return false, tostring(problem)
		end
		return true, result
	end

	-- Temporada guardada da cidade (1 se não há). nil se a leitura falhou.
	function self.seasonAsync(cityId: string): number?
		local ok, value = retry(function()
			return store():GetAsync(City.seasonKey(cityId))
		end)
		if not ok then
			return nil
		end
		return if type(value) == "number" and value >= 1 then value else 1
	end

	-- Começa a próxima temporada da cidade. Devolve a nova, ou (nil, problema).
	function self.nextSeasonAsync(cityId: string): (number?, string?)
		local ok, value = retry(function()
			return store():UpdateAsync(City.seasonKey(cityId), function(old: any)
				local current = if type(old) == "number" and old >= 1 then old else 1
				return current + 1
			end)
		end)
		if not ok then
			return nil, tostring(value)
		end
		return value, nil
	end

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
		local cached = reserved[cityId]
		if cached and clock() - cached.at < Registry.CACHE_SECONDS then
			return cached.id, nil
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
		reserved[cityId] = { id = id, at = clock() }
		return id, nil
	end

	-- O GUID atual da cidade, lido agora (sem cache). nil se não há ou o banco falhou.
	function self.currentIdAsync(cityId: string): string?
		local ok, id = retry(function()
			return store():GetAsync(City.cityKey(cityId))
		end)
		return if ok and type(id) == "string" and id ~= "" then id else nil
	end

	-- Restart: troca o GUID da cidade de fromId para toId (só se ainda for fromId; se outro
	-- servidor já trocou, fica o dele) e grava o caminho de volta do novo. Devolve o GUID que
	-- vale agora, ou (nil, problema).
	function self.rotateAsync(cityId: string, fromId: string, toId: string): (string?, string?)
		local ok, id = retry(function()
			return store():UpdateAsync(City.cityKey(cityId), function(old: any)
				if type(old) == "string" and old ~= "" and old ~= fromId then
					return nil -- já trocaram: fica o que está
				end
				return toId
			end)
		end)
		if not ok then
			return nil, tostring(id)
		end
		local current = if type(id) == "string" then id else self.currentIdAsync(cityId)
		if current == nil then
			return nil, "sem GUID depois da troca"
		end
		local linked, problem = retry(function()
			store():UpdateAsync(City.serverKey(current), function(old: any)
				if old == cityId then
					return nil
				end
				return cityId
			end)
		end)
		if not linked then
			return nil, tostring(problem)
		end
		reserved[cityId] = { id = current, at = clock() }
		return current, nil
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
