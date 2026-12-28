--!strict
-- Pontos das mecânicas (VOX-21): peças com a etiqueta "Marcador" no mapa, com os atributos
-- modulo, tipo e id, mais os campos do tipo (ex.: preco). Ficam em
-- Workspace/Marcadores/<Módulo>/... (a etiqueta é o que vale; a pasta é para organizar).
--
-- O ponto é posicionado no Studio, com os valores iniciais nos atributos. A staff ajusta os
-- campos dentro do jogo (/pontos set); o ajuste fica no DataStore "Pontos" (chave "ajustes")
-- e vale em todos os servidores, cidades e temporadas. Ordem: padrão do tipo < Studio < jogo.
--
-- O lugar também muda dentro do jogo (VOX-127, modo de edição em Markers/Editor): a chave
-- "lugares" guarda o que foi movido, criado e apagado, com as últimas mudanças para desfazer. A
-- peça do ponto vai para o lugar novo, então quem lê ponto.part.CFrame não precisa fazer nada;
-- quem copiou a posição ouve o onChanged. Se o mapa mudou no Studio depois, vale o mapa.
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

local Places = require(ReplicatedStorage.Shared.Core.Places)

local Rules = require(script.Rules)

local Markers = {}

Markers.STORE = "Pontos"
Markers.KEY = "ajustes"
Markers.PLACES_KEY = "lugares"
Markers.FOLDER = "Marcadores" -- em Workspace: onde ficam os pontos criados no jogo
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

-- Todos os pontos do mapa como o validador vê. skip: os que a staff apagou dentro do jogo.
local function entriesOf(
	collection: any,
	root: Instance,
	declared: Declared,
	skip: { [Instance]: any }?
): { Rules.Entry }
	local entries = {}
	local function counts(part: Instance): boolean
		return part:IsA("BasePart") and part:IsDescendantOf(root) and not (skip and skip[part])
	end
	for _, part in collection:GetTagged(Rules.TAG) do
		if counts(part) then
			table.insert(entries, entryOf(part))
		end
	end
	for _, part in collection:GetTagged(Rules.BUILDING_TAG) do
		if counts(part) then
			local entry = buildingEntryOf(part, declared)
			if entry then
				table.insert(entries, entry)
			end
		end
	end
	return entries
end

local silent = { info = function() end, warn = function() end }

-- A peça de um ponto criado no jogo.
local function newPart(id: string, module: string, kind: string, frame: CFrame): Part
	local part = Instance.new("Part")
	part.Name = id
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.CFrame = frame
	part:SetAttribute(Rules.ID, id)
	part:SetAttribute(Rules.MODULE, module)
	part:SetAttribute(Rules.KIND, kind)
	return part
end

-- Workspace/Marcadores/<Módulo>
local function folderOf(root: Instance, module: string): Instance
	local parent = root
	for _, name in { Markers.FOLDER, module } do
		local folder = parent:FindFirstChild(name)
		if folder == nil then
			local made = Instance.new("Folder")
			made.Name = name
			made.Parent = parent
			folder = made
		end
		parent = folder :: Instance
	end
	return parent
end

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
		-- o que a staff mudou de lugar, criou e apagou no jogo
		places = Places.read(nil),
		started = false,
	}
	local byPart: { [any]: string } = {}
	-- Peças que algum módulo usa: a entrada, o lugar do mapa e o lugar em que ela está agora.
	type Known = { entry: Rules.Entry, original: CFrame, at: CFrame, made: boolean }
	local known: { [Instance]: Known } = {}
	local hidden: { [Instance]: boolean } = {} -- apagadas dentro do jogo
	local made: { [string]: BasePart } = {} -- id -> peça criada no jogo
	local ready = false -- os pontos do mapa já foram lidos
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
		if self.markers[id] and self.markers[id].part == part then
			return -- ponto criado no jogo: a etiqueta chega depois da peça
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

	-- O que o jogo mudou nesta peça (nil: nada, ou o mapa mudou depois e vale ele).
	local function snapOf(info: Known): Places.Snap?
		local snap = self.places.points[info.entry.id]
		if snap == nil or info.made then
			return snap
		end
		if snap.made or (snap.base and not Places.same(snap.base, Places.fromCFrame(info.original))) then
			return nil
		end
		return snap
	end

	-- Põe a peça no lugar certo. true se ela mudou.
	local function put(part: BasePart, info: Known): boolean
		local snap = snapOf(info)
		local target = if snap and snap.at then Places.toCFrame(snap.at) else info.original
		if info.at == target then
			return false
		end
		info.at = target
		part.CFrame = target
		return true
	end

	local function enter(part: Instance, entry: Rules.Entry, isMade: boolean?)
		if type(entry.id) ~= "string" then
			register(part, entry) -- só para avisar: não tem como mudar de lugar
			return
		end
		local info = known[part]
		if info == nil then
			local frame = (part :: BasePart).CFrame
			info = { entry = entry, original = frame, at = frame, made = isMade == true }
			known[part] = info
		end
		local snap = snapOf(info)
		if snap and snap.gone then
			hidden[part] = true
			return
		end
		put(part :: BasePart, info)
		register(part, entry)
	end

	local function add(part: Instance)
		if usable(part) then
			enter(part, entryOf(part))
		end
	end

	local function addBuilding(part: Instance)
		local entry = usable(part) and buildingEntryOf(part, self.declared)
		if entry then
			enter(part, entry)
		end
	end

	local function remove(part: Instance)
		if part.Parent == nil then
			known[part] = nil
			hidden[part] = nil
		end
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

	-- Deixa o mapa como self.places diz: cria, tira, move e traz de volta.
	local function arrange()
		local taken: { [string]: boolean } = {}
		for part, info in known do
			if not info.made and part:IsDescendantOf(root) then
				taken[info.entry.id] = true
			end
		end
		for id, part in table.clone(made) do
			local snap = self.places.points[id]
			if snap == nil or snap.made == nil or taken[id] then
				made[id] = nil
				remove(part)
				known[part] = nil
				part:Destroy()
			end
		end
		for id, snap in self.places.points do
			local birth, at = snap.made, snap.at
			if birth and at and not snap.gone and made[id] == nil and not taken[id] then
				if specOf(birth.module, birth.kind) then
					local part = newPart(id, birth.module, birth.kind, Places.toCFrame(at))
					part.Parent = folderOf(root, birth.module)
					made[id] = part
					enter(part, entryOf(part), true)
					CollectionService:AddTag(part, Rules.TAG)
				end
			end
		end
		for part, info in table.clone(known) do
			if not part:IsDescendantOf(root) then
				continue
			end
			local snap = snapOf(info)
			local gone = snap ~= nil and snap.gone == true
			if gone and not hidden[part] then
				hidden[part] = true
				remove(part)
			elseif hidden[part] and not gone then
				hidden[part] = nil
				put(part :: BasePart, info)
				register(part, info.entry)
			elseif not gone and put(part :: BasePart, info) then
				local marker = self.markers[info.entry.id]
				if marker and marker.part == part then
					marker.position = info.at.Position
					fire("changed", marker)
				end
			end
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

	-- Lê os ajustes e os lugares do jogo. O que mudou avisa os módulos. false se falhou.
	-- fresh: outro servidor acabou de gravar, então não serve a cópia guardada pelo Roblox.
	function self.loadAsync(fresh: boolean?): boolean
		local function readKey(key: string): (boolean, any)
			return retry(function()
				if fresh and opts.store == nil then
					local uncached = Instance.new("DataStoreGetOptions")
					uncached.UseCache = false
					return (store():GetAsync(key, uncached))
				end
				return (store():GetAsync(key))
			end)
		end
		local ok, value = readKey(Markers.KEY)
		local placesOk, places = readKey(Markers.PLACES_KEY)
		if placesOk then
			self.places = Places.read(places)
			if ready then
				arrange()
			end
		else
			log:warn("não consegui ler os lugares dos pontos: %s", tostring(places))
		end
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

	local function tellServers(id: string)
		if opts.publish then
			opts.publish(id)
		else
			task.spawn(pcall, MessagingService.PublishAsync, MessagingService, Markers.TOPIC, id)
		end
	end

	local function applied(id: string)
		tellServers(id)
		self.loadAsync()
	end

	-- Muda o documento dos lugares no banco e aplica aqui e nos outros servidores. change devolve
	-- a mudança feita, ou nil e o motivo para não gravar nada.
	local function changePlaces(change: (doc: Places.Doc) -> (Places.Entry?, string?)): (Places.Entry?, string?)
		local entry: Places.Entry?, why: string? = nil, nil
		local ok, problem = retry(function()
			return (
				store():UpdateAsync(Markers.PLACES_KEY, function(old: any)
					local doc = Places.read(old)
					entry, why = change(doc)
					return if entry then doc else nil
				end)
			)
		end)
		if not ok then
			log:warn("não consegui gravar o lugar dos pontos: %s", tostring(problem))
			return nil, "core.markers.err.store"
		end
		if entry then
			self.places = Places.read(problem)
			arrange()
			tellServers(Markers.PLACES_KEY)
		end
		return entry, why
	end

	-- O lugar do ponto agora e no mapa, e se ele nasceu no jogo.
	function self.placeOf(marker: Marker): { at: CFrame, original: CFrame, made: boolean }
		local info = known[marker.part]
		return if info
			then { at = info.at, original = info.original, made = info.made }
			else { at = marker.part.CFrame, original = marker.part.CFrame, made = false }
	end

	-- Move, cria e apaga pontos de uma vez. moves: { id, at } | { id, gone = true } |
	-- { module, kind, at } (cria). at: CFrame da peça. A permissão é conferida por quem chama.
	-- Devolve a mudança (nil e o motivo se não deu).
	function self.arrangeAsync(
		who: { id: number, name: string },
		moves: { any }
	): (Places.Entry?, string?, { [string]: any }?)
		local changes = {}
		local seen: { [string]: boolean } = {}
		local leaving: { [string]: number } = {}
		for _, move in moves do
			local at = if move.at then Places.clean(Places.fromCFrame(move.at)) else nil
			if at == nil and not move.gone then
				return nil, "core.points.err.place"
			end
			if move.id == nil then
				if specOf(move.module, move.kind) == nil then
					return nil, "core.points.err.gone"
				end
				table.insert(changes, { module = move.module, kind = move.kind, at = at })
				continue
			end
			local marker = self.markers[move.id]
			local info = marker and known[marker.part]
			if marker == nil or info == nil or seen[move.id] then
				return nil, "core.points.err.gone"
			end
			seen[move.id] = true
			local base = Places.fromCFrame(info.original)
			local change: any = { id = marker.id, module = marker.module, kind = marker.kind }
			if move.gone then
				local key = `{marker.module}.{marker.kind}`
				leaving[key] = (leaving[key] or 0) + 1
				local spec = specOf(marker.module, marker.kind)
				if spec and spec.min and #self.list(marker.module, marker.kind) - leaving[key] < spec.min then
					return nil, "core.points.err.min", { min = spec.min }
				end
				change.after = if info.made then nil else { gone = true, base = base }
			elseif info.made then
				change.after = { at = at, made = { module = marker.module, kind = marker.kind } }
			elseif not Places.same(at, base) then
				change.after = { at = at, base = base }
			end
			table.insert(changes, change)
		end
		if #changes == 0 then
			return nil, "core.points.err.gone"
		end
		return changePlaces(function(doc)
			local births = 0
			for index, change in changes do
				if change.at then
					births += 1
					-- O id fica para sempre: a próxima mudança nunca repete o número.
					change.id = `{change.kind}-jogo-{doc.seq + 1}-{index}`
					change.after = { at = change.at, made = { module = change.module, kind = change.kind } }
				end
			end
			if births > 0 and Places.madeCount(doc) + births > Places.MAX_MADE then
				return nil, "core.points.err.full"
			end
			return Places.write(doc, changes, who, os.time()), nil
		end)
	end

	-- A última mudança de lugar salva (nil: nenhuma).
	function self.lastArrange(): Places.Entry?
		return self.places.history[#self.places.history]
	end

	-- Desfaz a última mudança, se ainda for a de número n.
	function self.undoArrangeAsync(n: number): (Places.Entry?, string?)
		return changePlaces(function(doc)
			local entry = Places.undo(doc, n)
			return entry, if entry then nil else "core.points.err.newer"
		end)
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
		local entries = entriesOf(collection, root, self.declared, hidden)
		local exists: { [any]: boolean } = {}
		for _, entry in entries do
			if entry.id ~= nil then
				exists[entry.id] = true
			end
		end
		for part, info in known do
			if info.made then
				if not exists[info.entry.id] then
					table.insert(entries, info.entry)
				end
			elseif hidden[part] then
				exists[info.entry.id] = true
			end
		end
		local problems = Rules.check(entries, self.declared, self.overrides)
		for id, snap in self.places.points do
			if not exists[id] and snap.made and specOf(snap.made.module, snap.made.kind) == nil then
				table.insert(
					problems,
					`ponto {id}, criado no jogo: {snap.made.module} não tem mais o tipo {snap.made.kind}`
				)
			end
		end
		return problems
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

		-- fn(ponto, campo): um campo mudou (ajuste da staff ou atributo no Studio). Sem campo: o
		-- ponto mudou de lugar.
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
		ready = true
		arrange()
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
					self.loadAsync(true)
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

-- Traz para o mapa o que mudou de lugar dentro do jogo. Rode no Studio, sem dar Play (barra de
-- comandos), confira e salve o lugar:
--   require(game.ServerScriptService.Server.Markers).bringStudio()
-- O jogo não precisa ser avisado: quando o mapa já está igual, vale o mapa.
function Markers.bringStudio(options: Options?): { moved: number, made: number, gone: number }
	local opts = options or {}
	local collection = opts.collection or CollectionService
	local root: Instance = opts.root or workspace
	local stored = opts.store or DataStoreService:GetDataStore(Markers.STORE)
	local doc = Places.read((stored:GetAsync(Markers.PLACES_KEY)))
	local total = { moved = 0, made = 0, gone = 0 }
	local byId: { [string]: BasePart } = {}
	for _, tag in { Rules.TAG, Rules.BUILDING_TAG } do
		for _, part in collection:GetTagged(tag) do
			local id = part:GetAttribute(Rules.ID)
			if part:IsA("BasePart") and type(id) == "string" and part:IsDescendantOf(root) then
				byId[id] = part
			end
		end
	end
	for id, snap in doc.points do
		local part = byId[id]
		local birth, at = snap.made, snap.at
		if birth and at and part == nil then
			part = newPart(id, birth.module, birth.kind, Places.toCFrame(at))
			part.Parent = folderOf(root, birth.module)
			CollectionService:AddTag(part, Rules.TAG)
			total.made += 1
		elseif part and not birth and snap.base and Places.same(snap.base, Places.fromCFrame(part.CFrame)) then
			if snap.gone then
				part.Parent = nil
				total.gone += 1
			elseif at then
				part.CFrame = Places.toCFrame(at)
				total.moved += 1
			end
		end
	end
	if opts.root == nil then
		game:GetService("ChangeHistoryService"):SetWaypoint("Pontos do jogo")
		print(`[Pontos] {total.moved} movido(s), {total.made} criado(s) e {total.gone} apagado(s). Salve o lugar.`)
	end
	return total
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
