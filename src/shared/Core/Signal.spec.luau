--!strict
-- Testes dos eventos públicos dos módulos.

local Signal = require(script.Parent.Signal)

return function(t)
	local expect = t.expect

	-- Todos os ouvintes recebem os valores disparados.
	t.test("entrega os valores a todos", function()
		local signal = Signal.new()
		local received = {}
		signal:Connect(function(a, b)
			table.insert(received, a + b)
		end)
		signal:Connect(function(a, b)
			table.insert(received, a * b)
		end)
		signal:Fire(2, 3)
		table.sort(received)
		expect.deepEqual(received, { 5, 6 })
	end)

	-- Depois de desconectado, o ouvinte não recebe mais nada.
	t.test("Disconnect para de entregar", function()
		local signal = Signal.new()
		local count = 0
		local connection = signal:Connect(function()
			count += 1
		end)
		signal:Fire()
		connection:Disconnect()
		signal:Fire()
		expect.equal(count, 1)
		expect.falsy(connection.Connected)
	end)

	-- Once recebe só o primeiro disparo.
	t.test("Once recebe uma vez", function()
		local signal = Signal.new()
		local count = 0
		signal:Once(function()
			count += 1
		end)
		signal:Fire()
		signal:Fire()
		expect.equal(count, 1)
	end)

	-- Um ouvinte que para (yield) não atrasa os outros: cada um roda na sua thread.
	t.test("ouvinte que espera não bloqueia os outros", function()
		local signal = Signal.new()
		local reached = false
		signal:Connect(function()
			task.wait(1)
		end)
		signal:Connect(function()
			reached = true
		end)
		signal:Fire()
		expect.truthy(reached)
	end)

	-- Wait devolve os valores do próximo disparo.
	t.test("Wait devolve o próximo disparo", function()
		local signal = Signal.new()
		task.defer(function()
			signal:Fire("ok")
		end)
		expect.equal(signal:Wait(), "ok")
	end)
end
