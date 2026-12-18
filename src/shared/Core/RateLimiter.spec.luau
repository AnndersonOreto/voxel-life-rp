--!strict
-- Testes do limite de chamadas por jogador.

local ServerStorage = game:GetService("ServerStorage")

local RateLimiter = require(script.Parent.RateLimiter)

return function(t)
	local expect = t.expect
	local Clock = require(ServerStorage.Tests.Mocks.Clock)

	-- Aceita até o limite e recusa o resto.
	t.test("aceita até o limite", function()
		local clock = Clock.new()
		local limiter = RateLimiter.new(3, 10, clock.now)
		local allowed = 0
		for _ = 1, 5 do
			if limiter:allow("ana") then
				allowed += 1
			end
		end
		expect.equal(allowed, 3)
	end)

	-- As fichas voltam com o tempo: 3 a cada 10 s = 1 a cada 3,33 s.
	t.test("devolve fichas com o tempo", function()
		local clock = Clock.new()
		local limiter = RateLimiter.new(3, 10, clock.now)
		for _ = 1, 3 do
			limiter:allow("ana")
		end
		clock.advance(10 / 3)
		expect.truthy(limiter:allow("ana"))
		expect.falsy(limiter:allow("ana"))
	end)

	-- Esperar muito não acumula mais fichas que o limite.
	t.test("não acumula acima do limite", function()
		local clock = Clock.new()
		local limiter = RateLimiter.new(2, 1, clock.now)
		clock.advance(1000)
		expect.truthy(limiter:allow("ana"))
		expect.truthy(limiter:allow("ana"))
		expect.falsy(limiter:allow("ana"))
	end)

	-- Cada jogador tem o seu limite.
	t.test("separa jogadores", function()
		local clock = Clock.new()
		local limiter = RateLimiter.new(1, 10, clock.now)
		expect.truthy(limiter:allow("ana"))
		expect.truthy(limiter:allow("bia"))
		expect.falsy(limiter:allow("ana"))
	end)

	-- Esquecer um jogador (ao sair) zera o limite dele.
	t.test("forget recomeça o jogador", function()
		local clock = Clock.new()
		local limiter = RateLimiter.new(1, 10, clock.now)
		limiter:allow("ana")
		limiter:forget("ana")
		expect.truthy(limiter:allow("ana"))
	end)

	-- Limite zero ou negativo é erro de configuração.
	t.test("recusa limite inválido", function()
		expect.throws(function()
			RateLimiter.new(0, 10)
		end)
	end)
end
