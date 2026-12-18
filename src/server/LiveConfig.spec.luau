--!strict
-- Testes da leitura dos ajustes ao vivo (ConfigService do Roblox + ajustes locais).

local ServerStorage = game:GetService("ServerStorage")

local LiveConfig = require(script.Parent.LiveConfig)

return function(t)
	local expect = t.expect
	local FakeConfigService = require(ServerStorage.Tests.Mocks.ConfigService)

	local function make(initial: { [string]: any }?)
		local service = FakeConfigService.new(initial)
		local source = LiveConfig.new({ service = service, retrySeconds = 0 })
		return source, service
	end

	-- Lê o objeto publicado com o nome do módulo.
	t.test("lê o valor publicado", function()
		local source = make({ Hello = { maxNameLength = 5 } })
		expect.deepEqual(source.read("Hello"), { maxNameLength = 5 })
		expect.equal(source.read("Economy"), nil)
	end)

	-- Publicar no painel atualiza a leitura e avisa quem escuta.
	t.test("publicação nova chega e avisa", function()
		local source, service = make({ Hello = { maxNameLength = 5 } })
		local count = 0
		source.changed:Connect(function()
			count += 1
		end)
		service:publish("Hello", { maxNameLength = 8 })
		expect.equal(count, 1)
		expect.deepEqual(source.read("Hello"), { maxNameLength = 8 })
	end)

	-- O ajuste local vence o publicado, sem apagar as outras chaves publicadas.
	t.test("ajuste local vence o publicado", function()
		local source = make({ Hello = { maxNameLength = 5, greeting = "hello.greeting" } })
		source.setLocal("Hello", "maxNameLength", 3)
		expect.deepEqual(source.read("Hello"), { maxNameLength = 3, greeting = "hello.greeting" })
	end)

	-- Limpar o ajuste local volta ao publicado.
	t.test("clearLocal volta ao publicado", function()
		local source = make({ Hello = { maxNameLength = 5 } })
		source.setLocal("Hello", "maxNameLength", 3)
		source.clearLocal("Hello", "maxNameLength")
		expect.deepEqual(source.read("Hello"), { maxNameLength = 5 })
	end)

	-- Se o Roblox não responde, o jogo segue com os padrões e tenta de novo no reload.
	t.test("sem resposta do Roblox usa padrões e recupera no refresh", function()
		local service = FakeConfigService.new({ Hello = { maxNameLength = 5 } })
		service:failNext("GetConfigAsync")
		local source = LiveConfig.new({ service = service, retrySeconds = 0 })
		expect.equal(source.read("Hello"), nil)
		source.refresh()
		expect.deepEqual(source.read("Hello"), { maxNameLength = 5 })
	end)

	-- refresh busca os valores publicados de novo e avisa.
	t.test("refresh atualiza e avisa", function()
		local source, service = make({})
		local count = 0
		source.changed:Connect(function()
			count += 1
		end)
		source.refresh()
		expect.equal(service.calls.Refresh, 1)
		expect.equal(count, 1)
	end)
end
