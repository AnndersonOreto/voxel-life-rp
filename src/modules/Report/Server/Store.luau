--!strict
-- O banco das denúncias: DataStore "Denuncias", compartilhado por todas as cidades e o Lobby.
--
--   seq               contador dos números (#1, #2...)
--   abertas           a fila: { [id] = resumo } das abertas (e assumidas)
--   r:<id>            a denúncia inteira, com as provas
--   fechadas:<dia>    números fechados naquele dia (UTC), para a retenção
--   dias              os dias que têm fechadas
--   limpeza           quando a retenção rodou por último (um servidor por dia)
--
-- Toda mudança na fila passa por UpdateAsync, então duas cidades não se atropelam.

local DataStoreService = game:GetService("DataStoreService")

local Rules = require(game:GetService("ReplicatedStorage").Modules.Report.Rules)

local Store = {}

Store.NAME = "Denuncias"
Store.PURGE_EVERY = 20 * 3600

export type Options = {
	store: any?, -- GlobalDataStore (os testes trocam)
}

function Store.new(options: Options?)
	local store = (options and options.store) or DataStoreService:GetDataStore(Store.NAME)
	local self = {}

	local function update(key: string, fn: (any) -> any): (boolean, any)
		return pcall(store.UpdateAsync, store, key, fn)
	end

	-- Um número novo. nil se o banco falhou.
	function self.nextIdAsync(): number?
		local ok, value = pcall(store.IncrementAsync, store, "seq", 1)
		return if ok then value else nil
	end

	-- A fila das abertas. nil se o banco falhou.
	function self.queueAsync(): { [string]: Rules.Summary }?
		local ok, value = pcall(store.GetAsync, store, "abertas")
		if not ok then
			return nil
		end
		return if type(value) == "table" then value else {}
	end

	-- Põe na fila, conferindo as regras ali dentro (atomicamente). check(fila) devolve
	-- (problema, args) ou nil. Devolve (ok, problema, args); problema "report.err.db" = banco.
	function self.enqueueAsync(
		id: number,
		summary: Rules.Summary,
		check: (any) -> (string?, any?)
	): (boolean, string?, any?)
		local problem, problemArgs = nil, nil
		local ok = update("abertas", function(current: any)
			local queue = if type(current) == "table" then current else {}
			problem, problemArgs = check(queue)
			if problem then
				return nil
			end
			queue[tostring(id)] = summary
			return queue
		end)
		if not ok then
			return false, "report.err.db", nil
		end
		if problem then
			return false, problem, problemArgs
		end
		return true, nil, nil
	end

	-- Tira da fila sem fechar (quando gravar a denúncia falhou).
	function self.dequeueAsync(id: number)
		update("abertas", function(current: any)
			if type(current) ~= "table" or current[tostring(id)] == nil then
				return nil
			end
			current[tostring(id)] = nil
			return current
		end)
	end

	function self.saveAsync(record: any): boolean
		return (pcall(store.SetAsync, store, `r:{record.id}`, record))
	end

	-- A denúncia inteira. (registro ou nil, ok do banco)
	function self.getAsync(id: number): (any, boolean)
		local ok, value = pcall(store.GetAsync, store, `r:{id}`)
		if not ok then
			return nil, false
		end
		return value, true
	end

	-- Assume uma aberta. Devolve (ok, problema, resumo).
	function self.claimAsync(id: number, staffName: string): (boolean, string?, any?)
		local found = nil
		local ok = update("abertas", function(current: any)
			local entry = type(current) == "table" and current[tostring(id)]
			if not entry then
				return nil
			end
			entry.claimedBy = staffName
			found = entry
			return current
		end)
		if not ok then
			return false, "report.err.db", nil
		end
		if found == nil then
			return false, "report.err.notOpen", nil
		end
		update(`r:{id}`, function(record: any)
			if type(record) ~= "table" then
				return nil
			end
			record.status = "claimed"
			record.claimedBy = staffName
			return record
		end)
		return true, nil, found
	end

	-- Fecha: sai da fila, a denúncia guarda quem fechou e a nota, e o dia entra no índice.
	-- Devolve (ok, problema, resumo).
	function self.closeAsync(id: number, staffName: string, note: string, now: number): (boolean, string?, any?)
		local found = nil
		local ok = update("abertas", function(current: any)
			local entry = type(current) == "table" and current[tostring(id)]
			if not entry then
				return nil
			end
			current[tostring(id)] = nil
			found = entry
			return current
		end)
		if not ok then
			return false, "report.err.db", nil
		end
		if found == nil then
			return false, "report.err.notOpen", nil
		end
		update(`r:{id}`, function(record: any)
			if type(record) ~= "table" then
				return nil
			end
			record.status = "closed"
			record.closedBy = staffName
			record.closedAt = now
			record.note = note
			return record
		end)
		local day = Rules.day(now)
		update(`fechadas:{day}`, function(current: any)
			local list = if type(current) == "table" then current else {}
			table.insert(list, id)
			return list
		end)
		update("dias", function(current: any)
			local list = if type(current) == "table" then current else {}
			if table.find(list, day) then
				return nil
			end
			table.insert(list, day)
			return list
		end)
		return true, nil, found
	end

	-- Apaga as fechadas que passaram da retenção. Só um servidor por dia faz (chave "limpeza").
	-- Devolve quantas apagou, ou nil se não era a vez deste servidor.
	function self.purgeAsync(now: number, retentionDays: number): number?
		local mine = false
		local ok = update("limpeza", function(last: any)
			if type(last) == "number" and now - last < Store.PURGE_EVERY then
				return nil
			end
			mine = true
			return now
		end)
		if not ok or not mine then
			return nil
		end
		local okDays, days = pcall(store.GetAsync, store, "dias")
		if not okDays or type(days) ~= "table" then
			return 0
		end
		local removed = 0
		local done = {}
		for _, day in Rules.expiredDays(days, now, retentionDays) do
			local okIds, ids = pcall(store.GetAsync, store, `fechadas:{day}`)
			if okIds then
				for _, id in (if type(ids) == "table" then ids else {}) do
					if pcall(store.RemoveAsync, store, `r:{id}`) then
						removed += 1
					end
				end
				pcall(store.RemoveAsync, store, `fechadas:{day}`)
				done[day] = true
			end
		end
		if next(done) then
			update("dias", function(current: any)
				local list = {}
				for _, day in (if type(current) == "table" then current else {}) do
					if not done[day] then
						table.insert(list, day)
					end
				end
				return list
			end)
		end
		return removed
	end

	return self
end

return Store
