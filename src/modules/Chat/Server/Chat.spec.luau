--!strict
-- Testes do Chat: quem ouve cada canal, o modo lento, ignorados, etiquetas, apelido, a dica dos
-- comandos e o texto que sai deles.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Commands = require(ReplicatedStorage.Shared.Core.Commands)
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Rules = require(ReplicatedStorage.Modules.Chat.Rules)
	local manifest = require(ReplicatedStorage.Modules.Chat)

	t.describe("regras", function()
		t.test("o texto depois do comando, com os símbolos do Roblox desfeitos", function()
			expect.equal(Rules.body("/s  oi, tudo bem? "), "oi, tudo bem?")
			expect.equal(Rules.body("/s"), "")
			expect.equal(Rules.body(Commands.unescape("/s a &lt;b&gt; &amp; c")), "a <b> & c")
			expect.equal(Commands.unescape("&amp;lt; &nada; fim"), "&lt; &nada; fim")
		end)

		t.test("apelido: 3 a 20 letras ou números, com acento", function()
			expect.equal(Rules.nick("  Zé   da  Feira "), "Zé da Feira")
			expect.equal(Rules.nick("ab"), nil)
			expect.equal(Rules.nick(string.rep("a", 21)), nil)
			expect.equal(Rules.nick("<b>oi</b>"), nil)
			expect.equal(Rules.nick("oi 😀 oi"), nil)
		end)

		t.test("a dica marca o que falta escrever", function()
			local usage = "/eco give <jogador> <valor> [-c cidade]"
			local function now(typed: string): string
				for _, part in Rules.hint(usage, typed) do
					if part.state == "now" then
						return part.text
					end
				end
				return ""
			end
			expect.equal(#Rules.hint(usage, "/eco "), 5)
			expect.equal(now("/eco give "), "<jogador>")
			expect.equal(now("/eco give Chu"), "<jogador>")
			expect.equal(now('/eco give "Zé da Feira" '), "<valor>")
			expect.equal(now("/eco give Chu 10 "), "[-c cidade]")
			-- O último argumento segura quem escreve uma frase.
			expect.equal(Rules.hint("/s <mensagem>", "/s oi tudo bem")[2].state, "now")
		end)

		t.test("todo comando de conversa do manifesto tem canal", function()
			for name, command in manifest.Commands :: any do
				expect.equal(Rules.kindOfCommand(name) ~= nil, command.chatOnly == true)
			end
		end)
	end)

	-- Um Chat com três jogadores em linha: 0, 50 e 100 studs.
	local function setup(place: string?)
		local Chat = Helpers.requireFresh(script.Parent)
		local ctx = Helpers.makeContext(manifest, { place = place or "city" })
		local world = { now = 100, attributes = {} :: any, names = {} :: any, channels = {} :: any, badWord = "ruim" }
		local list = {}
		local positions: { [any]: Vector3 } = {}
		for index, name in { "Ana", "Bia", "Caio" } do
			local player = Helpers.fakePlayer({ Name = name, DisplayName = name, UserId = index })
			table.insert(list, player)
			positions[player] = Vector3.new((index - 1) * 50, 0, 0)
			world.attributes[player] = {}
		end
		Chat.services = {
			now = function()
				return world.now
			end,
			players = function()
				return list
			end,
			positionOf = function(player)
				return positions[player]
			end,
			setAttribute = function(player, name, value)
				world.attributes[player][name] = value
			end,
			setDisplayName = function(player, name)
				world.names[player] = name
			end,
			filter = function(text)
				return if string.find(text, world.badWord) then "####" else text
			end,
			joinAsync = function(channel, player, on)
				world.channels[player] = world.channels[player] or {}
				world.channels[player][channel] = on
			end,
		}
		Chat.init(ctx)
		local count = 0
		-- Quem ouve o que o jogador 1 fala (ou from), pelos números.
		local function heard(channel: string, text: string?, from: number?): string
			count += 1
			local message = { MessageId = `m{count}`, Text = text or "oi", TextChannel = { Name = channel } }
			local who = {}
			for _, player in list do
				if (ctx.chat :: any).delivers(from or 1, player.UserId, message) then
					table.insert(who, tostring(player.UserId))
				end
			end
			return table.concat(who, " ")
		end
		local function lines(player: any): { string }
			local keys = {}
			for _, fired in ctx.net.fired do
				if fired[1] == "Line" and fired[2] == player then
					table.insert(keys, fired[3])
				end
			end
			return keys
		end
		return Chat, ctx :: any, world, list, positions, heard, lines
	end

	t.describe("quem ouve", function()
		t.test("fala a 70, sussurro a 15, grito a 140 e /me como a fala", function()
			local _, _, _, list, positions, heard = setup()
			expect.equal(heard("RBXGeneral"), "1 2")
			expect.equal(heard("VoxelWhisper"), "1")
			expect.equal(heard("VoxelShout"), "1 2 3")
			expect.equal(heard("VoxelMe"), "1 2")
			positions[list[2]] = Vector3.new(15, 0, 0)
			expect.equal(heard("VoxelWhisper"), "1 2")
		end)

		t.test("sem personagem ninguém ouve; a distância muda ao vivo", function()
			local _, ctx, _, list, positions, heard = setup()
			ctx.config.sayDistance = 200
			expect.equal(heard("RBXGeneral"), "1 2 3")
			positions[list[1]] = nil :: any
			expect.equal(heard("RBXGeneral"), "1")
		end)

		t.test("no Lobby a fala chega a todos", function()
			local _, _, _, _, _, heard = setup("lobby")
			expect.equal(heard("RBXGeneral"), "1 2 3")
		end)

		t.test("staff só com a permissão, dos dois lados e a qualquer distância", function()
			local _, ctx, _, list, _, heard = setup()
			expect.equal(heard("VoxelStaff"), "1")
			ctx.perms.grant(list[1], "chat.staff")
			ctx.perms.grant(list[3], "chat.staff")
			expect.equal(heard("VoxelStaff"), "1 3")
			expect.equal(heard("VoxelStaff", "oi", 2), "2")
		end)

		t.test("facção: só quem está na mesma", function()
			local Chat, ctx, _, list, _, heard = setup()
			expect.equal(heard("VoxelFaction"), "1")
			expect.equal(ctx.commands.run(list[1], "f", { message = "oi" })[1].key, "chat.err.noFaction")
			Chat.setFaction(list[1], "comando")
			Chat.setFaction(list[2], "outra")
			Chat.setFaction(list[3], "comando")
			expect.equal(heard("VoxelFaction"), "1 3")
			expect.equal(#ctx.commands.run(list[1], "f", { message = "oi" }), 0)
		end)

		t.test("conversa particular do Roblox e comando errado não passam", function()
			local _, _, _, list, _, heard, lines = setup()
			expect.equal(heard("RBXWhisper:1_2"), "")
			expect.equal(heard("RBXGeneral", ""), "")
			expect.equal(heard("RBXGeneral", "/cs alguém viu o hacker?"), "")
			expect.equal(#lines(list[1]), 1)
			expect.contains(lines(list[1])[1], "/cs")
		end)

		t.test("conversa do celular passa a qualquer distância, menos de quem está no /ignore", function()
			local _, ctx, _, list, _, heard = setup()
			expect.equal(heard("VoxelCelular_1"), "1 2 3")
			ctx.commands.run(list[2], "ignore", { target = { userId = 1, name = "Ana" } })
			expect.equal(heard("VoxelCelular_1"), "1 3")
		end)
	end)

	t.describe("comandos", function()
		t.test("/ignore esconde, mostra de novo e lista", function()
			local _, ctx, _, list, _, heard = setup()
			local ana = { userId = 1, name = "Ana" }
			expect.equal(ctx.commands.run(list[2], "ignore")[1].key, "chat.ignore.none")
			expect.equal(ctx.commands.run(list[2], "ignore", { target = ana })[1].key, "chat.ignore.on")
			expect.equal(heard("RBXGeneral"), "1")
			expect.equal(ctx.commands.run(list[2], "ignore")[1].args.names, "Ana")
			-- O chat da staff não se ignora.
			ctx.perms.grant(list[1], "chat.staff")
			ctx.perms.grant(list[2], "chat.staff")
			expect.equal(heard("VoxelStaff"), "1 2")
			expect.equal(ctx.commands.run(list[2], "ignore", { target = ana })[1].key, "chat.ignore.off")
			expect.equal(heard("RBXGeneral"), "1 2")
			expect.equal(ctx.commands.run(list[1], "ignore", { target = ana })[1].key, "chat.ignore.self")
		end)

		t.test("/chat slow segura quem fala rápido, menos a staff", function()
			local _, ctx, world, list, _, heard, lines = setup()
			ctx.commands.run(list[3], "chat slow", { seconds = 10 })
			expect.equal(#lines(list[1]), 1)
			expect.equal(heard("RBXGeneral"), "1 2")
			world.now += 4
			expect.equal(heard("RBXGeneral"), "")
			-- Avisado uma vez, mesmo com três recebendo.
			expect.equal(#lines(list[1]), 2)
			expect.contains(lines(list[1])[2], "6")
			world.now += 6
			expect.equal(heard("RBXGeneral"), "1 2")
			ctx.perms.grant(list[1], "chat.bypass")
			expect.equal(heard("RBXGeneral"), "1 2")
			ctx.commands.run(list[3], "chat slow", { seconds = 0 })
			expect.equal(heard("RBXGeneral", "oi", 2), "1 2 3")
			expect.equal(heard("RBXGeneral", "oi", 2), "1 2 3")
		end)

		t.test("/chat clear limpa o de todos", function()
			local _, ctx, _, list = setup()
			ctx.commands.run(list[1], "chat clear")
			local cleared = 0
			for _, fired in ctx.net.fired do
				if fired[1] == "Clear" then
					cleared += 1
				end
			end
			expect.equal(cleared, 3)
		end)

		t.test("/nick põe, filtra, espera um minuto e tira", function()
			local _, ctx, world, list = setup()
			ctx.perms.ranks[1] = { 80 }
			local bia = { userId = 2, name = "Bia" }
			local function run(nick: string?): string
				return ctx.commands.run(list[1], "nick", { target = bia, nick = nick })[1].key
			end
			expect.equal(run("a"), "chat.nick.invalid")
			expect.equal(run("nome ruim"), "chat.nick.filtered")
			expect.equal(run("Doutora"), "chat.nick.wait")
			ctx.guard.now += 61
			expect.equal(run("Doutora"), "chat.nick.on")
			expect.equal(world.attributes[list[2]].ChatNick, "Doutora")
			expect.equal(world.names[list[2]], "Doutora")
			expect.equal(ctx.data.global(list[2]).nick, "Doutora")
			expect.equal(run(nil), "chat.nick.off")
			expect.equal(world.attributes[list[2]].ChatNick, nil)
			expect.equal(world.names[list[2]], "Bia")
			-- Cargo igual ou maior não.
			ctx.perms.ranks[2] = { 80 }
			expect.equal(run("Doutora"), "chat.err.rank")
		end)

		t.test("o apelido salvo volta ao entrar, se o filtro ainda aceitar", function()
			local _, ctx, world, list = setup()
			ctx.data.global(list[2]).nick = "Doutora"
			ctx.data.ready:Fire(list[2])
			ctx.data.global(list[3]).nick = "ruim demais"
			ctx.data.ready:Fire(list[3])
			task.wait()
			expect.equal(world.attributes[list[2]].ChatNick, "Doutora")
			expect.equal(world.attributes[list[3]].ChatNick, nil)
		end)
	end)

	t.describe("etiquetas", function()
		t.test("cargo e VIP vêm dos grupos e mudam ao vivo", function()
			local Chat, ctx, world, list = setup()
			ctx.perms.groups[list[1]] = { "moderador", "ajudante", "vip" }
			ctx.perms.grant(list[1], "chat.staff")
			ctx.perms.changed:Fire(list[1])
			task.wait()
			expect.equal(world.attributes[list[1]].ChatStaff, "moderador")
			expect.equal(world.attributes[list[1]].ChatVip, true)
			expect.equal(world.channels[list[1]].VoxelStaff, true)
			Chat.refresh(list[2])
			expect.equal(world.attributes[list[2]].ChatStaff, nil)
			expect.equal(world.channels[list[2]].VoxelStaff, false)
		end)

		t.test("a profissão vem do módulo dela", function()
			local Chat, _, world, list = setup()
			Chat.setJob(list[1], "medico")
			expect.equal(world.attributes[list[1]].ChatJob, "medico")
			Chat.setJob(list[1], nil)
			expect.equal(world.attributes[list[1]].ChatJob, nil)
			expect.throws(function()
				Chat.setJob(list[1], "astronauta")
			end)
		end)
	end)
end
