--!strict
-- Regras das configurações do celular, sem estado.

local Rules = {}

-- As configurações que o jogador muda no app Ajustes, com o valor de quem nunca mexeu.
Rules.DEFAULTS = {
	sound = 100, -- volume geral, de 0 a 100
	notify = true, -- notificações no alto da tela
	notifySound = true, -- e o som delas
}

-- Atributo no Player: está com o celular aberto, e os outros o veem na mão dele.
Rules.HOLDING = "Celular"

-- O valor pronto para gravar, ou nil se o cliente mandou algo que não vale.
function Rules.clean(name: string, value: any): any
	local default = (Rules.DEFAULTS :: any)[name]
	if default == nil or type(value) ~= type(default) then
		return nil
	end
	if type(value) == "number" then
		if value ~= value or value < 0 or value > 100 then
			return nil
		end
		return math.round(value)
	end
	return value
end

-- "Domingo, 27 de dezembro" ou "Sunday, December 27".
function Rules.date(now: DateTime, language: string): string
	if language == "en" then
		return now:FormatLocalTime("dddd, MMMM D", "en-us")
	end
	local text = now:FormatLocalTime("dddd, D [de] MMMM", "pt-br")
	return string.upper(string.sub(text, 1, 1)) .. string.lower(string.sub(text, 2)) -- o mês vem com maiúscula
end

return Rules
