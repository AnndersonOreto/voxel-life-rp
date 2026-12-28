--!strict
-- As regras das profissões, sem acesso a serviços (servidor e cliente usam as mesmas): quem pode
-- pegar uma vaga, a experiência e os cargos, e as mudanças feitas pela staff.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Jobs = require(ReplicatedStorage.Shared.Jobs)

local Catalog = require(script.Parent.Catalog)

local Rules = {}

Rules.NONE = Jobs.NONE
Rules.MAX_XP = 1e9

-- xp: quanto precisa para subir a ele (sem xp, só a staff ou o módulo dá). salary: no lugar do
-- salário da profissão.
export type Rank = { id: string, xp: number?, salary: number? }

-- O que fica salvo de cada jogador (DataSchema do módulo).
export type Section = {
	job: string,
	takenAt: number,
	xp: { [string]: number },
	rank: { [string]: string },
	bans: { [string]: number },
}

-- O que decide se o jogador pode pegar a vaga. bans: profissão -> até quando.
export type Facts = {
	job: string,
	takenAt: number,
	bans: { [string]: number },
	open: { [string]: boolean },
	level: number,
	needed: number,
	vip: boolean,
	now: number,
	cooldown: number,
}

-- Quantos segundos faltam para poder trocar de profissão.
function Rules.wait(takenAt: number, now: number, cooldown: number): number
	return math.clamp(takenAt + cooldown - now, 0, cooldown)
end

-- Por que não dá para pegar a vaga: o nome do motivo e o número dele (nível ou segundos), ou nil.
-- O motivo que não muda tão cedo vem primeiro.
function Rules.refusal(id: string, facts: Facts): (string?, number?)
	local job = Catalog.get(id)
	if job == nil then
		return "unknown", nil
	elseif id == facts.job then
		return "mine", nil
	elseif id == Rules.NONE then
		return nil, nil -- pedir demissão pode sempre
	elseif not facts.open[id] then
		return "soon", nil
	end
	local banned = facts.bans[id]
	if banned and banned > facts.now then
		return "banned", banned - facts.now
	elseif job.vip and not facts.vip then
		return "vip", nil
	elseif facts.level < facts.needed then
		return "level", facts.needed
	end
	local wait = Rules.wait(facts.takenAt, facts.now, facts.cooldown)
	if wait > 0 then
		return "wait", wait
	end
	return nil, nil
end

-- O cargo que a experiência já alcança, subindo um a um a partir do atual. Um cargo sem `xp` no
-- caminho para a subida.
function Rules.rankFor(ranks: { Rank }, current: string?, xp: number): string?
	local at = 0
	for index, rank in ranks do
		if rank.id == current then
			at = index
		end
	end
	while ranks[at + 1] and ranks[at + 1].xp and xp >= (ranks[at + 1].xp :: number) do
		at += 1
	end
	return if ranks[at] then ranks[at].id else nil
end

-- Uma mudança da staff. Vale também para quem está fora (chega quando ele entrar).
export type Operation = {
	job: string?, -- põe na profissão
	rank: string?, -- com job: o cargo; sozinho: o cargo na profissão atual
	at: number?, -- com job: quando
	xp: number?, -- experiência na profissão atual (add: soma)
	add: boolean?,
	cooldown: boolean?, -- zera a espera
	ban: string?, -- proíbe esta profissão
	till: number?, -- com ban: até quando (0 = libera)
}

-- Aplica na seção. Devolve o problema, ou nil.
function Rules.apply(section: Section, operation: any): string?
	if type(operation) ~= "table" then
		return "mudança inválida"
	end
	if operation.job then
		if Catalog.get(operation.job) == nil then
			return "profissão desconhecida"
		end
		section.job = operation.job
	end
	if operation.rank then
		section.rank[section.job] = operation.rank
	end
	if operation.xp then
		local xp = if operation.add then (section.xp[section.job] or 0) + operation.xp else operation.xp
		section.xp[section.job] = math.clamp(xp, 0, Rules.MAX_XP)
	end
	if operation.cooldown then
		section.takenAt = 0
	end
	if operation.ban then
		local till = operation.till or 0
		section.bans[operation.ban] = if till > 0 then till else nil
		if till > 0 and section.job == operation.ban then
			section.job = Rules.NONE
		end
	end
	return nil
end

return Rules
