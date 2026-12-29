--!strict
-- A física do carro (VOX-44): só contas, sem tocar em nada do jogo. O servidor e a previsão do
-- cliente usam a mesma, e os testes simulam a ladeira aqui.
--
-- O carro é uma caixa só, com 4 raios para o chão no lugar das rodas. Cada raio dá três forças: a
-- mola (segura o carro), o motor ou o freio (para a frente) e o pneu (não deixa ir de lado).
--
-- A gravidade do jogo é 196, vinte vezes a da vida real: numa ladeira de 13 graus ela puxa o carro
-- para trás com mais força do que um motor de Toolbox tem. Por isso o motor daqui soma o peso da
-- ladeira, e o carro parado fica parado.

local Physics = {}

export type Spec = {
	topSpeed: number, -- studs/s
	reverseSpeed: number,
	acceleration: number, -- studs/s², no plano
	braking: number,
	grip: number, -- quanto o pneu aguenta, em pesos do carro
	cornering: number, -- aceleração de lado que a direção deixa pedir: abaixo do grip, não escorrega
	steer: number, -- graus que a roda vira parada
	wheels: { Vector3 }, -- x, raio e z do centro de cada roda; z negativo é a frente
}

export type Body = {
	base: CFrame, -- no chão, no meio do carro, olhando para a frente
	center: Vector3, -- centro de massa
	velocity: Vector3,
	angular: Vector3,
	mass: number,
	gravity: number,
}

export type Input = {
	gas: number, -- de -1 (freio e ré) a 1
	hand: boolean, -- freio de mão
	angle: number, -- da roda da frente, em radianos; positivo é direita
	rest: Vector3?, -- parado: o quanto falta para voltar ao lugar em que parou
}

-- Do ponto de cima até o chão: distância e normal, ou nil no ar.
export type Cast = (from: Vector3, direction: Vector3) -> (number?, Vector3?)

local SAG = 0.55 -- studs que a mola afunda com o carro parado
local REACH = 1.6 -- de onde sai o raio, acima do centro da roda
local DAMPING = 15 -- por segundo
local HEAVIEST = 2.6 -- pesos que uma mola aguenta num tranco
local ROLL = 0.22 -- quanto da altura das forças inclina o carro: baixo não capota
local LATERAL = 0.45 -- parte do escorregão que o pneu corrige num passo
local HOLD_SPEED = 3 -- abaixo disto, sem acelerar, o carro para e fica
local HOLD = 0.35
local RETURN = 3 -- por segundo: parado, volta ao lugar em que parou, sem escorregar aos poucos
local COAST = 9 -- studs/s² sem acelerar, no plano ou na descida
local CLIMB = 0.9 -- quanto do peso da ladeira o motor vence
local SLIDE = 0.4 -- aderência das rodas de trás com o freio de mão
local HAND_BRAKING = 55
local STEER_SPEED = math.rad(150)
local LEVEL = 26 -- no ar, volta a ficar de rodas para baixo
local LEVEL_DAMPING = 5
local ARM = 22 -- (raio de giro)²: transforma aceleração de giro em torque
local YAW_DAMPING = 0.8

Physics.SAG = SAG
Physics.REACH = REACH

local function wheelbase(spec: Spec): number
	local front, back = 0, 0
	for _, wheel in spec.wheels do
		front, back = math.min(front, wheel.Z), math.max(back, wheel.Z)
	end
	return back - front
end

-- Quanto a roda pode virar nesta velocidade.
function Physics.limit(spec: Spec, speed: number): number
	local most = math.rad(spec.steer)
	if math.abs(speed) < 5 then
		return most
	end
	return math.min(most, math.atan(wheelbase(spec) * spec.cornering / (speed * speed)))
end

-- O próximo ângulo da roda. wish: de -1 (esquerda) a 1.
function Physics.steer(spec: Spec, angle: number, wish: number, speed: number, dt: number): number
	local target = Physics.limit(spec, speed) * math.clamp(wish, -1, 1)
	local step = STEER_SPEED * dt
	return angle + math.clamp(target - angle, -step, step)
end

-- Aceleração do motor nesta velocidade (0 a 1 da máxima).
local function pull(speed: number, top: number): number
	return (1 - 0.55 * math.clamp(speed / top, 0, 1)) * math.clamp((top - speed) / 4, -1, 1)
end

-- O que o pé do motorista pede: aceleração para a frente e quanto da ladeira ela vence.
local function drive(spec: Spec, input: Input, speed: number, slope: number, dt: number): number
	local gas = if input.hand then 0 else math.clamp(input.gas, -1, 1)
	local function stop(most: number): number
		return math.clamp(-speed * HOLD / dt, -most, most)
	end
	if gas == 0 then
		if math.abs(speed) < HOLD_SPEED then
			return stop(spec.braking) - slope
		end
		return -math.sign(speed) * COAST - slope
	end
	local forward = math.sign(gas)
	if speed * forward < -1 then
		return stop(spec.braking * math.abs(gas)) - slope
	end
	local top = if forward > 0 then spec.topSpeed else spec.reverseSpeed
	local uphill = math.max(-slope * forward, 0) * CLIMB
	local along = speed * forward
	-- acima da máxima não empurra mais, nem deixa a descida empurrar
	local climb = if along < top then uphill else -math.max(slope * forward, 0) * math.clamp((along - top) / 4, 0, 1)
	return forward * (spec.acceleration * math.abs(gas) * pull(along, top) + climb)
end

-- Um passo: a força e o torque (no mundo) e quantas rodas tocam o chão.
function Physics.step(spec: Spec, body: Body, input: Input, dt: number, cast: Cast): (Vector3, Vector3, number)
	local base = body.base
	local up, look = base.UpVector, base.LookVector
	local count = #spec.wheels
	local share = body.mass / count
	local weight = share * body.gravity
	local down = Vector3.new(0, -body.gravity, 0)
	local force, torque, grounded = Vector3.zero, Vector3.zero, 0

	for _, wheel in spec.wheels do
		local full = wheel.Y + REACH
		local top = base * Vector3.new(wheel.X, full, wheel.Z)
		local distance, normal = cast(top, -up * (full + SAG))
		if distance == nil or normal == nil or normal:Dot(up) < 0.3 then
			continue
		end
		grounded += 1
		local arm = top - up * distance - body.center
		local velocity = body.velocity + body.angular:Cross(arm)

		local press = full + SAG - distance
		local load = math.clamp(weight * press / SAG - share * DAMPING * velocity:Dot(up), 0, weight * HEAVIEST)
		-- na direção do chão, e não do carro: inclinado na mola, ele escorreria devagar
		force += normal * load
		torque += arm:Cross(normal * load)

		local front = wheel.Z < 0
		local ahead = if front then CFrame.fromAxisAngle(up, -input.angle):VectorToWorldSpace(look) else look
		ahead = (ahead - normal * ahead:Dot(normal)).Unit
		local side = ahead:Cross(normal)
		local speed, drift = velocity:Dot(ahead), velocity:Dot(side)
		if input.rest then
			speed -= input.rest:Dot(ahead) * RETURN
			drift -= input.rest:Dot(side) * RETURN
		end
		local slope = down:Dot(ahead)

		local most = spec.grip * load
		local along = drive(spec, input, speed, slope, dt)
		if input.hand and math.abs(speed) >= HOLD_SPEED then
			along = if front then 0 else math.clamp(-speed * HOLD / dt, -HAND_BRAKING, HAND_BRAKING) * 2
			if not front then
				most *= SLIDE
			end
		end
		local push = ahead * (share * along)
		local across = side * (share * (-drift * LATERAL / dt - down:Dot(side)))
		local tyre = push + across
		if tyre.Magnitude > most then
			tyre = tyre.Unit * most
		end
		force += tyre
		torque += (arm - up * arm:Dot(up) * (1 - ROLL)):Cross(tyre)
	end

	if grounded == 0 then
		local lean = up:Cross(Vector3.yAxis)
		torque += (lean * LEVEL - body.angular * LEVEL_DAMPING) * body.mass * ARM * 0.2
	else
		torque -= up * (body.angular:Dot(up) * YAW_DAMPING * body.mass * ARM)
	end
	return force, torque, grounded
end

return Physics
