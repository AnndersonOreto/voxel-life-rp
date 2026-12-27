--!strict
-- Comandos "/" no estilo Minecraft: a árvore de comandos e a leitura do que foi digitado
-- (funções puras, usadas pelo servidor e pelos testes).
--
-- Cada módulo declara Commands no manifesto. Um comando pode ter argumentos (args) e
-- subcomandos (subcommands), em qualquer profundidade:
--
--   eco = {
--       description = "eco.cmd",          -- chave de texto
--       permission = "eco.use",           -- vale para os subcomandos que não têm a sua
--       aliases = { "economia" },
--       subcommands = {
--           give = {
--               description = "eco.cmd.give",
--               permission = "eco.give",
--               args = {
--                   { name = "target", type = "player" },
--                   { name = "amount", type = "number", min = 1 },
--                   { name = "account", type = "choice", options = { "money", "wallet" }, optional = true },
--               },
--               city = true,              -- aceita [-c cidade]
--               log = true,               -- vai para o histórico da staff
--           },
--       },
--   }
--
-- O servidor do módulo trata em ctx.commands.on("eco give", function(call) ... end).

local ArgTypes = require(script.ArgTypes)

local Commands = {}

Commands.ArgTypes = ArgTypes
-- Lista de opções maior que isto não cabe na linha de uso: mostra só o nome do argumento.
Commands.MAX_LISTED = 8

export type ArgSpec = ArgTypes.ArgSpec

export type Node = {
	description: string,
	-- Emoji mostrado antes da descrição no painel de admin. Os subcomandos herdam.
	icon: string?,
	permission: string?,
	aliases: { string }?,
	args: { ArgSpec }?,
	subcommands: { [string]: Node }?,
	city: boolean?,
	log: boolean?,
	-- Só no servidor: quem pode ver/usar sem permissão (ex.: /help). Padrão false.
	public: boolean?,
	-- Só faz sentido digitado no chat (ex.: /s, /sc): não aparece no painel de admin.
	chatOnly: boolean?,
}

-- missing: o argumento que faltou (quem responde troca {arg} pelo nome dele no idioma).
export type Problem = { key: string, args: { [string]: any }?, missing: ArgSpec? }

export type Parsed = {
	root: string,
	names: { string }, -- caminho, ex.: { "eco", "give" }
	path: string, -- "eco give"
	chain: { Node },
	node: Node,
	args: { [string]: any },
	-- Argumentos de jogador para o servidor resolver: { name, text }.
	players: { { name: string, text: string } },
	city: string?,
}

local NAME_PATTERN = "^[a-z][a-z0-9_]*$"

-- Separa as palavras, respeitando "aspas com espaços". Devolve as palavras e a cidade
-- de [-c cidade], se houver.
function Commands.tokenize(text: string): ({ string }, string?)
	local tokens = {}
	local city: string? = nil
	local index = 1
	local length = #text
	while index <= length do
		local char = string.sub(text, index, index)
		if string.match(char, "%s") then
			index += 1
		elseif char == '"' then
			local closing = string.find(text, '"', index + 1, true)
			local finish = closing or (length + 1)
			table.insert(tokens, string.sub(text, index + 1, finish - 1))
			index = finish + 1
		else
			local finish = string.find(text, "%s", index) or (length + 1)
			table.insert(tokens, string.sub(text, index, finish - 1))
			index = finish
		end
	end
	local cleaned = {}
	local position = 1
	while position <= #tokens do
		local token = tokens[position]
		if string.lower(token) == "-c" and tokens[position + 1] then
			city = string.lower(tokens[position + 1])
			position += 2
		else
			table.insert(cleaned, token)
			position += 1
		end
	end
	return cleaned, city
end

-- O filho de um nó pelo nome ou apelido (sem diferenciar maiúsculas).
function Commands.child(node: Node, word: string): (string?, Node?)
	local lower = string.lower(word)
	for name, sub in node.subcommands or {} do
		if name == lower then
			return name, sub
		end
		for _, alias in sub.aliases or {} do
			if string.lower(alias) == lower then
				return name, sub
			end
		end
	end
	return nil, nil
end

-- A permissão que vale para o último nó do caminho (a mais próxima subindo).
function Commands.permissionOf(chain: { Node }): string?
	for index = #chain, 1, -1 do
		if chain[index].permission then
			return chain[index].permission
		end
	end
	return nil
end

-- Lê o texto digitado ("/eco give Fulano 500"). roots: { [nome]: Node } com os comandos
-- principais. Devolve (Parsed) ou (nil, Problem, caminho até onde deu para ler).
function Commands.parse(roots: { [string]: Node }, text: string): (Parsed?, Problem?, { string }?, { Node }?)
	local body = string.gsub(text, "^%s*/", "")
	local tokens, city = Commands.tokenize(body)
	if #tokens == 0 then
		return nil, { key = "core.cmd.err.unknown", args = { command = "" } }, nil, nil
	end
	local first = string.lower(tokens[1])
	local rootName, root = nil, nil
	for name, node in roots do
		if name == first then
			rootName, root = name, node
			break
		end
		for _, alias in node.aliases or {} do
			if string.lower(alias) == first then
				rootName, root = name, node
			end
		end
	end
	if rootName == nil or root == nil then
		return nil, { key = "core.cmd.err.unknown", args = { command = tokens[1] } }, nil, nil
	end

	local names = { rootName :: string }
	local chain = { root :: Node }
	local node: Node = root
	local args: { [string]: any } = {}
	local players = {}
	local position = 2
	while true do
		for index, spec in node.args or {} do
			local token = tokens[position]
			if token == nil then
				if spec.optional then
					break
				end
				return nil, { key = "core.cmd.err.missing", args = { arg = spec.name }, missing = spec }, names, chain
			end
			-- Uma escolha opcional pode ficar de fora no meio: "/eco give Ana 500 prêmio" pula
			-- [banco|carteira], e a palavra é do argumento seguinte.
			if spec.type == "choice" and spec.optional and (node.args :: any)[index + 1] then
				if ArgTypes.parse(spec, token) == nil then
					continue
				end
			end
			local raw = token
			if spec.type == "text" then
				raw = table.concat(tokens, " ", position)
				position = #tokens + 1
			else
				position += 1
			end
			local value, problem, problemArgs = ArgTypes.parse(spec, raw)
			if problem then
				return nil, { key = problem, args = problemArgs }, names, chain
			end
			args[spec.name] = value
			if spec.type == "player" then
				table.insert(players, { name = spec.name, text = value })
			end
		end
		local word = tokens[position]
		if node.subcommands == nil or word == nil then
			break
		end
		local subName, sub = Commands.child(node, word)
		if subName == nil or sub == nil then
			return nil, { key = "core.cmd.err.sub", args = { value = word } }, names, chain
		end
		table.insert(names, subName)
		table.insert(chain, sub)
		node = sub
		position += 1
	end
	if tokens[position] ~= nil then
		return nil, { key = "core.cmd.err.extra", args = { value = tokens[position] } }, names, chain
	end
	if city and not node.city then
		return nil, { key = "core.cmd.err.noCity" }, names, chain
	end
	return {
		root = rootName :: string,
		names = names,
		path = table.concat(names, " "),
		chain = chain,
		node = node,
		args = args,
		players = players,
		city = city,
	},
		nil,
		names,
		chain
end

-- Linha de uso de um nó: "/eco give <jogador> <valor> [money|wallet]". label(spec)
-- devolve o nome mostrado de cada argumento (já traduzido).
function Commands.usage(names: { string }, node: Node, label: (spec: ArgSpec) -> string): string
	local parts = { "/" .. table.concat(names, " ") }
	for _, spec in node.args or {} do
		local name = if spec.type == "choice" and #(spec.options or {}) <= Commands.MAX_LISTED
			then table.concat(spec.options or {}, "|")
			else label(spec)
		table.insert(parts, if spec.optional then `[{name}]` else `<{name}>`)
	end
	if node.subcommands then
		local subs = {}
		for subName in node.subcommands do
			table.insert(subs, subName)
		end
		table.sort(subs)
		table.insert(parts, `<{table.concat(subs, "|")}>`)
	end
	if node.city then
		table.insert(parts, "[-c cidade]")
	end
	return table.concat(parts, " ")
end

-- Percorre a árvore: fn(names, chain) para cada nó (pai antes dos filhos, em ordem).
function Commands.walk(name: string, root: Node, fn: (names: { string }, chain: { Node }) -> ())
	local function visit(names: { string }, chain: { Node })
		fn(names, chain)
		local node = chain[#chain]
		local subs = {}
		for subName in node.subcommands or {} do
			table.insert(subs, subName)
		end
		table.sort(subs)
		for _, subName in subs do
			local nextNames = table.clone(names)
			table.insert(nextNames, subName)
			local nextChain = table.clone(chain)
			table.insert(nextChain, (node.subcommands :: any)[subName])
			visit(nextNames, nextChain)
		end
	end
	visit({ name }, { root })
end

-- O Roblox entrega o texto digitado no chat com os símbolos do rich text trocados ("&lt;").
-- Devolve o que a pessoa escreveu.
local ENTITIES = { lt = "<", gt = ">", quot = '"', apos = "'", amp = "&" }
function Commands.unescape(text: string): string
	return (string.gsub(text, "&(%a+);", ENTITIES))
end

-- O emoji do comando: o do próprio nó ou o do mais próximo acima dele.
Commands.DEFAULT_ICON = "🔹"
function Commands.iconOf(chain: { Node }): string
	for index = #chain, 1, -1 do
		local icon = chain[index].icon
		if icon then
			return icon
		end
	end
	return Commands.DEFAULT_ICON
end

-- Confere a árvore de um comando. permissions: as declaradas pelo módulo (nil = não
-- confere). Devolve o problema ou nil.
function Commands.validate(name: string, root: any, permissions: { [string]: any }?): string?
	if not string.match(name, NAME_PATTERN) then
		return `/{name}: use letras minúsculas, números e _`
	end
	local problem: string? = nil
	local function check(names: { string }, node: any, inherited: string?)
		if problem then
			return
		end
		local label = "/" .. table.concat(names, " ")
		if type(node) ~= "table" or type(node.description) ~= "string" then
			problem = `{label}: falta description (chave de texto)`
			return
		end
		if node.icon ~= nil and (type(node.icon) ~= "string" or node.icon == "" or #node.icon > 32) then
			problem = `{label}: icon precisa ser um emoji (texto curto)`
			return
		end
		local permission = node.permission or inherited
		if node.permission ~= nil and permissions and permissions[node.permission] == nil then
			problem = `{label} usa {node.permission}, que não foi declarada`
			return
		end
		if permission == nil and not node.public then
			problem = `{label}: sem permissão (ponha permission neste comando ou num acima)`
			return
		end
		local optionalSeen = false
		for index, spec in node.args or {} do
			local argProblem = ArgTypes.validate(spec)
			if argProblem then
				problem = `{label}: {argProblem}`
				return
			end
			if spec.optional then
				optionalSeen = true
			elseif optionalSeen then
				problem = `{label}: {spec.name} é obrigatório depois de um opcional`
				return
			end
			if spec.type == "text" and index ~= #node.args then
				problem = `{label}: argumento text só no fim`
				return
			end
		end
		if node.subcommands and node.args then
			for _, spec in node.args do
				if spec.optional or spec.type == "text" then
					problem = `{label}: com subcomandos, os argumentos não podem ser opcionais nem text`
					return
				end
			end
		end
		for subName, sub in node.subcommands or {} do
			if not string.match(subName, NAME_PATTERN) then
				problem = `{label} {subName}: use letras minúsculas, números e _`
				return
			end
			local nextNames = table.clone(names)
			table.insert(nextNames, subName)
			check(nextNames, sub, permission)
		end
	end
	check({ name }, root, nil)
	return problem
end

return Commands
