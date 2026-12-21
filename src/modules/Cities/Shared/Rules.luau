--!strict
-- Regras das cidades, sem acesso a serviços (testáveis): quais cidades existem, quem pode
-- entrar, a ordem da fila, quando ir direto e quando entrar na fila, e o que a tela mostra.

local Rules = {}

export type Kind = "general" | "experienced" | "vip"
export type CityDef = { id: string, kind: Kind }

-- O que cada cidade publica no registro a cada sinal de vida.
export type Entry = {
	players: number,
	max: number,
	at: number, -- os.time() do sinal
	pending: number?, -- chamados da fila que ainda não chegaram
	queue: { number }?, -- primeiros da fila (userIds), em ordem
	queueSize: number?,
	jobId: string?,
	state: string?,
}

-- O que o jogador tem para entrar.
export type Facts = { hours: number, vip: boolean, bypass: boolean }

export type View = {
	id: string,
	kind: Kind,
	players: number,
	max: number,
	online: boolean,
	queueSize: number,
	position: number?, -- posição do jogador na fila desta cidade
	queued: boolean,
	blocked: string?, -- chave do motivo, se não pode entrar
	blockedArgs: { [string]: any }?,
}

Rules.KINDS = { general = true, experienced = true, vip = true }

-- Nota da fila: VIP antes de todos os outros; dentro de cada grupo, quem chegou antes.
Rules.VIP_BAND = 1e10
Rules.REGULAR_BAND = 2e10
Rules.SKIP_KEY = 0

local function validId(id: any): boolean
	return type(id) == "string" and #id > 0 and #id <= 24 and string.match(id, "^[a-z0-9%-]+$") ~= nil
end

-- Cidades válidas da configuração (entradas erradas ficam de fora, com o motivo).
function Rules.cityList(raw: any): ({ CityDef }, { string })
	local list, problems, seen = {}, {}, {}
	if type(raw) ~= "table" then
		return list, { "cities precisa ser uma lista" }
	end
	for index, item in raw do
		if type(item) ~= "table" or not validId(item.id) or not Rules.KINDS[item.kind] then
			table.insert(problems, `cidade {index} inválida (precisa de id e kind)`)
		elseif seen[item.id] then
			table.insert(problems, `cidade {item.id} repetida`)
		else
			seen[item.id] = true
			table.insert(list, { id = item.id, kind = item.kind })
		end
	end
	return list, problems
end

function Rules.find(list: { CityDef }, id: string): CityDef?
	for _, city in list do
		if city.id == id then
			return city
		end
	end
	return nil
end

-- nil se pode entrar; senão a chave do motivo e as variáveis.
function Rules.requirement(city: CityDef, facts: Facts, experiencedHours: number): (string?, { [string]: any }?)
	if facts.bypass then
		return nil, nil
	end
	if city.kind == "vip" and not facts.vip then
		return "cities.need.vip", nil
	end
	if city.kind == "experienced" and facts.hours < experiencedHours then
		return "cities.need.hours", { hours = experiencedHours, have = math.floor(facts.hours) }
	end
	return nil, nil
end

function Rules.sortKey(vip: boolean, joinedAt: number): number
	return (if vip then Rules.VIP_BAND else Rules.REGULAR_BAND) + joinedAt
end

function Rules.online(entry: Entry?, now: number, offlineAfter: number): boolean
	return entry ~= nil and now - entry.at <= offlineAfter
end

-- "direct": pode ir já (a cidade tem vaga e ninguém na fila, ou ainda não existe e quem
-- entrar cria); "queue": entra na fila.
function Rules.decide(entry: Entry?, now: number, offlineAfter: number): "direct" | "queue"
	if not Rules.online(entry, now, offlineAfter) then
		return "direct"
	end
	local current = entry :: Entry
	local taken = current.players + (current.pending or 0) + (current.queueSize or 0)
	return if taken < current.max then "direct" else "queue"
end

function Rules.position(entry: Entry?, userId: number): number?
	if entry == nil or entry.queue == nil then
		return nil
	end
	return table.find(entry.queue, userId)
end

-- O nome mostrado: "<tipo> <número>" (o número sai do fim do id, ex.: geral-1 -> 1).
function Rules.number(id: string): string
	return string.match(id, "%-(%d+)$") or ""
end

function Rules.view(
	city: CityDef,
	entry: Entry?,
	now: number,
	config: { offlineAfterSeconds: number, maxPlayers: number, experiencedHours: number },
	facts: Facts,
	queuedHere: boolean,
	userId: number
): View
	local online = Rules.online(entry, now, config.offlineAfterSeconds)
	local blocked, blockedArgs = Rules.requirement(city, facts, config.experiencedHours)
	return {
		id = city.id,
		kind = city.kind,
		players = if online then (entry :: Entry).players else 0,
		max = if online then (entry :: Entry).max else config.maxPlayers,
		online = online,
		queueSize = if online then (entry :: Entry).queueSize or 0 else 0,
		position = if queuedHere and online then Rules.position(entry, userId) else nil,
		queued = queuedHere,
		blocked = blocked,
		blockedArgs = blockedArgs,
	}
end

-- Os avisos do restart que valem (só números positivos; um ajuste errado vira lista vazia).
function Rules.warnings(value: any): { number }
	local list = {}
	if type(value) == "table" then
		for _, seconds in value do
			if type(seconds) == "number" and seconds > 0 then
				table.insert(list, seconds)
			end
		end
	end
	return list
end

-- Restart: qual aviso dar agora. warnings = segundos antes (ex.: { 600, 300, 60 }),
-- left = quanto falta, warned = os já dados (marca aqui). Devolve true se é hora de avisar
-- (um aviso só, mesmo que vários tenham vencido juntos).
function Rules.dueWarning(warnings: { number }, left: number, warned: { [number]: boolean }): boolean
	local due = false
	for _, seconds in warnings do
		if left <= seconds and not warned[seconds] then
			warned[seconds] = true
			due = true
		end
	end
	return due
end

-- Restart manual com aviso de N segundos: os avisos maiores que N já contam como dados.
function Rules.skipWarnings(warnings: { number }, seconds: number): { [number]: boolean }
	local warned = {}
	for _, warning in warnings do
		if warning > seconds then
			warned[warning] = true
		end
	end
	return warned
end

return Rules
