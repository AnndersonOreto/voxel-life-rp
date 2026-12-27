--!strict
-- Testes dos passos: o tipo de cada piso, a passada vista pelos pés e o volume do jogador.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Floors = require(ReplicatedStorage.Modules.Steps.Floors)
	local Stride = require(ReplicatedStorage.Modules.Steps.Stride)
	local manifest = require(ReplicatedStorage.Modules.Steps)

	local function floor(name: string, material: Enum.Material): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Material = material
		return part
	end

	t.describe("pisos", function()
		t.test("o terreno e as peças com textura vão pelo material", function()
			local function kind(name: string, material: Enum.Material): string
				return Floors.kind(floor(name, material), material)
			end
			expect.equal(kind("Terrain", Enum.Material.LeafyGrass), "grama")
			expect.equal(kind("Terrain", Enum.Material.Ground), "terra")
			expect.equal(kind("Terrain", Enum.Material.Sand), "areia")
			expect.equal(kind("Asfalto", Enum.Material.Asphalt), "asfalto")
			expect.equal(kind("Calcada", Enum.Material.Concrete), "calcada")
			expect.equal(kind("Deque", Enum.Material.WoodPlanks), "madeira")
			expect.equal(kind("Passarela", Enum.Material.DiamondPlate), "metal")
			expect.equal(kind("Piso", Enum.Material.Marble), "interno")
			expect.equal(kind("Pedra", Enum.Material.Rock), "pedra")
			expect.equal(kind("Chao", Enum.Material.Carpet), "tapete")
			-- A via expressa é de concreto, mas é rua.
			expect.equal(kind("Asfalto", Enum.Material.Concrete), "asfalto")
		end)

		t.test("a peça lisa vai pelo nome, e a desconhecida é neutra", function()
			local smooth = Enum.Material.SmoothPlastic
			expect.equal(Floors.find(floor("Piso", smooth), smooth), "interno")
			expect.equal(Floors.find(floor("Meio-fio", smooth), smooth), "calcada")
			expect.equal(Floors.find(floor("Trilho", smooth), smooth), "metal")
			expect.equal(Floors.find(floor("Xyz", smooth), smooth), nil)
			expect.equal(Floors.kind(floor("Xyz", smooth), smooth), Floors.NEUTRAL)
		end)

		t.test("o atributo Passo, na peça ou no modelo, manda em tudo", function()
			local model = Instance.new("Model")
			local part = floor("Piso", Enum.Material.Grass)
			part.Parent = model
			model:SetAttribute(Floors.ATTRIBUTE, "metal")
			expect.equal(Floors.kind(part, part.Material), "metal")
			part:SetAttribute(Floors.ATTRIBUTE, "madeira")
			expect.equal(Floors.kind(part, part.Material), "madeira")
		end)

		t.test("todo tipo de piso tem som, e cada gravação é válida", function()
			local Sounds = require(StarterPlayer.StarterPlayerScripts.Modules.Steps.Sounds)
			for _, kind in Floors.KINDS do
				expect.truthy(Sounds.LIST[kind])
			end
			for _, layers in Sounds.LIST do
				for _, layer in layers do
					expect.truthy(#layer.takes >= 2)
					for _, take in layer.takes do
						expect.truthy(take.to > take.from and take.volume > 0 and take.volume <= 10)
					end
				end
			end
		end)
	end)

	t.describe("passada", function()
		-- Os pés vão e voltam como na animação de andar: cada ida é um passo.
		local function walk(seconds: number, widest: number, speed: number, fps: number): number
			local state = Stride.new()
			local steps = 0
			for frame = 1, seconds * fps do
				local apart = math.cos(frame / fps * math.pi * 2 / 0.5) * widest
				if Stride.step(state, apart, speed / fps) then
					steps += 1
				end
			end
			return steps
		end

		t.test("um passo para cada pé, em 60 ou 20 quadros por segundo", function()
			expect.near(walk(5, 2, 16, 60), 20, 1)
			expect.near(walk(5, 2, 16, 20), 20, 1)
		end)

		t.test("o corpo balançando não é passo", function()
			expect.equal(walk(2, 0.2, 0, 60), 0)
		end)

		t.test("com a animação parada, conta pela distância", function()
			local state = Stride.new()
			local steps = 0
			for _ = 1, 100 do
				if Stride.step(state, 0, 0.5) then
					steps += 1
				end
			end
			expect.equal(steps, 5)
		end)
	end)

	t.test("/passos volume avisa o cliente e fica salvo", function()
		local Steps = Helpers.requireFresh(script.Parent)
		local player = Helpers.fakePlayer({ UserId = 7, Name = "Ana" })
		local ctx: any = Helpers.makeContext(manifest)
		ctx.data.online[player.UserId] = player
		Steps.init(ctx)
		expect.equal(ctx.commands.run(player, "steps", {})[1].args.volume, 50)
		expect.equal(ctx.commands.run(player, "steps volume", { volume = 80 })[1].key, "steps.volume.set")
		expect.equal(ctx.data.global(player).volume, 80)
		expect.deepEqual(ctx.net.fired[1], { "Volume", player, 80 })
		expect.equal(ctx.commands.run(player, "steps volume", { volume = 0 })[1].key, "steps.volume.off")
	end)

	t.test("o controle do celular grava o mesmo volume, só de 0 a 100", function()
		local Steps = Helpers.requireFresh(script.Parent)
		local player = Helpers.fakePlayer({ UserId = 7, Name = "Ana" })
		local ctx: any = Helpers.makeContext(manifest)
		ctx.data.online[player.UserId] = player
		Steps.init(ctx)
		ctx.net.listeners.Save(player, 20)
		expect.equal(ctx.data.global(player).volume, 20)
		ctx.net.listeners.Save(player, 900)
		ctx.net.listeners.Save(player, -1)
		expect.equal(ctx.data.global(player).volume, 20)
		expect.equal(ctx.commands.run(player, "steps", {})[1].args.volume, 20)
	end)
end
