--!strict
-- Confere o movimento entre duas amostras da posição de um jogador (funções puras).
--
-- Com o Server Authority ligado, o servidor é quem move o personagem padrão: speed, fly e
-- teleporte do cliente não funcionam. Esta conferência pega o que escapar (veículos,
-- mecânicas novas, bugs) e só SINALIZA para a staff; não pune nem desfaz nada.

local Movement = {}

export type Sample = { position: Vector3, time: number }

export type Limits = {
	-- Velocidade horizontal máxima aceita (studs/s).
	maxSpeed: number,
	-- Distância horizontal numa amostra que já conta como teleporte.
	teleportDistance: number,
}

-- Folga sobre a velocidade de caminhada (pulo, rampas, empurrões).
Movement.WALK_MARGIN = 1.5
Movement.WALK_SLACK = 8
-- Velocidade máxima aceita sentado num veículo (studs/s).
Movement.VEHICLE_MAX_SPEED = 300
Movement.TELEPORT_DISTANCE = 150

function Movement.limits(walkSpeed: number, seated: boolean): Limits
	if seated then
		return { maxSpeed = Movement.VEHICLE_MAX_SPEED, teleportDistance = Movement.TELEPORT_DISTANCE }
	end
	return {
		maxSpeed = math.max(walkSpeed, 16) * Movement.WALK_MARGIN + Movement.WALK_SLACK,
		teleportDistance = Movement.TELEPORT_DISTANCE,
	}
end

-- Devolve o tipo ("teleport" ou "speed") e o detalhe, ou nil se está tudo certo.
-- Só conta o deslocamento horizontal: cair não é trapaça.
function Movement.check(previous: Sample, current: Sample, limits: Limits): (string?, string?)
	local elapsed = current.time - previous.time
	if elapsed <= 0 then
		return nil, nil
	end
	local delta = current.position - previous.position
	local distance = Vector3.new(delta.X, 0, delta.Z).Magnitude
	if distance ~= distance then
		return nil, nil
	end
	if distance >= limits.teleportDistance then
		return "teleport", string.format("%.0f studs em %.2f s", distance, elapsed)
	end
	local speed = distance / elapsed
	if speed > limits.maxSpeed then
		return "speed", string.format("%.0f studs/s (limite %.0f)", speed, limits.maxSpeed)
	end
	return nil, nil
end

return Movement
