--!strict
-- Exemplo para os testes do Loader. Não é um módulo do jogo.
return {
	name = "BadRules",
	Config = { limit = 3 },
	ConfigRules = { limit = { min = 5, max = 1 } },
}
