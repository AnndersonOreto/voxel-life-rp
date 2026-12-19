--!strict
-- Exemplo para os testes do Loader. Não é um módulo do jogo.
return {
	name = "Tuned",
	Config = { price = 10, mode = "normal", secret = 7, slots = 4 },
	ConfigRules = {
		price = { min = 0, max = 100, integer = true },
		mode = { oneOf = { "normal", "evento" } },
		secret = { private = true },
		slots = { restart = true },
	},
	Locale = {
		["pt-br"] = { ["tuned.title"] = "Ajustado, {name}" },
		en = { ["tuned.title"] = "Tuned, {name}" },
	},
}
