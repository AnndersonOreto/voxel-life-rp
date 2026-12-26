--!strict
-- Testes da queda: a conta da altura, o que não conta, o dano, a mancada e quem é avisado.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Rules = require(ReplicatedStorage.Modules.Fall.Rules)
	local Simulation = require(ReplicatedStorage.Modules.Fall.Simulation)
	local SprintRules = require(ReplicatedStorage.Modules.Sprint.Rules)
	local manifest = require(ReplicatedStorage.Modules.Fall)

	local GRAVITY = 196.2

	-- Anda pelo ar e devolve o que a queda deu. options: up (pulo), limit (velocidade máxima de
	-- descida), at (chamado a cada passo, pode mudar o passo), dt.
	local function drop(from: number, options: any?): number?
		local opts = options or {}
		local dt = opts.dt or 1 / 60
		local track = opts.track or Rules.newTrack()
		local y, speed = from, opts.up or 0
		local function step(grounded: boolean): number?
			local input: any = {
				position = Vector3.new(0, y, 0),
				velocity = Vector3.new(0, speed, 0),
				dt = dt,
				gravity = GRAVITY,
				grounded = grounded,
				safe = false,
				held = false,
			}
			if opts.at then
				opts.at(input)
				y = input.position.Y
			end
			return Rules.track(track, input)
		end
		step(true)
		while true do
			speed = math.max(speed - GRAVITY * dt, -(opts.limit or math.huge))
			y += speed * dt
			if y <= 0 then
				y, speed = 0, 0
				return step(true)
			end
			step(false)
		end
	end

	t.describe("altura", function()
		t.test("mede a altura que caiu, também com o servidor lento", function()
			expect.near(drop(50) :: number, 50, 1)
			expect.near(drop(50, { dt = 1 / 15 }) :: number, 50, 1)
		end)

		t.test("pular conta do ponto mais alto do pulo", function()
			local studs = drop(20, { up = 50 }) :: number
			expect.near(studs, 26, 1)
		end)

		t.test("quem desce devagar (paraquedas, plataforma) não caiu", function()
			expect.truthy((drop(300, { limit = 20 }) :: number) < 3)
		end)

		t.test("teleporte e o personagem que acabou de nascer não contam", function()
			local moved = false
			expect.equal(
				drop(200, {
					at = function(input)
						if not moved and input.position.Y < 120 then
							moved = true
							input.position = Vector3.new(0, 90, 0)
						end
					end,
				}),
				nil
			)
			-- Nasceu no ar: nunca esteve no chão.
			local track = Rules.newTrack()
			local fall: any = nil
			for index = 1, 30 do
				fall = Rules.track(track, {
					position = Vector3.new(0, 60 - index * 2, 0),
					velocity = Vector3.new(0, -120, 0),
					dt = 1 / 60,
					gravity = GRAVITY,
					grounded = index == 30,
					safe = false,
					held = false,
				})
			end
			expect.equal(fall, nil)
		end)

		t.test("quem a staff segurou no ar não se machuca ao ser solto; na próxima, sim", function()
			local track = Rules.newTrack()
			expect.equal(
				drop(100, {
					track = track,
					at = function(input)
						input.held = input.position.Y > 80 and not input.grounded
					end,
				}),
				nil
			)
			track.last = nil -- voltou ao alto pela escada
			expect.near(drop(40, { track = track }) :: number, 40, 1)
		end)

		t.test("na água, na escada ou sentado a queda recomeça dali", function()
			local studs = drop(100, {
				at = function(input)
					input.safe = input.position.Y > 28 and input.position.Y < 32
				end,
			}) :: number
			expect.truthy(studs < 32)
		end)
	end)

	t.test("dano: nada até a altura segura, 100 na fatal e continua subindo", function()
		expect.equal(Rules.damage(16, 16, 60), 0)
		expect.equal(Rules.damage(38, 16, 60), 50)
		expect.equal(Rules.damage(60, 16, 60), 100)
		expect.equal(Rules.damage(82, 16, 60), 150)
		expect.truthy(Rules.damage(17, 16, 60) >= 1)
	end)

	t.describe("ao bater no chão", function()
		local function setup(health: number, config: any?)
			local Fall = Helpers.requireFresh(script.Parent)
			local ctx: any = Helpers.makeContext(manifest)
			for key, value in config or {} do
				ctx.config[key] = value
			end
			Fall.init(ctx)
			local function person(position: Vector3): any
				local character = Instance.new("Model")
				local root = Instance.new("Part")
				root.Name = "HumanoidRootPart"
				root.Position = position
				root.Parent = character
				return { Name = "x", Character = character }, root
			end
			local player, root = person(Vector3.zero)
			local near, far = person(Vector3.new(50, 0, 0)), person(Vector3.new(500, 0, 0))
			local humanoid: any = { Health = health }
			function humanoid.TakeDamage(self: any, amount: number)
				self.Health = math.max(0, self.Health - amount)
			end
			Fall.services.inWater = function()
				return false
			end
			Fall.services.time = function()
				return 100
			end
			Fall.services.players = function()
				return { player, near, far }
			end
			return Fall, ctx, player, humanoid, root
		end

		t.test("tira a vida e avisa só quem está perto", function()
			local Fall, ctx, player, humanoid, root = setup(100)
			Fall.land(player, humanoid, root, 27)
			expect.equal(humanoid.Health, 75)
			expect.equal(root:GetAttribute(Rules.LIMP_UNTIL), nil)
			expect.equal(#ctx.net.fired, 2)
			expect.equal(ctx.net.fired[1][4], 25)
		end)

		t.test("queda forte manca por 3 segundos; quem morreu não", function()
			local Fall, _, player, humanoid, root = setup(100)
			Fall.land(player, humanoid, root, 38)
			expect.equal(root:GetAttribute(Rules.LIMP_UNTIL), 103)
			Fall, _, player, humanoid, root = setup(100)
			Fall.land(player, humanoid, root, 70)
			expect.equal(humanoid.Health, 0)
			expect.equal(root:GetAttribute(Rules.LIMP_UNTIL), nil)
		end)

		t.test("água, desligado e protegido não machucam", function()
			local Fall, ctx, player, humanoid, root = setup(100)
			Fall.services.inWater = function()
				return true
			end
			Fall.land(player, humanoid, root, 200)
			expect.equal(humanoid.Health, 100)
			Fall, ctx, player, humanoid, root = setup(100, { enabled = false })
			Fall.land(player, humanoid, root, 200)
			expect.equal(humanoid.Health, 100)
			Fall, ctx, player, humanoid, root = setup(100)
			humanoid.TakeDamage = function() end
			Fall.land(player, humanoid, root, 200)
			expect.equal(#ctx.net.fired, 0)
			expect.equal(root:GetAttribute(Rules.LIMP_UNTIL), nil)
		end)
	end)

	t.describe("mancar", function()
		local function setup()
			local character = Instance.new("Model")
			local root = Instance.new("Part")
			root.Parent = character
			local humanoid: any = { WalkSpeed = 16 }
			return humanoid,
				root,
				function()
					Simulation.SimulatePlayer(nil :: any, humanoid, root, nil :: any, 1 / 60)
				end
		end

		t.test("anda devagar, também quem corria, e volta ao normal", function()
			local humanoid, root, step = setup()
			step()
			expect.equal(humanoid.WalkSpeed, 16)
			humanoid.WalkSpeed = 25.6
			root:SetAttribute(SprintRules.RUNNING, true)
			root:SetAttribute(Rules.LIMP_UNTIL, time() + 100)
			step()
			expect.equal(humanoid.WalkSpeed, Rules.tuning.limpSpeed)
			root:SetAttribute(SprintRules.RUNNING, false)
			root:SetAttribute(Rules.LIMP_UNTIL, time() - 1)
			step()
			expect.equal(humanoid.WalkSpeed, 16)
			expect.equal(root:GetAttribute(Rules.LIMPING), false)
		end)

		t.test("a velocidade que outro pôs fica como está", function()
			local humanoid, root, step = setup()
			humanoid.WalkSpeed = 40 -- /speed
			root:SetAttribute(Rules.LIMP_UNTIL, time() + 100)
			step()
			expect.equal(humanoid.WalkSpeed, 40)
			root:SetAttribute(Rules.LIMP_UNTIL, time() - 1)
			step()
			expect.equal(humanoid.WalkSpeed, 40)
		end)
	end)
end
