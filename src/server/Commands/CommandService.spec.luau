--!strict
-- Testes do motor de comandos: permissões, jogador offline, respostas, ajuda e sugestões.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local CommandService = require(script.Parent)
local Core = require(script.Parent.Core)
local PlayerResolver = require(script.Parent.PlayerResolver)

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Text = require(ReplicatedStorage.Shared.Core.Text)
	local Commands = require(ReplicatedStorage.Shared.Core.Commands)

	local DECLARED = { ["eco.use"] = {}, ["eco.give"] = {}, ["eco.top"] = {} }
	local ECO = {
		eco = {
			description = "eco.cmd",
			permission = "eco.use",
			subcommands = {
				give = {
					description = "eco.cmd.give",
					permission = "eco.give",
					args = { { name = "target", type = "player" }, { name = "amount", type = "number", min = 1 } },
					log = true,
				},
				top = { description = "eco.cmd.top", permission = "eco.top" },
				balance = { description = "eco.cmd.balance" },
			},
		},
	}

	-- Permissões falsas: grants[player][node] = true.
	local function fakePerms()
		local grants: { [any]: { [string]: boolean } } = {}
		return {
			grants = grants,
			has = function(player: any, node: string): boolean
				return grants[player] ~= nil and grants[player][node] == true
			end,
		}
	end

	local function newPlayer(name: string, userId: number): any
		return Helpers.fakePlayer({ Name = name, UserId = userId, DisplayName = name })
	end

	local function world()
		local players = { list = {} }
		function players.GetPlayers(): { any }
			return players.list
		end
		local perms = fakePerms()
		local resolver = PlayerResolver.new({
			players = players,
			userIdFromName = function(name: string): number?
				return if string.lower(name) == "offlinepessoa" then 777 else nil
			end,
			nameFromUserId = function(userId: number): string?
				return if userId == 777 then "OfflinePessoa" else nil
			end,
		})
		local service = CommandService.new({
			permissions = perms,
			players = players,
			resolver = resolver,
			network = false,
			city = "geral-1",
		})
		local replies = {}
		service.replied:Connect(function(player: any, text: string, kind: string)
			table.insert(replies, { player = player, text = text, kind = kind })
		end)
		local api = service.forModule("Eco", ECO, DECLARED)
		return { service = service, perms = perms, players = players, replies = replies, api = api }
	end

	t.test("roda o comando com o jogador resolvido (online e offline)", function()
		local w = world()
		local staff = newPlayer("Staff", 1)
		local alvo = newPlayer("AlvoOnline", 2)
		w.players.list = { staff, alvo }
		w.perms.grants[staff] = { ["eco.give"] = true }
		local calls = {}
		w.api.on("eco give", function(call)
			table.insert(calls, call)
			call.ok("pago", { amount = call.args.amount })
		end)
		expect.truthy(w.service.runAsync(staff, "/eco give alvo 1.500"))
		expect.equal(calls[1].args.target.userId, 2)
		expect.equal(calls[1].args.target.player, alvo)
		expect.equal(calls[1].args.amount, 1500)
		expect.equal(calls[1].city, "geral-1")
		expect.equal(w.replies[1].kind, "ok")

		expect.truthy(w.service.runAsync(staff, "/eco give OfflinePessoa 10"))
		expect.equal(calls[2].args.target.userId, 777)
		expect.equal(calls[2].args.target.player, nil)
		expect.equal(calls[2].args.target.name, "OfflinePessoa")

		expect.falsy(w.service.runAsync(staff, "/eco give Ninguem 10"))
		expect.equal(w.replies[#w.replies].text, "core.cmd.err.player value=Ninguem")
	end)

	t.test("sem permissão: quem não pode nada no comando nem vê que ele existe", function()
		local w = world()
		local comum = newPlayer("Comum", 3)
		local mod = newPlayer("Mod", 4)
		w.players.list = { comum, mod }
		w.perms.grants[mod] = { ["eco.top"] = true }
		w.api.on("eco give", function() end)
		expect.falsy(w.service.runAsync(comum, "/eco give Mod 10"))
		expect.equal(w.replies[1].text, "core.cmd.err.unknown command=eco")
		expect.falsy(w.service.runAsync(mod, "/eco give Comum 10"))
		expect.equal(w.replies[2].text, "core.cmd.err.noPermission")
	end)

	t.test("erros mostram o motivo e o uso", function()
		local w = world()
		local staff = newPlayer("Staff", 1)
		w.perms.grants[staff] = { ["eco.give"] = true }
		w.api.on("eco give", function() end)
		w.service.runAsync(staff, "/eco give Staff")
		expect.equal(w.replies[1].text, "core.cmd.err.missing arg=core.cmd.type.number")
		expect.contains(w.replies[2].text, "/eco give <core.cmd.type.player> <core.cmd.type.number>")
	end)

	t.test("comando sem código ainda e erro no código do módulo", function()
		local w = world()
		local staff = newPlayer("Staff", 1)
		w.perms.grants[staff] = { ["eco.use"] = true, ["eco.top"] = true }
		expect.falsy(w.service.runAsync(staff, "/eco balance"))
		expect.equal(w.replies[1].text, "core.cmd.err.notReady")
		w.api.on("eco top", function()
			error("quebrou")
		end)
		expect.falsy(w.service.runAsync(staff, "/eco top"))
		expect.equal(w.replies[2].text, "core.cmd.err.failed")
	end)

	t.test("comando de staff vai para o histórico", function()
		local w = world()
		local staff = newPlayer("Staff", 1)
		w.players.list = { staff }
		w.perms.grants[staff] = { ["eco.give"] = true }
		local refuse = false
		w.api.on("eco give", function(call)
			if refuse then
				call.fail("eco.err")
			end
		end)
		local logged = {}
		w.service.executed:Connect(function(player: any, path: string, _args: any, _city: any, result: string)
			table.insert(logged, { player = player, path = path, result = result })
		end)
		w.service.runAsync(staff, "/eco give Staff 5")
		refuse = true
		w.service.runAsync(staff, "/eco give Staff 5")
		expect.deepEqual(logged, {
			{ player = staff, path = "eco give", result = "ok" },
			{ player = staff, path = "eco give", result = "error" },
		})
	end)

	t.test("aviso vai só para quem tem a permissão", function()
		local w = world()
		local mod = newPlayer("Mod", 4)
		local comum = newPlayer("Comum", 3)
		w.players.list = { mod, comum }
		w.perms.grants[mod] = { ["ac.notify"] = true }
		w.service.notify("ac.notify", "core.ac.alert", { name = "X" })
		expect.equal(#w.replies, 1)
		expect.equal(w.replies[1].player, mod)
		expect.equal(w.replies[1].kind, "warn")
	end)

	t.test("só liga código de comando que existe e é do módulo", function()
		local w = world()
		expect.throws(function()
			w.api.on("eco tira", function() end)
		end)
		expect.throws(function()
			w.service.forModule("Outro", ECO, DECLARED)
		end)
	end)

	t.test("ajuda, sugestões e comandos usáveis por permissão", function()
		local w = world()
		local staff = newPlayer("Staff", 1)
		local comum = newPlayer("Comum", 3)
		w.perms.grants[staff] = { ["eco.use"] = true, ["eco.give"] = true }
		w.api.on("eco give", function() end)
		expect.deepEqual(w.service.usable(staff), { "eco" })
		expect.deepEqual(w.service.usable(comum), {})
		local lines = w.service.help(staff, "eco")
		expect.equal(#lines, 2)
		expect.contains(lines[1], "/eco balance")
		expect.contains(lines[2], "/eco give")
		expect.deepEqual(w.service.suggest(staff, "/e").options, { "/eco" })
		expect.deepEqual(w.service.suggest(staff, "/eco ").options, { "balance", "give" })
		expect.contains(w.service.suggest(staff, "/eco give ").usage :: string, "/eco give")
		expect.deepEqual(w.service.suggest(comum, "/eco ").options, {})
		-- O que cada opção faz, na mesma ordem.
		expect.equal(#w.service.suggest(staff, "/eco ").notes, 2)
		expect.equal(type(w.service.suggest(staff, "/eco give ").note), "string")
	end)

	t.describe("comandos do núcleo", function()
		t.test("árvore válida e textos nos dois idiomas", function()
			local catalog = Text.load(ReplicatedStorage.Shared.Lang)
			local declared = {}
			for node in Core.NODES do
				declared[node] = {}
			end
			for _, node in
				{
					"perm.self",
					"perm.user.info",
					"perm.check",
					"perm.user.edit",
					"perm.group.edit",
					"ac.flags",
					"ac.clear",
				}
			do
				declared[node] = {}
			end
			for name, root in Core.COMMANDS do
				expect.equal(Commands.validate(name, root, declared), nil)
				Commands.walk(name, root, function(names, chain)
					local node = chain[#chain]
					for _, language in { "pt-br", "en" } do
						expect.truthy(
							catalog[language][node.description],
							`/{table.concat(names, " ")}: {node.description}`
						)
						for _, spec in node.args or {} do
							local key = spec.label or `core.cmd.type.{spec.type}`
							expect.truthy(catalog[language][key], key)
						end
					end
				end)
			end
			for node, spec in Core.NODES do
				expect.truthy(catalog["pt-br"][spec.description], node)
			end
		end)

		t.test("/help lista só o que o jogador pode usar", function()
			local w = world()
			local registered = {}
			local permissions = {
				forModule = function(name: string, nodes: any)
					registered[name] = nodes
				end,
				admin = {
					declared = function(): any
						local all = {}
						for node in Core.NODES do
							all[node] = {}
						end
						for _, node in
							{
								"perm.self",
								"perm.user.info",
								"perm.check",
								"perm.user.edit",
								"perm.group.edit",
								"ac.flags",
								"ac.clear",
							}
						do
							all[node] = {}
						end
						return all
					end,
				},
			}
			Core.install(w.service, permissions, { registry = { status = { Eco = "loaded" } } })
			expect.truthy(registered.Commands)
			local comum = newPlayer("Comum", 3)
			local admin = newPlayer("Admin", 5)
			w.perms.grants[comum] = { ["perm.self"] = true }
			w.perms.grants[admin] = { ["perm.self"] = true, ["module.list"] = true, ["eco.use"] = true }
			w.service.runAsync(comum, "/help")
			local comumText = w.replies[#w.replies].text
			expect.contains(comumText, "/help")
			expect.contains(comumText, "/perms")
			expect.falsy(string.find(comumText, "/module", 1, true))
			w.service.runAsync(admin, "/ajuda")
			local adminText = w.replies[#w.replies].text
			expect.contains(adminText, "/module")
			expect.contains(adminText, "/eco")
			w.service.runAsync(admin, "/module list")
			expect.equal(w.replies[#w.replies].text, "Eco: loaded")
		end)
	end)
end
