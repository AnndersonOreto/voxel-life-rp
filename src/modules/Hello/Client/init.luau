--!strict
-- Runtime do Hello no cliente: pede um cumprimento ao entrar, mostra os que chegam
-- e reage à troca de idioma (exemplo de texto que muda na hora).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local Hello = {}

local received = 0

function Hello.init(ctx: Types.Context)
	ctx.net:on("Greeted", function(text: string)
		received += 1
		ctx.log:info("chegou um cumprimento: %s (%s)", text, ctx.plural("hello.seen", received))
	end)
	-- Uma tela de verdade redesenharia os textos aqui.
	ctx.languageChanged:Connect(function()
		ctx.log:info("%s", ctx.text("hello.language"))
	end)
end

function Hello.start(ctx: Types.Context)
	local reply = ctx.net:invoke("RequestGreeting")
	ctx.log:info("o servidor respondeu: %s", tostring(reply))
end

return Hello
