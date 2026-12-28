--!strict
-- As contas das setas que movem um ponto dentro do jogo (VOX-127). Puras, sem serviços.

local GizmoMath = {}

GizmoMath.FAR = 250 -- quanto dá para puxar de uma vez, em studs

-- Onde o raio do mouse passa mais perto de uma reta (origin, axis unitário): a distância na reta.
-- nil: o raio está quase paralelo a ela, e qualquer tremida daria um salto.
function GizmoMath.along(origin: Vector3, axis: Vector3, from: Vector3, direction: Vector3): number?
	local ray = direction.Unit
	local dot = axis:Dot(ray)
	local slant = 1 - dot * dot
	if slant < 0.002 then
		return nil
	end
	local gap = origin - from
	local distance = (dot * ray:Dot(gap) - axis:Dot(gap)) / slant
	return if math.abs(distance) > GizmoMath.FAR then nil else distance
end

-- Onde o raio encontra o plano deitado na altura y. nil: aponta para o outro lado, ou longe demais.
function GizmoMath.onFloor(y: number, from: Vector3, direction: Vector3): Vector3?
	local ray = direction.Unit
	if math.abs(ray.Y) < 0.02 then
		return nil
	end
	local distance = (y - from.Y) / ray.Y
	if distance <= 0 or distance > GizmoMath.FAR * 2 then
		return nil
	end
	return from + ray * distance
end

-- Distância de um ponto da tela a um traço.
function GizmoMath.toSegment(point: Vector2, a: Vector2, b: Vector2): number
	local line = b - a
	local size = line:Dot(line)
	local at = if size < 1e-6 then 0 else math.clamp((point - a):Dot(line) / size, 0, 1)
	return (point - (a + line * at)).Magnitude
end

-- O giro (graus) de quem olha de `from` para `to`, como o yaw de um lugar.
function GizmoMath.yawTo(from: Vector3, to: Vector3): number
	return math.deg(math.atan2(from.X - to.X, from.Z - to.Z))
end

function GizmoMath.snap(value: number, step: number): number
	return math.round(value / step) * step
end

return GizmoMath
