--!strict
-- Regras do módulo Staff, sem nada do Roblox (fáceis de testar).

local Rules = {}

-- Velocidades da simulação (studs/s).
Rules.FLY_SPEED = 60
Rules.WALK_SPEED = 16

-- Para onde o fly leva num passo, dado o controle (direção de andar e sobe/desce).
function Rules.flyStep(position: Vector3, move: Vector3, up: boolean, down: boolean, speed: number, dt: number): Vector3
	local vertical = (if up then 1 else 0) - (if down then 1 else 0)
	local direction = Vector3.new(move.X, vertical, move.Z)
	if direction.Magnitude > 1 then
		direction = direction.Unit
	end
	return position + direction * speed * dt
end

-- Um nome de local válido: minúsculas, números, - e _, de 1 a 24. Devolve o nome
-- normalizado ou nil.
function Rules.placeName(text: string): string?
	local name = string.lower(text)
	if #name < 1 or #name > 24 or not string.match(name, "^[%w_%-]+$") then
		return nil
	end
	return name
end

-- O /announce aceita "-g" no começo da mensagem para todas as cidades e o Lobby.
-- Devolve (mensagem sem o -g, se é global).
function Rules.announceScope(message: string): (string, boolean)
	local rest = string.match(message, "^%-[gG]%s+(.+)$")
	if rest then
		return rest, true
	end
	return message, false
end

-- Quem recebe uma mensagem entre servidores: "*" = todos; senão, só o servidor daquele lugar.
function Rules.delivers(to: string, here: string): boolean
	return to == "*" or to == here
end

-- Guarda um CFrame de forma que caiba num DataStore (posição e giro em Y).
function Rules.packPlace(position: Vector3, yaw: number, by: string, at: number): { [string]: any }
	local function round(value: number): number
		return math.floor(value * 10 + 0.5) / 10
	end
	return { x = round(position.X), y = round(position.Y), z = round(position.Z), yaw = round(yaw), by = by, at = at }
end

function Rules.unpackPlace(packed: { [string]: any }): CFrame
	return CFrame.new(packed.x, packed.y, packed.z) * CFrame.Angles(0, math.rad(packed.yaw or 0), 0)
end

-- Situação de um jogador para o /seen: "here" (neste servidor), "online" (em outro) ou
-- "offline"; e há quantos segundos foi visto.
function Rules.seenState(here: boolean, online: boolean, seenAt: number, now: number): (string, number)
	if here then
		return "here", 0
	end
	return if online then "online" else "offline", math.max(0, now - seenAt)
end

return Rules
