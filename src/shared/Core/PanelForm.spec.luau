--!strict
-- Testes da montagem do texto do comando pelos formulários do painel.

local PanelForm = require(script.Parent.PanelForm)

return function(t)
	local expect = t.expect

	local GIVE = {
		path = "eco give",
		city = true,
		args = {
			{ name = "target", type = "player", label = "jogador" },
			{ name = "amount", type = "number", label = "valor" },
			{ name = "account", type = "choice", label = "conta", optional = true },
			{ name = "reason", type = "text", label = "motivo", optional = true },
		},
	}

	t.test("monta o comando com os valores e a cidade", function()
		expect.equal(PanelForm.buildCommand(GIVE, { "Chumiga", "1.500" }, nil), "/eco give Chumiga 1.500")
		expect.equal(
			PanelForm.buildCommand(GIVE, { " Chumiga ", "2k", "wallet", "pagamento do evento" }, "geral-2"),
			"/eco give Chumiga 2k wallet pagamento do evento -c geral-2"
		)
	end)

	t.test("campo obrigatório vazio e opcional pulado no meio são recusados", function()
		local text, problem, field = PanelForm.buildCommand(GIVE, { "Chumiga", "" }, nil)
		expect.equal(text, nil)
		expect.equal(problem, "required")
		expect.equal(field, "valor")
		local LOGS = {
			path = "logs",
			args = {
				{ name = "filter", type = "string", label = "filtro", optional = true },
				{ name = "period", type = "duration", label = "período", optional = true },
			},
		}
		local _, gap, gapField = PanelForm.buildCommand(LOGS, { "", "2h" }, nil)
		expect.equal(gap, "gap")
		expect.equal(gapField, "filtro")
		-- Uma escolha pode ficar de fora: o comando entende.
		expect.equal(
			PanelForm.buildCommand(GIVE, { "Chumiga", "10", "", "motivo" }, nil),
			"/eco give Chumiga 10 motivo"
		)
	end)

	t.test("palavra com espaço vai entre aspas (e as aspas digitadas somem)", function()
		local action = { path = "perm group create", args = { { name = "name", type = "string", label = "nome" } } }
		expect.equal(PanelForm.buildCommand(action, { 'meu "grupo"' }, nil), '/perm group create "meu grupo"')
	end)

	t.test("argumento no meio do caminho: /perm user <jogador> info", function()
		local action = {
			path = "perm user group add",
			args = {
				{ name = "target", type = "player", label = "jogador" },
				{ name = "group", type = "string", label = "grupo" },
				{ name = "duration", type = "duration", label = "duração", optional = true },
			},
			steps = {
				{ word = "perm" },
				{ word = "user" },
				{ arg = 1 },
				{ word = "group" },
				{ word = "add" },
				{ arg = 2 },
				{ arg = 3 },
			},
		}
		expect.equal(PanelForm.buildCommand(action, { "Chumiga", "vip" }, nil), "/perm user Chumiga group add vip")
		expect.equal(
			PanelForm.buildCommand(action, { "Chumiga", "vip", "7d" }, nil),
			"/perm user Chumiga group add vip 7d"
		)
		local _, problem = PanelForm.buildCommand(action, { "", "vip" }, nil)
		expect.equal(problem, "required")
	end)

	t.test("comando sem [-c] ignora a cidade", function()
		local action = { path = "lobby", args = {} }
		expect.equal(PanelForm.buildCommand(action, {}, "geral-2"), "/lobby")
	end)

	t.test("acha o primeiro <jogador> para as ações rápidas", function()
		expect.equal(PanelForm.playerArg(GIVE), 1)
		expect.equal(PanelForm.playerArg({ path = "x", args = { { name = "a", type = "string" } } }), nil)
	end)
end
