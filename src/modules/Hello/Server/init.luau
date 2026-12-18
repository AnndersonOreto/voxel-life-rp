--!strict
-- Runtime do Hello no servidor: o MODELO de runtime.
--
-- init(ctx)  : prepara o módulo. Roda em ordem, depois das dependências. Não deve esperar (yield).
-- start(ctx) : começa a rodar. Cada módulo tem sua thread; aqui pode esperar.
-- O resto da tabela é a API pública: outros módulos usam via ctx.getModule("Hello").

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Hello = {}

-- Evento público: (player, texto)
Hello.Greeted = Signal.new()

local context: Types.Context

-- API pública: monta o cumprimento para um nome.
function Hello.greet(name: string): string
	local maxLength = context.config.maxNameLength
	local cleanName = string.sub(name, 1, maxLength)
	return context.text(context.config.greeting, { name = cleanName })
end

function Hello.init(ctx: Types.Context)
	context = ctx

	-- Exemplo de reação a um ajuste ao vivo. O greet já lê ctx.config na hora,
	-- então aqui só registramos; um módulo com cache recalcularia o que depende do valor.
	ctx.configChanged:Connect(function(keys: { string })
		ctx.log:info("configuração mudou: %s", table.concat(keys, ", "))
	end)

	ctx.net:handle("RequestGreeting", function(player: Player, name: string?)
		local text = Hello.greet(name or player.DisplayName)
		ctx.log:info("%s pediu um cumprimento: %s", player.Name, text)
		Hello.Greeted:Fire(player, text)
		ctx.net:fireAll("Greeted", text)
		return text
	end)
end

function Hello.start(ctx: Types.Context)
	ctx.log:info("pronto")
end

return Hello
