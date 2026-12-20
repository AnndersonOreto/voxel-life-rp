--!strict
-- Resolve permissões (funções puras): monta o catálogo de grupos e decide se um nó
-- vale para um jogador, e por quê.
--
-- Ordem (a primeira que tiver algo para o nó decide):
--   1. permissões do próprio jogador (as temporárias vencidas não contam);
--   2. os grupos dele, do de maior peso para o menor, cada um antes dos que ele herda.
-- Dentro de cada um, o nó mais específico vence o curinga (veja Nodes).

local Groups = require(script.Parent.Groups)
local Nodes = require(script.Parent.Nodes)

local Resolver = {}

export type Group = {
	weight: number,
	parents: { string },
	nodes: { [string]: boolean },
	meta: { [string]: number },
	role: boolean,
	standard: boolean,
}

export type Catalog = { [string]: Group }

-- Permissões salvas de um jogador (perfil global). expires: os.time() do fim, 0 = permanente.
export type State = {
	groups: { [string]: number },
	nodes: { [string]: { value: boolean, expires: number } },
}

-- Definições de grupo guardadas pela staff (valem em todos os servidores).
export type Stored = {
	custom: { [string]: { weight: number, parents: { string } } },
	nodes: { [string]: { [string]: boolean } },
}

local function active(expires: number?, now: number): boolean
	return expires == nil or expires == 0 or expires > now
end
Resolver.active = active

-- Junta os grupos padrão, as permissões que os módulos declararam, os grupos de cargo
-- e o que a staff ajustou (que vale por cima de tudo).
function Resolver.buildCatalog(
	moduleDefaults: { [string]: { [string]: boolean } },
	stored: Stored?,
	roles: { [string]: Groups.Definition }?
): Catalog
	local catalog: Catalog = {}
	local function add(name: string, definition: Groups.Definition, standard: boolean)
		catalog[name] = {
			weight = definition.weight,
			parents = table.clone(definition.parents),
			nodes = table.clone(definition.nodes or {}),
			meta = table.clone(definition.meta or {}),
			role = definition.role == true,
			standard = standard,
		}
	end
	for name, definition in Groups.STANDARD do
		add(name, definition, true)
	end
	for name, definition in roles or {} do
		if catalog[name] == nil then
			add(name, definition, false)
			catalog[name].role = true
		end
	end
	if stored then
		for name, custom in stored.custom do
			if catalog[name] == nil then
				add(name, { weight = custom.weight, parents = custom.parents }, false)
			end
		end
	end
	for group, nodes in moduleDefaults do
		local target = catalog[group]
		if target then
			for node, value in nodes do
				if target.nodes[node] == nil then
					target.nodes[node] = value
				end
			end
		end
	end
	if stored then
		for group, nodes in stored.nodes do
			local target = catalog[group]
			if target then
				for node, value in nodes do
					target.nodes[node] = value
				end
			end
		end
	end
	return catalog
end

-- Grupos diretos do jogador: os salvos ainda válidos, os extras (cargos, dono) e sempre o default.
function Resolver.directGroups(catalog: Catalog, state: State?, now: number, extra: { string }?): { string }
	local seen: { [string]: boolean } = { [Groups.DEFAULT] = true }
	if state then
		for name, expires in state.groups do
			if catalog[name] and active(expires, now) then
				seen[name] = true
			end
		end
	end
	for _, name in extra or {} do
		if catalog[name] then
			seen[name] = true
		end
	end
	local list = {}
	for name in seen do
		table.insert(list, name)
	end
	table.sort(list, function(a, b)
		local wa, wb = catalog[a].weight, catalog[b].weight
		if wa ~= wb then
			return wa > wb
		end
		return a < b
	end)
	return list
end

-- Os grupos diretos e tudo o que eles herdam, cada grupo antes dos pais, sem repetir.
function Resolver.chain(catalog: Catalog, direct: { string }): { string }
	local order, seen = {}, {}
	local function visit(name: string)
		if seen[name] or catalog[name] == nil then
			return
		end
		seen[name] = true
		table.insert(order, name)
		for _, parent in catalog[name].parents do
			visit(parent)
		end
	end
	for _, name in direct do
		visit(name)
	end
	return order
end

export type Verdict = {
	value: boolean,
	-- "jogador", o nome do grupo, ou nil se nada deu a permissão (negada por padrão).
	source: string?,
	-- A entrada que decidiu (o próprio nó ou um curinga).
	entry: string?,
}

function Resolver.check(catalog: Catalog, state: State?, chain: { string }, node: string, now: number): Verdict
	if state then
		local personal: { [string]: boolean } = {}
		for key, entry in state.nodes do
			if active(entry.expires, now) then
				personal[key] = entry.value
			end
		end
		local value, entry = Nodes.lookup(personal, node)
		if value ~= nil then
			return { value = value, source = "jogador", entry = entry }
		end
	end
	for _, name in chain do
		local value, entry = Nodes.lookup(catalog[name].nodes, node)
		if value ~= nil then
			return { value = value, source = name, entry = entry }
		end
	end
	return { value = false, source = nil, entry = nil }
end

-- Maior valor de um limite entre os grupos (nil se nenhum define).
function Resolver.meta(catalog: Catalog, chain: { string }, key: string): number?
	local best: number? = nil
	for _, name in chain do
		local value = catalog[name].meta[key]
		if value ~= nil and (best == nil or value > best) then
			best = value
		end
	end
	return best
end

-- Remove o que venceu. Devolve se algo mudou.
function Resolver.purge(state: State, now: number): boolean
	local changed = false
	for name, expires in state.groups do
		if not active(expires, now) then
			state.groups[name] = nil
			changed = true
		end
	end
	for node, entry in state.nodes do
		if not active(entry.expires, now) then
			state.nodes[node] = nil
			changed = true
		end
	end
	return changed
end

-- Próximo vencimento (os.time) ou nil.
function Resolver.nextExpiry(state: State): number?
	local soonest: number? = nil
	local function consider(expires: number)
		if expires > 0 and (soonest == nil or expires < soonest) then
			soonest = expires
		end
	end
	for _, expires in state.groups do
		consider(expires)
	end
	for _, entry in state.nodes do
		consider(entry.expires)
	end
	return soonest
end

-- Quem age sobre outro jogador (punir, congelar, puxar) precisa ter cargo maior que o dele.
-- O dono age sobre qualquer um; ninguém age sobre o dono, a não ser outro dono.
function Resolver.outranks(
	actorWeight: number,
	actorOwner: boolean,
	targetWeight: number,
	targetOwner: boolean
): boolean
	if actorOwner then
		return true
	end
	if targetOwner then
		return false
	end
	return actorWeight > targetWeight
end

return Resolver
