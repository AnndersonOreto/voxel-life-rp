--!strict
-- Funções puras de texto e idioma (sem serviços do Roblox), usadas pela Localization.
--
-- Idiomas do jogo: "pt-br" (padrão, o idioma de origem) e "en".
-- Variáveis: {nome} é trocado pelo valor. Plural: chaves irmãs "<chave>.one" e
-- "<chave>.other" (e, se quiser, "<chave>.zero"), escolhidas pelo valor de {count}.
--
-- Textos editáveis: no painel de Configs do Roblox, uma chave JSON por idioma
-- (PANEL_KEYS) com todos os textos. O que for diferente do código vence o código.

local Types = require(script.Parent.Types)

type Manifest = Types.Manifest

local Text = {}

Text.DEFAULT_LANGUAGE = "pt-br"
Text.LANGUAGES = { "pt-br", "en" }

-- Idioma do jogo -> chave do painel de Configs com os textos daquele idioma.
Text.PANEL_KEYS = {
	["pt-br"] = "TextosPtBr",
	en = "TextosEn",
} :: { [string]: string }

-- Limite do Roblox para um valor JSON no painel (caracteres). Avisa antes de chegar lá.
Text.PANEL_LIMIT = 100000
Text.PANEL_WARN = 80000

local SUPPORTED: { [string]: boolean } = {}
for _, language in Text.LANGUAGES do
	SUPPORTED[language] = true
end

function Text.isSupported(language: any): boolean
	return type(language) == "string" and SUPPORTED[language] == true
end

-- Idioma da conta do Roblox (ex.: "pt-br", "pt-pt", "en-us", "es-es") -> idioma do jogo.
-- Português vira pt-br; qualquer outro idioma vira en.
function Text.normalize(localeId: string?): string
	local lower = string.lower(localeId or "")
	if lower == "" then
		return Text.DEFAULT_LANGUAGE
	end
	if string.sub(lower, 1, 2) == "pt" then
		return "pt-br"
	end
	return "en"
end

-- Valor de uma variável como texto. Inteiros sem casas decimais.
function Text.toText(value: any): string
	if type(value) == "number" and value == math.floor(value) and math.abs(value) < 2 ^ 53 then
		return string.format("%d", value)
	end
	return tostring(value)
end

-- Troca {nome} pelos valores. Um {nome} sem valor fica como está, para aparecer no teste.
function Text.fill(template: string, args: { [string]: any }?): string
	if args == nil then
		return template
	end
	local filled = string.gsub(template, "{([%w_]+)}", function(name: string): string
		local value = args[name]
		return if value ~= nil then Text.toText(value) else `\{{name}\}`
	end)
	return filled
end

-- Nomes das variáveis de um texto, em ordem alfabética, sem repetir.
function Text.params(template: string): { string }
	local seen: { [string]: boolean } = {}
	local names = {}
	for name in string.gmatch(template, "{([%w_]+)}") do
		if not seen[name] then
			seen[name] = true
			table.insert(names, name)
		end
	end
	table.sort(names)
	return names
end

-- Qual chave irmã usar para uma quantidade: ".zero" (se existir), ".one" ou ".other".
function Text.pluralKeys(key: string, count: number): { string }
	if count == 0 then
		return { key .. ".zero", key .. ".other" }
	elseif math.abs(count) == 1 then
		return { key .. ".one" }
	end
	return { key .. ".other" }
end

-- Prefixo obrigatório das chaves de um módulo: "Hello" -> "hello.".
function Text.prefixFor(moduleName: string): string
	return string.lower(moduleName) .. "."
end

export type Catalog = { [string]: { [string]: string } } -- idioma -> chave -> texto

-- Junta os textos de todos os manifestos. Devolve também quem é dono de cada chave
-- e os problemas (chave repetida entre módulos).
function Text.catalog(manifests: { Manifest }): (Catalog, { [string]: string }, { string })
	local catalog: Catalog = {}
	for _, language in Text.LANGUAGES do
		catalog[language] = {}
	end
	local owners: { [string]: string } = {}
	local problems = {}
	for _, manifest in manifests do
		for language, texts in manifest.Locale or {} do
			local bucket = catalog[language]
			if bucket == nil then
				table.insert(problems, `{manifest.name}: idioma {language} não é usado pelo jogo`)
				continue
			end
			for key, text in texts do
				local owner = owners[key]
				if owner and owner ~= manifest.name then
					table.insert(problems, `{key} existe em {owner} e em {manifest.name}`)
					continue
				end
				owners[key] = manifest.name
				bucket[key] = text
			end
		end
	end
	table.sort(problems)
	return catalog, owners, problems
end

-- Todas as chaves do catálogo, em ordem.
function Text.keys(catalog: Catalog): { string }
	local seen: { [string]: boolean } = {}
	local keys = {}
	for _, texts in catalog do
		for key in texts do
			if not seen[key] then
				seen[key] = true
				table.insert(keys, key)
			end
		end
	end
	table.sort(keys)
	return keys
end

export type Overrides = { [string]: { [string]: string } } -- idioma -> chave -> texto editado

-- Textos do painel que valem: os que diferem do código, de chaves que existem e com as
-- mesmas {variáveis} do texto do código. panel: idioma -> valor lido da chave do painel.
function Text.overrides(catalog: Catalog, panel: { [string]: any }): (Overrides, { string })
	local result: Overrides = {}
	local problems = {}
	for _, language in Text.LANGUAGES do
		result[language] = {}
		local value = panel[language]
		local panelKey = Text.PANEL_KEYS[language]
		if value == nil then
			continue
		end
		if type(value) ~= "table" then
			table.insert(problems, `{panelKey}: no painel não é um objeto JSON`)
			continue
		end
		local code = catalog[language] or {}
		for key, text in value do
			local original = code[key]
			if type(key) ~= "string" or type(text) ~= "string" then
				table.insert(problems, `{panelKey}.{tostring(key)}: o texto precisa ser um texto entre aspas`)
			elseif original == nil then
				table.insert(problems, `{panelKey}.{key}: chave que não existe no código (ignorada)`)
			elseif text ~= original then
				local expected = table.concat(Text.params(original), ", ")
				local got = table.concat(Text.params(text), ", ")
				if expected ~= got then
					table.insert(
						problems,
						`{panelKey}.{key}: usa as variáveis [{got}], mas o texto precisa de [{expected}] (ignorado)`
					)
				else
					result[language][key] = text
				end
			end
		end
	end
	table.sort(problems)
	return result, problems
end

-- Valor da chave do painel de um idioma: todos os textos do código, em ordem.
function Text.panelValue(catalog: Catalog, language: string): { [string]: string }
	return table.clone(catalog[language] or {})
end

local function jsonString(value: string): string
	local escaped = string.gsub(value, '[%c"\\]', function(char: string): string
		if char == '"' then
			return '\\"'
		elseif char == "\\" then
			return "\\\\"
		elseif char == "\n" then
			return "\\n"
		elseif char == "\t" then
			return "\\t"
		end
		return string.format("\\u%04x", string.byte(char))
	end)
	return '"' .. escaped .. '"'
end

-- JSON de um idioma, uma chave por linha, em ordem alfabética (para colar no painel).
function Text.panelJson(catalog: Catalog, language: string): string
	local texts = catalog[language] or {}
	local keys = {}
	for key in texts do
		table.insert(keys, key)
	end
	table.sort(keys)
	if #keys == 0 then
		return "{}"
	end
	local lines = {}
	for index, key in keys do
		local comma = if index < #keys then "," else ""
		table.insert(lines, `  {jsonString(key)}: {jsonString(texts[key])}{comma}`)
	end
	return "{\n" .. table.concat(lines, "\n") .. "\n}"
end

-- Compara o painel com o código. Uma linha por diferença (vazio = tudo certo).
-- panel: idioma -> valor lido da chave do painel (nil = chave ausente).
function Text.compare(catalog: Catalog, panel: { [string]: any }): { string }
	local report = {}
	for _, language in Text.LANGUAGES do
		local panelKey = Text.PANEL_KEYS[language]
		local value = panel[language]
		if value == nil then
			table.insert(report, `{panelKey}: falta no painel (crie a chave com o modelo)`)
			continue
		end
		if type(value) == "table" then
			local missing = {}
			for key in catalog[language] or {} do
				if value[key] == nil then
					table.insert(missing, key)
				end
			end
			table.sort(missing)
			for _, key in missing do
				table.insert(report, `{panelKey}.{key}: texto novo no código, falta no painel`)
			end
			local size = #Text.panelJson({ [language] = value } :: any, language)
			if size > Text.PANEL_WARN then
				table.insert(report, `{panelKey}: {size} caracteres, perto do limite de {Text.PANEL_LIMIT}`)
			end
		end
	end
	local _, problems = Text.overrides(catalog, panel)
	for _, problem in problems do
		table.insert(report, problem)
	end
	return report
end

-- O texto do docs/textos-painel.md.
function Text.markdown(manifests: { Manifest }): string
	local catalog, owners = Text.catalog(manifests)
	local out = {
		"# Textos do jogo (painel de Configs)",
		"",
		"<!-- Arquivo gerado pelo Text.markdown (src/shared/Core/Text.luau). Não edite à mão. -->",
		"",
		"Todos os textos que o jogador vê, em uma chave JSON por idioma no painel de Configs. Para mudar um texto, edite só o texto entre aspas e publique. Mantenha as `{variáveis}` iguais às do texto original: um texto com variáveis diferentes é ignorado e aparece no console.",
		"",
		"Onde: [Creator Hub](https://create.roblox.com/dashboard/creations) → a experiência → **Configs**. Faça nas duas experiências (DEV e oficial).",
		"",
	}
	for _, language in Text.LANGUAGES do
		local panelKey = Text.PANEL_KEYS[language]
		table.insert(out, `## {panelKey} ({language})`)
		table.insert(out, "")
		table.insert(out, `- **Chave:** \`{panelKey}\``)
		table.insert(out, "- **Tipo:** JSON")
		table.insert(
			out,
			`- **Descrição:** Textos do jogo em {language}. Mantenha as \{variáveis\} do texto original.`
		)
		table.insert(out, "")
		table.insert(out, "```json")
		table.insert(out, Text.panelJson(catalog, language))
		table.insert(out, "```")
		table.insert(out, "")
	end
	table.insert(out, "## Todos os textos")
	table.insert(out, "")
	table.insert(out, "| Chave | Módulo | pt-br | en |")
	table.insert(out, "| --- | --- | --- | --- |")
	for _, key in Text.keys(catalog) do
		local function cell(value: string?): string
			return (string.gsub(value or "", "|", "\\|"))
		end
		table.insert(out, `| \`{key}\` | {owners[key]} | {cell(catalog["pt-br"][key])} | {cell(catalog.en[key])} |`)
	end
	table.insert(out, "")
	return table.concat(out, "\n")
end

return Text
