--!strict
-- Runtime do Cash no servidor: dono do saldo, da loja e do tempo dos efeitos.
--
-- Uma compra na loja confere tudo e só então cobra e entrega, sem esperar nada no meio. O que se
-- compra vale na hora: não vira item do inventário, para não se perder na morte nem passar para
-- outro jogador.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.Cash.Rules)
local Switches = require(script.Switches)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Cash = {}

local TICK_SECONDS = 1
local SWITCH_SECONDS = 60 -- de quanto em quanto tempo olha o que o dono desligou em outra cidade
local NOTICE_SECONDS = 6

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
local switches: any

-- O que cada item faz. check: a chave de texto de por que não dá para comprar agora, ou nil.
-- use: entrega; não pode falhar depois do check, a não ser devolvendo false (aí não cobra).
type Effect = {
	check: (player: any, section: Rules.Section) -> (string?, { [string]: any }?),
	use: (player: any, section: Rules.Section) -> boolean,
}

local function kitWait(section: Rules.Section): number
	return Rules.wait(section.used.kit_premium, Cash.services.now(), context.config.kitWaitMinutes)
end

local EFFECTS: { [string]: Effect } = {
	energetico = {
		check = function(_, section)
			local config = context.config
			local after = (section.effects.energetico or 0) + config.energeticoMinutes * 60
			if after > math.max(config.energeticoMaxMinutes, config.energeticoMinutes) * 60 then
				return "cash.err.energeticoMax", { minutes = config.energeticoMaxMinutes }
			end
			return nil, nil
		end,
		use = function(player, section)
			section.effects.energetico = (section.effects.energetico or 0) + context.config.energeticoMinutes * 60
			vitals.setStaminaBoost(player, context.config.energeticoTimes)
			return true
		end,
	},
	kit_premium = {
		check = function(_, section)
			local wait = kitWait(section)
			if wait > 0 then
				return "cash.err.kitWait", { time = Rules.clock(wait) }
			end
			return nil, nil
		end,
		use = function(player, section)
			if not vitals.heal(player, math.huge) then
				return false
			end
			section.used.kit_premium = Cash.services.now()
			return true
		end,
	},
}
-- Por que o use devolveu false.
local REFUSED = { kit_premium = "cash.err.kitFull" }

local function stateOf(section: Rules.Section): any
	return {
		cash = section.cash,
		effects = table.clone(section.effects),
		waits = { kit_premium = kitWait(section) },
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

-- Compra um item. price: o que o jogador viu na tela. Devolve (deu certo, chave de texto, valores).
function Cash.buy(player: any, id: string, price: number): (boolean, string, { [string]: any }?)
	local item, effect = Rules.item(id), EFFECTS[id]
	if item == nil or effect == nil then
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
	end
	local problem, args = effect.check(player, section)
	if problem then
		return false, problem, args
	end
	if not effect.use(player, section) then
		return false, REFUSED[id] or "cash.err.item", nil
	end
	Rules.apply(section, { n = -now, at = Cash.services.now(), key = `cash.item.{id}` })
	context.data.saveNow(player)
	send(player, section)
	return true, `cash.bought.{id}`, { minutes = context.config.energeticoMinutes }
end

-- Desconta o tempo de jogo dos efeitos de quem está aqui.
function Cash.tick(player: any, seconds: number)
	local section = context.data.global(player)
	if section == nil or next(section.effects) == nil then
		return
	end
	local ended = false
	for id, left in table.clone(section.effects) do
		if left > seconds then
			section.effects[id] = left - seconds
		else
			section.effects[id] = nil
			ended = true
			if id == "energetico" then
				vitals.setStaminaBoost(player, 1)
			end
			context.hud.label(player, "baixo", `cash.ended.{id}`, nil, { seconds = NOTICE_SECONDS })
		end
	end
	if ended then
		send(player, section)
	end
end

local function ready(player: any)
	local section = context.data.global(player)
	if section then
		if section.effects.energetico then
			vitals.setStaminaBoost(player, context.config.energeticoTimes)
		end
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
	-- Mudou o tempo de espera ou a força do energético: vale na hora.
	ctx.configChanged:Connect(function()
		for _, player in Cash.services.players() do
			ready(player)
		end
	end)
	task.spawn(function()
		while true do
			Cash.refreshAsync()
			task.wait(SWITCH_SECONDS)
		end
	end)
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(TICK_SECONDS)
			local now = os.clock()
			for _, player in Cash.services.players() do
				Cash.tick(player, now - last)
			end
			last = now
		end
	end)
end

return Cash
