--!strict
-- As regras da corrida (funções puras) e os números que a simulação usa.

local Rules = {}

-- Atributos no HumanoidRootPart, escritos só pela simulação.
Rules.RUNNING = "Correndo"
Rules.TIRED = "CorridaCansado" -- a stamina acabou: só volta a correr com o mínimo
Rules.TOGGLED = "CorridaLigada" -- pelo botão do celular ou do controle
Rules.TAPPED = "CorridaTocada" -- o botão estava apertado no passo anterior
Rules.SINCE = "CorridaEm" -- time() em que começou ou parou
Rules.SPEED = "CorridaVelocidade" -- a que a corrida pôs no personagem

Rules.WALK_SPEED = 16

export type Tuning = { speed: number, spend: number, minimum: number }
-- Os dois lados copiam da configuração ao começar e quando ela muda.
Rules.tuning = { speed = 25.6, spend = 5, minimum = 15 } :: Tuning

function Rules.tune(config: any)
	Rules.tuning = {
		speed = Rules.WALK_SPEED * (1 + config.boost / 100),
		spend = 100 / config.runSeconds,
		minimum = config.minimum,
	}
end

export type State = { running: boolean, tired: boolean, toggled: boolean }
export type Input = {
	stamina: number,
	limit: number, -- até onde a stamina recupera
	held: boolean, -- segurando a tecla
	tapped: boolean, -- acabou de tocar no botão de ligar e desligar
	moving: boolean,
	free: boolean, -- nada impede (sentado, preso, com a velocidade mudada por outro)
}

function Rules.step(state: State, input: Input, minimum: number): State
	local tired = input.stamina <= 0 or (state.tired and input.stamina < math.min(minimum, input.limit))
	-- Sem fôlego o botão desliga; quem segura a tecla volta sozinho ao recuperar o mínimo.
	local toggled = not tired and state.toggled ~= input.tapped
	return {
		running = (input.held or toggled) and input.moving and input.free and not tired,
		tired = tired,
		toggled = toggled,
	}
end

return Rules
