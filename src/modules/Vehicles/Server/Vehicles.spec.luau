--!strict
-- Testes dos veículos: a física simulada em contas (reta, ladeira, freio, curva) e as regras do servidor.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Gears = require(ReplicatedStorage.Modules.Vehicles.Gears)
	local Models = require(ReplicatedStorage.Modules.Vehicles.Models)
	local Physics = require(ReplicatedStorage.Modules.Vehicles.Physics)
	local Rules = require(ReplicatedStorage.Modules.Vehicles.Rules)
	local Siren = require(ReplicatedStorage.Modules.Vehicles.Siren)
	local manifest = require(ReplicatedStorage.Modules.Vehicles)

	local DT, SUB, GRAVITY = 1 / 30, 8, 196.2

	-- Um carro numa ladeira infinita, com a frente para cima dela. O motor do Roblox faz passos
	-- menores com a mesma força, e a conta daqui também.
	local function world(model: Models.Model, degrees: number, turned: number?)
		local tilt = CFrame.Angles(math.rad(degrees), 0, 0)
		local normal = tilt.UpVector
		local size, offset = Rules.box(model)
		local mass = size.X * size.Y * size.Z * model.density
		local inertia = Vector3.new(size.Y ^ 2 + size.Z ^ 2, size.X ^ 2 + size.Z ^ 2, size.X ^ 2 + size.Y ^ 2)
			* mass
			/ 12
		local car = {
			cf = tilt * CFrame.Angles(0, turned or 0, 0) * offset,
			velocity = Vector3.zero,
			angular = Vector3.zero,
			angle = 0,
			grounded = 0,
			rest = nil :: Vector3?,
		}
		function car.look(): Vector3
			return car.cf.LookVector
		end
		function car.speed(): number
			return car.velocity:Dot(car.cf.LookVector)
		end
		function car.run(seconds: number, gas: number, wish: number?, hand: boolean?)
			for _ = 1, math.floor(seconds / DT + 0.5) do
				car.angle = Physics.steer(model, car.angle, wish or 0, car.speed(), DT)
				local force, torque, grounded = Physics.step(
					model,
					{
						base = car.cf * offset:Inverse(),
						center = car.cf.Position,
						velocity = car.velocity,
						angular = car.angular,
						mass = mass,
						gravity = GRAVITY,
					},
					{
						gas = gas,
						hand = hand == true,
						angle = car.angle,
						rest = if car.rest then car.rest - car.cf.Position else nil,
					},
					DT,
					function(from, direction)
						local along = -direction.Unit:Dot(normal)
						local distance = from:Dot(normal) / along
						if along <= 0 or distance > direction.Magnitude or distance < 0 then
							return nil, nil
						end
						return distance, normal
					end
				)
				car.grounded = grounded
				local h = DT / SUB
				for _ = 1, SUB do
					car.velocity += (force / mass - Vector3.yAxis * GRAVITY) * h
					local spin = car.cf:VectorToObjectSpace(torque) / inertia
					car.angular += car.cf:VectorToWorldSpace(spin) * h
					local step = car.angular * h
					local turn = if step.Magnitude > 1e-9
						then CFrame.fromAxisAngle(step.Unit, step.Magnitude)
						else CFrame.identity
					car.cf = CFrame.new(car.cf.Position + car.velocity * h) * turn * car.cf.Rotation
				end
			end
		end
		return car
	end

	for _, model in Models.LIST do
		t.describe(`física: {model.name}`, function()
			t.test("parado, fica parado e de rodas no chão", function()
				local car = world(model, 0)
				car.run(1, 0) -- assenta na mola
				local from = car.cf.Position
				car.run(4, 0)
				expect.near((car.cf.Position - from).Magnitude, 0, 0.1)
				expect.near(car.velocity.Magnitude, 0, 0.05)
				expect.equal(car.grounded, 4)
			end)
			t.test("no plano, chega perto da máxima e não passa", function()
				local car = world(model, 0)
				car.run(14, 1)
				expect.truthy(car.speed() > model.topSpeed * 0.93, car.speed())
				expect.truthy(car.speed() < model.topSpeed * 1.03, car.speed())
			end)
			t.test("a ré anda e tem limite", function()
				local car = world(model, 0)
				car.run(4, -1)
				expect.near(car.speed(), -model.reverseSpeed, 3)
			end)
			-- A rua mais íngreme do mapa tem 13 graus.
			for _, degrees in { 8, 13, 20 } do
				t.test(`sobe {degrees} graus, saindo parado no meio`, function()
					local car = world(model, degrees)
					car.run(1, 0)
					local from = car.cf.Position
					car.run(3, 1)
					local climbed = (car.cf.Position - from).Y
					expect.truthy(climbed > 40 * math.sin(math.rad(degrees)), `subiu {climbed}`)
					expect.truthy(car.speed() > model.topSpeed * 0.4, car.speed())
					expect.truthy(car.grounded >= 3)
				end)
			end
			t.test("solto na ladeira de 13 graus, não desce sozinho", function()
				for _, turned in { 0, math.pi / 2, math.pi, 0.7 } do
					local car = world(model, 13, turned)
					car.run(1, 0)
					local from = car.cf.Position
					car.run(6, 0)
					expect.near((car.cf.Position - from).Magnitude, 0, 0.6, `virado {turned}`)
				end
			end)
			t.test("descendo, freia e para", function()
				local car = world(model, 13, math.pi)
				car.run(3, 1)
				expect.truthy(car.speed() > 40)
				car.run(3, -0.01)
				car.run(3, 0)
				local car2 = world(model, 13, math.pi)
				car2.run(3, 1)
				for _ = 1, 90 do
					if car2.speed() < 2 then
						break
					end
					car2.run(DT, -1)
				end
				expect.truthy(car2.speed() < 2, car2.speed())
			end)
			t.test("solto na descida, perde velocidade até parar", function()
				local car = world(model, 15, math.pi)
				car.run(1.5, 1)
				local before = car.speed()
				car.run(2, 0)
				expect.truthy(car.speed() < before - 4, `{before} e depois {car.speed()}`)
				car.run(14, 0)
				expect.near(car.speed(), 0, 0.2)
			end)
			t.test("acelerando na descida, não passa muito da máxima", function()
				local car = world(model, 15, math.pi)
				car.run(12, 1)
				expect.truthy(car.speed() < model.topSpeed * 1.08, car.speed())
			end)
			t.test("parado, volta ao lugar em que parou", function()
				local car = world(model, 8, 0.4)
				car.run(1, 0)
				car.rest = car.cf.Position + car.look() * 0.3 + car.cf.RightVector * 0.3
				local rest = car.rest
				car.run(4, 0)
				expect.near((car.cf.Position - rest).Magnitude, 0, 0.1)
			end)
			t.test("na máxima, volante todo virado não capota", function()
				local car = world(model, 0)
				car.run(10, 1)
				local worst = 1
				for index = 1, 120 do
					car.run(DT, 1, if index % 60 < 30 then 1 else -1)
					worst = math.min(worst, car.cf.UpVector.Y)
				end
				expect.truthy(worst > 0.9, worst)
			end)
			t.test("faz a curva para o lado do volante", function()
				local car = world(model, 0)
				car.run(1.5, 1)
				car.run(0.6, 0.3, 1)
				expect.truthy(car.look().X > 0.5, car.look().X)
			end)
			t.test("o freio de mão faz a traseira escorregar", function()
				local function slip(hand: boolean): number
					local car = world(model, 0)
					car.run(3, 1)
					local worst = 0
					for _ = 1, 30 do
						car.run(DT, 0, 1, hand)
						worst = math.max(worst, math.abs(car.velocity:Dot(car.cf.RightVector)))
					end
					return worst
				end
				expect.truthy(slip(true) > slip(false) * 1.5, `{slip(true)} contra {slip(false)}`)
			end)
		end)
	end

	t.describe("regras", function()
		t.test("o dano cresce com a velocidade", function()
			expect.equal(Rules.damage(10, 22, 80), 0)
			expect.equal(Rules.damage(22, 22, 80), 0)
			expect.truthy(Rules.damage(30, 22, 80) >= 10)
			expect.truthy(Rules.damage(50, 22, 80) < Rules.damage(70, 22, 80))
			expect.equal(Rules.damage(200, 22, 80), 100)
		end)
		t.test("o painel mostra a velocidade que se sente", function()
			expect.equal(Rules.kmh(0), 0)
			expect.near(Rules.kmh(50), 60, 1)
			expect.near(Rules.kmh(70), 100, 1)
			expect.equal(Rules.kmh(-90), Rules.kmh(90))
			for speed = 1, 160 do
				expect.truthy(Rules.kmh(speed) >= Rules.kmh(speed - 1), speed)
			end
		end)
		t.test("o volante vira menos quanto mais rápido", function()
			local model = Models.LIST[1]
			expect.near(Physics.limit(model, 0), math.rad(model.steer), 1e-6)
			expect.truthy(Physics.limit(model, model.topSpeed) < math.rad(10))
		end)
	end)

	t.describe("luzes da viatura", function()
		t.test("todo padrão tem as lâmpadas certas e acende os dois lados", function()
			for index, pattern in Siren.PATTERNS do
				local red, blue = false, false
				for step, lamps in pattern.steps do
					expect.equal(#lamps[1], 4)
					expect.equal(#lamps[2], 10)
					local now, _, _, left, right = Siren.step(index, (step - 0.5) * pattern.beat)
					expect.equal(now, step)
					red, blue = red or left, blue or right
				end
				expect.truthy(red and blue, `padrão {index}`)
			end
		end)
		t.test("o padrão dá a volta, e um valor estranho vira o primeiro", function()
			local last = #Siren.PATTERNS
			expect.equal(Siren.turn(nil, 1), 2)
			expect.equal(Siren.turn(1, -1), last)
			expect.equal(Siren.turn(last, 1), 1)
			expect.equal(Siren.pattern(99), 1)
			expect.equal(Siren.pattern("x"), 1)
		end)
	end)

	t.describe("marchas", function()
		local spec = { topSpeed = 70, reverseSpeed = 20 }
		t.test("parado é N, de ré é R", function()
			expect.equal(Gears.name((Gears.step(0, 0, 0, spec))), "N")
			expect.equal(Gears.name((Gears.step(0, 0, -1, spec))), "R")
			expect.equal(Gears.name((Gears.step(1, -10, -1, spec))), "R")
		end)
		t.test("sobe uma de cada vez até a última e desce até a primeira", function()
			local gear, last = 0, 0
			for speed = 1, spec.topSpeed do
				local revs
				gear, revs = Gears.step(gear, speed, 1, spec)
				expect.truthy(gear == last or gear == last + 1, `{last} para {gear}`)
				expect.truthy(revs >= Gears.IDLE and revs <= 1, revs)
				last = gear
			end
			expect.equal(gear, #Gears.TOPS)
			for speed = spec.topSpeed, 1, -1 do
				gear = Gears.step(gear, speed, 0, spec)
			end
			expect.equal(gear, 1)
		end)
		t.test("em velocidade constante, não fica trocando", function()
			for speed = 1, spec.topSpeed do
				local gear = Gears.step(1, speed, 1, spec)
				expect.equal((Gears.step(gear, speed, 1, spec)), gear)
			end
		end)
	end)

	t.describe("servidor", function()
		local AT = CFrame.new(0, 6000, 0) -- longe da cidade
		local function setup(config: any?)
			local Vehicles = Helpers.requireFresh(script.Parent)
			local ctx = Helpers.makeContext(manifest)
			for key, value in config or {} do
				ctx.config[key] = value
			end
			Vehicles.init(ctx)
			return Vehicles, ctx
		end
		local function person(at: Vector3)
			local character = Instance.new("Model")
			local root = Instance.new("Part")
			root.Name = "HumanoidRootPart"
			root.Size = Vector3.new(2, 2, 1)
			root.Anchored = true
			root.Position = at
			root.Parent = character
			local humanoid = Instance.new("Humanoid")
			humanoid.Parent = character
			character.PrimaryPart = root
			character.Parent = workspace
			return Helpers.fakePlayer({ Character = character }), humanoid, character
		end

		t.test("o carro nasce preso, com os bancos e um motorista só", function()
			local Vehicles = setup()
			local chassis = Vehicles.spawn("patroller", AT)
			expect.truthy(chassis.Anchored)
			local drivers, seats = 0, 0
			for _, item in chassis.Parent:GetChildren() do
				if item:GetAttribute(Rules.SEAT) then
					seats += 1
					drivers += if item:IsA("VehicleSeat") then 1 else 0
					expect.falsy(item.CanTouch)
				end
			end
			expect.equal(seats, 4)
			expect.equal(drivers, 1)
			local model = Models.get("patroller") :: any
			expect.near((Rules.base(chassis, model).Position - AT.Position).Magnitude, 0, 1e-3)
			Vehicles.remove(chassis)
			expect.falsy(chassis.Parent and chassis.Parent.Parent)
		end)
		t.test("respeita o limite de carros e devolve a vaga", function()
			local Vehicles = setup({ maxCars = 1 })
			local first = Vehicles.spawn("patroller", AT)
			expect.falsy(Vehicles.spawn("patroller", AT))
			Vehicles.remove(first)
			task.wait()
			local again = Vehicles.spawn("patroller", AT)
			expect.truthy(again)
			Vehicles.remove(again)
		end)
		t.test("modelo que não existe não nasce", function()
			local Vehicles = setup()
			expect.falsy(Vehicles.spawn("nave", AT))
		end)
		t.test("de longe, ou num lugar que não existe, não entra", function()
			local Vehicles, ctx = setup()
			local chassis = Vehicles.spawn("patroller", AT)
			local player, _, character = person(AT.Position + Vector3.new(-6, 3, 0))
			ctx.guard.far[player] = true
			expect.truthy(ctx.net.handlers.Enter(player, chassis, 1).notice)
			ctx.guard.far[player] = nil
			expect.truthy(ctx.net.handlers.Enter(player, chassis, 9).notice)
			expect.truthy(ctx.net.handlers.Enter(player, character, 1).notice)
			character:Destroy()
			Vehicles.remove(chassis)
		end)
		-- Senta de verdade: o SeatPart só muda depois de um passo da física.
		local function sit(chassis: any, index: number, humanoid: any)
			humanoid.RequiresNeck = false
			humanoid.Parent.HumanoidRootPart.Anchored = false
			for _, item in chassis.Parent:GetChildren() do
				if item:GetAttribute(Rules.SEAT) == index then
					item:Sit(humanoid)
				end
			end
			local limit = os.clock() + 3
			while humanoid.SeatPart == nil and os.clock() < limit do
				task.wait()
			end
			expect.truthy(humanoid.SeatPart, "não sentou")
		end
		t.test("trancado, ninguém entra; só o motorista tranca", function()
			local Vehicles, ctx = setup()
			local chassis = Vehicles.spawn("patroller", AT)
			expect.equal(chassis:GetAttribute(Rules.HEALTH), 100)
			expect.equal(chassis:GetAttribute(Rules.FUEL), 100)
			local driver, humanoid, body = person(AT.Position + Vector3.new(-6, 3, 0))
			local other, _, otherBody = person(AT.Position + Vector3.new(6, 3, 0))
			otherBody.HumanoidRootPart.Anchored = false
			expect.falsy(ctx.net.handlers.Lock(other).done)
			expect.falsy(chassis:GetAttribute(Rules.LOCKED))
			sit(chassis, 1, humanoid)
			expect.truthy(ctx.net.handlers.Lock(driver).done)
			expect.truthy(chassis:GetAttribute(Rules.LOCKED))
			expect.equal(Vehicles.enter(other, chassis, 2), "vehicles.err.locked")
			ctx.net.handlers.Lock(driver)
			expect.falsy(chassis:GetAttribute(Rules.LOCKED))
			body:Destroy()
			otherBody:Destroy()
			Vehicles.remove(chassis)
		end)
		t.test("o motorista tira os passageiros, e o passageiro não tira ninguém", function()
			local Vehicles, ctx = setup()
			local chassis = Vehicles.spawn("patroller", AT)
			local driver, first, body = person(AT.Position + Vector3.new(-6, 3, 0))
			local guest, second, guestBody = person(AT.Position + Vector3.new(6, 3, 0))
			Vehicles.services = {
				players = function()
					return { driver, guest }
				end,
			}
			sit(chassis, 1, first)
			expect.equal(select(2, Vehicles.eject(driver)), "vehicles.err.alone")
			sit(chassis, 2, second)
			expect.equal(select(2, Vehicles.eject(guest)), "vehicles.err.driver")
			expect.equal((Vehicles.eject(driver)), 1)
			-- (o banco só solta de vez um boneco completo, e este é uma peça só)
			expect.falsy(second.Sit)
			expect.truthy(first.Sit)
			expect.equal(#ctx.hud.labels, 1)
			body:Destroy()
			guestBody:Destroy()
			Vehicles.remove(chassis)
		end)
		t.test("luz sem sirene; a sirene acende a luz, e apagar a luz cala a sirene", function()
			local Vehicles, ctx = setup()
			local chassis = Vehicles.spawn("patroller", AT)
			local driver, humanoid, body = person(AT.Position + Vector3.new(-6, 3, 0))
			sit(chassis, 1, humanoid)
			local on = ctx.net.listeners
			local function state(beacon: any, tone: any)
				expect.equal(chassis:GetAttribute(Rules.BEACON), beacon)
				expect.equal(chassis:GetAttribute(Rules.SIREN), tone)
			end
			on.Beacon(driver)
			state(true, nil)
			on.Siren(driver, 2)
			state(true, 2)
			on.Siren(driver, 3)
			state(true, 3)
			on.Siren(driver, 3)
			state(true, nil)
			on.Siren(driver, 9)
			state(true, nil)
			on.Beacon(driver)
			state(nil, nil)
			on.Siren(driver, 1)
			state(true, 1)
			on.Beacon(driver)
			state(nil, nil)
			on.Pattern(driver, 1)
			expect.equal(chassis:GetAttribute(Rules.PATTERN), 2)
			on.Hazard(driver)
			expect.truthy(chassis:GetAttribute(Rules.HAZARD))
			body:Destroy()
			Vehicles.remove(chassis)
		end)
		t.test("quem não dirige não mexe em buzina, farol nem sirene", function()
			local Vehicles, ctx = setup()
			local chassis = Vehicles.spawn("patroller", AT)
			local player, _, character = person(AT.Position + Vector3.new(-6, 3, 0))
			ctx.net.listeners.Horn(player, true)
			ctx.net.listeners.Lights(player)
			ctx.net.listeners.Beacon(player)
			ctx.net.listeners.Siren(player, 1)
			ctx.net.listeners.Pattern(player, 1)
			ctx.net.listeners.Hazard(player)
			expect.falsy(chassis:GetAttribute(Rules.HORN))
			expect.falsy(chassis:GetAttribute(Rules.LIGHTS))
			for _, name in { Rules.BEACON, Rules.SIREN, Rules.PATTERN, Rules.HAZARD } do
				expect.falsy(chassis:GetAttribute(name), name)
			end
			character:Destroy()
			Vehicles.remove(chassis)
		end)
		t.test("atropelar tira vida uma vez por batida", function()
			local Vehicles = setup()
			local chassis = Vehicles.spawn("patroller", AT)
			local player, humanoid, character = person(AT.Position + Vector3.new(0, 3, -12))
			local car = { chassis = chassis, seats = { { Occupant = nil } }, hit = {} }
			local root = character.PrimaryPart
			local heard = 0
			Vehicles.RanOver:Connect(function()
				heard += 1
			end)
			Vehicles.runOver(car, player, humanoid, root, 10, 0)
			expect.equal(humanoid.Health, 100)
			Vehicles.runOver(car, player, humanoid, root, 45, 0)
			local after = humanoid.Health
			expect.truthy(after < 100 and after > 0, after)
			Vehicles.runOver(car, player, humanoid, root, 45, 0.5)
			expect.equal(humanoid.Health, after)
			Vehicles.runOver(car, player, humanoid, root, 45, 5)
			expect.truthy(humanoid.Health < after)
			task.wait()
			expect.equal(heard, 2)
			character:Destroy()
			Vehicles.remove(chassis)
		end)
		t.test("desvira no mesmo lugar", function()
			local Vehicles = setup()
			local chassis = Vehicles.spawn("patroller", AT * CFrame.Angles(0, 0, math.pi))
			Vehicles.flip(chassis)
			expect.near(chassis.CFrame.UpVector.Y, 1, 1e-3)
			Vehicles.remove(chassis)
		end)
	end)
end
