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

	local CATALOG = {
		["pt-br"] = { ["shop.price"] = "Preço: {value}", ["shop.title"] = "Loja" },
		en = { ["shop.price"] = "Price: {value}", ["shop.title"] = "Shop" },
	}

	t.describe("overrides", function()
		-- Só vale o que difere do código, existe no código e tem as mesmas variáveis.
		t.test("filtra o painel", function()
			local overrides, problems = Text.overrides(CATALOG, {
				["pt-br"] = { ["shop.title"] = "Loja", ["shop.price"] = "Custa {value}" },
				en = {
					["shop.title"] = "Store",
					["shop.price"] = "Price: {valor}",
					["shop.nada"] = "x",
					["shop.n"] = 3,
				},
			})
			expect.deepEqual(
				overrides,
				{ ["pt-br"] = { ["shop.price"] = "Custa {value}" }, en = { ["shop.title"] = "Store" } }
			)
			expect.deepEqual(problems, {
				"TextosEn.shop.n: o texto precisa ser um texto entre aspas",
				"TextosEn.shop.nada: chave que não existe no código (ignorada)",
				"TextosEn.shop.price: usa as variáveis [valor], mas o texto precisa de [value] (ignorado)",
			})
		end)

		t.test("painel que não é objeto", function()
			local overrides, problems = Text.overrides(CATALOG, { en = "oi" })
			expect.deepEqual(overrides, { ["pt-br"] = {}, en = {} })
			expect.deepEqual(problems, { "TextosEn: no painel não é um objeto JSON" })
		end)
	end)

	t.describe("compare", function()
		t.test("aponta chave e texto que faltam no painel", function()
			local report = Text.compare(CATALOG, { ["pt-br"] = { ["shop.title"] = "Loja" } })
			expect.deepEqual(report, {
				"TextosPtBr.shop.price: texto novo no código, falta no painel",
				"TextosEn: falta no painel (crie a chave com o modelo)",
			})
		end)

		-- Painel com todos os textos (mesmo editados) está em dia.
		t.test("painel em dia não gera aviso", function()
			local report = Text.compare(CATALOG, {
				["pt-br"] = Text.panelValue(CATALOG, "pt-br"),
				en = { ["shop.price"] = "Cost: {value}", ["shop.title"] = "Store" },
			})
			expect.deepEqual(report, {})
		end)
	end)

	t.describe("panelJson e markdown", function()
		-- JSON em ordem, uma chave por linha, com aspas escapadas.
		t.test("panelJson", function()
			local json = Text.panelJson({ en = { ["a.b"] = 'Say "hi"', ["a.a"] = "A" } } :: any, "en")
			expect.equal(json, '{\n  "a.a": "A",\n  "a.b": "Say \\"hi\\""\n}')
		end)

		t.test("markdown traz as duas chaves e a tabela", function()
			local text = Text.markdown({
				{ name = "Shop", Locale = CATALOG } :: any,
			})
			expect.contains(text, "## TextosPtBr (pt-br)")
			expect.contains(text, "## TextosEn (en)")
			expect.contains(text, '"shop.title": "Shop"')
			expect.contains(text, "| `shop.price` | Shop | Preço: {value} | Price: {value} |")
		end)
	end)
end
