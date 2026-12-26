--!strict
-- Testes do Doors: folhas do mapa (salvas fechadas) que não se mexem ao ligar, porta dupla,
-- fechar sozinha, vão ocupado, regras de acesso, tranca da staff, portões em camadas,
-- portas automáticas, cancelas e o comando /door.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Layout = require(ReplicatedStorage.Modules.Doors.Layout)
	local manifest = require(ReplicatedStorage.Modules.Doors)

	local ORIGIN = Vector3.new(0, 5000, 0) -- longe da cidade

	-- Uma folha de mapa antigo: salva aberta, com o pivô na dobradiça fechada.
	local function fakeDoor(parent: Instance, x: number, side: number, attributes: { [string]: any }?, glass: boolean?)
		local model = Instance.new("Model")
		local hinge = CFrame.new(ORIGIN + Vector3.new(x, 0, 0))
		local fields = { Lado = side, Aberta = 90, Dobradica = hinge }
		for name, value in attributes or {} do
			(fields :: any)[name] = value
		end
		local leaf = Instance.new("Part")
		leaf.Name = if glass then "Quadro" else "Folha"
		leaf.Anchored = true
		leaf.Size = Vector3.new(4, 8, 0.4)
		leaf.CFrame = Layout.pose(hinge, side, fields.Aberta, (fields :: any).Eixo, 1) * CFrame.new(side * 2, 4, 0)
		leaf.Parent = model
		for name, value in fields :: any do
			model:SetAttribute(name, value)
		end
		model.WorldPivot = hinge
		model.Parent = parent
		return model, leaf, hinge
	end

	local function setup(people: { any }?)
		local Doors = Helpers.requireFresh(script.Parent)
		local ctx = Helpers.makeContext(manifest)
		Doors.init(ctx)
		local clock = { now = 0 }
		Doors.now = function()
			return clock.now
		end
		Doors.people = function()
			return people or {}
		end
		local blocked = { on = false }
		Doors.isBlocked = function()
			return blocked.on
		end
		local folder = Instance.new("Folder")
		folder.Name = "TesteDasPortas"
		folder.Parent = workspace
		local function run(seconds: number)
			for _ = 1, math.ceil(seconds / 0.15) do
				clock.now += 0.15
				Doors.step()
			end
		end
		return Doors, ctx, folder, run, blocked
	end

	local player = Helpers.fakePlayer()

	t.describe("abrir e fechar", function()
		t.test("a folha salva aberta começa fechada e sólida", function()
			local Doors, _, folder = setup()
			local model, leaf, hinge = fakeDoor(folder, 0, 1)
			local door = Doors.attach(model)
			expect.near((leaf.Position - (hinge * CFrame.new(2, 4, 0)).Position).Magnitude, 0, 1e-3)
			expect.truthy(leaf.CanCollide)
			expect.falsy(door.open)
			expect.near(door.leaves[1].width, 4, 1e-3)
			expect.equal(model:GetAttribute(Layout.OPEN), false)
			folder:Destroy()
		end)

		t.test("a folha salva fechada não se mexe ao ligar", function()
			local Doors, _, folder = setup()
			local model, leaf, hinge = fakeDoor(folder, 0, 1, { Fechada = true })
			leaf.CFrame = hinge * CFrame.new(2, 4, 0)
			local before = leaf.CFrame
			local door = Doors.attach(model)
			expect.equal(leaf.CFrame, before)
			expect.near(door.leaves[1].width, 4, 1e-3)
			folder:Destroy()
		end)

		t.test("toda porta da cidade está salva fechada", function()
			-- folha que gira ao ligar chega errada a quem entra naquele instante
			local wrong = {}
			local CollectionService = game:GetService("CollectionService")
			for _, model in CollectionService:GetTagged(Layout.TAG) do
				local hinge = model:GetAttribute(Layout.HINGE)
				local city = model:IsDescendantOf(workspace) and typeof(hinge) == "CFrame"
				if city and model:GetAttribute(Layout.CLOSED) ~= true then
					table.insert(wrong, model:GetFullName())
				end
			end
			expect.equal(table.concat(wrong, ", ", 1, math.min(#wrong, 5)), "")
		end)

		t.test("a porta que já foi fechada não gira de novo ao voltar", function()
			local Doors, _, folder = setup()
			local model, leaf = fakeDoor(folder, 0, -1)
			Doors.attach(model)
			local closed = leaf.CFrame
			Doors.detach(model)
			expect.equal(Doors.count(), 0)
			Doors.attach(model)
			expect.near((leaf.Position - closed.Position).Magnitude, 0, 1e-3)
			folder:Destroy()
		end)

		t.test("abre com o botão e fecha sozinha", function()
			local Doors, ctx, folder, run = setup()
			local model, leaf = fakeDoor(folder, 0, 1)
			local door = Doors.attach(model)
			expect.equal(ctx.net.handlers.Use(player, model).notice, nil)
			expect.truthy(door.open)
			expect.falsy(leaf.CanCollide)
			run(ctx.config.closeSeconds - 0.3)
			expect.truthy(door.open)
			run(0.6)
			expect.falsy(door.open)
			run(1)
			expect.truthy(leaf.CanCollide)
			folder:Destroy()
		end)

		t.test("espera o vão ficar livre", function()
			local Doors, ctx, folder, run, blocked = setup()
			local model, leaf = fakeDoor(folder, 0, 1)
			local door = Doors.attach(model)
			Doors.open(door)
			blocked.on = true
			run(ctx.config.closeSeconds + 5)
			expect.truthy(door.open)
			-- alguém entra enquanto ela fecha: abre de novo, sem prender
			blocked.on = false
			run(0.15)
			expect.falsy(door.open)
			blocked.on = true
			run(1)
			expect.truthy(door.open)
			expect.falsy(leaf.CanCollide)
			folder:Destroy()
		end)

		t.test("longe demais, não abre", function()
			local Doors, ctx, folder = setup()
			local model = fakeDoor(folder, 0, 1)
			local door = Doors.attach(model)
			ctx.guard.far[player] = true
			expect.truthy(ctx.net.handlers.Use(player, model).notice)
			expect.falsy(door.open)
			-- uma peça qualquer, que não é porta, é ignorada
			expect.equal(ctx.net.handlers.Use(player, folder).notice, nil)
			folder:Destroy()
		end)

		t.test("duas folhas de frente viram uma porta só", function()
			local Doors, _, folder = setup()
			local a = fakeDoor(folder, 0, 1)
			local b = fakeDoor(folder, 8.1, -1)
			local c = fakeDoor(folder, 30, 1)
			expect.equal(Doors.attach(a), Doors.attach(b))
			Doors.attach(c)
			expect.equal(Doors.count(), 2)
			Doors.open(Doors.find(a))
			expect.equal(b:GetAttribute(Layout.OPEN), true)
			expect.equal(c:GetAttribute(Layout.OPEN), false)
			folder:Destroy()
		end)
	end)

	t.describe("quem abre", function()
		t.test("a porta com regra avisa quem não pode", function()
			local Doors, ctx, folder = setup()
			local model = fakeDoor(folder, 0, 1, { Acesso = "policia" })
			local door = Doors.attach(model)
			expect.equal(model:GetAttribute(Layout.LOCKED), true)
			expect.equal(ctx.net.handlers.Use(player, model).notice, ctx.text("doors.only.policia"))
			expect.falsy(door.open)
			local policeman = Helpers.fakePlayer({ UserId = 2 })
			Doors.rule("policia", function(who)
				return who == policeman
			end)
			expect.equal(ctx.net.handlers.Use(policeman, model).notice, nil)
			expect.truthy(door.open)
			folder:Destroy()
		end)

		t.test("a staff passa, até usar /door pass", function()
			local Doors, ctx, folder = setup()
			local door = Doors.attach((fakeDoor(folder, 0, 1, { Acesso = "cofre" })))
			ctx.perms.grant(player, "doors.open")
			expect.truthy(Doors.allows(player, door))
			ctx.commands.run(player, "door pass")
			expect.falsy(Doors.allows(player, door))
			ctx.commands.run(player, "door pass")
			expect.truthy(Doors.allows(player, door))
			folder:Destroy()
		end)

		t.test("uma regra com erro não abre a porta", function()
			local Doors, _, folder = setup()
			local door = Doors.attach((fakeDoor(folder, 0, 1, { Acesso = "nova" })))
			Doors.rule("nova", function()
				return nil :: any
			end)
			local ok, why = Doors.allows(player, door)
			expect.falsy(ok)
			expect.equal(why, "doors.only.other")
			Doors.setAccess(door, nil)
			expect.truthy(Doors.allows(player, door))
			folder:Destroy()
		end)
	end)

	t.describe("comando /door", function()
		t.test("lock fecha e tranca para todos, unlock devolve", function()
			local root = Instance.new("Part")
			root.Name = "HumanoidRootPart"
			root.Anchored = true
			root.Position = ORIGIN + Vector3.new(2, 3, 3)
			local character = Instance.new("Model")
			root.Parent = character
			local staff = Helpers.fakePlayer({ Character = character })
			local Doors, ctx, folder = setup()
			ctx.perms.grant(staff, "doors.open")
			local door = Doors.attach((fakeDoor(folder, 0, 1)))
			expect.equal(ctx.commands.run(staff, "door open")[1].kind, "ok")
			expect.truthy(door.open)
			expect.equal(ctx.commands.run(staff, "door lock")[1].key, "doors.locked")
			expect.falsy(door.open)
			expect.equal(ctx.commands.run(staff, "door lock")[1].key, "doors.err.alreadyLocked")
			expect.equal(ctx.commands.run(staff, "door open")[1].key, "doors.err.locked")
			expect.falsy(Doors.allows(staff, door))
			expect.equal(ctx.commands.run(staff, "door unlock")[1].key, "doors.unlocked")
			expect.equal(ctx.commands.run(staff, "door unlock")[1].key, "doors.err.alreadyUnlocked")
			-- porta com regra: unlock libera para todos, lock volta para a regra
			Doors.setAccess(door, "policia")
			expect.equal(ctx.commands.run(staff, "door unlock")[1].key, "doors.freed")
			expect.truthy(Doors.allows(player, door))
			expect.equal(ctx.commands.run(staff, "door lock")[1].key, "doors.ruled")
			expect.falsy(Doors.allows(player, door))
			root.Position = ORIGIN + Vector3.new(200, 0, 0)
			expect.equal(ctx.commands.run(staff, "door")[1].key, "doors.err.none")
			character:Destroy()
			folder:Destroy()
		end)
	end)

	t.describe("portões da prisão", function()
		local function gates(Doors: any, folder: Instance)
			local list = {}
			for number = 1, 3 do
				local model = fakeDoor(folder, number * 20, 1, {
					Tipo = "grade",
					Acesso = "policia",
					Grupo = "prisao",
					Numero = number,
				})
				list[number] = Doors.attach(model)
			end
			return list
		end

		t.test("só um abre por vez, pela sala de controle", function()
			local Doors, ctx, folder, run = setup()
			local list = gates(Doors, folder)
			local policeman = Helpers.fakePlayer({ UserId = 2 })
			Doors.rule("policia", function(who)
				return who == policeman
			end)
			-- quem não é da polícia nem vê o menu
			expect.equal(ctx.interact.use(player, "controle"), ctx.text("doors.only.policia"))
			expect.equal(ctx.interact.choose(player, "controle", {}, "abrir-1"), ctx.text("doors.only.policia"))
			expect.falsy(list[1].open)
			-- no próprio portão, o policial é mandado para a sala
			expect.truthy(ctx.net.handlers.Use(policeman, list[1].leaves[1].model).notice)
			expect.falsy(list[1].open)
			expect.equal(#ctx.interact.use(policeman, "controle").options, 3)
			local menu = ctx.interact.choose(policeman, "controle", {}, "abrir-1")
			expect.equal(menu.options[1].id, "fechar-1")
			expect.truthy(list[1].open)
			expect.equal(type(ctx.interact.choose(policeman, "controle", {}, "abrir-2")), "string")
			expect.falsy(list[2].open)
			-- fechando ainda conta como aberto; só depois o outro abre
			ctx.interact.choose(policeman, "controle", {}, "fechar-1")
			expect.falsy((Doors.open(list[2])))
			run(1)
			expect.truthy((Doors.open(list[2])))
			run(ctx.config.gateSeconds + 1)
			expect.falsy(list[2].open)
			folder:Destroy()
		end)
	end)

	t.describe("abrem sozinhas", function()
		t.test("a de vidro abre para quem chega e fecha quando sai", function()
			local people = { { player = player, position = ORIGIN + Vector3.new(2, 3, 40), driving = false } }
			local Doors, ctx, folder, run = setup(people)
			local glass = Doors.attach((fakeDoor(folder, 0, 1, nil, true)))
			local wood = Doors.attach((fakeDoor(folder, 10, 1)))
			local locked = Doors.attach((fakeDoor(folder, -10, 1, { Acesso = "reality" }, true)))
			run(0.3)
			expect.falsy(glass.open)
			people[1].position = ORIGIN + Vector3.new(2, 3, 5)
			run(6)
			expect.truthy(glass.open)
			expect.falsy(wood.open)
			expect.falsy(locked.open)
			people[1].position = ORIGIN + Vector3.new(2, 3, 40)
			run(ctx.config.autoCloseSeconds + 0.5)
			expect.falsy(glass.open)
			-- no andar de cima não conta
			people[1].position = ORIGIN + Vector3.new(2, 20, 2)
			run(0.5)
			expect.falsy(glass.open)
			folder:Destroy()
		end)

		t.test("a cancela sobe só para veículo autorizado", function()
			local people = { { player = player, position = ORIGIN + Vector3.new(2, 1, 10), driving = false } }
			local Doors, _, folder, run = setup(people)
			local arm = { Tipo = "cancela", Eixo = "z" }
			local door = Doors.attach((fakeDoor(folder, 0, 1, arm)))
			run(0.3)
			expect.falsy(door.open)
			people[1].driving = true
			run(0.3)
			expect.truthy(door.open)
			people[1].position = ORIGIN + Vector3.new(2, 1, 90)
			run(3)
			expect.falsy(door.open)
			Doors.setAccess(door, "policia")
			people[1].position = ORIGIN + Vector3.new(2, 1, 10)
			run(0.5)
			expect.falsy(door.open)
			folder:Destroy()
		end)
	end)

	t.describe("mapa", function()
		t.test("todas as portas da cidade têm dono e textos", function()
			local CollectionService = game:GetService("CollectionService")
			local groups = {}
			for _, model in CollectionService:GetTagged(Layout.TAG) do
				if model:IsDescendantOf(workspace) then
					local access = model:GetAttribute(Layout.ACCESS)
					expect.truthy(access == nil or Layout.NOTICES[access] ~= nil)
					expect.truthy(Layout.SWING[Layout.kindOf(model)] ~= nil)
					if model:GetAttribute(Layout.GROUP) == "prisao" then
						groups[model:GetAttribute(Layout.NUMBER)] = true
					end
				end
			end
			local city = workspace:FindFirstChild("Predios")
			if city and city:FindFirstChild("Centro") then
				for number = 1, 5 do
					expect.truthy(groups[number])
				end
			end
		end)
	end)
end
