--!strict
-- Testes do painel de admin: quem abre, as abas por módulo, a lista e a ficha de jogadores.

local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Panel = require(script.Parent)

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local CommandService = require(ServerScriptService.Server.Commands)
	local PlayerResolver = require(ServerScriptService.Server.Commands.PlayerResolver)

	local DECLARED = {
		["panel.open"] = { default = "ajudante" },
		["eco.use"] = { default = "default" },
		["eco.give"] = { default = "administrador" },
		["eco.balance"] = { default = "default" },
		["mod.kick"] = { default = "moderador" },
	}

	local ECO = {
		eco = {
			description = "eco.cmd",
			icon = "💰",
			permission = "eco.use",
			subcommands = {
				give = {
					description = "eco.cmd.give",
					permission = "eco.give",
					args = {
						{ name = "target", type = "player" },
						{ name = "amount", type = "number", min = 1 },
					},
					city = true,
					log = true,
				},
				balance = { description = "eco.cmd.balance", permission = "eco.balance" },
				top = { description = "eco.cmd.top", permission = "eco.give" },
			},
		},
	}
	local MOD = {
		kick = {
			description = "mod.cmd.kick",
			permission = "mod.kick",
			args = { { name = "target", type = "player" }, { name = "reason", type = "text" } },
		},
		note = {
			description = "mod.cmd.note",
			permission = "mod.kick",
			args = { { name = "target", type = "player" } },
			subcommands = {
				add = { description = "mod.cmd.note.add", args = { { name = "text", type = "text" } } },
			},
		},
	}

	local function newPlayer(name: string, userId: number): any
		local player = Helpers.fakePlayer({ Name = name, UserId = userId, DisplayName = `{name}_apelido` })
		player.Parent = true
		return player
	end

	local function world()
		local players = { list = {} :: { any } }
		function players.GetPlayers(): { any }
			return players.list
		end
		local grants: { [any]: { [string]: boolean } } = {}
		local groups: { [any]: { string } } = {}
		local perms = {
			has = function(player: any, node: string): boolean
				return grants[player] ~= nil and grants[player][node] == true
			end,
			forModule = function(_name: string, _nodes: any): any
				return {}
			end,
			admin = {
				declared = function(): any
					return DECLARED
				end,
				groupsOf = function(player: any): { string }
					return groups[player] or { "default" }
				end,
				infoAsync = function(userId: number): any
					return if userId == 777 then { groups = { vip = 0 }, nodes = {}, owner = false } else nil
				end,
			},
		}
		local resolver = PlayerResolver.new({
			players = players,
			userIdFromName = function(name: string): number?
				return if string.lower(name) == "offlinepessoa" then 777 else nil
			end,
			nameFromUserId = function(userId: number): string?
				return if userId == 777 then "OfflinePessoa" else nil
			end,
		})
		local commands =
			CommandService.new({ permissions = perms, players = players, resolver = resolver, network = false })
		local eco = commands.forModule("Eco", ECO, DECLARED)
		eco.on("eco give", function() end)
		eco.on("eco balance", function() end)
		local mod = commands.forModule("Mod", MOD, DECLARED)
		mod.on("kick", function() end)
		mod.on("note add", function() end)
		local titles = { ["mod.panel.tab"] = "Moderação" }
		local panel = Panel.new({
			commands = commands,
			permissions = perms,
			players = players,
			city = "geral-1",
			network = false,
			log = { debug = function() end, info = function() end, warn = function() end, error = function() end } :: any,
			text = function(_player: any, key: string, args: any): string
				return if args and args.count then `{key}:{args.count}` else key
			end,
			resolve = function(_player: any, key: string): string?
				return titles[key]
			end,
			anticheat = {
				flagsOf = function(_player: any): any
					return { { kind = "speed", count = 3 }, { kind = "teleport", count = 1 } }
				end,
				flagsAsync = function(_userId: number): any
					return {}
				end,
			},
		})
		return { panel = panel, players = players, grants = grants, groups = groups }
	end

	local function tabNames(layout: any): { string }
		local names = {}
		for _, tab in layout.tabs do
			local paths = {}
			for _, action in tab.actions do
				table.insert(paths, action.path)
			end
			table.insert(names, `{tab.title}={table.concat(paths, ",")}`)
		end
		return names
	end

	t.test("sem panel.open não vê nada", function()
		local w = world()
		local jogador = newPlayer("Jogador", 1)
		w.players.list = { jogador }
		w.grants[jogador] = { ["eco.balance"] = true, ["eco.use"] = true }
		expect.equal(w.panel.layout(jogador), nil)
		expect.equal(w.panel.playersOf(jogador), nil)
		local profile, problem = w.panel.profileAsync(jogador, "Jogador")
		expect.equal(profile, nil)
		expect.equal(problem, "core.cmd.err.noPermission")
	end)

	t.test("uma aba por módulo, só com os comandos de staff que a pessoa pode rodar", function()
		local w = world()
		local admin = newPlayer("Admin", 1)
		w.grants[admin] = {
			["panel.open"] = true,
			["eco.use"] = true,
			["eco.balance"] = true,
			["eco.give"] = true,
			["mod.kick"] = true,
		}
		local layout = w.panel.layout(admin)
		-- eco balance é de jogador comum; eco top não tem código ligado.
		expect.deepEqual(tabNames(layout), { "Eco=eco give", "Moderação=kick,note add" })
		local give = layout.tabs[1].actions[1]
		expect.equal(give.city, true)
		expect.equal(#give.args, 2)
		expect.equal(give.args[1].type, "player")
		expect.equal(give.args[2].label, "core.cmd.type.number")
		-- give herda o emoji de /eco; kick não tem nenhum e fica com o padrão.
		expect.equal(give.icon, "💰")
		expect.equal(layout.tabs[2].actions[1].icon, "🔹")
		expect.equal(layout.ui.title, "core.panel.title")
		expect.equal(layout.city, "geral-1")
	end)

	t.test("cada cargo vê só o que pode", function()
		local w = world()
		local moderador = newPlayer("Moderador", 2)
		w.grants[moderador] = { ["panel.open"] = true, ["eco.use"] = true, ["mod.kick"] = true }
		local layout = w.panel.layout(moderador)
		expect.deepEqual(tabNames(layout), { "Moderação=kick,note add" })
		-- O <jogador> de /note fica entre as palavras: /note <jogador> add <texto>.
		local note = layout.tabs[1].actions[2]
		expect.equal(#note.args, 2)
		expect.equal(note.usage, "/note <core.cmd.type.player> add <core.cmd.type.text>")
		expect.equal(note.steps[2].arg, 1)
		expect.equal(note.steps[3].word, "add")
	end)

	t.test("lista quem está no servidor, com o grupo mais alto", function()
		local w = world()
		local staff = newPlayer("staff", 1)
		local alvo = newPlayer("Alvo", 2)
		w.players.list = { staff, alvo }
		w.grants[staff] = { ["panel.open"] = true }
		w.groups[staff] = { "moderador", "vip" }
		local list = w.panel.playersOf(staff) :: { any }
		expect.equal(#list, 2)
		expect.equal(list[1].name, "Alvo")
		expect.equal(list[1].group, "default")
		expect.equal(list[2].group, "moderador")
		expect.equal(list[2].displayName, "staff_apelido")
	end)

	t.test("ficha de quem está aqui e de quem está offline, com as linhas dos módulos", function()
		local w = world()
		local staff = newPlayer("Staff", 1)
		local alvo = newPlayer("Alvo", 2)
		w.players.list = { staff, alvo }
		w.grants[staff] = { ["panel.open"] = true }
		w.groups[alvo] = { "vip" }
		local api = w.panel.forModule("Cities")
		api.profile(function(target: any): any
			return if target.player then { { label = "Horas", value = 12.5 } } else nil
		end)
		w.panel.forModule("Quebrado").profile(function(): any
			error("falhou de propósito")
		end)

		local profile = w.panel.profileAsync(staff, "Alvo") :: any
		expect.equal(profile.name, "Alvo")
		expect.equal(profile.online, true)
		local byLabel = {}
		for _, line in profile.lines do
			byLabel[line.label] = line.value
		end
		expect.equal(byLabel["core.panel.profile.userId"], "2")
		expect.equal(byLabel["core.panel.profile.where"], "geral-1")
		expect.equal(byLabel["core.panel.profile.groups"], "vip")
		expect.equal(byLabel["core.panel.profile.flags"], "core.panel.profile.flagsValue:4")
		expect.equal(byLabel["Horas"], "12.5")

		local offline = w.panel.profileAsync(staff, "OfflinePessoa") :: any
		expect.equal(offline.online, false)
		local offlineLabels = {}
		for _, line in offline.lines do
			offlineLabels[line.label] = line.value
		end
		expect.equal(offlineLabels["core.panel.profile.where"], "core.panel.profile.notHere")
		expect.equal(offlineLabels["core.panel.profile.groups"], "vip")
		expect.equal(offlineLabels["Horas"], nil)

		local nobody, problem = w.panel.profileAsync(staff, "NinguemComEsseNome")
		expect.equal(nobody, nil)
		expect.truthy(problem)
	end)
end
