--!strict
-- Runtime do Hello no servidor: o MODELO de runtime.
--
-- init(ctx)  : prepara o módulo. Roda em ordem, depois das dependências. Não deve esperar (yield).
-- start(ctx) : começa a rodar. Cada módulo tem sua thread; aqui pode esperar.
-- O resto da tabela é a API pública: outros módulos usam via ctx.getModule("Hello").

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Hello = {}

-- Evento público: (player, texto)
Hello.Greeted = Signal.new()

local context: Types.Context

-- Quem recebe o aviso Greeted. Os testes trocam por jogadores falsos.
function Hello.audience(): { any }
	return Players:GetPlayers()
end

-- API pública: monta o cumprimento para um nome, no idioma do alvo
-- (um Player, um idioma como "en", ou nil para pt-br).
function Hello.greet(name: string, target: any?): string
	local maxLength = context.config.maxNameLength
	local cleanName = string.sub(name, 1, maxLength)
	return context.text(context.config.greeting, { name = cleanName }, target)
end

-- Soma um cumprimento recebido nos dados salvos do jogador e devolve o total.
-- Se os dados ainda não carregaram, não conta (devolve 0).
function Hello.countGreeting(player: any): number
	local saved = context.data and context.data.player(player)
	if saved == nil then
		return 0
	end
	saved.greetingsReceived += 1
	return saved.greetingsReceived
end

function Hello.init(ctx: Types.Context)
	context = ctx

	-- Exemplo de reação a um ajuste ao vivo. O greet já lê ctx.config na hora,
	-- então aqui só registramos; um módulo com cache recalcularia o que depende do valor.
	ctx.configChanged:Connect(function(keys: { string })
		ctx.log:info("configuração mudou: %s", table.concat(keys, ", "))
	end)

	ctx.net:handle("RequestGreeting", function(player: Player, name: string?)
		-- Espera os dados de quem pediu (o pedido pode chegar antes de carregarem).
		if ctx.data then
			ctx.data.waitForPlayer(player, 10)
		end
		local who = name or player.DisplayName
		local text = Hello.greet(who, player)
		ctx.log:info("%s pediu um cumprimento: %s", player.Name, text)
		Hello.Greeted:Fire(player, text)
		-- Cada jogador recebe o texto no próprio idioma, e o contador salvo dele sobe.
		for _, other in Hello.audience() do
			ctx.net:fire("Greeted", other, Hello.greet(who, other), Hello.countGreeting(other))
		end
		return text
	end)

	-- /hello [nome]: responde só para quem digitou, no idioma dele.
	if ctx.commands then
		ctx.commands.on("hello", function(call)
			local who = call.args.name or call.player.DisplayName
			call.ok(ctx.config.greeting, { name = string.sub(who, 1, ctx.config.maxNameLength) })
		end)
	end
end

function Hello.start(ctx: Types.Context)
	ctx.languageChanged:Connect(function(player: Player, language: string)
		ctx.log:info("%s agora joga em %s", player.Name, language)
	end)
	ctx.log:info("pronto")
end

return Hello
