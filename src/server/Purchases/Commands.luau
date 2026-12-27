--!strict
-- /purchases <jogador>: as compras com Robux de um jogador (administrador+), também de quem está
-- fora do jogo.

local PurchaseCommands = {}

PurchaseCommands.MODULE = "Compras"
PurchaseCommands.SHOWN = 15

PurchaseCommands.NODES = {
	["purchases.view"] = { description = "core.node.purchasesView", default = "administrador" },
}

PurchaseCommands.COMMANDS = {
	purchases = {
		description = "core.cmd.purchases",
		icon = "🧾",
		permission = "purchases.view",
		aliases = { "compras" },
		args = { { name = "target", type = "player" } },
	},
}

function PurchaseCommands.install(service: any, permissions: any, purchases: any)
	permissions.forModule(PurchaseCommands.MODULE, PurchaseCommands.NODES)
	service.register(PurchaseCommands.MODULE, PurchaseCommands.COMMANDS, permissions.admin.declared())

	service.on(PurchaseCommands.MODULE, "purchases", function(call)
		local target = call.args.target
		local ok, list = pcall(purchases.historyAsync, target.userId)
		if not ok then
			call.fail("core.cmd.purchases.error")
			return
		end
		if list == nil or #list == 0 then
			call.reply("core.cmd.purchases.none", { name = target.name })
			return
		end
		local total = 0
		for _, entry in list do
			total += entry.robux
		end
		call.reply("core.cmd.purchases.header", { name = target.name, count = #list, robux = total })
		local lines = {}
		for index = 1, math.min(#list, PurchaseCommands.SHOWN) do
			local entry = list[index]
			local name = purchases.nameOf(entry.product)
			table.insert(
				lines,
				`{os.date("!%d/%m/%Y %H:%M", entry.at)} · {if name then call.text(name) else entry.product} · {entry.robux} Robux`
			)
		end
		call.raw(table.concat(lines, "\n"))
	end)
end

return PurchaseCommands
