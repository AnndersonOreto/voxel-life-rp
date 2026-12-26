--!strict
-- Quando um pé toca o chão, visto pela própria animação: os pés se afastam no sentido do
-- movimento, e logo depois da maior distância o da frente pousa. Assim o som acompanha andar,
-- correr e mancar sem nenhum tempo marcado.

local Stride = {}

local SMALLEST = 0.4 -- studs entre os pés: menos que isso é só o corpo balançando
local FALLEN = 0.75 -- pousou quando a distância cai para esta parte da maior
local LONGEST = 10 -- studs sem nenhum passo (animação parada de longe): toca assim mesmo

export type State = { front: number, widest: number, done: boolean, moved: number }

function Stride.new(): State
	return { front = 0, widest = 0, done = false, moved = 0 }
end

-- `apart`: do pé direito ao esquerdo, no sentido do movimento. `moved`: studs desde a última vez.
function Stride.step(state: State, apart: number, moved: number): boolean
	local front = if apart >= 0 then 1 else -1
	if front ~= state.front then
		state.front, state.widest, state.done = front, 0, false
	end
	local wide = math.abs(apart)
	state.widest = math.max(state.widest, wide)
	state.moved += moved
	local landed = not state.done and state.widest >= SMALLEST and wide <= state.widest * FALLEN
	if landed then
		state.done = true
	end
	if landed or state.moved >= LONGEST then
		state.moved = 0
		return true
	end
	return false
end

return Stride
