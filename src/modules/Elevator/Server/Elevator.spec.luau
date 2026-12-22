--!strict
-- Testes do Elevator: ciclo da porta, viagem levando quem está dentro, ordem das paradas,
-- porta com alguém no vão, ligar e desligar, e o comando /elevator.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Layout = require(ReplicatedStorage.Modules.Elevator.Layout)
	local manifest = require(ReplicatedStorage.Modules.Elevator)

	local ALTURA = 20 -- entre os andares do teste

	local function part(parent: Instance, name: string, cf: CFrame, size: Vector3): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = size
		p.CFrame = cf
		p.Parent = parent
		return p
	end

	-- Um elevador mínimo de `count` andares; o térreo é o 2º.
	local function fakeLift(count: number): Model
		local model = Instance.new("Model")
		model:SetAttribute(Layout.LABEL, "Teste")
		for i = 1, count do
			local floor = Instance.new("Model")
			floor.Name = Layout.FLOOR
			local center = CFrame.new(0, (i - 1) * ALTURA, 0)
			floor:SetAttribute(Layout.ORDER, i)
			floor:SetAttribute(Layout.LABEL, `Andar {i}`)
			floor:SetAttribute(Layout.SHORT, if i == 2 then "T" else tostring(i))
			floor:SetAttribute(Layout.CENTER, center)
			floor:SetAttribute(Layout.SIZE, Vector3.new(7, 9, 6))
			for _, side in { -1, 1 } do
				local closed = center * CFrame.new(side * 1.25, 4, -3)
				local leaf = part(floor, Layout.LEAF, closed, Vector3.new(2.5, 8, 0.3))
				leaf:SetAttribute(Layout.CLOSED, closed)
				leaf:SetAttribute(Layout.WIDTH, 2.5)
				leaf:SetAttribute(Layout.SIDE, side)
			end
			part(floor, Layout.CALL, center * CFrame.new(4, 4, -4), Vector3.one)
			for k = 1, count do
				local button = part(floor, Layout.BUTTON, center * CFrame.new(3, k, 0), Vector3.one)
				button:SetAttribute(Layout.TARGET, k)
			end
			local display = part(floor, Layout.DISPLAY, center * CFrame.new(0, 8, -3), Vector3.one)
			local gui = Instance.new("SurfaceGui")
			Instance.new("TextLabel").Parent = gui
			gui.Parent = display
			floor.Parent = model
		end
		return model
	end

	local function setup(count: number)
		local Elevator = Helpers.requireFresh(script.Parent)
		local ctx = Helpers.makeContext(manifest)
		Elevator.init(ctx)
		local riders: { any } = {}
		Elevator.riders = function()
			return riders
		end
		Elevator.move = function(player: any, from: CFrame, to: CFrame)
			for _, rider in riders do
				if rider.player == player then
					rider.position = to * from:PointToObjectSpace(rider.position)
				end
			end
		end
		local model = fakeLift(count)
		local lift = Elevator.attach(model)
		return Elevator, ctx, lift, riders, model
	end

	-- Avança o tempo e devolve os andares em que a porta abriu.
	local function run(Elevator: any, lift: any, seconds: number): { number }
		local stops = {}
		local before = lift.state
		for _ = 1, math.ceil(seconds / 0.1) do
			Elevator.step(lift, 0.1)
			if lift.state == "opening" and before ~= "opening" then
				table.insert(stops, lift.at)
			end
			before = lift.state
		end
		return stops
	end

	t.test("começa no térreo, fechado; chamado ali mesmo, abre e fecha sozinho", function()
		local Elevator, ctx, lift, _, model = setup(3)
		expect.equal(lift.at, 2)
		expect.equal(lift.state, "closed")
		local leaf = lift.floors[2].leaves[1]
		expect.truthy(Elevator.request(lift, 2))
		run(Elevator, lift, ctx.config.doorSeconds + 0.3)
		expect.equal(lift.state, "open")
		expect.truthy(leaf.part.Size.X < 0.3)
		run(Elevator, lift, ctx.config.openSeconds + ctx.config.doorSeconds + 0.5)
		expect.equal(lift.state, "closed")
		expect.near(leaf.part.Size.X, 2.5, 1e-3)
		expect.near((leaf.part.Position - leaf.closed.Position).Magnitude, 0, 1e-3)
		model:Destroy()
	end)

	t.test("leva quem está dentro, na mesma posição, e deixa quem está fora", function()
		local Elevator, ctx, lift, riders, model = setup(4)
		local dentro = { player = {}, position = Vector3.new(1, ALTURA + 3, 1) }
		local fora = { player = {}, position = Vector3.new(0, ALTURA + 3, -8) }
		table.insert(riders, dentro)
		table.insert(riders, fora)
		Elevator.request(lift, 4)
		run(Elevator, lift, 2 * ctx.config.floorSeconds + 0.5)
		expect.equal(lift.at, 4)
		expect.near((dentro.position - Vector3.new(1, 3 * ALTURA + 3, 1)).Magnitude, 0, 1e-3)
		expect.near((fora.position - Vector3.new(0, ALTURA + 3, -8)).Magnitude, 0, 1e-3)
		model:Destroy()
	end)

	t.test("atende primeiro quem está no caminho, depois o outro lado", function()
		local Elevator, _, lift, _, model = setup(5)
		Elevator.request(lift, 1)
		Elevator.request(lift, 5)
		Elevator.request(lift, 3)
		local stops = run(Elevator, lift, 60)
		expect.equal(table.concat(stops, ","), "3,5,1")
		expect.equal(next(lift.requests), nil)
		model:Destroy()
	end)

	t.test("a porta não fecha com alguém no vão", function()
		local Elevator, ctx, lift, riders, model = setup(3)
		local parado = { player = {}, position = Vector3.new(0, ALTURA + 3, -3) }
		table.insert(riders, parado)
		Elevator.request(lift, 2)
		run(Elevator, lift, ctx.config.openSeconds * 3)
		expect.equal(lift.state, "open")
		parado.position = Vector3.new(0, ALTURA + 3, -10)
		run(Elevator, lift, 0.2)
		expect.equal(lift.state, "closing")
		-- entrou alguém enquanto fechava: reabre
		parado.position = Vector3.new(0, ALTURA + 3, -3)
		run(Elevator, lift, 0.1)
		expect.equal(lift.state, "opening")
		model:Destroy()
	end)

	t.test("andar que não existe é recusado, e modelo com um andar só não é elevador", function()
		local Elevator, _, lift, _, model = setup(3)
		expect.falsy(Elevator.request(lift, 9))
		local pequeno = fakeLift(1)
		expect.equal(Elevator.attach(pequeno), nil)
		pequeno:Destroy()
		model:Destroy()
	end)

	t.test("/elevator off termina a viagem e deixa a porta aberta; on volta a funcionar", function()
		local Elevator, ctx, lift, _, model = setup(4)
		local staff = Helpers.fakePlayer()
		Elevator.request(lift, 3)
		Elevator.request(lift, 4)
		run(Elevator, lift, 0.3)
		expect.equal(lift.state, "moving")
		ctx.commands.run(staff, "elevator off")
		expect.falsy(Elevator.isEnabled())
		run(Elevator, lift, 40)
		expect.equal(lift.at, 3)
		expect.equal(lift.state, "open")
		expect.falsy(Elevator.request(lift, 1))
		ctx.commands.run(staff, "elevator on")
		expect.truthy(Elevator.request(lift, 1))
		run(Elevator, lift, 20)
		expect.equal(lift.at, 1)
		model:Destroy()
	end)
end
