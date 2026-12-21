--!strict
-- Relógio do jogo (funções puras). O dia tem duas partes com velocidades próprias:
-- do amanhecer (dawn) ao anoitecer (dusk) em dayMinutes, e a noite em nightMinutes.
-- Com o padrão (dia das 5h às 21h em 16 min, noite em 8 min), 1 hora do jogo = 1 minuto.
--
-- A hora não é guardada: ela sai do relógio do servidor (segundos) somado a um
-- deslocamento (offset) da cidade. Assim a hora segue certa através dos restarts e
-- da troca de servidor, e mudar a hora (/time set) é só trocar o deslocamento.

local Clock = {}

export type Cycle = {
	dawn: number, -- hora em que o dia começa (0–24)
	dusk: number, -- hora em que a noite começa (0–24)
	dayMinutes: number, -- minutos reais do dia
	nightMinutes: number, -- minutos reais da noite
}

export type State = {
	offset: number, -- segundos somados ao relógio do servidor
	frozen: boolean, -- parado numa hora (/time freeze)
	frozenHour: number, -- a hora parada
}

local function wrap(value: number, size: number): number
	return value - math.floor(value / size) * size
end

-- Quantas horas do jogo dura o dia e a noite.
function Clock.spans(cycle: Cycle): (number, number)
	local dayHours = wrap(cycle.dusk - cycle.dawn, 24)
	if dayHours == 0 then
		dayHours = 24
	end
	return dayHours, 24 - dayHours
end

-- Duração de um ciclo completo, em segundos reais.
function Clock.length(cycle: Cycle): number
	return (cycle.dayMinutes + cycle.nightMinutes) * 60
end

-- Hora do jogo (0 a 24, com fração) no instante `now` (segundos), com o deslocamento.
function Clock.hourAt(now: number, offset: number, cycle: Cycle): number
	local dayHours, nightHours = Clock.spans(cycle)
	local dayLength, nightLength = cycle.dayMinutes * 60, cycle.nightMinutes * 60
	local phase = wrap(now + offset, dayLength + nightLength)
	if phase < dayLength or nightLength <= 0 then
		return wrap(cycle.dawn + phase / dayLength * dayHours, 24)
	end
	return wrap(cycle.dusk + (phase - dayLength) / nightLength * nightHours, 24)
end

-- O deslocamento que faz o relógio marcar `hour` no instante `now`.
function Clock.offsetFor(hour: number, now: number, cycle: Cycle): number
	local dayHours, nightHours = Clock.spans(cycle)
	local dayLength, nightLength = cycle.dayMinutes * 60, cycle.nightMinutes * 60
	local sinceDawn = wrap(hour - cycle.dawn, 24)
	local phase
	if sinceDawn < dayHours or nightHours <= 0 then
		phase = sinceDawn / dayHours * dayLength
	else
		phase = dayLength + (sinceDawn - dayHours) / nightHours * nightLength
	end
	return wrap(phase - now, dayLength + nightLength)
end

-- Hora atual de um estado (parado ou correndo).
function Clock.hour(state: State, now: number, cycle: Cycle): number
	if state.frozen then
		return wrap(state.frozenHour, 24)
	end
	return Clock.hourAt(now, state.offset, cycle)
end

-- Posição do sol (Lighting.ClockTime) para uma hora do jogo. No céu do Roblox o sol nasce
-- às 6h e se põe às 18h; o dia do jogo (dawn → dusk) é esticado para caber nesse arco,
-- e a noite no resto. Assim o pôr do sol acontece no anoitecer do jogo.
Clock.SUNRISE = 6
Clock.SUNSET = 18
function Clock.sunHour(hour: number, cycle: Cycle): number
	local dayHours, nightHours = Clock.spans(cycle)
	local sinceDawn = wrap(hour - cycle.dawn, 24)
	local sunDay = Clock.SUNSET - Clock.SUNRISE
	if sinceDawn < dayHours or nightHours <= 0 then
		return wrap(Clock.SUNRISE + sinceDawn / dayHours * sunDay, 24)
	end
	return wrap(Clock.SUNSET + (sinceDawn - dayHours) / nightHours * (24 - sunDay), 24)
end

-- É noite nessa hora? (do anoitecer até o amanhecer)
function Clock.isNight(hour: number, cycle: Cycle): boolean
	local dayHours = Clock.spans(cycle)
	return wrap(hour - cycle.dawn, 24) >= dayHours
end

-- "20:30"
function Clock.format(hour: number): string
	local minutes = math.floor(wrap(hour, 24) * 60 + 1e-6)
	return string.format("%02d:%02d", minutes // 60, minutes % 60)
end

-- Lê uma hora digitada: "20", "8", "20:30", "20h", "20h30", "8,5", "8.5". Devolve nil se inválida.
function Clock.parse(text: string): number?
	local lower = string.gsub(string.lower(text), "%s", "")
	local h, m = string.match(lower, "^(%d%d?)[:h](%d%d)$")
	if h == nil then
		h = string.match(lower, "^(%d%d?)h?$")
		m = "0"
	end
	if h then
		local hours, minutes = tonumber(h) :: number, tonumber(m) :: number
		if hours > 24 or minutes > 59 or (hours == 24 and minutes > 0) then
			return nil
		end
		return wrap(hours + minutes / 60, 24)
	end
	local decimal = string.match(lower, "^(%d%d?[%.,]%d+)$")
	if decimal then
		local value = tonumber((string.gsub(decimal, ",", "."))) :: number
		if value >= 24 then
			return nil
		end
		return value
	end
	return nil
end

return Clock
