--!strict
-- Testes do Time no servidor: mudar, parar e soltar a hora, salvar na cidade,
-- eventos de amanhecer e anoitecer e o comando /time.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local manifest = require(ReplicatedStorage.Modules.Time)

	-- Um alvo falso para os atributos (no jogo é o Lighting).
	local function fakeTarget()
		local attributes = {}
		return {
			attributes = attributes,
			SetAttribute = function(_, key: string, value: any)
				attributes[key] = value
			end,
		}
	end

	local function setup()
		local Time = Helpers.requireFresh(script.Parent)
		local clock = { now = 1000 }
		Time.now = function()
			return clock.now
		end
		Time.target = fakeTarget()
		local ctx = Helpers.makeContext(manifest)
		Time.init(ctx)
		return Time, ctx, clock
	end

	t.describe("set, freeze e unfreeze", function()
		t.test("set muda a hora e o relógio segue andando", function()
			local Time, _, clock = setup()
			Time.set(20)
			expect.near(Time.hour(), 20, 1e-4)
			clock.now += 60
			expect.near(Time.hour(), 21, 1e-4)
			expect.truthy(Time.isNight())
		end)

		t.test("freeze para na hora e unfreeze continua dali", function()
			local Time, _, clock = setup()
			Time.set(10)
			Time.freeze()
			clock.now += 600
			expect.near(Time.hour(), 10, 1e-4)
			Time.unfreeze()
			expect.near(Time.hour(), 10, 1e-4)
			clock.now += 60
			expect.near(Time.hour(), 11, 1e-4)
		end)

		t.test("set com o relógio parado troca a hora parada", function()
			local Time, _, clock = setup()
			Time.freeze()
			Time.set(22)
			clock.now += 300
			expect.near(Time.hour(), 22, 1e-4)
			expect.truthy(Time.isFrozen())
		end)
	end)

	t.describe("dados da cidade", function()
		t.test("o que muda fica salvo no estado da cidade", function()
			local Time, ctx = setup()
			Time.set(18)
			local saved = ctx.data.city()
			expect.truthy(saved.offset ~= 0)
			Time.freeze()
			expect.truthy(saved.frozen)
			expect.near(saved.frozenHour, 18, 1e-4)
		end)

		t.test("um servidor novo continua a hora salva (restart)", function()
			local Time, ctx, clock = setup()
			Time.set(15)
			local saved = table.clone(ctx.data.city())
			-- Servidor novo, 2 minutos depois.
			local Again, _, clock2 = setup()
			clock2.now = clock.now + 120
			Again.load(saved)
			expect.near(Again.hour(), 17, 1e-4)
		end)

		t.test("publica o estado para os clientes", function()
			local Time = setup()
			Time.set(9)
			Time.freeze()
			local attributes = Time.target.attributes
			expect.equal(attributes.TimeFrozen, true)
			expect.near(attributes.TimeFrozenHour, 9, 1e-4)
			expect.truthy(attributes.TimeOffset ~= nil)
		end)
	end)

	t.describe("eventos", function()
		t.test("anoitecer, amanhecer e troca de hora", function()
			local Time, _, clock = setup()
			local log = {}
			Time.Dusk:Connect(function()
				table.insert(log, "dusk")
			end)
			Time.Dawn:Connect(function()
				table.insert(log, "dawn")
			end)
			Time.HourChanged:Connect(function(hour: number)
				table.insert(log, hour)
			end)
			Time.set(20.5)
			Time.tick()
			clock.now += 60 -- 21:30
			Time.tick()
			Time.set(4.5)
			Time.tick()
			clock.now += 60 -- 5:30
			Time.tick()
			expect.deepEqual(log, { 21, "dusk", 4, 5, "dawn" })
		end)
	end)

	t.describe("/time", function()
		t.test("mostra a hora e se é dia ou noite", function()
			local Time, ctx = setup()
			Time.set(20.5)
			local replies = ctx.commands.run(Helpers.fakePlayer(), "time")
			expect.equal(replies[1].key, "time.now")
			expect.equal(replies[1].args.time, "20:30")
			expect.equal(replies[1].args.period, "dia")
		end)

		t.test("/time set aceita 20:30 e recusa hora inválida", function()
			local Time, ctx = setup()
			local ok = ctx.commands.run(Helpers.fakePlayer(), "time set", { hour = "22:30" })
			expect.equal(ok[1].kind, "ok")
			expect.near(Time.hour(), 22.5, 1e-4)
			local bad = ctx.commands.run(Helpers.fakePlayer(), "time set", { hour = "25" })
			expect.equal(bad[1].kind, "error")
			expect.equal(bad[1].key, "time.err.hour")
		end)

		t.test("/time freeze e unfreeze, sem repetir", function()
			local _, ctx = setup()
			local player = Helpers.fakePlayer()
			expect.equal(ctx.commands.run(player, "time unfreeze")[1].key, "time.err.notFrozen")
			expect.equal(ctx.commands.run(player, "time freeze")[1].kind, "ok")
			expect.equal(ctx.commands.run(player, "time freeze")[1].key, "time.err.alreadyFrozen")
			expect.equal(ctx.commands.run(player, "time unfreeze")[1].kind, "ok")
		end)
	end)

	t.describe("visual fixo", function()
		t.test("aplica sombras, névoa leve e nuvens e desliga o desfoque", function()
			local Time = setup()
			local lighting = Instance.new("Folder")
			-- O Lighting de verdade não é mexido no teste: um falso guarda o que foi aplicado.
			local look = require(ReplicatedStorage.Modules.Time.Look)
			local applied = {}
			local holder = {
				FindFirstChildOfClass = function(_, className: string)
					return lighting:FindFirstChildOfClass(className)
				end,
				GetChildren = function()
					return lighting:GetChildren()
				end,
			}
			setmetatable(holder, {
				__newindex = function(_, key, value)
					applied[key] = value
				end,
			})
			local blur = Instance.new("DepthOfFieldEffect")
			blur.Parent = lighting
			local atmosphere = Instance.new("Atmosphere")
			atmosphere.Parent = lighting
			local terrain = Instance.new("Folder")
			local wrong = Time.applyLook(holder, terrain)
			expect.equal(applied.GlobalShadows, true)
			-- O falso não tem as configurações do lugar: as duas aparecem no aviso.
			expect.equal(#wrong, 2)
			expect.near(atmosphere.Density, look.ATMOSPHERE.Density, 1e-3)
			expect.falsy(blur.Enabled)
			expect.truthy(terrain:FindFirstChildOfClass("Clouds") ~= nil)
			lighting:Destroy()
			terrain:Destroy()
		end)
	end)
end
