--!strict
-- Testes do Gym (VOX-50): níveis e perda, os dois treinos, o corpo no aparelho, a mensalidade, quem
-- pode usar cada aparelho e os comandos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Body = require(ReplicatedStorage.Modules.Gym.Body)
	local Equipment = require(script.Parent.Equipment)
	local Machines = require(ReplicatedStorage.Modules.Gym.Machines)
	local Rules = require(ReplicatedStorage.Modules.Gym.Rules)
	local manifest = require(ReplicatedStorage.Modules.Gym) :: any
	local DAY = 86400
	local STEP = 1 / 60

	-- Aperta a tecla `rate` vezes por segundo até acabar. Devolve o estado e quanto durou.
	local function train(machine: string, rate: number, untilBar: number?): (any, number)
		Rules.tune(manifest.Config)
		local state = Rules.begin(machine, 100)
		local now, nextTap = state.start, state.start
		while state.ended == nil and now < state.start + 200 do
			now += STEP
			local tap = rate > 0 and now >= nextTap and (untilBar == nil or Rules.bar(state, now) < untilBar)
			if tap then
				nextTap = now + 1 / rate
			end
			Rules.step(state, tap, now)
			Rules.step(state, false, now)
		end
		return state, now - state.start
	end

	t.describe("níveis", function()
		t.test("3 treinos sobem 1 nível, até 5 de 5 com 15", function()
			local level = 0
			local seen = {}
			for trainings = 1, 15 do
				level = Rules.level(trainings, level)
				table.insert(seen, level)
			end
			expect.deepEqual(seen, { 0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 5 })
		end)

		t.test("só perde o nível depois de perder 3 treinos", function()
			local level = 5
			local seen = {}
			for trainings = 14, 0, -1 do
				level = Rules.level(trainings, level)
				table.insert(seen, level)
			end
			expect.deepEqual(seen, { 5, 5, 4, 4, 4, 3, 3, 3, 2, 2, 2, 1, 1, 1, 0 })
			expect.deepEqual({ Rules.progress(13, 5) }, { 0, 2 })
			expect.deepEqual({ Rules.progress(7, 2) }, { 1, 0 })
		end)
	end)

	t.describe("força", function()
		t.test("apertando rápido, completa 5 repetições", function()
			local state, took = train("supino", 7)
			expect.equal(state.ended, "ok")
			expect.equal(state.reps, 5)
			expect.truthy(took > 8 and took < 25)
		end)

		t.test("devagar demais, falha em 10 segundos", function()
			local state, took = train("terra", 1.5)
			expect.equal(state.ended, "falha")
			expect.equal(state.reps, 0)
			expect.near(took, 10, 0.1)
		end)

		t.test("cada repetição pede mais toques, e segurar a tecla não vale", function()
			local state = Rules.begin("supino", 0)
			local first = Rules.push(state)
			state.reps = 4
			expect.truthy(Rules.push(state) < first)
			state = Rules.begin("supino", 0)
			for i = 1, 300 do
				Rules.step(state, true, state.start + i * STEP)
			end
			expect.equal(state.bar, 0)
		end)

		t.test("parar de apertar faz o peso descer", function()
			local state = Rules.begin("supino", 0)
			Rules.step(state, false, state.start)
			Rules.step(state, true, state.start + 0.1)
			local high = Rules.bar(state, state.start + 0.1)
			expect.truthy(high > 0.1)
			expect.equal(Rules.bar(state, state.start + 2), 0)
		end)
	end)

	t.describe("stamina", function()
		t.test("com ritmo, completa em 25 segundos", function()
			local state, took = train("esteira", 6)
			expect.equal(state.ended, "ok")
			expect.near(took, 25, 0.1)
			expect.truthy(state.good >= Rules.goodNeeded())
		end)

		t.test("parado, falha só no fim", function()
			local state, took = train("bicicleta", 0)
			expect.equal(state.ended, "falha")
			expect.near(took, 25, 0.1)
			expect.equal(state.good, 0)
		end)

		t.test("a conta do tempo bom é a mesma de quem olha a barra a cada passo", function()
			Rules.tune(manifest.Config)
			local state = Rules.begin("esteira", 0)
			local now, watched, tapAt = state.start, 0, 0
			for i = 1, 60 * 20 do
				now += STEP
				-- ritmo que sobe e desce
				local rate = 2.5 + 2 * math.sin(i / 90)
				local tap = now >= tapAt
				if tap then
					tapAt = now + 1 / rate
				end
				Rules.step(state, tap, now)
				Rules.step(state, false, now)
				if Rules.bar(state, now) >= 0.25 then
					watched += STEP
				end
			end
			expect.truthy(watched > 2 and watched < 19)
			expect.near(Rules.good(state, now), watched, 0.5)
		end)
	end)

	t.describe("corpo", function()
		-- Refaz a ponta da mão e do pé a partir das juntas.
		local function ends(joints: any, spot: CFrame, index: number): (Vector3, Vector3)
			local side = if index == 1 then -1 else 1
			local lower = spot * CFrame.new(0, -1, 0) * joints.root
			local waist = lower * CFrame.new(0, 0.4, 0) * CFrame.Angles(joints.waist, 0, 0)
			local arm = waist * CFrame.new(side * 1.5, 1.363, 0) * CFrame.Angles(joints.shoulder[index], 0, 0)
			local hand = arm
				* CFrame.new(0, -0.7285, 0)
				* CFrame.Angles(joints.elbow[index], 0, 0)
				* CFrame.new(0, -0.95, 0)
			local leg = lower * CFrame.new(side * 0.5, 0, 0) * CFrame.Angles(joints.hip[index], 0, 0)
			local foot = leg
				* CFrame.new(0, -0.822, 0)
				* CFrame.Angles(joints.knee[index], 0, 0)
				* CFrame.new(0, -0.926, 0)
				* CFrame.Angles(joints.ankle[index], 0, 0)
				* CFrame.new(0, -0.252, 0)
			return hand.Position, foot.Position
		end

		t.test("as mãos ficam na barra e os pés no chão ou no pedal", function()
			for name, machine in Machines.LIST do
				for step = 0, 10 do
					local motion = { amount = step / 10, phase = step * 0.63 }
					local pose = machine.pose(motion)
					local joints = Body.solve(pose, machine.spot)
					for index, side in { pose.left, pose.right } do
						local hand, foot = ends(joints, machine.spot, index)
						local far = (Vector2.new(hand.Y, hand.Z) - side.hand).Magnitude
						local off = (Vector2.new(foot.Y, foot.Z) - side.foot).Magnitude
						if far > 0.12 or off > 0.12 then
							error(`{name} {step}: mão a {far}, pé a {off}`)
						end
						-- O joelho dobra para trás e o cotovelo para a frente, nunca ao contrário.
						expect.truthy(joints.knee[index] <= 0.001)
						expect.truthy(joints.elbow[index] >= -0.001)
					end
				end
			end
		end)

		t.test("cada aparelho tem as peças que se mexem, e nada flutua", function()
			for name, machine in Machines.LIST do
				local model = Equipment.build(name, "teste", CFrame.new(0, 10, 0))
				for piece, at in machine.parts(nil) do
					local found = model:FindFirstChild(piece) :: Model
					expect.truthy(found)
					expect.near((found:GetPivot().Position - at.Position - Vector3.new(0, 10, 0)).Magnitude, 0, 0.001)
				end
				local low = math.huge
				for _, part in model:GetDescendants() do
					if part:IsA("BasePart") then
						low = math.min(low, part.Position.Y - part.Size.Y / 2)
					end
				end
				expect.near(low, 10, 0.05)
				model:Destroy()
			end
		end)
	end)

	local BASE = CFrame.new(50, 0, 50)

	local function setup()
		local Gym = Helpers.requireFresh(script.Parent)
		local world = {
			now = 1000 * DAY,
			clock = 0,
			money = { wallet = 600, bank = 1000 } :: { [string]: number },
			frozen = false,
			bonus = {} :: { [string]: number },
			rests = {} :: { [string]: number },
			body = { hungry = false, thirsty = false },
			stored = nil :: any,
			fails = false,
			entries = {} :: { string },
			held = {} :: { boolean },
		}
		local eco = {
			get = function()
				return world.money
			end,
			frozen = function()
				return world.frozen
			end,
			take = function(_: any, account: string, amount: number, key: string)
				world.money[account] -= amount
				table.insert(world.entries, `{account}:{amount}:{key}`)
				return true
			end,
		}
		local vitals = {
			get = function()
				return world.body
			end,
			rest = function(_: any, kind: string)
				return world.rests[kind] or 0, false
			end,
			startRest = function(_: any, kind: string, seconds: number)
				world.rests[kind] = seconds
			end,
			setBonus = function(_: any, kind: string, value: number)
				world.bonus[kind] = value
			end,
		}
		local ctx: any = Helpers.makeContext(manifest, {
			getModule = function(name: string)
				return if name == "Eco" then eco else vitals
			end,
			markers = {
				get = function(kind: string)
					return if kind == "mensalidade" then { { part = { Position = Vector3.new(1, 2, 3) } } } else {}
				end,
			},
		})
		local folder = Instance.new("Folder")
		local services = Gym.services
		services.now = function()
			return world.now
		end
		services.time = function()
			return world.clock
		end
		services.publish = function() end
		services.floor = function()
			return 0
		end
		services.find = function()
			return nil
		end
		services.root = function(player: any)
			return player.root
		end
		services.hold = function(_: any, root: any, at: CFrame, held: boolean)
			root.CFrame = at
			table.insert(world.held, held)
		end
		services.store = {
			GetAsync = function()
				return world.stored
			end,
			UpdateAsync = function(_: any, _key: string, fn: any)
				if world.fails then
					error("fora")
				end
				world.stored = fn(world.stored)
				return world.stored
			end,
		}
		Gym.init(ctx)
		local function join(id: number): any
			local player = Helpers.fakePlayer({ UserId = id })
			player.root = Instance.new("Part")
			player.root.Parent = folder
			ctx.data.player(player).passUntil = world.now + DAY
			return player
		end
		return Gym, ctx, world, join
	end

	t.describe("aparelho", function()
		t.test("é de um jogador só, até ele sair", function()
			local Gym, ctx, _, join = setup()
			local ana, bia = join(1), join(2)
			ana.root.CFrame = CFrame.new(1, 2, 3)
			expect.equal(Gym.begin(ana, "a1", "supino", BASE), nil)
			expect.equal(ana.root:GetAttribute(Rules.NAMES.machine), "supino")
			expect.equal((Gym.begin(bia, "a1", "supino", BASE)), "gym.err.taken")
			expect.equal((Gym.begin(ana, "a2", "esteira", BASE)), "gym.err.training")
			expect.equal(ctx.interact.specs.aparelho.view({ aparelho = "supino" }, "a1").active, false)
			expect.equal(ctx.interact.specs.aparelho.view({ aparelho = "supino" }, "a2").active, true)
			Gym.stop(ana)
			expect.equal(ana.root:GetAttribute(Rules.NAMES.machine), nil)
			expect.near((ana.root.Position - Vector3.new(1, 2, 3)).Magnitude, 0, 0.001)
			expect.equal(Gym.begin(bia, "a1", "supino", BASE), nil)
		end)

		t.test("recusa sem mensalidade, cansado, com fome ou com sede", function()
			local Gym, ctx, world, join = setup()
			local player = join(1)
			world.body.hungry = true
			expect.equal((Gym.refusal(player, "a", "vida")), "gym.err.hungry")
			expect.equal((Gym.refusal(player, "a", "stamina")), nil)
			world.body = { hungry = false, thirsty = true }
			expect.equal((Gym.refusal(player, "a", "stamina")), "gym.err.thirsty")
			world.body.thirsty = false
			world.rests.vida = 90
			expect.equal((Gym.refusal(player, "a", "vida")), "gym.err.rest.vida")
			expect.equal((Gym.refusal(player, "a", "stamina")), nil)
			ctx.data.player(player).passUntil = world.now
			expect.equal((Gym.refusal(player, "a", "stamina")), "gym.err.pass")
		end)

		t.test("completo: conta, cansa só aquele tipo e devolve o jogador", function()
			local Gym, ctx, world, join = setup()
			local player = join(1)
			local section = ctx.data.player(player)
			section.vida, section.staminaIdle = 2, 50
			Gym.begin(player, "a1", "supino", BASE)
			player.root:SetAttribute(Rules.NAMES.ended, "ok")
			Gym.watch()
			expect.equal(section.vida, 3)
			expect.equal(section.vidaLevel, 1)
			expect.equal(world.bonus.vida, 20)
			expect.deepEqual(world.rests, { vida = 600 })
			expect.equal(section.staminaIdle, 50)
			expect.equal(ctx.hud.labels[1][3], "gym.done")
			expect.equal(ctx.hud.labels[1][5].sub, "gym.done.up.vida")
			expect.equal(ctx.hud.labels[1][5].sound, "concluido")
			expect.deepEqual(world.held, { true, false })
		end)

		t.test("falhou: não conta e não cansa", function()
			local Gym, ctx, world, join = setup()
			local player = join(1)
			Gym.begin(player, "a1", "esteira", BASE)
			player.root:SetAttribute(Rules.NAMES.ended, "falha")
			Gym.watch()
			expect.equal(ctx.data.player(player).stamina, 0)
			expect.deepEqual(world.rests, {})
			expect.equal(ctx.hud.labels[1][3], "gym.failed.stamina")
			expect.equal(ctx.hud.labels[1][5].sound, "erro")
		end)

		t.test("no máximo, o treino só mantém", function()
			local Gym, ctx, _, join = setup()
			local player = join(1)
			local section = ctx.data.player(player)
			section.vida, section.vidaLevel, section.vidaIdle = 15, 5, 900
			Gym.begin(player, "a1", "terra", BASE)
			player.root:SetAttribute(Rules.NAMES.ended, "ok")
			Gym.watch()
			expect.equal(section.vida, 15)
			expect.equal(section.vidaIdle, 0)
			expect.equal(ctx.hud.labels[1][5].sub, "gym.done.max")
			expect.equal(ctx.hud.labels[1][4].done, 3)
		end)

		t.test("o aviso conta os treinos do nível: 1/3, recuperado e 2/3 no máximo", function()
			for _, case in
				{
					{ trainings = 0, level = 0, sub = "gym.done.next", done = 1 },
					{ trainings = 4, level = 2, sub = "gym.done.back", done = 0 },
					{ trainings = 13, level = 5, sub = "gym.done.max", done = 2 },
				}
			do
				local Gym, ctx, _, join = setup()
				local player = join(1)
				local section = ctx.data.player(player)
				section.vida, section.vidaLevel = case.trainings, case.level
				Gym.begin(player, "a1", "terra", BASE)
				player.root:SetAttribute(Rules.NAMES.ended, "ok")
				Gym.watch()
				expect.equal(ctx.hud.labels[1][5].sub, case.sub)
				expect.equal(ctx.hud.labels[1][4].done, case.done)
			end
		end)

		t.test("cansado, sem mensalidade ou com fome: som de erro, e o tempo na cor de espera", function()
			local _, ctx, world, join = setup()
			local player = join(1)
			world.rests.vida = 542
			local marker = { id = "a1", fields = { aparelho = "terra" }, part = Instance.new("Part") }
			ctx.interact.specs.aparelho.use(player, marker)
			expect.equal(ctx.hud.labels[1][4].time, "9:02")
			expect.deepEqual(ctx.hud.labels[1][5], { seconds = 4, sound = "erro", accent = "espera" })
			world.rests.vida, world.body.hungry = 0, true
			ctx.interact.specs.aparelho.use(player, marker)
			expect.equal(ctx.hud.labels[2][3], "gym.err.hungry")
			expect.deepEqual(ctx.hud.labels[2][5], { seconds = 4, sound = "erro" })
		end)

		t.test("levado para longe pela staff, larga o aparelho e fica onde está", function()
			local Gym, _, _, join = setup()
			local player = join(1)
			Gym.begin(player, "a1", "bicicleta", BASE)
			player.root.CFrame = CFrame.new(500, 5, 0)
			Gym.watch()
			expect.near(player.root.Position.X, 500, 0.001)
			expect.equal((Gym.refusal(join(2), "a1", "stamina")), nil)
		end)
	end)

	t.describe("perda", function()
		t.test("20 minutos de jogo tiram 1 treino de cada tipo", function()
			local Gym, ctx, world, join = setup()
			local player = join(1)
			local section = ctx.data.player(player)
			section.vida, section.vidaLevel = 15, 5
			Gym.pass(player, 19 * 60)
			expect.equal(section.vida, 15)
			Gym.pass(player, 60)
			expect.equal(section.vida, 14)
			expect.equal(section.vidaLevel, 5)
			expect.equal(section.stamina, 0)
			Gym.pass(player, 1200)
			Gym.pass(player, 1200)
			expect.equal(section.vidaLevel, 4)
			expect.equal(world.bonus.vida, 80)
		end)

		t.test("/gym loss muda o tempo e guarda para todas as cidades; 0 desliga", function()
			local Gym, ctx, world, join = setup()
			local player = join(1)
			ctx.data.player(player).stamina = 6
			ctx.commands.run(player, "gym loss", { minutes = 5 })
			expect.deepEqual(world.stored, { loseMinutes = 5 })
			expect.equal(Gym.loseMinutes(), 5)
			Gym.pass(player, 300)
			expect.equal(ctx.data.player(player).stamina, 5)
			ctx.commands.run(player, "gym loss", { minutes = 0 })
			Gym.pass(player, 1e6)
			expect.equal(ctx.data.player(player).stamina, 5)
			world.fails = true
			ctx.commands.run(player, "gym loss", { minutes = 9 })
			expect.equal(Gym.loseMinutes(), 0)
		end)
	end)

	t.describe("mensalidade", function()
		t.test("só com o saldo do banco, e só de novo quando acaba", function()
			local Gym, ctx, world, join = setup()
			local player = join(1)
			local section = ctx.data.player(player)
			section.passUntil = 0
			local ok, key = Gym.subscribe(player, 500)
			expect.equal(ok, true)
			expect.equal(key, "gym.pass.paid")
			expect.equal(section.passUntil, world.now + 7 * DAY)
			expect.deepEqual(world.money, { wallet = 600, bank = 500 })
			expect.deepEqual(world.entries, { "bank:500:gym.entry.pass" })
			-- ainda no último dia não dá
			world.now += 6.9 * DAY
			expect.equal((Gym.subscribe(player, 500)), false)
			expect.equal(world.money.bank, 500)
			world.now += 0.1 * DAY
			expect.equal((Gym.subscribe(player, 500)), true)
			expect.equal(section.passUntil, world.now + 7 * DAY)
			expect.equal(world.money.bank, 0)
		end)

		t.test("recusa: dinheiro só na mão, conta congelada, preço velho e longe da recepção", function()
			local Gym, ctx, world, join = setup()
			local player = join(1)
			ctx.data.player(player).passUntil = 0
			local function problem(price: number): string
				local ok, key = Gym.subscribe(player, price)
				expect.equal(ok, false)
				return key
			end
			expect.equal(problem(400), "gym.err.price")
			world.frozen = true
			expect.equal(problem(500), "gym.err.frozen")
			world.frozen = false
			world.money.bank = 499
			expect.equal(problem(500), "gym.err.poor")
			world.money.bank = 1000
			player.root.CFrame = CFrame.new(100, 0, 0)
			expect.equal(problem(500), "gym.err.desk")
			expect.deepEqual(world.entries, {})
		end)
	end)
end
