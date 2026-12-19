--!strict
-- Modelo do painel de Configs do Roblox, montado a partir dos manifestos.
--
-- O painel guarda, para cada módulo com Config, UMA chave com o nome do módulo e um objeto
-- JSON com TODOS os valores atuais. Assim o dono só chega e muda o número que quer.
--
--   ConfigTemplate.build(manifests)          -> { entries, descriptions, keys }
--   ConfigTemplate.encode(valor)              -> JSON com chaves em ordem e recuo de 2 espaços
--   ConfigTemplate.compare(manifests, painel) -> lista do que está diferente entre código e painel
--   ConfigTemplate.markdown(manifests)        -> o arquivo docs/configs-painel.md

local ConfigLayer = require(script.Parent.ConfigLayer)
local Text = require(script.Parent.Text)
local Types = require(script.Parent.Types)

type Manifest = Types.Manifest

export type Template = {
	keys: { string }, -- nomes dos módulos com Config, em ordem
	entries: { [string]: { [string]: any } }, -- módulo -> valores atuais
	descriptions: { [string]: string }, -- módulo -> descrição para o painel
}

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

local function isArray(value: { [any]: any }): boolean
	local count = 0
	for _ in value do
		count += 1
	end
	return count == #value
end

local function encodeString(value: string): string
	local escaped = value:gsub('[%c"\\]', function(char: string): string
		local map = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t" }
		return map[char] or string.format("\\u%04x", string.byte(char))
	end)
	return `"{escaped}"`
end

local ConfigTemplate = {}

-- JSON legível e estável: chaves em ordem alfabética, recuo de 2 espaços.
function ConfigTemplate.encode(value: any, indent: string?): string
	local pad = indent or ""
	local inner = pad .. "  "
	local kind = type(value)
	if kind == "string" then
		return encodeString(value)
	elseif kind == "number" then
		if value % 1 == 0 and math.abs(value) < 2 ^ 53 then
			return string.format("%d", value)
		end
		return tostring(value)
	elseif kind == "boolean" then
		return tostring(value)
	elseif kind == "table" then
		if next(value) == nil then
			return if isArray(value) then "[]" else "{}"
		end
		local parts = {}
		if isArray(value) then
			for _, item in value do
				table.insert(parts, inner .. ConfigTemplate.encode(item, inner))
			end
			return "[\n" .. table.concat(parts, ",\n") .. "\n" .. pad .. "]"
		end
		for _, key in sortedKeys(value) do
			table.insert(parts, `{inner}{encodeString(tostring(key))}: {ConfigTemplate.encode(value[key], inner)}`)
		end
		return "{\n" .. table.concat(parts, ",\n") .. "\n" .. pad .. "}"
	end
	error(`ConfigTemplate: não dá para salvar {typeof(value)} no painel`)
end

-- Mesma coisa numa linha só (para descrições e tabelas).
function ConfigTemplate.compact(value: any): string
	local text = ConfigTemplate.encode(value)
	return (text:gsub(",\n%s*", ", "):gsub("\n%s*", ""))
end

-- Uma linha por campo: "nome: descrição (regras)".
local function describeField(key: string, default: any, rule: Types.ConfigRule?): string
	local notes = {}
	if rule then
		if rule.integer then
			table.insert(notes, "inteiro")
		end
		if rule.min and rule.max then
			table.insert(notes, `de {rule.min} a {rule.max}`)
		elseif rule.min then
			table.insert(notes, `mínimo {rule.min}`)
		elseif rule.max then
			table.insert(notes, `máximo {rule.max}`)
		end
		if rule.oneOf then
			local options = {}
			for _, option in rule.oneOf do
				table.insert(options, tostring(option))
			end
			table.insert(notes, `um destes: {table.concat(options, ", ")}`)
		end
		if rule.restart then
			table.insert(notes, "só vale no próximo início do servidor")
		end
		if rule.private then
			table.insert(notes, "não vai para o jogador")
		end
	end
	local text = if rule and rule.description then rule.description else "(sem descrição)"
	local suffix = if #notes > 0 then ` ({table.concat(notes, "; ")})` else ""
	return `{key}: {text}{suffix}. Padrão: {ConfigTemplate.compact(default)}`
end

function ConfigTemplate.build(manifests: { Manifest }): Template
	local template: Template = { keys = {}, entries = {}, descriptions = {} }
	for _, manifest in manifests do
		local config = manifest.Config
		if config and next(config) ~= nil then
			local rules = manifest.ConfigRules or {}
			local lines = {}
			for _, key in sortedKeys(config) do
				table.insert(lines, describeField(key, config[key], rules[key]))
			end
			template.entries[manifest.name] = ConfigLayer.deepCopy(config)
			template.descriptions[manifest.name] = `Módulo {manifest.name}. ` .. table.concat(lines, " | ")
			table.insert(template.keys, manifest.name)
		end
	end
	table.sort(template.keys)
	return template
end

-- Compara o painel com o código. Devolve uma linha por diferença (vazio = tudo certo).
-- painel: chave -> valor, como o GET das Configs devolve (nil = painel vazio).
function ConfigTemplate.compare(manifests: { Manifest }, published: { [string]: any }?): { string }
	local panel = published or {}
	local template = ConfigTemplate.build(manifests)
	local byName: { [string]: Manifest } = {}
	for _, manifest in manifests do
		byName[manifest.name] = manifest
	end
	local report = {}
	for _, name in template.keys do
		local value = panel[name]
		local defaults = template.entries[name]
		if value == nil then
			table.insert(report, `{name}: falta no painel (crie a chave com o modelo)`)
		elseif type(value) ~= "table" then
			table.insert(report, `{name}: no painel não é um objeto JSON`)
		else
			for _, key in sortedKeys(defaults) do
				if value[key] == nil then
					table.insert(
						report,
						`{name}.{key}: campo novo no código, falta no painel (padrão {ConfigTemplate.compact(
							defaults[key]
						)})`
					)
				end
			end
			local _, problems = ConfigLayer.resolve(defaults, byName[name].ConfigRules, value)
			for _, problem in problems do
				table.insert(report, `{name}: {problem}`)
			end
		end
	end
	local textKeys: { [string]: boolean } = {}
	for _, panelKey in Text.PANEL_KEYS do
		textKeys[panelKey] = true
	end
	for _, name in sortedKeys(panel) do
		if template.entries[name] == nil and not textKeys[name] then
			table.insert(report, `{name}: chave no painel sem módulo com Config (pode apagar)`)
		end
	end
	return report
end

-- O texto do docs/configs-painel.md.
function ConfigTemplate.markdown(manifests: { Manifest }): string
	local template = ConfigTemplate.build(manifests)
	local out = {
		"# Configs do painel do Roblox",
		"",
		"<!-- Arquivo gerado pelo ConfigTemplate (src/shared/Core/ConfigTemplate.luau). Não edite à mão. -->",
		"",
		"Uma chave por módulo, **tipo JSON**, com todos os valores. Para mudar um valor, edite só o número ou texto dentro do JSON e publique.",
		"",
		"Onde: [Creator Hub](https://create.roblox.com/dashboard/creations) → a experiência → **Configs**. Faça nas duas experiências (DEV e oficial).",
		"",
	}
	for _, name in template.keys do
		local manifest
		for _, candidate in manifests do
			if candidate.name == name then
				manifest = candidate
			end
		end
		local rules = (manifest :: Manifest).ConfigRules or {}
		table.insert(out, `## {name}`)
		table.insert(out, "")
		table.insert(out, `- **Chave:** \`{name}\``)
		table.insert(out, "- **Tipo:** JSON")
		table.insert(out, `- **Descrição** (copie para o campo de descrição): {template.descriptions[name]}`)
		table.insert(out, "")
		table.insert(out, "```json")
		table.insert(out, ConfigTemplate.encode(template.entries[name]))
		table.insert(out, "```")
		table.insert(out, "")
		table.insert(out, "| Campo | O que faz | Padrão |")
		table.insert(out, "| --- | --- | --- |")
		for _, key in sortedKeys(template.entries[name]) do
			local line = describeField(key, template.entries[name][key], rules[key])
			local text = line:match("^[^:]+: (.*)%. Padrão: ") or line
			table.insert(out, `| \`{key}\` | {text} | \`{ConfigTemplate.compact(template.entries[name][key])}\` |`)
		end
		table.insert(out, "")
	end
	if #template.keys == 0 then
		table.insert(out, "Nenhum módulo tem Config ainda.")
		table.insert(out, "")
	end
	return table.concat(out, "\n")
end

return ConfigTemplate
