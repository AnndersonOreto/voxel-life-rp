--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Helpers = require(game:GetService("ServerStorage").Tests.Helpers)
local Rules = require(ReplicatedStorage.Modules.Phone.Rules)
local manifest = require(ReplicatedStorage.Modules.Phone)

local function start(): (any, any)
	local Phone = Helpers.requireFresh(script.Parent)
	local player = Helpers.fakePlayer({ UserId = 7, Name = "Ana", Language = "pt-br" })
	local ctx: any = Helpers.makeContext(manifest)
	Phone.init(ctx)
	ctx.data.online[player.UserId] = player
	return ctx, player
end

return function(t: any)
	local expect = t.expect

	t.describe("configurações do celular", function()
		t.test("só vale o que existe, do tipo certo e dentro dos limites", function()
			expect.equal(Rules.clean("sound", 40.4), 40)
			expect.equal(Rules.clean("sound", 101), nil)
			expect.equal(Rules.clean("sound", -1), nil)
			expect.equal(Rules.clean("sound", 0 / 0), nil)
			expect.equal(Rules.clean("sound", "alto"), nil)
			expect.equal(Rules.clean("notify", false), false)
			expect.equal(Rules.clean("notify", 1), nil)
			expect.equal(Rules.clean("language", "en"), nil)
			expect.equal(Rules.clean("outra", true), nil)
		end)

		t.test("a data nos dois idiomas", function()
			local day = DateTime.fromLocalTime(2026, 12, 27, 12)
			expect.equal(Rules.date(day, "pt-br"), "Domingo, 27 de dezembro")
			expect.equal(Rules.date(day, "en"), "Sunday, December 27")
		end)
	end)

	t.describe("Phone no servidor", function()
		t.test("o que o jogador muda fica salvo para todas as cidades", function()
			local ctx, player = start()
			ctx.net.listeners.Set(player, "sound", 30)
			ctx.net.listeners.Set(player, "notify", false)
			ctx.net.listeners.Set(player, "sound", 500)
			ctx.net.listeners.Set(player, "language", "xx")
			local saved = ctx.data.global(player)
			expect.equal(saved.sound, 30)
			expect.equal(saved.notify, false)
			expect.equal(saved.notifySound, true)
			expect.equal(saved.language, "")
		end)

		t.test("trocar o idioma grava; ao voltar, ele entra no idioma escolhido", function()
			local ctx, player = start()
			ctx.setLanguage(player, "en")
			expect.equal(ctx.data.global(player).language, "en")
			player.Language = "pt-br" -- entrou de novo: o Roblox diz o idioma da conta
			ctx.data.ready:Fire(player)
			expect.equal(player.Language, "en")
			local last = ctx.net.fired[#ctx.net.fired]
			expect.equal(last[1], "State")
			expect.equal(last[3].sound, 100)
		end)

		t.test("abrir e guardar aparece para os outros", function()
			local Phone = Helpers.requireFresh(script.Parent)
			local player = Helpers.fakePlayer({ UserId = 7 })
			local ctx: any = Helpers.makeContext(manifest)
			local held = {}
			Phone.services = {
				hold = function(who: any, on: boolean)
					table.insert(held, { who.UserId, on })
				end,
			}
			Phone.init(ctx)
			ctx.net.listeners.Hold(player, true)
			ctx.net.listeners.Hold(player, false)
			expect.deepEqual(held, { { 7, true }, { 7, false } })
		end)

		t.test("quem nunca escolheu segue o idioma da conta", function()
			local ctx, player = start()
			ctx.data.ready:Fire(player)
			expect.equal(player.Language, "pt-br")
			expect.equal(ctx.data.global(player).language, "")
		end)
	end)
end
