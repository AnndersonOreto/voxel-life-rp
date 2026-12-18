--!strict
-- Testes das regras de configuração dos módulos.

local ConfigLayer = require(script.Parent.ConfigLayer)

local DEFAULTS = { price = 10, mode = "normal", enabled = true, secret = 7, slots = 4, prices = { a = 1 } }
local RULES = {
	price = { min = 0, max = 100, integer = true },
	mode = { oneOf = { "normal", "evento" } },
	secret = { private = true },
	slots = { restart = true },
}

local function manifest(): any
	return { name = "Tuned", Config = DEFAULTS, ConfigRules = RULES }
end

return function(t)
	local expect = t.expect

	t.describe("resolve", function()
		-- Sem ajustes, valem os padrões (numa cópia, para o manifesto não ser alterado).
		t.test("sem ajuste usa os padrões", function()
			local values, problems = ConfigLayer.resolve(DEFAULTS, RULES, nil)
			expect.deepEqual(values, DEFAULTS)
			expect.deepEqual(problems, {})
			values.prices.a = 99
			expect.equal(DEFAULTS.prices.a, 1)
		end)

		-- Ajustes válidos substituem só as chaves enviadas.
		t.test("aplica ajustes válidos", function()
			local values = ConfigLayer.resolve(DEFAULTS, RULES, { price = 50, mode = "evento" })
			expect.equal(values.price, 50)
			expect.equal(values.mode, "evento")
			expect.equal(values.secret, 7)
		end)

		-- Tipo errado é ignorado; o motivo cita a chave e o valor que continua valendo.
		t.test("ignora tipo errado e explica", function()
			local values, problems = ConfigLayer.resolve(DEFAULTS, RULES, { price = "50" })
			expect.equal(values.price, 10)
			expect.contains(problems[1], "price precisa ser um número")
			expect.contains(problems[1], "segue 10")
		end)

		-- Fora da faixa, fração em inteiro, NaN e valor fora da lista são recusados.
		t.test("respeita as regras", function()
			local cases = {
				{ price = 101 },
				{ price = -1 },
				{ price = 1.5 },
				{ price = 0 / 0 },
				{ mode = "festa" },
			}
			for _, overrides in cases do
				local values, problems = ConfigLayer.resolve(DEFAULTS, RULES, overrides)
				expect.equal(#problems, 1)
				expect.equal(values.price, 10)
				expect.equal(values.mode, "normal")
			end
		end)

		-- Chave que o módulo não conhece é apontada (pega erro de digitação no painel).
		t.test("aponta chave desconhecida", function()
			local _, problems = ConfigLayer.resolve(DEFAULTS, RULES, { prcie = 5 })
			expect.contains(problems[1], "chave desconhecida: prcie")
		end)

		-- O valor no painel precisa ser um objeto JSON; outra coisa é ignorada inteira.
		t.test("ignora ajuste que não é objeto", function()
			local values, problems = ConfigLayer.resolve(DEFAULTS, RULES, 42)
			expect.deepEqual(values, DEFAULTS)
			expect.contains(problems[1], "objeto JSON")
		end)
	end)

	t.describe("validateRules", function()
		-- Regras coerentes passam.
		t.test("aceita regras boas", function()
			expect.equal(ConfigLayer.validateRules(DEFAULTS, RULES), nil)
			expect.equal(ConfigLayer.validateRules(DEFAULTS, nil), nil)
		end)

		-- Erros no manifesto aparecem antes do jogo rodar.
		t.test("aponta regras com erro", function()
			expect.contains(ConfigLayer.validateRules(DEFAULTS, { ghost = {} }), "não tem valor padrão")
			expect.contains(ConfigLayer.validateRules(DEFAULTS, { price = { min = 5, max = 1 } }), "maior que max")
			expect.contains(ConfigLayer.validateRules(DEFAULTS, { mode = { min = 1 } }), "só valem para números")
			expect.contains(ConfigLayer.validateRules(DEFAULTS, { price = { max = 5 } }), "não segue a própria regra")
		end)
	end)

	t.describe("live", function()
		-- No início, os ajustes valem sem disparar o evento de mudança.
		t.test("start aplica tudo sem avisar", function()
			local live = ConfigLayer.live(manifest())
			local fired = false
			live.changed:Connect(function()
				fired = true
			end)
			local result = live:apply({ price = 20, slots = 8 }, "start")
			expect.equal(live.values.price, 20)
			expect.equal(live.values.slots, 8)
			expect.deepEqual(result.changed, { "price", "slots" })
			expect.falsy(fired)
		end)

		-- Ao vivo, a mesma tabela é atualizada e o evento traz as chaves que mudaram.
		t.test("live atualiza no lugar e avisa", function()
			local live = ConfigLayer.live(manifest())
			local values = live.values
			local received = nil
			live.changed:Connect(function(keys)
				received = keys
			end)
			live:apply({ price = 30 }, "live")
			expect.equal(values.price, 30)
			expect.deepEqual(received, { "price" })
		end)

		-- Remover o ajuste volta ao padrão, e isso também conta como mudança.
		t.test("tirar o ajuste volta ao padrão", function()
			local live = ConfigLayer.live(manifest())
			live:apply({ price = 30 }, "live")
			local result = live:apply(nil, "live")
			expect.equal(live.values.price, 10)
			expect.deepEqual(result.changed, { "price" })
		end)

		-- Chaves com restart não mudam ao vivo; ficam pendentes.
		t.test("restart fica pendente ao vivo", function()
			local live = ConfigLayer.live(manifest())
			local result = live:apply({ slots = 8 }, "live")
			expect.equal(live.values.slots, 4)
			expect.deepEqual(result.pending, { "slots" })
		end)

		-- Valores privados não vão para o cliente.
		t.test("publicValues esconde os privados", function()
			local live = ConfigLayer.live(manifest())
			expect.equal(live:publicValues().secret, nil)
			expect.equal(live:publicValues().price, 10)
		end)

		-- O cliente copia o que o servidor mandou, mas os privados ficam no padrão.
		t.test("mirror mantém privados no padrão", function()
			local live = ConfigLayer.live(manifest())
			live:apply({ price = 40, secret = 99 }, "mirror")
			expect.equal(live.values.price, 40)
			expect.equal(live.values.secret, 7)
		end)

		-- check confere um valor antes de aceitar (usado pelo /config set).
		t.test("check confere chave e valor", function()
			local live = ConfigLayer.live(manifest())
			expect.equal(live:check("price", 50), nil)
			expect.contains(live:check("price", 500), "no máximo 100")
			expect.contains(live:check("nope", 1), "chave desconhecida")
		end)
	end)
end
