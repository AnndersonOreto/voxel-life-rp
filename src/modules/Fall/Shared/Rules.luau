--!strict
-- As regras da queda (funções puras): quanto caiu, quanto machuca.

local Rules = {}

-- Atributos no HumanoidRootPart. O servidor escreve o primeiro; a simulação, o segundo.
Rules.LIMP_UNTIL = "MancaAte" -- time() em que para de mancar
Rules.LIMPING = "Mancando" -- a mancada pôs a velocidade no personagem

Rules.WALK_SPEED = 16

export type Tuning = { limpSpeed: number }
-- Os dois lados copiam da configuração ao começar e quando ela muda.
Rules.tuning = { limpSpeed = 8 } :: Tuning

function Rules.tune(config: any)
	Rules.tuning = { limpSpeed = config.limpSpeed }
end

-- Vida que a queda tira. Continua subindo depois da altura fatal: quem tem mais de 100 de vida
-- aguenta uma queda um pouco maior.
function Rules.damage(studs: number, safe: number, lethal: number): number
	if studs <= safe then
		return 0
	end
	return math.ceil((studs - safe) / math.max(1, lethal - safe) * 100)
end

-- A queda, passo a passo --------------------------------------------------------------------

local TELEPORT_STUDS = 8 -- um pulo de posição maior que este, além do que a velocidade explica

export type Track = {
	peak: number, -- o ponto mais alto desde que saiu do chão
	speeds: { number }, -- as últimas velocidades de descida no ar
	exempt: boolean, -- esta queda não conta (teleporte, voo da staff, acabou de nascer)
	last: Vector3?,
}

export type Step = {
	position: Vector3,
	velocity: Vector3,
	dt: number,
	gravity: number,
	grounded: boolean,
	safe: boolean, -- nadando, na escada ou sentado: a queda recomeça dali
	held: boolean, -- voando ou congelado pela staff
}

function Rules.newTrack(): Track
	return { peak = -math.huge, speeds = {}, exempt = true, last = nil }
end

local function fastest(track: Track): number
	local most = 0
	for _, speed in track.speeds do
		most = math.max(most, speed)
	end
	return most
end

-- Devolve a altura da queda quando ela termina no chão, ou nil. A altura é a menor entre a que
-- ele desceu e a que explica a velocidade da batida: assim paraquedas, elevador e plataforma
-- que desce não contam.
function Rules.track(track: Track, step: Step): number?
	local y = step.position.Y
	local expected = math.max(step.velocity.Magnitude, fastest(track)) * step.dt * 2
	local jumped = track.last ~= nil and (step.position - track.last).Magnitude > expected + TELEPORT_STUDS
	track.last = step.position

	if step.held or jumped then
		track.exempt = true
		track.peak = y
		table.clear(track.speeds)
	end
	if step.held then
		return nil
	end
	if step.safe then
		track.exempt = false
		track.peak = y
		table.clear(track.speeds)
		return nil
	end
	if not step.grounded then
		track.peak = math.max(track.peak, y)
		table.insert(track.speeds, 1, math.max(0, -step.velocity.Y))
		track.speeds[4] = nil
		return nil
	end

	local studs = 0
	if not track.exempt and #track.speeds > 0 then
		-- O que ele ainda acelerou entre o último passo no ar e o chão.
		local speed = fastest(track) + step.gravity * step.dt
		studs = math.min(track.peak - y, speed * speed / (2 * step.gravity))
	end
	track.exempt = false
	track.peak = y
	table.clear(track.speeds)
	return if studs > 0 then studs else nil
end

return Rules
