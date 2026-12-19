--!strict
-- Configuração dos módulos: padrões do manifesto + ajustes ao vivo, com validação.
--
-- No manifesto:
--   Config = { salary = 100, mode = "normal" },                  -- padrões; o tipo vem daqui
--   ConfigRules = {
--       salary = { min = 0, max = 100000, integer = true },
--       mode = { oneOf = { "normal", "evento" } },
--   },
--
-- Regras por chave: description (o que o valor faz), min, max, integer, oneOf,
-- private (não vai para o cliente) e restart (não muda ao vivo; vale no próximo início do servidor).
--
-- ConfigLayer.live(manifest) cria a configuração viva de um módulo: a tabela "values"
-- (é o ctx.config) é atualizada no lugar, e "changed" dispara com as chaves que mudaram.

local Signal = require(script.Parent.Signal)
local Types = require(script.Parent.Types)

type Manifest = Types.Manifest
type ConfigRule = Types.ConfigRule
type Values = { [string]: any }

-- Como aplicar um ajuste:
--   "start"  : no init (tudo vale, inclusive chaves com restart).
--   "live"   : servidor rodando (chaves com restart ficam pendentes).
--   "mirror" : cliente copiando o que o servidor já decidiu (tudo vale).
export type ApplyMode = "start" | "live" | "mirror"

export type ApplyResult = {
	changed: { string }, -- aplicadas agora
	pending: { string }, -- mudaram, mas só valem no próximo início (restart)
	problems: { string }, -- ajustes ignorados, com o motivo
}

export type LiveConfig = {
	values: Values,
	changed: Signal.Signal,
	apply: (self: LiveConfig, overrides: any, mode: ApplyMode) -> ApplyResult,
	check: (self: LiveConfig, key: string, value: any) -> string?,
	publicValues: (self: LiveConfig) -> Values,
}

local TYPE_LABEL = {
	number = "um número",
	string = "um texto",
	boolean = "verdadeiro ou falso",
	table = "um objeto JSON",
}

local function deepCopy<T>(value: T): T
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, item in value :: any do
		copy[key] = deepCopy(item)
	end
	return copy :: any
end

local function deepEqual(a: any, b: any): boolean
	if a == b then
		return true
	end
	if type(a) ~= "table" or type(b) ~= "table" then
		return false
	end
	for key, value in a do
		if not deepEqual(value, b[key]) then
			return false
		end
	end
	for key in b do
		if a[key] == nil then
			return false
		end
	end
	return true
end

local function describe(value: any): string
	if type(value) == "string" then
		return `"{value}"`
	end
	return tostring(value)
end

local function sortedKeys(map: { [any]: any }): { any }
	local keys = {}
	for key in map do
		table.insert(keys, key)
	end
	table.sort(keys, function(a, b)
		return tostring(a) < tostring(b)
	end)
	return keys
end

local ConfigLayer = {}

ConfigLayer.deepCopy = deepCopy
ConfigLayer.deepEqual = deepEqual

-- Confere um valor contra o padrão e a regra da chave. Devolve o motivo da recusa ou nil.
function ConfigLayer.checkValue(key: string, value: any, default: any, rule: ConfigRule?): string?
	local expected = typeof(default)
	if typeof(value) ~= expected then
		return `{key} precisa ser {TYPE_LABEL[expected] or expected}, veio {typeof(value)}`
	end
	if expected == "number" then
		if value ~= value or value == math.huge or value == -math.huge then
			return `{key} precisa ser um número finito`
		end
		if rule then
			if rule.integer and value % 1 ~= 0 then
				return `{key} precisa ser um número inteiro, veio {value}`
			end
			if rule.min and value < rule.min then
				return `{key} precisa ser no mínimo {rule.min}, veio {value}`
			end
			if rule.max and value > rule.max then
				return `{key} precisa ser no máximo {rule.max}, veio {value}`
			end
		end
	end
	if rule and rule.oneOf and not table.find(rule.oneOf, value) then
		local options = {}
		for _, option in rule.oneOf do
			table.insert(options, describe(option))
		end
		return `{key} precisa ser um destes: {table.concat(options, ", ")}; veio {describe(value)}`
	end
	return nil
end

-- Confere o ConfigRules do manifesto. Devolve o problema ou nil.
function ConfigLayer.validateRules(config: Values?, rules: any): string?
	if rules == nil then
		return nil
	end
	if type(rules) ~= "table" then
		return "ConfigRules precisa ser uma tabela"
	end
	for key, rule in rules do
		if type(key) ~= "string" or type(rule) ~= "table" then
			return "ConfigRules precisa mapear nome -> regra"
		end
		local default = if config then config[key] else nil
		if default == nil then
			return `ConfigRules.{key} não tem valor padrão em Config`
		end
		local numeric = rule.min ~= nil or rule.max ~= nil or rule.integer ~= nil
		if numeric and type(default) ~= "number" then
			return `ConfigRules.{key}: min, max e integer só valem para números`
		end
		if rule.min and rule.max and rule.min > rule.max then
			return `ConfigRules.{key}: min ({rule.min}) é maior que max ({rule.max})`
		end
		if rule.oneOf ~= nil and type(rule.oneOf) ~= "table" then
			return `ConfigRules.{key}: oneOf precisa ser uma lista`
		end
		if rule.description ~= nil and type(rule.description) ~= "string" then
			return `ConfigRules.{key}: description precisa ser um texto`
		end
		local problem = ConfigLayer.checkValue(key, default, default, rule)
		if problem then
			return `o padrão de {key} não segue a própria regra: {problem}`
		end
	end
	return nil
end

-- Junta os padrões com os ajustes. Ajuste inválido é ignorado e vira um problema.
function ConfigLayer.resolve(defaults: Values?, rules: { [string]: ConfigRule }?, overrides: any): (Values, { string })
	local base = defaults or {}
	local values = deepCopy(base)
	local problems = {}
	if overrides == nil then
		return values, problems
	end
	if type(overrides) ~= "table" then
		table.insert(
			problems,
			`o ajuste precisa ser um objeto JSON (nome -> valor), veio {typeof(overrides)}; ignorado`
		)
		return values, problems
	end
	for _, key in sortedKeys(overrides) do
		local value = overrides[key]
		if type(key) ~= "string" or base[key] == nil then
			table.insert(problems, `chave desconhecida: {tostring(key)}; ignorada`)
		else
			local problem = ConfigLayer.checkValue(key, value, base[key], if rules then rules[key] else nil)
			if problem then
				table.insert(problems, `{problem}; ignorado, segue {describe(base[key])}`)
			else
				values[key] = deepCopy(value)
			end
		end
	end
	return values, problems
end

-- Chaves cujo valor é diferente entre as duas tabelas, em ordem alfabética.
function ConfigLayer.changedKeys(old: Values, new: Values): { string }
	local keys = {}
	local seen = {}
	for key, value in new do
		seen[key] = true
		if not deepEqual(old[key], value) then
			table.insert(keys, key)
		end
	end
	for key in old do
		if not seen[key] then
			table.insert(keys, key)
		end
	end
	table.sort(keys)
	return keys
end

-- A configuração viva de um módulo.
function ConfigLayer.live(manifest: Manifest): LiveConfig
	local defaults = manifest.Config or {}
	local rules = manifest.ConfigRules or {}

	local self = {
		values = deepCopy(defaults),
		changed = Signal.new(),
	} :: LiveConfig

	function self.apply(_: LiveConfig, overrides: any, mode: ApplyMode): ApplyResult
		local resolved, problems = ConfigLayer.resolve(defaults, rules, overrides)
		local result: ApplyResult = { changed = {}, pending = {}, problems = problems }
		if mode == "mirror" then
			-- O cliente só recebe as chaves públicas; as privadas ficam no padrão.
			for key, rule in rules do
				if rule.private then
					resolved[key] = deepCopy(defaults[key])
				end
			end
		end
		for _, key in ConfigLayer.changedKeys(self.values, resolved) do
			local rule = rules[key]
			if mode == "live" and rule and rule.restart then
				table.insert(result.pending, key)
			else
				self.values[key] = deepCopy(resolved[key])
				table.insert(result.changed, key)
			end
		end
		if mode ~= "start" and #result.changed > 0 then
			self.changed:Fire(table.clone(result.changed))
		end
		return result
	end

	function self.check(_: LiveConfig, key: string, value: any): string?
		if defaults[key] == nil then
			return `chave desconhecida: {key}`
		end
		return ConfigLayer.checkValue(key, value, defaults[key], rules[key])
	end

	function self.publicValues(_: LiveConfig): Values
		local public = {}
		for key, value in self.values do
			local rule = rules[key]
			if not (rule and rule.private) then
				public[key] = deepCopy(value)
			end
		end
		return public
	end

	return self
end

return ConfigLayer
