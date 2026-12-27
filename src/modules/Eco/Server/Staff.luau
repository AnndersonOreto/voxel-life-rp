--!strict
-- Os comandos da staff para o dinheiro dos jogadores (VOX-46): /eco give, take, set, reset, freeze
-- e unfreeze, também para quem está fora do jogo ou em outra cidade (-c). O motivo não vai no aviso
-- ao jogador: fica no extrato que a staff vê (/eco history) e no /logs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.Eco.Rules)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Staff = {}

Staff.CONFIRM_SECONDS = 30 -- /eco reset: tempo para repetir com confirm

local ACCOUNTS = { banco = Rules.BANK, carteira = Rules.WALLET }

-- O que o módulo empresta: now() e accountAsync(target, cidade).
export type Api = {
	now: () -> number,
	accountAsync: (target: any, other: Types.CityInfo?) -> (any, boolean?),
}

-- A cidade do -c, com a temporada dela: nil é a deste servidor. false: não existe ou não deu para
-- ler (a resposta já foi dada).
function Staff.cityAsync(ctx: any, call: any): any
	if call.city == nil or (ctx.city and call.city == ctx.city.id) then
		return nil
	end
	local Cities = ctx.getModule("Cities")
	local known = false
	for _, def in Cities.list() do
		known = known or def.id == call.city
	end
	if not known then
		call.fail("eco.err.city", { city = call.city })
		return false
	end
	local season = Cities.seasonAsync(call.city)
	if season == nil then
		call.fail("eco.err.read")
		return false
	end
	return { id = call.city, season = season }
end

-- Tirar dinheiro ou congelar: só de quem tem cargo abaixo. Em si mesmo pode, menos se descongelar
-- (só o dono).
local function allowedAsync(ctx: any, call: any, command: string): boolean
	local target = call.args.target
	if command == "give" then
		return true
	elseif target.userId == call.player.UserId then
		local _, owner = ctx.perms.rankAsync(call.player)
		if command == "unfreeze" and not owner then
			call.fail("eco.err.unfreezeSelf")
			return false
		end
		return true
	end
	local above = ctx.perms.outranksAsync(call.player, target.player or target.userId)
	if above == nil then
		call.fail("eco.err.read")
	elseif not above then
		call.fail("eco.err.rank", { name = target.name })
	end
	return above == true
end

function Staff.register(ctx: any, api: Api)
	local function money(player: any, amount: number): string
		return Text.money(ctx.language(player), amount)
	end

	-- A operação e o aviso de cada comando, ou a chave do erro e os argumentos.
	local function plan(call: any, command: string, account: any): (any, any, string?, any)
		local where = ACCOUNTS[call.args.account or "banco"]
		local amount = call.args.amount
		local reason = call.args.reason
		local operation: Rules.Operation = {
			account = where,
			n = 0,
			at = api.now(),
			key = `eco.entry.{command}`,
			args = if reason then { reason = reason } else nil,
		}
		local args = { amount = { money = amount or ctx.config.startingBank } }
		if command == "give" then
			operation.n = amount
		elseif command == "take" then
			if amount > account[where] then
				local has = { name = call.args.target.name, amount = money(call.player, account[where]) }
				return nil, nil, `eco.err.target.{where}`, has
			end
			operation.n = -amount
			operation.upTo = true
		elseif command == "set" then
			operation.set = amount
		elseif command == "reset" then
			operation.reset = ctx.config.startingBank
			return operation, { key = "eco.notice.reset", args = args }, nil, nil
		else
			local freeze = command == "freeze"
			if account.frozen == freeze then
				return nil, nil, `eco.err.{command}`, { name = call.args.target.name }
			end
			operation.freeze = freeze
			return operation, { key = `eco.notice.{command}` }, nil, nil
		end
		return operation, { key = `eco.notice.{command}.{where}`, args = args }, nil, nil
	end

	local function runAsync(call: any, command: string)
		local target = call.args.target
		local other = Staff.cityAsync(ctx, call)
		if other == false or not allowedAsync(ctx, call, command) then
			return
		end
		local account, online = api.accountAsync(target, other)
		if not account then
			call.fail(if account == nil then "eco.err.stranger" else "eco.err.lookup", { name = target.name })
			return
		end
		local operation, notice, key, args = plan(call, command, account)
		if key then
			call.fail(key, args)
			return
		end
		-- account é uma cópia: mostra como a conta fica, e recusa antes o que passaria do teto.
		if Rules.apply(account, operation) then
			call.fail("eco.err.ceiling", { amount = money(call.player, Rules.MAX) })
			return
		end
		local ok, problem = ctx.data.sendAsync("player", target.userId, operation, { notice = notice, city = other })
		if not ok then
			ctx.log:warn("/eco %s em %s não foi feito: %s", command, target.name, tostring(problem))
			call.fail("eco.err.staff")
			return
		end
		call.ok(if operation.freeze ~= nil then `eco.staff.{command}` else "eco.staff.done", {
			name = target.name,
			bank = money(call.player, account.bank),
			wallet = money(call.player, account.wallet),
		})
		if not online then
			call.reply("eco.staff.later", { name = target.name })
		end
	end

	for _, command in { "give", "take", "set", "freeze", "unfreeze" } do
		ctx.commands.on(`eco {command}`, function(call)
			runAsync(call, command)
		end)
	end

	-- Quem pediu o reset (sem confirm), de quem e quando.
	local asked: { [any]: { userId: number, city: string?, at: number } } = setmetatable({}, { __mode = "k" }) :: any
	ctx.commands.on("eco reset", function(call)
		local target = call.args.target
		local before = asked[call.player]
		if call.args.confirm == nil then
			asked[call.player] = { userId = target.userId, city = call.city, at = api.now() }
			call.reply("eco.staff.ask", {
				name = target.name,
				amount = money(call.player, ctx.config.startingBank),
				seconds = Staff.CONFIRM_SECONDS,
			})
			return
		end
		if
			before == nil
			or before.userId ~= target.userId
			or before.city ~= call.city
			or api.now() - before.at > Staff.CONFIRM_SECONDS
		then
			call.fail("eco.err.askFirst", { name = target.name })
			return
		end
		asked[call.player] = nil
		runAsync(call, "reset")
	end)
end

return Staff
