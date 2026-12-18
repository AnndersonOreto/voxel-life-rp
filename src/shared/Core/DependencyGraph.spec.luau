--!strict
-- Testes da ordenação de módulos por dependências.

local DependencyGraph = require(script.Parent.DependencyGraph)

local function node(dependencies: { string }, enabled: boolean?): DependencyGraph.Node
	return { dependencies = dependencies, enabled = enabled ~= false }
end

return function(t)
	local expect = t.expect

	t.describe("ordem", function()
		-- Dependências sempre carregam antes de quem depende delas.
		t.test("coloca as dependências primeiro", function()
			local result = DependencyGraph.resolve({
				Police = node({ "Jobs", "Economy" }),
				Jobs = node({ "Economy" }),
				Economy = node({}),
			})
			expect.deepEqual(result.order, { "Economy", "Jobs", "Police" })
		end)

		-- Módulos sem relação entre si saem em ordem alfabética, sempre igual.
		t.test("é estável para módulos independentes", function()
			local result = DependencyGraph.resolve({ Zeta = node({}), Alpha = node({}), Mid = node({}) })
			expect.deepEqual(result.order, { "Alpha", "Mid", "Zeta" })
		end)

		-- Nenhum módulo: lista vazia, sem erro.
		t.test("aceita lista vazia", function()
			local result = DependencyGraph.resolve({})
			expect.deepEqual(result.order, {})
		end)
	end)

	t.describe("problemas", function()
		-- Um módulo desligado não entra na ordem.
		t.test("marca módulo desligado", function()
			local result = DependencyGraph.resolve({ Economy = node({}, false) })
			expect.equal(result.status.Economy, "disabled")
			expect.deepEqual(result.order, {})
		end)

		-- Quem depende de um módulo desligado avisa qual é a dependência.
		t.test("dependente de desligado fica indisponível", function()
			local result = DependencyGraph.resolve({ Economy = node({}, false), Jobs = node({ "Economy" }) })
			expect.equal(result.status.Jobs, "dependencyUnavailable")
			expect.equal(result.reasons.Jobs, "Economy")
		end)

		-- Depender de um módulo que não existe é apontado com o nome que falta.
		t.test("aponta dependência ausente", function()
			local result = DependencyGraph.resolve({ Jobs = node({ "Ghost" }) })
			expect.equal(result.status.Jobs, "missingDependency")
			expect.equal(result.reasons.Jobs, "Ghost")
		end)

		-- A falta se espalha: quem depende de um módulo com dependência ausente também não carrega.
		t.test("propaga dependência ausente", function()
			local result = DependencyGraph.resolve({ Jobs = node({ "Ghost" }), Police = node({ "Jobs" }) })
			expect.equal(result.status.Police, "dependencyUnavailable")
		end)

		-- A depende de B e B depende de A: os dois ficam marcados, com o caminho do ciclo.
		t.test("detecta ciclo", function()
			local result = DependencyGraph.resolve({ A = node({ "B" }), B = node({ "A" }) })
			expect.equal(result.status.A, "cycle")
			expect.equal(result.status.B, "cycle")
			expect.contains(result.reasons.A, "A -> B -> A")
		end)

		-- Um módulo que depende de si mesmo é um ciclo.
		t.test("detecta auto-dependência", function()
			local result = DependencyGraph.resolve({ A = node({ "A" }) })
			expect.equal(result.status.A, "cycle")
		end)

		-- Um ciclo não impede os módulos de fora dele de carregarem.
		t.test("ciclo não afeta o resto", function()
			local result = DependencyGraph.resolve({
				A = node({ "B" }),
				B = node({ "A" }),
				C = node({ "A" }),
				D = node({}),
			})
			expect.equal(result.status.C, "dependencyUnavailable")
			expect.equal(result.status.D, "ready")
			expect.deepEqual(result.order, { "D" })
		end)
	end)
end
