--!strict
-- Testes da conferência dos argumentos que chegam do cliente.

local Validators = require(script.Parent.Validators)

local function accepts(types: { string }, ...: any): boolean
	local ok = Validators.check(types, { ... }, select("#", ...))
	return ok
end

return function(t)
	local expect = t.expect

	t.describe("tipos básicos", function()
		-- Cada tipo aceita valores do próprio tipo.
		t.test("aceita valores corretos", function()
			expect.truthy(accepts({ "string", "number", "integer", "boolean" }, "oi", 1.5, 3, true))
			expect.truthy(accepts({ "Vector3", "CFrame", "Color3" }, Vector3.one, CFrame.new(), Color3.new()))
			expect.truthy(accepts({ "table", "any" }, {}, "qualquer coisa"))
		end)

		-- Tipo trocado é recusado, com o motivo.
		t.test("recusa tipo errado e explica", function()
			local ok, reason = Validators.check({ "string" }, { 123 }, 1)
			expect.falsy(ok)
			expect.contains(reason, "argumento 1 inválido")
		end)

		-- Inteiro não aceita fração.
		t.test("integer recusa 1.5", function()
			expect.falsy(accepts({ "integer" }, 1.5))
		end)
	end)

	t.describe("valores perigosos", function()
		-- NaN e infinito quebram contas de dinheiro e posição.
		t.test("recusa NaN e infinito", function()
			expect.falsy(accepts({ "number" }, 0 / 0))
			expect.falsy(accepts({ "number" }, math.huge))
			expect.falsy(accepts({ "number" }, -math.huge))
		end)

		-- Vetores e CFrames com NaN também são recusados.
		t.test("recusa Vector3 e CFrame com NaN", function()
			expect.falsy(accepts({ "Vector3" }, Vector3.new(0 / 0, 0, 0)))
			expect.falsy(accepts({ "CFrame" }, CFrame.new(math.huge, 0, 0)))
		end)

		-- Textos muito longos são recusados; o limite exato ainda passa.
		t.test("limita o tamanho do texto", function()
			expect.truthy(accepts({ "string" }, string.rep("a", Validators.MAX_STRING_LENGTH)))
			expect.falsy(accepts({ "string" }, string.rep("a", Validators.MAX_STRING_LENGTH + 1)))
		end)

		-- Texto com bytes que não são UTF-8 válido é recusado.
		t.test("recusa texto com UTF-8 inválido", function()
			expect.falsy(accepts({ "string" }, "\255\254"))
		end)
	end)

	t.describe("quantidade de argumentos", function()
		-- Argumentos além dos declarados são recusados.
		t.test("recusa argumentos a mais", function()
			expect.falsy(accepts({ "string" }, "a", "b"))
		end)

		-- Obrigatório faltando é recusado; opcional faltando é aceito.
		t.test("trata obrigatório e opcional", function()
			expect.falsy(accepts({ "string" }))
			expect.truthy(accepts({ "string?" }))
			expect.truthy(accepts({ "string?", "number" }, nil, 5))
		end)

		-- Opcional presente também é conferido.
		t.test("confere o opcional quando vem", function()
			expect.falsy(accepts({ "string?" }, 5))
		end)
	end)

	t.describe("manifesto", function()
		-- Tipos com erro de digitação são apontados antes do jogo rodar.
		t.test("reconhece os tipos válidos", function()
			expect.truthy(Validators.isKnownType("Vector3?"))
			expect.falsy(Validators.isKnownType("strng"))
		end)
	end)
end
