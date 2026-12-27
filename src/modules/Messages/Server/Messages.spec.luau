--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Helpers = require(ServerStorage.Tests.Helpers)
local Phone = require(ReplicatedStorage.Shared.Core.Phone)
local Rules = require(ReplicatedStorage.Modules.Messages.Rules)
local manifest = require(ReplicatedStorage.Modules.Messages)

local function setup(): any
	local Messages = Helpers.requireFresh(script.Parent)
	local world: any = { Messages = Messages, players = {}, blocks = {}, forbidden = {}, channels = {} }
	Messages.services = {
		open = function(name: string)
			local channel = { name = name, users = {}, open = true }
			world.channels[name] = channel
			return channel
		end,
		close = function(channel: any)
			channel.open = false
		end,
		requester = function(channel: any, player: any)
			channel.requester = player.UserId
		end,
		joinAsync = function(channel: any, userId: number)
			channel.users[userId] = true
			return true
		end,
		leave = function(channel: any, userId: number)
			channel.users[userId] = nil
		end,
		allowedAsync = function(_player: any, userIds: { number })
			if world.robloxDown then
				return nil
			end
			local list = {}
			for _, id in userIds do
				if not world.forbidden[id] then
					table.insert(list, id)
				end
			end
			return list
		end,
	}
	local contacts = {
		here = function(userId: number)
			return world.players[userId]
		end,
		nameOf = function(player: any)
			return player.DisplayName
		end,
		blocked = function(player: any, userId: number)
			return world.blocks[`{player.UserId}:{userId}`] == true
		end,
		hidesIds = function(one: number, two: number)
			return world.blocks[`{one}:{two}`] == true or world.blocks[`{two}:{one}`] == true
		end,
	}
	contacts = contacts :: any
	(contacts :: any).hides = function(player: any, userId: number)
		return contacts.hidesIds(player.UserId, userId)
	end
	local chat = {
		filter = function(text: string)
			return if text == "feio" then "####" else text
		end,
	}
	local ctx: any = Helpers.makeContext(manifest, {
		getModule = function(name: string): any
			return if name == "Contacts" then contacts else chat
		end,
	})
	world.ctx = ctx
	Messages.init(ctx)
	for id = 1, 5 do
		world.players[id] = Helpers.fakePlayer({ UserId = id, Name = `J{id}`, DisplayName = `J{id}` })
	end
	function world.says(from: number, to: number, id: string, text: string?): boolean
		return ctx.chat.delivers(from, to, { Text = text or "oi", TextChannel = { Name = id } })
	end
	return world
end

return function(t: any)
	local expect = t.expect

	t.describe("Messages: regras", function()
		t.test("nome do grupo", function()
			expect.equal(Rules.name("  Turma   da marina "), "Turma da marina")
			expect.equal(Rules.name("a"), nil)
			expect.equal(Rules.name(string.rep("a", 25)), nil)
			expect.equal(Rules.name(string.rep("é", 24)), string.rep("é", 24))
		end)

		t.test("lista de pessoas sem repetir e sem lixo", function()
			expect.deepEqual(Rules.ids({ 2, 2, 3, 1 }, { 1 }, 5), { 2, 3 })
			expect.equal(Rules.ids({ 2, "x" } :: any, {}, 5), nil)
			expect.equal(Rules.ids({ 2.5 }, {}, 5), nil)
			expect.equal(Rules.ids({ 2, 3 }, {}, 1), nil)
		end)
	end)

	t.describe("Messages: servidor", function()
		t.test("conversa a dois: um canal só, e só os dois leem", function()
			local world = setup()
			local id = world.Messages.open(world.players[1], 2).id
			expect.truthy(id)
			expect.equal(string.sub(id, 1, #Phone.CHANNEL), Phone.CHANNEL)
			expect.equal(world.Messages.open(world.players[2], 1).id, id)
			expect.equal(world.channels[id].requester, 1)
			expect.truthy(world.says(1, 2, id))
			expect.truthy(world.says(2, 1, id))
			expect.truthy(world.says(1, 1, id))
			expect.falsy(world.says(1, 3, id))
			expect.falsy(world.says(3, 1, id))
			expect.falsy(world.says(1, 2, id, "/kick J2"))
			expect.falsy(world.says(1, 2, `{Phone.CHANNEL}99`))
			expect.truthy(world.says(1, 2, "RBXGeneral")) -- não é do celular
		end)

		t.test("quem não está aqui, a própria pessoa e quem eu bloqueei", function()
			local world = setup()
			expect.falsy(world.Messages.open(world.players[1], 99).id)
			expect.falsy(world.Messages.open(world.players[1], 1).id)
			world.blocks["1:2"] = true
			expect.falsy(world.Messages.open(world.players[1], 2).id)
			-- Quem foi bloqueado abre a conversa e não descobre, mas nada chega.
			local id = world.Messages.open(world.players[2], 1).id
			expect.truthy(id)
			expect.falsy(world.says(2, 1, id))
		end)

		t.test("o Roblox não deixa, ou não respondeu", function()
			local world = setup()
			world.forbidden[2] = true
			expect.contains(world.Messages.open(world.players[1], 2).message, "não permite")
			world.robloxDown = true
			expect.falsy(world.Messages.open(world.players[1], 3).id)
			expect.equal(next(world.channels), nil)
		end)

		t.test("sair da cidade acaba com a conversa a dois", function()
			local world = setup()
			local id = world.Messages.open(world.players[1], 2).id
			world.players[2] = nil
			world.Messages.forget(2)
			expect.falsy(world.channels[id].open)
			local last = world.ctx.net.fired[#world.ctx.net.fired]
			expect.equal(last[1], "Gone")
			expect.equal(last[2], world.players[1])
			expect.falsy(world.says(1, 2, id))
		end)

		t.test("grupo: criar, incluir, tirar e sair", function()
			local world = setup()
			world.forbidden[5] = true
			local id = world.Messages.create(world.players[1], "Turma", { 2, 3, 5 }).id
			expect.truthy(id)
			expect.truthy(world.says(2, 3, id))
			expect.falsy(world.says(1, 5, id))
			expect.falsy(world.Messages.add(world.players[2], id, { 4 }).id) -- só o dono
			expect.truthy(world.Messages.add(world.players[1], id, { 4 }).id)
			expect.truthy(world.says(4, 1, id))
			expect.falsy(world.Messages.leave(world.players[2], id, 3).id)
			expect.truthy(world.Messages.leave(world.players[1], id, 4).id)
			expect.falsy(world.says(4, 1, id))
			-- O dono sai: o grupo passa para quem entrou depois dele.
			world.Messages.leave(world.players[1], id, 1)
			expect.falsy(world.says(2, 1, id))
			expect.truthy(world.says(2, 3, id))
			expect.equal(world.channels[id].requester, 2)
			world.Messages.leave(world.players[3], id, 3)
			expect.falsy(world.channels[id].open)
		end)

		t.test("quem me bloqueou não entra no meu grupo", function()
			local world = setup()
			world.blocks["2:1"] = true
			expect.falsy(world.Messages.create(world.players[1], "Turma", { 2 }).id)
			world.ctx.guard.now += 61
			local id = world.Messages.create(world.players[1], "Turma", { 2, 3 }).id
			expect.falsy(world.says(1, 2, id))
			expect.truthy(world.says(1, 3, id))
		end)

		t.test("nome filtrado, pressa e limites do grupo", function()
			local world = setup()
			expect.falsy(world.Messages.create(world.players[1], "feio", { 2 }).id)
			expect.falsy(world.Messages.create(world.players[1], "Turma", { 2 }).id) -- antes de 60 s
			world.ctx.guard.now += 61
			expect.falsy(world.Messages.create(world.players[1], "Turma", {}).id)
			world.ctx.config.groupMax = 3
			expect.falsy(world.Messages.create(world.players[1], "Turma", { 2, 3, 4 }).id)
			world.ctx.config.groupsEach = 1
			expect.truthy(world.Messages.create(world.players[1], "Turma", { 2, 3 }).id)
			world.ctx.guard.now += 61
			expect.falsy(world.Messages.create(world.players[1], "Outra", { 2, 3 }).id)
		end)
	end)
end
