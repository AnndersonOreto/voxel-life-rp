--!strict
-- Testes dos avisos da HUD mandados pelo servidor.

local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)

	local function setup()
		local Hud = Helpers.requireFresh(script.Parent)
		local sent: { any } = {}
		local ana, bia = Helpers.fakePlayer({ Name = "Ana" }), Helpers.fakePlayer({ Name = "Bia" })
		local hud = Hud.new({
			log = {} :: any,
			text = function(player: any, key: string, args: any): string
				return `{player.Name}:{key}:{if args then args.name else "-"}`
			end,
			send = function(remote: string, player: any, ...: any)
				table.insert(sent, { remote, player, ... })
			end,
			players = function()
				return { ana, bia }
			end,
		})
		return hud.forModule("Taxi"), sent, ana, bia
	end

	t.describe("ctx.hud no servidor", function()
		-- Cada jogador recebe no idioma dele, com o módulo como dono.
		t.test("manda o aviso para um jogador", function()
			local hud, sent, ana = setup()
			hud.label(ana, "centro", "taxi.start", { name = "Leo" }, { sub = "taxi.sub", seconds = 5 })
			expect.equal(#sent, 1)
			expect.equal(sent[1][1], "Label")
			expect.equal(sent[1][2], ana)
			expect.equal(sent[1][3], "centro")
			expect.equal(sent[1][4], "Taxi")
			expect.equal(sent[1][5], "Ana:taxi.start:Leo")
			expect.equal(sent[1][6].sub, "Ana:taxi.sub:Leo")
			expect.equal(sent[1][6].seconds, 5)
		end)

		-- Sem jogador: todos deste servidor.
		t.test("manda para todos e tira de todos", function()
			local hud, sent, _, bia = setup()
			hud.label(nil, "baixo", "taxi.start")
			expect.equal(#sent, 2)
			expect.equal(sent[2][5], "Bia:taxi.start:-")
			hud.clear(nil, "baixo")
			expect.equal(sent[4][1], "ClearLabel")
			expect.equal(sent[4][2], bia)
		end)

		-- Erro de quem escreveu o módulo aparece na hora.
		t.test("recusa lugar desconhecido", function()
			local hud, sent, ana = setup()
			expect.throws(function()
				hud.label(ana, "topo", "taxi.start")
			end)
			expect.equal(#sent, 0)
		end)
	end)
end
