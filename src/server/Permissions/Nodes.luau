--!strict
-- Nós de permissão no estilo LuckPerms (funções puras).
--
--   "eco.give"         uma ação
--   "eco.give.others"  a mesma ação em outros jogadores
--   "eco.*"            tudo do módulo eco
--   "*"                tudo
--
-- Ao conferir "eco.give.others", vale o primeiro que existir, do mais específico
-- para o mais geral: "eco.give.others", "eco.give.*", "eco.*", "*". false nega.

local Nodes = {}

-- Nó válido: partes com letras minúsculas, números e _, separadas por ponto; a última pode ser *.
function Nodes.valid(node: any): boolean
	if type(node) ~= "string" or #node == 0 or #node > 100 then
		return false
	end
	if node == "*" then
		return true
	end
	local parts = string.split(node, ".")
	for index, part in parts do
		if part == "*" and index == #parts and index > 1 then
			continue
		end
		if not string.match(part, "^[a-z0-9_]+$") then
			return false
		end
	end
	return true
end

-- Do mais específico para o mais geral: "a.b.c" → { "a.b.c", "a.b.*", "a.*", "*" }.
function Nodes.candidates(node: string): { string }
	local list = { node }
	local parts = string.split(node, ".")
	if parts[#parts] == "*" then
		table.remove(parts)
	end
	for count = #parts - 1, 1, -1 do
		table.insert(list, table.concat(parts, ".", 1, count) .. ".*")
	end
	if node ~= "*" then
		table.insert(list, "*")
	end
	return list
end

-- Valor de um nó numa tabela { [nó] = true|false }, ou nil se nada ali vale para ele.
-- Devolve também qual entrada decidiu.
function Nodes.lookup(entries: { [string]: boolean }, node: string): (boolean?, string?)
	for _, candidate in Nodes.candidates(node) do
		local value = entries[candidate]
		if value ~= nil then
			return value, candidate
		end
	end
	return nil, nil
end

return Nodes
