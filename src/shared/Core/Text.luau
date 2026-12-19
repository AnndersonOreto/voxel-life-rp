--!strict
-- Funções puras de texto e idioma (sem serviços do Roblox), usadas pela Localization.
--
-- Idiomas do jogo: "pt-br" (padrão, o idioma de origem) e "en".
-- Variáveis: {nome} é trocado pelo valor. Plural: chaves irmãs "<chave>.one" e
-- "<chave>.other" (e, se quiser, "<chave>.zero"), escolhidas pelo valor de {count}.

local Types = require(script.Parent.Types)

type Manifest = Types.Manifest

local Text = {}

Text.DEFAULT_LANGUAGE = "pt-br"
Text.LANGUAGES = { "pt-br", "en" }

-- Idioma do jogo -> locale do tradutor do Roblox.
Text.ROBLOX_LOCALE = {
	["pt-br"] = "pt-br",
	en = "en-us",
} :: { [string]: string }

-- Idioma do jogo -> coluna do CSV da tabela de localização (o pt-br é a coluna Source).
Text.CSV_COLUMN = {
	en = "en",
} :: { [string]: string }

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

-- Variáveis prontas para o tradutor do Roblox: tudo vira texto (ele mostraria 1500 como 1500.00).
function Text.stringArgs(args: { [string]: any }?): { [string]: string }
	local result: { [string]: string } = {}
	for name, value in args or {} do
		result[name] = Text.toText(value)
	end
	return result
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

local function csvCell(value: string?): string
	local text = value or ""
	if string.find(text, '[,"\n\r]') then
		return '"' .. string.gsub(text, '"', '""') .. '"'
	end
	return text
end

-- CSV para a tabela de localização do Roblox (Studio: Localization Tools → Cloud
-- Localization Table → Update). Source é o texto em pt-br.
function Text.csv(manifests: { Manifest }): string
	local catalog, owners = Text.catalog(manifests)
	local columns = {}
	for _, language in Text.LANGUAGES do
		if Text.CSV_COLUMN[language] then
			table.insert(columns, language)
		end
	end
	local header = { "Key", "Source", "Context", "Example" }
	for _, language in columns do
		table.insert(header, Text.CSV_COLUMN[language])
	end
	local lines = { table.concat(header, ",") }
	for _, key in Text.keys(catalog) do
		local row = {
			csvCell(key),
			csvCell(catalog[Text.DEFAULT_LANGUAGE][key]),
			"",
			csvCell(`Módulo {owners[key]}`),
		}
		for _, language in columns do
			table.insert(row, csvCell(catalog[language][key]))
		end
		table.insert(lines, table.concat(row, ","))
	end
	return table.concat(lines, "\n") .. "\n"
end

return Text
