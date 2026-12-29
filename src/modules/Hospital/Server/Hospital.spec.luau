--!strict
-- Testes do Hospital (VOX-51): o tempo na maca, a conta, o caminho de quem morre, as macas, os planos e
-- os comandos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Rules = require(ReplicatedStorage.Modules.Hospital.Rules)
	local manifest = require(ReplicatedStorage.Modules.Hospital) :: any

	t.describe("regras", function()
		t.test("os descontos somam, com o mínimo de 10 segundos", function()
			local function seconds(...: number): number
				local cuts = {}
				for _, cut in { ... } do
					table.insert(cuts, { id = "x", seconds = cut })
				end
				return Rules.seconds(120, 10, cuts)
			end
			expect.equal(seconds(), 120)
			expect.equal(seconds(30), 90)
			expect.equal(seconds(60), 60)
			expect.equal(seconds(60, 40), 20)
			expect.equal(seconds(60, 40, 30), 10)
			expect.equal(Rules.seconds(5, 10, {}), 5)
		end)

		t.test("a conta sai do banco, depois da carteira, e nunca deixa dívida", function()
			expect.deepEqual({ Rules.bill(300, 1000, 50) }, { 300, 0 })
			expect.deepEqual({ Rules.bill(300, 200, 50) }, { 200, 50 })
			expect.deepEqual({ Rules.bill(300, 200, 500) }, { 200, 100 })
			expect.deepEqual({ Rules.bill(300, 0, 0) }, { 0, 0 })
		end)

		t.test("um plano por vez, e o Max por cima do Padrão", function()
			expect.equal(Rules.refusal("", "padrao"), nil)
			expect.equal(Rules.refusal("", "max"), nil)
			expect.equal(Rules.refusal("padrao", "max"), nil)
			expect.equal(Rules.refusal("padrao", "padrao"), "hospital.err.same")
			expect.equal(Rules.refusal("max", "max"), "hospital.err.same")
			expect.equal(Rules.refusal("max", "padrao"), "hospital.err.hasMax")
		end)

		t.test("deitado de barriga para cima, com a cabeça no travesseiro", function()
			for turn = 0, 3 do
				local point = CFrame.new(10, 20, 30) * CFrame.Angles(0, turn * math.pi / 2 + 0.1, 0)
				local body = Rules.lying(point)
				expect.near((body.UpVector + point.LookVector).Magnitude, 0, 0.001)
				expect.near(body.LookVector.Y, 1, 0.001)
			end
		end)
	end)

	local function setup()
		local Hospital = Helpers.requireFresh(script.Parent)
		local world = {
			now = 1000,
			money = { wallet = 500, bank = 2000 } :: { [string]: number },
			cash = 150,
			frozen = false,
			vip = false,
			job = "desempregado",
			jail = 0,
			lostItems = {} :: { any },
			puts = {} :: { any },
			respawns = {} :: { any },
			dead = {} :: { [any]: boolean },
			revive = nil :: any,
			desk = Vector3.new(0, 0, 0),
			where = Vector3.new(3, 0, 0),
			deferred = 0,
		}
		local function defer()
			world.deferred += 1
		end
		local modules: any = {
			Eco = {
				deferDeath = defer,
				get = function()
					return { bank = world.money.bank, wallet = world.money.wallet }
				end,
				frozen = function()
					return world.frozen
				end,
				take = function(_: any, account: string, amount: number)
					world.money[account] -= amount
					return true
				end,
				died = function()
					local loss = world.money.wallet // 2
					world.money.wallet -= loss
					return loss
				end,
			},
			Inventory = {
				deferDeath = defer,
				died = function(_: any, position: any)
					table.insert(world.lostItems, position or false)
				end,
			},
			Cash = {
				spend = function(_: any, amount: number)
					if world.cash < amount then
						return false, "cash.err.poor", { missing = amount - world.cash }
					end
					world.cash -= amount
					return true
				end,
			},
			Vip = {
				is = function()
					return world.vip
				end,
			},
			Jobs = {
				get = function()
					return world.job
				end,
			},
			Punish = {
				jailLeft = function()
					return world.jail
				end,
			},
			Staff = {
				onRevive = function(fn: any)
					world.revive = fn
				end,
			},
		}
		local function point(id: string, x: number): any
			return { id = id, part = { CFrame = CFrame.new(x, 10, 0), Position = Vector3.new(x, 10, 0) } }
		end
		local points: any = {
			maca = { point("m1", 100), point("m2", 110) },
			leito = { point("l1", 200) },
			balcao = { { id = "b", part = { Position = world.desk } } },
		}
		local ctx: any = Helpers.makeContext(manifest, {
			getModule = function(name: string)
				return modules[name]
			end,
			markers = {
				get = function(kind: string)
					return points[kind]
				end,
			},
		})
		local services = Hospital.services
		services.now = function()
			return world.now
		end
		services.find = function(userId: number)
			return ctx.data.online[userId]
		end
		services.position = function(player: any)
			return if world.dead[player] then nil else world.where
		end
		services.respawn = function(player: any, at: any)
			world.dead[player] = nil
			table.insert(world.respawns, at or false)
			Hospital.spawned(player)
		end
		services.put = function(_: any, at: CFrame, lying: boolean)
			table.insert(world.puts, { at = at, lying = lying })
			return true
		end
		services.floor = function()
			return 7
		end
		Hospital.init(ctx)
		local function join(id: number): any
			local player = Helpers.fakePlayer({ UserId = id, Name = `J{id}` })
			ctx.data.online[id] = player
			return player
		end
		local function kill(player: any)
			world.dead[player] = true
			Hospital.died(player, Vector3.new(1, 2, 3))
		end
		-- Passa os 5 segundos caído.
		local function toBed(player: any)
			kill(player)
			world.now += 5
			Hospital.step(player)
		end
		return Hospital, ctx, world, join, kill, toBed
	end

	t.describe("desmaio", function()
		t.test("caído por 5 segundos sem perder nada; depois a maca, a conta e as perdas", function()
			local Hospital, ctx, world, join, kill = setup()
			local ana = join(1)
			expect.equal(world.deferred, 2)
			kill(ana)
			expect.equal(Hospital.phase(ana), "down")
			world.now += 4.9
			Hospital.step(ana)
			expect.equal(Hospital.phase(ana), "down")
			expect.deepEqual(world.money, { wallet = 500, bank = 2000 })
			world.now += 0.1
			Hospital.step(ana)
			expect.equal(Hospital.phase(ana), "bed")
			expect.deepEqual(world.money, { wallet = 250, bank = 1700 })
			expect.deepEqual(world.lostItems, { Vector3.new(1, 2, 3) })
			local section = ctx.data.player(ana)
			expect.deepEqual(section.report, { total = 120, cuts = {}, seconds = 120, bill = 300, lost = 250 })
			expect.equal(world.puts[1].lying, true)
			expect.equal(world.puts[1].at.Position.X, 100)
			world.now += 119
			Hospital.step(ana)
			expect.equal(Hospital.phase(ana), "bed")
			world.now += 1
			Hospital.step(ana)
			expect.equal(Hospital.phase(ana), "")
			expect.equal(world.puts[2].lying, false)
			expect.near(world.puts[2].at.Y, 10, 0.001)
		end)

		t.test("o plano zera a conta, gasta 1 uso e acaba no último", function()
			local Hospital, ctx, world, join, _, toBed = setup()
			local ana = join(1)
			local section = ctx.data.player(ana)
			section.plan, section.uses = "max", 2
			world.vip = true
			toBed(ana)
			expect.equal(world.money.bank, 2000)
			expect.equal(section.report.seconds, 20)
			expect.equal(section.report.uses, 1)
			expect.equal(section.report.most, 5)
			expect.equal(section.till, world.now + 20)
			Hospital.wake(ana)
			world.job = "medico"
			toBed(ana)
			expect.equal(section.report.seconds, 10)
			expect.equal(section.plan, "")
			Hospital.wake(ana)
			toBed(ana)
			expect.equal(section.report.bill, 300)
			expect.equal(section.report.uses, nil)
			expect.equal(section.report.seconds, 50)
		end)

		t.test("reanimado enquanto caído: volta no lugar, sem conta nem perda", function()
			local Hospital, _, world, join, kill = setup()
			local ana = join(1)
			expect.falsy(Hospital.rescue(ana))
			kill(ana)
			expect.truthy(world.revive(ana))
			expect.equal(Hospital.phase(ana), "")
			expect.deepEqual(world.money, { wallet = 500, bank = 2000 })
			expect.equal(#world.lostItems, 0)
			expect.equal(world.respawns[1].Position, Vector3.new(1, 5, 3))
			expect.falsy(world.revive(ana))
		end)

		t.test("/revive na maca acorda na hora", function()
			local Hospital, _, world, join, _, toBed = setup()
			local ana = join(1)
			toBed(ana)
			expect.truthy(world.revive(ana))
			expect.equal(Hospital.phase(ana), "")
		end)

		t.test("/hospital: quem está na maca, tirar dela e mudar o tempo", function()
			local Hospital, ctx, world, join, _, toBed = setup()
			local ana = join(1)
			Hospital.services.players = function()
				return { ana }
			end
			local target = { userId = 1, name = "J1" }
			local function run(path: string, args: any): any
				return ctx.commands.run(ana, path, args)[1]
			end
			expect.equal(run("hospital", {}).key, "hospital.bed.none")
			expect.equal(run("hospital release", { target = target }).key, "hospital.err.notInBed")
			expect.equal(run("hospital time", { target = target, seconds = 30 }).key, "hospital.err.notInBed")
			local away = { userId = 9, name = "Longe" }
			expect.equal(run("hospital release", { target = away }).key, "hospital.err.notHere")
			toBed(ana)
			expect.equal(run("hospital", {}).args.time, "2:00")
			expect.equal(run("hospital time", { target = target, seconds = 30 }).args.time, "2:30")
			expect.equal(ctx.data.player(ana).till, world.now + 150)
			expect.equal(run("hospital time", { target = target, seconds = -60 }).args.time, "1:30")
			expect.equal(run("hospital time", { target = target, seconds = 1800 }).args.time, "30:00")
			expect.equal(run("hospital time", { target = target, seconds = -1800 }).key, "hospital.bed.released")
			expect.equal(Hospital.phase(ana), "")
			toBed(ana)
			expect.equal(run("hospital release", { target = target }).key, "hospital.bed.released")
			expect.equal(Hospital.phase(ana), "")
			expect.equal(ctx.hud.labels[1][5].sound, "sininho")
		end)

		t.test("sair do jogo não escapa: quem estava caído paga ao voltar, e a maca continua", function()
			local Hospital, ctx, world, join, kill, toBed = setup()
			local ana, bia = join(1), join(2)
			kill(ana)
			Hospital.left(ana)
			world.dead[ana] = nil
			ctx.data.ready:Fire(ana)
			expect.equal(Hospital.phase(ana), "bed")
			expect.equal(world.money.bank, 1700)
			toBed(bia)
			local till = ctx.data.player(bia).till
			Hospital.left(bia)
			world.now += 60
			ctx.data.ready:Fire(bia)
			expect.equal(ctx.data.player(bia).till, till)
			expect.equal(world.money.bank, 1400)
		end)

		t.test("morrer na maca volta para ela, sem outra conta", function()
			local Hospital, _, world, join, kill, toBed = setup()
			local ana = join(1)
			toBed(ana)
			kill(ana)
			expect.equal(Hospital.phase(ana), "bed")
			expect.equal(world.money.bank, 1700)
			expect.equal(world.puts[2].at, world.puts[1].at)
		end)

		t.test("cada um numa maca; com elas cheias, os leitos, e depois divide", function()
			local _, _, world, join, _, toBed = setup()
			local spots = {}
			for id = 1, 4 do
				toBed(join(id))
				table.insert(spots, world.puts[id].at.Position.X)
			end
			expect.deepEqual(spots, { 100, 110, 200, 100 })
		end)

		t.test("preso volta para a cela, sem Hospital", function()
			local Hospital, _, world, join, kill = setup()
			local ana = join(1)
			world.jail = 60
			kill(ana)
			expect.equal(Hospital.phase(ana), "")
			Hospital.step(ana)
			expect.equal(#world.respawns, 0)
			world.now += 5
			Hospital.step(ana)
			expect.equal(#world.respawns, 1)
			expect.equal(world.money.bank, 2000)
		end)

		t.test("com os dados carregando, nada quebra", function()
			local Hospital, ctx, _, join, kill = setup()
			local ana = join(1)
			ctx.data.unready(ana)
			kill(ana)
			Hospital.step(ana)
			Hospital.spawned(ana)
			expect.equal(Hospital.phase(ana), "")
			expect.falsy(Hospital.wake(ana))
		end)
	end)

	t.describe("planos", function()
		t.test("o Padrão sai do banco, e o Max sai do Cash", function()
			local Hospital, ctx, world, join = setup()
			local ana = join(1)
			local section = ctx.data.player(ana)
			local function buy(id: string, price: number): string
				return (select(2, Hospital.buy(ana, id, price)))
			end
			expect.equal(buy("ouro", 1), "hospital.err.price")
			expect.equal(buy("padrao", 1), "hospital.err.price")
			world.where = Vector3.new(50, 0, 0)
			expect.equal(buy("padrao", 900), "hospital.err.desk")
			world.where = Vector3.zero
			world.frozen = true
			expect.equal(buy("padrao", 900), "hospital.err.frozen")
			world.frozen = false
			world.money.bank = 899
			expect.equal(buy("padrao", 900), "hospital.err.poor")
			world.money.bank = 1000
			expect.equal(buy("padrao", 900), "hospital.bought")
			expect.deepEqual(world.money, { wallet = 500, bank = 100 })
			expect.equal(section.uses, 3)
			expect.equal(buy("padrao", 900), "hospital.err.same")
			world.cash = 99
			expect.equal(buy("max", 100), "cash.err.poor")
			expect.equal(section.plan, "padrao")
			world.cash = 100
			expect.equal(buy("max", 100), "hospital.bought")
			expect.equal(section.plan, "max")
			expect.equal(section.uses, 5)
			expect.equal(world.cash, 0)
			expect.equal(buy("padrao", 900), "hospital.err.hasMax")
		end)

		t.test("comandos: ver, dar e tirar", function()
			local _, ctx, _, join = setup()
			local ana = join(1)
			local target = { userId = 1, name = "J1" }
			local function key(path: string, args: any): string
				return ctx.commands.run(ana, path, args)[1].key
			end
			expect.equal(key("healthplan", {}), "hospital.mine.none")
			expect.equal(key("healthplan give", { target = target, plan = "max" }), "hospital.given")
			expect.equal(ctx.data.player(ana).uses, 5)
			expect.equal(key("healthplan", {}), "hospital.mine")
			expect.equal(key("healthplan check", { target = target }), "hospital.of")
			expect.equal(key("healthplan remove", { target = target }), "hospital.removed")
			expect.equal(ctx.data.player(ana).plan, "")
			local away = { userId = 9, name = "Longe" }
			expect.equal(key("healthplan check", { target = away }), "hospital.err.notHere")
			expect.equal(key("healthplan give", { target = away, plan = "padrao" }), "hospital.later")
		end)
	end)
end
