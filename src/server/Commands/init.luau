--!strict
-- Motor de comandos "/" (VOX-12): recebe o que o jogador digitou no chat (ou o que o
-- painel de admin mandou), confere a permissão, resolve <jogador> online ou offline e
-- chama o módulo dono do comando.
--
--   Chat: cada comando principal vira um TextChatCommand (o chat do Roblox já sugere os
--   nomes enquanto digita, no PC e no celular). Cada jogador só vê nas sugestões os
--   comandos que pode usar.
--   Painel e dicas de sintaxe: remotes Run (roda um texto) e Suggest (o que cabe agora).
--
-- O módulo declara a árvore em Commands no manifesto (src/shared/Core/Commands) e trata
-- cada comando no servidor: ctx.commands.on("eco give", function(call) ... end).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Commands = require(ReplicatedStorage.Shared.Core.Commands)
local Logger = require(ReplicatedStorage.Shared.Core.Logger)
local Net = require(ReplicatedStorage.Shared.Core.Net)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local PlayerResolver = require(script.PlayerResolver)

type Node = Commands.Node
type Logger = Types.Logger

local CommandService = {}

CommandService.NET = "Commands"
CommandService.FOLDER = "VoxelCommands"

CommandService.REMOTES = {
	-- Resposta de um comando para quem rodou: (texto, tipo "info" | "ok" | "error" | "warn").
	Reply = { kind = "event", from = "server", args = { "string", "string" } },
	-- Os comandos principais que o jogador pode usar mudaram.
	UsableChanged = { kind = "event", from = "server" },
	-- O painel de admin roda um comando pelo mesmo caminho do chat.
	Run = { kind = "function", args = { "string" }, rateLimit = { limit = 5, per = 5 } },
	-- Dica de sintaxe para o que já foi digitado.
	Suggest = { kind = "function", args = { "string" }, rateLimit = { limit = 20, per = 5 } },
	-- Os comandos principais que o jogador pode usar.
	GetUsable = { kind = "function", args = {}, rateLimit = { limit = 5, per = 5 } },
} :: { [string]: Types.RemoteSpec }

export type Call = {
	player: any,
	path: string,
	args: { [string]: any },
	-- Cidade de [-c cidade], ou a deste servidor.
	city: string?,
	-- Respostas para quem rodou (chave de texto e variáveis).
	reply: (key: string, args: { [string]: any }?) -> (),
	ok: (key: string, args: { [string]: any }?) -> (),
	fail: (key: string, args: { [string]: any }?) -> (),
	-- Texto já pronto (listas, valores), sem tradução.
	raw: (text: string, kind: string?) -> (),
	-- Texto no idioma de quem rodou.
	text: (key: string, args: { [string]: any }?) -> string,
}

-- Um comando que o jogador pode rodar, com os campos do formulário (painel de admin).
export type CatalogEntry = {
	module: string,
	path: string, -- "eco give"
	icon: string, -- emoji do comando (do nó ou herdado)
	description: string, -- já no idioma do jogador
	usage: string,
	args: { { [string]: any } }, -- name, type, label (traduzido), optional, options, of, min, max
	-- A ordem das palavras e dos argumentos: { word = "perm" }, { word = "user" }, { arg = 1 }, ...
	steps: { { word: string?, arg: number? } },
	city: boolean, -- aceita [-c cidade]
	log: boolean,
}

export type Options = {
	permissions: any,
	log: Logger?,
	players: any?,
	resolver: any?,
	-- Cidade deste servidor (para call.city quando não vem -c).
	city: string?,
	-- false: não cria remotes nem TextChatCommands (testes).
	network: boolean?,
}

type Root = { module: string, node: Node }

function CommandService.new(options: Options)
	local log = options.log or Logger.new("Commands")
	local playerService = options.players or Players
	local resolver = options.resolver or PlayerResolver.new({ players = playerService })
	local perms = options.permissions

	local self = {
		log = log,
		-- Acha um jogador pelo que foi digitado (nome, começo do nome, apelido ou ID, online ou offline).
		resolveAsync = resolver.resolveAsync,
		roots = {} :: { [string]: Root },
		handlers = {} :: { [string]: (call: Call) -> () },
		-- (player, path, args, city, result) depois que um comando com log = true roda
		-- (histórico da staff). result: "ok", "error" (o comando recusou) ou "crash".
		executed = Signal.new(),
		-- (player, text, kind) cada resposta (os testes leem por aqui).
		replied = Signal.new(),
		text = function(_player: any, key: string, args: { [string]: any }?): string
			if args == nil then
				return key
			end
			local parts = {}
			for name, value in args do
				table.insert(parts, `{name}={tostring(value)}`)
			end
			table.sort(parts)
			return `{key} {table.concat(parts, " ")}`
		end,
	}

	local endpoint: any = nil

	local function nodes(): { [string]: Node }
		local list = {}
		for name, root in self.roots do
			list[name] = root.node
		end
		return list
	end

	local function send(player: any, text: string, kind: string)
		self.replied:Fire(player, text, kind)
		if endpoint and typeof(player) == "Instance" then
			endpoint:fire("Reply", player, text, kind)
		end
	end

	local function textFor(player: any, key: string, args: { [string]: any }?): string
		return self.text(player, key, args)
	end

	local function canUse(player: any, chain: { Node }): boolean
		local node = chain[#chain]
		if node.public then
			return true
		end
		local permission = Commands.permissionOf(chain)
		return permission ~= nil and perms.has(player, permission)
	end

	-- O jogador pode usar algum comando dentro do último nó deste caminho?
	local function canUseSomething(player: any, path: { Node }): boolean
		local prefix = table.clone(path)
		local top = table.remove(prefix) :: Node
		local found = false
		Commands.walk("x", top, function(_names, chain)
			if found then
				return
			end
			local full = table.clone(prefix)
			table.move(chain, 1, #chain, #full + 1, full)
			if canUse(player, full) then
				found = true
			end
		end)
		return found
	end

	local function label(player: any): (spec: Commands.ArgSpec) -> string
		return function(spec: Commands.ArgSpec): string
			return textFor(player, spec.label or `core.cmd.type.{spec.type}`)
		end
	end

	local function usageOf(player: any, names: { string }, node: Node): string
		return Commands.usage(names, node, label(player))
	end

	-- Registra os comandos de um módulo. Erro se a árvore estiver errada ou o nome já existir.
	function self.register(moduleName: string, commands: { [string]: any }?, declared: { [string]: any }?)
		for name, root in commands or {} do
			local problem = Commands.validate(name, root, declared)
			if problem then
				error(`{moduleName}: {problem}`, 0)
			end
			local existing = self.roots[name]
			if existing then
				error(`{moduleName}: /{name} já é de {existing.module}`, 0)
			end
			self.roots[name] = { module = moduleName, node = root }
		end
	end

	-- Liga o código de um comando. path: "eco give".
	function self.on(moduleName: string, path: string, fn: (call: Call) -> ())
		local names = string.split(path, " ")
		local root = self.roots[names[1]]
		if root == nil or root.module ~= moduleName then
			error(`{moduleName}: /{names[1]} não é um comando deste módulo`, 3)
		end
		local node: Node = root.node
		for index = 2, #names do
			local _, sub = Commands.child(node, names[index])
			if sub == nil then
				error(`{moduleName}: /{path} não existe no manifesto`, 3)
			end
			node = sub
		end
		self.handlers[path] = fn
	end

	-- O que vai em ctx.commands de cada módulo.
	function self.forModule(moduleName: string, commands: { [string]: any }?, declared: { [string]: any }?)
		self.register(moduleName, commands, declared)
		local api = {}
		function api.on(path: string, fn: (call: Call) -> ())
			self.on(moduleName, path, fn)
		end
		-- Aviso no chat de todos neste servidor com a permissão (ex.: denúncia nova à staff).
		function api.notify(permission: string, key: string, args: { [string]: any }?)
			self.notify(permission, key, args)
		end
		-- O jogador de um nome ou ID digitado numa tela, como no <jogador> dos comandos.
		api.resolveAsync = resolver.resolveAsync
		return table.freeze(api)
	end

	local function makeCall(player: any, parsed: Commands.Parsed, state: { failed: boolean }?): Call
		local function reply(kind: string)
			return function(key: string, args: { [string]: any }?)
				if kind == "error" and state then
					state.failed = true
				end
				send(player, textFor(player, key, args), kind)
			end
		end
		return {
			player = player,
			path = parsed.path,
			args = parsed.args,
			city = parsed.city or options.city,
			reply = reply("info"),
			ok = reply("ok"),
			fail = reply("error"),
			raw = function(text: string, kind: string?)
				send(player, text, kind or "info")
			end,
			text = function(key: string, args: { [string]: any }?): string
				return textFor(player, key, args)
			end,
		}
	end

	-- Roda um comando digitado. Devolve se rodou.
	function self.runAsync(player: any, text: string): boolean
		local parsed, problem, names, chain = Commands.parse(nodes(), text)
		if parsed == nil then
			local reported = problem :: Commands.Problem
			-- Sem permissão para o que foi lido até ali: não mostra detalhes do comando.
			if chain and not canUseSomething(player, { chain[1] }) then
				send(player, textFor(player, "core.cmd.err.unknown", { command = (names :: { string })[1] }), "error")
				return false
			end
			local reasons = if reported.missing then { arg = label(player)(reported.missing) } else reported.args
			send(player, textFor(player, reported.key, reasons), "error")
			if names and chain then
				send(
					player,
					textFor(player, "core.cmd.usage", { usage = usageOf(player, names, chain[#chain]) }),
					"info"
				)
			end
			return false
		end
		if not canUse(player, parsed.chain) then
			if canUseSomething(player, { parsed.chain[1] }) then
				send(player, textFor(player, "core.cmd.err.noPermission"), "error")
			else
				send(player, textFor(player, "core.cmd.err.unknown", { command = parsed.root }), "error")
			end
			return false
		end
		local handler = self.handlers[parsed.path]
		if handler == nil then
			if parsed.node.subcommands then
				send(
					player,
					textFor(player, "core.cmd.usage", { usage = usageOf(player, parsed.names, parsed.node) }),
					"info"
				)
			else
				send(player, textFor(player, "core.cmd.err.notReady"), "error")
			end
			return false
		end
		for _, pending in parsed.players do
			local target, targetProblem, targetArgs = resolver.resolveAsync(pending.text)
			if target == nil then
				send(player, textFor(player, targetProblem :: string, targetArgs), "error")
				return false
			end
			parsed.args[pending.name] = target
		end
		if parsed.node.log then
			log:info("%s (%d) rodou /%s", tostring(player.Name), player.UserId, string.gsub(text, "^%s*/", ""))
		end
		local state = { failed = false }
		local ok, failure = pcall(handler, makeCall(player, parsed, state))
		if not ok then
			log:error("/%s de %s falhou: %s", parsed.path, tostring(player.Name), tostring(failure))
			send(player, textFor(player, "core.cmd.err.failed"), "error")
		end
		if parsed.node.log then
			local result = if not ok then "crash" elseif state.failed then "error" else "ok"
			self.executed:Fire(player, parsed.path, parsed.args, parsed.city or options.city, result)
		end
		return ok
	end

	-- Aviso no chat para todos online com a permissão (ex.: alertas do anti-trapaça).
	function self.notify(permission: string, key: string, args: { [string]: any }?)
		for _, player in playerService:GetPlayers() do
			if perms.has(player, permission) then
				send(player, textFor(player, key, args), "warn")
			end
		end
	end

	-- Comandos principais que o jogador pode usar (para as sugestões do chat).
	function self.usable(player: any): { string }
		local list = {}
		for name, root in self.roots do
			if canUseSomething(player, { root.node }) then
				table.insert(list, name)
			end
		end
		table.sort(list)
		return list
	end

	-- Linhas da ajuda. topic: nil (todos os comandos), um comando ou um módulo.
	function self.help(player: any, topic: string?): { string }
		local lines = {}
		if topic == nil then
			for _, name in self.usable(player) do
				local root = self.roots[name].node
				table.insert(
					lines,
					textFor(player, "core.cmd.help.line", {
						usage = "/" .. name,
						description = textFor(player, root.description),
					})
				)
			end
			return lines
		end
		local lower = string.lower(topic)
		local selected = {}
		for name, root in self.roots do
			local matches = name == lower or string.lower(root.module) == lower
			for _, alias in root.node.aliases or {} do
				matches = matches or string.lower(alias) == lower
			end
			if matches then
				table.insert(selected, name)
			end
		end
		table.sort(selected)
		for _, name in selected do
			Commands.walk(name, self.roots[name].node, function(names, chain)
				local node = chain[#chain]
				local runnable = node.subcommands == nil or self.handlers[table.concat(names, " ")] ~= nil
				if runnable and canUse(player, chain) then
					table.insert(
						lines,
						textFor(player, "core.cmd.help.line", {
							usage = usageOf(player, names, node),
							description = textFor(player, node.description),
						})
					)
				end
			end)
		end
		return lines
	end

	-- Comandos que o jogador pode rodar, um por caminho (para o painel de admin montar os
	-- formulários). isStaff(permissão) diz se a permissão é de staff; comandos públicos e
	-- de jogador comum ficam de fora quando ele é informado.
	function self.catalog(player: any, isStaff: ((permission: string) -> boolean)?): { CatalogEntry }
		local list: { CatalogEntry } = {}
		local fullLabel = label(player)
		for name, root in self.roots do
			Commands.walk(name, root.node, function(names, chain)
				local node = chain[#chain]
				local path = table.concat(names, " ")
				if self.handlers[path] == nil or node.public or node.chatOnly or not canUse(player, chain) then
					return
				end
				local permission = Commands.permissionOf(chain)
				if isStaff and (permission == nil or not isStaff(permission)) then
					return
				end
				-- Os argumentos podem estar no meio do caminho: /perm user <jogador> info.
				local args = {}
				local steps = {}
				local usage = {}
				for depth, step in chain do
					table.insert(steps, { word = names[depth] })
					table.insert(usage, if depth == 1 then "/" .. names[depth] else names[depth])
					for _, spec in step.args or {} do
						local shown = if spec.type == "choice" and #(spec.options or {}) <= Commands.MAX_LISTED
							then table.concat(spec.options or {}, "|")
							else fullLabel(spec)
						table.insert(args, {
							name = spec.name,
							type = spec.type,
							label = fullLabel(spec),
							optional = spec.optional == true,
							options = spec.options,
							of = spec.of,
							min = spec.min,
							max = spec.max,
						})
						table.insert(steps, { arg = #args })
						table.insert(usage, if spec.optional then `[{shown}]` else `<{shown}>`)
					end
				end
				if node.city then
					table.insert(usage, "[-c cidade]")
				end
				table.insert(list, {
					module = root.module,
					path = path,
					icon = Commands.iconOf(chain),
					description = textFor(player, node.description),
					usage = table.concat(usage, " "),
					args = args,
					steps = steps,
					city = node.city == true,
					log = node.log == true,
				})
			end)
		end
		table.sort(list, function(a, b)
			return a.path < b.path
		end)
		return list
	end

	-- Dica de sintaxe para um texto incompleto: as opções que cabem agora, o que cada uma faz
	-- (notes, na mesma ordem) e, com o comando já escolhido, a sintaxe e a descrição dele.
	function self.suggest(
		player: any,
		text: string
	): { usage: string?, note: string?, options: { string }, notes: { string } }
		local body = string.gsub(text, "^%s*/", "")
		local tokens = Commands.tokenize(body)
		local endsWithSpace = string.match(text, "%s$") ~= nil
		local choices = {}
		local function notes(describe: (choice: string) -> string): { string }
			local list = {}
			for _, choice in choices do
				table.insert(list, textFor(player, describe(choice)))
			end
			return list
		end
		if #tokens == 0 or (#tokens == 1 and not endsWithSpace) then
			local typed = string.lower(tokens[1] or "")
			for _, name in self.usable(player) do
				if string.sub(name, 1, #typed) == typed then
					table.insert(choices, "/" .. name)
				end
			end
			return {
				usage = nil,
				options = choices,
				notes = notes(function(choice: string): string
					return self.roots[string.sub(choice, 2)].node.description
				end),
			}
		end
		local typedRoot = string.lower(tokens[1])
		local rootName = typedRoot
		if self.roots[typedRoot] == nil then
			for name, candidate in self.roots do
				if table.find(candidate.node.aliases or {}, typedRoot) then
					rootName = name
				end
			end
		end
		local root = self.roots[rootName]
		if root == nil or not canUseSomething(player, { root.node }) then
			return { usage = nil, options = choices, notes = {} }
		end
		local names = { typedRoot }
		local chain = { root.node }
		local node = root.node
		local position = 2
		while true do
			position += #(node.args or {})
			local word = tokens[position]
			if node.subcommands == nil or word == nil or (position == #tokens and not endsWithSpace) then
				break
			end
			local subName, sub = Commands.child(node, word)
			if subName == nil or sub == nil then
				break
			end
			table.insert(names, subName)
			table.insert(chain, sub)
			node = sub
			position += 1
		end
		if node.subcommands then
			local typed = if endsWithSpace then "" else string.lower(tokens[#tokens])
			for subName, sub in node.subcommands do
				local subChain = table.clone(chain)
				table.insert(subChain, sub)
				if string.sub(subName, 1, #typed) == typed and canUseSomething(player, subChain) then
					table.insert(choices, subName)
				end
			end
			table.sort(choices)
		end
		return {
			usage = usageOf(player, names, node),
			note = textFor(player, node.description),
			options = choices,
			notes = notes(function(choice: string): string
				return (node.subcommands :: any)[choice].description
			end),
		}
	end

	local function pushUsable(player: any)
		if endpoint and typeof(player) == "Instance" and player.Parent then
			endpoint:fire("UsableChanged", player)
		end
	end

	-- Cria os TextChatCommands e os remotes. Chame depois de todos os módulos registrarem.
	function self.start()
		if options.network == false then
			return
		end
		endpoint = Net.server(CommandService.NET, CommandService.REMOTES, log)
		endpoint:handle("Run", function(player: Player, text: string): boolean
			return self.runAsync(player, text)
		end)
		endpoint:handle("Suggest", function(player: Player, text: string): any
			return self.suggest(player, text)
		end)
		endpoint:handle("GetUsable", function(player: Player): { string }
			return self.usable(player)
		end)
		if perms.changed then
			perms.changed:Connect(pushUsable)
		end

		local folder = Instance.new("Folder")
		folder.Name = CommandService.FOLDER
		for name, root in self.roots do
			local aliases = { name }
			for _, alias in root.node.aliases or {} do
				table.insert(aliases, string.lower(alias))
			end
			-- Até dois apelidos por TextChatCommand: os outros vão em comandos escondidos.
			local index = 1
			while index <= #aliases do
				local command = Instance.new("TextChatCommand")
				command.Name = if index == 1 then name else `{name}_{index}`
				command.PrimaryAlias = "/" .. aliases[index]
				command.SecondaryAlias = if aliases[index + 1] then "/" .. aliases[index + 1] else ""
				command.AutocompleteVisible = index == 1
				command:SetAttribute("Root", name)
				command.Triggered:Connect(function(source: TextSource, text: string)
					local player = playerService:GetPlayerByUserId(source.UserId)
					if player then
						self.runAsync(player, Commands.unescape(text))
					end
				end)
				command.Parent = folder
				index += 2
			end
		end
		folder.Parent = TextChatService
	end

	return self
end

return CommandService
