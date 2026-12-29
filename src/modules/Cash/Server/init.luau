--!strict
-- Runtime do Cash no servidor: dono do saldo, da loja e do que os itens dela fazem.
--
-- Uma compra na loja confere tudo e só então cobra e entrega, sem esperar nada no meio. O que se
-- compra vai para o inventário (decisão do dono em 27/12) e se comporta como qualquer item: usa
-- quando quiser, perde ao morrer e dá para largar no chão.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Goods = require(ReplicatedStorage.Modules.Cash.Goods)
local Rules = require(ReplicatedStorage.Modules.Cash.Rules)
local Switches = require(script.Switches)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Cash = {}

local SWITCH_SECONDS = 60 -- de quanto em quanto tempo olha o que o dono desligou em outra cidade

-- O que mexe no Roblox de verdade (os testes trocam).
Cash.services = {
	now = os.time,
	players = function(): { any }
		return Players:GetPlayers()
	end,
	store = nil :: any,
}

local context: Types.Context
local vitals: any
local inventory: any
local switches: any

-- Quanto falta para o jogador usar outro kit, em segundos.
local function kitWait(section: Rules.Section): number
	return Rules.wait(section.used.kit_premium, Cash.services.now(), context.config.kitWaitMinutes)
end

local function stateOf(section: Rules.Section): any
	return {
		cash = section.cash,
		off = switches.list(),
	}
end

local function send(player: any, section: Rules.Section)
	context.net:fire("State", player, stateOf(section))
end

local function sendAll()
	for _, player in Cash.services.players() do
		local section = context.data.global(player)
		if section then
			send(player, section)
		end
	end
end

-- Quanto Cash o jogador tem (nil: ainda carregando).
function Cash.get(player: any): number?
	local section = context.data.global(player)
	return if section then section.cash else nil
end

-- Cobra por algo de outro módulo (o plano Max do Hospital). key: a chave do texto no histórico.
-- Devolve (deu certo, chave do problema, valores). Entregue e chame ctx.data.saveNow logo depois.
function Cash.spend(player: any, amount: number, key: string): (boolean, string?, { [string]: any }?)
	local section = context.data.global(player)
	if section == nil then
		return false, "cash.err.loading", nil
	elseif section.cash < amount then
		return false, "cash.err.poor", { missing = amount - section.cash }
	end
	Rules.apply(section, { n = -amount, at = Cash.services.now(), key = key })
	send(player, section)
	return true, nil, nil
end

-- Compra um item, que vai para o inventário. price: o que o jogador viu na tela. Devolve
-- (deu certo, chave de texto, valores).
function Cash.buy(player: any, id: string, price: number): (boolean, string, { [string]: any }?)
	local item = Rules.item(id)
	if item == nil then
		return false, "cash.err.item", nil
	end
	local section = context.data.global(player)
	if section == nil then
		return false, "cash.err.loading", nil
	elseif switches.isOff(id) then
		return false, "cash.err.off", nil
	end
	local now = context.config[item.price]
	if price ~= now then
		return false, "cash.err.price", nil
	elseif section.cash < now then
		return false, "cash.err.poor", { missing = now - section.cash }
	elseif inventory.room(player, id) < 1 then
		return false, "cash.err.full", nil
	end
	Rules.apply(section, { n = -now, at = Cash.services.now(), key = `cash.item.{id}` })
	inventory.give(player, id, 1)
	context.data.saveNow(player)
	send(player, section)
	return true, "cash.bought", nil
end

-- O que os itens fazem ----------------------------------------------------------------------

-- Dá para tomar um energético agora? Só no descanso do treino, e uma vez em cada um.
local function canDrink(player: any): (boolean, string?)
	local reason = "cash.err.noRest"
	for _, kind in { "vida", "stamina" } do -- o descanso da força e o da stamina
		local left, cut = vitals.rest(player, kind)
		if left == nil then
			return false, "cash.err.loading"
		elseif left > 0 and not cut then
			return true, nil
		elseif left > 0 then
			reason = "cash.err.restCut"
		end
	end
	return false, reason
end

local function drink(player: any): (boolean, string?)
	local ok, reason = canDrink(player)
	if not ok then
		return false, reason
	end
	return vitals.halveRest(player), nil
end

local function useKit(player: any): (boolean, string?, { [string]: any }?)
	local section = context.data.global(player)
	if section == nil then
		return false, "cash.err.loading", nil
	end
	local wait = kitWait(section)
	if wait > 0 then
		return false, "cash.err.kitWait", { time = Text.clock(wait) }
	elseif not vitals.heal(player, math.huge) then
		return false, "cash.err.kitFull", nil
	end
	section.used.kit_premium = Cash.services.now()
	return true, nil, nil
end

local function registerItems()
	for id, item in Goods.items do
		inventory.define(id, item)
	end
	inventory.onUse("energetico", drink, {
		how = "beber",
		seconds = function(): number
			return context.config.energeticoSeconds
		end,
		check = canDrink,
	})
	inventory.onUse("kit_premium", useKit)
end

local function ready(player: any)
	local section = context.data.global(player)
	if section then
		send(player, section)
	end
end

-- Staff ---------------------------------------------------------------------------------

-- Uma cópia da seção de alguém, com o que ainda espera por ele. nil: nunca jogou; false: não deu.
local function readAsync(call: any): (any, boolean?)
	local target = call.args.target
	local ok, section, pending, online = pcall(context.data.peekAsync, "global", target.userId)
	if not ok then
		context.log:warn("não deu para ler o Cash de %s: %s", target.name, tostring(section))
		call.fail("cash.err.read")
		return false, nil
	elseif section == nil then
		call.fail("cash.err.stranger", { name = target.name })
		return nil, nil
	end
	for _, operation in pending do
		Rules.apply(section, operation)
	end
	return section, online
end

local function changeAsync(call: any, way: string)
	local target, amount = call.args.target, call.args.amount
	if way == "take" and target.userId ~= call.player.UserId then
		local above = context.perms.outranksAsync(call.player, target.player or target.userId)
		if above == nil then
			call.fail("cash.err.read")
			return
		elseif not above then
			call.fail("cash.err.rank", { name = target.name })
			return
		end
	end
	local section, online = readAsync(call)
	if not section then
		return
	end
	if way == "take" and amount > section.cash then
		call.fail("cash.err.targetPoor", { name = target.name, amount = section.cash })
		return
	end
	local operation: Rules.Operation = {
		n = if way == "take" then -amount else amount,
		at = Cash.services.now(),
		key = `cash.entry.{way}`,
		args = if call.args.reason then { reason = call.args.reason } else nil,
		upTo = if way == "take" then true else nil,
	}
	-- section é uma cópia: mostra como fica, e recusa antes o que passaria do teto.
	if not Rules.apply(section, operation) then
		call.fail("cash.err.ceiling", { amount = Rules.MAX })
		return
	end
	local ok, problem = context.data.sendAsync("global", target.userId, operation, {
		notice = { key = `cash.notice.{way}`, args = { amount = amount } },
	})
	if not ok then
		context.log:warn("/cash %s em %s não foi feito: %s", way, target.name, tostring(problem))
		call.fail("cash.err.staff")
		return
	end
	call.ok("cash.staff.done", { name = target.name, amount = section.cash })
	if not online then
		call.reply("cash.staff.later", { name = target.name })
	end
end

local function historyAsync(call: any)
	local section = readAsync(call)
	if not section then
		return
	end
	call.reply("cash.history", { name = call.args.target.name, amount = section.cash })
	if #section.history == 0 then
		call.reply("cash.history.empty")
	end
	for index = 1, math.min(#section.history, Rules.STAFF_SHOWN) do
		local entry = section.history[index]
		local reason = entry.args and entry.args.reason
		local what = context.text(entry.key, entry.args, call.player)
		call.reply("cash.history.line", {
			date = os.date("!%d/%m %H:%M", entry.at),
			what = if reason then `{what} ({reason})` else what,
			amount = if entry.n > 0 then `+{entry.n}` else `{entry.n}`,
		})
	end
end

local function switchAsync(call: any, on: boolean)
	local id = call.args.item
	local ok, problem = switches.setAsync(id, on)
	if not ok then
		context.log:warn("a loja de Cash não mudou: %s", tostring(problem))
		call.fail("cash.err.staff")
		return
	end
	sendAll()
	call.ok(if on then "cash.staff.on" else "cash.staff.off", {
		item = context.text(`cash.item.{id}`, nil, call.player),
	})
end

local function registerCommands(commands: any)
	commands.on("store", function(call)
		context.net:fire("Open", call.player)
	end)
	commands.on("cash", function(call)
		local amount = Cash.get(call.player)
		if amount then
			call.reply("cash.mine", { amount = amount })
		else
			call.fail("cash.err.loading")
		end
	end)
	commands.on("cash give", function(call)
		changeAsync(call, "give")
	end)
	commands.on("cash take", function(call)
		changeAsync(call, "take")
	end)
	commands.on("cash history", historyAsync)
	commands.on("cashshop item enable", function(call)
		switchAsync(call, true)
	end)
	commands.on("cashshop item disable", function(call)
		switchAsync(call, false)
	end)
end

-- Início ---------------------------------------------------------------------------------

function Cash.init(ctx: Types.Context)
	context = ctx
	vitals = ctx.getModule("Vitals")
	inventory = ctx.getModule("Inventory")
	switches = Switches.new(Cash.services.store)

	ctx.data.onMessage(function(player: any, section: any, body: any): string?
		if not Rules.valid(body) then
			return "mudança inválida"
		elseif not Rules.apply(section, body) then
			return "sem saldo ou acima do teto"
		end
		send(player, section)
		return nil
	end)

	for _, pack in Rules.PACKS do
		ctx.purchases.product(pack.key, {
			name = `cash.product.{pack.amount}`,
			grant = function(player: any, receipt: any): boolean
				local ok, problem = ctx.data.sendAsync("global", player.UserId, {
					n = pack.amount,
					at = Cash.services.now(),
					key = "cash.entry.pack",
				}, {
					id = `compra:{receipt.PurchaseId}`,
					notice = { key = "cash.notice.bought", args = { amount = pack.amount } },
				})
				if not ok then
					ctx.log:error("o Cash comprado por %s não foi somado: %s", player.Name, tostring(problem))
				end
				return ok
			end,
		})
	end

	ctx.net:handle("Buy", function(player: any, id: string, price: number)
		local ok, key, args = Cash.buy(player, id, price)
		return { ok = ok, message = ctx.text(key, args, player) }
	end)
	registerItems()
	registerCommands(ctx.commands)

	if ctx.panel then
		ctx.panel.profile(function(target: any, viewer: any): any
			local ok, section = pcall(ctx.data.peekAsync, "global", target.userId)
			if not ok or section == nil then
				return nil
			end
			return { { label = ctx.text("cash.name", nil, viewer), value = tostring(section.cash) } }
		end)
	end
end

-- Lê o que está desligado e, se mudou, conta a quem está aqui.
function Cash.refreshAsync()
	local changed, problem = switches.loadAsync()
	if problem then
		context.log:warn("não deu para ler os itens desligados da loja: %s", problem)
	elseif changed then
		sendAll()
	end
end

function Cash.start(ctx: Types.Context)
	ctx.data.onPlayerReady(ready)
	task.spawn(function()
		while true do
			Cash.refreshAsync()
			task.wait(SWITCH_SECONDS)
		end
	end)
end

return Cash
