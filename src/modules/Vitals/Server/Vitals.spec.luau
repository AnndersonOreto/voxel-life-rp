--!strict
-- Testes do Vitals: as regras de fome e sede, a regeneração, o tempo fora do jogo, morrer,
-- os itens e os comandos da staff.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Rules = require(ReplicatedStorage.Modules.Vitals.Rules)
	local Stamina = require(ReplicatedStorage.Modules.Vitals.Stamina)
	local manifest = require(ReplicatedStorage.Modules.Vitals)

	t.describe("contas", function()
		t.test("fome tira o bônus e segura a regeneração na metade", function()
			expect.deepEqual({ Rules.limits(0, false, 50) }, { 100, 100 })
			expect.deepEqual({ Rules.limits(0, true, 50) }, { 100, 50 })
			expect.deepEqual({ Rules.limits(100, false, 50) }, { 200, 200 })
			expect.deepEqual({ Rules.limits(100, true, 50) }, { 100, 50 })
			expect.deepEqual({ Rules.limits(500, false, 50) }, { 200, 200 })
		end)

		t.test("a fome vai de 100 a 0 no tempo certo e não passa disso", function()
			expect.near(Rules.decay(100, 1800, 60), 50, 0.001)
			expect.near(Rules.decay(100, 1200, 40), 50, 0.001)
			expect.equal(Rules.decay(10, 99999, 60), 0)
			expect.equal(Rules.decay(10, -50, 60), 10)
		end)

		t.test("regenera um ponto por vez, guarda a sobra e para no limite", function()
			expect.deepEqual({ Rules.regen(40, 50, 0, 1, 2) }, { 40, 1 })
			expect.deepEqual({ Rules.regen(40, 50, 1, 1, 2) }, { 41, 0 })
			expect.deepEqual({ Rules.regen(49.5, 50, 0, 60, 2) }, { 50, 0 })
			expect.deepEqual({ Rules.regen(70, 50, 1, 60, 2) }, { 70, 0 })
		end)

		t.test("stamina: gasta até zero, recupera até o teto e não tira de quem está acima dele", function()
			expect.equal(Stamina.compute(100, -5, 100, 8), 60)
			expect.equal(Stamina.compute(10, -5, 100, 60), 0)
			expect.equal(Stamina.compute(0, 10, 100, 10), 100)
			expect.equal(Stamina.compute(0, 10, 50, 60), 50)
			expect.equal(Stamina.compute(70, 10, 50, 60), 70)
			expect.equal(Stamina.compute(70, 10, 100, -1), 70)
		end)

		t.test("risco da barra", function()
			expect.equal(Rules.mark(100, false, 50), nil)
			expect.equal(Rules.mark(100, true, 50), 50)
			expect.equal(Rules.mark(200, false, 50), 100)
		end)
	end)

	-- Um Vitals com personagem falso. O Inventory falso guarda o que cada item faz.
	local function setup()
		local Vitals = Helpers.requireFresh(script.Parent)
		local player = Helpers.fakePlayer({ UserId = 7, Name = "Ana" })
		local attributes: { [string]: any } = {}
		local root = {
			GetAttribute = function(_: any, name: string): any
				return attributes[name]
			end,
			SetAttribute = function(_: any, name: string, value: any)
				attributes[name] = value
			end,
		}
		local world = {
			root = root :: any,
			attributes = attributes,
			now = 100,
			date = 50000,
			life = 100 :: number?,
			max = 100 :: number?,
			shown = {} :: { [string]: any },
			uses = {} :: { [string]: any },
			options = {} :: { [string]: any },
			about = {} :: { [string]: number },
		}
		local ctx: any = Helpers.makeContext(manifest, {
			getModule = function(): any
				return {
					onUse = function(id: string, use: any, options: any)
						world.uses[id] = use
						world.options[id] = options
					end,
					about = function(id: string, args: any)
						world.about[id] = args.value
					end,
				}
			end,
		})
		Vitals.services = {
			now = function()
				return world.now
			end,
			time = function()
				return world.now
			end,
			root = function()
				return world.root
			end,
			date = function()
				return world.date
			end,
			find = function(userId: number)
				return if ctx.data.online[userId] then player else nil
			end,
			life = function()
				return world.life, world.max
			end,
			setLife = function(_: any, value: number, max: number)
				world.life, world.max = value, max
			end,
			publish = function(_: any, name: string, value: any)
				world.shown[name] = value
			end,
		}
		ctx.data.online[player.UserId] = player
		Vitals.init(ctx)
		Vitals.spawned(player)
		local section = ctx.data.player(player)
		-- Passa o tempo de um em um segundo, com a fome e a sede paradas.
		local function wait(seconds: number)
			for _ = 1, seconds do
				local food, drink = section.food, section.drink
				world.now += 1
				world.date += 1
				Vitals.tick(player, 1)
				section.food, section.drink = food, drink
			end
		end
		local function hurt(amount: number)
			world.life -= amount
			Vitals.lifeChanged(player, world.life)
		end
		return Vitals, player, ctx, world, section, wait, hurt
	end

	t.describe("jogador", function()
		t.test("com fome: 70 não regenera, 40 volta até 50", function()
			local _, _, _, world, section, wait, hurt = setup()
			section.food = 10
			wait(60)
			expect.equal(world.life, 100) -- a vida que ele tinha fica
			hurt(30)
			wait(60)
			expect.equal(world.life, 70)
			hurt(30)
			wait(60)
			expect.equal(world.life, 50)
		end)

		t.test("com a Academia: fome tira o bônus, comer devolve e volta até 200", function()
			local Vitals, player, _, world, section, wait = setup()
			Vitals.setBonus(player, "vida", 100)
			expect.deepEqual({ world.life, world.max }, { 100, 200 })
			wait(200)
			expect.equal(world.life, 200)
			section.food = 10
			wait(60)
			expect.deepEqual({ world.life, world.max }, { 100, 100 })
			Vitals.feed(player, 40, 0)
			expect.deepEqual({ world.life, world.max }, { 100, 200 })
			wait(200)
			expect.equal(world.life, 200)
		end)

		t.test("descanso do treino: conta no relógio e só corta pela metade uma vez", function()
			local Vitals, player, _, world, section = setup()
			expect.deepEqual({ Vitals.rest(player, "vida") }, { 0, false })
			expect.falsy(Vitals.halveRest(player)) -- sem descanso, nada a cortar
			Vitals.startRest(player, "vida", 600)
			expect.equal(world.shown[Rules.REST.vida], world.date + 600)
			expect.truthy(Vitals.halveRest(player))
			expect.deepEqual({ Vitals.rest(player, "vida") }, { 300, true })
			expect.equal(world.shown[Rules.REST_CUT.vida], true)
			expect.falsy(Vitals.halveRest(player))
			expect.equal((Vitals.rest(player, "vida")), 300)
			world.date += 300 -- também passa fora do jogo
			Vitals.tick(player, 1)
			expect.deepEqual({ Vitals.rest(player, "vida") }, { 0, false })
			expect.equal(world.shown[Rules.REST.vida], 0)
			-- Outro treino, outro descanso: o corte vale de novo, sobre o que falta.
			Vitals.startRest(player, "vida", 600)
			expect.equal(section.lifeRestCut, false)
			world.date += 200
			expect.truthy(Vitals.halveRest(player))
			expect.equal((Vitals.rest(player, "vida")), 200)
		end)

		t.test("força e stamina descansam separadas; o Energético corta as que ainda não cortou", function()
			local Vitals, player, _, world = setup()
			Vitals.startRest(player, "vida", 600)
			expect.deepEqual({ Vitals.rest(player, "stamina") }, { 0, false })
			expect.truthy(Vitals.halveRest(player))
			Vitals.startRest(player, "stamina", 400)
			expect.truthy(Vitals.halveRest(player))
			expect.deepEqual({ Vitals.rest(player, "vida") }, { 300, true })
			expect.deepEqual({ Vitals.rest(player, "stamina") }, { 200, true })
			expect.falsy(Vitals.halveRest(player))
			expect.equal(world.shown[Rules.REST.stamina], world.date + 200)
		end)

		t.test("a sede faz o mesmo com a stamina, e a fome não mexe nela", function()
			local Vitals, player, _, world, section, wait = setup()
			section.food = 0
			expect.truthy(Vitals.spendStamina(player, 100))
			expect.falsy(Vitals.spendStamina(player, 1))
			wait(5)
			expect.near(section.stamina, 50, 0.001)
			wait(5)
			expect.equal(section.stamina, 100) -- cheia em 10 segundos
			section.drink = 10
			wait(1)
			Vitals.spendStamina(player, 30)
			wait(60)
			expect.equal(section.stamina, 70)
			Vitals.spendStamina(player, 60)
			wait(300)
			expect.equal(section.stamina, 50)
			Vitals.setBonus(player, "stamina", 60)
			expect.equal(world.attributes.StaminaMax, 100)
			Vitals.feed(player, 0, 40)
			expect.equal(world.attributes.StaminaMax, 160)
			wait(300)
			expect.equal(section.stamina, 160)
		end)

		t.test("quem está correndo continua gastando quando os limites ou o valor mudam", function()
			local Vitals, player, _, world, section, wait = setup()
			Stamina.set(world.root, world.now, 100, -5)
			wait(4)
			expect.equal(section.stamina, 80)
			section.drink = 10
			wait(1)
			expect.equal(world.attributes.StaminaTeto, 50)
			expect.equal(section.stamina, 75)
			Vitals.spendStamina(player, 15)
			wait(2)
			expect.equal(section.stamina, 50)
			-- Personagem novo, sem os atributos, recebe a stamina que ele tinha.
			table.clear(world.attributes)
			Vitals.left(player)
			Vitals.tick(player, 1)
			expect.equal(world.attributes.Stamina, nil)
			Vitals.spawned(player)
			expect.equal(world.attributes.Stamina, 50)
		end)

		t.test("levar dano pausa a regeneração; depois é 1 ponto a cada 2 segundos", function()
			local _, _, _, world, _, wait, hurt = setup()
			hurt(50)
			wait(9)
			expect.equal(world.life, 50)
			wait(11)
			expect.near(world.life, 55, 1)
			-- A própria regeneração não conta como dano.
			wait(200)
			expect.equal(world.life, 100)
		end)

		t.test("fome e sede caem com o tempo, e o aviso vem uma vez só", function()
			local Vitals, player, ctx, world, section = setup()
			section.food, section.drink = 20.01, 60
			Vitals.tick(player, 1)
			expect.equal(world.shown.Fome, 19)
			expect.equal(#ctx.hud.labels, 1)
			expect.equal(ctx.hud.labels[1][3], "vitals.hungry")
			Vitals.tick(player, 1)
			expect.equal(#ctx.hud.labels, 1)
			section.drink = 5
			Vitals.tick(player, 1)
			expect.equal(ctx.hud.labels[2][3], "vitals.both")
			Vitals.feed(player, 100, 100)
			expect.equal(#ctx.hud.cleared, 1)
			-- Zerada não machuca.
			section.food, section.drink = 0, 0
			Vitals.tick(player, 600)
			expect.equal(world.life, 100)
		end)

		t.test("fora do jogo a fome e a sede não caem", function()
			local Vitals, player, ctx, world, section = setup()
			section.food, section.drink = 80, 30
			world.date += 30 * 86400
			ctx.data.ready:Fire(player)
			expect.deepEqual({ section.food, section.drink }, { 80, 30 })
			Vitals.tick(player, 60)
			expect.near(section.food, 80 - 100 / 60, 0.001)
		end)

		t.test("os dados antigos perdem a conta do tempo fora do jogo e o descanso único", function()
			local migrate = (manifest :: any).DataSchema.migrations[2]
			local section = migrate({ food = 40, seenAt = 5, restUntil = 9, restCut = true }, "player")
			expect.deepEqual(section, { food = 40 })
		end)

		t.test("sair e voltar não cura; morrer volta com tudo cheio", function()
			local Vitals, player, _, world, section, _, hurt = setup()
			hurt(70)
			Vitals.left(player)
			world.life, world.max = 100, 100 -- personagem novo do Roblox
			Vitals.lifeChanged(player, 100) -- ainda não é a vida dele
			Vitals.spawned(player)
			expect.equal(world.life, 30)
			section.food, section.drink, section.stamina, section.lifeBonus = 5, 5, 0, 40
			hurt(30)
			expect.equal(section.life, 0)
			Vitals.left(player)
			world.life, world.max = 100, 100
			Vitals.spawned(player)
			expect.deepEqual({ world.life, world.max }, { 140, 140 })
			expect.deepEqual({ section.food, section.drink, section.stamina }, { 100, 100, 100 })
		end)
	end)

	t.describe("itens", function()
		t.test("comida e bebida matam a fome e a sede e não passam de 100", function()
			local _, player, _, world, section = setup()
			section.food, section.drink = 10, 10
			expect.truthy(world.uses.biscoito(player))
			expect.truthy(world.uses.refrigerante(player))
			expect.deepEqual({ section.food, section.drink }, { 30, 50 })
			expect.truthy(world.uses.pao(player))
			expect.deepEqual({ section.food, section.drink }, { 70, 50 })
			expect.truthy(world.uses.refeicao(player))
			expect.truthy(world.uses.agua(player))
			expect.deepEqual({ section.food, section.drink }, { 100, 100 })
			expect.equal(world.options.lanche.how, "comer")
			expect.equal(world.options.suco.how, "beber")
			local ok, reason = world.options.lanche.check(player)
			expect.falsy(ok)
			expect.equal(reason, "vitals.full.food")
			section.drink = 50
			expect.truthy((world.options.agua.check(player)))
		end)

		t.test("a descrição de cada item diz quanto ele recupera e segue a config", function()
			local _, _, ctx, world = setup()
			expect.deepEqual(world.about, {
				agua = 60,
				refrigerante = 40,
				suco = 70,
				biscoito = 20,
				pao = 40,
				lanche = 18,
				refeicao = 100,
				bandagem = 25,
				kit_medico = 100,
			})
			ctx.config.waterDrink = 55
			ctx.configChanged:Fire({ "waterDrink" })
			expect.equal(world.about.agua, 55)
		end)

		t.test("bandagem e kit curam acima da metade mesmo com fome", function()
			local _, player, _, world, section, _, hurt = setup()
			section.food = 0
			hurt(60)
			expect.truthy(world.uses.bandagem(player))
			expect.equal(world.life, 65)
			expect.truthy(world.uses.kit_medico(player))
			expect.equal(world.life, 100)
			local spent, reason = world.uses.bandagem(player)
			expect.falsy(spent)
			expect.equal(reason, "vitals.full.life")
			world.life = 0
			expect.falsy((world.uses.kit_medico(player))) -- não ressuscita
		end)
	end)

	t.describe("staff", function()
		local target = { userId = 7, name = "Ana" }

		t.test("/vitals set muda cada um, dentro dos limites", function()
			local Vitals, player, ctx, world, section = setup()
			local function set(kind: string, value: number): any
				return ctx.commands.run(player, "vitals set", { target = target, kind = kind, value = value })[1]
			end
			expect.equal(set("fome", 10).key, "vitals.set")
			expect.equal(section.food, 10)
			set("vida", 150)
			expect.equal(world.life, 100)
			set("vida", 0)
			expect.equal(world.life, 1)
			set("sede", 200)
			expect.equal(section.drink, 100)
			set("stamina", 15)
			expect.equal(section.stamina, 15)
			Vitals.setBonus(player, "vida", 60)
			set("fome", 100)
			set("vida", 200)
			expect.deepEqual({ world.life, world.max }, { 160, 160 })
		end)

		t.test("/vitals rest muda só o descanso pedido", function()
			local Vitals, player, ctx = setup()
			local function rest(kind: string, minutes: number): any
				return ctx.commands.run(player, "vitals rest", { target = target, kind = kind, minutes = minutes })[1]
			end
			expect.equal(rest("forca", 10).key, "vitals.rest")
			rest("stamina", 5)
			expect.equal((Vitals.rest(player, "vida")), 600)
			expect.equal((Vitals.rest(player, "stamina")), 300)
			rest("forca", 0)
			expect.equal((Vitals.rest(player, "vida")), 0)
			expect.equal((Vitals.rest(player, "stamina")), 300)
		end)

		t.test("/vitals mostra os próprios números e /vitals check os de outro", function()
			local _, player, ctx, _, section = setup()
			section.food = 41.9
			local mine = ctx.commands.run(player, "vitals", {})[1]
			expect.equal(mine.key, "vitals.mine")
			expect.equal(mine.args.food, 41)
			local other = ctx.commands.run(player, "vitals check", { target = target })[1]
			expect.equal(other.key, "vitals.of")
			expect.equal(other.args.name, "Ana")
			local gone = ctx.commands.run(player, "vitals check", { target = { userId = 9, name = "Beto" } })[1]
			expect.equal(gone.key, "vitals.err.notHere")
		end)
	end)
end
