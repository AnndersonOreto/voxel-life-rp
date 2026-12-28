--!strict
-- Funções puras de texto e idioma, usadas pela Localization.
--
-- Os textos ficam em dois arquivos do repositório, src/shared/Lang/pt_br.txt e
-- en_us.txt (o Rojo leva para ReplicatedStorage.Shared.Lang como StringValues).
-- Formato: "chave = texto", uma por linha; "#" começa um comentário.
-- Variáveis: {nome} é trocado pelo valor. Plural: chaves irmãs "<chave>.one" e
-- "<chave>.other" (e, se quiser, "<chave>.zero"), escolhidas pelo valor de {count}.

local Text = {}

Text.DEFAULT_LANGUAGE = "pt-br"
Text.LANGUAGES = { "pt-br", "en" }

-- Idioma do jogo -> nome do arquivo em src/shared/Lang (sem o .txt).
Text.FILES = {
	["pt-br"] = "pt_br",
	en = "en_us",
} :: { [string]: string }

export type Catalog = { [string]: { [string]: string } } -- idioma -> chave -> texto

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

local function trim(value: string): string
	return string.match(value, "^%s*(.-)%s*$") :: string
end

-- Lê o conteúdo de um arquivo de idioma. Devolve os textos e os problemas, com o número
-- da linha. "\n" dentro do texto vira quebra de linha.
function Text.parse(source: string, fileName: string?): ({ [string]: string }, { string })
	local name = fileName or "arquivo"
	local texts: { [string]: string } = {}
	local problems = {}
	local lineNumber = 0
	for line in string.gmatch(source .. "\n", "(.-)\r?\n") do
		lineNumber += 1
		local clean = trim(line)
		if clean == "" or string.sub(clean, 1, 1) == "#" then
			continue
		end
		local key, value = string.match(clean, "^([^=]-)%s*=%s*(.*)$")
		if key == nil or value == nil or key == "" then
			table.insert(problems, `{name}:{lineNumber}: linha sem "chave = texto"`)
		elseif not string.match(key, "^[%w_%.]+$") then
			table.insert(problems, `{name}:{lineNumber}: chave inválida "{key}" (use letras, números, _ e .)`)
		elseif texts[key] ~= nil then
			table.insert(problems, `{name}:{lineNumber}: {key} repetida`)
		else
			texts[key] = (string.gsub(value, "\\n", "\n"))
		end
	end
	return texts, problems
end

-- Lê os arquivos de idioma de uma pasta (StringValues pt_br e en_us, criados pelo Rojo).
function Text.load(folder: Instance?): (Catalog, { string })
	local catalog: Catalog = {}
	local problems = {}
	for _, language in Text.LANGUAGES do
		local fileName = Text.FILES[language]
		local file = folder and folder:FindFirstChild(fileName)
		catalog[language] = {}
		if file == nil or not file:IsA("StringValue") then
			table.insert(problems, `falta o arquivo {fileName}.txt`)
			continue
		end
		local texts, fileProblems = Text.parse((file :: StringValue).Value, `{fileName}.txt`)
		catalog[language] = texts
		table.move(fileProblems, 1, #fileProblems, #problems + 1, problems)
	end
	return catalog, problems
end

-- Número inteiro com separador: 1.500 em português, 1,500 em inglês.
function Text.number(language: string, amount: number): string
	local whole = string.format("%d", math.floor(math.abs(amount) + 0.5))
	local separator = if language == "pt-br" then "." else ","
	local grouped = string.reverse((string.gsub(string.reverse(whole), "(%d%d%d)", "%1" .. separator)))
	grouped = (string.gsub(grouped, "^[%.,]", ""))
	return (if amount < 0 then "-" else "") .. grouped
end

-- Contagem de tempo: 754 -> "12:34"; acima de uma hora, "1:02:34".
function Text.clock(seconds: number): string
	local whole = math.max(0, math.ceil(seconds))
	local hours, minutes, rest = whole // 3600, whole % 3600 // 60, whole % 60
	return if hours > 0
		then string.format("%d:%02d:%02d", hours, minutes, rest)
		else string.format("%d:%02d", minutes, rest)
end

-- Dinheiro do jogo: $1.500 em português, $1,500 em inglês.
function Text.money(language: string, amount: number): string
	return (if amount < 0 then "-$" else "$") .. Text.number(language, math.abs(amount))
end

-- Troca cada variável { money = 1500 } pelo valor no formato do idioma, e { text = "chave" } pelo
-- texto da chave (translate). Para avisos que ficam guardados até o jogador entrar, quando ainda não
-- se sabe o idioma dele.
function Text.withMoney(language: string, args: any, translate: ((key: string) -> string)?): any
	if type(args) ~= "table" then
		return args
	end
	local ready = table.clone(args)
	for name, value in args do
		if type(value) == "table" and type(value.money) == "number" then
			ready[name] = Text.money(language, value.money)
		elseif translate and type(value) == "table" and type(value.text) == "string" then
			ready[name] = translate(value.text)
		end
	end
	return ready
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

return Text
