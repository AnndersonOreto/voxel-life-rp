--!strict
-- Regras das punições, sem nada do Roblox (fáceis de testar).

local Rules = {}

-- Tipos de registro no histórico.
Rules.KINDS = { "warn", "unwarn", "kick", "mute", "unmute", "ban", "unban", "jail", "unjail" }

Rules.FOREVER = -1

-- Quem pune precisa ter cargo maior que o do alvo. O dono pune qualquer um; ninguém pune
-- o dono, a não ser outro dono.
function Rules.outranks(actorWeight: number, actorOwner: boolean, targetWeight: number, targetOwner: boolean): boolean
	if actorOwner then
		return true
	end
	if targetOwner then
		return false
	end
	return actorWeight > targetWeight
end

-- Confere uma duração contra o limite do cargo (segundos; math.huge = sem limite).
-- seconds nil = para sempre. Devolve nil se pode, ou a chave do problema.
function Rules.durationProblem(seconds: number?, limit: number?): string?
	local max = limit or 0
	if seconds == nil then
		return if max == math.huge then nil else "punish.err.forever"
	end
	if max <= 0 then
		return "punish.err.noLimit"
	end
	if seconds > max then
		return "punish.err.limit"
	end
	return nil
end

-- O mute vale agora?
function Rules.muted(mutedUntil: number, now: number): boolean
	return mutedUntil == Rules.FOREVER or mutedUntil > now
end

-- Acrescenta um registro e corta os mais velhos.
function Rules.addHistory(history: { any }, entry: any, limit: number)
	table.insert(history, entry)
	while #history > limit do
		table.remove(history, 1)
	end
end

-- Aplica uma operação de punição na seção global do jogador (só os dados).
-- Devolve "kick" (expulsar agora), "late" (kick que chegou depois da janela: ignorar),
-- "ok" ou o texto do problema.
function Rules.applyOp(section: any, body: any, limit: number, now: number): string
	local entry = body.entry
	if body.op == "kick" then
		if now > (body.expires or 0) then
			return "late"
		end
		Rules.addHistory(section.history, entry, limit)
		return "kick"
	elseif body.op == "mute" then
		section.mutedUntil = body.untilTime
		section.muteReason = entry.reason or ""
	elseif body.op == "unmute" then
		section.mutedUntil = 0
		section.muteReason = ""
	elseif body.op == "jail" then
		section.jailLeft = body.seconds
		section.jailReason = entry.reason or ""
	elseif body.op == "unjail" then
		section.jailLeft = 0
		section.jailReason = ""
	elseif body.op == "warn" then
		section.warns = (section.warns or 0) + 1
		-- Chegou ao limite: o tempban automático já foi dado; zera e registra o ban.
		if body.banEntry then
			Rules.addHistory(section.history, entry, limit)
			section.warns = 0
			entry = body.banEntry
		end
	elseif body.op == "unwarn" then
		section.warns = math.max(0, (section.warns or 0) - (body.amount or 1))
	elseif body.op ~= "ban" and body.op ~= "unban" then
		return "operação desconhecida"
	end
	Rules.addHistory(section.history, entry, limit)
	return "ok"
end

-- A próxima advertência dá o tempban automático?
function Rules.warnReachesLimit(current: number, warnLimit: number): boolean
	return current + 1 >= warnLimit
end

-- Como a seção vai ficar quando o jogador entrar: aplica as operações que esperam na fila
-- (os kicks ficam de fora: quem estava offline não é expulso depois).
function Rules.preview(section: any, pending: { any }, limit: number, now: number): any
	for _, body in pending do
		if type(body) == "table" and body.op ~= "kick" then
			Rules.applyOp(section, body, limit, now)
		end
	end
	return section
end

-- Quantos registros de um tipo.
function Rules.count(history: { any }, kind: string): number
	local total = 0
	for _, entry in history do
		if entry.kind == kind then
			total += 1
		end
	end
	return total
end

return Rules
