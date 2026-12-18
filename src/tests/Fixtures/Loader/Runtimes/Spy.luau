--!strict
-- Exemplo para os testes do Loader. Não é um módulo do jogo.
local Spy = {}

function Spy.init(ctx)
	-- Pode usar Chat (declarado), mas não Mail (não declarado).
	Spy.chat = ctx.getModule("Chat")
	Spy.mailAllowed = pcall(ctx.getModule, "Mail")
end

return Spy
