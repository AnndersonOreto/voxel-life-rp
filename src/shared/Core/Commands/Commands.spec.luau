--!strict
-- Testes da leitura dos comandos: palavras, tipos de argumento, subcomandos e erros.

local ArgTypes = require(script.Parent.ArgTypes)
local Commands = require(script.Parent)

return function(t)
	local expect = t.expect

	local ROOTS: { [string]: any } = {
		eco = {
			description = "eco",
			permission = "eco.use",
			aliases = { "economia" },
			subcommands = {
				give = {
					description = "give",
					permission = "eco.give",
					args = {
						{ name = "target", type = "player" },
						{ name = "amount", type = "number", min = 1 },
						{ name = "account", type = "choice", options = { "money", "wallet" }, optional = true },
					},
					city = true,
				},
				top = { description = "top" },
			},
		},
		perm = {
			description = "perm",
			permission = "perm.edit",
			subcommands = {
				user = {
					description = "user",
					args = { { name = "target", type = "player" } },
					subcommands = {
						info = { description = "info" },
						set = {
							description = "set",
							args = {
								{ name = "node", type = "string" },
								{ name = "value", type = "boolean", optional = true },
								{ name = "duration", type = "duration", optional = true },
							},
						},
					},
				},
			},
		},
		say = {
			description = "say",
			permission = "say.use",
			args = { { name = "message", type = "text" } },
		},
	}

	t.describe("palavras", function()
		t.test("separa por espaço, respeita aspas e tira o -c", function()
			local tokens, city = Commands.tokenize('give "Fulano de Tal" 500 -c Geral-1')
			expect.deepEqual(tokens, { "give", "Fulano de Tal", "500" })
			expect.equal(city, "geral-1")
		end)
	end)

	t.describe("tipos", function()
		t.test("números no jeito brasileiro e internacional", function()
			expect.equal(ArgTypes.number("1000"), 1000)
			expect.equal(ArgTypes.number("1.000"), 1000)
			expect.equal(ArgTypes.number("1.000.000"), 1000000)
			expect.equal(ArgTypes.number("1,5"), 1.5)
			expect.equal(ArgTypes.number("1.5"), 1.5)
			expect.equal(ArgTypes.number("2k"), 2000)
			expect.equal(ArgTypes.number("1,5m"), 1500000)
			expect.equal(ArgTypes.number("-20"), -20)
			expect.equal(ArgTypes.number("abc"), nil)
			expect.equal(ArgTypes.number("1.00"), 1)
			expect.equal(ArgTypes.number("1.0000"), nil)
			expect.equal(ArgTypes.number("2x"), nil)
		end)

		t.test("durações", function()
			expect.equal(ArgTypes.duration("30m"), 1800)
			expect.equal(ArgTypes.duration("2h"), 7200)
			expect.equal(ArgTypes.duration("7d"), 604800)
			expect.equal(ArgTypes.duration("1d12h"), 129600)
			expect.equal(ArgTypes.duration("30"), nil)
			expect.equal(ArgTypes.duration("2h x"), nil)
			expect.equal(ArgTypes.formatDuration(90061), "1d1h1m1s")
		end)

		t.test("sim/não, opções, cidade, inteiro, limites e listas", function()
			expect.equal(ArgTypes.parse({ name = "v", type = "boolean" }, "sim"), true)
			expect.equal(ArgTypes.parse({ name = "v", type = "boolean" }, "off"), false)
			expect.equal(ArgTypes.parse({ name = "v", type = "choice", options = { "Money" } }, "money"), "Money")
			expect.equal(
				select(2, ArgTypes.parse({ name = "v", type = "choice", options = { "a" } }, "b")),
				"core.cmd.err.choice"
			)
			expect.equal(ArgTypes.parse({ name = "v", type = "city" }, "Geral-1"), "geral-1")
			expect.equal(select(2, ArgTypes.parse({ name = "v", type = "integer" }, "1,5")), "core.cmd.err.integer")
			expect.equal(select(2, ArgTypes.parse({ name = "v", type = "number", min = 1 }, "0")), "core.cmd.err.min")
			expect.deepEqual(ArgTypes.parse({ name = "v", type = "list", of = "integer" }, "1, 2,3"), { 1, 2, 3 })
		end)
	end)

	t.describe("leitura", function()
		t.test("subcomando com argumentos, opcional e -c", function()
			local parsed = Commands.parse(ROOTS, "/eco give Fulano 1.500 wallet -c geral-2") :: Commands.Parsed
			expect.equal(parsed.path, "eco give")
			expect.equal(parsed.args.target, "Fulano")
			expect.equal(parsed.args.amount, 1500)
			expect.equal(parsed.args.account, "wallet")
			expect.equal(parsed.city, "geral-2")
			expect.deepEqual(parsed.players, { { name = "target", text = "Fulano" } })
		end)

		t.test("apelido e maiúsculas", function()
			local parsed = Commands.parse(ROOTS, "/ECONOMIA Give Fulano 10") :: Commands.Parsed
			expect.equal(parsed.path, "eco give")
			expect.equal(parsed.args.account, nil)
		end)

		t.test("escolha opcional no meio pode ficar de fora", function()
			local roots: { [string]: any } = {
				give = {
					description = "give",
					permission = "x",
					args = {
						{ name = "amount", type = "integer" },
						{ name = "account", type = "choice", options = { "banco", "carteira" }, optional = true },
						{ name = "reason", type = "text", optional = true },
					},
				},
			}
			local function read(text: string): any
				return (Commands.parse(roots, text) :: any).args
			end
			expect.deepEqual(read("/give 5"), { amount = 5 })
			expect.deepEqual(read("/give 5 carteira"), { amount = 5, account = "carteira" })
			expect.deepEqual(read("/give 5 prêmio do evento"), { amount = 5, reason = "prêmio do evento" })
			expect.deepEqual(read("/give 5 banco prêmio"), { amount = 5, account = "banco", reason = "prêmio" })
			-- A última escolha continua recusando o que não conhece.
			local _, problem = Commands.parse(ROOTS, "/eco give Fulano 10 cofre")
			expect.equal((problem :: any).key, "core.cmd.err.choice")
		end)

		t.test("argumentos antes de subcomandos", function()
			local parsed = Commands.parse(ROOTS, "/perm user Fulano set eco.give false 2h") :: Commands.Parsed
			expect.equal(parsed.path, "perm user set")
			expect.equal(parsed.args.target, "Fulano")
			expect.equal(parsed.args.node, "eco.give")
			expect.equal(parsed.args.value, false)
			expect.equal(parsed.args.duration, 7200)
		end)

		t.test("texto pega o resto da linha", function()
			local parsed = Commands.parse(ROOTS, "/say olá a todos") :: Commands.Parsed
			expect.equal(parsed.args.message, "olá a todos")
		end)

		t.test("erros com o caminho até onde deu para ler", function()
			local _, problem = Commands.parse(ROOTS, "/nada")
			expect.equal((problem :: any).key, "core.cmd.err.unknown")
			local _, missing, names = Commands.parse(ROOTS, "/eco give Fulano")
			expect.equal((missing :: any).key, "core.cmd.err.missing")
			expect.deepEqual(names, { "eco", "give" })
			local _, extra = Commands.parse(ROOTS, "/eco top agora")
			expect.equal((extra :: any).key, "core.cmd.err.extra")
			local _, sub = Commands.parse(ROOTS, "/eco tira")
			expect.equal((sub :: any).key, "core.cmd.err.sub")
			local _, noCity = Commands.parse(ROOTS, "/eco top -c geral-1")
			expect.equal((noCity :: any).key, "core.cmd.err.noCity")
			local _, badNumber = Commands.parse(ROOTS, "/eco give Fulano dez")
			expect.equal((badNumber :: any).key, "core.cmd.err.number")
		end)

		t.test("grupo de subcomandos sem escolher um", function()
			local parsed = Commands.parse(ROOTS, "/eco") :: Commands.Parsed
			expect.equal(parsed.path, "eco")
			expect.truthy(parsed.node.subcommands)
		end)
	end)

	t.describe("uso e permissões", function()
		t.test("linha de uso", function()
			local label = function(spec: any): string
				return spec.type
			end
			expect.equal(
				Commands.usage({ "eco", "give" }, ROOTS.eco.subcommands.give, label),
				"/eco give <player> <number> [money|wallet] [-c cidade]"
			)
			expect.equal(Commands.usage({ "eco" }, ROOTS.eco, label), "/eco <give|top>")
			local many: any = { args = { { name = "item", type = "choice", options = {} } } }
			for index = 1, Commands.MAX_LISTED + 1 do
				many.args[1].options[index] = `item{index}`
			end
			expect.equal(Commands.usage({ "give" }, many, label), "/give <choice>")
		end)

		t.test("permissão herdada do comando de cima", function()
			expect.equal(Commands.permissionOf({ ROOTS.eco, ROOTS.eco.subcommands.top }), "eco.use")
			expect.equal(Commands.permissionOf({ ROOTS.eco, ROOTS.eco.subcommands.give }), "eco.give")
		end)

		t.test("árvore válida e erros de declaração", function()
			local declared = { ["eco.use"] = {}, ["eco.give"] = {} }
			expect.equal(Commands.validate("eco", ROOTS.eco, declared), nil)
			expect.contains(Commands.validate("eco", ROOTS.eco, { ["eco.use"] = {} }) :: string, "eco.give")
			expect.contains(Commands.validate("x", { description = "x" }) :: string, "sem permissão")
			expect.contains(
				Commands.validate("x", {
					description = "x",
					permission = "x.y",
					args = { { name = "a", type = "string", optional = true }, { name = "b", type = "string" } },
				}) :: string,
				"obrigatório"
			)
			expect.contains(
				Commands.validate("x", {
					description = "x",
					permission = "x.y",
					args = { { name = "a", type = "cor" } },
				}) :: string,
				"tipo desconhecido"
			)
			expect.contains(
				Commands.validate("Eco", { description = "x", permission = "x.y" }) :: string,
				"minúsculas"
			)
			expect.contains(
				Commands.validate("x", { description = "x", permission = "x.y", icon = "" }) :: string,
				"emoji"
			)
		end)

		t.test("emoji: o do próprio comando, o de cima ou o padrão", function()
			local root = { description = "a", icon = "💰" }
			local sub = { description = "b" }
			local own = { description = "c", icon = "➕" }
			expect.equal(Commands.iconOf({ root, sub }), "💰")
			expect.equal(Commands.iconOf({ root, own }), "➕")
			expect.equal(Commands.iconOf({ sub }), Commands.DEFAULT_ICON)
		end)
	end)
end
