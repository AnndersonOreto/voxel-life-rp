--!strict
-- A stamina do personagem de agora, em atributos do HumanoidRootPart, para a corrida rodar na
-- simulação (Server Authority) com a mesma conta no servidor e no cliente.
--
-- Não se grava o número a cada passo: grava-se quanto havia, em que instante e o ritmo por
-- segundo. O valor de agora é uma conta. Assim só trafega dado quando o ritmo muda.

local Rules = require(script.Parent.Rules)

local Stamina = {}

Stamina.VALUE = "Stamina" -- quanto havia...
Stamina.AT = "StaminaEm" -- ...neste time()
Stamina.RATE = "StaminaRitmo" -- por segundo: negativo gasta, positivo recupera
Stamina.MAX = "StaminaMax"
Stamina.LIMIT = "StaminaTeto" -- até onde recupera (com sede, a metade)
Stamina.BOOST = "StaminaVezes" -- quantas vezes mais rápido recupera (energético)

-- Segundos para encher 100. Os dois lados copiam da configuração ao começar e quando muda.
Stamina.fillSeconds = 10

function Stamina.compute(value: number, rate: number, limit: number, seconds: number): number
	local moved = value + rate * math.max(0, seconds)
	if rate < 0 then
		return math.max(0, moved)
	end
	-- Quem já está acima do teto (ficou com sede) não perde nem recupera.
	return if value >= limit then value else math.min(limit, moved)
end

-- O valor de agora, ou nil se o servidor ainda não pôs a stamina neste personagem.
function Stamina.read(root: any, now: number): number?
	local value = root:GetAttribute(Stamina.VALUE)
	local at, rate = root:GetAttribute(Stamina.AT), root:GetAttribute(Stamina.RATE)
	local limit = root:GetAttribute(Stamina.LIMIT)
	if value == nil or at == nil or rate == nil or limit == nil then
		return nil
	end
	return Stamina.compute(value, rate, limit, now - at)
end

-- Passa a valer value agora, mudando neste ritmo (nil: o de recuperar).
function Stamina.set(root: any, now: number, value: number, rate: number?)
	root:SetAttribute(Stamina.VALUE, value)
	root:SetAttribute(Stamina.AT, now)
	root:SetAttribute(Stamina.RATE, rate or Rules.BASE / Stamina.fillSeconds * (root:GetAttribute(Stamina.BOOST) or 1))
end

-- Só o servidor: o máximo e o teto, quando mudam. Devolve o valor de agora.
function Stamina.limits(root: any, now: number, max: number, limit: number): number?
	local value = Stamina.read(root, now)
	if value and (root:GetAttribute(Stamina.MAX) ~= max or root:GetAttribute(Stamina.LIMIT) ~= limit) then
		value = math.min(value, max)
		Stamina.set(root, now, value, root:GetAttribute(Stamina.RATE))
		root:SetAttribute(Stamina.MAX, max)
		root:SetAttribute(Stamina.LIMIT, limit)
	end
	return value
end

-- Só o servidor: quantas vezes mais rápido recupera. Quem está recuperando agora já muda de ritmo.
function Stamina.boost(root: any, now: number, times: number)
	if (root:GetAttribute(Stamina.BOOST) or 1) == times then
		return
	end
	local value, rate = Stamina.read(root, now), root:GetAttribute(Stamina.RATE)
	root:SetAttribute(Stamina.BOOST, times)
	if value and rate > 0 then
		Stamina.set(root, now, value)
	end
end

return Stamina
