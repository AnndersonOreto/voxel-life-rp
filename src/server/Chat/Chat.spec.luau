--!strict
-- Chat do servidor: os módulos bloqueiam a entrega (mute) e recebem cada mensagem uma vez.

local ServerScriptService = game:GetService("ServerScriptService")

return function(t)
	local expect = t.expect
	local Chat = require(ServerScriptService.Server.Chat)

	local function setup()
		local fakePlayers = {}
		function fakePlayers.GetPlayerByUserId(_self: any, userId: number): any
			return { UserId = userId, Name = `P{userId}` }
		end
		local chat = Chat.new({ players = fakePlayers })
		return chat
	end

	local function message(id: string, from: number, text: string): any
		return { MessageId = id, TextSource = { UserId = from }, Text = text, TextChannel = { Name = "RBXGeneral" } }
	end

	t.describe("Chat", function()
		t.test("canDeliver false bloqueia; erro no módulo não bloqueia", function()
			local chat = setup()
			chat.forModule("Quebrado").canDeliver(function(): boolean
				error("ops")
			end)
			chat.forModule("Punish").canDeliver(function(senderId: number): boolean
				return senderId ~= 2
			end)
			expect.equal(chat.shouldDeliver(message("a", 1, "oi"), { UserId = 3 }), true)
			expect.equal(chat.shouldDeliver(message("b", 2, "oi"), { UserId = 3 }), false)
		end)

		t.test("onMessage roda uma vez por mensagem, mesmo com vários que recebem", function()
			local chat = setup()
			local got = {}
			chat.forModule("Report").onMessage(function(player: any, text: string, channel: string)
				table.insert(got, `{player.Name}:{text}:{channel}`)
			end)
			local msg = message("x", 7, "socorro")
			chat.shouldDeliver(msg, { UserId = 1 })
			chat.shouldDeliver(msg, { UserId = 2 })
			chat.shouldDeliver(msg, { UserId = 7 })
			task.wait()
			expect.deepEqual(got, { "P7:socorro:RBXGeneral" })
		end)

		t.test("mensagem do sistema (sem autor) sempre passa e não conta", function()
			local chat = setup()
			local count = 0
			chat.forModule("Report").onMessage(function()
				count += 1
			end)
			expect.equal(chat.shouldDeliver({ MessageId = "s", Text = "aviso" }, { UserId = 1 }), true)
			task.wait()
			expect.equal(count, 0)
		end)
	end)
end
