--!strict
-- Contas do Hospital, sem serviços: os dois planos de saúde, quanto tempo se fica na maca e a conta.

local Rules = {}

Rules.MOST = 1800 -- segundos: o máximo que a staff deixa alguém na maca
Rules.STAND = 5 -- a quantos studs do meio da maca, do lado dos pés, o jogador acorda em pé

-- Na ordem da janela. Preço, usos e segundos ficam na configuração: padraoPrice, padraoUses...
-- pays: "bank" (o saldo do banco) ou "cash" (o Cash).
export type Plan = { id: string, pays: string }
Rules.PLANS = {
	{ id = "padrao", pays = "bank" },
	{ id = "max", pays = "cash" },
} :: { Plan }

-- O que tirou tempo da maca, para o prontuário. id: um plano, "vip" ou "medico".
export type Cut = { id: string, seconds: number }
export type Report = {
	total: number, -- o tempo normal
	cuts: { Cut },
	seconds: number, -- quanto ficou
	bill: number,
	lost: number, -- da carteira
	uses: number?, -- quantos usos sobraram do plano
	most: number?,
}
export type Section = {
	phase: string, -- "", "down" (caído na rua) ou "bed" (desmaiado na maca)
	till: number, -- até quando, no relógio do servidor
	at: { number }, -- onde caiu
	report: Report | {},
	plan: string, -- "" sem plano
	uses: number,
}

function Rules.plan(id: any): Plan?
	for _, plan in Rules.PLANS do
		if plan.id == id then
			return plan
		end
	end
	return nil
end

function Rules.ids(): { string }
	local ids = {}
	for index, plan in Rules.PLANS do
		ids[index] = plan.id
	end
	return ids
end

-- Quanto tempo na maca. cuts: só os que valem para este jogador.
function Rules.seconds(total: number, least: number, cuts: { Cut }): number
	local left = total
	for _, cut in cuts do
		left -= cut.seconds
	end
	return math.max(math.min(least, total), left)
end

-- A conta sai do banco e, se faltar, da carteira. Quem não tem tudo paga o que tem.
function Rules.bill(price: number, bank: number, wallet: number): (number, number)
	local fromBank = math.clamp(price, 0, math.max(0, bank))
	return fromBank, math.clamp(price - fromBank, 0, math.max(0, wallet))
end

-- Por que quem tem o plano `have` não pode contratar o `want` agora, ou nil. O Max pode ser
-- contratado por cima do Padrão (decisão do dono em 28/12): os usos que sobraram se perdem.
function Rules.refusal(have: string, want: string): string?
	if have == "" or (have == "padrao" and want == "max") then
		return nil
	end
	return if have == want then "hospital.err.same" else "hospital.err.hasMax"
end

-- O corpo deitado na maca. O ponto olha para os pés dela, e o travesseiro fica atrás.
function Rules.lying(point: CFrame): CFrame
	local flat = point.LookVector * Vector3.new(1, 0, 1)
	local head = if flat.Magnitude > 0.01 then -flat.Unit else Vector3.zAxis
	local back = -Vector3.yAxis
	return CFrame.fromMatrix(point.Position - Vector3.new(0, 0.3, 0), head:Cross(back), head, back)
end

return Rules
