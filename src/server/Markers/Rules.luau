--!strict
-- Regras dos pontos das mecânicas, sem acesso a serviços (testáveis): os tipos de ponto que
-- cada módulo declara no manifesto, os campos de cada tipo, como um valor do Studio ou do
-- jogo é conferido, e a conferência de todos os pontos (o validador).
--
-- No manifesto do módulo:
--   Markers = {
--     venda = {
--       description = "hello.marker.venda", -- chave de texto
--       min = 1,                            -- quantos precisam existir no mapa (validador)
--       fields = {
--         produto = { type = "string", default = "Água", max = 40 },
--         preco = { type = "number", default = 10, min = 1, max = 1000000, integer = true },
--         ativo = { type = "boolean", default = true },
--         estilo = { type = "choice", options = { "npc", "circulo", "placa", "botao" }, default = "placa" },
--       },
--     },
--     caixa = { description = "...", building = "caixa" }, -- pontos que já nascem com os prédios
--   }

local Rules = {}

-- Etiqueta (CollectionService) e atributos fixos de todo ponto.
Rules.TAG = "Marcador"
-- Etiqueta dos pontos que os prédios já trazem (src/tools/Predios): têm tipo e id, mas não
-- modulo. Entram no módulo que declarar o tipo deles em `building`.
Rules.BUILDING_TAG = "PontoDoPredio"
Rules.MODULE = "modulo"
Rules.KIND = "tipo"
Rules.ID = "id"
Rules.RESERVED = { modulo = true, tipo = true, id = true }
Rules.TYPES = { string = true, number = true, boolean = true, choice = true }
Rules.STRING_MAX = 200

export type FieldSpec = {
	type: string,
	default: any,
	min: number?,
	max: number?,
	integer: boolean?,
	options: { string }?,
}

export type TypeSpec = {
	description: string,
	min: number?,
	building: (string | { string })?,
	fields: { [string]: FieldSpec }?,
}

-- Um ponto como o validador vê: o que está no Studio.
export type Entry = {
	id: any,
	module: any,
	kind: any,
	path: string,
	attributes: { [string]: any },
	building: boolean?, -- veio de um prédio: pode ter atributos que não são campos
}

local function validName(name: any): boolean
	return type(name) == "string" and string.match(name, "^[a-z][a-z0-9_]*$") ~= nil and #name <= 32
end

local function validFieldName(name: any): boolean
	return type(name) == "string" and string.match(name, "^[a-zA-Z][a-zA-Z0-9_]*$") ~= nil and #name <= 32
end

-- O valor serve para o campo? Devolve o valor (já arrumado) ou nil e a chave do motivo.
function Rules.coerce(spec: FieldSpec, value: any): (any, string?)
	local kind = spec.type
	if kind == "string" then
		if type(value) ~= "string" then
			return nil, "core.markers.err.string"
		end
		if #value > (spec.max or Rules.STRING_MAX) then
			return nil, "core.markers.err.long"
		end
		return value, nil
	elseif kind == "number" then
		if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
			return nil, "core.markers.err.number"
		end
		if spec.integer and value % 1 ~= 0 then
			return nil, "core.markers.err.integer"
		end
		if (spec.min and value < spec.min) or (spec.max and value > spec.max) then
			return nil, "core.markers.err.range"
		end
		return value, nil
	elseif kind == "boolean" then
		if type(value) ~= "boolean" then
			return nil, "core.markers.err.boolean"
		end
		return value, nil
	elseif kind == "choice" then
		for _, option in spec.options or {} do
			if value == option then
				return value, nil
			end
		end
		return nil, "core.markers.err.choice"
	end
	return nil, "core.markers.err.type"
end

local TRUE = { sim = true, s = true, ["true"] = true, on = true, ["1"] = true, yes = true, ligado = true }
local FALSE =
	{ ["não"] = true, nao = true, n = true, ["false"] = true, off = true, ["0"] = true, no = true, desligado = true }

-- Um valor digitado no chat (/pontos set) para o campo. Devolve o valor ou nil e o motivo.
function Rules.parse(spec: FieldSpec, text: string): (any, string?)
	local kind = spec.type
	local trimmed = string.match(text, "^%s*(.-)%s*$") or text
	if kind == "number" then
		local number = tonumber((string.gsub(trimmed, ",", ".")))
		if number == nil then
			return nil, "core.markers.err.number"
		end
		return Rules.coerce(spec, number)
	elseif kind == "boolean" then
		local lower = string.lower(trimmed)
		if TRUE[lower] then
			return true, nil
		elseif FALSE[lower] then
			return false, nil
		end
		return nil, "core.markers.err.boolean"
	elseif kind == "choice" then
		local lower = string.lower(trimmed)
		for _, option in spec.options or {} do
			if string.lower(option) == lower then
				return option, nil
			end
		end
		return nil, "core.markers.err.choice"
	end
	return Rules.coerce(spec, trimmed)
end

-- Como o valor aparece no chat.
function Rules.show(value: any): string
	if type(value) == "string" then
		return `"{value}"`
	end
	return tostring(value)
end

-- Os tipos de ponto de prédio que um tipo do módulo usa.
function Rules.buildingKinds(spec: TypeSpec): { string }
	local building = spec.building
	if building == nil then
		return {}
	end
	return if type(building) == "string" then { building } else building
end

-- De quem é um ponto de prédio: módulo e tipo dele no módulo (nil: ninguém usa ainda).
function Rules.buildingOwner(declared: { [string]: { [string]: TypeSpec } }, buildingKind: any): (string?, string?)
	for module, types in declared do
		for kind, spec in types do
			if table.find(Rules.buildingKinds(spec), buildingKind) then
				return module, kind
			end
		end
	end
	return nil, nil
end

-- Os tipos de ponto do manifesto estão certos? Devolve o problema ou nil.
function Rules.validateTypes(types: any): string?
	if types == nil then
		return nil
	end
	if type(types) ~= "table" then
		return "Markers precisa ser uma tabela"
	end
	local claimed: { [any]: string } = {}
	for kind, spec in types do
		if not validName(kind) then
			return `Markers: tipo de ponto inválido: {tostring(kind)} (minúsculas, números e _)`
		end
		if type(spec) ~= "table" or type(spec.description) ~= "string" then
			return `Markers.{kind} precisa de description (chave de texto)`
		end
		if spec.min ~= nil and (type(spec.min) ~= "number" or spec.min < 0 or spec.min % 1 ~= 0) then
			return `Markers.{kind}.min precisa ser um inteiro >= 0`
		end
		local building = spec.building
		if building ~= nil then
			local list = if type(building) == "table" then building else { building }
			if #list == 0 then
				return `Markers.{kind}.building está vazio`
			end
			for _, name in list do
				if not validName(name) then
					return `Markers.{kind}.building: tipo de ponto de prédio inválido: {tostring(name)}`
				end
				if claimed[name] then
					return `Markers.{kind}.building: {name} já é do tipo {claimed[name]}`
				end
				claimed[name] = kind
			end
		end
		if spec.fields ~= nil and type(spec.fields) ~= "table" then
			return `Markers.{kind}.fields precisa ser uma tabela`
		end
		for name, field in spec.fields or {} do
			if not validFieldName(name) or Rules.RESERVED[name] then
				return `Markers.{kind}: campo inválido: {tostring(name)}`
			end
			if type(field) ~= "table" or not Rules.TYPES[field.type] then
				return `Markers.{kind}.{name}: type precisa ser string, number, boolean ou choice`
			end
			if field.type == "choice" and (type(field.options) ~= "table" or #field.options == 0) then
				return `Markers.{kind}.{name}: choice precisa de options`
			end
			local _, problem = Rules.coerce(field, field.default)
			if problem then
				return `Markers.{kind}.{name}: o default não serve ({problem})`
			end
		end
	end
	return nil
end

-- Os valores de um ponto: o padrão do tipo, trocado pelo do Studio (atributo) e depois pelo
-- ajuste do jogo. Valores errados ficam de fora (vale o anterior) e entram em problems.
function Rules.resolve(
	fields: { [string]: FieldSpec }?,
	attributes: { [string]: any },
	overrides: { [string]: any }?
): ({ [string]: any }, { string })
	local values, problems = {}, {}
	for name, spec in fields or {} do
		local value = spec.default
		local studio = attributes[name]
		if studio ~= nil then
			local ok, problem = Rules.coerce(spec, studio)
			if problem then
				table.insert(problems, `campo {name}: valor do Studio {Rules.show(studio)} não serve ({problem})`)
			else
				value = ok
			end
		end
		local adjusted = overrides and overrides[name]
		if adjusted ~= nil then
			local ok, problem = Rules.coerce(spec, adjusted)
			if problem then
				table.insert(problems, `campo {name}: ajuste do jogo {Rules.show(adjusted)} não serve ({problem})`)
			else
				value = ok
			end
		end
		values[name] = value
	end
	return values, problems
end

-- Confere todos os pontos: sem id/módulo/tipo, módulo ou tipo desconhecido, id repetido,
-- campos errados, atributos que o tipo não tem, menos pontos que o mínimo e ajustes do jogo
-- de pontos que não existem mais. declared: módulo -> tipo -> TypeSpec.
function Rules.check(
	entries: { Entry },
	declared: { [string]: { [string]: TypeSpec } },
	overrides: { [string]: any }?
): { string }
	local problems = {}
	local seen: { [string]: string } = {}
	local counts: { [string]: number } = {}
	for _, entry in entries do
		local where = entry.path
		local module, kind, id = entry.module, entry.kind, entry.id
		if type(id) ~= "string" or id == "" then
			table.insert(problems, `{where}: sem o atributo id`)
			continue
		end
		if seen[id] then
			table.insert(problems, `{where}: id {id} repetido (também em {seen[id]})`)
			continue
		end
		seen[id] = where
		local types = type(module) == "string" and declared[module] or nil
		if types == nil then
			table.insert(problems, `{where} ({id}): módulo desconhecido: {tostring(module)}`)
			continue
		end
		local spec = type(kind) == "string" and types[kind] or nil
		if spec == nil then
			table.insert(problems, `{where} ({id}): {module} não tem o tipo de ponto {tostring(kind)}`)
			continue
		end
		local key = `{module}.{kind}`
		counts[key] = (counts[key] or 0) + 1
		local _, fieldProblems = Rules.resolve(spec.fields, entry.attributes, overrides and overrides[id])
		for _, problem in fieldProblems do
			table.insert(problems, `{where} ({id}): {problem}`)
		end
		for name in entry.attributes do
			if not entry.building and not Rules.RESERVED[name] and (spec.fields == nil or spec.fields[name] == nil) then
				table.insert(problems, `{where} ({id}): atributo {name} não é campo de {key}`)
			end
		end
	end
	for module, types in declared do
		for kind, spec in types do
			local have = counts[`{module}.{kind}`] or 0
			if spec.min and have < spec.min then
				table.insert(problems, `{module}.{kind}: precisa de pelo menos {spec.min} ponto(s), tem {have}`)
			end
		end
	end
	for id in overrides or {} do
		if seen[id] == nil then
			table.insert(
				problems,
				`ajuste do jogo para o ponto {id}, que não existe mais no mapa (/pontos reset {id})`
			)
		end
	end
	table.sort(problems)
	return problems
end

return Rules
