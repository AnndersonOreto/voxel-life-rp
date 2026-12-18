--!strict
-- Confere os argumentos que chegam do cliente antes de qualquer módulo usá-los.
-- O cliente pode mandar qualquer coisa: tipos errados, NaN, infinito, textos enormes.
-- Código puro, para poder ser testado isoladamente.

local MAX_STRING_LENGTH = 1000

type Check = (value: any) -> boolean

local function isFiniteNumber(value: any): boolean
	-- NaN é diferente de si mesmo; infinito passa de math.huge.
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function isFiniteVector3(value: any): boolean
	return typeof(value) == "Vector3"
		and isFiniteNumber(value.X)
		and isFiniteNumber(value.Y)
		and isFiniteNumber(value.Z)
end

local CHECKS: { [string]: Check } = {
	any = function(_value)
		return true
	end,
	string = function(value)
		return type(value) == "string" and #value <= MAX_STRING_LENGTH and utf8.len(value) ~= nil
	end,
	number = isFiniteNumber,
	integer = function(value)
		return isFiniteNumber(value) and math.floor(value) == value
	end,
	boolean = function(value)
		return type(value) == "boolean"
	end,
	table = function(value)
		return type(value) == "table"
	end,
	Instance = function(value)
		return typeof(value) == "Instance"
	end,
	Vector3 = isFiniteVector3,
	CFrame = function(value)
		return typeof(value) == "CFrame" and isFiniteVector3(value.Position)
	end,
	Color3 = function(value)
		return typeof(value) == "Color3"
	end,
	EnumItem = function(value)
		return typeof(value) == "EnumItem"
	end,
}

local Validators = {}

Validators.MAX_STRING_LENGTH = MAX_STRING_LENGTH

-- Diz se um tipo de argumento existe. Usado para recusar manifestos com erro de digitação.
function Validators.isKnownType(argType: string): boolean
	local base = string.gsub(argType, "%?$", "")
	return CHECKS[base] ~= nil
end

-- Confere uma lista de argumentos contra os tipos esperados.
-- Devolve true, ou false e o motivo.
function Validators.check(expected: { string }, args: { any }, count: number): (boolean, string?)
	if count > #expected then
		return false, `argumentos demais: recebeu {count}, aceita {#expected}`
	end
	for index, argType in expected do
		local optional = string.sub(argType, -1) == "?"
		local base = if optional then string.sub(argType, 1, -2) else argType
		local value = args[index]
		if value == nil then
			if not optional then
				return false, `argumento {index} ausente (esperado {base})`
			end
		else
			local check = CHECKS[base]
			if check == nil then
				return false, `tipo desconhecido no manifesto: {argType}`
			end
			if not check(value) then
				return false, `argumento {index} inválido (esperado {base}, recebeu {typeof(value)})`
			end
		end
	end
	return true, nil
end

return Validators
