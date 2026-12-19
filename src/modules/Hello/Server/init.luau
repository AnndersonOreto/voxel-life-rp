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

function Hello.init(ctx: Types.Context)
	context = ctx

	-- Exemplo de reação a um ajuste ao vivo. O greet já lê ctx.config na hora,
	-- então aqui só registramos; um módulo com cache recalcularia o que depende do valor.
	ctx.configChanged:Connect(function(keys: { string })
		ctx.log:info("configuração mudou: %s", table.concat(keys, ", "))
	end)

	ctx.net:handle("RequestGreeting", function(player: Player, name: string?)
		local who = name or player.DisplayName
		local text = Hello.greet(who, player)
		ctx.log:info("%s pediu um cumprimento: %s", player.Name, text)
		Hello.Greeted:Fire(player, text)
		-- Cada jogador recebe o texto no próprio idioma.
		for _, other in Hello.audience() do
			ctx.net:fire("Greeted", other, Hello.greet(who, other))
		end
		return text
	end)
end

function Hello.start(ctx: Types.Context)
	ctx.languageChanged:Connect(function(player: Player, language: string)
		ctx.log:info("%s agora joga em %s", player.Name, language)
	end)
	ctx.log:info("pronto")
end

return Hello
