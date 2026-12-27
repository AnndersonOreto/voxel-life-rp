--!strict
-- Runtime do Vip no servidor: soma os dias comprados, avisa antes de acabar e abre a
-- janela do /vip.
--
-- Para os outros módulos: Vip.is(player) e Vip.salary(player). Para dar algo ao VIP, prefira uma permissão com
-- default = "vip" no manifesto.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.Vip.Rules)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Vip = {}

local CHECK_SECONDS = 30

Vip.services = {
	now = os.time,
	players = function(): { any }
		return Players:GetPlayers()
	end,
}

local context: Types.Context

function Vip.is(player: any): boolean
	return context.perms.expiresAt(player, Rules.GROUP) ~= nil
end

-- Quanto o VIP soma ao salário de cada hora ativa (0 = não é VIP). Quem paga é o módulo Salary.
function Vip.salary(player: any): number
	return if Vip.is(player) then context.config.salary else 0
end

local function leftText(target: any, seconds: number): string
	local key, count = Rules.left(seconds)
	return context.plural(key, count, nil, target)
end

-- Um aviso guardado só tem chave e valores (o idioma é o de quem lê), então o plural vai na chave.
local function counted(key: string, count: number): string
	return `{key}.{if count == 1 then "one" else "other"}`
end

-- O que a janela mostra.
local function stateOf(player: any): any
	local expires = context.perms.expiresAt(player, Rules.GROUP)
	return {
		left = if expires and expires > 0 then math.max(expires - Vip.services.now(), 1) else expires,
		days = context.config.days,
	}
end

-- Vê se falta algum aviso (acabou, ou falta pouco) para quem está aqui.
function Vip.review(player: any)
	local section = context.data.global(player)
	if section == nil then
		return
	end
	local now = Vip.services.now()
	local expires = context.perms.expiresAt(player, Rules.GROUP)
	local notice, after = Rules.review(section, expires, now, context.config.warnDays)
	if notice == nil then
		section.expires, section.warned = after.expires, after.warned
		return
	end
	local args = nil
	if notice == "soon" and expires then
		args = { left = leftText(player, expires - now) }
	end
	context.data.sendAsync("global", player.UserId, after, { notice = { key = `vip.notice.{notice}`, args = args } })
end

local function grant(player: any, receipt: any): boolean
	local days = context.config.days
	local ok, problem = context.perms.extendAsync(player.UserId, Rules.GROUP, days * Rules.DAY, {
		id = `compra:{receipt.PurchaseId}`,
		notice = { key = counted("vip.notice.bought", days), args = { days = days } },
	})
	if not ok then
		context.log:error("o VIP comprado por %s não foi somado: %s", player.Name, tostring(problem))
		return false
	end
	return true
end

-- O fim do VIP de alguém (nil = não tem, 0 = sem fim). false: não deu para ler.
local function expiresAsync(call: any): any
	local ok, expires, online = pcall(context.perms.expiresAtAsync, call.args.target.userId, Rules.GROUP)
	if not ok then
		call.fail("vip.err.read")
		return false, false
	end
	return expires, online
end

local function sendAsync(call: any, seconds: number?, key: string, args: any): boolean
	local ok, problem = context.perms.extendAsync(
		call.args.target.userId,
		Rules.GROUP,
		seconds,
		{ notice = { key = key, args = args } }
	)
	if not ok then
		context.log:warn("/%s em %s não foi feito: %s", call.path, call.args.target.name, tostring(problem))
		call.fail("vip.err.staff")
	end
	return ok
end

local function giveAsync(call: any)
	local target, days = call.args.target, call.args.days
	local expires, online = expiresAsync(call)
	if expires == false then
		return
	elseif expires == 0 then
		call.fail("vip.err.forever", { name = target.name })
		return
	end
	if not sendAsync(call, days * Rules.DAY, counted("vip.notice.give", days), { days = days }) then
		return
	end
	local now = Vip.services.now()
	local left = math.max(expires or now, now) + days * Rules.DAY - now
	call.ok("vip.staff.give", { name = target.name, left = leftText(call.player, left) })
	if not online then
		call.reply("vip.staff.later", { name = target.name })
	end
end

local function takeAsync(call: any)
	local target, days = call.args.target, call.args.days
	if target.userId ~= call.player.UserId then
		local above = context.perms.outranksAsync(call.player, target.player or target.userId)
		if above == nil then
			call.fail("vip.err.read")
			return
		elseif not above then
			call.fail("vip.err.rank", { name = target.name })
			return
		end
	end
	local expires, online = expiresAsync(call)
	if expires == false then
		return
	elseif expires == nil then
		call.fail("vip.err.none", { name = target.name })
		return
	elseif expires == 0 and days then
		call.fail("vip.err.forever", { name = target.name })
		return
	end
	local left = if days then expires - Vip.services.now() - days * Rules.DAY else 0
	local ends = left <= 0
	local key = if ends then "vip.notice.taken" else counted("vip.notice.take", days)
	if not sendAsync(call, if days and not ends then -days * Rules.DAY else nil, key, { days = days }) then
		return
	end
	if ends then
		call.ok("vip.staff.taken", { name = target.name })
	else
		call.ok("vip.staff.take", { name = target.name, left = leftText(call.player, left) })
	end
	if not online then
		call.reply("vip.staff.later", { name = target.name })
	end
end

-- Na ficha do painel (e no /whois): quanto falta de VIP.
local function profileLines(target: any, viewer: any): any
	local ok, expires = pcall(context.perms.expiresAtAsync, target.userId, Rules.GROUP)
	if not ok or expires == nil then
		return {}
	end
	local value = if expires == 0
		then context.text("vip.left.forever", nil, viewer)
		else leftText(viewer, expires - Vip.services.now())
	return { { label = context.text("vip.profile", nil, viewer), value = value } }
end

function Vip.init(ctx: Types.Context)
	context = ctx

	ctx.data.onMessage(function(_player: any, section: any, body: any): string?
		if type(body) ~= "table" or type(body.expires) ~= "number" or type(body.warned) ~= "number" then
			return "mudança inválida"
		end
		section.expires, section.warned = body.expires, body.warned
		return nil
	end)

	ctx.purchases.product("vip", { name = "vip.product", grant = grant })

	ctx.commands.on("vip", function(call: any)
		ctx.net:fire("Open", call.player, stateOf(call.player))
	end)
	ctx.commands.on("vip give", giveAsync)
	ctx.commands.on("vip take", takeAsync)

	if ctx.panel then
		ctx.panel.profile(profileLines)
	end
end

function Vip.start(ctx: Types.Context)
	ctx.data.onPlayerReady(Vip.review)
	ctx.perms.changed:Connect(function(player: any)
		Vip.review(player)
		ctx.net:fire("State", player, stateOf(player))
	end)
	task.spawn(function()
		while true do
			task.wait(CHECK_SECONDS)
			for _, player in Vip.services.players() do
				Vip.review(player)
			end
		end
	end)
end

return Vip
