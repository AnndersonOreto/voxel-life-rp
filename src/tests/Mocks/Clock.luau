--!strict
-- Relógio falso: o tempo só anda quando o teste manda.
--   local clock = Clock.new(1000)
--   modulo.new({ now = clock.now })
--   clock.advance(60)

export type Clock = {
	now: () -> number,
	advance: (seconds: number) -> (),
	set: (time: number) -> (),
}

local Clock = {}

function Clock.new(start: number?): Clock
	local current = start or 0
	return {
		now = function(): number
			return current
		end,
		advance = function(seconds: number)
			assert(seconds >= 0, "Clock.advance: o tempo não volta")
			current += seconds
		end,
		set = function(time: number)
			current = time
		end,
	}
end

return Clock
