--!strict
-- Testes da conferência de movimento.

local Movement = require(script.Parent.Movement)

return function(t)
	local expect = t.expect

	local function at(x: number, y: number, z: number, time: number): Movement.Sample
		return { position = Vector3.new(x, y, z), time = time }
	end

	local walk = Movement.limits(16, false)

	t.test("andar e correr normal passa", function()
		expect.equal(Movement.check(at(0, 0, 0, 0), at(4, 0, 0, 0.25), walk), nil)
		expect.equal(Movement.check(at(0, 0, 0, 0), at(7, 0, 0, 0.25), walk), nil)
	end)

	t.test("cair rápido não conta", function()
		expect.equal(Movement.check(at(0, 500, 0, 0), at(0, 0, 0, 0.25), walk), nil)
	end)

	t.test("rápido demais vira speed", function()
		local kind, detail = Movement.check(at(0, 0, 0, 0), at(20, 0, 0, 0.25), walk)
		expect.equal(kind, "speed")
		expect.contains(detail :: string, "80 studs/s")
	end)

	t.test("salto grande numa amostra vira teleporte", function()
		local kind = Movement.check(at(0, 0, 0, 0), at(0, 0, 400, 0.25), walk)
		expect.equal(kind, "teleport")
	end)

	t.test("sentado num veículo aceita bem mais", function()
		local car = Movement.limits(16, true)
		expect.equal(Movement.check(at(0, 0, 0, 0), at(30, 0, 0, 0.25), car), nil)
		expect.equal(Movement.check(at(0, 0, 0, 0), at(100, 0, 0, 0.25), car), "speed")
	end)

	t.test("limite acompanha a velocidade de caminhada", function()
		expect.equal(Movement.limits(30, false).maxSpeed, 30 * Movement.WALK_MARGIN + Movement.WALK_SLACK)
		expect.equal(Movement.limits(0, false).maxSpeed, 16 * Movement.WALK_MARGIN + Movement.WALK_SLACK)
	end)
end
