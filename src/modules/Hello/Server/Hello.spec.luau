--!strict
-- Testes do módulo modelo Hello: o MODELO de teste de módulo.
-- Copie este arquivo junto com a pasta Hello ao criar um módulo novo.
--
-- O padrão: carregar uma cópia nova do runtime (Helpers.requireFresh), montar um ctx falso
-- (Helpers.makeContext) com o manifesto de verdade, chamar init e testar a API pública e os remotes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local manifest = require(ReplicatedStorage.Modules.Hello)

	-- Um Hello novo, já iniciado, para cada teste.
	local function setup(configOverrides: { [string]: any }?)
		local Hello = Helpers.requireFresh(script.Parent)
		local ctx = Helpers.makeContext(manifest)
		for key, value in configOverrides or {} do
			ctx.config[key] = value
		end
		Hello.init(ctx)
		return Hello, ctx
	end

	t.describe("greet", function()
		-- Monta o cumprimento com o texto em pt-br do manifesto.
		t.test("cumprimenta pelo nome", function()
			local Hello = setup()
			expect.equal(Hello.greet("Ana"), "Olá, Ana!")
		end)

		-- Nomes compridos são cortados no tamanho da configuração.
		t.test("corta nome comprido", function()
			local Hello = setup({ maxNameLength = 3 })
			expect.equal(Hello.greet("Anabela"), "Olá, Ana!")
		end)
	end)

	t.describe("RequestGreeting", function()
		-- Sem nome, usa o nome de exibição de quem pediu e responde com o texto.
		t.test("responde com o nome de quem pediu", function()
			local _, ctx = setup()
			local player = Helpers.fakePlayer({ DisplayName = "Bia" })
			expect.equal(ctx.net:invoke("RequestGreeting", player, nil), "Olá, Bia!")
		end)

		-- Avisa todos os jogadores pelo evento Greeted.
		t.test("avisa todos pelo Greeted", function()
			local _, ctx = setup()
			ctx.net:invoke("RequestGreeting", Helpers.fakePlayer(), "Caio")
			expect.deepEqual(ctx.net.firedAll, { { "Greeted", "Olá, Caio!" } })
		end)

		-- Dispara o evento público para outros módulos.
		t.test("dispara Hello.Greeted", function()
			local Hello, ctx = setup()
			local received: string? = nil
			Hello.Greeted:Connect(function(_, text)
				received = text
			end)
			ctx.net:invoke("RequestGreeting", Helpers.fakePlayer(), "Duda")
			expect.equal(received, "Olá, Duda!")
		end)
	end)

	t.describe("configuração", function()
		-- O greet lê ctx.config na hora: um ajuste ao vivo vale no próximo cumprimento.
		t.test("usa o valor ajustado ao vivo", function()
			local Hello, ctx = setup()
			ctx.config.maxNameLength = 2
			expect.equal(Hello.greet("Anabela"), "Olá, An!")
		end)

		-- O módulo escuta o aviso de mudança (o modelo para módulos com cache).
		t.test("escuta configChanged", function()
			local _, ctx = setup()
			expect.truthy(ctx.configChanged)
			ctx.configChanged:Fire({ "maxNameLength" })
		end)

		-- As regras do manifesto estão coerentes com os padrões.
		t.test("ConfigRules válidas", function()
			local ConfigLayer = require(ReplicatedStorage.Shared.Core.ConfigLayer)
			expect.equal(ConfigLayer.validateRules(manifest.Config, manifest.ConfigRules), nil)
		end)
	end)

	t.describe("manifesto", function()
		-- Todo texto usado pelo módulo existe nos dois idiomas.
		t.test("tem os mesmos textos em pt-br e en", function()
			local locale = manifest.Locale :: any
			for key in locale["pt-br"] do
				expect.truthy(locale.en[key])
			end
			for key in locale.en do
				expect.truthy(locale["pt-br"][key])
			end
		end)

		-- Todo comando usa uma permissão declarada.
		t.test("comandos usam permissões declaradas", function()
			for _, command in manifest.Commands or {} do
				expect.truthy((manifest.Permissions :: any)[command.permission])
			end
		end)
	end)
end
