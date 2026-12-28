--!strict
-- Teste do servidor da lista de jogadores: só guarda um aparelho que existe.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local manifest = require(ReplicatedStorage.Modules.PlayerList) :: any

	t.test("guarda o aparelho e recusa o que não existe", function()
		local PlayerList = Helpers.requireFresh(script.Parent)
		local saved: { [string]: any } = {}
		PlayerList.services = {
			setAttribute = function(_player: any, name: string, value: any)
				saved[name] = value
			end,
		}
		local ctx: any = Helpers.makeContext(manifest)
		PlayerList.init(ctx)
		local ana = Helpers.fakePlayer({ UserId = 1, Name = "Ana" })
		ctx.net.listeners.Device(ana, "geladeira")
		expect.equal(saved.Device, nil)
		ctx.net.listeners.Device(ana, "phone")
		expect.equal(saved.Device, "phone")
		ctx.net.listeners.Device(ana, "pc")
		expect.equal(saved.Device, "pc")
	end)
end
