--!strict
-- Testes do Level: a conta do XP, o que conta como ativo, a ausência, a subida de nível, as
-- mudanças da staff (online e offline) e os comandos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Rules = require(ReplicatedStorage.Modules.Level.Rules)
	local manifest = require(ReplicatedStorage.Modules.Level)

	t.describe("contas", function()
		t.test("10 minutos dão 1 XP e 6 XP dão 1 nível", function()
			local progress = { level = 1, xp = 0, seconds = 0 }
			expect.equal(Rules.advance(progress, 599, 10, 6), 0)
			expect.equal(progress.xp, 0)
			expect.equal(Rules.advance(progress, 1, 10, 6), 0)
			expect.equal(progress.xp, 1)
			expect.equal(progress.seconds, 0)
			expect.equal(Rules.advance(progress, 3000, 10, 6), 1)
			expect.equal(progress.level, 2)
			expect.equal(progress.xp, 0)
		end)

		t.test("o que sobra continua contando e muito tempo sobe vários níveis", function()
			local progress = { level = 4, xp = 5, seconds = 590 }
			expect.equal(Rules.advance(progress, 3600 + 20, 10, 6), 2)
			expect.equal(progress.level, 6)
			expect.equal(progress.xp, 0)
			expect.equal(progress.seconds, 10)
		end)

		t.test("XP guardado acima do novo limite vira nível, e o máximo segura", function()
			local progress = { level = 1, xp = 5, seconds = 0 }
			expect.equal(Rules.advance(progress, 1, 10, 3), 1)
			expect.equal(progress.xp, 2)
			local top = { level = Rules.MAX_LEVEL, xp = 5, seconds = 599 }
			expect.equal(Rules.advance(top, 1, 10, 6), 0)
			expect.equal(top.level, Rules.MAX_LEVEL)
		end)

		t.test("quanto falta e horas", function()
			expect.equal(Rules.minutesLeft({ level = 1, xp = 0, seconds = 0 }, 10, 6), 60)
			expect.equal(Rules.minutesLeft({ level = 1, xp = 5, seconds = 570 }, 10, 6), 1)
			expect.equal(Rules.hours(5400), "1h 30min")
			expect.equal(Rules.hours(59), "0min")
		end)
	end)

	-- Um Level com relógio, posição e atributos falsos.
	local function setup(vanished: boolean?)
		local Level = Helpers.requireFresh(script.Parent)
		local cities = { paused = false, hours = 3, set = {} :: { any } }
		function cities.pauseHours(_: any, on: boolean)
			cities.paused = on
		end
		function cities.globalHours(): number
			return cities.hours
		end
		function cities.setGlobalHoursAsync(userId: number, hours: number): (boolean, string?)
			table.insert(cities.set, { userId, hours })
			return true, nil
		end
		local ctx: any = Helpers.makeContext(manifest, {
			getModule = function(): any
				return cities
			end,
		})
		ctx.cities = cities
		local player = Helpers.fakePlayer({ UserId = 7, Name = "Ana" })
		local original = player.GetAttribute
		function player.GetAttribute(self: any, name: string): any
			if name == "VoxelVanish" then
				return vanished
			end
			return original(self, name)
		end
		local world = {
			now = 0,
			position = Vector3.zero :: Vector3?,
			pushing = false,
			attributes = {} :: { [string]: any },
			online = { [7] = player } :: { [number]: any },
		}
		Level.services = {
			now = function(): number
				return world.now
			end,
			sample = function(): (Vector3?, boolean)
				return world.position, world.pushing
			end,
			publish = function(_: any, name: string, value: any)
				world.attributes[name] = value
			end,
			find = function(userId: number): any
				return world.online[userId]
			end,
		}
		ctx.data.online = world.online
		Level.init(ctx)
		ctx.data.ready:Fire(player)
		task.wait()
		-- Passa o tempo de um em um segundo.
		local function pass(seconds: number)
			for _ = 1, seconds do
				world.now += 1
				Level.tick(player, 1)
			end
		end
		return Level, ctx, player, world, pass
	end

	t.describe("tempo ativo", function()
		t.test("os atributos saem quando os dados chegam", function()
			local _, _, _, world = setup()
			expect.equal(world.attributes[Rules.LEVEL], 0)
			expect.equal(world.attributes[Rules.XP], 0)
		end)

		t.test("parado 10 minutos fica ausente, e o tempo para", function()
			local Level, ctx, player, world, pass = setup()
			local changes = {}
			Level.AfkChanged:Connect(function(_, afk)
				table.insert(changes, afk)
			end)
			pass(599)
			expect.falsy(Level.isAfk(player))
			expect.equal(ctx.data.player(player).playtime, 599)
			pass(300)
			expect.truthy(Level.isAfk(player))
			expect.equal(world.attributes[Rules.AFK], true)
			expect.equal(ctx.data.player(player).playtime, 599)
			expect.truthy(ctx.cities.paused)
			expect.equal(ctx.hud.labels[1][3], "level.afk.label")
			expect.equal(#ctx.hud.labels, 1)
			task.wait()
			expect.equal(#changes, 1)
		end)

		t.test("andar volta a contar; pular no lugar não", function()
			local Level, ctx, player, world, pass = setup()
			pass(700)
			world.position, world.pushing = Vector3.new(0, 7, 0), true
			pass(5)
			expect.truthy(Level.isAfk(player))
			world.position = Vector3.new(8, 0, 0)
			pass(1)
			expect.falsy(Level.isAfk(player))
			expect.equal(world.attributes[Rules.AFK], nil)
			expect.equal(ctx.hud.cleared[1][2], "esquerda")
			expect.falsy(ctx.cities.paused)
			expect.equal(ctx.data.player(player).playtime, 600)
		end)

		t.test("ser levado não conta", function()
			local Level, _, player, world, pass = setup()
			pass(700)
			for step = 1, 20 do
				world.position = Vector3.new(step * 20, 0, 0)
				pass(1)
			end
			expect.truthy(Level.isAfk(player))
		end)

		t.test("andar aos poucos conta", function()
			local Level, _, player, world, pass = setup()
			world.pushing = true
			for step = 1, 1200 do
				world.position = Vector3.new(step * 0.5, 0, 0)
				pass(1)
			end
			expect.falsy(Level.isAfk(player))
		end)

		t.test("usar um ponto, falar no chat e Level.active contam", function()
			local Level, ctx, player, _, pass = setup()
			pass(700)
			ctx.interact.used:Fire(player)
			task.wait()
			expect.falsy(Level.isAfk(player))
			pass(700)
			expect.truthy(Level.isAfk(player))
			ctx.chat.say(player, "oi")
			expect.falsy(Level.isAfk(player))
			pass(700)
			Level.active(player)
			expect.falsy(Level.isAfk(player))
		end)

		t.test("sem dados carregados não conta nem dá erro", function()
			local Level, ctx, player, _, pass = setup()
			ctx.data.unready(player)
			pass(5)
			expect.equal(Level.get(player), nil)
		end)
	end)

	t.describe("subir de nível", function()
		t.test("avisa, brilha para todos e dispara LevelUp", function()
			local Level, ctx, player, world, pass = setup()
			local ups = {}
			Level.LevelUp:Connect(function(...)
				table.insert(ups, { ... })
			end)
			local section = ctx.data.player(player)
			section.xp, section.seconds = 5, 599
			pass(1)
			expect.equal(section.level, 1)
			expect.equal(world.attributes[Rules.LEVEL], 1)
			expect.equal(world.attributes[Rules.XP], 0)
			expect.equal(ctx.hud.labels[1][2], "centro")
			expect.equal(ctx.hud.labels[1][4].level, 1)
			expect.equal(ctx.net.firedAll[1][2], 7)
			task.wait()
			expect.equal(ups[1][2], 1)
			expect.equal(ups[1][3], 1)
			expect.equal(ups[1][4], "time")
		end)

		t.test("cada XP avisa só quem ganhou; o que fecha o nível fica com o aviso do nível", function()
			local _, ctx, player, _, pass = setup()
			local section = ctx.data.player(player)
			section.seconds = 599
			pass(1)
			expect.equal(section.xp, 1)
			expect.equal(#ctx.net.fired, 1)
			expect.equal(ctx.net.fired[1][1], "GainedXp")
			expect.equal(ctx.net.fired[1][2], player)
			section.xp, section.seconds = 5, 599
			pass(1)
			expect.equal(section.level, 1)
			expect.equal(#ctx.net.fired, 1)
		end)

		t.test("staff invisível só avisa a si mesma", function()
			local _, ctx, player, _, pass = setup(true)
			local section = ctx.data.player(player)
			section.xp, section.seconds = 5, 599
			pass(1)
			expect.equal(#ctx.net.firedAll, 0)
			expect.equal(ctx.net.fired[1][2], player)
		end)
	end)

	t.describe("comandos", function()
		t.test("/level e /playtime", function()
			local _, ctx, player = setup()
			local section = ctx.data.player(player)
			section.level, section.xp, section.playtime = 12, 3, 5400
			local reply = ctx.commands.run(player, "level")[1]
			expect.equal(reply.args.level, 12)
			expect.equal(reply.args.minutes, 30)
			reply = ctx.commands.run(player, "playtime")[1]
			expect.equal(reply.args.city, "1h 30min")
			expect.equal(reply.args.all, "3h 0min")
		end)

		t.test("/level set e add: sobe com aviso, desce sem, e respeita os limites", function()
			local _, ctx, player, world = setup()
			local target = { name = "Ana", userId = 7 }
			expect.equal(ctx.commands.run(player, "level set", { target = target, value = 10 })[1].kind, "ok")
			expect.equal(world.attributes[Rules.LEVEL], 10)
			expect.equal(#ctx.hud.labels, 1)
			ctx.commands.run(player, "level add", { target = target, value = -50 })
			expect.equal(world.attributes[Rules.LEVEL], 0)
			expect.equal(#ctx.hud.labels, 1)
			ctx.commands.run(player, "level add", { target = target, value = 2 })
			expect.equal(world.attributes[Rules.LEVEL], 2)
			expect.equal(#ctx.hud.labels, 2)
		end)

		t.test("quem está fora recebe quando entrar", function()
			local _, ctx, player = setup()
			local reply =
				ctx.commands.run(player, "level add", { target = { name = "Beto", userId = 9 }, value = 1 })[1]
			expect.equal(reply.key, "level.later")
			expect.equal(ctx.data.sent[1].userId, 9)
		end)

		t.test("/playtime global set muda só as horas globais", function()
			local _, ctx, player = setup()
			ctx.commands.run(player, "playtime global set", { target = { name = "Ana", userId = 7 }, hours = 2.5 })
			expect.deepEqual(ctx.cities.set, { { 7, 2.5 } })
			expect.equal(ctx.data.player(player).playtime, 0)
		end)

		t.test("/afk check", function()
			local _, ctx, player, _, pass = setup()
			local args = { target = { name = "Ana", userId = 7 } }
			expect.equal(ctx.commands.run(player, "afk check", args)[1].key, "level.afk.no")
			pass(660)
			local reply = ctx.commands.run(player, "afk check", args)[1]
			expect.equal(reply.key, "level.afk.yes")
			expect.equal(reply.args.idle, "11min")
			expect.equal(
				ctx.commands.run(player, "afk check", { target = { name = "Beto", userId = 9 } })[1].key,
				"level.err.notHere"
			)
		end)
	end)
end
