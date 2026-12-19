--!strict
-- Testes do modelo do painel de Configs.

local ConfigTemplate = require(script.Parent.ConfigTemplate)

local function manifests(): { any }
	return {
		{
			name = "Economy",
			Config = { salary = 100, mode = "normal", prices = { bread = 5 } },
			ConfigRules = {
				salary = { description = "Salário por hora", min = 0, max = 1000, integer = true },
				mode = { description = "Modo da economia", oneOf = { "normal", "evento" } },
				prices = { description = "Preços da loja" },
			},
		},
		{ name = "Chat" }, -- sem Config: não entra no painel
	}
end

return function(t)
	local expect = t.expect

	t.describe("encode", function()
		-- JSON estável: chaves em ordem, para o arquivo não mudar à toa.
		t.test("ordena as chaves e recua", function()
			expect.equal(ConfigTemplate.encode({ b = 1, a = "x" }), '{\n  "a": "x",\n  "b": 1\n}')
		end)

		-- Listas, objetos vazios, inteiros e textos com aspas.
		t.test("trata listas, vazios e escapes", function()
			expect.equal(ConfigTemplate.compact({ 1, 2 }), "[1, 2]")
			expect.equal(ConfigTemplate.encode({}), "[]")
			expect.equal(ConfigTemplate.encode(2.5), "2.5")
			expect.equal(ConfigTemplate.encode('diz "oi"'), '"diz \\"oi\\""')
		end)
	end)

	t.describe("build", function()
		-- Só módulos com Config entram, com todos os valores atuais.
		t.test("monta uma chave por módulo com Config", function()
			local template = ConfigTemplate.build(manifests())
			expect.deepEqual(template.keys, { "Economy" })
			expect.deepEqual(template.entries.Economy, { salary = 100, mode = "normal", prices = { bread = 5 } })
		end)

		-- A descrição explica cada campo, com limites e padrão.
		t.test("descreve os campos com as regras", function()
			local description = ConfigTemplate.build(manifests()).descriptions.Economy
			expect.contains(description, "salary: Salário por hora (inteiro; de 0 a 1000). Padrão: 100")
			expect.contains(description, "um destes: normal, evento")
		end)
	end)

	t.describe("compare", function()
		-- Painel vazio: avisa que a chave falta.
		t.test("aponta chave que falta no painel", function()
			local report = ConfigTemplate.compare(manifests(), nil)
			expect.deepEqual(report, { "Economy: falta no painel (crie a chave com o modelo)" })
		end)

		-- Painel igual ao modelo (mesmo com valores ajustados): nada a fazer.
		t.test("painel em dia não gera aviso", function()
			local report = ConfigTemplate.compare(manifests(), {
				Economy = { salary = 250, mode = "evento", prices = { bread = 7 } },
				-- As chaves de textos não são de módulo: o Text.compare cuida delas.
				TextosPtBr = {},
				TextosEn = {},
			})
			expect.deepEqual(report, {})
		end)

		-- Campo novo no código, campo velho no painel, valor fora da regra e chave órfã.
		t.test("aponta cada diferença", function()
			local report = ConfigTemplate.compare(manifests(), {
				Economy = { salary = 5000, mode = "normal", old = 1 },
				Bank = { x = 1 },
			})
			local text = table.concat(report, "\n")
			expect.contains(text, "Economy.prices: campo novo no código")
			expect.contains(text, "salary precisa ser no máximo 1000")
			expect.contains(text, "chave desconhecida: old")
			expect.contains(text, "Bank: chave no painel sem módulo com Config")
		end)
	end)

	-- O arquivo tem o JSON pronto para colar e a tabela dos campos.
	t.test("markdown traz o JSON e a tabela", function()
		local text = ConfigTemplate.markdown(manifests())
		expect.contains(text, "## Economy")
		expect.contains(text, '```json\n{\n  "mode": "normal",')
		expect.contains(text, "| `salary` | Salário por hora (inteiro; de 0 a 1000) | `100` |")
	end)
end
