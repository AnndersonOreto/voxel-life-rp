--!strict
-- As regras da Academia (funções puras).
--
-- "vida" é a força (supino e levantamento terra) e "stamina", a esteira e a bicicleta. Cada uma tem
-- os seus treinos e o seu nível: 3 treinos completos sobem 1 nível, e 3 perdidos derrubam 1. Por isso
-- o nível fica guardado junto: quem está no 5 (15 treinos) e perde 1 continua no 5, até cair a 12.

local Rules = {}

Rules.KINDS = { "vida", "stamina" }
Rules.OPTIONS = { "forca", "stamina" } -- como a staff escreve
Rules.MACHINE_IDS = { "supino", "terra", "esteira", "bicicleta" }
Rules.KIND_OF = {
	supino = "vida",
	terra = "vida",
	esteira = "stamina",
	bicicleta = "stamina",
} :: { [string]: string }

Rules.LEVELS = 5
Rules.PER_LEVEL = 3
Rules.BONUS = 20 -- de vida ou de stamina, por nível
Rules.REPS = 5
Rules.MAX_LOSE_MINUTES = 100000

-- Atributos no Player, escritos só pelo servidor.
Rules.TRAININGS = { vida = "TreinosForca", stamina = "TreinosStamina" } :: { [string]: string }
Rules.LEVEL = { vida = "NivelForca", stamina = "NivelStamina" } :: { [string]: string }
Rules.PASS = "MensalidadeAte"

-- A pasta dos aparelhos no Workspace, e a etiqueta de cada um.
Rules.FOLDER = "Aparelhos"
Rules.TAG = "Aparelho"

function Rules.level(trainings: number, level: number): number
	local new = level
	while new < Rules.LEVELS and trainings >= (new + 1) * Rules.PER_LEVEL do
		new += 1
	end
	while new > 0 and trainings <= (new - 1) * Rules.PER_LEVEL do
		new -= 1
	end
	return new
end

-- Treinos ganhos para o próximo nível (0 a 2) e perdidos do nível de agora (0 a 2).
function Rules.progress(trainings: number, level: number): (number, number)
	local over = trainings - level * Rules.PER_LEVEL
	return math.max(0, over), math.max(0, -over)
end

-- O treino em andamento ---------------------------------------------------------------------
--
-- Roda na simulação, no servidor e na previsão do cliente. Fica em atributos do HumanoidRootPart
-- (NAMES), escritos só quando o jogador aperta a tecla: a barra que desce é sempre calculada.

Rules.PREPARE_SECONDS = 2 -- deita, sobe na esteira... antes de a barra valer
Rules.LOWER_SECONDS = 0.8 -- o peso desce sozinho entre duas repetições
Rules.TAP_SECONDS = 0.05 -- mais rápido que isto não é dedo

Rules.NAMES = {
	machine = "Treino",
	start = "TreinoInicio",
	bar = "TreinoBarra",
	at = "TreinoEm",
	lock = "TreinoTrava",
	reps = "TreinoReps",
	since = "TreinoDesde",
	good = "TreinoBom",
	touch = "TreinoToque",
	ended = "TreinoFim",
}
Rules.POINT = "TreinoPonto" -- o id do ponto do aparelho

export type State = {
	machine: string,
	start: number, -- quando começa a valer
	bar: number, -- de 0 a 1, em `at`
	at: number,
	lock: number, -- até quando o peso está descendo
	reps: number,
	since: number, -- quando começou esta repetição
	good: number, -- segundos com a barra boa, até `at`
	touch: boolean, -- a tecla está apertada
	ended: string?, -- "ok" ou "falha"
}

-- O que vem da config do módulo, igual nos dois lados.
Rules.tuning = {
	repSeconds = 10,
	strengthDecay = 0.3,
	cardioSeconds = 25,
	cardioFloor = 0.25,
	cardioShare = 0.7,
	cardioDecay = 0.25,
}

-- Quanto cada toque sobe: a força pede mais toques a cada repetição.
local PUSH_FIRST, PUSH_LAST = 0.16, 0.115
local PUSH_CARDIO = 0.1

function Rules.tune(config: any)
	local tuning = Rules.tuning
	tuning.repSeconds = config.repSeconds
	tuning.strengthDecay = config.strengthDecay / 100
	tuning.cardioSeconds = config.cardioSeconds
	tuning.cardioFloor = config.cardioFloor / 100
	tuning.cardioShare = config.cardioShare / 100
	tuning.cardioDecay = config.cardioDecay / 100
end

function Rules.isStrength(machine: string): boolean
	return Rules.KIND_OF[machine] == "vida"
end

function Rules.push(state: State): number
	if not Rules.isStrength(state.machine) then
		return PUSH_CARDIO
	end
	return PUSH_FIRST + (PUSH_LAST - PUSH_FIRST) * math.min(1, state.reps / (Rules.REPS - 1))
end

function Rules.begin(machine: string, now: number): State
	local start = now + Rules.PREPARE_SECONDS
	return {
		machine = machine,
		start = start,
		bar = 0,
		at = start,
		lock = 0,
		reps = 0,
		since = start,
		good = 0,
		touch = true, -- quem começou com a tecla apertada precisa soltar
		ended = nil,
	}
end

-- A altura da barra agora.
function Rules.bar(state: State, now: number): number
	if now < state.lock then
		local x = 1 - (state.lock - now) / Rules.LOWER_SECONDS
		return 1 - x * x * (3 - 2 * x)
	end
	local decay = if Rules.isStrength(state.machine) then Rules.tuning.strengthDecay else Rules.tuning.cardioDecay
	return math.clamp(state.bar - decay * math.max(0, now - math.max(state.at, state.lock)), 0, 1)
end

-- Segundos com a barra boa, até agora. A barra só desce entre dois toques: basta saber quando ela
-- passa do limite.
function Rules.good(state: State, now: number): number
	local tuning = Rules.tuning
	local to = math.min(now, state.start + tuning.cardioSeconds)
	if state.bar < tuning.cardioFloor or to <= state.at then
		return state.good
	end
	return state.good + math.min(to - state.at, (state.bar - tuning.cardioFloor) / tuning.cardioDecay)
end

-- Quantos segundos bons completam o treino.
function Rules.goodNeeded(): number
	return Rules.tuning.cardioSeconds * Rules.tuning.cardioShare
end

-- Um passo da simulação: muda o estado que recebeu. down: a tecla está apertada.
function Rules.step(state: State, down: boolean, now: number)
	local tapped = down and not state.touch
	state.touch = down
	if state.ended or now < state.start then
		return
	end
	local strength = Rules.isStrength(state.machine)
	if strength then
		if now < state.lock then
			return
		elseif state.reps >= Rules.REPS then
			state.ended = "ok"
			return
		elseif now - state.since >= Rules.tuning.repSeconds then
			state.ended = "falha"
			return
		end
	elseif now >= state.start + Rules.tuning.cardioSeconds then
		state.ended = if Rules.good(state, now) >= Rules.goodNeeded() - 0.001 then "ok" else "falha"
		return
	end
	if not tapped or now - state.at < Rules.TAP_SECONDS then
		return
	end
	local value = math.min(1, Rules.bar(state, now) + Rules.push(state))
	if not strength then
		state.good = Rules.good(state, now)
	elseif value >= 1 then
		state.reps += 1
		state.lock = now + Rules.LOWER_SECONDS
		state.since = state.lock
		value = 0
	end
	state.bar, state.at = value, now
end

-- Lê o treino do personagem, ou nil se ele não está treinando.
function Rules.read(root: Instance): State?
	local names = Rules.NAMES
	local machine = root:GetAttribute(names.machine)
	if type(machine) ~= "string" then
		return nil
	end
	local state: any = { machine = machine }
	for key, name in names do
		state[key] = root:GetAttribute(name)
	end
	-- Os atributos chegam ao cliente um por um.
	for _, key in { "start", "bar", "at", "lock", "reps", "since", "good" } do
		if type(state[key]) ~= "number" then
			return nil
		end
	end
	return state
end

-- Escreve só o que mudou. nil: acabou o treino.
function Rules.write(root: Instance, state: State?)
	for key, name in Rules.NAMES do
		local value = if state then (state :: any)[key] else nil
		if root:GetAttribute(name) ~= value then
			root:SetAttribute(name, value)
		end
	end
end

return Rules
