--!strict
-- Teste do Keys: um toque chama uma vez, mesmo com o Pressed repetido pelo Roblox.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

return function(t)
	local Keys = require(ReplicatedStorage.Shared.Core.Keys)
	local Signal = require(ReplicatedStorage.Shared.Core.Signal)

	t.describe("Keys.pressed", function()
		t.test("repetição sem soltar não conta; soltar libera", function()
			local action = { Pressed = Signal.new(), Released = Signal.new() }
			local count = 0
			Keys.pressed(action, function()
				count += 1
			end)
			action.Pressed:Fire()
			action.Pressed:Fire()
			task.wait()
			t.expect.equal(count, 1)
			action.Released:Fire()
			action.Pressed:Fire()
			task.wait()
			t.expect.equal(count, 2)
		end)
	end)

	t.describe("Keys.mount", function()
		t.test("o contexto fica fora do jogador, senão o servidor recebe as ações da tela", function()
			local context = Keys.context("TesteDoKeys")
			Keys.mount(context)
			local where = context.Parent
			context:Destroy()
			t.expect.equal(where, ReplicatedStorage)
		end)
	end)
end
