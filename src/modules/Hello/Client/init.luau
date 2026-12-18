--!strict
-- Runtime do Hello no cliente: pede um cumprimento ao entrar e mostra os que chegam.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local Hello = {}

function Hello.init(ctx: Types.Context)
	ctx.net:on("Greeted", function(text: string)
		ctx.log:info("chegou um cumprimento: %s", text)
	end)
end

function Hello.start(ctx: Types.Context)
	local reply = ctx.net:invoke("RequestGreeting")
	ctx.log:info("o servidor respondeu: %s", tostring(reply))
end

return Hello
