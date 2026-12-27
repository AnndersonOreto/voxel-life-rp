--!strict
-- Regras do VIP, sem estado: quanto falta e qual aviso dar.

local Rules = {}

Rules.GROUP = "vip"
Rules.DAY = 86400
Rules.HOUR = 3600

export type Section = { expires: number, warned: number }

-- Quanto falta, do jeito de mostrar: a chave (sem .one/.other) e o número. Dias arredondados para
-- cima, e horas no último dia.
function Rules.left(seconds: number): (string, number)
	if seconds > Rules.DAY then
		return "vip.left.days", math.ceil(seconds / Rules.DAY)
	end
	return "vip.left.hours", math.max(1, math.ceil(seconds / Rules.HOUR))
end

-- O aviso que falta dar, se houver, e como a seção fica. expires: o fim do VIP agora (nil = não é
-- VIP, 0 = sem fim).
function Rules.review(section: Section, expires: number?, now: number, warnDays: number): (string?, Section)
	local after = { expires = expires or 0, warned = section.warned }
	if expires == nil then
		-- Acabou sozinho. Se a staff tirou, o fim guardado ainda está no futuro, e ela já avisou.
		local ended = section.expires > 0 and section.expires <= now
		after.warned = 0
		return if ended then "ended" else nil, after
	end
	if expires > 0 and expires - now <= warnDays * Rules.DAY and section.warned ~= expires then
		after.warned = expires
		return "soon", after
	end
	return nil, after
end

return Rules
