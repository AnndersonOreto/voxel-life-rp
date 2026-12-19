--!strict
-- Testes dos nomes de banco e chave: o formato com o ID do usuário é o que o RTBF reconhece.

local Keys = require(script.Parent.Keys)

return function(t)
	local expect = t.expect

	t.test("global e jogador na cidade usam o ID do usuário", function()
		expect.deepEqual({ Keys.locate("global", 123) }, { "Jogador", "User_123" })
		expect.deepEqual({ Keys.locate("player", 123, "geral-1", 2) }, { "JogadorCidade_123", "geral-1_T2" })
	end)

	t.test("estado da cidade por cidade e temporada", function()
		expect.deepEqual({ Keys.locate("city", nil, "vip-1", 1) }, { "Cidade", "vip-1_T1" })
	end)

	t.test("recusa cidade, temporada e usuário inválidos", function()
		expect.falsy(pcall(Keys.locate, "player", 123, "Geral 1", 1))
		expect.falsy(pcall(Keys.locate, "player", 123, "geral-1", 0))
		expect.falsy(pcall(Keys.locate, "global", 1.5))
		expect.falsy(pcall(Keys.locate, "global", nil))
	end)

	t.test("nomes cabem no limite", function()
		local store, key = Keys.locate("player", 9999999999, string.rep("a", 24), 9999)
		expect.truthy(#store <= Keys.MAX_LENGTH and #key <= Keys.MAX_LENGTH, `{store} / {key}`)
	end)
end
