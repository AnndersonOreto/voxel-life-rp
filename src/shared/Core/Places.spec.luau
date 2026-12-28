--!strict
-- Testes do lugar dos pontos mudado no jogo e das contas das setas (VOX-127).

local GizmoMath = require(script.Parent.GizmoMath)
local Places = require(script.Parent.Places)

return function(t: any)
	local expect = t.expect
	local WHO = { id = 10, name = "Staff" }

	t.test("lugar e CFrame vão e voltam", function()
		local place = { x = 12.5, y = 3, z = -40.25, yaw = 135 }
		expect.truthy(Places.same(Places.fromCFrame(Places.toCFrame(place)), place))
		expect.truthy(Places.same({ x = 0, y = 0, z = 0, yaw = 180 }, { x = 0, y = 0, z = 0, yaw = -180 }))
		expect.falsy(Places.same(place, { x = 12.5, y = 3, z = -40.25, yaw = 140 }))
		expect.truthy(Places.same(nil, nil))
		expect.falsy(Places.same(place, nil))
	end)

	t.test("clean recusa o que não é lugar", function()
		expect.equal(Places.clean("x"), nil)
		expect.equal(Places.clean({ x = 1, y = 2, z = 3 }), nil)
		expect.equal(Places.clean({ x = 0 / 0, y = 2, z = 3, yaw = 0 }), nil)
		expect.equal(Places.clean({ x = math.huge, y = 2, z = 3, yaw = 0 }), nil)
		expect.equal(Places.clean({ x = Places.REACH + 1, y = 2, z = 3, yaw = 0 }), nil)
		expect.equal(Places.clean({ x = 0, y = Places.LOW - 1, z = 3, yaw = 0 }), nil)
		local place: any = Places.clean({ x = 1.004, y = 2, z = 3, yaw = 540, extra = "a" })
		expect.near(place.x, 1, 0.001)
		expect.near(math.abs(place.yaw), 180, 0.001)
		expect.equal(place.extra, nil)
	end)

	t.test("escreve, guarda o antes e desfaz só a última", function()
		local doc = Places.read(nil)
		local at = { x = 1, y = 2, z = 3, yaw = 0 }
		Places.write(doc, { { id = "a", module = "M", kind = "k", after = { at = at } } }, WHO, 100)
		local second = Places.write(doc, {
			{ id = "a", module = "M", kind = "k", after = { gone = true } },
			{ id = "b", module = "M", kind = "k", after = { at = at, made = { module = "M", kind = "k" } } },
		}, WHO, 200)
		expect.equal(second.n, 2)
		expect.equal(Places.madeCount(doc), 1)
		expect.equal(Places.undo(doc, 1), nil)
		expect.truthy(Places.undo(doc, 2))
		expect.equal(doc.points.b, nil)
		expect.equal(doc.points.a.gone, nil)
		expect.equal((doc.points.a.at :: any).x, 1)
		expect.truthy(Places.undo(doc, 1))
		expect.equal(next(doc.points), nil)
		expect.equal(doc.seq, 2) -- o número não volta: um id criado nunca se repete
	end)

	t.test("o histórico tem limite e o banco estragado não quebra", function()
		local doc = Places.read(nil)
		for index = 1, Places.HISTORY + 5 do
			Places.write(doc, { { id = "a", module = "M", kind = "k", after = { gone = true } } }, WHO, index)
		end
		expect.equal(#doc.history, Places.HISTORY)
		local read = Places.read({ points = { a = "lixo", b = { at = { x = "1" } }, c = { gone = true } }, seq = "x" })
		expect.equal(read.points.a, nil)
		expect.equal(read.points.b, nil)
		expect.equal(read.points.c.gone, true)
		expect.equal(read.seq, 0)
	end)

	t.test("as setas acham o lugar do mouse", function()
		local eye = Vector3.new(5, 10, 20)
		local target = Vector3.new(7, 0, 0)
		expect.near(GizmoMath.along(Vector3.zero, Vector3.xAxis, eye, target - eye) :: number, 7, 0.01)
		expect.equal(GizmoMath.along(Vector3.zero, Vector3.xAxis, Vector3.new(-9, 0, 0), Vector3.xAxis), nil)
		local floor = GizmoMath.onFloor(0, eye, target - eye) :: Vector3
		expect.near((floor - target).Magnitude, 0, 0.01)
		expect.equal(GizmoMath.onFloor(0, eye, Vector3.yAxis), nil)
		expect.near(GizmoMath.toSegment(Vector2.new(5, 3), Vector2.zero, Vector2.new(10, 0)), 3, 0.001)
		expect.near(GizmoMath.toSegment(Vector2.new(13, 4), Vector2.zero, Vector2.new(10, 0)), 5, 0.001)
	end)

	t.test("o giro aponta para onde o CFrame olha", function()
		for _, yaw in { 0, 45, 90, -120 } do
			local look = Places.toCFrame({ x = 0, y = 0, z = 0, yaw = yaw }).LookVector
			expect.near(GizmoMath.yawTo(Vector3.zero, look), yaw, 0.01)
		end
	end)
end
