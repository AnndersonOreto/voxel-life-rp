--!strict
-- Testes do módulo Staff no servidor, com um mundo falso: teleportes, locais, fly, speed,
-- freeze, vanish, vida, /whois, /seen e as mensagens entre servidores.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local manifest = require(ReplicatedStorage.Modules.Staff)
	local Places = require(script.Parent.Places)

	local function fakeStore()
		local store = { value = nil :: any }
		function store.GetAsync(self: any, _key: string): any
			return self.value
		end
		function store.UpdateAsync(self: any, _key: string, fn: (any) -> any): any
			local result = fn(if self.value then table.clone(self.value) else nil)
			if result ~= nil then
				self.value = result
			end
			return result
		end
		return store
	end

	local fakeMessaging = {
		PublishAsync = function() end,
		SubscribeAsync = function()
			return {}
		end,
	}

	local function root(position: Vector3): any
		return { CFrame = CFrame.new(position), Position = position }
	end

	-- Um Staff novo numa cidade (geral-1) com a staff (moderador), um alvo e outro jogador.
	local function setup(place: string?)
		local Staff = Helpers.requireFresh(script.Parent)
		local staff = Helpers.fakePlayer({ Name = "Mod", UserId = 10 })
		local alvo = Helpers.fakePlayer({ Name = "Alvo", UserId = 20 })
		local outro = Helpers.fakePlayer({ Name = "Outro", UserId = 30 })
		local panel = {}
		function panel.profile() end
		function panel.profileAsync(_viewer: any, query: string): any
			return {
				userId = tonumber(query),
				name = "Alvo",
				online = true,
				lines = { { label = "Grupos", value = "default" } },
			}
		end
		local ctx: any = Helpers.makeContext(manifest, {
			place = place or "city",
			city = if (place or "city") == "city" then { id = "geral-1", season = 1 } else nil,
			panel = panel,
		})
		local world = {
			now = 1000,
			players = { staff, alvo, outro },
			roots = {
				[staff] = root(Vector3.new(0, 5, 0)),
				[alvo] = root(Vector3.new(100, 5, 0)),
				[outro] = root(Vector3.new(-100, 5, 0)),
			},
			teleports = {},
			attrs = {},
			life = {},
			vanished = {},
			focus = {},
			published = {},
			filterFails = false,
		}
		local store = fakeStore()
		Staff.services = {
			now = function(): number
				return world.now
			end,
			players = function(): { any }
				return world.players
			end,
			rootOf = function(player: any): any
				return world.roots[player]
			end,
			teleport = function(player: any, cframe: CFrame): boolean
				local current = world.roots[player]
				if current == nil then
					return false
				end
				current.CFrame = cframe
				current.Position = cframe.Position
				table.insert(world.teleports, { player, cframe })
				return true
			end,
			setRoot = function(player: any, name: string, value: any)
				world.attrs[player] = world.attrs[player] or {}
				world.attrs[player][name] = value
			end,
			heal = function(player: any): boolean
				world.life[player] = "healed"
				return true
			end,
			kill = function(player: any): boolean
				world.life[player] = "killed"
				return true
			end,
			revive = function(player: any): boolean
				world.life[player] = "revived"
				return true
			end,
			vanish = function(player: any, on: boolean)
				world.vanished[player] = on
			end,
			focus = function(player: any, target: any)
				world.focus[player] = target or false
			end,
			filter = function(text: string): string?
				return if world.filterFails then nil else text
			end,
			publish = function(message: any): boolean
				table.insert(world.published, message)
				return true
			end,
			subscribe = function(): boolean
				return true
			end,
			serverId = "aqui",
			places = Places.new({ store = store, messaging = fakeMessaging, log = ctx.log }),
		}
		Staff.init(ctx)
		ctx.perms.ranks[10] = { 40, false }
		ctx.perms.ranks[20] = { 0, false }
		ctx.perms.ranks[30] = { 0, false }
		local function arg(player: any): any
			return { userId = player.UserId, name = player.Name, player = player }
		end
		local function run(path: string, args: { [string]: any }?, extra: any?): { any }
			return ctx.commands.run(staff, path, args, extra)
		end
		return Staff, ctx, world, staff, alvo, outro, arg, run
	end

	local function firedTo(ctx: any, name: string, player: any): { any }
		local list = {}
		for _, fired in ctx.net.fired do
			if fired[1] == name and fired[2] == player then
				table.insert(list, fired)
			end
		end
		return list
	end

	t.describe("Staff", function()
		t.test("/tp vai até o jogador; a si mesmo não", function()
			local _, ctx, world, staff, alvo, _, arg, run = setup()
			expect.equal(run("tp", { target = arg(alvo) })[1].key, "staff.tp.done")
			expect.equal(world.teleports[1][1], staff)
			expect.near((world.roots[staff].Position - Vector3.new(100, 5, 0)).Magnitude, 4, 0.01)
			expect.contains(ctx.guard.teleports, staff)
			expect.equal(run("tp", { target = arg(staff) })[1].key, "staff.err.self")
		end)

		t.test("/tp de quem está em outra cidade diz onde ele está", function()
			local _, ctx, _, _, _, _, _, run = setup()
			ctx.data.stored.global[50] = { vanished = false, seenAt = 990, lastPlace = "geral-2" }
			ctx.data.elsewhere[50] = true
			local replies = run("tp", { target = { userId = 50, name = "Longe" } })
			expect.equal(replies[1].key, "staff.err.elsewhere")
			expect.equal(replies[1].args.place, "geral-2")
			ctx.data.elsewhere[50] = nil
			expect.equal(run("tp", { target = { userId = 50, name = "Longe" } })[1].key, "staff.err.notHere")
		end)

		t.test("/tp a b precisa de tp.others e de cargo maior que o de quem é levado", function()
			local _, ctx, world, staff, alvo, outro, arg, run = setup()
			expect.equal(run("tp", { target = arg(alvo), destination = arg(outro) })[1].key, "staff.err.tpOthers")
			ctx.perms.grant(staff, "staff.tp.others")
			expect.equal(run("tp", { target = arg(alvo), destination = arg(outro) })[1].key, "staff.tp.others")
			expect.equal(world.teleports[1][1], alvo)
			ctx.perms.ranks[20] = { 60, false }
			expect.equal(run("tp", { target = arg(alvo), destination = arg(outro) })[1].key, "staff.err.rank")
		end)

		t.test("/bring puxa o jogador até a staff", function()
			local _, _, world, staff, alvo, _, arg, run = setup()
			expect.equal(run("bring", { target = arg(alvo) })[1].key, "staff.bring.done")
			expect.near((world.roots[alvo].Position - world.roots[staff].Position).Magnitude, 4, 0.01)
		end)

		t.test("/locais e /goto: salva, lista, vai, apaga e recusa nomes ruins", function()
			local _, _, world, staff, _, _, _, run = setup()
			expect.equal(run("locais")[1].key, "staff.goto.none")
			world.roots[staff] = root(Vector3.new(50, 10, 50))
			expect.equal(run("locais set", { name = "Praca" })[1].key, "staff.goto.saved")
			expect.equal(run("locais")[1].args.names, "praca")
			world.roots[staff] = root(Vector3.new(0, 5, 0))
			expect.equal(run("goto", { name = "praca" })[1].key, "staff.goto.done")
			expect.near((world.roots[staff].Position - Vector3.new(50, 10, 50)).Magnitude, 0, 0.01)
			expect.equal(run("goto", { name = "nada" })[1].key, "staff.goto.missing")
			expect.equal(run("locais set", { name = "com espaço" })[1].key, "staff.goto.badName")
			expect.equal(run("locais del", { name = "praca" })[1].key, "staff.goto.deleted")
			expect.equal(run("locais del", { name = "praca" })[1].key, "staff.goto.missing")
		end)

		t.test("/goto só nas cidades", function()
			local _, _, _, _, _, _, _, run = setup("lobby")
			expect.equal(run("goto", { name = "praca" })[1].key, "staff.goto.cityOnly")
		end)

		t.test("/fly e /speed ligam a simulação e dispensam o anti-trapaça", function()
			local _, ctx, world, staff, _, _, _, run = setup()
			expect.equal(run("fly")[1].key, "staff.fly.on")
			expect.equal(world.attrs[staff].StaffFly, true)
			expect.equal(ctx.guard.exempted[staff].fly, true)
			expect.equal(run("fly")[1].key, "staff.fly.off")
			expect.equal(world.attrs[staff].StaffFly, nil)
			expect.equal(ctx.guard.exempted[staff].fly, nil)

			expect.equal(run("speed", { value = 80 })[1].key, "staff.speed.done")
			expect.equal(world.attrs[staff].StaffSpeed, 80)
			expect.equal(run("speed", { value = 400 })[1].key, "staff.speed.max")
			expect.equal(run("speed", { value = 0 })[1].key, "staff.speed.reset")
			expect.equal(world.attrs[staff].StaffSpeed, nil)
			expect.equal(ctx.guard.exempted[staff].speed, nil)
		end)

		t.test("/freeze congela e avisa; só em cargo menor", function()
			local _, ctx, world, _, alvo, _, arg, run = setup()
			expect.equal(run("freeze", { target = arg(alvo) })[1].key, "staff.freeze.done")
			expect.equal(world.attrs[alvo].StaffFrozen, true)
			expect.equal(#firedTo(ctx, "Chat", alvo), 1)
			expect.equal(run("unfreeze", { target = arg(alvo) })[1].key, "staff.unfreeze.done")
			expect.equal(world.attrs[alvo].StaffFrozen, nil)
			ctx.perms.ranks[20] = { 40, false }
			expect.equal(run("freeze", { target = arg(alvo) })[1].key, "staff.err.rank")
		end)

		t.test("o que estava ligado volta no personagem novo", function()
			local Staff, ctx, world, staff, _, _, _, run = setup()
			run("fly")
			run("speed", { value = 50 })
			run("vanish")
			world.attrs[staff] = {}
			world.vanished[staff] = nil
			Staff.applyCharacter(staff)
			expect.equal(world.attrs[staff].StaffFly, true)
			expect.equal(world.attrs[staff].StaffSpeed, 50)
			expect.equal(world.vanished[staff], true)
			local _ = ctx
		end)

		t.test("/vanish liga e desliga e fica salvo no perfil", function()
			local _, ctx, world, staff, _, _, _, run = setup()
			expect.equal(run("vanish")[1].key, "staff.vanish.on")
			expect.equal(world.vanished[staff], true)
			expect.equal(ctx.data.global(staff).vanished, true)
			expect.equal(run("vanish")[1].key, "staff.vanish.off")
			expect.equal(world.vanished[staff], false)
		end)

		t.test("/heal e /revive em qualquer um; /kill só em cargo menor", function()
			local _, ctx, world, _, alvo, _, arg, run = setup()
			run("heal", { target = arg(alvo) })
			expect.equal(world.life[alvo], "healed")
			run("revive", { target = arg(alvo) })
			expect.equal(world.life[alvo], "revived")
			expect.equal(run("kill", { target = arg(alvo) })[1].key, "staff.kill.done")
			expect.equal(world.life[alvo], "killed")
			ctx.perms.ranks[20] = { 60, false }
			world.life[alvo] = nil
			expect.equal(run("kill", { target = arg(alvo) })[1].key, "staff.err.rank")
			expect.equal(world.life[alvo], nil)
		end)

		t.test("/whois mostra a ficha do painel", function()
			local _, _, _, _, alvo, _, arg, run = setup()
			local replies = run("whois", { target = arg(alvo) })
			expect.equal(replies[1].key, "staff.whois.header")
			expect.equal(replies[2].text, "Grupos: default")
		end)

		t.test("/seen: aqui, online em outra cidade, offline e nunca visto", function()
			local Staff, ctx, world, _, alvo, _, arg, run = setup()
			expect.equal(run("seen", { target = arg(alvo) })[1].key, "staff.seen.here")
			ctx.data.stored.global[50] = { vanished = false, seenAt = 400, lastPlace = "geral-2" }
			ctx.data.elsewhere[50] = true
			local online = run("seen", { target = { userId = 50, name = "Longe" } })
			expect.equal(online[1].key, "staff.seen.online")
			expect.equal(online[1].args.place, "geral-2")
			ctx.data.elsewhere[50] = nil
			local offline = run("seen", { target = { userId = 50, name = "Longe" } })
			expect.equal(offline[1].key, "staff.seen.offline")
			expect.equal(offline[1].args.ago, "10m")
			expect.equal(run("seen", { target = { userId = 60, name = "Novo" } })[1].key, "staff.seen.never")
			-- O relógio marca quem está jogando aqui.
			world.now = 2000
			Staff.tick()
			expect.equal(ctx.data.global(alvo).seenAt, 2000)
			expect.equal(ctx.data.global(alvo).lastPlace, "geral-1")
		end)

		t.test("/announce: nesta cidade, em outra (-c) e em todas (-g, com permissão)", function()
			local _, ctx, world, staff, alvo, _, _, run = setup()
			expect.equal(run("announce", { message = "Evento na praça" })[1].key, "staff.announce.done")
			expect.equal(#firedTo(ctx, "Announce", alvo), 1)
			expect.equal(#world.published, 0)

			run("announce", { message = "Oi geral 2" }, { city = "geral-2" })
			expect.equal(#firedTo(ctx, "Announce", alvo), 1)
			expect.equal(world.published[1].to, "geral-2")

			expect.equal(run("announce", { message = "-g Reinício" })[1].key, "staff.err.announceGlobal")
			ctx.perms.grant(staff, "staff.announce.global")
			expect.equal(run("announce", { message = "-g Reinício" })[1].key, "staff.announce.everywhere")
			expect.equal(world.published[2].to, "*")
			expect.equal(world.published[2].text, "Reinício")
			expect.equal(#firedTo(ctx, "Announce", alvo), 2)
		end)

		t.test("/sc chega só para a staff, aqui e nas outras cidades", function()
			local Staff, ctx, world, staff, alvo, _, _, run = setup()
			ctx.perms.grant(staff, "staff.sc")
			run("sc", { message = "alguém viu o hacker?" })
			expect.equal(#firedTo(ctx, "Chat", staff), 1)
			expect.equal(#firedTo(ctx, "Chat", alvo), 0)
			expect.equal(world.published[1].kind, "sc")
			expect.equal(world.published[1].from, "geral-1")
			Staff.receive({ kind = "sc", to = "*", text = "vi sim", by = "Adm", from = "geral-2", server = "la" })
			local lines = firedTo(ctx, "Chat", staff)
			expect.equal(#lines, 2)
			expect.contains(lines[2][3], "geral-2")
		end)

		t.test("filtro de texto fora: nada é mandado", function()
			local _, _, world, _, _, _, _, run = setup()
			world.filterFails = true
			expect.equal(run("broadcast", { message = "oi" })[1].key, "staff.err.filter")
			expect.equal(#world.published, 0)
		end)

		t.test("/spectate segue o jogador; quando ele sai, a câmera volta", function()
			local Staff, ctx, world, staff, alvo, _, arg, run = setup()
			expect.equal(run("spectate", { target = arg(alvo) })[1].key, "staff.spectate.started")
			expect.equal(world.focus[staff], world.roots[alvo])
			expect.equal(firedTo(ctx, "Spectate", staff)[1][3], 20)
			Staff.forget(alvo)
			expect.equal(world.focus[staff], false)
			expect.equal(firedTo(ctx, "Spectate", staff)[2][3], 0)
		end)
	end)
end
