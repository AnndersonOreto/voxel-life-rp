--!strict
-- O que cada aparelho faz com o corpo e com as peças que se mexem (funções puras).
--
-- Medidas a partir do meio do aparelho, no chão, em studs: o jogador olha para -Z (no supino, os pés
-- ficam em -Z e a cabeça em +Z). O exercício acontece de lado: cada ponto é (altura, fundo), porque
-- as mãos ficam sempre a 1,5 e os pés a 0,5 do meio, que é onde o personagem padrão tem os braços e
-- as pernas.

local Machines = {}

-- A pose, vista de lado. Ângulos em radianos: positivo leva a perna (ou o braço) para a frente e o
-- tronco para trás.
export type Side = { hand: Vector2, foot: Vector2, sole: number }
export type Pose = {
	hip: Vector2, -- onde fica o quadril
	torso: number,
	chest: number, -- a mais, da cintura para cima
	neck: number,
	left: Side,
	right: Side,
}

export type Motion = {
	amount: number, -- força: 0 embaixo, 1 em cima. Stamina: 0 parado, 1 no máximo
	phase: number, -- stamina: a volta da passada ou do pedal, em radianos
}

export type Machine = {
	spot: CFrame, -- onde fica o HumanoidRootPart
	size: Vector3, -- o espaço que ocupa no chão
	camera: { from: Vector3, to: Vector3 },
	pose: (motion: Motion) -> Pose,
	-- Onde ficam as peças que se mexem (nome do Model dentro do aparelho). nil: parado, sem ninguém.
	parts: (motion: Motion?) -> { [string]: CFrame },
}

local function mix(a: number, b: number, share: number): number
	return a + (b - a) * share
end

local function both(hand: Vector2, foot: Vector2, sole: number): (Side, Side)
	local side = { hand = hand, foot = foot, sole = sole }
	return side, side
end

Machines.HAND_X = 1.5
Machines.FOOT_X = 0.5

-- Supino ------------------------------------------------------------------------------------

Machines.BENCH = { top = 1.2, rackY = 3.35, rackZ = 1.75 }
local LYING = 1.7 -- altura do meio do corpo deitado
local BENCH_Z = 0.6

local function benchBar(amount: number): Vector2
	return Vector2.new(mix(2.42, 3.3, amount), mix(1.05, 1.36, amount))
end

-- Levantamento terra ------------------------------------------------------------------------

Machines.PLATFORM = 0.3
Machines.PLATE = 1.9 -- diâmetro da anilha grande
local STAND_Z = 0.3

local function deadliftBar(amount: number): Vector2
	local floor = Machines.PLATFORM
	return Vector2.new(floor + mix(Machines.PLATE / 2, 2.2, amount), STAND_Z - mix(0.78, 0.62, amount))
end

-- Esteira e bicicleta -----------------------------------------------------------------------

Machines.DECK = 0.65
Machines.BELT = { front = -2.6, back = 2.7, stripes = 5 }
Machines.CRANK = { y = 1.35, z = -0.35, radius = 0.42 }
Machines.WHEEL = { y = 1.15, z = -1.75 }
Machines.GRIP = Vector2.new(3.6, -1.15) -- o guidão
local SEAT = Vector2.new(2.55, 0.75) -- o quadril de quem pedala

-- O quadril de quem corre: sobe um pouco a cada passo.
local RUN_Z = 0.25
local LEG, ANKLE = 1.735, 0.252 -- a perna quase esticada, e da sola ao tornozelo

local function runHip(phase: number, amount: number): number
	return Machines.DECK + mix(1.93, 1.85, amount) + math.abs(math.sin(phase)) * 0.16 * amount
end

-- A passada: o pé vai para trás no chão e volta para a frente no ar. Nas pontas da passada a perna
-- esticada não chega ao chão: o pé levanta o que faltar.
local function stride(phase: number, amount: number): (Vector2, number)
	local reach = mix(0.35, 1, amount)
	local lift = mix(0.12, 0.75, amount)
	local z = -math.cos(phase) * reach
	local up = math.max(0, -math.sin(phase))
	local away = z + 0.2 - RUN_Z
	local lowest = runHip(phase, amount) - math.sqrt(LEG ^ 2 - away ^ 2) - ANKLE
	-- O pé aponta para baixo quando sai do chão, atrás.
	return Vector2.new(math.max(Machines.DECK + up * lift, lowest), z + 0.2),
		-up * mix(0.1, 0.9, amount) * math.max(0, z / reach + 0.4)
end

local function swing(phase: number, amount: number): Vector2
	local z = math.cos(phase) * mix(0.25, 0.75, amount)
	return Vector2.new(3.25 - z * 0.45, z * 0.9 - 0.45)
end

local function pedal(phase: number): Vector2
	local crank = Machines.CRANK
	return Vector2.new(crank.y - math.cos(phase) * crank.radius, crank.z - math.sin(phase) * crank.radius)
end

Machines.LIST = {
	supino = {
		spot = CFrame.new(0, LYING, BENCH_Z) * CFrame.Angles(math.pi / 2, 0, 0),
		size = Vector3.new(8.4, 5, 6),
		camera = { from = Vector3.new(-6.6, 6.4, -3), to = Vector3.new(0, 2.1, 0.7) },
		pose = function(motion)
			local left, right = both(benchBar(motion.amount), Vector2.new(0, -1.35), 0)
			return {
				hip = Vector2.new(LYING, BENCH_Z - 1),
				torso = math.pi / 2,
				chest = 0,
				neck = 0,
				left = left,
				right = right,
			}
		end,
		parts = function(motion)
			local at = if motion
				then benchBar(motion.amount)
				else Vector2.new(Machines.BENCH.rackY, Machines.BENCH.rackZ)
			return { Barra = CFrame.new(0, at.X, at.Y) }
		end,
	},
	terra = {
		spot = CFrame.new(0, Machines.PLATFORM + 3, STAND_Z),
		size = Vector3.new(9.6, 6, 5.4),
		camera = { from = Vector3.new(-6.6, 4.6, -6.6), to = Vector3.new(0, 2.7, 0) },
		pose = function(motion)
			local up = motion.amount
			-- O tronco sobe por último, como em quem levanta de verdade.
			local back = up * up
			local left, right = both(deadliftBar(up), Vector2.new(Machines.PLATFORM, STAND_Z), 0)
			return {
				hip = Vector2.new(Machines.PLATFORM + mix(1.5, 1.97, up), STAND_Z + mix(0.72, 0, up)),
				torso = math.rad(mix(-52, 0, back)),
				chest = math.rad(mix(-6, 4, back)),
				neck = math.rad(mix(32, 0, back)),
				left = left,
				right = right,
			}
		end,
		parts = function(motion)
			local at = deadliftBar(if motion then motion.amount else 0)
			return { Barra = CFrame.new(0, at.X, at.Y) }
		end,
	},
	esteira = {
		spot = CFrame.new(0, Machines.DECK + 3, 0.2),
		size = Vector3.new(3.6, 6, 6.6),
		camera = { from = Vector3.new(-5.7, 5.8, -4), to = Vector3.new(0, 3, 0) },
		pose = function(motion)
			local a, p = motion.amount, motion.phase
			local footL, soleL = stride(p, a)
			local footR, soleR = stride(p + math.pi, a)
			local lean = math.rad(mix(-3, -12, a))
			return {
				hip = Vector2.new(runHip(p, a), RUN_Z),
				torso = lean,
				chest = 0,
				neck = -lean,
				-- O braço acompanha a perna do outro lado.
				left = { hand = swing(p, a), foot = footL, sole = soleL },
				right = { hand = swing(p + math.pi, a), foot = footR, sole = soleR },
			}
		end,
		parts = function(motion)
			-- A lona anda junto com o pé que está no chão.
			local belt = Machines.BELT
			local gap = (belt.back - belt.front) / belt.stripes
			local moved = (if motion then motion.phase * 0.75 else 0) % gap
			local list = {}
			for i = 1, belt.stripes do
				list[`Lona{i}`] = CFrame.new(0, Machines.DECK, belt.front + (i - 1) * gap + moved)
			end
			return list
		end,
	},
	bicicleta = {
		spot = CFrame.new(0, SEAT.X + 1, SEAT.Y),
		size = Vector3.new(3.8, 6, 5.6),
		camera = { from = Vector3.new(-5.7, 5.4, -4), to = Vector3.new(0, 2.8, 0) },
		pose = function(motion)
			local p = motion.phase
			local lean = math.rad(-24)
			return {
				hip = SEAT,
				torso = lean,
				chest = 0,
				neck = -lean * 0.8,
				left = { hand = Machines.GRIP, foot = pedal(p) + Vector2.new(0.08, 0), sole = 0 },
				right = { hand = Machines.GRIP, foot = pedal(p + math.pi) + Vector2.new(0.08, 0), sole = 0 },
			}
		end,
		parts = function(motion)
			local phase = if motion then motion.phase else 0.9
			local crank, wheel = Machines.CRANK, Machines.WHEEL
			local turn = CFrame.Angles(-phase, 0, 0)
			return {
				Pedivela = CFrame.new(0, crank.y, crank.z) * turn,
				-- O pedal fica sempre deitado.
				PedalE = CFrame.new(-Machines.FOOT_X, pedal(phase).X, pedal(phase).Y),
				PedalD = CFrame.new(Machines.FOOT_X, pedal(phase + math.pi).X, pedal(phase + math.pi).Y),
				Volante = CFrame.new(0, wheel.y, wheel.z) * CFrame.Angles(-phase * 2, 0, 0),
			}
		end,
	},
} :: { [string]: Machine }

-- Quantas voltas por segundo (em radianos) a passada ou o pedal dá.
function Machines.pace(machine: string, amount: number): number
	if amount <= 0.02 then
		return 0
	end
	return if machine == "esteira" then mix(5, 13, amount) else mix(3, 13, amount)
end

return Machines
