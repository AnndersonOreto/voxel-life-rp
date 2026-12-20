--!strict
-- Histórico permanente: quem da staff fez o quê, em quem, onde e quando, e os eventos
-- importantes que os módulos pedem para guardar (venda de imóvel, transação grande...).
--
-- Gravação: cada servidor junta as linhas e grava em lotes (a cada flushSeconds e ao
-- fechar) no DataStore "Historico", numa chave nova por lote: "<dia>/<servidor>/<n>".
-- Assim dois servidores nunca escrevem na mesma chave. Cada dia tem um índice
-- ("indice:<dia>") com a lista dos seus lotes, e a chave "dias" lista os dias com
-- histórico, para a limpeza achar o que venceu. (O ListKeysAsync do Roblox demora para
-- enxergar chaves novas, por isso o índice.)
--
-- Leitura: /logs (coordenador+) e o painel da staff. Ninguém apaga: só a retenção
-- automática (retentionDays), uma vez por dia, tira os dias vencidos.
--
-- Configuração: chave "Historico" no painel de Configs (veja Audit.SETTINGS).

local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfigLayer = require(ReplicatedStorage.Shared.Core.ConfigLayer)
local Logger = require(ReplicatedStorage.Shared.Core.Logger)

local Audit = {}

Audit.STORE = "Historico"
Audit.INDEX_KEY = "dias"
Audit.PURGE_KEY = "limpeza"
Audit.DAY_INDEX_PREFIX = "indice:"
-- Linhas por chave (bem abaixo do limite de 4 MB por chave).
Audit.PAGE_SIZE = 200
-- Chaves lidas no máximo por consulta (cada uma é um pedido ao DataStore).
Audit.MAX_PAGES_PER_QUERY = 120
-- Linhas esperando gravação no máximo (se o DataStore ficar fora do ar por muito tempo).
Audit.MAX_BUFFER = 5000

-- Ajustes no painel de Configs (chave "Historico"), no mesmo formato dos módulos.
Audit.SETTINGS = {
	name = "Historico",
	Config = { retentionDays = 90, flushSeconds = 30, maxQueryDays = 7 },
	ConfigRules = {
		retentionDays = {
			description = "Por quantos dias o histórico fica guardado",
			min = 7,
			max = 3650,
			integer = true,
		},
		flushSeconds = {
			description = "De quanto em quanto tempo cada servidor grava o histórico (segundos)",
			min = 5,
			max = 300,
			private = true,
		},
		maxQueryDays = {
			description = "Maior período que o /logs aceita (dias)",
			min = 1,
			max = 31,
			integer = true,
		},
	},
}

export type Entry = {
	time: number, -- os.time()
	module: string, -- "staff" (comando) ou o nome do módulo
	action: string, -- caminho do comando ("perm user") ou nome do evento ("imovel.venda")
	by: number?,
	byName: string?,
	target: number?,
	targetName: string?,
	city: string?,
	detail: string?,
	reason: string?,
	result: string?, -- comandos: "ok", "error" ou "crash"
	amount: number?,
}

export type Filter = {
	days: number?, -- quantos dias para trás (1 = hoje)
	since: number?, -- só linhas a partir deste os.time()
	player: number?, -- autor ou alvo
	module: string?, -- "staff" ou o nome do módulo
	limit: number?,
}

export type Options = {
	store: any?, -- DataStore "Historico" (os testes trocam)
	now: (() -> number)?,
	server: string, -- quem grava (ex.: "geral-1-1a2b3c4d")
	city: string?,
	config: { [string]: any }?, -- ajustes do painel (chave "Historico")
	log: any?,
}

local function day(time: number): string
	return os.date("!%Y-%m-%d", time) :: string
end

-- Alguém (Player, { UserId, Name } ou { userId, name }) para id e nome.
local function who(value: any): (number?, string?)
	if type(value) == "table" or typeof(value) == "Instance" then
		local id = (value :: any).UserId or (value :: any).userId
		local name = (value :: any).Name or (value :: any).name
		if type(id) == "number" then
			return id, if type(name) == "string" then name else nil
		end
	end
	return nil, nil
end

-- Valores dos argumentos de um comando em texto curto (para a coluna "detalhe").
local function describeArgs(args: { [string]: any }): string?
	local names = {}
	for name in args do
		table.insert(names, name)
	end
	table.sort(names)
	local parts = {}
	for _, name in names do
		local value = args[name]
		local id, label = who(value)
		local text = if id then label or tostring(id) elseif type(value) == "table" then "…" else tostring(value)
		table.insert(parts, `{name}={text}`)
	end
	return if #parts > 0 then string.sub(table.concat(parts, " "), 1, 300) else nil
end

local function matches(entry: Entry, filter: Filter): boolean
	if filter.since and entry.time < filter.since then
		return false
	end
	if filter.player and entry.by ~= filter.player and entry.target ~= filter.player then
		return false
	end
	if filter.module and string.lower(entry.module) ~= string.lower(filter.module) then
		return false
	end
	return true
end

function Audit.new(options: Options)
	local now = options.now or os.time
	local log = options.log or Logger.new("Historico")
	local settings = ConfigLayer.resolve(Audit.SETTINGS.Config, Audit.SETTINGS.ConfigRules :: any, options.config)
	local function store(): any
		return options.store or DataStoreService:GetDataStore(Audit.STORE)
	end

	local self = {
		settings = settings,
		buffer = {} :: { Entry },
		sequence = 0,
		indexed = {} :: { [string]: boolean },
		closed = false,
		overflowWarned = false,
	}

	-- Guarda uma linha (vai para o DataStore no próximo lote).
	function self.record(entry: Entry)
		entry.time = entry.time or now()
		entry.city = entry.city or options.city
		table.insert(self.buffer, entry)
		if #self.buffer > Audit.MAX_BUFFER then
			table.remove(self.buffer, 1)
			if not self.overflowWarned then
				self.overflowWarned = true
				log:error("histórico sem conseguir gravar: as linhas mais antigas estão sendo perdidas")
			end
		end
	end

	-- Um comando da staff (sinal executed do motor de comandos).
	function self.recordCommand(player: any, path: string, args: { [string]: any }, city: string?, result: string?)
		local by, byName = who(player)
		local target, targetName
		for _, value in args do
			target, targetName = who(value)
			if target then
				break
			end
		end
		self.record({
			time = now(),
			module = "staff",
			action = path,
			by = by,
			byName = byName,
			target = target,
			targetName = targetName,
			city = city or options.city,
			detail = describeArgs(args),
			reason = if type(args.reason) == "string" then args.reason else nil,
			result = result,
		})
	end

	-- O que vai em ctx.audit de cada módulo.
	function self.forModule(name: string)
		local api = {}
		-- record("imovel.venda", { player = vendedor, target = comprador, amount = 50000, detail = "Casa 12" })
		function api.record(action: string, fields: { [string]: any }?)
			assert(type(action) == "string" and action ~= "", "audit.record: ação vazia")
			local data = fields or {}
			local by, byName = who(data.player)
			local target, targetName = who(data.target)
			self.record({
				time = now(),
				module = name,
				action = action,
				by = by,
				byName = byName,
				target = target,
				targetName = targetName,
				amount = if type(data.amount) == "number" then data.amount else nil,
				detail = if data.detail ~= nil then string.sub(tostring(data.detail), 1, 300) else nil,
				reason = if type(data.reason) == "string" then data.reason else nil,
			})
		end
		return table.freeze(api)
	end

	local function markDayAsync(when: string): boolean
		if self.indexed[when] then
			return true
		end
		local ok, problem = pcall(function()
			store():UpdateAsync(Audit.INDEX_KEY, function(old: any)
				local days = if type(old) == "table" then old else {}
				if days[when] then
					return nil -- já está
				end
				days[when] = true
				return days
			end)
		end)
		if ok then
			self.indexed[when] = true
		else
			log:warn("não consegui marcar o dia %s no índice: %s", when, tostring(problem))
		end
		return ok
	end

	-- Grava o que está juntado. Se falhar, as linhas voltam para o próximo lote.
	function self.flushAsync()
		if #self.buffer == 0 then
			return
		end
		local pending = self.buffer
		self.buffer = {}
		local byDay: { [string]: { Entry } } = {}
		local days: { string } = {}
		for _, entry in pending do
			local when = day(entry.time)
			if byDay[when] == nil then
				byDay[when] = {}
				table.insert(days, when)
			end
			table.insert(byDay[when], entry)
		end
		local failed: { Entry } = {}
		for _, when in days do
			local entries = byDay[when]
			local indexed = markDayAsync(when)
			for first = 1, #entries, Audit.PAGE_SIZE do
				local chunk = table.move(entries, first, math.min(first + Audit.PAGE_SIZE - 1, #entries), 1, {})
				local ok, problem = false, nil
				if indexed then
					self.sequence += 1
					local key = `{when}/{options.server}/{self.sequence}`
					-- Primeiro entra no índice do dia; se a gravação falhar, a chave fica vazia
					-- e a leitura só pula.
					ok, problem = pcall(function()
						store():UpdateAsync(Audit.DAY_INDEX_PREFIX .. when, function(old: any)
							local list = if type(old) == "table" and type(old.keys) == "table"
								then old
								else { keys = {} }
							table.insert(list.keys, key)
							return list
						end)
						store():SetAsync(key, { entries = chunk })
					end)
				end
				if not ok then
					log:warn("não consegui gravar %d linhas do histórico: %s", #chunk, tostring(problem))
					table.move(chunk, 1, #chunk, #failed + 1, failed)
				end
			end
		end
		if #failed > 0 then
			table.move(self.buffer, 1, #self.buffer, #failed + 1, failed)
			self.buffer = failed
		end
	end

	-- Os lotes de um dia (dos mais novos para os mais velhos), até "budget". O segundo valor
	-- diz se ficou algo de fora.
	local function keysOf(when: string, budget: number): ({ string }, boolean)
		local ok, value = pcall(function()
			return store():GetAsync(Audit.DAY_INDEX_PREFIX .. when)
		end)
		if not ok then
			log:warn("não consegui ler o índice de %s: %s", when, tostring(value))
			return {}, true
		end
		local all = if type(value) == "table" and type(value.keys) == "table" then value.keys else {}
		local keys = {}
		for index = #all, math.max(1, #all - budget + 1), -1 do
			table.insert(keys, all[index])
		end
		return keys, #all > budget
	end

	-- Linhas que batem com o filtro, das mais novas para as mais velhas. O segundo valor diz
	-- se faltou algo (limite de leitura ou erro do Roblox).
	function self.queryAsync(filter: Filter): ({ Entry }, boolean)
		local days = math.clamp(filter.days or 1, 1, self.settings.maxQueryDays)
		local limit = filter.limit or 50
		local found: { Entry } = {}
		local partial = false
		for _, entry in self.buffer do
			if matches(entry, filter) then
				table.insert(found, entry)
			end
		end
		local budget = Audit.MAX_PAGES_PER_QUERY
		local today = now()
		for back = 0, days - 1 do
			local keys, cut = keysOf(day(today - back * 86400), budget)
			partial = partial or cut
			budget -= #keys
			for _, key in keys do
				local ok, value = pcall(function()
					return store():GetAsync(key)
				end)
				if ok and type(value) == "table" and type(value.entries) == "table" then
					for _, entry in value.entries do
						if matches(entry, filter) then
							table.insert(found, entry)
						end
					end
				elseif not ok then
					partial = true
				end
			end
			if budget <= 0 then
				partial = partial or back < days - 1
				break
			end
		end
		table.sort(found, function(a, b)
			return a.time > b.time
		end)
		if #found > limit then
			found = table.move(found, 1, limit, 1, {})
		end
		return found, partial
	end

	-- Retenção: uma vez por dia (em toda a experiência), tira os dias mais velhos que retentionDays.
	function self.purgeAsync(): number
		local today = day(now())
		local ok, claimed = pcall(function()
			return store():UpdateAsync(Audit.PURGE_KEY, function(old: any)
				if old == today then
					return nil -- outro servidor já limpou hoje
				end
				return today
			end)
		end)
		if not ok or claimed ~= today then
			return 0
		end
		local cutoff = day(now() - self.settings.retentionDays * 86400)
		local readOk, index = pcall(function()
			return store():GetAsync(Audit.INDEX_KEY)
		end)
		if not readOk or type(index) ~= "table" then
			return 0
		end
		local removed = 0
		for when in index do
			if when < cutoff then
				local keys, cut = keysOf(when, 100000)
				local allGone = not cut
				for _, key in keys do
					local gone = pcall(function()
						store():RemoveAsync(key)
					end)
					allGone = allGone and gone
					removed += if gone then 1 else 0
				end
				if allGone then
					allGone = pcall(function()
						store():RemoveAsync(Audit.DAY_INDEX_PREFIX .. when)
					end)
				end
				if allGone then
					pcall(function()
						store():UpdateAsync(Audit.INDEX_KEY, function(old: any)
							if type(old) ~= "table" or old[when] == nil then
								return nil
							end
							old[when] = nil
							return old
						end)
					end)
				end
			end
		end
		if removed > 0 then
			log:info(
				"retenção: %d lotes do histórico com mais de %d dias saíram",
				removed,
				self.settings.retentionDays
			)
		end
		return removed
	end

	-- Grava a cada flushSeconds, grava tudo ao fechar e faz a limpeza do dia.
	function self.start()
		task.spawn(function()
			while not self.closed do
				task.wait(self.settings.flushSeconds)
				self.flushAsync()
			end
		end)
		task.delay(120, function()
			if not self.closed then
				self.purgeAsync()
			end
		end)
		game:BindToClose(function()
			self.closed = true
			self.flushAsync()
		end)
	end

	return self
end

return Audit
