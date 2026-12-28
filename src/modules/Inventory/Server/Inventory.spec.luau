--!strict
-- Testes do Inventory: mover, juntar e trocar, linhas travadas, itens no chão, usar, morrer,
-- o que os outros módulos chamam e os comandos da staff.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Rules = require(ReplicatedStorage.Modules.Inventory.Rules)
	local Items = require(ReplicatedStorage.Modules.Inventory.Items)
	local Ground = require(script.Parent.Ground)
	local manifest = require(ReplicatedStorage.Modules.Inventory)

	local function sixteen(id: string): number
		return if id == "arma" then 1 else 16
	end
	local function bagWith(slots: { [string]: any }, backpack: boolean?, vip: boolean?): any
		return { slots = slots, backpack = backpack == true, vip = vip == true }
	end
	-- "id:n" de cada espaço ocupado, para comparar fácil.
	local function show(slots: any): { [string]: string }
		local out = {}
		for slot, stack in slots do
			out[slot] = `{stack.id}:{stack.n}`
		end
		return out
	end

	t.describe("regras", function()
		t.test("mover ocupa o vazio, junta com o igual e troca com o diferente", function()
			local bag = bagWith({ ["1"] = { id = "agua", n = 10 }, ["2"] = { id = "agua", n = 9 } })
			expect.truthy(Rules.move(bag, 1, 12, nil, sixteen))
			expect.deepEqual(show(bag.slots), { ["2"] = "agua:9", ["12"] = "agua:10" })
			expect.truthy(Rules.move(bag, 12, 2, nil, sixteen))
			expect.deepEqual(show(bag.slots), { ["2"] = "agua:16", ["12"] = "agua:3" })
			expect.falsy(Rules.move(bag, 12, 2, nil, sixteen))
			bag.slots["5"] = { id = "arma", n = 1 }
			expect.truthy(Rules.move(bag, 5, 2, nil, sixteen))
			expect.deepEqual(show(bag.slots), { ["2"] = "arma:1", ["5"] = "agua:16", ["12"] = "agua:3" })
		end)

		t.test("metade da pilha só vai para o vazio ou para um igual", function()
			local bag = bagWith({ ["1"] = { id = "agua", n = 10 }, ["2"] = { id = "arma", n = 1 } })
			expect.falsy(Rules.move(bag, 1, 2, 5, sixteen))
			expect.truthy(Rules.move(bag, 1, 3, 5, sixteen))
			expect.deepEqual(show(bag.slots), { ["1"] = "agua:5", ["2"] = "arma:1", ["3"] = "agua:5" })
		end)

		t.test("pedido inválido não muda nada", function()
			local bag = bagWith({ ["1"] = { id = "agua", n = 10 } })
			for _, pair in { { 1, 1 }, { 1, 0 }, { 1, 37 }, { 1, 2.5 }, { 7, 2 }, { -1, 2 }, { 1, 0 / 0 } } do
				expect.falsy(Rules.move(bag, pair[1], pair[2], nil, sixteen))
			end
			expect.truthy(Rules.move(bag, 1, 2, 9999, sixteen))
			expect.deepEqual(show(bag.slots), { ["2"] = "agua:10" })
			expect.falsy((Rules.apply(bag, { kind = "outro", from = 2, to = 3, amount = 0 }, sixteen)))
		end)

		t.test("mochila e VIP travados não recebem; o que ficou no VIP só sai", function()
			local bag = bagWith({ ["1"] = { id = "agua", n = 3 }, ["28"] = { id = "arma", n = 1 } })
			expect.falsy(Rules.move(bag, 1, 19, nil, sixteen))
			expect.falsy(Rules.move(bag, 1, 28, nil, sixteen))
			expect.falsy(Rules.move(bag, 28, 1, nil, sixteen)) -- trocar poria a água no VIP
			expect.truthy(Rules.move(bag, 28, 2, nil, sixteen))
			bag.backpack = true
			expect.truthy(Rules.move(bag, 1, 19, nil, sixteen))
		end)

		t.test("guardar completa pilhas, usa os vazios e devolve o que sobra", function()
			local bag = bagWith({ ["12"] = { id = "agua", n = 15 } })
			expect.equal(Rules.add(bag, { id = "agua", n = 4 }, sixteen), 0)
			expect.deepEqual(show(bag.slots), { ["1"] = "agua:3", ["12"] = "agua:16" })
			expect.equal(Rules.room(bag, "agua", sixteen), 13 + 16 * 16)
			expect.equal(Rules.add(bag, { id = "agua", n = 1000 }, sixteen), 1000 - 13 - 256)
			expect.equal(Rules.count(bag, "agua"), 18 * 16)
			expect.equal(Rules.room(bag, "agua", sixteen), 0)
		end)

		t.test("item com estado próprio nunca junta e leva o estado junto", function()
			local bag = bagWith({})
			expect.equal(Rules.add(bag, { id = "agua", n = 1, data = { balas = 5 } }, sixteen), 0)
			expect.equal(Rules.add(bag, { id = "agua", n = 1, data = { balas = 2 } }, sixteen), 0)
			expect.falsy(Rules.move(bag, 1, 2, 1, sixteen) and bag.slots["1"] == nil)
			expect.truthy(Rules.count(bag, "agua") == 2)
			local out = Rules.remove(bag, 1)
			expect.truthy(out ~= nil and out.data ~= nil)
		end)

		t.test("shift + clique manda para a barra e de volta", function()
			local bag = bagWith({ ["3"] = { id = "agua", n = 5 }, ["10"] = { id = "agua", n = 14 } })
			expect.truthy(Rules.quick(bag, 3, sixteen))
			expect.deepEqual(show(bag.slots), { ["10"] = "agua:16", ["11"] = "agua:3" })
			expect.truthy(Rules.quick(bag, 10, sixteen))
			expect.deepEqual(show(bag.slots), { ["1"] = "agua:16", ["11"] = "agua:3" })
		end)

		t.test("tirar é tudo ou nada e começa do fim", function()
			local bag = bagWith({ ["1"] = { id = "agua", n = 5 }, ["18"] = { id = "agua", n = 4 } })
			expect.falsy(Rules.take(bag, "agua", 10))
			expect.falsy(Rules.take(bag, "agua", 0))
			expect.truthy(Rules.take(bag, "agua", 6))
			expect.deepEqual(show(bag.slots), { ["1"] = "agua:3" })
		end)
	end)

	t.describe("registro", function()
		t.test("os itens de base são válidos e definições erradas são recusadas", function()
			for id, item in Items.BASE do
				expect.equal(Items.check(id, item), nil)
			end
			expect.equal(Items.check("desconhecido", Items.UNKNOWN), nil)
			local good =
				{ name = "x", stack = 4, pieces = { { size = { 1, 1, 1 }, at = { 0, 0, 0 }, color = "cinza" } } }
			expect.equal(Items.check("bom", good), nil)
			expect.truthy(Items.check("Com Espaco", good) ~= nil)
			for key, value in { stack = 0, name = false, pieces = {} } :: { [string]: any } do
				local bad = table.clone(good) :: any
				bad[key] = value
				expect.truthy(Items.check("ruim", bad) ~= nil)
			end
			local color =
				{ name = "x", stack = 4, pieces = { { size = { 1, 1, 1 }, at = { 0, 0, 0 }, color = "nada" } } }
			expect.truthy(Items.check("cor", color) ~= nil)
		end)
	end)

	t.describe("chão", function()
		local CONFIG = { groundSeconds = 120, groundMax = 3 }
		local function newGround(): (any, { any })
			local hidden = {}
			return Ground.new({
				show = function(entry)
					return entry.model or { entry.stack.id }
				end,
				hide = function(model)
					table.insert(hidden, model)
				end,
			}),
				hidden
		end
		local function all(): number
			return 0
		end

		t.test("sabe quando já há um item bem ali", function()
			local ground = newGround()
			ground.drop({ id = "agua", n = 1 }, Vector3.new(0, 0, 0), nil, 0, manifest.Config, 16)
			expect.truthy(ground.taken(Vector3.new(1, 0, 0)))
			expect.falsy(ground.taken(Vector3.new(2, 0, 0)))
		end)

		t.test("some depois de 2 minutos", function()
			local ground, hidden = newGround()
			ground.drop({ id = "agua", n = 1 }, Vector3.zero, nil, 0, CONFIG, 16)
			ground.step(119, {}, 4, all)
			expect.equal(#ground.entries, 1)
			ground.step(120, {}, 4, all)
			expect.equal(#ground.entries, 0)
			expect.equal(#hidden, 1)
		end)

		t.test("quem largou só pega de volta depois de se afastar; os outros, na hora", function()
			local ground = newGround()
			local picked: { any } = {}
			local function pick(player: any): number
				table.insert(picked, player)
				return 0
			end
			ground.drop({ id = "agua", n = 1 }, Vector3.zero, "dono", 0, CONFIG, 16)
			ground.step(1, { { player = "dono", position = Vector3.zero } }, 4, pick)
			expect.equal(#picked, 0)
			ground.step(2, { { player = "dono", position = Vector3.new(9, 0, 0) } }, 4, pick)
			ground.step(3, { { player = "dono", position = Vector3.zero } }, 4, pick)
			expect.deepEqual(picked, { "dono" })
			ground.drop({ id = "agua", n = 1 }, Vector3.zero, "dono", 0, CONFIG, 16)
			ground.step(4, { { player = "outro", position = Vector3.new(0, 3, 0) } }, 4, pick)
			expect.deepEqual(picked, { "dono", "outro" })
		end)

		t.test("no ar ninguém pega; quem largou vai junto para o desenho sair dele", function()
			local throwers: { any } = {}
			local ground = Ground.new({
				show = function(_, thrower)
					table.insert(throwers, thrower or "ninguém")
					return {}
				end,
				hide = function() end,
			})
			local here = { { player = "outro", position = Vector3.zero } }
			ground.drop({ id = "agua", n = 1 }, Vector3.zero, "dono", 10, CONFIG, 16)
			ground.step(10.1, here, 4, all)
			expect.equal(#ground.entries, 1)
			-- Juntou mais um: a pilha espera ele chegar.
			ground.drop({ id = "agua", n = 1 }, Vector3.zero, "dono", 10.4, CONFIG, 16)
			ground.step(10.6, here, 4, all)
			expect.equal(ground.entries[1].stack.n, 2)
			ground.step(11, here, 4, all)
			expect.equal(#ground.entries, 0)
			ground.drop({ id = "agua", n = 1 }, Vector3.zero, nil, 12, CONFIG, 16)
			expect.deepEqual(throwers, { "dono", "dono", "ninguém" })
			ground.step(12, here, 4, all)
			expect.equal(#ground.entries, 0)
		end)

		t.test("quem larga correndo para a frente não pega de volta na hora", function()
			local ground = newGround()
			local function at(x: number): { any }
				return { { player = "dono", position = Vector3.new(x, 0, 0) } }
			end
			ground.drop({ id = "agua", n = 1 }, Vector3.zero, "dono", 0, CONFIG, 16)
			ground.step(0.1, at(6), 4, all)
			ground.step(0.6, at(1), 4, all)
			expect.equal(#ground.entries, 1)
			ground.step(1, at(6), 4, all)
			ground.step(2, at(1), 4, all)
			expect.equal(#ground.entries, 0)
		end)

		t.test("iguais lado a lado juntam; passou do máximo, some o mais antigo", function()
			local ground = newGround()
			ground.drop({ id = "agua", n = 10 }, Vector3.zero, nil, 0, CONFIG, 16)
			ground.drop({ id = "agua", n = 6 }, Vector3.new(1, 0, 0), nil, 50, CONFIG, 16)
			expect.equal(#ground.entries, 1)
			expect.equal(ground.entries[1].stack.n, 16)
			expect.equal(ground.entries[1].expires, 170)
			ground.drop({ id = "agua", n = 1 }, Vector3.zero, nil, 60, CONFIG, 16)
			ground.drop({ id = "suco", n = 1 }, Vector3.zero, nil, 60, CONFIG, 16)
			ground.drop({ id = "gazua", n = 1 }, Vector3.zero, nil, 60, CONFIG, 16)
			expect.equal(#ground.entries, 3)
			expect.equal(ground.entries[1].stack.n, 1)
		end)

		t.test("quem só tem espaço para uma parte deixa o resto", function()
			local ground = newGround()
			ground.drop({ id = "agua", n = 10 }, Vector3.zero, nil, 0, CONFIG, 16)
			ground.step(1, { { player = "a", position = Vector3.zero } }, 4, function()
				return 7
			end)
			expect.equal(ground.entries[1].stack.n, 7)
		end)
	end)

	-- Tudo o que existe de um item: com o jogador e no chão.
	local function everywhere(Inventory: any, player: any, id: string): number
		local total = Inventory.count(player, id)
		for _, entry in Inventory.ground.entries do
			total += if entry.stack.id == id then entry.stack.n else 0
		end
		return total
	end

	-- Um Inventory com mundo falso: o jogador está em (0, 0, 0) e larga em (6, 0, 0).
	local function setup()
		local Inventory = Helpers.requireFresh(script.Parent)
		local world =
			{ now = 100, alive = true, held = {} :: { any }, worn = false, moves = {} :: { string }, active = 0 }
		local player = Helpers.fakePlayer()
		Inventory.services = {
			now = function()
				return world.now
			end,
			date = function()
				return 1000 + world.now
			end,
			find = function(userId: number)
				return if userId == player.UserId then player else nil
			end,
			wear = function(_: any, item: any)
				world.worn = item ~= nil
			end,
			root = function()
				return if world.alive then { Position = Vector3.zero } else nil
			end,
			people = function()
				return { { player = player, position = Vector3.zero } }
			end,
			landing = function()
				return Vector3.new(6, 0, 0)
			end,
			show = function(entry: any)
				return entry.model or {}
			end,
			hide = function() end,
			hold = function(_: any, item: any)
				table.insert(world.held, if item then item.name else "nada")
			end,
			animate = function(_: any, how: string?)
				table.insert(world.moves, how or "nada")
			end,
		}
		local ctx = Helpers.makeContext(manifest, {
			getModule = function()
				return {
					active = function()
						world.active += 1
					end,
				}
			end,
		})
		ctx.data.online[player.UserId] = player
		Inventory.init(ctx)
		return Inventory, player, ctx, world
	end
	local function slotsOf(ctx: any, player: any): { [string]: string }
		return show(ctx.data.player(player).slots)
	end

	t.describe("jogador", function()
		t.test("mexer responde com o estado e conta como ativo", function()
			local Inventory, player, ctx, world = setup()
			expect.equal(Inventory.give(player, "agua", 20), 0)
			ctx.net.listeners.Act(player, 7, "move", 1, 10, 0)
			expect.deepEqual(slotsOf(ctx, player), { ["2"] = "agua:4", ["10"] = "agua:16" })
			local last = ctx.net.fired[#ctx.net.fired]
			expect.equal(last[1], "State")
			expect.equal(last[3].seq, 7)
			expect.equal(world.active, 1)
			-- Recusado: o cliente recebe o estado de verdade para desfazer.
			ctx.net.listeners.Act(player, 8, "move", 10, 19, 0)
			expect.equal(ctx.net.fired[#ctx.net.fired][3].seq, 8)
			expect.deepEqual(slotsOf(ctx, player), { ["2"] = "agua:4", ["10"] = "agua:16" })
		end)

		t.test("largar põe no chão e morto não larga", function()
			local Inventory, player, ctx, world = setup()
			Inventory.give(player, "agua", 5)
			ctx.net.listeners.Act(player, 1, "drop", 1, 0, 1)
			expect.deepEqual(slotsOf(ctx, player), { ["1"] = "agua:4" })
			expect.equal(Inventory.ground.entries[1].stack.n, 1)
			world.alive = false
			ctx.net.listeners.Act(player, 2, "drop", 1, 0, 0)
			expect.deepEqual(slotsOf(ctx, player), { ["1"] = "agua:4" })
			expect.equal(#Inventory.ground.entries, 1)
		end)

		t.test("pega do chão ao passar por cima; cheio, fica lá e avisa", function()
			local Inventory, player, ctx = setup()
			Inventory.dropAt(Vector3.new(2, 0, 0), "agua", 40)
			Inventory.step(101)
			expect.equal(Inventory.count(player, "agua"), 40)
			local taken = ctx.net.firedAll[#ctx.net.firedAll]
			expect.deepEqual({ taken[1], taken[2], taken[3] }, { "Taken", player.UserId, "agua" })
			expect.equal(taken[4], Vector3.new(2, 0, 0))
			local before = #ctx.net.firedAll
			Inventory.give(player, "agua", 9999)
			Inventory.dropAt(Vector3.zero, "agua", 1)
			Inventory.step(102)
			expect.equal(#Inventory.ground.entries, 1)
			expect.equal(#ctx.net.firedAll, before) -- não coube: nada voa
			expect.equal(ctx.hud.labels[1][3], "inventory.full")
		end)

		t.test("a mão mostra o item escolhido e esvazia quando ele acaba", function()
			local Inventory, player, ctx, world = setup()
			Inventory.onUse("bandagem", function()
				return true
			end)
			Inventory.give(player, "bandagem", 1)
			ctx.net.listeners.Act(player, 1, "select", 1, 0, 0)
			expect.equal(Inventory.selected(player).id, "bandagem")
			ctx.net.listeners.Act(player, 2, "use", 1, 0, 1)
			expect.equal(Inventory.selected(player), nil)
			expect.deepEqual(world.held, { "inventory.item.bandagem", "nada" })
		end)

		t.test("uso recusado não gasta e diz o motivo, e há um intervalo", function()
			local Inventory, player, ctx = setup()
			local full = true
			Inventory.onUse("bandagem", function()
				return not full, "motivo"
			end)
			Inventory.give(player, "bandagem", 3)
			ctx.net.listeners.Act(player, 1, "use", 1, 0, 1)
			expect.equal(Inventory.count(player, "bandagem"), 3)
			expect.equal(ctx.hud.labels[1][3], "motivo")
			full = false
			ctx.net.listeners.Act(player, 2, "use", 1, 0, 1)
			expect.equal(Inventory.count(player, "bandagem"), 3)
			ctx.guard.now = 5
			ctx.net.listeners.Act(player, 3, "use", 1, 0, 1)
			expect.equal(Inventory.count(player, "bandagem"), 2)
			-- Item sem uso definido não faz nada.
			Inventory.give(player, "agua", 1)
			ctx.guard.now = 10
			ctx.net.listeners.Act(player, 4, "use", 2, 0, 1)
			expect.equal(Inventory.count(player, "agua"), 1)
		end)

		t.test("usar a mochila veste e abre a linha; a segunda não gasta", function()
			local Inventory, player, ctx, world = setup()
			Inventory.give(player, "mochila", 2)
			expect.equal(Inventory.room(player, "mochila"), 16)
			ctx.net.listeners.Act(player, 1, "use", 1, 0, 1)
			expect.truthy(Inventory.hasBackpack(player) and world.worn)
			expect.equal(ctx.hud.labels[1][3], "inventory.backpack.worn")
			expect.equal(Inventory.count(player, "mochila"), 1)
			expect.equal(Inventory.room(player, "mochila"), 26)
			ctx.guard.now = 5
			ctx.net.listeners.Act(player, 2, "use", 2, 0, 1)
			expect.equal(ctx.hud.labels[2][3], "inventory.backpack.already")
			expect.equal(Inventory.count(player, "mochila"), 1)
		end)

		t.test("quem morre perde a mochila, que cai vazia; /inv restore não a cria de novo", function()
			local Inventory, player, ctx, world = setup()
			Inventory.setBackpack(player, true)
			Inventory.give(player, "agua", 20 * 16)
			Inventory.give(player, "mochila", 1)
			Inventory.died(player, Vector3.new(50, 0, 0))
			expect.falsy(Inventory.hasBackpack(player) or world.worn)
			expect.deepEqual(slotsOf(ctx, player), {})
			expect.equal(#Inventory.ground.entries, 2)
			for _, entry in Inventory.ground.entries do
				expect.deepEqual(entry.stack, { id = "mochila", n = 1 })
			end
			ctx.commands.run(player, "inv restore", { target = { userId = 1, name = "Testador" } })
			expect.equal(Inventory.count(player, "agua"), 20 * 16)
			expect.equal(everywhere(Inventory, player, "mochila"), 2)
		end)

		t.test("morrer perde tudo; a staff devolve", function()
			local Inventory, player, ctx = setup()
			Inventory.give(player, "agua", 20)
			Inventory.died(player, Vector3.zero)
			expect.deepEqual(slotsOf(ctx, player), {})
			expect.equal(#Inventory.ground.entries, 0)
			Inventory.give(player, "suco", 1)
			local target = { target = { userId = 1, name = "Testador" } }
			local replies = ctx.commands.run(player, "inv restore", target)
			expect.equal(replies[1].key, "inventory.restored")
			expect.deepEqual(slotsOf(ctx, player), { ["1"] = "agua:16", ["2"] = "agua:4" })
			-- O suco que ele tinha também ficou guardado.
			expect.equal(ctx.data.player(player).history[1].why, "restore")
		end)

		t.test("com dropOnDeath os itens caem; sem loseOnDeath nada se perde", function()
			local Inventory, player, ctx = setup()
			Inventory.give(player, "agua", 20)
			ctx.config.loseOnDeath = false
			Inventory.died(player, Vector3.zero)
			expect.equal(Inventory.count(player, "agua"), 20)
			ctx.config.loseOnDeath, ctx.config.dropOnDeath = true, true
			Inventory.died(player, Vector3.zero)
			expect.equal(Inventory.count(player, "agua"), 0)
			local onGround = 0
			for _, entry in Inventory.ground.entries do
				onGround += entry.stack.n
			end
			expect.equal(onGround, 20)
		end)

		t.test("perder só o ilegal", function()
			local Inventory, player, ctx = setup()
			Inventory.give(player, "agua", 2)
			Inventory.give(player, "gazua", 3)
			expect.equal(#Inventory.clear(player, "prison", true), 1)
			expect.deepEqual(slotsOf(ctx, player), { ["1"] = "agua:2" })
			expect.equal(#Inventory.clear(player, "prison", true), 0)
		end)

		t.test("o VIP abre a linha na hora e o histórico tem limite", function()
			local Inventory, player, ctx = setup()
			ctx.perms.groups[player] = { "default", "vip" }
			ctx.perms.changed:Fire(player)
			task.wait()
			expect.truthy(ctx.net.fired[#ctx.net.fired][3].vip)
			expect.equal(Inventory.room(player, "kit_medico"), 27 * 4)
			for _ = 1, 12 do
				Inventory.give(player, "agua", 1)
				Inventory.clear(player, "death")
			end
			expect.equal(#ctx.data.player(player).history, 8)
		end)

		t.test("sem dados carregados nada quebra", function()
			local Inventory, player, ctx = setup()
			ctx.data.unready(player)
			expect.equal(Inventory.give(player, "agua", 3), 3)
			expect.falsy(Inventory.take(player, "agua", 1))
			ctx.net.listeners.Act(player, 1, "drop", 1, 0, 0)
			Inventory.died(player, nil)
			expect.equal(ctx.net.handlers.Load(player).state, nil)
		end)

		t.test("outro módulo registra item e uso", function()
			local Inventory, player, ctx = setup()
			local before = #Items.BASE
			Inventory.define("teste_item", {
				name = "inventory.item.agua",
				stack = 1,
				pieces = { { size = { 1, 1, 1 }, at = { 0, 0, 0 }, color = "cinza" } },
			})
			Inventory.onUse("teste_item", function()
				return true
			end)
			expect.truthy(Inventory.item("teste_item").usable)
			expect.equal(Items.BASE.teste_item, nil)
			expect.equal(#Items.BASE, before)
			expect.equal(Inventory.give(player, "teste_item", 30), 12)
			expect.throws(function()
				Inventory.define("agua", Items.BASE.agua)
			end)
			local options = (manifest.Commands :: any).give.args[2].options
			local at = table.find(options, "teste_item")
			expect.truthy(at ~= nil)
			table.remove(options, at :: number) -- a lista é a do jogo de verdade
			expect.truthy(ctx ~= nil)
		end)
	end)

	t.describe("contra duplicar", function()
		t.test("milhares de pedidos ao acaso não criam nem somem item", function()
			local Inventory, player, ctx, world = setup()
			ctx.config.groundMax, ctx.config.groundSeconds = 1e6, 1e6 -- nada some sozinho
			Inventory.services.people = function()
				-- Às vezes em cima do item, às vezes longe.
				return { { player = player, position = Vector3.new(math.random(0, 1) * 6, 0, 0) } }
			end
			Inventory.setBackpack(player, true)
			Inventory.give(player, "agua", 70)
			Inventory.give(player, "gazua", 11)
			Inventory.give(player, "lanche", 33)
			local kinds = { "move", "move", "quick", "drop", "select", "use", "outro" }
			for seq = 1, 4000 do
				local act = ctx.net.listeners.Act
				act(
					player,
					seq,
					kinds[math.random(#kinds)],
					math.random(-2, 40),
					math.random(-2, 40),
					math.random(-3, 20)
				)
				if seq % 3 == 0 then
					world.now += 0.15
					Inventory.step(world.now)
				end
				if seq % 500 == 0 then
					ctx.perms.groups[player] = if seq % 1000 == 0 then { "default" } else { "default", "vip" }
					ctx.perms.changed:Fire(player)
				end
			end
			for _, entry in Inventory.ground.entries do
				expect.truthy(entry.stack.n > 0)
			end
			for slot, stack in ctx.data.player(player).slots do
				expect.truthy(Rules.valid(tonumber(slot)))
				expect.truthy(stack.n > 0 and stack.n <= Inventory.item(stack.id).stack)
			end
			expect.equal(everywhere(Inventory, player, "agua"), 70)
			expect.equal(everywhere(Inventory, player, "gazua"), 11)
			expect.equal(everywhere(Inventory, player, "lanche"), 33)
		end)

		t.test("um erro ao pegar do chão não deixa o item lá para pegar de novo", function()
			local Inventory, player, ctx = setup()
			Inventory.dropAt(Vector3.zero, "agua", 5)
			local fire = ctx.net.fire
			ctx.net.fire = function()
				error("quebrou no meio")
			end
			expect.throws(function()
				Inventory.step(101)
			end)
			ctx.net.fire = fire
			Inventory.step(102)
			expect.equal(everywhere(Inventory, player, "agua"), 5)
			expect.equal(#Inventory.ground.entries, 0)
		end)

		t.test("quem pega e faz cair outro item no chão cheio não embaralha a lista", function()
			local Inventory, player, ctx = setup()
			ctx.config.groundMax = 3
			Inventory.dropAt(Vector3.new(50, 0, 0), "gazua", 1)
			Inventory.dropAt(Vector3.new(60, 0, 0), "suco", 1)
			Inventory.dropAt(Vector3.zero, "agua", 5)
			local once = Inventory.Changed:Once(function()
				for index = 1, 3 do
					Inventory.dropAt(Vector3.new(100 * index, 0, 0), "lanche", 1)
				end
			end)
			Inventory.step(101)
			once:Disconnect()
			Inventory.step(102)
			expect.equal(everywhere(Inventory, player, "agua"), 5)
			expect.truthy(everywhere(Inventory, player, "lanche") <= 3)
		end)

		t.test("usar demorado: o item já saiu, e não dá para largar no meio", function()
			local Inventory, player, ctx = setup()
			local result = true
			Inventory.onUse("lanche", function()
				task.wait(0.1)
				return result, "motivo"
			end)
			Inventory.give(player, "lanche", 1)
			task.spawn(ctx.net.listeners.Act, player, 1, "use", 1, 0, 1)
			ctx.net.listeners.Act(player, 2, "drop", 1, 0, 0)
			task.wait(0.2)
			expect.equal(everywhere(Inventory, player, "lanche"), 0)
			-- Não gastou: volta para o lugar, ou para outro se o lugar foi ocupado.
			result = false
			ctx.guard.now = 10
			Inventory.give(player, "lanche", 1)
			task.spawn(ctx.net.listeners.Act, player, 3, "use", 1, 0, 1)
			Inventory.give(player, "agua", 1)
			task.wait(0.2)
			expect.deepEqual(slotsOf(ctx, player), { ["1"] = "agua:1", ["2"] = "lanche:1" })
		end)

		t.test("comer leva um tempo com o item na mão e só gasta no fim", function()
			local Inventory, player, ctx, world = setup()
			local eaten, hungry = 0, false
			Inventory.onUse("lanche", function()
				eaten += 1
				return true
			end, {
				how = "comer",
				seconds = function()
					return 0.1
				end,
				check = function()
					return hungry, "sem fome"
				end,
			})
			local turn = 0
			local function act(kind: string, from: number, to: number)
				turn += 1
				ctx.guard.now += 10
				ctx.net.listeners.Act(player, turn, kind, from, to, 0)
			end
			Inventory.give(player, "lanche", 3)
			act("use", 1, 0)
			expect.deepEqual(world.moves, {}) -- sem fome: nem começa
			expect.equal(ctx.hud.labels[1][3], "sem fome")

			hungry = true
			act("use", 1, 0)
			act("use", 1, 0) -- já está comendo
			expect.deepEqual(world.moves, { "comer" })
			expect.deepEqual(world.held, { "inventory.item.lanche" })
			expect.equal(Inventory.count(player, "lanche"), 3)
			task.wait(0.2)
			expect.equal(eaten, 1)
			expect.equal(Inventory.count(player, "lanche"), 2)
			expect.deepEqual(world.moves, { "comer", "nada" })

			-- Tirar o item do lugar, trocar o da mão ou morrer no meio cancela.
			act("use", 1, 0)
			act("move", 1, 5)
			act("use", 5, 0)
			act("select", 2, 0)
			act("use", 5, 0)
			Inventory.died(player, nil)
			task.wait(0.2)
			expect.equal(eaten, 1)
			expect.equal(#world.moves, 8)
			expect.equal(world.moves[8], "nada")
		end)

		t.test("quem larga é gravado na hora, e de novo só depois de um intervalo", function()
			local Inventory, player, ctx, world = setup()
			Inventory.give(player, "agua", 5)
			ctx.net.listeners.Act(player, 1, "drop", 1, 0, 1)
			expect.equal(ctx.data.saves[player], 1)
			ctx.net.listeners.Act(player, 2, "drop", 1, 0, 1)
			Inventory.step(world.now + 5)
			expect.equal(ctx.data.saves[player], 1)
			world.now += 31
			Inventory.step(world.now)
			expect.equal(ctx.data.saves[player], 2)
			world.now += 31
			Inventory.step(world.now)
			expect.equal(ctx.data.saves[player], 2)
		end)

		t.test("cada inventário perdido só é devolvido uma vez", function()
			local Inventory, player, ctx = setup()
			Inventory.give(player, "agua", 7)
			Inventory.died(player, nil)
			local args = { target = { userId = 1, name = "Testador" } }
			ctx.commands.run(player, "inv restore", args)
			expect.equal(Inventory.count(player, "agua"), 7)
			expect.equal(#ctx.data.player(player).history, 0)
			-- Se os itens caíram no chão, não fica cópia para devolver.
			ctx.config.dropOnDeath = true
			Inventory.died(player, Vector3.zero)
			expect.equal(#ctx.data.player(player).history, 0)
			expect.equal(everywhere(Inventory, player, "agua"), 7)
		end)

		t.test("quantidade inválida não tira nem dá nada", function()
			local Inventory, player = setup()
			Inventory.give(player, "agua", 3)
			for _, amount in { 0 / 0, -1, 0, math.huge } do
				expect.falsy(Inventory.take(player, "agua", amount))
			end
			expect.equal(Inventory.give(player, "agua", 0 / 0), 0)
			expect.equal(Inventory.count(player, "agua"), 3)
		end)
	end)

	t.describe("staff", function()
		t.test("o que foi mandado para quem estava offline vale quando ele entra", function()
			local Inventory, player, ctx = setup()
			ctx.data.deliver("player", player, { op = "give", id = "agua", n = 4 })
			ctx.data.deliver("player", player, { op = "backpack", on = true })
			expect.equal(Inventory.count(player, "agua"), 4)
			expect.truthy(Inventory.hasBackpack(player))
			ctx.data.deliver("player", player, { op = "clear" })
			expect.equal(Inventory.count(player, "agua"), 0)
			expect.equal(#ctx.data.player(player).history, 1)
		end)

		local TARGET = { userId = 1, name = "Testador" }

		t.test("/give, /clearinv e a mochila", function()
			local Inventory, player, ctx = setup()
			local replies = ctx.commands.run(player, "give", { target = TARGET, item = "agua", amount = 3 })
			expect.equal(replies[1].key, "inventory.given")
			expect.equal(Inventory.count(player, "agua"), 3)
			replies = ctx.commands.run(player, "give", { target = TARGET, item = "agua", amount = 9999 })
			expect.equal(replies[1].key, "inventory.err.full")
			expect.equal(Inventory.count(player, "agua"), 3)
			ctx.commands.run(player, "inv backpack", { target = TARGET, on = true })
			expect.truthy(Inventory.hasBackpack(player))
			ctx.commands.run(player, "clearinv", { target = TARGET })
			expect.equal(Inventory.count(player, "agua"), 0)
			replies = ctx.commands.run(player, "inv history", { target = TARGET })
			expect.equal(replies[2].args.count, 3)
		end)

		t.test("/invsee mostra quem está aqui e quem está offline", function()
			local Inventory, player, ctx = setup()
			Inventory.give(player, "agua", 3)
			ctx.commands.run(player, "invsee", { target = TARGET })
			local last = ctx.net.fired[#ctx.net.fired]
			expect.equal(last[1], "See")
			expect.deepEqual(show(last[4].slots), { ["1"] = "agua:3" })
			ctx.data.stored.player[9] = { slots = { ["2"] = { id = "suco", n = 1 } }, backpack = true, history = {} }
			ctx.commands.run(player, "invsee", { target = { userId = 9, name = "Longe" } })
			last = ctx.net.fired[#ctx.net.fired]
			expect.truthy(last[4].backpack)
			local replies = ctx.commands.run(player, "invsee", { target = { userId = 10, name = "Novo" } })
			expect.equal(replies[1].key, "inventory.err.never")
			replies = ctx.commands.run(player, "give", { target = { userId = 9, name = "Longe" }, item = "agua" })
			expect.equal(replies[1].key, "inventory.later")
			replies = ctx.commands.run(player, "inv restore", { target = TARGET, number = 5 })
			expect.equal(replies[1].key, "inventory.history.missing")
		end)
	end)
end
