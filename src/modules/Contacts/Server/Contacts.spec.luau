--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Helpers = require(ServerStorage.Tests.Helpers)
local Rules = require(ReplicatedStorage.Modules.Contacts.Rules)
local manifest = require(ReplicatedStorage.Modules.Contacts)

local function emptyBook(): Rules.Book
	return { friends = {}, sent = {}, received = {}, blocked = {} }
end

local function setup(): any
	local Contacts = Helpers.requireFresh(script.Parent)
	local world: any = { Contacts = Contacts, players = {}, now = 1000 }
	Contacts.services = {
		now = function()
			return world.now
		end,
		players = function()
			return world.players
		end,
	}
	local ctx: any = Helpers.makeContext(manifest)
	world.ctx = ctx
	Contacts.init(ctx)
	function world.join(id: number, name: string): any
		local player = Helpers.fakePlayer({ UserId = id, Name = name, DisplayName = name })
		table.insert(world.players, player)
		ctx.data.online[id] = player
		ctx.data.ready:Fire(player)
		return player
	end
	function world.quit(player: any)
		table.remove(world.players, table.find(world.players, player))
		ctx.data.online[player.UserId] = nil
	end
	function world.status(player: any, other: number): string?
		return Rules.status(ctx.data.global(player), other)
	end
	world.ana, world.bia = world.join(1, "Ana"), world.join(2, "Bia")
	return world
end

return function(t: any)
	local expect = t.expect

	t.describe("Contacts: regras", function()
		t.test("os pedidos velhos somem e a lista tem limite", function()
			local book = emptyBook()
			book.sent["1"] = { name = "A", at = 0 }
			book.received["2"] = { name = "B", at = 90 }
			Rules.expire(book, 100, 50)
			expect.equal(book.sent["1"], nil)
			expect.truthy(book.received["2"])
			for index = 1, 5 do
				book.friends[tostring(index)] = { name = "x", at = index }
			end
			Rules.trim(book.friends, 3)
			expect.equal(Rules.count(book.friends), 3)
			expect.equal(book.friends["1"], nil)
			expect.equal(book.friends["2"], nil)
		end)

		t.test("aceitar sem ter pedido não faz amigo", function()
			local book = emptyBook()
			expect.falsy(Rules.hear(book, "accepted", 7, "Eva", 1))
			expect.equal(Rules.status(book, 7), nil)
		end)
	end)

	t.describe("Contacts: servidor", function()
		t.test("pedir, avisar e aceitar", function()
			local world = setup()
			expect.truthy(world.Contacts.act(world.ana, "add", 2).ok)
			expect.equal(world.status(world.ana, 2), "sent")
			expect.equal(world.status(world.bia, 1), "received")
			expect.equal(#world.ctx.phone.sent, 1)
			expect.equal(world.ctx.phone.sent[1][2], "contacts.notice.request")
			world.Contacts.act(world.bia, "accept", 1)
			expect.equal(world.status(world.ana, 2), "friend")
			expect.equal(world.status(world.bia, 1), "friend")
			expect.truthy(world.Contacts.isFriend(world.ana, 2))
			expect.equal(world.ctx.phone.sent[2][2], "contacts.notice.accepted")
		end)

		t.test("pedir de novo não avisa outra vez, e pedir a quem já pediu aceita", function()
			local world = setup()
			world.Contacts.act(world.ana, "add", 2)
			world.Contacts.act(world.ana, "add", 2)
			expect.equal(#world.ctx.phone.sent, 1)
			world.Contacts.act(world.bia, "add", 1)
			expect.equal(world.status(world.ana, 2), "friend")
			expect.equal(world.status(world.bia, 1), "friend")
		end)

		t.test("recusar, cancelar e desfazer valem para os dois", function()
			local world = setup()
			for _, step in { { world.bia, 1, "decline" }, { world.ana, 2, "cancel" } } do
				world.Contacts.act(world.ana, "add", 2)
				world.Contacts.act(step[1], step[3], step[2])
				expect.equal(world.status(world.ana, 2), nil)
				expect.equal(world.status(world.bia, 1), nil)
			end
			world.Contacts.act(world.ana, "add", 2)
			world.Contacts.act(world.bia, "accept", 1)
			world.Contacts.act(world.ana, "remove", 2)
			expect.equal(world.status(world.bia, 1), nil)
		end)

		t.test("bloquear desfaz a amizade, e quem foi bloqueado não descobre", function()
			local world = setup()
			world.Contacts.act(world.ana, "add", 2)
			world.Contacts.act(world.bia, "accept", 1)
			world.Contacts.act(world.bia, "block", 1)
			expect.equal(world.status(world.bia, 1), "blocked")
			expect.equal(world.status(world.ana, 2), nil)
			expect.truthy(world.Contacts.hides(world.ana, 2))
			expect.falsy(world.Contacts.blocked(world.ana, 2))
			local before = #world.ctx.phone.sent
			expect.truthy(world.Contacts.act(world.ana, "add", 2).ok)
			expect.equal(world.status(world.bia, 1), "blocked")
			expect.equal(#world.ctx.phone.sent, before)
			world.Contacts.act(world.bia, "unblock", 1)
			expect.falsy(world.Contacts.hides(world.ana, 2))
		end)

		t.test("só dá para pedir a quem está na cidade e não a si mesmo", function()
			local world = setup()
			expect.falsy(world.Contacts.act(world.ana, "add", 1).ok)
			expect.falsy(world.Contacts.act(world.ana, "add", 99).ok)
			expect.falsy(world.Contacts.act(world.ana, "block", 99).ok)
			expect.falsy(world.Contacts.act(world.ana, "invalida", 2).ok)
		end)

		t.test("aceitar chega a quem já saiu", function()
			local world = setup()
			world.Contacts.act(world.ana, "add", 2)
			world.quit(world.ana)
			world.Contacts.act(world.bia, "accept", 1)
			local sent = world.ctx.data.sent[#world.ctx.data.sent]
			expect.equal(sent.userId, 1)
			expect.equal(sent.body.kind, "accepted")
		end)

		t.test("com o banco fora, nada muda", function()
			local world = setup()
			world.ctx.data.sendFails = true
			expect.falsy(world.Contacts.act(world.ana, "add", 2).ok)
			expect.equal(world.status(world.ana, 2), nil)
		end)

		t.test("o limite de amigos", function()
			local world = setup()
			world.ctx.config.maxFriends = 1
			world.ctx.data.global(world.ana).friends["50"] = { name = "Eva", at = 1 }
			expect.falsy(world.Contacts.act(world.ana, "add", 2).ok)
			world.Contacts.act(world.bia, "add", 1)
			expect.falsy(world.Contacts.act(world.ana, "accept", 2).ok)
			expect.equal(world.status(world.ana, 2), "received")
		end)
	end)
end
