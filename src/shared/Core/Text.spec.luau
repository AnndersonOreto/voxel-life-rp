--!strict
-- Testes das funções de texto e idioma.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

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

	t.describe("parse", function()
		-- Comentários e linhas vazias são ignorados; espaços em volta do = também.
		t.test("lê chave = texto", function()
			local texts, problems = Text.parse(
				"# comentário\n\nshop.title = Loja\r\nshop.price=Preço: {value}\nshop.note = A = B\nshop.two = Linha 1\\nLinha 2\n",
				"pt_br.txt"
			)
			expect.deepEqual(texts, {
				["shop.title"] = "Loja",
				["shop.price"] = "Preço: {value}",
				["shop.note"] = "A = B",
				["shop.two"] = "Linha 1\nLinha 2",
			})
			expect.deepEqual(problems, {})
		end)

		-- Cada problema diz o arquivo e a linha.
		t.test("acusa linha inválida, chave inválida e repetida", function()
			local texts, problems = Text.parse("shop.a = A\nsem igual\nshop b = B\nshop.a = De novo", "en_us.txt")
			expect.deepEqual(texts, { ["shop.a"] = "A" })
			expect.deepEqual(problems, {
				'en_us.txt:2: linha sem "chave = texto"',
				'en_us.txt:3: chave inválida "shop b" (use letras, números, _ e .)',
				"en_us.txt:4: shop.a repetida",
			})
		end)
	end)

	t.describe("load", function()
		t.test("lê os dois arquivos da pasta", function()
			local folder = Instance.new("Folder")
			local ptBr = Instance.new("StringValue")
			ptBr.Name = "pt_br"
			ptBr.Value = "shop.title = Loja"
			ptBr.Parent = folder
			local catalog, problems = Text.load(folder)
			expect.deepEqual(catalog, { ["pt-br"] = { ["shop.title"] = "Loja" }, en = {} })
			expect.deepEqual(problems, { "falta o arquivo en_us.txt" })
			folder:Destroy()
		end)

		-- Os arquivos do jogo existem e não têm erro de formato.
		t.test("arquivos do jogo sem problemas", function()
			local _, problems = Text.load(ReplicatedStorage.Shared.Lang)
			expect.deepEqual(problems, {})
		end)
	end)

	t.test("withMoney formata o dinheiro no idioma de quem lê", function()
		local args = { name = "Ana", amount = { money = 1500 } }
		expect.deepEqual(Text.withMoney("pt-br", args), { name = "Ana", amount = "$1.500" })
		expect.deepEqual(Text.withMoney("en", args), { name = "Ana", amount = "$1,500" })
		expect.equal(Text.withMoney("en", nil), nil)
		local function translate(key: string): string
			return `<{key}>`
		end
		expect.equal(Text.withMoney("en", { job = { text = "core.job.medico" } }, translate).job, "<core.job.medico>")
	end)

	t.test("clock conta minutos e, acima de uma hora, horas", function()
		expect.equal(Text.clock(754), "12:34")
		expect.equal(Text.clock(0.2), "0:01")
		expect.equal(Text.clock(-5), "0:00")
		expect.equal(Text.clock(3661), "1:01:01")
	end)

	t.test("keys junta as chaves dos idiomas", function()
		expect.deepEqual(Text.keys({ ["pt-br"] = { b = "B", a = "A" }, en = { c = "C", a = "A" } }), { "a", "b", "c" })
	end)
end
