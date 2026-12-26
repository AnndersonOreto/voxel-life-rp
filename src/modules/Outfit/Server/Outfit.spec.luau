--!strict
-- Testes do Outfit: regras do corpo padrão, aparência com uniforme, peças presas ao corpo,
-- quem pode vestir, renascer de uniforme, trocas no meio da espera, vestiário e /outfit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Style = require(ReplicatedStorage.Shared.Style)
	local Uniforms = require(ReplicatedStorage.Modules.Outfit.Uniforms)
	local manifest = require(ReplicatedStorage.Modules.Outfit)
	local Pieces = require(script.Parent.Pieces)

	local World = Style.World
	local SKIN = Color3.fromRGB(200, 150, 100)
	local LIMBS = {
		Head = Vector3.new(1.2, 1.2, 1.2),
		UpperTorso = Vector3.new(2, 1.6, 1),
		LowerTorso = Vector3.new(2, 0.4, 1),
		LeftUpperArm = Vector3.one,
		LeftLowerArm = Vector3.one,
		LeftHand = Vector3.one,
		RightUpperArm = Vector3.one,
		RightLowerArm = Vector3.one,
		RightHand = Vector3.one,
		LeftUpperLeg = Vector3.one,
		LeftLowerLeg = Vector3.one,
		LeftFoot = Vector3.one,
		RightUpperLeg = Vector3.one,
		RightLowerLeg = Vector3.one,
		RightFoot = Vector3.one,
	}

	local function fakeCharacter(): Model
		local character = Instance.new("Model")
		for name, size in LIMBS do
			local part = Instance.new("Part")
			part.Name = name
			part.Size = size
			part.Parent = character
		end
		Instance.new("Humanoid").Parent = character
		return character
	end

	local function baseDescription(): HumanoidDescription
		local base = Instance.new("HumanoidDescription")
		base.Shirt, base.Pants, base.GraphicTShirt = 11, 22, 33
		for _, name in { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" } do
			(base :: any)[`{name}Color`] = SKIN
		end
		base.HairAccessory = "101"
		base.HatAccessory = "102"
		base.FaceAccessory = "103"
		base.NeckAccessory = "104"
		return base
	end

	local function setup()
		local Outfit = Helpers.requireFresh(script.Parent)
		local ctx = Helpers.makeContext(manifest)
		local calls = { rules = 0, descriptions = {} :: { HumanoidDescription } }
		local hooks: { [string]: (() -> ())? } = {}
		Outfit.services = {
			applyRules = function()
				calls.rules += 1
				local hook = hooks.rules
				if hook then
					hook()
				end
			end,
			applyDescription = function(_: any, description: HumanoidDescription)
				table.insert(calls.descriptions, description)
				local hook = hooks.description
				if hook then
					hook()
				end
			end,
			appliedDescription = baseDescription,
		}
		Outfit.init(ctx)
		local player = Helpers.fakePlayer({ Character = fakeCharacter() })
		return Outfit, ctx, player, calls, hooks
	end

	-- Cor da primeira peça do uniforme com este nome (nil: não tem).
	local function pieceColor(player: any, name: string): Color3?
		local folder = player.Character:FindFirstChild(Pieces.FOLDER)
		local piece = folder and folder:FindFirstChild(name)
		return piece and piece.Color
	end

	t.describe("corpo padrão", function()
		t.test("todos com o mesmo tamanho, mantendo rosto e roupa", function()
			local Outfit = setup()
			local rules = Outfit.bodyRules({ standardBody = true, bulkyAccessories = false }).AvatarRules
			expect.equal(rules.AvatarBodyRules.TorsoOverride, 0)
			expect.equal(rules.AvatarBodyRules.CustomBuildHeight, NumberRange.new(1))
			expect.equal(rules.AvatarBodyRules.HeadOverride, nil)
			expect.equal(rules.AvatarClothingRules, nil)
			expect.equal(rules.AvatarAccessoryRules.BackAccessoryOverride, 0)
			expect.equal(rules.AvatarAccessoryRules.HairAccessoryOverride, nil)
		end)

		t.test("a configuração libera o corpo e os acessórios do jogador", function()
			local Outfit = setup()
			local rules = Outfit.bodyRules({ standardBody = false, bulkyAccessories = true }).AvatarRules
			expect.equal(rules.AvatarBodyRules, nil)
			expect.equal(rules.AvatarAccessoryRules.BackAccessoryOverride, -1)
		end)

		t.test("aplica uma vez por personagem, e de novo ao renascer", function()
			local Outfit, _, player, calls = setup()
			Outfit.refresh(player)
			Outfit.refresh(player)
			expect.equal(calls.rules, 1)
			expect.equal(#calls.descriptions, 0)
			player.Character = fakeCharacter()
			Outfit.refresh(player)
			expect.equal(calls.rules, 2)
		end)

		t.test("acerta a profundidade do corpo, que as regras não cobrem", function()
			local Outfit, _, player, calls = setup()
			Outfit.services.appliedDescription = function()
				local base = baseDescription()
				base.DepthScale = 0.85
				return base
			end
			Outfit.refresh(player)
			expect.equal(calls.descriptions[1].DepthScale, 1)
			expect.equal(calls.descriptions[1].Shirt, 11)
		end)

		t.test("sem personagem não faz nada", function()
			local Outfit, _, player, calls = setup()
			player.Character = nil
			Outfit.refresh(player)
			expect.equal(calls.rules, 0)
		end)
	end)

	t.describe("uniforme", function()
		t.test("os uniformes prontos estão certos e um errado é recusado", function()
			local Outfit = setup()
			for _, uniform in Uniforms.LIST do
				expect.equal(Uniforms.check(uniform), nil)
			end
			local ok =
				pcall(Outfit.define, "x", { title = "a", shirt = "cor_que_nao_existe", pants = "azul", shoes = "azul" })
			expect.falsy(ok)
			expect.truthy(Uniforms.check({ title = "a", shirt = "azul", pants = "azul" }))
			expect.truthy(
				Uniforms.check({ title = "a", shirt = "azul", pants = "azul", shoes = "azul", hat = "coroa" })
			)
		end)

		t.test("tira a roupa e o chapéu, e deixa o cabelo e o rosto", function()
			local Outfit = setup()
			local description = Outfit.describe(baseDescription(), Uniforms.LIST.policial)
			expect.equal(description.Shirt, 0)
			expect.equal(description.Pants, 0)
			expect.equal(description.GraphicTShirt, 0)
			expect.equal(description.HairAccessory, "101")
			expect.equal(description.FaceAccessory, "103")
			expect.equal(description.HatAccessory, "")
			expect.equal(description.NeckAccessory, "")
			expect.equal(description.HeadColor, SKIN)
			expect.equal(description.TorsoColor, World.azul)
			expect.equal(description.LeftArmColor, World.azul)
			expect.equal(description.RightLegColor, World.preto)
		end)

		t.test("de manga curta o braço continua com a cor da pele", function()
			local Outfit = setup()
			local uniform = { title = "a", shirt = "azul", pants = "preto", shoes = "preto", shortSleeves = true }
			expect.equal(Outfit.describe(baseDescription(), uniform).LeftArmColor, SKIN)
			local sleeves = 0
			for _, piece in Pieces.list(uniform, SKIN) do
				if piece.name == "Manga" then
					sleeves += 1
					expect.equal(piece.color, World.azul)
				end
			end
			expect.equal(sleeves, 2)
		end)

		t.test("quem usa cabeça invisível ganha a cabeça padrão no uniforme", function()
			local Outfit = setup()
			local base = baseDescription()
			base.Head = 134082579
			expect.equal(Outfit.describe(base, Uniforms.LIST.medico).Head, 0)
			base.Head = 555
			expect.equal(Outfit.describe(base, Uniforms.LIST.medico).Head, 555)
		end)

		t.test("prende as peças e volta tudo ao tirar", function()
			local Outfit, _, player, calls = setup()
			expect.truthy(Outfit.wear(player, "policial"))
			expect.equal(Outfit.current(player), "policial")
			expect.equal(calls.descriptions[1].TorsoColor, World.azul)
			expect.equal(pieceColor(player, "Mao"), SKIN)
			expect.equal(pieceColor(player, "Sapato"), World.preto)
			local folder = player.Character:FindFirstChild(Pieces.FOLDER)
			expect.equal(#folder:GetChildren(), #Pieces.list(Uniforms.LIST.policial, SKIN))
			Outfit.remove(player)
			expect.equal(Outfit.current(player), nil)
			expect.equal(player.Character:FindFirstChild(Pieces.FOLDER), nil)
			expect.equal(calls.descriptions[#calls.descriptions].Shirt, 11)
			expect.equal(calls.descriptions[#calls.descriptions].TorsoColor, SKIN)
		end)

		t.test("as peças não batem em nada e acompanham o tamanho da parte", function()
			local character = fakeCharacter();
			(character :: any).Head.Size = Vector3.new(2.4, 1.2, 1.2)
			Pieces.attach(character, Uniforms.LIST.policial, SKIN)
			local folder = character:FindFirstChild(Pieces.FOLDER) :: Instance
			for _, part in folder:GetChildren() do
				local piece = part :: Part
				expect.falsy(piece.CanCollide or piece.CanTouch or piece.CanQuery or piece.Anchored)
				expect.truthy(piece.Massless)
			end
			expect.near((folder :: any).Chapeu.Size.X, 1.36 * 2, 1e-3)
			-- vestir outro troca, sem acumular
			Pieces.attach(character, Uniforms.LIST.medico, SKIN)
			expect.equal(#(character :: any)[Pieces.FOLDER]:GetChildren(), #Pieces.list(Uniforms.LIST.medico, SKIN))
		end)

		t.test("renasce de uniforme", function()
			local Outfit, _, player = setup()
			Outfit.wear(player, "medico")
			player.Character = fakeCharacter()
			Outfit.refresh(player)
			expect.truthy(player.Character:FindFirstChild(Pieces.FOLDER))
			expect.equal(pieceColor(player, "Jaleco"), World.branco)
		end)

		t.test("tirou enquanto ainda vestia: termina com a própria roupa", function()
			local Outfit, _, player, calls, hooks = setup()
			Outfit.refresh(player)
			hooks.description = function()
				hooks.description = nil
				Outfit.remove(player)
			end
			Outfit.wear(player, "policial")
			expect.equal(player.Character:FindFirstChild(Pieces.FOLDER), nil)
			expect.equal(calls.descriptions[#calls.descriptions].TorsoColor, SKIN)
		end)

		t.test("renasceu enquanto vestia: o personagem novo fica de uniforme", function()
			local Outfit, _, player, _, hooks = setup()
			hooks.rules = function()
				hooks.rules = nil
				player.Character = fakeCharacter()
				Outfit.refresh(player)
			end
			Outfit.wear(player, "policial")
			expect.truthy(player.Character:FindFirstChild(Pieces.FOLDER))
		end)

		t.test("quem saiu do jogo é esquecido", function()
			local Outfit, _, player = setup()
			Outfit.wear(player, "medico")
			Outfit.forget(player)
			expect.equal(Outfit.current(player), nil)
		end)

		t.test("avisa os outros módulos só quando muda", function()
			local Outfit, _, player = setup()
			local seen = {}
			Outfit.Changed:Connect(function(_: any, name: string?)
				table.insert(seen, name or "nada")
			end)
			Outfit.wear(player, "medico")
			Outfit.wear(player, "medico")
			Outfit.remove(player)
			Outfit.remove(player)
			expect.equal(table.concat(seen, " "), "medico nada")
		end)
	end)

	t.describe("quem pode vestir", function()
		local locker = { fields = { uniforme = "medico" } }

		t.test("sem regra, só a staff", function()
			local Outfit, ctx, player = setup()
			expect.equal(Outfit.useLocker(player, locker), ctx.text("outfit.locker.denied", nil, player))
			expect.equal(Outfit.current(player), nil)
			ctx.perms.grant(player, "outfit.any")
			Outfit.useLocker(player, locker)
			expect.equal(Outfit.current(player), "medico")
		end)

		t.test("a regra da profissão libera, e o vestiário também tira", function()
			local Outfit, ctx, player = setup()
			Outfit.rule("medico", function(who)
				return who == player
			end)
			Outfit.useLocker(player, locker)
			expect.equal(Outfit.current(player), "medico")
			expect.equal(Outfit.useLocker(player, locker), ctx.text("outfit.locker.off", nil, player))
			expect.equal(Outfit.current(player), nil)
			expect.falsy(Outfit.canWear(player, "policial"))
		end)

		t.test("vestiário com uniforme que não existe só avisa", function()
			local Outfit, ctx, player = setup()
			local text = Outfit.useLocker(player, { fields = { uniforme = "nada" } })
			expect.equal(text, ctx.text("outfit.locker.empty", nil, player))
		end)
	end)

	t.describe("/outfit", function()
		t.test("set e reset, com os erros", function()
			local Outfit, ctx, player = setup()
			local target = { userId = 1, name = "Testador", player = player }
			local function run(path: string, args: any): string
				return ctx.commands.run(player, path, args)[1].key
			end
			expect.equal(run("outfit reset", { target = target }), "outfit.err.none")
			expect.equal(run("outfit set", { target = target, uniform = "Policial" }), "outfit.set")
			expect.equal(Outfit.current(player), "policial")
			expect.equal(run("outfit set", { target = target, uniform = "rei" }), "outfit.err.unknown")
			expect.equal(run("outfit reset", { target = target }), "outfit.reset")
			expect.equal(run("outfit reset", { target = { userId = 2, name = "Longe" } }), "outfit.err.notHere")
			expect.equal(run("outfit", {}), "outfit.list")
		end)
	end)
end
