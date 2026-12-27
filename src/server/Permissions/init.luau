--!strict
-- Permissões no estilo LuckPerms: nós ("eco.give"), curingas ("eco.*"), negação,
-- grupos com herança, grupos de cargo ligados pelos módulos, permissões temporárias
-- e o dono fixo pelo ID do Roblox.
--
-- Onde fica cada coisa:
--   grupos e permissões de cada jogador → perfil global dele (vale em todas as cidades)
--   grupos criados e ajustes de grupo   → DataStore "Permissoes" (GroupStore)
--   permissões dos módulos              → manifesto (Permissions[nó] = { description, default })
--   grupos de cargo (ex.: pm.comandante) → só na memória: o módulo liga e desliga
--
-- Mudanças em jogadores offline ou em outro servidor vão por mensagem no perfil
-- (ctx.data.sendAsync): chegam na hora se ele estiver online, ou quando entrar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Logger = require(ReplicatedStorage.Shared.Core.Logger)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local GroupStore = require(script.GroupStore)
local Groups = require(script.Groups)
local Nodes = require(script.Nodes)
local Resolver = require(script.Resolver)

type Logger = Types.Logger
type State = Resolver.State

local Permissions = {}

-- Atributo do Player com os grupos diretos ("dono,default"), para o cliente e as tags.
Permissions.ATTRIBUTE = "PermGroups"
-- A cada quanto conferir permissões temporárias vencidas.
Permissions.EXPIRY_CHECK = 10
-- Nome da seção no perfil global.
Permissions.SECTION = "Permissions"

-- Permissões do próprio núcleo (comandos /perm e /perms no VOX-12).
Permissions.CORE_NODES = {
	["perm.self"] = { description = "core.perm.self", default = "default" },
	["perm.user.info"] = { description = "core.perm.userInfo", default = "coordenador" },
	["perm.check"] = { description = "core.perm.check", default = "administrador" },
	["perm.user.edit"] = { description = "core.perm.userEdit" },
	["perm.group.edit"] = { description = "core.perm.groupEdit" },
} :: { [string]: Types.PermissionSpec }

export type Options = {
	-- O serviço de dados (src/server/Data), para salvar no perfil global.
	data: any,
	groupStore: GroupStore.Store?,
	log: Logger?,
	players: any?,
	-- Relógio em segundos (os.time). Os testes trocam.
	clock: (() -> number)?,
	-- Contas que são sempre dono. Padrão: Groups.OWNER_IDS.
	owners: { [number]: boolean }?,
	-- A cada quantos segundos conferir as temporárias. Padrão: Permissions.EXPIRY_CHECK.
	expiryCheck: number?,
}

type Cache = {
	direct: { string },
	chain: { string },
	results: { [string]: Resolver.Verdict },
}

local function emptyState(): State
	return { groups = {}, nodes = {} }
end

local function seconds(duration: number?): number?
	if duration == nil then
		return nil
	end
	if type(duration) ~= "number" or duration ~= duration or duration <= 0 or duration == math.huge then
		error("duração inválida (use segundos, maior que zero)", 3)
	end
	return math.floor(duration)
end

-- Aplica uma mudança no estado de um jogador. Devolve o problema, se houver.
local function apply(state: State, body: any, catalog: Resolver.Catalog, now: number): string?
	if type(body) ~= "table" then
		return "mudança inválida"
	end
	local op = body.op
	if op == "group.add" then
		local group = catalog[body.group]
		if group == nil then
			return `o grupo {tostring(body.group)} não existe`
		end
		if group.role then
			return `{body.group} é um grupo de cargo: quem liga é o módulo`
		end
		if body.group == Groups.DEFAULT then
			return "todo jogador já está no default"
		end
		state.groups[body.group] = if body.duration then now + body.duration else 0
	elseif op == "group.extend" then
		-- Soma (ou tira) segundos do fim. Sem fim continua sem fim.
		if catalog[body.group] == nil or type(body.seconds) ~= "number" then
			return `mudança inválida no grupo {tostring(body.group)}`
		end
		local current = state.groups[body.group]
		if current ~= 0 then
			local expires = math.max(current or now, now) + body.seconds
			state.groups[body.group] = if expires > now then expires else nil
		end
	elseif op == "group.remove" then
		state.groups[body.group] = nil
	elseif op == "node.set" then
		if not Nodes.valid(body.node) or type(body.value) ~= "boolean" then
			return `nó inválido: {tostring(body.node)}`
		end
		state.nodes[body.node] = { value = body.value, expires = if body.duration then now + body.duration else 0 }
	elseif op == "node.unset" then
		state.nodes[body.node] = nil
	else
		return `operação desconhecida: {tostring(op)}`
	end
	return nil
end

function Permissions.new(options: Options)
	local log = options.log or Logger.new("Perms")
	local clock = options.clock or os.time
	local owners = options.owners or Groups.OWNER_IDS
	local playerService = options.players or Players
	local groupStore = options.groupStore

	local self = {
		log = log,
		-- (player) quando as permissões de alguém mudam (grupos, cargo, nós, vencimento).
		changed = Signal.new(),
	}

	-- Permissões declaradas: nó -> { description, default, module }.
	local declared: { [string]: { description: string, default: string?, module: string } } = {}
	-- Grupo -> nós que os módulos dão por padrão.
	local moduleDefaults: { [string]: { [string]: boolean } } = {}
	-- Grupos de cargo definidos pelos módulos.
	local roleDefinitions: { [string]: Groups.Definition } = {}
	-- Grupos de cargo ligados em cada jogador.
	local roles: { [any]: { [string]: boolean } } = {}
	local stored: GroupStore.Stored = GroupStore.normalize(nil)
	local catalog: Resolver.Catalog = Resolver.buildCatalog(moduleDefaults, stored, roleDefinitions)
	local cache: { [any]: Cache } = {}
	local warned: { [string]: boolean } = {}
	local started = false

	local storage = options.data.forModule(Permissions.SECTION, {
		version = 1,
		global = { groups = {}, nodes = {} },
	})

	local function rebuild()
		catalog = Resolver.buildCatalog(moduleDefaults, stored, roleDefinitions)
		cache = {}
		for _, player in playerService:GetPlayers() do
			self.changed:Fire(player)
		end
	end

	local function stateOf(player: any): State?
		return storage.global(player)
	end

	local function extrasOf(player: any): { string }
		local list = {}
		if owners[player.UserId] then
			table.insert(list, Groups.OWNER)
		end
		for name in roles[player] or {} do
			table.insert(list, name)
		end
		return list
	end

	local function cacheOf(player: any): Cache
		local entry = cache[player]
		if entry == nil then
			local direct = Resolver.directGroups(catalog, stateOf(player), clock(), extrasOf(player))
			entry = { direct = direct, chain = Resolver.chain(catalog, direct), results = {} }
			cache[player] = entry
			pcall(function()
				player:SetAttribute(Permissions.ATTRIBUTE, table.concat(direct, ","))
			end)
		end
		return entry
	end

	local function invalidate(player: any)
		cache[player] = nil
		cacheOf(player)
		self.changed:Fire(player)
	end

	local function verdict(player: any, node: string): Resolver.Verdict
		local entry = cacheOf(player)
		local result = entry.results[node]
		if result == nil then
			result = Resolver.check(catalog, stateOf(player), entry.chain, node, clock())
			entry.results[node] = result
		end
		return result
	end

	local function register(moduleName: string, permissions: { [string]: Types.PermissionSpec }?)
		for node, spec in permissions or {} do
			if not Nodes.valid(node) or string.find(node, "*", 1, true) then
				error(`{moduleName}: nó de permissão inválido: {tostring(node)}`, 0)
			end
			if type(spec) ~= "table" or type(spec.description) ~= "string" then
				error(`{moduleName}: a permissão {node} precisa de description (chave de texto)`, 0)
			end
			if spec.default ~= nil and (Groups.STANDARD[spec.default] == nil or spec.default == Groups.OWNER) then
				error(
					`{moduleName}: a permissão {node} tem default {tostring(spec.default)}, que não é um grupo padrão`,
					0
				)
			end
			local existing = declared[node]
			if existing and existing.module ~= moduleName then
				error(`{moduleName}: a permissão {node} já foi declarada por {existing.module}`, 0)
			end
			declared[node] = { description = spec.description, default = spec.default, module = moduleName }
			if spec.default then
				moduleDefaults[spec.default] = moduleDefaults[spec.default] or {}
				moduleDefaults[spec.default][node] = true
			end
		end
	end

	register("Core", Permissions.CORE_NODES)

	-- Mudanças nos dados de um jogador (online aqui, chegadas por mensagem).
	storage.onMessage(function(player: any, section: any, body: any): boolean
		local problem = apply(section :: State, body, catalog, clock())
		if problem then
			log:warn("mudança de permissão de %s ignorada: %s", tostring(player.Name), problem)
		end
		invalidate(player)
		return true
	end)

	-- O que vai em ctx.perms de cada módulo.
	function self.forModule(moduleName: string, permissions: { [string]: Types.PermissionSpec }?)
		register(moduleName, permissions)
		rebuild()
		local api = {}

		-- O jogador tem a permissão? Nós não declarados avisam uma vez no console.
		function api.has(player: any, node: string): boolean
			return self.has(player, node)
		end

		-- Maior limite dos grupos do jogador (ex.: "staff.tempban.max", em segundos), ou nil.
		function api.limit(player: any, key: string): number?
			return Resolver.meta(catalog, cacheOf(player).chain, key)
		end

		-- Grupos diretos de quem está online aqui, do maior para o menor.
		function api.groupsOf(player: any): { string }
			return table.clone(cacheOf(player).direct)
		end

		-- Cargo de um jogador (online aqui, ou o UserId de qualquer um, mesmo offline): o peso
		-- do maior grupo dele e se ele é dono. Para regras como "só pune cargo abaixo".
		-- Devolve nil se não deu para ler os dados de quem está offline.
		function api.rankAsync(target: any): (number?, boolean)
			local direct: { string }
			if type(target) == "number" then
				local live = nil
				for _, player in playerService:GetPlayers() do
					if player.UserId == target then
						live = player
					end
				end
				if live then
					direct = cacheOf(live).direct
				else
					local ok, info = pcall(options.data.admin.inspectAsync, "global", target)
					if not ok then
						return nil, false
					end
					local section = info and info.data and info.data.modules and info.data.modules[Permissions.SECTION]
					local state: State? = if type(section) == "table" then section :: any else nil
					local extra = if owners[target] then { Groups.OWNER } else {}
					direct = Resolver.directGroups(catalog, state, clock(), extra)
				end
			else
				direct = cacheOf(target).direct
			end
			local top = direct[1] or Groups.DEFAULT
			local owner = table.find(direct, Groups.OWNER) ~= nil
			return catalog[top] and catalog[top].weight or 0, owner
		end

		-- Quem age pode agir sobre o alvo (cargo maior, ou dono)? actor: Player; target: Player
		-- ou UserId (mesmo offline). Devolve nil se não deu para ler o cargo de algum dos dois.
		function api.outranksAsync(actor: any, target: any): boolean?
			local actorWeight, actorOwner = api.rankAsync(actor)
			local targetWeight, targetOwner = api.rankAsync(target)
			if actorWeight == nil or targetWeight == nil then
				return nil
			end
			return Resolver.outranks(actorWeight, actorOwner, targetWeight, targetOwner)
		end

		-- Define um grupo de cargo (ex.: "pm.comandante") com suas permissões e limites.
		-- Chame no init. weight decide a ordem entre grupos (padrão 5).
		function api.defineRole(
			name: string,
			definition: {
				nodes: { [string]: boolean }?,
				meta: { [string]: number }?,
				weight: number?,
				parents: { string }?,
			}
		)
			if not Groups.validName(name) or Groups.isStandard(name) then
				error(`{moduleName}: nome de grupo de cargo inválido: {tostring(name)}`, 2)
			end
			local existing = roleDefinitions[name]
			if existing and (existing :: any).module ~= moduleName then
				error(`{moduleName}: o grupo de cargo {name} já é de {(existing :: any).module}`, 2)
			end
			for node in definition.nodes or {} do
				if not Nodes.valid(node) then
					error(`{moduleName}: nó inválido no cargo {name}: {node}`, 2)
				end
			end
			local role = {
				weight = definition.weight or 5,
				parents = definition.parents or {},
				nodes = definition.nodes,
				meta = definition.meta,
				role = true,
				module = moduleName,
			}
			roleDefinitions[name] = role :: any
			rebuild()
		end

		-- Liga ou desliga um grupo de cargo num jogador (ex.: ao virar Comandante).
		function api.setRole(player: any, name: string, on: boolean)
			local definition = roleDefinitions[name]
			if definition == nil or (definition :: any).module ~= moduleName then
				error(`{moduleName} não definiu o grupo de cargo {name}`, 2)
			end
			local set = roles[player] or {}
			roles[player] = set
			if (set[name] == true) == on then
				return
			end
			set[name] = if on then true else nil
			invalidate(player)
		end

		local function timed(group: string)
			if
				catalog[group] == nil
				or catalog[group].role
				or group == Groups.DEFAULT
				or table.find(Groups.STAFF, group)
			then
				error(`{moduleName}: o grupo {group} não pode ser dado por tempo por um módulo`, 3)
			end
		end

		-- Quando acaba um grupo de quem está aqui: nil = não tem, 0 = sem fim, ou o os.time do fim.
		function api.expiresAt(player: any, group: string): number?
			local state = stateOf(player)
			local expires = state and state.groups[group]
			return if expires and Resolver.active(expires, clock()) then expires else nil
		end

		-- O mesmo para qualquer jogador, contando o que ainda espera ele entrar, e se ele está no
		-- jogo agora. Erro se o banco falhar.
		function api.expiresAtAsync(userId: number, group: string): (number?, boolean)
			local section, pending, online = storage.peekAsync("global", userId)
			local state: State = section or emptyState()
			for _, body in pending do
				apply(state, body, catalog, clock())
			end
			local expires = state.groups[group]
			return if expires and Resolver.active(expires, clock()) then expires else nil, online
		end

		-- Soma segundos a um grupo que não é da staff (ex.: vip), mesmo de quem está fora; negativo
		-- tira, e nil tira o grupo. sendOptions: { id, notice } de ctx.data.sendAsync. Para quem está
		-- aqui, vale na hora, sem esperar.
		function api.extendAsync(userId: number, group: string, amount: number?, sendOptions: any?): (boolean, string?)
			timed(group)
			local body = if amount
				then { op = "group.extend", group = group, seconds = math.floor(amount) } :: any
				else { op = "group.remove", group = group }
			local ok, problem = storage.sendAsync("global", userId, body, sendOptions)
			return ok, problem
		end

		api.changed = self.changed
		return table.freeze(api)
	end

	function self.has(player: any, node: string): boolean
		if declared[node] == nil and not warned[node] and not string.find(node, "*", 1, true) then
			warned[node] = true
			log:warn("permissão %s não foi declarada em nenhum manifesto", node)
		end
		return verdict(player, node).value
	end

	-- Ferramentas da staff (comandos /perm e /perms no VOX-12).
	local admin = {}

	-- Grupos diretos de quem está online aqui (maior peso primeiro).
	function admin.groupsOf(player: any): { string }
		return table.clone(cacheOf(player).direct)
	end

	-- Se a permissão vale e de onde veio (para /perm check).
	function admin.check(player: any, node: string): Resolver.Verdict
		return table.clone(verdict(player, node))
	end

	function admin.limit(player: any, key: string): number?
		return Resolver.meta(catalog, cacheOf(player).chain, key)
	end

	-- Grupos e permissões salvos de um jogador, online ou offline.
	function admin.infoAsync(
		userId: number
	): { groups: { [string]: number }, nodes: { [string]: any }, owner: boolean }?
		local info = options.data.admin.inspectAsync("global", userId)
		local section = info and info.data and info.data.modules and info.data.modules[Permissions.SECTION]
		local state: State = if type(section) == "table" then section else emptyState()
		return {
			groups = table.clone(state.groups or {}),
			nodes = table.clone(state.nodes or {}),
			owner = owners[userId] == true,
		}
	end

	local function send(userId: number, body: any): (boolean, string?)
		local problem = apply(emptyState(), body, catalog, clock())
		if problem then
			return false, problem
		end
		return storage.sendAsync("global", userId, body)
	end

	-- duration em segundos; sem duration = permanente.
	function admin.addGroupAsync(userId: number, group: string, duration: number?): (boolean, string?)
		return send(userId, { op = "group.add", group = group, duration = seconds(duration) })
	end

	function admin.removeGroupAsync(userId: number, group: string): (boolean, string?)
		return send(userId, { op = "group.remove", group = group })
	end

	function admin.setNodeAsync(userId: number, node: string, value: boolean, duration: number?): (boolean, string?)
		return send(userId, { op = "node.set", node = node, value = value, duration = seconds(duration) })
	end

	function admin.unsetNodeAsync(userId: number, node: string): (boolean, string?)
		return send(userId, { op = "node.unset", node = node })
	end

	-- Todos os grupos (padrão, criados e de cargo).
	function admin.groupList(): { { name: string, weight: number, parents: { string }, standard: boolean, role: boolean } }
		local list = {}
		for name, group in catalog do
			table.insert(list, {
				name = name,
				weight = group.weight,
				parents = table.clone(group.parents),
				standard = group.standard,
				role = group.role,
			})
		end
		table.sort(list, function(a, b)
			if a.weight ~= b.weight then
				return a.weight > b.weight
			end
			return a.name < b.name
		end)
		return list
	end

	-- Permissões próprias de um grupo (sem as herdadas).
	function admin.groupNodes(name: string): { [string]: boolean }?
		local group = catalog[name]
		return group and table.clone(group.nodes)
	end

	-- Permissões declaradas pelos módulos (para a ajuda e o autocompletar).
	function admin.declared(): { [string]: { description: string, default: string?, module: string } }
		return table.clone(declared)
	end

	local function updateStored(fn: (GroupStore.Stored) -> string?): (boolean, string?)
		if groupStore == nil then
			return false, "este servidor não guarda grupos"
		end
		local ok, problem, result = groupStore:updateAsync(function(current: GroupStore.Stored)
			local why = fn(current)
			if why then
				return nil, why
			end
			return current, nil
		end)
		if ok and result then
			stored = result
			rebuild()
		end
		return ok, problem
	end

	function admin.groupSetAsync(name: string, node: string, value: boolean): (boolean, string?)
		if not Nodes.valid(node) then
			return false, `nó inválido: {tostring(node)}`
		end
		return updateStored(function(current)
			if catalog[name] == nil or catalog[name].role then
				return `o grupo {name} não existe ou é de cargo`
			end
			current.nodes[name] = current.nodes[name] or {}
			current.nodes[name][node] = value
			return nil
		end)
	end

	function admin.groupUnsetAsync(name: string, node: string): (boolean, string?)
		return updateStored(function(current)
			local nodes = current.nodes[name]
			if nodes == nil or nodes[node] == nil then
				return `o grupo {name} não tem um ajuste para {node}`
			end
			nodes[node] = nil
			if next(nodes) == nil then
				current.nodes[name] = nil
			end
			return nil
		end)
	end

	-- Cria um grupo que herda de parent (padrão: default).
	function admin.groupCreateAsync(name: string, parent: string?, weight: number?): (boolean, string?)
		if not Groups.validName(name) or string.find(name, ".", 1, true) then
			return false, "nome inválido (letras minúsculas, números e _)"
		end
		local parentName = parent or Groups.DEFAULT
		return updateStored(function(current)
			if catalog[name] or current.custom[name] then
				return `o grupo {name} já existe`
			end
			if catalog[parentName] == nil then
				return `o grupo pai {parentName} não existe`
			end
			current.custom[name] = { weight = weight or (catalog[parentName].weight + 1), parents = { parentName } }
			return nil
		end)
	end

	-- Apaga um grupo criado (os padrão não podem). Quem estava nele deixa de ter o grupo.
	function admin.groupDeleteAsync(name: string): (boolean, string?)
		return updateStored(function(current)
			if Groups.isStandard(name) then
				return `{name} é um grupo padrão e não pode ser apagado`
			end
			if current.custom[name] == nil then
				return `o grupo {name} não existe`
			end
			for otherName, other in current.custom do
				if otherName ~= name and table.find(other.parents, name) then
					return `o grupo {otherName} herda de {name}; apague ou mude ele antes`
				end
			end
			current.custom[name] = nil
			current.nodes[name] = nil
			return nil
		end)
	end

	self.admin = table.freeze(admin)

	-- Começa: lê os grupos guardados, acompanha quem entra e as temporárias que vencem.
	function self.start()
		assert(not started, "o serviço de permissões já começou")
		started = true
		if groupStore then
			stored = groupStore:loadAsync()
			rebuild()
			groupStore.changed:Connect(function(newStored: GroupStore.Stored)
				stored = newStored
				rebuild()
			end)
		end
		playerService.PlayerAdded:Connect(function(player: any)
			cacheOf(player)
		end)
		playerService.PlayerRemoving:Connect(function(player: any)
			cache[player] = nil
			roles[player] = nil
		end)
		storage.onPlayerReady(function(player: any)
			invalidate(player)
		end)
		task.spawn(function()
			while started do
				task.wait(options.expiryCheck or Permissions.EXPIRY_CHECK)
				for _, player in playerService:GetPlayers() do
					local state = stateOf(player)
					if state and Resolver.purge(state, clock()) then
						invalidate(player)
					end
				end
			end
		end)
	end

	function self.stop()
		started = false
		if groupStore then
			groupStore:stop()
		end
	end

	return self
end

return Permissions
