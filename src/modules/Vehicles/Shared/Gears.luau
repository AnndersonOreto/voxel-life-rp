--!strict
-- As marchas e o giro do motor, para o som e o velocímetro. É só aparência: a força do carro não
-- muda com a marcha.

local Gears = {}

-- Até que parte da velocidade máxima vai cada marcha.
Gears.TOPS = { 0.17, 0.34, 0.53, 0.76, 1.04 }
Gears.IDLE = 0.13 -- giro com o carro parado (de 0 a 1)
local UP = 0.94 -- sobe a marcha
local DOWN = 0.42 -- e desce; mais baixo que o giro logo depois de subir, para não ficar trocando
local STILL = 0.6 -- studs/s

export type Spec = { topSpeed: number, reverseSpeed: number }

-- gear: -1 é a ré, 0 é parado. speed: studs/s, negativo de ré. gas: de -1 a 1.
-- Devolve a marcha nova e o giro, de 0 a 1.
function Gears.step(gear: number, speed: number, gas: number, spec: Spec): (number, number)
	if math.abs(speed) < STILL and gas == 0 then
		return 0, Gears.IDLE
	end
	if speed < -STILL or (speed < STILL and gas < 0) then
		local share = math.min(math.abs(speed) / spec.reverseSpeed, 1)
		return -1, math.max(Gears.IDLE + 0.12 * math.abs(gas), share * 0.75)
	end
	local share = math.max(speed, 0) / spec.topSpeed
	local now = math.clamp(gear, 1, #Gears.TOPS)
	while now < #Gears.TOPS and share / Gears.TOPS[now] >= UP do
		now += 1
	end
	while now > 1 and share / Gears.TOPS[now] < DOWN do
		now -= 1
	end
	return now, math.clamp(share / Gears.TOPS[now], Gears.IDLE + 0.12 * math.max(gas, 0), 1)
end

function Gears.name(gear: number): string
	return if gear < 0 then "R" elseif gear == 0 then "N" else tostring(gear)
end

return Gears
