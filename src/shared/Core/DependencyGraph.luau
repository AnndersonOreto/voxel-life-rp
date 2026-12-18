--!strict
-- Ordena os módulos pelas dependências e aponta problemas, sem carregar nada.
-- Código puro (sem serviços do Roblox), para poder ser testado isoladamente.
--
-- Entrada: nome -> { dependencies, enabled }
-- Saída:
--   order   = nomes prontos para carregar, dependências sempre antes de quem depende
--   status  = nome -> "ready" | "disabled" | "missingDependency" | "dependencyUnavailable" | "cycle"
--   reasons = nome -> explicação curta (qual dependência, qual ciclo)

export type Node = {
	dependencies: { string },
	enabled: boolean,
}

export type GraphStatus = "ready" | "disabled" | "missingDependency" | "dependencyUnavailable" | "cycle"

export type Resolution = {
	order: { string },
	status: { [string]: GraphStatus },
	reasons: { [string]: string },
}

local DependencyGraph = {}

function DependencyGraph.resolve(nodes: { [string]: Node }): Resolution
	local order: { string } = {}
	local status: { [string]: GraphStatus } = {}
	local reasons: { [string]: string } = {}

	local visitState: { [string]: "visiting" | "done" } = {}
	local stack: { string } = {}

	local function visit(name: string)
		local state = visitState[name]
		if state == "done" then
			return
		end
		if state == "visiting" then
			-- Achamos um ciclo: todos do ponto em que "name" entrou na pilha até o topo.
			local first = table.find(stack, name) :: number
			local members = {}
			for i = first, #stack do
				table.insert(members, stack[i])
			end
			table.insert(members, name)
			local path = table.concat(members, " -> ")
			for i = first, #stack do
				status[stack[i]] = "cycle"
				reasons[stack[i]] = path
			end
			return
		end

		local node = nodes[name]
		if not node.enabled then
			visitState[name] = "done"
			status[name] = "disabled"
			return
		end

		visitState[name] = "visiting"
		table.insert(stack, name)

		for _, dependency in node.dependencies do
			if nodes[dependency] == nil then
				if status[name] == nil then
					status[name] = "missingDependency"
					reasons[name] = dependency
				end
			else
				visit(dependency)
			end
		end

		table.remove(stack)
		visitState[name] = "done"

		if status[name] ~= nil then
			return -- já marcado como ciclo ou dependência ausente
		end
		for _, dependency in node.dependencies do
			if status[dependency] ~= "ready" then
				status[name] = "dependencyUnavailable"
				reasons[name] = dependency
				return
			end
		end
		status[name] = "ready"
		table.insert(order, name)
	end

	-- Ordem alfabética para o resultado ser sempre o mesmo.
	local names = {}
	for name in nodes do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		visit(name)
	end

	return { order = order, status = status, reasons = reasons }
end

return DependencyGraph
