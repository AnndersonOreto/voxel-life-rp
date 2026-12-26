--!strict
-- Testes do Sprint: quando corre, quando cansa, os botões e a simulação num personagem falso.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Lean = require(ReplicatedStorage.Modules.Sprint.Lean)
	local Rules = require(ReplicatedStorage.Modules.Sprint.Rules)
	local Simulation = require(ReplicatedStorage.Modules.Sprint.Simulation)
	local Stamina = require(ReplicatedStorage.Modules.Vitals.Stamina)
	local manifest = require(ReplicatedStorage.Modules.Sprint)

	t.describe("regras", function()
		local function step(state: any, input: any): Rules.State
			local base = { stamina = 100, limit = 100, held = false, tapped = false, moving = true, free = true } :: any
			for key, value in input do
				base[key] = value
			end
			return Rules.step({
				running = state.running == true,
				tired = state.tired == true,
				toggled = state.toggled == true,
			}, base, 15)
		end

		t.test("corre segurando a tecla, só andando e só se nada impede", function()
			expect.truthy(step({}, { held = true }).running)
			expect.falsy(step({}, {}).running)
			expect.falsy(step({}, { held = true, moving = false }).running)
			expect.falsy(step({}, { held = true, free = false }).running)
		end)

		t.test("o botão liga num toque, desliga no outro e espera quem está parado", function()
			local on = step({}, { tapped = true, moving = false })
			expect.truthy(on.toggled)
			expect.falsy(on.running)
			on = step(on, {})
			expect.truthy(on.running)
			local off = step(on, { tapped = true })
			expect.falsy(off.toggled)
			expect.falsy(off.running)
		end)

		t.test("sem stamina para, desliga o botão e só volta com 15", function()
			local out = step({ running = true, toggled = true }, { stamina = 0 })
			expect.deepEqual(out, { running = false, tired = true, toggled = false })
			out = step(out, { stamina = 14.9, held = true })
			expect.falsy(out.running)
			out = step(out, { stamina = 15, held = true })
			expect.truthy(out.running)
			-- Quem parou por vontade própria com pouca stamina não precisa esperar.
			expect.truthy(step({}, { stamina = 3, held = true }).running)
			-- O teto da sede pode ser menor que o mínimo.
			expect.truthy(step({ tired = true }, { stamina = 10, limit = 10, held = true }).running)
		end)

		t.test("o corpo inclina aos poucos ao correr e volta ao parar", function()
			expect.equal(Lean.amount(true, 0), 0)
			expect.near(Lean.amount(true, 0.125), 0.5, 0.001)
			expect.equal(Lean.amount(true, 9), 1)
			expect.equal(Lean.amount(false, 0), 1)
			expect.equal(Lean.amount(false, 9), 0)
		end)

		t.test("os números vêm da configuração", function()
			local before = Rules.tuning
			Rules.tune({ boost = 60, runSeconds = 20, minimum = 15 })
			expect.near(Rules.tuning.speed, 25.6, 0.0001)
			expect.equal(Rules.tuning.spend, 5)
			Rules.tuning = before
		end)
	end)

	t.describe("simulação", function()
		local function setup()
			local character = Instance.new("Model")
			local root = Instance.new("Part")
			local humanoid: any = { WalkSpeed = 16, Sit = false, Health = 100, MoveDirection = Vector3.new(0, 0, -1) }
			root.Parent = character
			root:SetAttribute(Stamina.MAX, 100)
			root:SetAttribute(Stamina.LIMIT, 100)
			Stamina.set(root, time(), 100)
			local held = { SprintAction = false, SprintToggleAction = false } :: { [string]: boolean }
			local context: any = {
				FindFirstChild = function(_: any, name: string): any
					return {
						GetState = function()
							return held[name]
						end,
					}
				end,
			}
			local function step()
				Simulation.SimulatePlayer(nil :: any, humanoid, root, context, 1 / 60)
			end
			return humanoid, root, held, step
		end

		t.test("correr muda a velocidade e gasta; parar devolve a normal e recupera", function()
			local humanoid, root, held, step = setup()
			step()
			expect.equal(humanoid.WalkSpeed, 16)
			held.SprintAction = true
			step()
			expect.near(humanoid.WalkSpeed, Rules.tuning.speed, 0.001)
			expect.equal(root:GetAttribute(Stamina.RATE), -Rules.tuning.spend)
			held.SprintAction = false
			step()
			expect.equal(humanoid.WalkSpeed, 16)
			expect.truthy((root:GetAttribute(Stamina.RATE) :: number) > 0)
		end)

		t.test("quem tem a velocidade mudada por outro não corre, e a dele fica", function()
			local humanoid, root, held, step = setup()
			held.SprintAction = true
			step()
			humanoid.WalkSpeed = 6 -- ex.: algemado no meio da corrida
			step()
			step()
			expect.equal(humanoid.WalkSpeed, 6)
			expect.equal(root:GetAttribute(Rules.RUNNING), false)
			humanoid.WalkSpeed = 16
			step()
			expect.equal(root:GetAttribute(Rules.RUNNING), true)
		end)

		t.test("sentado ou preso no lugar não corre", function()
			local humanoid, root, held, step = setup()
			held.SprintAction = true
			humanoid.Sit = true
			step()
			expect.equal(root:GetAttribute(Rules.RUNNING), false)
			humanoid.Sit = false
			root.Anchored = true
			step()
			expect.equal(root:GetAttribute(Rules.RUNNING), false)
		end)

		t.test("segurar o botão do celular conta um toque só", function()
			local _, root, held, step = setup()
			held.SprintToggleAction = true
			step()
			step()
			expect.equal(root:GetAttribute(Rules.TOGGLED), true)
			held.SprintToggleAction = false
			step()
			held.SprintToggleAction = true
			step()
			expect.equal(root:GetAttribute(Rules.TOGGLED), false)
		end)
	end)

	t.test("/sprint camera desliga, avisa o cliente e fica salvo", function()
		local Sprint = Helpers.requireFresh(script.Parent)
		local player = Helpers.fakePlayer({ UserId = 7, Name = "Ana" })
		local ctx: any = Helpers.makeContext(manifest)
		ctx.data.online[player.UserId] = player
		Sprint.init(ctx)
		expect.equal(ctx.commands.run(player, "sprint camera", {})[1].key, "sprint.camera.off")
		expect.equal(ctx.data.player(player).camera, false)
		expect.equal(ctx.commands.run(player, "sprint camera", {})[1].key, "sprint.camera.on")
		expect.equal(ctx.commands.run(player, "sprint", {})[1].args.seconds, 20)
	end)
end
