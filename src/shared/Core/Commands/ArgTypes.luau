--!strict
-- Tipos de argumento dos comandos (funções puras). Cada um transforma o texto digitado
-- no valor que o comando recebe, ou devolve a chave do erro (texto em src/shared/Lang).
--
--   string    uma palavra                      integer   número inteiro (1.000 e 2k valem)
--   text      o resto da linha (só no fim)     number    número (1,5  1.000  2k  1,5m)
--   player    nome ou ID (online ou offline)   duration  30s, 10m, 2h, 7d, 1w, 1d12h
--   city      ID de cidade (geral-1)           boolean   sim/não, true/false, on/off
--   choice    uma das opções (options)         list      vários valores com vírgula (of = tipo)

local ArgTypes = {}

export type ArgSpec = {
	name: string, -- nome do valor em call.args (inglês, ex.: "target")
	type: string,
	label: string?, -- chave de texto do nome na ajuda (padrão: o nome do tipo)
	optional: boolean?,
	options: { string }?, -- choice
	of: string?, -- list: tipo de cada item
	min: number?, -- number, integer, duration (segundos) e list (itens)
	max: number?,
}

ArgTypes.TYPES = {
	string = true,
	text = true,
	player = true,
	city = true,
	choice = true,
	integer = true,
	number = true,
	duration = true,
	boolean = true,
	list = true,
}

local DURATION_UNITS = { s = 1, m = 60, h = 3600, d = 86400, w = 604800 }
local NUMBER_SUFFIX = { k = 1e3, kk = 1e6, m = 1e6, b = 1e9 }
local MAX_LISTED = 12 -- opções mostradas na mensagem de erro
local TRUE_WORDS = { ["true"] = true, sim = true, s = true, yes = true, y = true, on = true, ["1"] = true }
local FALSE_WORDS = { ["false"] = true, ["não"] = true, nao = true, n = true, no = true, off = true, ["0"] = true }

-- Lê um número no jeito brasileiro ou internacional: 1000, 1.000, 1,5, 1.5, 2k, 1,5m.
function ArgTypes.number(text: string): number?
	local lower = string.lower(text)
	local body, suffix = string.match(lower, "^(%-?[%d%.,]+)(%a*)$")
	if body == nil then
		return nil
	end
	local multiplier = 1
	if suffix ~= "" then
		multiplier = NUMBER_SUFFIX[suffix :: string]
		if multiplier == nil then
			return nil
		end
	end
	local digits = body :: string
	if string.match(digits, "^%-?%d%d?%d?%.%d%d%d[%.%d]*$") and not string.find(digits, ",") then
		-- 1.000 ou 1.000.000: ponto separa milhares (grupos de 3 depois de cada ponto)
		local head = string.match(digits, "^%-?%d%d?%d?") :: string
		local groups = string.sub(digits, #head + 1)
		if string.gsub(groups, "%.%d%d%d", "") ~= "" then
			return nil
		end
		digits = string.gsub(digits, "%.", "")
	elseif string.find(digits, ",") then
		-- 1,5 ou 1.000,5: vírgula é a casa decimal
		local whole, fraction = string.match(digits, "^(%-?[%d%.]*),(%d+)$")
		if whole == nil then
			return nil
		end
		local cleanWhole = string.gsub(whole :: string, "%.", "")
		digits = `{cleanWhole}.{fraction}`
	end
	local value = tonumber(digits)
	if value == nil or value ~= value then
		return nil
	end
	return value * multiplier
end

-- Lê uma duração (30m, 2h, 1d12h) em segundos.
function ArgTypes.duration(text: string): number?
	local lower = string.lower(text)
	local rest, count = string.gsub(lower, "%d+[smhdw]", "")
	if count == 0 or rest ~= "" then
		return nil
	end
	local total = 0
	for amount, unit in string.gmatch(lower, "(%d+)([smhdw])") do
		total += (tonumber(amount) :: number) * DURATION_UNITS[unit]
	end
	return total
end

-- Uma duração em texto curto (90061 → 1d1h1m1s).
function ArgTypes.formatDuration(seconds: number): string
	if seconds == math.huge then
		return "∞"
	end
	local left = math.max(0, math.floor(seconds))
	local parts = {}
	for _, unit in { { "d", 86400 }, { "h", 3600 }, { "m", 60 }, { "s", 1 } } do
		local size = unit[2] :: number
		if left >= size then
			table.insert(parts, `{left // size}{unit[1]}`)
			left %= size
		end
	end
	return if #parts == 0 then "0s" else table.concat(parts)
end

local function parseOne(spec: ArgSpec, kind: string, text: string): (any, string?, { [string]: any }?)
	if kind == "string" or kind == "text" or kind == "player" then
		return text, nil, nil
	elseif kind == "city" then
		local lower = string.lower(text)
		if not string.match(lower, "^[a-z0-9][a-z0-9%-]*$") then
			return nil, "core.cmd.err.city", { value = text }
		end
		return lower, nil, nil
	elseif kind == "choice" then
		local lower = string.lower(text)
		for _, option in spec.options or {} do
			if string.lower(option) == lower then
				return option, nil, nil
			end
		end
		local options = spec.options or {}
		local listed = table.concat(options, ", ", 1, math.min(#options, MAX_LISTED))
		return nil,
			"core.cmd.err.choice",
			{ value = text, options = if #options > MAX_LISTED then listed .. "..." else listed }
	elseif kind == "integer" or kind == "number" then
		local value = ArgTypes.number(text)
		if value == nil then
			return nil, "core.cmd.err.number", { value = text }
		end
		if kind == "integer" and value ~= math.floor(value) then
			return nil, "core.cmd.err.integer", { value = text }
		end
		if spec.min and value < spec.min then
			return nil, "core.cmd.err.min", { value = text, min = spec.min }
		end
		if spec.max and value > spec.max then
			return nil, "core.cmd.err.max", { value = text, max = spec.max }
		end
		return value, nil, nil
	elseif kind == "duration" then
		local value = ArgTypes.duration(text)
		if value == nil or value <= 0 then
			return nil, "core.cmd.err.duration", { value = text }
		end
		if spec.min and value < spec.min then
			return nil, "core.cmd.err.min", { value = text, min = ArgTypes.formatDuration(spec.min) }
		end
		if spec.max and value > spec.max then
			return nil, "core.cmd.err.max", { value = text, max = ArgTypes.formatDuration(spec.max) }
		end
		return value, nil, nil
	elseif kind == "boolean" then
		local lower = string.lower(text)
		if TRUE_WORDS[lower] then
			return true, nil, nil
		elseif FALSE_WORDS[lower] then
			return false, nil, nil
		end
		return nil, "core.cmd.err.boolean", { value = text }
	end
	return nil, "core.cmd.err.type", { value = text }
end

-- Transforma o texto de um argumento. Devolve (valor) ou (nil, chave do erro, variáveis).
-- Jogadores voltam como texto: o servidor resolve depois (online ou offline).
function ArgTypes.parse(spec: ArgSpec, text: string): (any, string?, { [string]: any }?)
	if spec.type == "list" then
		local items = {}
		for piece in string.gmatch(text, "[^,]+") do
			local trimmed = string.match(piece, "^%s*(.-)%s*$") :: string
			if trimmed ~= "" then
				local value, problem, args = parseOne(spec, spec.of or "string", trimmed)
				if problem then
					return nil, problem, args
				end
				table.insert(items, value)
			end
		end
		if #items == 0 or (spec.min and #items < spec.min) or (spec.max and #items > spec.max) then
			return nil, "core.cmd.err.list", { value = text }
		end
		return items, nil, nil
	end
	return parseOne(spec, spec.type, text)
end

-- Confere a definição de um argumento. Devolve o problema ou nil.
function ArgTypes.validate(spec: any): string?
	if type(spec) ~= "table" or type(spec.name) ~= "string" or not string.match(spec.name, "^%a[%w]*$") then
		return "argumento sem name (letras, ex.: target)"
	end
	if not ArgTypes.TYPES[spec.type] then
		return `{spec.name}: tipo desconhecido {tostring(spec.type)}`
	end
	if spec.type == "choice" and (type(spec.options) ~= "table" or #spec.options == 0) then
		return `{spec.name}: choice precisa de options`
	end
	if
		spec.type == "list" and (spec.of == "list" or spec.of == "text" or (spec.of and not ArgTypes.TYPES[spec.of]))
	then
		return `{spec.name}: list com of inválido`
	end
	return nil
end

return ArgTypes
