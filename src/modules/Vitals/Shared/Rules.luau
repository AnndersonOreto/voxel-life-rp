--!strict
-- As contas de vida, stamina, fome e sede (funções puras).
--
-- A fome manda na vida e a sede manda na stamina, do mesmo jeito (regra do dono, 26/12):
--   sem fome: o máximo é 100 mais o bônus da Academia (até 200), e regenera até o máximo;
--   com fome: o máximo volta a 100, e só regenera até a metade (50).

local Rules = {}

-- Atributos no Player, escritos só pelo servidor. A vida está no Humanoid e a stamina, no
-- HumanoidRootPart (Stamina).
Rules.FOOD = "Fome"
Rules.DRINK = "Sede"
-- Até quando (os.time) dura o descanso do treino, 0 sem descanso, e se já foi cortado.
Rules.REST = "Descanso"
Rules.REST_CUT = "DescansoCortado"
-- Os bônus da Academia, na vida e na stamina, e o nível nela (VOX-50).
Rules.LIFE_BONUS = "BonusVida"
Rules.STAMINA_BONUS = "BonusStamina"
Rules.GYM = "NivelAcademia"

Rules.BASE = 100
Rules.MAX_BONUS = 100

export type Section = {
	life: number, -- 0: morreu e ainda não voltou
	stamina: number,
	food: number,
	drink: number,
	lifeBonus: number,
	staminaBonus: number,
	seenAt: number, -- última vez que a fome e a sede foram contadas (os.time)
	restUntil: number, -- quando pode treinar de novo na Academia (os.time)
	restCut: boolean, -- o Energético já foi usado neste descanso
}

-- (máximo, até onde regenera). lacking: com fome (vida) ou com sede (stamina).
function Rules.limits(bonus: number, lacking: boolean, half: number): (number, number)
	if lacking then
		return Rules.BASE, math.min(half, Rules.BASE)
	end
	local max = Rules.BASE + math.clamp(bonus, 0, Rules.MAX_BONUS)
	return max, max
end

-- Quanto sobra de fome (ou sede) depois de um tempo. minutes: de 100 a 0.
function Rules.decay(value: number, seconds: number, minutes: number): number
	return math.clamp(value - math.max(0, seconds) * Rules.BASE / (minutes * 60), 0, Rules.BASE)
end

-- Um passo da regeneração: 1 ponto a cada `every` segundos, até `to`. carry é o tempo que
-- sobrou do passo anterior. Devolve o valor novo e a sobra.
function Rules.regen(value: number, to: number, carry: number, seconds: number, every: number): (number, number)
	if value >= to then
		return value, 0
	end
	local time = carry + seconds
	local points = math.floor(time / every)
	return math.min(to, value + points), time - points * every
end

-- O risco na barra: até onde regenera com fome, ou os 100 de sempre para quem tem bônus.
function Rules.mark(max: number, lacking: boolean, half: number): number?
	if lacking then
		return half
	end
	return if max > Rules.BASE then Rules.BASE else nil
end

return Rules
