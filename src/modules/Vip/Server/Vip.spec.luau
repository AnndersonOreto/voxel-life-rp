--!strict
-- Testes do VIP (VOX-41): compra que soma dias, avisos antes e depois do fim, /vip, give e take.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Rules = require(ReplicatedStorage.Modules.Vip.Rules)
	local manifest = require(ReplicatedStorage.Modules.Vip) :: any

	local DAY = 86400
	local NOW = 1_000_000

	local function setup()
		local Vip = Helpers.requireFresh(script.Parent)
		local ctx: any = Helpers.makeContext(manifest)
		ctx.perms.now = NOW
		Vip.services = {
			now = function()
				return ctx.perms.now
			end,
			players = function()
				return {}
			end,
		}
		local ana = Helpers.fakePlayer({ UserId = 1, Name = "Ana" })
		ctx.data.online[1] = ana
		ctx.perms.online[1] = true
		Vip.init(ctx)
		Vip.start(ctx)
		return Vip, ctx, ana
	end

	local function notices(ctx: any): { string }
		local list = {}
		for _, sent in ctx.data.sent do
			table.insert(list, sent.options.notice.key)
		end
		return list
	end

	local function target(player: any): any
		return { name = player.Name, userId = player.UserId, player = player }
	end

	t.test("comprar soma 30 dias, e comprar de novo soma mais 30", function()
		local Vip, ctx, ana = setup()
		expect.falsy(Vip.is(ana))
		expect.equal(Vip.salary(ana), 0)
		expect.equal(ctx.purchases.buy(ana, "vip"), true)
		expect.equal(ctx.perms.expires[1].vip, NOW + 30 * DAY)
		expect.truthy(Vip.is(ana))
		expect.equal(ctx.perms.extended[1][4].notice.key, "vip.notice.bought.other")
		ctx.perms.now += 7 * DAY
		ctx.purchases.buy(ana, "vip")
		expect.equal(ctx.perms.expires[1].vip, NOW + 60 * DAY)
		-- O ID da compra vai junto: a mesma compra não soma duas vezes.
		expect.equal(ctx.perms.extended[1][4].id, "compra:compra-1")
		ctx.perms.sendFails = true
		expect.equal(ctx.purchases.buy(ana, "vip"), false)
	end)

	t.test("quanto falta: dias para cima e horas no último dia", function()
		expect.deepEqual({ Rules.left(30 * DAY) }, { "vip.left.days", 30 })
		expect.deepEqual({ Rules.left(1.2 * DAY) }, { "vip.left.days", 2 })
		expect.deepEqual({ Rules.left(DAY) }, { "vip.left.hours", 24 })
		expect.deepEqual({ Rules.left(10) }, { "vip.left.hours", 1 })
	end)

	t.test("avisa uma vez quando faltam 3 dias, de novo só depois de renovar, e quando acaba", function()
		local Vip, ctx, ana = setup()
		ctx.perms.expires[1] = { vip = NOW + 10 * DAY }
		Vip.review(ana)
		expect.deepEqual(notices(ctx), {})
		ctx.perms.now = NOW + 7 * DAY
		Vip.review(ana)
		Vip.review(ana)
		expect.deepEqual(notices(ctx), { "vip.notice.soon" })
		expect.equal(ctx.data.sent[1].options.notice.args.left, "3 dias")
		ctx.purchases.buy(ana, "vip")
		Vip.review(ana)
		ctx.perms.now = NOW + 38 * DAY
		Vip.review(ana)
		expect.deepEqual(notices(ctx), { "vip.notice.soon", "vip.notice.soon" })
		-- Acabou com o jogador fora: o aviso vem quando ele entra.
		ctx.perms.now = NOW + 90 * DAY
		ctx.data.ready:Fire(ana)
		Vip.review(ana)
		expect.deepEqual(notices(ctx), { "vip.notice.soon", "vip.notice.soon", "vip.notice.ended" })
	end)

	t.test("VIP tirado pela staff ou sem fim não gera aviso de que acabou", function()
		local Vip, ctx, ana = setup()
		ctx.perms.expires[1] = { vip = NOW + 10 * DAY }
		Vip.review(ana)
		ctx.perms.expires[1] = {}
		Vip.review(ana)
		ctx.perms.now = NOW + 20 * DAY
		Vip.review(ana)
		ctx.perms.expires[1] = { vip = 0 }
		Vip.review(ana)
		expect.deepEqual(notices(ctx), {})
	end)

	t.test("/vip abre a janela com o que falta, e ela muda quando o VIP muda", function()
		local _, ctx, ana = setup()
		ctx.commands.run(ana, "vip")
		expect.deepEqual(ctx.net.fired[1], { "Open", ana, { days = 30 } })
		ctx.perms.expires[1] = { vip = NOW + 23 * DAY }
		ctx.commands.run(ana, "vip")
		expect.deepEqual(ctx.net.fired[2][3], { left = 23 * DAY, days = 30 })
		ctx.perms.expires[1] = { vip = 0 }
		ctx.perms.changed:Fire(ana)
		expect.deepEqual(ctx.net.fired[3], { "State", ana, { left = 0, days = 30 } })
	end)

	t.test("/vip give soma, avisa o jogador e serve para quem está fora", function()
		local _, ctx, ana = setup()
		local staff = Helpers.fakePlayer({ UserId = 9, Name = "Staff" })
		local reply = ctx.commands.run(staff, "vip give", { target = target(ana), days = 1 })
		expect.equal(#reply, 1)
		expect.equal(reply[1].key, "vip.staff.give")
		expect.equal(ctx.perms.extended[1][4].notice.key, "vip.notice.give.one")
		reply = ctx.commands.run(staff, "vip give", { target = { name = "Bia", userId = 2 }, days = 5 })
		expect.equal(reply[1].args.left, "5 dias")
		expect.equal(reply[2].key, "vip.staff.later")
		expect.equal(ctx.perms.extended[2][4].notice.key, "vip.notice.give.other")
		ctx.perms.expires[2] = { vip = 0 }
		reply = ctx.commands.run(staff, "vip give", { target = { name = "Bia", userId = 2 }, days = 5 })
		expect.equal(reply[1].key, "vip.err.forever")
		ctx.perms.peekFails = true
		reply = ctx.commands.run(staff, "vip give", { target = target(ana), days = 5 })
		expect.equal(reply[1].key, "vip.err.read")
		expect.equal(#ctx.perms.extended, 2)
	end)

	t.test("/vip take tira dias ou tudo, só de quem tem cargo abaixo", function()
		local _, ctx, ana = setup()
		local staff = Helpers.fakePlayer({ UserId = 9, Name = "Staff" })
		local args: any = { target = target(ana), days = 5 }
		expect.equal(ctx.commands.run(staff, "vip take", args)[1].key, "vip.err.rank")
		ctx.perms.ranks[9] = { 80 }
		expect.equal(ctx.commands.run(staff, "vip take", args)[1].key, "vip.err.none")
		ctx.perms.expires[1] = { vip = NOW + 20 * DAY }
		local reply = ctx.commands.run(staff, "vip take", args)
		expect.equal(reply[1].key, "vip.staff.take")
		expect.equal(reply[1].args.left, "15 dias")
		expect.equal(ctx.perms.expires[1].vip, NOW + 15 * DAY)
		-- Mais dias do que ele tem: fica sem VIP.
		args.days = 100
		expect.equal(ctx.commands.run(staff, "vip take", args)[1].key, "vip.staff.taken")
		expect.equal(ctx.perms.expires[1].vip, nil)
		-- Sem fim: só tirando tudo.
		ctx.perms.expires[1] = { vip = 0 }
		expect.equal(ctx.commands.run(staff, "vip take", args)[1].key, "vip.err.forever")
		args.days = nil
		expect.equal(ctx.commands.run(staff, "vip take", args)[1].key, "vip.staff.taken")
		expect.equal(ctx.perms.expires[1].vip, nil)
	end)
end
