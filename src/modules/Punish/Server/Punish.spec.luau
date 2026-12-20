--!strict
-- Testes do módulo Punish no servidor: comandos, cargo, limites, mute no chat, ban e histórico.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local manifest = require(ReplicatedStorage.Modules.Punish)

	local HOUR = 3600

	-- Um Punish novo com relógio, ban e kick falsos. staff (moderador) pune alvo (jogador).
	local function setup()
		local Punish = Helpers.requireFresh(script.Parent)
		local ctx: any = Helpers.makeContext(manifest)
		local world = {
			now = 1000,
			bans = {},
			unbans = {},
			kicks = {},
			banFails = nil :: string?,
			players = {},
		}
		Punish.services = {
			ban = function(config: any)
				if world.banFails then
					error(world.banFails, 0)
				end
				table.insert(world.bans, config)
			end,
			unban = function(config: any)
				table.insert(world.unbans, config)
			end,
			kick = function(player: any, text: string)
				table.insert(world.kicks, { player, text })
			end,
			now = function(): number
				return world.now
			end,
			players = function(): { any }
				return world.players
			end,
		}
		Punish.init(ctx)
		local staff = Helpers.fakePlayer({ Name = "Mod", UserId = 10 })
		local target = Helpers.fakePlayer({ Name = "Alvo", UserId = 20 })
		ctx.perms.ranks[10] = { 40, false }
		ctx.perms.ranks[20] = { 0, false }
		ctx.perms.setLimit(staff, "staff.mute.max", 24 * HOUR)
		ctx.perms.setLimit(staff, "staff.jail.max", HOUR)
		ctx.perms.setLimit(staff, "staff.tempban.max", 24 * HOUR)
		local function targetArg(player: any): any
			return { userId = player.UserId, name = player.Name, player = player }
		end
		local function run(path: string, args: { [string]: any }, who: any?): { any }
			return ctx.commands.run(who or staff, path, args)
		end
		return Punish, ctx, world, staff, target, targetArg, run
	end

	t.describe("Punish", function()
		t.test("advertência online: entra no histórico e avisa o jogador", function()
			local _, ctx, _, _, target, targetArg, run = setup()
			ctx.data.online[20] = target
			local replies = run("warn", { target = targetArg(target), reason = "spam" })
			expect.equal(replies[1].key, "punish.warn.done")
			expect.equal(replies[1].args.count, 1)
			expect.equal(replies[1].args.limit, 3)
			local sent = ctx.data.sent[1]
			expect.equal(sent.scope, "global")
			expect.equal(sent.options.notice.key, "punish.notice.warn")
			expect.equal(sent.options.notice.args.count, 1)
			local section = ctx.data.global(target)
			expect.equal(section.warns, 1)
			expect.equal(#section.history, 1)
			expect.equal(section.history[1].kind, "warn")
			expect.equal(section.history[1].byName, "Mod")
		end)

		t.test("a 3ª advertência dá tempban automático de 1 h e zera o contador", function()
			local _, ctx, world, staff, target, targetArg, run = setup()
			ctx.data.online[20] = target
			-- Um ajudante não pode dar tempban, mas o ban das advertências é regra do jogo.
			ctx.perms.setLimit(staff, "staff.tempban.max", 0)
			run("warn", { target = targetArg(target), reason = "a" })
			run("warn", { target = targetArg(target), reason = "b" })
			expect.equal(#world.bans, 0)
			local replies = run("warn", { target = targetArg(target), reason = "c" })
			expect.equal(replies[1].key, "punish.warn.banned")
			local config = world.bans[1]
			expect.deepEqual(config.UserIds, { 20 })
			expect.equal(config.Duration, 3600)
			expect.equal(config.ApplyToUniverse, true)
			expect.contains(config.DisplayReason, "c")
			local section = ctx.data.global(target)
			expect.equal(section.warns, 0)
			expect.equal(section.history[#section.history].kind, "ban")
			expect.equal(section.history[#section.history].duration, 3600)
			expect.equal(section.history[#section.history - 1].kind, "warn")
		end)

		t.test("advertências de quem está offline também contam para o ban", function()
			local _, _, world, _, _, _, run = setup()
			local offline = { userId = 20, name = "Alvo" }
			run("warn", { target = offline, reason = "a" })
			run("warn", { target = offline, reason = "b" })
			run("warn", { target = offline, reason = "c" })
			expect.equal(#world.bans, 1)
		end)

		t.test("ban automático recusado pelo Roblox não grava a advertência", function()
			local _, ctx, world, _, target, targetArg, run = setup()
			ctx.data.online[20] = target
			run("warn", { target = targetArg(target), reason = "a" })
			run("warn", { target = targetArg(target), reason = "b" })
			world.banFails = "HTTP 500"
			expect.equal(run("warn", { target = targetArg(target), reason = "c" })[1].key, "punish.err.roblox")
			expect.equal(ctx.data.global(target).warns, 2)
		end)

		t.test("unwarn tira 1 ou a quantidade pedida, sem passar de zero", function()
			local _, ctx, _, _, target, targetArg, run = setup()
			ctx.data.online[20] = target
			expect.equal(run("unwarn", { target = targetArg(target) })[1].key, "punish.unwarn.none")
			run("warn", { target = targetArg(target), reason = "a" })
			run("warn", { target = targetArg(target), reason = "b" })
			local one = run("unwarn", { target = targetArg(target) })
			expect.equal(one[1].key, "punish.unwarn.done")
			expect.equal(one[1].args.count, 1)
			expect.equal(ctx.data.global(target).warns, 1)
			local many = run("unwarn", { target = targetArg(target), amount = 10 })
			expect.equal(many[1].args.amount, 1)
			expect.equal(ctx.data.global(target).warns, 0)
			local history = ctx.data.global(target).history
			expect.equal(history[#history].kind, "unwarn")
			expect.equal(history[#history].amount, 1)
		end)

		t.test("checkwarn mostra as próprias advertências e a última", function()
			local _, ctx, _, _, target, targetArg, run = setup()
			ctx.data.online[20] = target
			local none = run("checkwarn", {}, target)
			expect.equal(none[1].key, "punish.checkwarn.result")
			expect.equal(none[1].args.count, 0)
			expect.equal(none[1].args.limit, 3)
			expect.equal(none[1].args.duration, "1h")
			expect.equal(#none, 1)
			run("warn", { target = targetArg(target), reason = "spam no chat" })
			local one = run("checkwarn", {}, target)
			expect.equal(one[1].args.count, 1)
			expect.equal(one[2].key, "punish.checkwarn.last")
			expect.equal(one[2].args.reason, "spam no chat")
		end)

		t.test("não pune a si mesmo nem cargo igual ou maior; o dono pune", function()
			local _, ctx, _, staff, target, targetArg, run = setup()
			expect.equal(run("warn", { target = targetArg(staff), reason = "x" })[1].key, "punish.err.self")
			ctx.perms.ranks[20] = { 40, false }
			expect.equal(run("warn", { target = targetArg(target), reason = "x" })[1].key, "punish.err.rank")
			ctx.perms.ranks[10] = { 100, true }
			expect.equal(run("warn", { target = targetArg(target), reason = "x" })[1].key, "punish.warn.done")
		end)

		t.test("sem conseguir ler o cargo do alvo, não pune", function()
			local _, ctx, _, _, target, targetArg, run = setup()
			ctx.perms.ranks[20] = false
			expect.equal(run("kick", { target = targetArg(target), reason = "x" })[1].key, "punish.err.lookup")
			expect.equal(#ctx.data.sent, 0)
		end)

		t.test("tempmute respeita o limite do cargo; mute para sempre só sem limite", function()
			local _, ctx, _, staff, target, targetArg, run = setup()
			local over = run("tempmute", { target = targetArg(target), duration = 48 * HOUR, reason = "x" })
			expect.equal(over[1].key, "punish.err.limit")
			expect.equal(over[1].args.max, "1d")
			expect.equal(run("mute", { target = targetArg(target), reason = "x" })[1].key, "punish.err.forever")
			ctx.perms.setLimit(staff, "staff.mute.max", math.huge)
			expect.equal(run("mute", { target = targetArg(target), reason = "x" })[1].key, "punish.mute.done")
			expect.equal(ctx.data.sent[1].body.untilTime, -1)
		end)

		t.test("mutado não fala no chat (com aviso) até o mute acabar", function()
			local Punish, ctx, world, _, target, targetArg, run = setup()
			ctx.data.online[20] = target
			world.players = { target }
			run("tempmute", { target = targetArg(target), duration = 600, reason = "flood" })
			expect.equal(Punish.isMuted(target), true)
			expect.equal(Punish.canSpeak(20), false)
			expect.equal(ctx.chat.delivers(20, 30), false)
			expect.equal(ctx.net.fired[1][1], "Message")
			expect.equal(ctx.net.fired[1][2], target)
			-- Outra tentativa logo em seguida não repete o aviso.
			Punish.canSpeak(20)
			expect.equal(#ctx.net.fired, 1)
			world.now += 601
			Punish.tick(1)
			expect.equal(Punish.canSpeak(20), true)
			expect.equal(ctx.data.global(target).mutedUntil, 0)
		end)

		t.test("unmute tira o mute na hora", function()
			local Punish, ctx, _, _, target, targetArg, run = setup()
			ctx.data.online[20] = target
			run("tempmute", { target = targetArg(target), duration = 600, reason = "x" })
			run("unmute", { target = targetArg(target) })
			expect.equal(Punish.isMuted(target), false)
			expect.equal(ctx.data.global(target).history[2].kind, "unmute")
		end)

		t.test("ban usa a Ban API do Roblox (universo e contas alt) e entra no histórico", function()
			local _, ctx, world, staff, target, targetArg, run = setup()
			ctx.perms.setLimit(staff, "staff.tempban.max", math.huge)
			local replies = run("ban", { target = targetArg(target), reason = "hack" })
			expect.equal(replies[1].key, "punish.ban.done")
			local config = world.bans[1]
			expect.deepEqual(config.UserIds, { 20 })
			expect.equal(config.Duration, -1)
			expect.equal(config.ApplyToUniverse, true)
			expect.equal(config.ExcludeAltAccounts, false)
			expect.contains(config.DisplayReason, "hack")
			expect.equal(ctx.data.sent[1].body.op, "ban")
		end)

		t.test("tempban dentro do limite; o Roblox recusando não grava nada", function()
			local _, ctx, world, _, target, targetArg, run = setup()
			run("tempban", { target = targetArg(target), duration = 2 * HOUR, reason = "x" })
			expect.equal(world.bans[1].Duration, 2 * HOUR)
			world.banFails = "HTTP 500"
			local replies = run("tempban", { target = targetArg(target), duration = HOUR, reason = "x" })
			expect.equal(replies[1].key, "punish.err.roblox")
			expect.equal(#ctx.data.sent, 1)
		end)

		t.test("unban chama a Ban API", function()
			local _, ctx, world, staff, target, targetArg, run = setup()
			ctx.perms.setLimit(staff, "staff.tempban.max", math.huge)
			run("unban", { target = targetArg(target) })
			expect.deepEqual(world.unbans[1], { UserIds = { 20 }, ApplyToUniverse = true })
		end)

		t.test("kick: expulsa quem está aqui; chegando tarde, não expulsa", function()
			local _, ctx, world, _, target, targetArg, run = setup()
			ctx.data.online[20] = target
			expect.equal(run("kick", { target = targetArg(target), reason = "x" })[1].key, "punish.kick.done")
			task.wait()
			expect.equal(#world.kicks, 1)
			expect.contains(world.kicks[1][2], "Mod")
			-- Um kick guardado que só chega depois da janela é ignorado.
			local Punish2, ctx2, world2, _, target2 = setup()
			local _ = Punish2
			ctx2.data.online[20] = target2
			ctx2.data.sendAsync(
				"global",
				20,
				{ op = "kick", expires = world2.now - 1, entry = { kind = "kick", at = 1 } }
			)
			task.wait()
			expect.equal(#world2.kicks, 0)
			expect.equal(#ctx2.data.global(target2).history, 0)
		end)

		t.test("kick de quem não está aqui avisa que vai em instantes", function()
			local _, _, _, _, target, _, run = setup()
			local replies = run("kick", { target = { userId = 20, name = "Alvo" }, reason = "x" })
			expect.equal(replies[1].key, "punish.kick.sent")
			local _ = target
		end)

		t.test("jail respeita o limite e guarda o tempo", function()
			local _, ctx, _, _, target, targetArg, run = setup()
			ctx.data.online[20] = target
			expect.equal(
				run("jail", { target = targetArg(target), duration = 2 * HOUR, reason = "x" })[1].key,
				"punish.err.limit"
			)
			run("jail", { target = targetArg(target), duration = 1800, reason = "x" })
			expect.equal(ctx.data.global(target).jailLeft, 1800)
			run("unjail", { target = targetArg(target) })
			expect.equal(ctx.data.global(target).jailLeft, 0)
		end)

		t.test("history de jogador offline: cabeçalho, situação e linhas", function()
			local _, ctx, world, _, _, _, run = setup()
			ctx.data.stored.global[20] = {
				mutedUntil = world.now + 600,
				muteReason = "flood",
				jailLeft = 0,
				jailReason = "",
				history = {
					{ kind = "warn", at = 900, by = 10, byName = "Mod", reason = "spam" },
					{ kind = "mute", at = 950, by = 10, byName = "Mod", reason = "flood", duration = 600 },
				},
			}
			local replies = run("history", { target = { userId = 20, name = "Alvo" } })
			expect.equal(replies[1].key, "punish.history.header")
			expect.equal(replies[1].args.count, 2)
			expect.equal(replies[1].args.warns, 0)
			expect.equal(replies[2].key, "punish.history.muted")
			expect.contains(replies[3].text, "10m")
			expect.contains(replies[4].text, "spam")
		end)

		t.test("history mostra o que foi aplicado enquanto ele estava offline", function()
			local _, ctx, _, _, _, _, run = setup()
			run("warn", { target = { userId = 20, name = "Alvo" }, reason = "offline" })
			run("jail", { target = { userId = 20, name = "Alvo" }, duration = 600, reason = "x" })
			run("kick", { target = { userId = 20, name = "Alvo" }, reason = "x" })
			local replies = run("history", { target = { userId = 20, name = "Alvo" } })
			expect.equal(replies[1].args.count, 2)
			expect.equal(replies[1].args.warns, 1)
			expect.equal(replies[2].key, "punish.history.jailed")
			expect.equal(#ctx.data.sent, 3)
		end)

		t.test("history: nunca jogou e banco fora", function()
			local _, ctx, _, _, _, _, run = setup()
			local replies = run("history", { target = { userId = 30, name = "Novo" } })
			expect.equal(replies[2].key, "punish.history.none")
			ctx.data.peekFails = true
			expect.equal(run("history", { target = { userId = 30, name = "Novo" } })[1].key, "punish.err.lookup")
		end)
	end)
end
