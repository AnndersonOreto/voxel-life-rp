--!strict
-- Regras das denúncias, sem nada do Roblox (fáceis de testar).

local Rules = {}

-- Quantas denúncias o perfil guarda (/myreports).
Rules.MINE = 10
-- Tamanho máximo do motivo e da nota.
Rules.MAX_TEXT = 200
-- Quantas denúncias abertas o jogo guarda na fila (proteção contra encher o banco).
Rules.MAX_QUEUE = 500

export type Summary = {
	at: number,
	reporter: number,
	reporterName: string,
	target: number,
	targetName: string,
	reason: string,
	place: string,
	claimedBy: string?,
}

-- Pode mandar uma denúncia nova? Devolve nil ou (chave do problema, args).
-- queue: as abertas ({ [id] = Summary }); config: o Config do módulo.
function Rules.check(
	queue: { [string]: Summary },
	reporter: number,
	target: number,
	lastAt: number,
	now: number,
	config: any
): (string?, { [string]: any }?)
	if reporter == target then
		return "report.err.self", nil
	end
	if now - lastAt < config.cooldownSeconds then
		return "report.err.cooldown", { seconds = config.cooldownSeconds - (now - lastAt) }
	end
	local open = 0
	local total = 0
	for _, entry in queue do
		total += 1
		if entry.reporter == reporter then
			open += 1
			if entry.target == target and now - entry.at < config.sameTargetSeconds then
				return "report.err.same", nil
			end
		end
	end
	if open >= config.maxOpen then
		return "report.err.maxOpen", { max = config.maxOpen }
	end
	if total >= Rules.MAX_QUEUE then
		return "report.err.full", nil
	end
	return nil, nil
end

-- As abertas em ordem, as mais antigas primeiro (quem espera há mais tempo vem antes).
function Rules.ordered(queue: { [string]: Summary }): { { id: number, entry: Summary } }
	local list = {}
	for id, entry in queue do
		table.insert(list, { id = tonumber(id) :: number, entry = entry })
	end
	table.sort(list, function(a, b)
		if a.entry.at ~= b.entry.at then
			return a.entry.at < b.entry.at
		end
		return a.id < b.id
	end)
	return list
end

-- Guarda uma mensagem no histórico curto de chat de um jogador (as mais novas no fim),
-- tirando as velhas e as que passam do limite.
function Rules.remember(buffer: { any }, entry: any, now: number, maxCount: number, maxAge: number): { any }
	table.insert(buffer, entry)
	local first = 1
	while first <= #buffer and (now - buffer[first].at > maxAge or #buffer - first + 1 > maxCount) do
		first += 1
	end
	if first > 1 then
		return table.move(buffer, first, #buffer, 1, {})
	end
	return buffer
end

-- As mensagens que ainda valem como prova (até maxAge segundos atrás).
function Rules.recent(buffer: { any }?, now: number, maxCount: number, maxAge: number): { any }
	local list = {}
	for _, entry in buffer or {} do
		if now - entry.at <= maxAge then
			table.insert(list, entry)
		end
	end
	while #list > maxCount do
		table.remove(list, 1)
	end
	return list
end

-- Põe uma denúncia na lista do perfil (as mais novas primeiro, até MINE).
function Rules.addMine(mine: { any }, item: any): { any }
	table.insert(mine, 1, item)
	while #mine > Rules.MINE do
		table.remove(mine)
	end
	return mine
end

-- Marca como fechada na lista do perfil. Devolve se achou.
function Rules.closeMine(mine: { any }, id: number, note: string): boolean
	for _, item in mine do
		if item.id == id then
			item.status = "closed"
			item.note = note
			return true
		end
	end
	return false
end

-- Dia (UTC) de um instante, para o índice das fechadas: "2026-12-20".
function Rules.day(at: number): string
	local date = DateTime.fromUnixTimestamp(math.floor(at)):ToUniversalTime()
	return string.format("%04d-%02d-%02d", date.Year, date.Month, date.Day)
end

-- Os dias do índice que já passaram da retenção.
function Rules.expiredDays(days: { string }, now: number, retentionDays: number): { string }
	local limit = Rules.day(now - retentionDays * 86400)
	local list = {}
	for _, day in days do
		if day < limit then
			table.insert(list, day)
		end
	end
	return list
end

return Rules
