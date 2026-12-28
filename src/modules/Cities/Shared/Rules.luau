--!strict
-- Regras das cidades, sem acesso a serviços (testáveis): quais cidades existem, quem pode
-- entrar, a ordem da fila, quando ir direto e quando entrar na fila, e o que a tela mostra.
-- Também o estado guardado no banco: a lista de cidades (com o bloqueio), a manutenção e a
-- whitelist.

local Rules = {}

export type Kind = "general" | "experienced" | "vip"
export type CityDef = { id: string, kind: Kind, locked: boolean? }

-- O que fica guardado no banco (chave "estado" do banco Cidades), já conferido.
export type State = {
	cities: { CityDef },
	-- A lista veio do banco (true) ou ainda é a inicial, do painel de Configs (false).
	stored: boolean,
	-- Mensagem da manutenção (já filtrada), ou nil com o jogo aberto.
	maintenance: string?,
	-- Quem pode entrar na manutenção e nas cidades bloqueadas além da staff: userId -> nome.
	whitelist: { [string]: string },
}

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

-- O que o jogador tem para entrar. access = staff ou whitelist (entra na manutenção e nas
-- cidades bloqueadas).
export type Facts = { hours: number, vip: boolean, bypass: boolean, access: boolean? }

export type View = {
	id: string,
	kind: Kind,
	players: number,
	max: number,
	online: boolean,
	queueSize: number,
	position: number?, -- posição do jogador na fila desta cidade
	queued: boolean,
	locked: boolean,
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
			table.insert(list, { id = item.id, kind = item.kind, locked = if item.locked == true then true else nil })
		end
	end
	return list, problems
end

Rules.validId = validId

-- Manutenção ligada sem mensagem: cada jogador vê o texto padrão no seu idioma.
Rules.MAINTENANCE_DEFAULT = "*"

-- O estado guardado, conferido. Sem lista no banco, vale a do painel (configCities).
function Rules.state(raw: any, configCities: any): State
	local saved = if type(raw) == "table" then raw else {}
	local stored = type(saved.cities) == "table"
	local cities = Rules.cityList(if stored then saved.cities else configCities)
	local whitelist = {}
	if type(saved.whitelist) == "table" then
		for userId, name in saved.whitelist do
			if type(userId) == "string" and tonumber(userId) and type(name) == "string" then
				whitelist[userId] = name
			end
		end
	end
	local maintenance = saved.maintenance
	return {
		cities = cities,
		stored = stored,
		maintenance = if type(maintenance) == "string" and maintenance ~= "" then maintenance else nil,
		whitelist = whitelist,
	}
end

-- O estado como vai para o banco (a lista só é gravada depois que alguém a muda).
function Rules.pack(state: State): { [string]: any }
	local cities = nil
	if state.stored then
		cities = {}
		for _, city in state.cities do
			table.insert(cities, { id = city.id, kind = city.kind, locked = city.locked })
		end
	end
	return { cities = cities, maintenance = state.maintenance, whitelist = state.whitelist }
end

-- /season reset: a segunda vez (com confirm) só vale se a primeira foi do mesmo staff, para a
-- mesma cidade, há no máximo window segundos.
function Rules.confirmed(asked: { city: string, at: number }?, cityId: string, now: number, window: number): boolean
	return asked ~= nil and asked.city == cityId and now - asked.at <= window
end

function Rules.find(list: { CityDef }, id: string): CityDef?
	for _, city in list do
		if city.id == id then
			return city
		end
	end
	return nil
end

-- nil se pode entrar; senão a chave do motivo e as variáveis. maintenance = o jogo está em
-- manutenção (só staff e whitelist entram).
function Rules.requirement(
	city: CityDef,
	facts: Facts,
	experiencedHours: number,
	maintenance: boolean?
): (string?, { [string]: any }?)
	if maintenance and not facts.access then
		return "cities.need.maintenance", nil
	end
	if city.locked and not facts.access then
		return "cities.need.unlocked", nil
	end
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

-- Atributos no Workspace da Cidade, escritos só pelo servidor: que cidade é esta, para o cliente.
Rules.HERE = { kind = "VoxelCityKind", number = "VoxelCityNumber", max = "VoxelCityMax" }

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
	userId: number,
	maintenance: boolean?
): View
	local online = Rules.online(entry, now, config.offlineAfterSeconds)
	local blocked, blockedArgs = Rules.requirement(city, facts, config.experiencedHours, maintenance)
	return {
		id = city.id,
		kind = city.kind,
		locked = city.locked == true,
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
