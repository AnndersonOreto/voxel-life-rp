--!strict
-- Pontos das mecânicas (VOX-21): peças com a etiqueta "Marcador" no mapa, com os atributos
-- modulo, tipo e id, mais os campos do tipo (ex.: preco). Ficam em
-- Workspace/Marcadores/<Módulo>/... (a etiqueta é o que vale; a pasta é para organizar).
--
-- O ponto é posicionado no Studio, com os valores iniciais nos atributos. A staff ajusta os
-- campos dentro do jogo (/pontos set); o ajuste fica no DataStore "Pontos" (chave "ajustes")
-- e vale em todos os servidores, cidades e temporadas. Ordem: padrão do tipo < Studio < jogo.
--
-- Os prédios já trazem os pontos deles (caixa do banco, maca, cela...), com a etiqueta
-- "PontoDoPredio". Um tipo com building = "caixa" no manifesto usa esses pontos sem precisar
-- de outra peça; os que nenhum módulo declarou ficam quietos.
--
-- Cada módulo declara os seus tipos no manifesto (Markers) e usa ctx.markers:
--   ctx.markers.get("venda")            -> lista de pontos desse tipo
--   ctx.markers.find("hello-placa-1")   -> um ponto (de qualquer módulo)
--   ctx.markers.onAdded(fn) / onRemoved(fn) / onChanged(fn(ponto, campo?))
-- Um ponto: { id, module, kind, part, position, fields }. fields muda na hora com um ajuste.

local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local MessagingService = game:GetService("MessagingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(script.Rules)

local Markers = {}

Markers.STORE = "Pontos"
Markers.KEY = "ajustes"
Markers.TOPIC = "VoxelPontos"
Markers.REFRESH_SECONDS = 60
Markers.Rules = Rules

export type Marker = {
	id: string,
	module: string,
	kind: string,
	part: BasePart,
	position: Vector3,
	fields: { [string]: any },
}

export type Options = {
	collection: any?, -- CollectionService (os testes trocam)
	root: Instance?, -- onde fica o mapa (padrão: Workspace; os testes trocam)
	store: any?, -- DataStore "Pontos" (os testes trocam)
	publish: ((id: string) -> ())?, -- avisa os outros servidores (os testes trocam)
	log: any?,
}

local function retry<T...>(fn: () -> T...): (boolean, any)
	local ok, result
	for attempt = 1, 3 do
		ok, result = pcall(fn)
		if ok then
			return true, result
		end
		if attempt < 3 then
			task.wait(attempt * 0.5)
		end
	end
	return false, result
end

local function pathOf(instance: Instance): string
	return string.gsub(instance:GetFullName(), "^Workspace%.", "")
end

local function entryOf(part: Instance): Rules.Entry
	return {
		id = part:GetAttribute(Rules.ID),
		module = part:GetAttribute(Rules.MODULE),
		kind = part:GetAttribute(Rules.KIND),
		path = pathOf(part),
		attributes = part:GetAttributes(),
	}
end

type Declared = { [string]: { [string]: Rules.TypeSpec } }

-- Um ponto que veio com um prédio, já como ponto do módulo que o usa (nil: ninguém usa).
local function buildingEntryOf(part: Instance, declared: Declared): Rules.Entry?
	local module, kind = Rules.buildingOwner(declared, part:GetAttribute(Rules.KIND))
	if module == nil then
		return nil
	end
	local entry = entryOf(part)
	entry.module, entry.kind, entry.building = module, kind, true
	return entry
end

-- Todos os pontos do mapa como o validador vê.
local function entriesOf(collection: any, root: Instance, declared: Declared): { Rules.Entry }
	local entries = {}
	for _, part in collection:GetTagged(Rules.TAG) do
		if part:IsA("BasePart") and part:IsDescendantOf(root) then
			table.insert(entries, entryOf(part))
		end
	end
	for _, part in collection:GetTagged(Rules.BUILDING_TAG) do
		if part:IsA("BasePart") and part:IsDescendantOf(root) then
			local entry = buildingEntryOf(part, declared)
			if entry then
				table.insert(entries, entry)
			end
		end
	end
	return entries
end

local silent = { info = function() end, warn = function() end }

function Markers.new(options: Options?)
	local opts = options or {}
	local collection = opts.collection or CollectionService
	local root: Instance = opts.root or workspace
	local log = opts.log or silent
	local self = {
		-- módulo -> tipo -> TypeSpec
		declared = {} :: { [string]: { [string]: Rules.TypeSpec } },
		-- id -> ponto
		markers = {} :: { [string]: Marker },
		-- id -> campo -> valor (ajustes do jogo)
		overrides = {} :: { [string]: { [string]: any } },
		started = false,
	}
	local byPart: { [any]: string } = {}
	local listeners = { added = {} :: { any }, removed = {} :: { any }, changed = {} :: { any } }
	local connections: { RBXScriptConnection } = {}

	local function store(): any
		return opts.store or DataStoreService:GetDataStore(Markers.STORE)
	end

	local function fire(kind: string, marker: Marker, field: string?)
		for _, listener in listeners[kind] do
			if listener.module == nil or listener.module == marker.module then
				task.spawn(listener.fn, marker, field)
			end
		end
	end

	local function specOf(module: string, kind: string): Rules.TypeSpec?
		local types = self.declared[module]
		return types and types[kind]
	end

	-- Recalcula os campos de um ponto. Devolve os campos que mudaram.
	local function refresh(marker: Marker): { string }
		local spec = specOf(marker.module, marker.kind)
		local values = Rules.resolve(spec and spec.fields, marker.part:GetAttributes(), self.overrides[marker.id])
		local changed = {}
		for name, value in values do
			if marker.fields[name] ~= value then
				marker.fields[name] = value
				table.insert(changed, name)
			end
		end
		marker.position = marker.part.Position
		return changed
	end

	local function register(part: Instance, entry: Rules.Entry)
		local id, module, kind = entry.id, entry.module, entry.kind
		if type(id) ~= "string" or type(module) ~= "string" or type(kind) ~= "string" then
			log:warn("ponto sem id, modulo ou tipo em %s: fica de fora", entry.path)
			return
		end
		if self.markers[id] then
			log:warn("id de ponto repetido: %s (%s); fica o primeiro", id, entry.path)
			return
		end
		if specOf(module, kind) == nil then
			log:warn("ponto %s (%s): %s não declarou o tipo %s", id, entry.path, module, kind)
			return
		end
		local marker: Marker = {
			id = id,
			module = module,
			kind = kind,
			part = part :: BasePart,
			position = (part :: BasePart).Position,
			fields = {},
		}
		refresh(marker)
		self.markers[id] = marker
		byPart[part] = id
		table.insert(
			connections,
			part.AttributeChanged:Connect(function(name: string)
				if self.markers[id] == marker and not Rules.RESERVED[name] then
					for _, field in refresh(marker) do
						fire("changed", marker, field)
					end
				end
			end)
		)
		fire("added", marker)
	end

	local function usable(part: Instance): boolean
		return part:IsA("BasePart") and byPart[part] == nil and part:IsDescendantOf(root)
	end

	local function add(part: Instance)
		if usable(part) then
			register(part, entryOf(part))
		end
	end

	local function addBuilding(part: Instance)
		local entry = usable(part) and buildingEntryOf(part, self.declared)
		if entry then
			register(part, entry)
		end
	end

	local function remove(part: Instance)
		local id = byPart[part]
		if id == nil then
			return
		end
		byPart[part] = nil
		local marker = self.markers[id]
		self.markers[id] = nil
		if marker then
			fire("removed", marker)
		end
	end

	-- Um módulo declara os seus tipos de ponto (do manifesto). Erro se estiverem errados.
	function self.declare(module: string, types: any)
		local problem = Rules.validateTypes(types)
		if problem then
			error(`{module}: {problem}`, 0)
		end
		for kind, spec in types or {} do
			for _, name in Rules.buildingKinds(spec) do
				local owner = Rules.buildingOwner(self.declared, name)
				if owner and owner ~= module then
					error(`{module}: Markers.{kind}.building: os pontos {name} já são do módulo {owner}`, 0)
				end
			end
		end
		if types then
			self.declared[module] = types
		end
	end

	-- Lê os ajustes do jogo. Pontos com campos novos avisam os módulos. false se falhou.
	function self.loadAsync(): boolean
		local ok, value = retry(function()
			return store():GetAsync(Markers.KEY)
		end)
		if not ok then
			log:warn("não consegui ler os ajustes dos pontos: %s", tostring(value))
			return false
		end
		self.overrides = if type(value) == "table" then value else {}
		for _, marker in self.markers do
			for _, field in refresh(marker) do
				fire("changed", marker, field)
			end
		end
		return true
	end

	local function save(change: (current: { [string]: any }) -> boolean): (boolean, string?)
		local ok, problem = retry(function()
			store():UpdateAsync(Markers.KEY, function(old: any)
				local current = if type(old) == "table" then old else {}
				if not change(current) then
					return nil
				end
				return current
			end)
		end)
		if not ok then
			log:warn("não consegui gravar o ajuste do ponto: %s", tostring(problem))
			return false, "core.markers.err.store"
		end
		return true, nil
	end

	local function applied(id: string)
		if opts.publish then
			opts.publish(id)
		else
			task.spawn(pcall, MessagingService.PublishAsync, MessagingService, Markers.TOPIC, id)
		end
		self.loadAsync()
	end

	-- Ajusta um campo de um ponto (já conferido). Devolve (true) ou (false, chave do motivo).
	function self.setAsync(id: string, field: string, value: any): (boolean, string?)
		local marker = self.markers[id]
		local spec = marker and specOf(marker.module, marker.kind)
		local fieldSpec = spec and spec.fields and spec.fields[field]
		if fieldSpec == nil then
			return false, "core.markers.err.field"
		end
		local checked, problem = Rules.coerce(fieldSpec, value)
		if problem then
			return false, problem
		end
		local ok, why = save(function(current)
			current[id] = current[id] or {}
			current[id][field] = checked
			return true
		end)
		if not ok then
			return false, why
		end
		applied(id)
		return true, nil
	end

	-- Tira o ajuste do jogo (um campo, ou todos do ponto): volta ao valor do Studio.
	-- Funciona também para pontos que não existem mais (limpa o ajuste esquecido).
	function self.resetAsync(id: string, field: string?): (boolean, string?)
		local had = false
		local ok, why = save(function(current)
			local fields = current[id]
			if fields == nil or (field and fields[field] == nil) then
				return false
			end
			had = true
			if field then
				fields[field] = nil
				if next(fields) == nil then
					current[id] = nil
				end
			else
				current[id] = nil
			end
			return true
		end)
		if not ok then
			return false, why
		end
		if not had then
			return false, "core.markers.err.noAdjust"
		end
		applied(id)
		return true, nil
	end

	function self.find(id: string): Marker?
		return self.markers[id]
	end

	-- Pontos de um módulo (e tipo), em ordem de id.
	function self.list(module: string?, kind: string?): { Marker }
		local list = {}
		for _, marker in self.markers do
			if (module == nil or marker.module == module) and (kind == nil or marker.kind == kind) then
				table.insert(list, marker)
			end
		end
		table.sort(list, function(a: Marker, b: Marker): boolean
			return a.id < b.id
		end)
		return list
	end

	-- Pontos a até radius studs de position, do mais perto ao mais longe.
	function self.near(position: Vector3, radius: number): { Marker }
		local list = {}
		for _, marker in self.markers do
			if (marker.part.Position - position).Magnitude <= radius then
				table.insert(list, marker)
			end
		end
		table.sort(list, function(a: Marker, b: Marker): boolean
			return (a.part.Position - position).Magnitude < (b.part.Position - position).Magnitude
		end)
		return list
	end

	-- O tipo de um ponto (para os comandos e o painel).
	function self.specOf(marker: Marker): Rules.TypeSpec?
		return specOf(marker.module, marker.kind)
	end

	-- O validador: todos os problemas dos pontos deste mapa e dos ajustes.
	function self.problems(): { string }
		return Rules.check(entriesOf(collection, root, self.declared), self.declared, self.overrides)
	end

	-- A parte de um módulo: o que vai em ctx.markers.
	function self.forModule(module: string, types: any)
		self.declare(module, types)
		local api = {}

		function api.get(kind: string): { Marker }
			return self.list(module, kind)
		end

		function api.all(): { Marker }
			return self.list(module, nil)
		end

		-- Um ponto pelo id, de qualquer módulo (ex.: o GPS levando até o ponto de outro módulo).
		function api.find(id: string): Marker?
			return self.markers[id]
		end

		-- Pontos de outro módulo (só leitura).
		function api.of(otherModule: string, kind: string?): { Marker }
			return self.list(otherModule, kind)
		end

		function api.onAdded(fn: (Marker) -> ())
			table.insert(listeners.added, { module = module, fn = fn })
		end

		function api.onRemoved(fn: (Marker) -> ())
			table.insert(listeners.removed, { module = module, fn = fn })
		end

		-- fn(ponto, campo): um campo mudou (ajuste da staff ou atributo no Studio).
		function api.onChanged(fn: (Marker, string?) -> ())
			table.insert(listeners.changed, { module = module, fn = fn })
		end

		return table.freeze(api)
	end

	-- Começa: lê os pontos do mapa e os ajustes, e acompanha os dois.
	function self.start()
		if self.started then
			return
		end
		self.started = true
		self.loadAsync()
		for _, part in collection:GetTagged(Rules.TAG) do
			add(part)
		end
		for _, part in collection:GetTagged(Rules.BUILDING_TAG) do
			addBuilding(part)
		end
		table.insert(connections, collection:GetInstanceAddedSignal(Rules.TAG):Connect(add))
		table.insert(connections, collection:GetInstanceRemovedSignal(Rules.TAG):Connect(remove))
		table.insert(connections, collection:GetInstanceAddedSignal(Rules.BUILDING_TAG):Connect(addBuilding))
		table.insert(connections, collection:GetInstanceRemovedSignal(Rules.BUILDING_TAG):Connect(remove))
		local problems = self.problems()
		if #problems > 0 then
			log:warn("%d problema(s) nos pontos (veja /pontos check):\n%s", #problems, table.concat(problems, "\n"))
		end
		if opts.store == nil then
			task.spawn(function()
				pcall(MessagingService.SubscribeAsync, MessagingService, Markers.TOPIC, function()
					self.loadAsync()
				end)
				while self.started do
					task.wait(Markers.REFRESH_SECONDS)
					self.loadAsync()
				end
			end)
		end
	end

	function self.stop()
		self.started = false
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
	end

	return self
end

-- Validador para rodar no Studio, sem dar Play (barra de comandos):
--   require(game.ServerScriptService.Server.Markers).validateStudio()
-- Lê os tipos de ponto de todos os manifestos e confere os pontos do mapa. Não vê os ajustes
-- do jogo (esses aparecem no /pontos check).
function Markers.validateStudio(): { string }
	local declared = {}
	local modules = ReplicatedStorage:FindFirstChild("Modules")
	for _, manifestScript in if modules then modules:GetChildren() else {} do
		if manifestScript:IsA("ModuleScript") then
			local ok, manifest = pcall(require, manifestScript)
			if ok and type(manifest) == "table" and type(manifest.Markers) == "table" then
				declared[manifest.name or manifestScript.Name] = manifest.Markers
			end
		end
	end
	local entries = entriesOf(CollectionService, workspace, declared)
	local problems = Rules.check(entries, declared, nil)
	if #problems == 0 then
		print(`[Pontos] {#entries} ponto(s) conferido(s), nenhum problema.`)
	else
		warn(`[Pontos] {#problems} problema(s) em {#entries} ponto(s):\n{table.concat(problems, "\n")}`)
	end
	return problems
end

return Markers
