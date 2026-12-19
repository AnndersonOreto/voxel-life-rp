--!strict
-- Testes das funções de texto e idioma.

local Text = require(script.Parent.Text)

return function(t)
	local expect = t.expect

	t.describe("normalize", function()
		-- Português da conta vira pt-br; qualquer outro idioma vira en.
		t.test("idioma da conta vira idioma do jogo", function()
			expect.equal(Text.normalize("pt-br"), "pt-br")
			expect.equal(Text.normalize("pt-PT"), "pt-br")
			expect.equal(Text.normalize("en-us"), "en")
			expect.equal(Text.normalize("es-es"), "en")
			expect.equal(Text.normalize(nil), "pt-br")
		end)
	end)

	t.describe("fill", function()
		t.test("troca as variáveis", function()
			expect.equal(
				Text.fill("Olá, {name}! Você tem {n_casas}.", { name = "Ana", n_casas = 2 }),
				"Olá, Ana! Você tem 2."
			)
		end)

		-- Variável sem valor fica à vista, para o erro aparecer no teste.
		t.test("variável sem valor fica como está", function()
			expect.equal(Text.fill("Olá, {name}!", {}), "Olá, {name}!")
		end)

		-- Inteiros sem casas decimais; frações como estão.
		t.test("números", function()
			expect.equal(Text.fill("{a} {b}", { a = 1500, b = 2.5 }), "1500 2.5")
		end)
	end)

	t.describe("pluralKeys", function()
		t.test("escolhe a chave pela quantidade", function()
			expect.deepEqual(Text.pluralKeys("casa", 1), { "casa.one" })
			expect.deepEqual(Text.pluralKeys("casa", -1), { "casa.one" })
			expect.deepEqual(Text.pluralKeys("casa", 3), { "casa.other" })
			expect.deepEqual(Text.pluralKeys("casa", 0), { "casa.zero", "casa.other" })
		end)
	end)

	t.describe("params", function()
		t.test("lista as variáveis sem repetir", function()
			expect.deepEqual(Text.params("{b} e {a}, de novo {b}"), { "a", "b" })
		end)
	end)

	t.describe("catalog", function()
		-- Junta os textos e acusa chave repetida entre módulos e idioma que o jogo não usa.
		t.test("junta e acusa conflitos", function()
			local catalog, owners, problems = Text.catalog({
				{ name = "A", Locale = { ["pt-br"] = { ["a.x"] = "X" }, en = { ["a.x"] = "X en" } } },
				{ name = "B", Locale = { ["pt-br"] = { ["a.x"] = "outro" }, es = { ["b.y"] = "Y" } } },
			} :: any)
			expect.equal(catalog["pt-br"]["a.x"], "X")
			expect.equal(catalog.en["a.x"], "X en")
			expect.equal(owners["a.x"], "A")
			expect.deepEqual(problems, { "B: idioma es não é usado pelo jogo", "a.x existe em A e em B" })
		end)
	end)

	t.describe("csv", function()
		-- Formato da tabela de localização do Roblox; aspas onde precisa.
		t.test("gera o CSV da tabela de localização", function()
			local csv = Text.csv({
				{
					name = "Hello",
					Locale = {
						["pt-br"] = { ["hello.b"] = 'Diz "oi", {name}', ["hello.a"] = "A" },
						en = { ["hello.b"] = "Says hi, {name}", ["hello.a"] = "A en" },
					},
				},
			} :: any)
			expect.equal(
				csv,
				"Key,Source,Context,Example,en\n"
					.. "hello.a,A,,Módulo Hello,A en\n"
					.. 'hello.b,"Diz ""oi"", {name}",,Módulo Hello,"Says hi, {name}"\n'
			)
		end)
	end)
end
