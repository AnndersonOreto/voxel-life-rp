--!strict
-- Exemplo para os testes do Loader. Não é um módulo do jogo.
local Tuned = {}

function Tuned.init(ctx)
	Tuned.ctx = ctx
	Tuned.priceAtInit = ctx.config.price
	Tuned.changes = {}
	ctx.configChanged:Connect(function(keys)
		table.insert(Tuned.changes, keys)
	end)
end

return Tuned
