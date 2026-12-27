--!strict
-- Carregador de módulos no estilo plugin.
--
-- 1. Lê o manifesto de cada módulo (ReplicatedStorage.Modules.<Nome>).
-- 2. Decide quem está ligado (manifesto + ModuleSwitches; no cliente, só o que o servidor carregou).
-- 3. Ordena pelas dependências e acusa ciclos e dependências ausentes.
-- 4. Chama init de cada módulo, na ordem. Um erro marca só aquele módulo como "failed",
--    e quem depende dele não carrega.
-- 5. Chama start de cada módulo, cada um na sua thread (start pode esperar).
--
-- O servidor publica a situação de cada módulo em ReplicatedStorage.CoreState (atributos),
-- e o cliente espera essa lista para carregar só o que o servidor carregou.
--
-- Configuração: cada módulo recebe ctx.config (padrões do manifesto + ajustes ao vivo).
-- No servidor, os ajustes vêm do configSource (LiveConfig); quando mudam, ctx.config é
-- atualizado no lugar e ctx.configChanged dispara. Os valores públicos vão para o cliente
-- num StringValue Config_<Nome> dentro do CoreState (atributos de texto aceitam só 50
-- caracteres, pouco para listas).
--
-- Textos: lidos dos arquivos de idioma (ReplicatedStorage.Shared.Lang, vindo de
-- src/shared/Lang), iguais no servidor e no cliente.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConfigLayer = require(script.Parent.ConfigLayer)
local DependencyGraph = require(script.Parent.DependencyGraph)
local Localization = require(script.Parent.Localization)
local Logger = require(script.Parent.Logger)
local Net = require(script.Parent.Net)
local Simulation = require(script.Parent.Simulation)
local Text = require(script.Parent.Text)
local Types = require(script.Parent.Types)

type Manifest = Types.Manifest
type Runtime = Types.Runtime
type Context = Types.Context
type Side = Types.Side
type Status = Types.Status

local STATE_NAME = "CoreState"
local CONFIG_PREFIX = "Config_"
local CLIENT_WAIT_SECONDS = 60

export type Options = {
	side: Side,
	-- Pasta com os manifestos (ReplicatedStorage.Modules).
	manifests: Instance,
	-- Pasta com os runtimes deste lado (ServerScriptService.Modules ou PlayerScripts.Modules).
	runtimes: Instance?,
	-- Nome -> ligado/desligado. Vence o "enabled" do manifesto.
	switches: { [string]: boolean }?,
	-- Lugar deste servidor. Módulos que não rodam aqui (manifesto Places) ficam desligados.
	place: Types.Place?,
	-- Servidor: a cidade deste servidor (ctx.city).
	city: Types.CityInfo?,
	-- Servidor: publica a situação dos módulos para o cliente (padrão: sim). Os testes desligam.
	publishState: boolean?,
	-- Servidor: de onde vêm os ajustes ao vivo da configuração (LiveConfig). Sem ele, só padrões.
	configSource: Types.ConfigSource?,
	-- Pasta com os arquivos de idioma (padrão: ReplicatedStorage.Shared.Lang).
	texts: Instance?,
	-- Servidor: o serviço de dados (src/server/Data). Sem ele, ctx.data fica nil.
	data: Types.DataProvider?,
	-- Servidor: o serviço de permissões (src/server/Permissions). Sem ele, ctx.perms fica nil.
	permissions: Types.PermissionProvider?,
	-- Servidor: o anti-trapaça (src/server/AntiCheat). Sem ele, ctx.guard fica nil.
	guard: Types.GuardProvider?,
	-- Servidor: o histórico (src/server/Audit). Sem ele, ctx.audit fica nil.
	audit: Types.AuditProvider?,
	-- Servidor: o painel de admin (src/server/Panel). Sem ele, ctx.panel fica nil.
	panel: Types.PanelProvider?,
	-- Servidor: o chat (src/server/Chat). Sem ele, ctx.chat fica nil.
	chat: Types.ChatProvider?,
	-- Servidor: o motor de comandos (src/server/Commands). Sem ele, ctx.commands fica nil.
	-- Cliente: a dica de sintaxe (src/shared/Core/Commands/Client).
	commands: any?,
	-- Servidor: os pontos do mapa (src/server/Markers). Sem ele, ctx.markers fica nil.
	markers: any?,
	-- Servidor: os pontos de interação (src/server/Interaction). Precisa de markers. Sem ele,
	-- ctx.interact fica nil. Cliente: o botão de interação (src/client/Interaction).
	interact: any?,
	-- A HUD: no servidor, os avisos (src/server/Hud); no cliente, os encaixes e os avisos
	-- (src/client/Hud). Sem ela, ctx.hud fica nil.
	hud: any?,
	-- O celular: no servidor, as notificações (Core.Notices); no cliente, os apps (Core.Phone). Sem
	-- ele, ctx.phone fica nil.
	phone: any?,
	-- Servidor: as compras com Robux (src/server/Purchases). Sem ela, ctx.purchases fica nil.
	purchases: any?,
	-- Chamado depois do init de todos e antes do start (ex.: ler os pontos do mapa).
	beforeStart: (() -> ())?,
}

-- Controle da configuração ao vivo (usado pelos comandos /config e /reload config).
export type ConfigControl = {
	-- Valores atuais de um módulo carregado (cópia), ou nil.
	get: (moduleName: string) -> { [string]: any }?,
	-- Ajuste só neste servidor, até reiniciar. Devolve false e o motivo se for recusado.
	set: (moduleName: string, key: string, value: any) -> (boolean, string?),
	-- Remove ajustes locais (de uma chave ou do módulo).
	clear: (moduleName: string, key: string?) -> (boolean, string?),
	-- Busca de novo os valores publicados no Roblox.
	reload: () -> (boolean, string?),
}

export type Registry = {
	status: { [string]: Status },
	reasons: { [string]: string },
	order: { string },
	modules: { [string]: Runtime },
	getModule: (name: string) -> Runtime?,
	config: ConfigControl,
	-- Textos de todos os módulos.
	localizer: Localization.Localizer,
	-- Servidor: troca de idioma e comandos /lang (nil nos testes, sem publishState).
	lang: Localization.LanguageControl?,
	-- Cliente: pedir a troca de idioma ao servidor.
	clientLang: Localization.ClientLanguage?,
	-- Servidor: ferramentas de dados da staff (comandos /data). O ponto de entrada preenche.
	data: any?,
	-- Servidor: permissões e grupos (comandos /perm e /perms). O ponto de entrada preenche.
	perms: any?,
	-- Servidor: sinalizações do anti-trapaça (comandos /ac). O ponto de entrada preenche.
	anticheat: any?,
	-- Servidor: o motor de comandos (help, usable, runAsync). O ponto de entrada preenche.
	commands: any?,
}

local STATUS_LABEL: { [Status]: string } = {
	loaded = "carregado",
	disabled = "desligado",
	invalid = "inválido",
	missingDependency = "falta dependência",
	dependencyUnavailable = "dependência indisponível",
	cycle = "ciclo de dependências",
	failed = "falhou",
}

local log = Logger.new("Core")

-- Confere o formato do manifesto. Devolve uma mensagem de erro ou nil.
local function validateManifest(instanceName: string, value: any): string?
	if type(value) ~= "table" then
		return "o manifesto (Shared/init.luau) precisa devolver uma tabela"
	end
	if value.name ~= instanceName then
		return `o nome no manifesto ("{tostring(value.name)}") é diferente da pasta ("{instanceName}")`
	end
	if value.dependencies ~= nil then
		if type(value.dependencies) ~= "table" then
			return "dependencies precisa ser uma lista de nomes"
		end
		for _, dependency in value.dependencies do
			if type(dependency) ~= "string" then
				return "dependencies precisa ser uma lista de nomes"
			end
			if dependency == instanceName then
				return "o módulo não pode depender de si mesmo"
			end
		end
	end
	if value.Places ~= nil then
		if type(value.Places) ~= "table" or #value.Places == 0 then
			return 'Places precisa ser uma lista com "lobby" e/ou "city"'
		end
		for _, place in value.Places do
			if place ~= "lobby" and place ~= "city" then
				return `Places tem um lugar desconhecido: {tostring(place)} (use "lobby" ou "city")`
			end
		end
	end
	if value.Locale ~= nil then
		return "Locale saiu do manifesto: os textos ficam em src/shared/Lang"
	end
	for _, field in { "Config", "ConfigRules", "Permissions", "Commands", "DataSchema", "Remotes", "Markers" } do
		if value[field] ~= nil and type(value[field]) ~= "table" then
			return `{field} precisa ser uma tabela`
		end
	end
	return ConfigLayer.validateRules(value.Config, value.ConfigRules)
end

local function describe(value: any): string
	if type(value) == "string" then
		return `"{value}"`
	elseif type(value) == "table" then
		local ok, encoded = pcall(HttpService.JSONEncode, HttpService, value)
		return if ok then encoded else "{...}"
	end
	return tostring(value)
end

-- No cliente: espera o servidor publicar a situação dos módulos.
local function waitForServerState(): Instance
	local state = ReplicatedStorage:WaitForChild(STATE_NAME, CLIENT_WAIT_SECONDS)
	assert(state, "Loader: o servidor não publicou o CoreState a tempo")
	if state:GetAttribute("Ready") ~= true then
		state:GetAttributeChangedSignal("Ready"):Wait()
	end
	return state
end

local function getStateFolder(): Instance
	local state = ReplicatedStorage:FindFirstChild(STATE_NAME)
	if state == nil then
		local folder = Instance.new("Folder")
		folder.Name = STATE_NAME
		folder.Parent = ReplicatedStorage
		state = folder
	end
	return state :: Instance
end

local function publishServerState(registry: Registry, place: Types.Place?)
	local state = getStateFolder()
	for name, status in registry.status do
		state:SetAttribute(name, status)
	end
	-- O cliente lê o lugar daqui (ctx.place).
	state:SetAttribute("Place", place)
	state:SetAttribute("Ready", true)
end

local Loader = {}

function Loader.run(options: Options): Registry
	local side = options.side
	local switches = options.switches or {}

	local status: { [string]: Status } = {}
	local reasons: { [string]: string } = {}
	local manifests: { [string]: Manifest } = {}
	local manifestScripts: { [string]: Instance } = {}
	local modules: { [string]: Runtime } = {}

	local serverState = if side == "Client" then waitForServerState() else nil

	-- 1. Manifestos
	for _, child in options.manifests:GetChildren() do
		if child:IsA("ModuleScript") then
			local ok, result = pcall(require, child)
			local problem = if ok then validateManifest(child.Name, result) else `erro no require: {result}`
			if problem then
				status[child.Name] = "invalid"
				reasons[child.Name] = problem
			else
				manifests[child.Name] = result :: Manifest
				manifestScripts[child.Name] = child
			end
		end
	end

	-- Textos dos arquivos de idioma (todos os módulos num catálogo só).
	local shared = ReplicatedStorage:FindFirstChild("Shared")
	local textFolder = options.texts or (shared and shared:FindFirstChild("Lang"))
	local catalog, textProblems = Text.load(textFolder)
	local localizer = Localization.new(catalog, { log = log:child("Lang"), problems = textProblems })
	local textFunctions = Localization.contextFunctions(localizer)

	-- Runtime sem manifesto é um erro de estrutura.
	local runtimeScripts: { [string]: ModuleScript } = {}
	if options.runtimes then
		for _, child in options.runtimes:GetChildren() do
			if child:IsA("ModuleScript") then
				runtimeScripts[child.Name] = child
				if manifests[child.Name] == nil and status[child.Name] == nil then
					status[child.Name] = "invalid"
					reasons[child.Name] = "falta o manifesto em Shared/init.luau"
				end
			end
		end
	end

	-- 2. Quem está ligado
	local nodes: { [string]: DependencyGraph.Node } = {}
	for name, manifest in manifests do
		local enabled = manifest.enabled ~= false
		if switches[name] ~= nil then
			enabled = switches[name]
		end
		if options.place and not table.find(manifest.Places or { "city" }, options.place) then
			enabled = false
			reasons[name] = if options.place == "lobby" then "não roda no Lobby" else "só roda no Lobby"
		end
		if serverState and serverState:GetAttribute(name) ~= "loaded" then
			enabled = false
			reasons[name] = "não carregou no servidor"
		end
		nodes[name] = { dependencies = manifest.dependencies or {}, enabled = enabled }
	end

	-- 3. Ordem
	local resolution = DependencyGraph.resolve(nodes)
	for name, graphStatus in resolution.status do
		if graphStatus ~= "ready" then
			status[name] = graphStatus :: Status
			reasons[name] = resolution.reasons[name] or reasons[name]
		end
	end

	local registry: Registry
	local contexts: { [string]: Context } = {}
	local liveConfigs: { [string]: ConfigLayer.LiveConfig } = {}
	local configSource = if side == "Server" then options.configSource else nil

	-- Ajustes atuais de um módulo: no servidor, do configSource; no cliente, do CoreState.
	local function readOverrides(name: string): any
		if side == "Server" then
			return if configSource then configSource.read(name) else nil
		end
		local holder = serverState and serverState:FindFirstChild(CONFIG_PREFIX .. name)
		local encoded = if holder and holder:IsA("StringValue") then holder.Value else nil
		if encoded == nil or encoded == "" then
			return nil
		end
		local ok, decoded = pcall(HttpService.JSONDecode, HttpService, encoded)
		return if ok then decoded else nil
	end

	-- Aplica os ajustes de um módulo e conta no console o que mudou.
	local function applyConfig(name: string, mode: ConfigLayer.ApplyMode)
		local live = liveConfigs[name]
		local before = ConfigLayer.deepCopy(live.values)
		local result = live:apply(readOverrides(name), mode)
		for _, problem in result.problems do
			log:warn("%s: configuração: %s", name, problem)
		end
		if mode ~= "mirror" then
			for _, key in result.changed do
				log:info("%s: %s = %s (antes: %s)", name, key, describe(live.values[key]), describe(before[key]))
			end
			for _, key in result.pending do
				log:info("%s: %s mudou, mas só vale no próximo início do servidor", name, key)
			end
		end
	end

	local function publishConfig(name: string)
		local live = liveConfigs[name]
		if live and status[name] == "loaded" then
			local folder = getStateFolder()
			local holder = folder:FindFirstChild(CONFIG_PREFIX .. name)
			if holder == nil then
				holder = Instance.new("StringValue")
				holder.Name = CONFIG_PREFIX .. name
				holder.Parent = folder
			end
			(holder :: StringValue).Value = HttpService:JSONEncode(live:publicValues())
		end
	end

	-- 4. init, na ordem das dependências
	for _, name in resolution.order do
		local manifest = manifests[name]

		local blocked: string? = nil
		for _, dependency in manifest.dependencies or {} do
			if status[dependency] ~= "loaded" then
				blocked = dependency
				break
			end
		end
		if blocked then
			status[name] = "dependencyUnavailable"
			reasons[name] = blocked
			continue
		end

		local moduleLog = Logger.new(name)
		local ok, problem = pcall(function()
			local runtime: Runtime = {}
			local runtimeScript = runtimeScripts[name]
			if runtimeScript then
				local required = require(runtimeScript)
				assert(type(required) == "table", "o runtime precisa devolver uma tabela")
				runtime = required
			end

			local specs = manifest.Remotes or {}
			local net: any = nil
			if next(specs) ~= nil then
				net = if side == "Server"
					then Net.server(name, specs, moduleLog)
					else Net.client(name, specs, moduleLog)
			end

			local declared = {}
			for _, dependency in manifest.dependencies or {} do
				declared[dependency] = true
			end

			local live = ConfigLayer.live(manifest)
			liveConfigs[name] = live
			applyConfig(name, if side == "Server" then "start" else "mirror")

			local markersApi = if side == "Server" and options.markers
				then options.markers.forModule(name, manifest.Markers)
				else nil

			local ctx: Context = {
				name = name,
				side = side,
				place = if side == "Server"
					then options.place
					else (serverState and serverState:GetAttribute("Place")) :: Types.Place?,
				city = if side == "Server" then options.city else nil,
				manifest = manifest,
				config = live.values,
				configChanged = live.changed,
				log = moduleLog,
				net = net,
				getModule = function(other: string): any
					if not declared[other] then
						error(`{name} usou o módulo {other} sem declarar em dependencies`, 2)
					end
					return modules[other]
				end,
				text = textFunctions.text,
				plural = textFunctions.plural,
				language = textFunctions.language,
				languageChanged = textFunctions.languageChanged,
				guard = if side == "Server" and options.guard then options.guard.forModule(name) else nil,
				audit = if side == "Server" and options.audit then options.audit.forModule(name) else nil,
				panel = if side == "Server" and options.panel then options.panel.forModule(name) else nil,
				chat = if side == "Server" and options.chat then options.chat.forModule(name) else nil,
				perms = if side == "Server" and options.permissions
					then options.permissions.forModule(name, manifest.Permissions)
					else nil,
				commands = if side == "Server" and options.commands
					then options.commands.forModule(name, manifest.Commands, manifest.Permissions or {})
					elseif side == "Client" then options.commands
					else nil,
				data = if side == "Server" and options.data
					then options.data.forModule(name, manifest.DataSchema)
					else nil,
				markers = markersApi,
				interact = if markersApi and options.interact
					then options.interact.forModule(name, markersApi)
					elseif side == "Client" then options.interact
					else nil,
				hud = if options.hud then options.hud.forModule(name) else nil,
				phone = if options.phone then options.phone.forModule(name) else nil,
				setLanguage = function(...: any)
					local control: any = registry and (if side == "Server" then registry.lang else registry.clientLang)
					if control and side == "Server" then
						control.set(...)
					elseif control then
						control.request(...)
					end
				end,
				purchases = if side == "Server" and options.purchases then options.purchases.forModule(name) else nil,
			}
			contexts[name] = ctx
			modules[name] = runtime

			if runtime.init then
				runtime.init(ctx)
			end
		end)

		if ok then
			status[name] = "loaded"
		else
			status[name] = "failed"
			reasons[name] = tostring(problem)
			modules[name] = nil
		end
	end

	local function reapplyAll()
		for _, name in resolution.order do
			if status[name] == "loaded" and liveConfigs[name] then
				applyConfig(name, if side == "Server" then "live" else "mirror")
				if side == "Server" and options.publishState ~= false then
					publishConfig(name)
				end
			end
		end
	end

	local function unavailable(): (boolean, string?)
		return false, "este servidor não tem configuração ao vivo"
	end

	local config: ConfigControl = {
		get = function(moduleName: string): { [string]: any }?
			local live = liveConfigs[moduleName]
			if live == nil or status[moduleName] ~= "loaded" then
				return nil
			end
			return ConfigLayer.deepCopy(live.values)
		end,
		set = function(moduleName: string, key: string, value: any): (boolean, string?)
			local live = liveConfigs[moduleName]
			if live == nil or status[moduleName] ~= "loaded" then
				return false, `o módulo {moduleName} não está carregado`
			end
			if configSource == nil then
				return unavailable()
			end
			local problem = live:check(key, value)
			if problem then
				return false, problem
			end
			configSource.setLocal(moduleName, key, value)
			return true, nil
		end,
		clear = function(moduleName: string, key: string?): (boolean, string?)
			if configSource == nil then
				return unavailable()
			end
			configSource.clearLocal(moduleName, key)
			return true, nil
		end,
		reload = function(): (boolean, string?)
			if configSource == nil then
				return unavailable()
			end
			configSource.refresh()
			return true, nil
		end,
	}

	registry = {
		status = status,
		reasons = reasons,
		order = resolution.order,
		modules = modules,
		getModule = function(name: string): Runtime?
			return modules[name]
		end,
		config = config,
		localizer = localizer,
		lang = nil,
		clientLang = nil,
		data = nil,
		perms = nil,
		anticheat = nil,
		commands = nil,
	}
	if side == "Server" and options.publishState ~= false then
		registry.lang = Localization.serve(localizer, log:child("Lang"))
	elseif side == "Client" then
		registry.clientLang = Localization.follow(localizer, log:child("Lang"))
	end

	-- Resumo no console
	local names = {}
	for name in status do
		table.insert(names, name)
	end
	table.sort(names)
	local orderText = if #resolution.order > 0 then table.concat(resolution.order, ", ") else "(nenhum)"
	log:info("%s: ordem de carregamento: %s", side, orderText)
	for _, name in names do
		local moduleStatus = status[name]
		local reason = reasons[name]
		local line = `{name}: {STATUS_LABEL[moduleStatus]}` .. (if reason then ` ({reason})` else "")
		if moduleStatus == "loaded" or moduleStatus == "disabled" then
			log:info("%s", line)
		else
			log:warn("%s", line)
		end
	end

	if side == "Server" then
		if options.publishState ~= false then
			for name in liveConfigs do
				publishConfig(name)
			end
			publishServerState(registry, options.place)
		end
		if configSource then
			configSource.changed:Connect(reapplyAll)
		end
	elseif serverState then
		local function watch(holder: Instance)
			local name = string.match(holder.Name, "^" .. CONFIG_PREFIX .. "(.+)$")
			if name == nil or not holder:IsA("StringValue") then
				return
			end
			local function mirror()
				if status[name] == "loaded" and liveConfigs[name] then
					applyConfig(name, "mirror")
				end
			end
			(holder :: StringValue).Changed:Connect(mirror)
			mirror()
		end
		for _, holder in serverState:GetChildren() do
			watch(holder)
		end
		serverState.ChildAdded:Connect(watch)
	end

	if options.beforeStart then
		options.beforeStart()
	end

	-- 5. start, cada um na sua thread
	for _, name in resolution.order do
		local runtime = modules[name]
		if status[name] == "loaded" and runtime and runtime.start then
			local ctx = contexts[name]
			task.spawn(function()
				local ok, problem = pcall(runtime.start :: (Context) -> (), ctx)
				if not ok then
					status[name] = "failed"
					reasons[name] = tostring(problem)
					log:error("%s falhou no start: %s", name, tostring(problem))
				end
			end)
		end
	end

	-- 6. Simulação (Server Authority): o grupo Simulation de cada módulo carregado, na ordem.
	local groups: { Simulation.Named } = {}
	for _, name in resolution.order do
		local groupScript = manifestScripts[name] and manifestScripts[name]:FindFirstChild("Simulation")
		if status[name] == "loaded" and groupScript and groupScript:IsA("ModuleScript") then
			local ok, group = pcall(require, groupScript)
			if ok then
				table.insert(groups, { name = name, group = group })
			else
				log:error("%s: erro no require da Simulation: %s", name, tostring(group))
			end
		end
	end
	if #groups > 0 then
		Simulation.start(groups, log:child("Simulation"))
	end

	return registry
end

return Loader
