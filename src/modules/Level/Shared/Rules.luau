--!strict
-- As contas do nível (funções puras).

local Rules = {}

-- Atributos no Player, escritos só pelo servidor: a HUD, a lista de jogadores, as tags e o
-- app Perfil leem daqui.
Rules.LEVEL = "Level"
Rules.XP = "Xp"
Rules.AFK = "Afk"

Rules.MIN_LEVEL = 0 -- onde todo jogador começa
Rules.MAX_LEVEL = 1000

export type Progress = { level: number, xp: number, seconds: number }

-- Soma tempo ativo. Devolve quantos níveis subiu.
function Rules.advance(progress: Progress, seconds: number, minutesPerXp: number, xpPerLevel: number): number
	local needed = minutesPerXp * 60
	progress.seconds += seconds
	while progress.seconds >= needed do
		progress.seconds -= needed
		progress.xp += 1
	end
	local gained = 0
	while progress.xp >= xpPerLevel do
		progress.xp -= xpPerLevel
		if progress.level < Rules.MAX_LEVEL then
			progress.level += 1
			gained += 1
		end
	end
	return gained
end

function Rules.clampLevel(level: number): number
	return math.clamp(math.floor(level), Rules.MIN_LEVEL, Rules.MAX_LEVEL)
end

-- Minutos (arredondados para cima) até o próximo nível.
function Rules.minutesLeft(progress: Progress, minutesPerXp: number, xpPerLevel: number): number
	local total = (xpPerLevel - progress.xp) * minutesPerXp * 60 - progress.seconds
	return math.max(1, math.ceil(total / 60))
end

-- 5400 -> "1h 30min". Sem palavras, então vale nos dois idiomas.
function Rules.hours(seconds: number): string
	local minutes = math.floor(seconds / 60)
	local hours = minutes // 60
	return if hours > 0 then `{hours}h {minutes % 60}min` else `{minutes}min`
end

return Rules
