--!strict
-- Testes do Bridge: subir e descer em etapas, inverter no meio, esperar o vão vazio,
-- mexer nas peças (vão, contrapeso, cabo, cancela, sinal, barreira) e o comando /bridge.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Layout = require(ReplicatedStorage.Modules.Bridge.Layout)
	local manifest = require(ReplicatedStorage.Modules.Bridge)

	local function part(parent: Instance, name: string, position: Vector3, size: Vector3?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = size or Vector3.new(2, 2, 2)
		p.CFrame = CFrame.new(position)
		p.Parent = parent
		return p
	end

	-- Uma ponte mínima, longe de tudo (não vai para o Workspace).
	local function fakeBridge()
		local model = Instance.new("Model")
		model:SetAttribute(Layout.LIFT, 30)
		local span = Instance.new("Model")
		span.Name = Layout.SPAN
		span.PrimaryPart = part(span, "Asfalto", Vector3.new(0, 10, 0), Vector3.new(40, 2, 20))
		span.Parent = model
		local weight = Instance.new("Model")
		weight.Name = Layout.COUNTERWEIGHT
		weight.PrimaryPart = part(weight, "Peso", Vector3.new(30, 50, 0))
		weight.Parent = model
		local cable = part(model, Layout.CABLE, Vector3.new(25, 30, 0), Vector3.new(0.3, 0.3, 40))
		cable:SetAttribute(Layout.TOP, Vector3.new(25, 60, 0))
		cable:SetAttribute(Layout.BOTTOM, Vector3.new(25, 20, 0))
		cable:SetAttribute(Layout.GROUP, Layout.SPAN)
		local gate = Instance.new("Model")
		gate.Name = Layout.GATE
		-- dobradiça em (-40, 15, 5); fechada, o braço de 10 studs aponta para -Z
		local closed = CFrame.new(-40, 15, 5)
		local open = closed * CFrame.Angles(math.pi / 2, 0, 0)
		local braco = part(gate, "Braco", Vector3.zero, Vector3.new(0.5, 0.5, 10))
		braco.CFrame = open * CFrame.new(0, 0, -5) -- salva aberta, sem PivotOffset
		gate.PrimaryPart = braco
		gate:SetAttribute(Layout.OPEN, open)
		gate:SetAttribute(Layout.CLOSED, closed)
		gate.Parent = model
		local light = part(model, Layout.SIGNAL, Vector3.new(-45, 15, 0))
		Instance.new("PointLight").Parent = light
		part(model, Layout.SIGNAL, Vector3.new(-45, 15, 2))
		local barrier = part(model, Layout.BARRIER, Vector3.new(-21, 15, 0))
		barrier.CanCollide = false
		model.Parent = workspace -- GetBoundingBox precisa das peças num lugar com física
		return model, span, weight, cable, gate, barrier, light
	end

	local function setup(characters: { Vector3 }?)
		local Bridge = Helpers.requireFresh(script.Parent)
		local ctx = Helpers.makeContext(manifest)
		Bridge.init(ctx)
		Bridge.characters = function()
			return characters or {}
		end
		return Bridge, ctx
	end

	local function run(Bridge: any, seconds: number)
		local steps = math.ceil(seconds / 0.1)
		for _ = 1, steps do
			Bridge.step(0.1)
		end
	end

	t.describe("subir e descer", function()
		t.test("fecha as cancelas, sobe, fica erguida, desce e abre", function()
			local Bridge, ctx = setup()
			local model, span, weight, cable, gate, barrier = fakeBridge()
			Bridge.attach(model)
			local spanY, weightY = span:GetPivot().Y, weight:GetPivot().Y
			expect.truthy(Bridge.raise())
			expect.equal(Bridge.state(), "closing")
			run(Bridge, ctx.config.gateSeconds + 0.2)
			expect.equal(Bridge.state(), "rising")
			expect.truthy(barrier.CanCollide)
			-- fechada: o braço deitado, da dobradiça (z = 5) até a ponta (z = -5)
			expect.near((gate.PrimaryPart.Position - Vector3.new(-40, 15, 0)).Magnitude, 0, 1e-3)
			run(Bridge, ctx.config.liftSeconds + 0.2)
			expect.equal(Bridge.state(), "up")
			expect.near(span:GetPivot().Y - spanY, 30, 1e-3)
			expect.near(weightY - weight:GetPivot().Y, 30, 1e-3)
			-- o cabo vai do ponto de cima até a ponta erguida (20 + 30)
			expect.near(cable.Size.Z, 10, 1e-3)
			local okDown = Bridge.lower()
			expect.truthy(okDown)
			run(Bridge, ctx.config.liftSeconds + 0.2)
			expect.equal(Bridge.state(), "opening")
			expect.near(span:GetPivot().Y, spanY, 1e-3)
			run(Bridge, ctx.config.gateSeconds + 0.2)
			expect.equal(Bridge.state(), "down")
			expect.falsy(barrier.CanCollide)
			-- aberta de novo: o braço em pé, saindo da dobradiça para cima
			expect.near((gate.PrimaryPart.Position - Vector3.new(-40, 20, 5)).Magnitude, 0, 1e-3)
			model:Destroy()
		end)

		t.test("recusa subir duas vezes e descer o que já está embaixo", function()
			local Bridge = setup()
			local model = fakeBridge()
			Bridge.attach(model)
			local okDown, problemDown = Bridge.lower()
			expect.falsy(okDown)
			expect.equal(problemDown, "bridge.err.alreadyDown")
			expect.truthy(Bridge.raise())
			local okUp, problemUp = Bridge.raise()
			expect.falsy(okUp)
			expect.equal(problemUp, "bridge.err.alreadyUp")
			model:Destroy()
		end)

		t.test("inverte no meio da subida", function()
			local Bridge, ctx = setup()
			local model, span = fakeBridge()
			Bridge.attach(model)
			local spanY = span:GetPivot().Y
			Bridge.raise()
			run(Bridge, ctx.config.gateSeconds + ctx.config.liftSeconds / 2)
			expect.equal(Bridge.state(), "rising")
			expect.truthy(Bridge.lower())
			expect.equal(Bridge.state(), "lowering")
			run(Bridge, ctx.config.liftSeconds + ctx.config.gateSeconds + 0.5)
			expect.equal(Bridge.state(), "down")
			expect.near(span:GetPivot().Y, spanY, 1e-3)
			model:Destroy()
		end)

		t.test("sem ponte na cidade, avisa", function()
			local Bridge = setup()
			local ok, problem = Bridge.raise()
			expect.falsy(ok)
			expect.equal(problem, "bridge.none")
		end)
	end)

	t.describe("vão ocupado", function()
		t.test("espera o vão ficar vazio e desiste depois de clearSeconds", function()
			local people = { Vector3.new(0, 14, 0) } -- em cima do vão
			local Bridge, ctx = setup(people)
			local model = fakeBridge()
			Bridge.attach(model)
			local replies = ctx.commands.run(Helpers.fakePlayer(), "bridge up")
			expect.equal(replies[1].key, "bridge.up")
			run(Bridge, ctx.config.gateSeconds + 1)
			expect.equal(Bridge.state(), "closing")
			expect.equal(replies[2].key, "bridge.waiting")
			run(Bridge, ctx.config.clearSeconds + 0.5)
			expect.equal(Bridge.state(), "opening")
			expect.equal(replies[3].key, "bridge.err.occupied")
			expect.equal(replies[3].kind, "error")
			model:Destroy()
		end)

		t.test("sobe quando a pessoa sai", function()
			local people = { Vector3.new(0, 14, 0) }
			local Bridge, ctx = setup(people)
			local model = fakeBridge()
			Bridge.attach(model)
			Bridge.raise()
			run(Bridge, ctx.config.gateSeconds + 2)
			expect.equal(Bridge.state(), "closing")
			people[1] = Vector3.new(-60, 14, 0) -- saiu do vão
			run(Bridge, 0.3)
			expect.equal(Bridge.state(), "rising")
			model:Destroy()
		end)
	end)

	t.describe("sinais", function()
		t.test("piscam com a ponte em movimento e apagam embaixo", function()
			local Bridge, ctx = setup()
			local model, _, _, _, _, _, light = fakeBridge()
			Bridge.attach(model)
			Bridge.raise()
			local seen = {}
			for _ = 1, 20 do
				Bridge.step(0.1)
				seen[light.Material.Name] = true
			end
			expect.truthy(seen.Neon)
			expect.truthy(seen.SmoothPlastic)
			Bridge.lower()
			run(Bridge, ctx.config.gateSeconds + 0.5)
			expect.equal(Bridge.state(), "down")
			expect.equal(light.Material, Enum.Material.SmoothPlastic)
			expect.falsy((light:FindFirstChildWhichIsA("PointLight") :: PointLight).Enabled)
			model:Destroy()
		end)
	end)

	t.describe("/bridge", function()
		t.test("mostra o estado", function()
			local Bridge, ctx = setup()
			local model = fakeBridge()
			Bridge.attach(model)
			local replies = ctx.commands.run(Helpers.fakePlayer(), "bridge")
			expect.equal(replies[1].key, "bridge.status")
			expect.equal(replies[1].args.state, "baixa, aberta ao trânsito")
			model:Destroy()
		end)

		t.test("/bridge down com a ponte embaixo falha", function()
			local Bridge, ctx = setup()
			local model = fakeBridge()
			Bridge.attach(model)
			local replies = ctx.commands.run(Helpers.fakePlayer(), "bridge down")
			expect.equal(replies[1].kind, "error")
			expect.equal(replies[1].key, "bridge.err.alreadyDown")
			model:Destroy()
		end)
	end)
end
