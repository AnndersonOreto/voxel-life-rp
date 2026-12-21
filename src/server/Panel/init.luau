--!strict
-- Painel de admin (VOX-15): o servidor monta o que cada membro da staff vê e responde
-- à lista de jogadores e à ficha de um jogador. A tela fica em src/client/Panel.
--
--   Abas: uma por módulo, com os comandos de staff que a pessoa pode rodar. Cada
--   comando vira um formulário com os campos dos argumentos, e o botão roda o mesmo
--   comando do chat (remote Commands.Run). Nada é feito "por fora" dos comandos: a
--   permissão, as respostas e o histórico são os mesmos.
--   Jogadores: quem está neste servidor, a busca de qualquer jogador (online ou
--   offline) e a ficha, com as ações rápidas (comandos que têm um <jogador>).
--   Ficha: nome, ID, onde está, grupos, sinalizações do anti-trapaça e o que cada
--   módulo acrescentar com ctx.panel.profile(fn).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.Core.Logger)
local Net = require(ReplicatedStorage.Shared.Core.Net)
local Types = require(ReplicatedStorage.Shared.Core.Types)

type Logger = Types.Logger

local Panel = {}

Panel.NET = "Panel"
Panel.MODULE = "Painel"
Panel.OPEN = "panel.open"

Panel.NODES = {
	[Panel.OPEN] = { description = "core.node.panelOpen", default = "ajudante" },
}

Panel.REMOTES = {
	-- O que a pessoa vê no painel (nil = não pode abrir).
	Layout = { kind = "function", args = {}, rateLimit = { limit = 5, per = 5 } },
	-- Quem está neste servidor.
	Players = { kind = "function", args = {}, rateLimit = { limit = 10, per = 5 } },
	-- A ficha de um jogador pelo que foi digitado (nome, começo do nome, apelido ou ID).
	Profile = { kind = "function", args = { "string" }, rateLimit = { limit = 10, per = 5 } },
	-- As permissões da pessoa mudaram: o painel pede o Layout de novo.
	Changed = { kind = "event", from = "server" },
} :: { [string]: Types.RemoteSpec }

-- Grupos de jogador comum: comandos só com essas permissões não aparecem no painel.
local PLAYER_GROUPS = { default = true, vip = true }

-- Títulos das abas do núcleo (as dos módulos vêm de "<módulo>.panel.tab").
local CORE_TITLES = {
	Core = "core.panel.tab.core",
	Historico = "core.panel.tab.logs",
	Pontos = "core.panel.tab.markers",
}

-- Textos da tela (vão prontos no idioma de cada um).
local UI_KEYS = {
	"title",
	"players",
	"search",
	"searchHint",
	"online",
	"offline",
	"here",
	"back",
	"run",
	"empty",
	"none",
	"noActions",
	"quickActions",
	"output",
	"required",
	"gap",
	"city",
	"cityHint",
	"open",
	"close",
	"yes",
	"no",
	"loading",
	"optional",
	"hint.duration",
	"hint.number",
	"hint.list",
	"hint.player",
}

export type Target = { userId: number, name: string, player: any? }
export type ProfileLine = { label: string, value: string }
-- Fornece linhas da ficha: (alvo, quem pediu) -> { { label, value } } já traduzidos.
export type ProfileProvider = (target: Target, viewer: any) -> { ProfileLine }?

export type Options = {
	commands: any,
	permissions: any,
	-- Texto de uma chave no idioma do jogador (registry.localizer:format).
	text: (player: any, key: string, args: { [string]: any }?) -> string,
	-- Texto se a chave existir, ou nil (para os títulos das abas).
	resolve: ((player: any, key: string) -> string?)?,
	-- Cidade deste servidor (nil no Lobby).
	city: string?,
	-- registry.anticheat (flagsOf, flagsAsync). Opcional.
	anticheat: any?,
	players: any?,
	log: Logger?,
	-- false: não cria remotes (testes).
	network: boolean?,
}

function Panel.new(options: Options)
	local log = options.log or Logger.new("Panel")
	local playerService = options.players or Players
	local commands = options.commands
	local perms = options.permissions
	local providers: { { module: string, fn: ProfileProvider } } = {}
	local endpoint: any = nil

	local self = {}

	local function text(player: any, key: string, args: { [string]: any }?): string
		return options.text(player, key, args)
	end

	local function isStaff(permission: string): boolean
		local declared = perms.admin and perms.admin.declared()
		local spec = declared and declared[permission]
		-- Sem declaração conhecida (testes) conta como staff; só default e vip ficam de fora.
		return spec == nil or not PLAYER_GROUPS[spec.default or ""]
	end

	local function titleOf(player: any, moduleName: string): string
		local key = CORE_TITLES[moduleName] or `{string.lower(moduleName)}.panel.tab`
		local found = if options.resolve then options.resolve(player, key) else nil
		return found or moduleName
	end

	-- Pode abrir o painel?
	function self.canOpen(player: any): boolean
		return perms.has(player, Panel.OPEN)
	end

	-- O que a pessoa vê: textos da tela e as abas (módulos) com os comandos de cada uma.
	function self.layout(player: any): any
		if not self.canOpen(player) then
			return nil
		end
		local byModule: { [string]: { any } } = {}
		for _, entry in commands.catalog(player, isStaff) do
			local list = byModule[entry.module]
			if list == nil then
				list = {}
				byModule[entry.module] = list
			end
			table.insert(list, entry)
		end
		local tabs = {}
		for moduleName, actions in byModule do
			table.insert(tabs, { module = moduleName, title = titleOf(player, moduleName), actions = actions })
		end
		table.sort(tabs, function(a, b)
			-- O núcleo primeiro; depois em ordem alfabética do título.
			if (a.module == "Core") ~= (b.module == "Core") then
				return a.module == "Core"
			end
			return a.title < b.title
		end)
		local ui = {}
		for _, key in UI_KEYS do
			ui[key] = text(player, `core.panel.{key}`)
		end
		return { ui = ui, tabs = tabs, city = options.city }
	end

	local function topGroup(player: any): string?
		local groups = perms.admin and perms.admin.groupsOf(player)
		return groups and groups[1]
	end

	-- Quem está neste servidor (nome, apelido, ID e o grupo mais alto).
	function self.playersOf(viewer: any): { any }?
		if not self.canOpen(viewer) then
			return nil
		end
		local list = {}
		for _, player in playerService:GetPlayers() do
			table.insert(list, {
				userId = player.UserId,
				name = player.Name,
				displayName = player.DisplayName,
				group = topGroup(player),
			})
		end
		table.sort(list, function(a, b)
			return string.lower(a.name) < string.lower(b.name)
		end)
		return list
	end

	local function groupsText(target: Target): string?
		if target.player and perms.admin then
			return table.concat(perms.admin.groupsOf(target.player), ", ")
		end
		if perms.admin and perms.admin.infoAsync then
			local ok, info = pcall(perms.admin.infoAsync, target.userId)
			if ok and info then
				local names = {}
				for name in info.groups do
					table.insert(names, name)
				end
				table.sort(names)
				return if #names > 0 then table.concat(names, ", ") else "default"
			end
		end
		return nil
	end

	local function flagsText(viewer: any, target: Target): string?
		local anticheat = options.anticheat
		if anticheat == nil then
			return nil
		end
		local ok, entries = pcall(function()
			return if target.player then anticheat.flagsOf(target.player) else anticheat.flagsAsync(target.userId)
		end)
		if not ok or entries == nil then
			return nil
		end
		local total = 0
		for _, entry in entries do
			total += entry.count or 1
		end
		return text(viewer, "core.panel.profile.flagsValue", { count = total, kinds = #entries })
	end

	-- A ficha de um jogador. Devolve (ficha, nil) ou (nil, chave do erro, variáveis).
	function self.profileAsync(viewer: any, query: string): (any?, string?, { [string]: any }?)
		if not self.canOpen(viewer) then
			return nil, "core.cmd.err.noPermission", nil
		end
		local target, problem, problemArgs = commands.resolveAsync(query)
		if target == nil then
			return nil, problem, problemArgs
		end
		local typed = target :: Target
		local here = typed.player ~= nil and typed.player.Parent ~= nil
		local lines: { ProfileLine } = {}
		local function add(key: string, value: string?)
			if value ~= nil and value ~= "" then
				table.insert(lines, { label = text(viewer, `core.panel.profile.{key}`), value = value })
			end
		end
		add("userId", tostring(typed.userId))
		if here then
			add("displayName", typed.player.DisplayName)
			add("where", options.city or text(viewer, "core.panel.profile.lobby"))
		else
			add("where", text(viewer, "core.panel.profile.notHere"))
		end
		add("groups", groupsText(typed))
		add("flags", flagsText(viewer, typed))
		for _, provider in providers do
			local ok, result = pcall(provider.fn, typed, viewer)
			if not ok then
				log:error("ficha de %s: %s falhou: %s", typed.name, provider.module, tostring(result))
			elseif type(result) == "table" then
				for _, line in result do
					if type(line) == "table" and line.label and line.value ~= nil then
						table.insert(lines, { label = tostring(line.label), value = tostring(line.value) })
					end
				end
			end
		end
		return { userId = typed.userId, name = typed.name, online = here, lines = lines }, nil, nil
	end

	-- O que vai em ctx.panel de cada módulo (servidor).
	function self.forModule(moduleName: string)
		local api = {}
		-- Acrescenta linhas à ficha do jogador (no painel e no /whois). fn(alvo, quem pediu)
		-- devolve { { label = "Saldo", value = "$1.500" } } já no idioma de quem pediu.
		function api.profile(fn: ProfileProvider)
			table.insert(providers, { module = moduleName, fn = fn })
		end
		-- A ficha inteira de um jogador (a mesma do painel), para o /whois e afins.
		function api.profileAsync(viewer: any, query: string): (any?, string?, { [string]: any }?)
			return self.profileAsync(viewer, query)
		end
		return table.freeze(api)
	end

	-- Cria os remotes. Chame depois de todos os módulos registrarem os comandos.
	function self.start()
		if options.network == false then
			return
		end
		endpoint = Net.server(Panel.NET, Panel.REMOTES, log)
		endpoint:handle("Layout", function(player: Player): any
			return self.layout(player)
		end)
		endpoint:handle("Players", function(player: Player): any
			return self.playersOf(player)
		end)
		endpoint:handle("Profile", function(player: Player, query: string): any
			local profile, problem, args = self.profileAsync(player, string.sub(query, 1, 50))
			if profile then
				return profile
			end
			return { error = text(player, problem or "core.cmd.err.failed", args) }
		end)
		if perms.changed then
			perms.changed:Connect(function(player: any)
				if typeof(player) == "Instance" and player.Parent then
					endpoint:fire("Changed", player)
				end
			end)
		end
	end

	-- Registra a permissão de abrir o painel. Chame antes de commands.start().
	function self.install()
		perms.forModule(Panel.MODULE, Panel.NODES)
	end

	return self
end

return Panel
