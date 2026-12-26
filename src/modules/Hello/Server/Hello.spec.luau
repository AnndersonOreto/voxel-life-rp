--!strict
-- Testes do módulo modelo Hello: o MODELO de teste de módulo.
-- Copie este arquivo junto com a pasta Hello ao criar um módulo novo.
--
-- O padrão: carregar uma cópia nova do runtime (Helpers.requireFresh), montar um ctx falso
-- (Helpers.makeContext) com o manifesto de verdade, chamar init e testar a API pública e os remotes.
-- As regras gerais do manifesto (descrições, idiomas, permissões) ficam em src/tests/Modules.spec.luau.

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

		-- No idioma pedido: um idioma ou um jogador.
		t.test("cumprimenta no idioma do alvo", function()
			local Hello = setup()
			expect.equal(Hello.greet("Ana", "en"), "Hello, Ana!")
			expect.equal(Hello.greet("Ana", Helpers.fakePlayer({ Language = "en" })), "Hello, Ana!")
			expect.equal(Hello.greet("Ana", Helpers.fakePlayer({ LocaleId = "en-us" })), "Hello, Ana!")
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
			local Hello, ctx = setup()
			Hello.audience = function()
				return {}
			end
			local player = Helpers.fakePlayer({ DisplayName = "Bia" })
			expect.equal(ctx.net:invoke("RequestGreeting", player, nil), "Olá, Bia!")
		end)

		-- Avisa cada jogador pelo evento Greeted, no idioma dele.
		t.test("avisa todos pelo Greeted, cada um no seu idioma", function()
			local Hello, ctx = setup()
			local ana = Helpers.fakePlayer({ Name = "Ana" })
			local bob = Helpers.fakePlayer({ Name = "Bob", Language = "en" })
			Hello.audience = function()
				return { ana, bob }
			end
			ctx.net:invoke("RequestGreeting", Helpers.fakePlayer(), "Caio")
			expect.deepEqual(ctx.net.fired, {
				{ "Greeted", ana, "Olá, Caio!", 1 },
				{ "Greeted", bob, "Hello, Caio!", 1 },
			})
		end)

		-- O total de cumprimentos recebidos fica nos dados salvos do jogador.
		t.test("conta os cumprimentos nos dados salvos", function()
			local Hello, ctx = setup()
			local ana = Helpers.fakePlayer({ Name = "Ana" })
			Hello.audience = function()
				return { ana }
			end
			ctx.net:invoke("RequestGreeting", Helpers.fakePlayer(), "Caio")
			ctx.net:invoke("RequestGreeting", Helpers.fakePlayer(), "Duda")
			expect.equal(ctx.data.player(ana).greetingsReceived, 2)
			expect.deepEqual(ctx.net.fired[2], { "Greeted", ana, "Olá, Duda!", 2 })
		end)

		-- Sem os dados carregados, avisa com 0 e não quebra.
		t.test("sem dados carregados, conta 0", function()
			local Hello, ctx = setup()
			local ana = Helpers.fakePlayer({ Name = "Ana" })
			ctx.data.unready(ana)
			Hello.audience = function()
				return { ana }
			end
			ctx.net:invoke("RequestGreeting", Helpers.fakePlayer(), "Caio")
			expect.deepEqual(ctx.net.fired, { { "Greeted", ana, "Olá, Caio!", 0 } })
		end)

		-- Dispara o evento público para outros módulos.
		t.test("dispara Hello.Greeted", function()
			local Hello, ctx = setup()
			Hello.audience = function()
				return {}
			end
			local received: string? = nil
			Hello.Greeted:Connect(function(_, text)
				received = text
			end)
			ctx.net:invoke("RequestGreeting", Helpers.fakePlayer(), "Duda")
			expect.equal(received, "Olá, Duda!")
		end)
	end)

	t.describe("pontos de interação", function()
		-- O menu usa o preço que está no ponto agora, não um número do código.
		t.test("o preço do menu vem do ponto", function()
			local Hello, ctx = setup()
			Hello.points(ctx)
			local menu = ctx.interact.use(Helpers.fakePlayer(), "atendente", { preco = 7 })
			expect.equal(menu.options[1].price, 7)
			expect.equal(menu.options[2].price, 21)
		end)

		-- Escolher devolve o aviso no idioma de quem escolheu.
		t.test("avisa o que foi escolhido, no idioma do jogador", function()
			local Hello, ctx = setup()
			Hello.points(ctx)
			local bob = Helpers.fakePlayer({ Language = "en" })
			expect.equal(ctx.interact.choose(bob, "atendente", { preco = 7 }, "agua"), "You chose: Water")
		end)

		-- Aceitar troca o menu; "agora não" fecha (nil).
		t.test("o círculo troca de menu ou fecha", function()
			local Hello, ctx = setup()
			Hello.points(ctx)
			local ana = Helpers.fakePlayer()
			expect.equal(ctx.interact.choose(ana, "trabalho", nil, "aceitar").title, "Trabalho aceito!")
			expect.equal(ctx.interact.choose(ana, "trabalho", nil, "agora_nao"), nil)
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
	end)
end
