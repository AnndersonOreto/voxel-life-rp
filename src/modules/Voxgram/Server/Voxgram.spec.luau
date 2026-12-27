--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Helpers = require(ServerStorage.Tests.Helpers)
local Rules = require(ReplicatedStorage.Modules.Voxgram.Rules)
local manifest = require(ReplicatedStorage.Modules.Voxgram)

local VIEW = { r = 1.78, y = 0.05, h = 0.78 }

local function setup(): any
	local Voxgram = Helpers.requireFresh(script.Parent)
	local world: any = { Voxgram = Voxgram, now = 10000, noPhotos = {}, blocks = {}, players = {}, audit = {} }
	Voxgram.services = {
		now = function()
			return world.now
		end,
		place = function()
			return "Marina"
		end,
		mayShareAsync = function(player: any)
			return not world.noPhotos[player.UserId]
		end,
		ownsAsync = function(_player: any, asset: number)
			return asset ~= 666
		end,
	}
	local modules = {
		Contacts = {
			blocked = function(player: any, userId: number)
				return world.blocks[`{player.UserId}:{userId}`] == true
			end,
			here = function(userId: number)
				return world.players[userId]
			end,
		},
		Chat = {
			filter = function(text: string)
				return if world.filterDown then nil else (string.gsub(text, "feio", "####"))
			end,
		},
	} :: { [string]: any }
	local ctx: any = Helpers.makeContext(manifest, {
		getModule = function(name: string): any
			return modules[name]
		end,
	})
	ctx.audit = {
		record = function(event: string)
			table.insert(world.audit, event)
		end,
	}
	world.ctx = ctx
	Voxgram.init(ctx)
	for id = 1, 3 do
		local player = Helpers.fakePlayer({ UserId = id, Name = `J{id}`, DisplayName = `J{id}` })
		world.players[id] = player
		ctx.data.online[id] = player
	end
	function world.post(id: number, fields: any?): any
		local sent = { caption = "", showPlace = true, period = "noite" } :: any
		for key, value in fields or {} do
			sent[key] = value
		end
		ctx.guard.now += 400
		return Voxgram.publish(world.players[id], sent)
	end
	return world
end

return function(t: any)
	local expect = t.expect

	t.describe("Voxgram: regras", function()
		t.test("legenda, visor e tempo", function()
			expect.equal(Rules.caption(" Lua  cheia\nno píer "), "Lua cheia no píer")
			expect.equal(Rules.caption(string.rep("é", 120)), string.rep("é", 120))
			expect.equal(Rules.caption(string.rep("a", 121)), nil)
			expect.equal(Rules.caption(5), nil)
			expect.truthy(Rules.view(VIEW))
			for _, bad in
				{ { r = 1.7, y = 0.5, h = 0.78 }, { r = 0 / 0, y = 0, h = 1 }, { r = 99, y = 0, h = 1 }, {}, 3 } :: { any }
			do
				expect.equal(Rules.view(bad), nil)
			end
			expect.equal((Rules.ago(10)), "voxgram.ago.now")
			local key, n = Rules.ago(7300)
			expect.equal(key, "voxgram.ago.hours")
			expect.equal(n, 2)
		end)

		t.test("curtir conta uma vez por pessoa", function()
			local post: any = { likes = 0, fans = {} }
			Rules.like(post, 5, true)
			Rules.like(post, 5, true)
			Rules.like(post, 6, true)
			expect.equal(post.likes, 2)
			Rules.like(post, 5, false)
			Rules.like(post, 5, false)
			expect.equal(post.likes, 1)
			expect.truthy(post.fans[6])
		end)
	end)

	t.describe("Voxgram: servidor", function()
		t.test("publicar com foto e ver no feed", function()
			local world = setup()
			world.Voxgram.where(world.players[1])
			expect.truthy(world.post(1, { asset = 77, view = VIEW, caption = "Lua cheia" }).ok)
			local list = world.Voxgram.feed(world.players[2]).posts
			expect.equal(#list, 1)
			expect.equal(list[1].asset, 77)
			expect.equal(list[1].place, "Marina")
			expect.equal(list[1].caption, "Lua cheia")
			expect.equal(list[1].name, "J1")
			expect.equal(#world.Voxgram.posts(world.players[2], 1).posts, 1)
		end)

		t.test("só texto, sem foto nem cena", function()
			local world = setup()
			expect.truthy(world.post(1, { caption = "Alguém vende um carro?", period = false }).ok)
			local post = world.Voxgram.feed(world.players[2]).posts[1]
			expect.equal(post.caption, "Alguém vende um carro?")
			expect.truthy(Rules.onlyText(post))
			-- Vazia não vai.
			expect.falsy(world.post(2, { caption = "  ", period = false }).ok)
			expect.equal(#world.Voxgram.feed(world.players[2]).posts, 1)
		end)

		t.test("quem não pode ver a foto vê a cena, e não uma publicação só de texto", function()
			local world = setup()
			world.noPhotos[2] = true
			world.post(1, { asset = 77, view = VIEW, period = false })
			expect.falsy(Rules.onlyText(world.Voxgram.feed(world.players[2]).posts[1]))
		end)

		t.test("sem mostrar o lugar, ninguém o recebe", function()
			local world = setup()
			world.Voxgram.where(world.players[1])
			world.post(1, { showPlace = false })
			expect.equal(world.Voxgram.feed(world.players[2]).posts[1].place, nil)
		end)

		t.test("uma a cada 5 minutos", function()
			local world = setup()
			expect.truthy(world.post(1).ok)
			expect.falsy(world.post(1).ok)
			expect.falsy(world.Voxgram.status(world.players[1]).ok)
			world.now += 300
			expect.truthy(world.Voxgram.status(world.players[1]).ok)
			expect.truthy(world.post(1).ok)
		end)

		t.test("imagem de outra pessoa, visor inválido e conta sem fotos", function()
			local world = setup()
			expect.falsy(world.post(1, { asset = 666, view = VIEW }).ok)
			expect.falsy(world.post(1, { asset = 77 }).ok)
			expect.falsy(world.post(1, { asset = "77", view = VIEW }).ok)
			world.noPhotos[2] = true
			expect.falsy(world.post(2, { asset = 77, view = VIEW }).ok)
			expect.truthy(world.post(2).ok) -- a cena pode
			-- Quem não pode ver fotos recebe a publicação sem a imagem.
			world.post(1, { asset = 77, view = VIEW })
			local list = world.Voxgram.feed(world.players[2]).posts
			expect.equal(list[1].userId, 1)
			expect.equal(list[1].asset, nil)
		end)

		t.test("a legenda passa pelo filtro, e sem resposta dele nada sai", function()
			local world = setup()
			world.post(1, { caption = "que feio" })
			expect.equal(world.Voxgram.feed(world.players[2]).posts[1].caption, "que ####")
			world.filterDown = true
			expect.falsy(world.post(2, { caption = "oi" }).ok)
			expect.equal(#world.Voxgram.feed(world.players[2]).posts, 1)
		end)

		t.test("as curtidas aparecem na hora, no feed e na página do autor", function()
			local world = setup()
			world.post(1)
			local Voxgram = world.Voxgram
			local id = Voxgram.feed(world.players[1]).posts[1].id
			Voxgram.like(world.players[1], id, true)
			Voxgram.like(world.players[2], id, true)
			Voxgram.like(world.players[3], id, true)
			Voxgram.like(world.players[3], id, false)
			Voxgram.like(world.players[3], 999, true) -- não existe
			local shown = Voxgram.feed(world.players[2]).posts[1]
			expect.equal(shown.likes, 2)
			expect.truthy(shown.liked)
			expect.falsy(Voxgram.feed(world.players[3]).posts[1].liked)
			expect.equal(Voxgram.posts(world.players[3], 1).posts[1].likes, 2)
		end)

		t.test("ficam depois que o autor sai, e somem quando o servidor fecha", function()
			local world = setup()
			world.post(1, { caption = "oi" })
			world.Voxgram.forget(world.players[1])
			world.players[1] = nil
			expect.equal(#world.Voxgram.feed(world.players[2]).posts, 1)
			-- O servidor seguinte, com os mesmos dados dos jogadores.
			local nextServer = Helpers.requireFresh(script.Parent)
			nextServer.services = world.Voxgram.services
			nextServer.init(world.ctx)
			expect.equal(#nextServer.feed(world.players[2]).posts, 0)
		end)

		t.test("apagar é só do autor", function()
			local world = setup()
			world.post(1)
			local id = world.Voxgram.feed(world.players[1]).posts[1].id
			expect.falsy(world.Voxgram.delete(world.players[2], id).ok)
			expect.truthy(world.Voxgram.delete(world.players[1], id).ok)
			expect.truthy(world.Voxgram.delete(world.players[1], id).ok) -- já não existe
			expect.equal(#world.Voxgram.feed(world.players[2]).posts, 0)
			expect.equal(#world.Voxgram.posts(world.players[2], 1).posts, 0)
		end)

		t.test("quem eu bloqueei não aparece para mim", function()
			local world = setup()
			world.post(1)
			world.blocks["2:1"] = true
			expect.equal(#world.Voxgram.feed(world.players[2]).posts, 0)
			expect.equal(#world.Voxgram.feed(world.players[3]).posts, 1)
		end)

		t.test("o feed e o que o servidor guarda têm limite", function()
			local world = setup()
			world.ctx.config.feedSize, world.ctx.config.keepPosts = 2, 3
			for id = 1, 3 do
				world.post(id)
			end
			world.now += 300
			world.post(3)
			local list = world.Voxgram.feed(world.players[2]).posts
			expect.equal(#list, 2)
			expect.equal(list[1].id, 4)
			expect.equal(#world.Voxgram.posts(world.players[2], 1).posts, 0) -- a mais velha saiu
			expect.equal(#world.Voxgram.posts(world.players[2], 2).posts, 1)
		end)
	end)

	t.describe("Voxgram: staff", function()
		t.test("ver, apagar e respeitar o cargo", function()
			local world = setup()
			world.post(1, { caption = "oi" })
			local target = { userId = 1, name = "J1", player = world.players[1] }
			local commands = world.ctx.commands
			local lines = commands.run(world.players[2], "phone posts", { target = target })
			expect.equal(lines[1].key, "voxgram.posts.title")
			expect.equal(lines[2].args.id, 1)
			expect.equal(commands.run(world.players[2], "phone deletepost", { id = 1 })[1].key, "voxgram.err.rank")
			world.ctx.perms.ranks[world.players[2]] = { 50, false }
			expect.equal(commands.run(world.players[2], "phone deletepost", { id = 9 })[1].key, "voxgram.err.unknown")
			expect.equal(commands.run(world.players[2], "phone deletepost", { id = 1 })[1].key, "voxgram.deleted")
			expect.equal(#world.Voxgram.feed(world.players[2]).posts, 0)
			expect.equal(world.ctx.phone.sent[1][2], "voxgram.notice.deleted")
		end)

		t.test("impedir de publicar e liberar", function()
			local world = setup()
			world.ctx.perms.ranks[world.players[2]] = { 50, false }
			local target = { userId = 1, name = "J1", player = world.players[1] }
			local commands = world.ctx.commands
			expect.equal(
				commands.run(world.players[2], "phone ban", { target = target, duration = 3600 })[1].key,
				"voxgram.banned"
			)
			expect.falsy(world.post(1).ok)
			world.now += 3601
			expect.truthy(world.post(1).ok)
			world.now += 301
			commands.run(world.players[2], "phone ban", { target = target, duration = 3600 })
			commands.run(world.players[2], "phone unban", { target = target })
			expect.truthy(world.post(1).ok)
		end)

		t.test("denunciar avisa a staff e fica no histórico", function()
			local world = setup()
			world.post(1)
			expect.truthy(world.Voxgram.report(world.players[2], 1).ok)
			expect.equal(world.ctx.commands.notified[1][1], "voxgram.delete")
			expect.equal(world.audit[1], "voxgram.report")
			expect.falsy(world.Voxgram.report(world.players[2], 1).ok) -- uma de cada vez
		end)
	end)
end
