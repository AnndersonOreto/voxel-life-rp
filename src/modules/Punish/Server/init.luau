--!strict
-- Runtime do Punish no servidor: os comandos de punição, o mute no chat, a prisão federal
-- e o histórico de cada jogador.
--
-- Toda punição vira uma operação no perfil global do alvo (ctx.data.sendAsync): vale na
-- hora se ele está aqui, chega ao vivo se está em outra cidade e espera no perfil se está
-- offline. O ban e o tempban usam a Ban API do Roblox (Players:BanAsync), que derruba o
-- jogador de qualquer servidor, pega contas alternativas e mostra o motivo e o tempo na
-- tela de entrada.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local ArgTypes = require(ReplicatedStorage.Shared.Core.Commands.ArgTypes)
local Jail = require(script.Jail)
local Rules = require(ReplicatedStorage.Modules.Punish.Rules)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Punish = {}

-- O que fala com o Roblox. Os testes trocam por versões falsas.
Punish.services = {
	ban = function(config: any)
		Players:BanAsync(config)
	end,
	unban = function(config: any)
		Players:UnbanAsync(config)
	end,
	kick = function(player: any, message: string)
		player:Kick(message)
	end,
	now = function(): number
		return os.time()
	end,
	players = function(): { any }
		return Players:GetPlayers()
	end,
}

local context: Types.Context
-- Fim do mute de quem está neste servidor (por UserId), para o chat conferir rápido.
local mutedUntil: { [number]: number } = {}
local lastMuteWarning: { [number]: number } = {}

local function now(): number
	return Punish.services.now()
end

local function dateText(at: number): string
	return os.date("!%d/%m %H:%M", at) :: string
end

-- Duração legível; nil ou FOREVER = para sempre (no idioma de quem vai ler).
local function durationText(seconds: number?, target: any): string
	if seconds == nil or seconds == Rules.FOREVER then
		return context.text("punish.forever", nil, target)
	end
	return ArgTypes.formatDuration(seconds)
end

local function message(player: any, key: string, args: { [string]: any }?)
	context.net:fire("Message", player, context.text(key, args, player))
end

-- Liga o estado salvo do jogador ao jogo (cache do chat e prisão).
local function refresh(player: any, section: any)
	mutedUntil[player.UserId] = section.mutedUntil
	if context.place == "city" then
		if section.jailLeft > 0 then
			local wasFree = (player:GetAttribute(Jail.ATTRIBUTE) or 0) <= 0
			player:SetAttribute(Jail.ATTRIBUTE, section.jailLeft)
			if wasFree then
				Jail.place(player, context.guard)
			end
		elseif player:GetAttribute(Jail.ATTRIBUTE) then
			Jail.release(player)
		end
	end
end

-- Aplica uma operação no perfil global do alvo (onMessage).
local function apply(player: any, section: any, body: any): any
	local result = Rules.applyOp(section, body, context.config.historyLimit, now())
	if result == "kick" then
		local entry = body.entry
		local text = context.text("punish.kick.screen", { reason = entry.reason, by = entry.byName }, player)
		task.defer(Punish.services.kick, player, text)
		return true
	elseif result == "late" then
		-- Chegou depois da janela (ele já tinha saído): não expulsa numa próxima vez.
		return true
	elseif result ~= "ok" then
		return result
	end
	refresh(player, section)
	return true
end

-- Registro do histórico para um comando.
local function entryFor(call: any, kind: string, duration: number?): any
	return {
		kind = kind,
		at = now(),
		by = call.player.UserId,
		byName = call.player.Name,
		reason = call.args.reason,
		duration = duration,
		city = call.city,
	}
end

-- Confere o alvo: não é quem pune e tem cargo menor. Devolve o alvo ou nil (já respondeu).
local function authorize(call: any): any?
	local target = call.args.target
	if target.userId == call.player.UserId then
		call.fail("punish.err.self")
		return nil
	end
	local actorWeight, actorOwner = context.perms.rankAsync(call.player)
	local targetWeight, targetOwner = context.perms.rankAsync(target.player or target.userId)
	if actorWeight == nil or targetWeight == nil then
		call.fail("punish.err.lookup", { name = target.name })
		return nil
	end
	if not Rules.outranks(actorWeight, actorOwner, targetWeight, targetOwner) then
		call.fail("punish.err.rank", { name = target.name })
		return nil
	end
	return target
end

-- Último registro de advertência do histórico, ou nil.
local function lastWarn(history: { any }): any?
	for index = #history, 1, -1 do
		if history[index].kind == "warn" then
			return history[index]
		end
	end
	return nil
end

-- Confere a duração contra o limite do cargo (staff.<tipo>.max). seconds nil = para sempre.
local function withinLimit(call: any, key: string, seconds: number?): boolean
	local limit = context.perms.limit(call.player, key)
	local problem = Rules.durationProblem(seconds, limit)
	if problem then
		call.fail(problem, { max = ArgTypes.formatDuration(limit or 0) })
		return false
	end
	return true
end

local function send(call: any, target: any, body: any, notice: any?): boolean
	local ok, problem = context.data.sendAsync("global", target.userId, body, { notice = notice })
	if not ok then
		call.fail("punish.err.save", { problem = tostring(problem) })
	end
	return ok
end

-- Lê o perfil global do alvo (aqui ou offline). nil = nunca jogou; false = erro.
local function sectionOf(target: any): any
	if target.player then
		local live = context.data.global(target.player)
		if live then
			return live
		end
	end
	local ok, section, pending = pcall(context.data.peekAsync, "global", target.userId)
	if not ok then
		context.log:warn("não deu para ler as punições de %s: %s", tostring(target.userId), tostring(section))
		return false
	end
	if section == nil then
		return nil
	end
	-- Mostra também o que foi aplicado enquanto ele estava offline (ainda na fila).
	return Rules.preview(section, pending or {}, context.config.historyLimit, now())
end

-- API pública -------------------------------------------------------------------------

-- O jogador (aqui) está mutado agora?
function Punish.isMuted(player: any): boolean
	local untilTime = mutedUntil[player.UserId]
	return untilTime ~= nil and Rules.muted(untilTime, now())
end

-- Segundos de prisão federal que faltam para o jogador (aqui), ou 0.
function Punish.jailLeft(player: any): number
	local section = context.data.global(player)
	return if section then section.jailLeft else 0
end

-- O chat chama para cada mensagem: falso se quem mandou está mutado (e avisa ele).
function Punish.canSpeak(userId: number): boolean
	local untilTime = mutedUntil[userId]
	if untilTime == nil or not Rules.muted(untilTime, now()) then
		return true
	end
	local last = lastMuteWarning[userId]
	if last == nil or now() - last >= context.config.muteNoticeSeconds then
		lastMuteWarning[userId] = now()
		for _, player in Punish.services.players() do
			if player.UserId == userId then
				local section = context.data.global(player)
				local left = if untilTime == Rules.FOREVER then nil else untilTime - now()
				message(player, "punish.mute.blocked", {
					left = durationText(left, player),
					reason = section and section.muteReason or "",
				})
			end
		end
	end
	return false
end

-- Um passo do relógio (a cada segundo): fim dos mutes e tempo da prisão.
function Punish.tick(elapsed: number)
	for _, player in Punish.services.players() do
		local section = context.data.global(player)
		if section == nil then
			continue
		end
		if section.mutedUntil > 0 and section.mutedUntil <= now() then
			section.mutedUntil = 0
			section.muteReason = ""
			mutedUntil[player.UserId] = 0
			message(player, "punish.mute.ended")
		end
		if context.place == "city" and section.jailLeft > 0 then
			if Jail.hold(player, context.guard) then
				section.jailLeft = math.max(0, section.jailLeft - elapsed)
			end
			if section.jailLeft <= 0 then
				section.jailLeft = 0
				section.jailReason = ""
				Jail.release(player)
				message(player, "punish.jail.ended")
			else
				player:SetAttribute(Jail.ATTRIBUTE, math.ceil(section.jailLeft))
			end
		end
	end
end

-- Comandos ------------------------------------------------------------------------------

local function registerCommands(commands: any)
	commands.on("warn", function(call)
		local target = authorize(call)
		if target == nil then
			return
		end
		-- Quantas advertências ativas ele já tem (online, offline ou ainda na fila).
		local section = sectionOf(target)
		if section == false then
			call.fail("punish.err.lookup", { name = target.name })
			return
		end
		local current = if section then section.warns or 0 else 0
		local warnLimit = context.config.warnLimit
		local entry = entryFor(call, "warn")
		local body: any = { op = "warn", entry = entry }

		if not Rules.warnReachesLimit(current, warnLimit) then
			local count = current + 1
			local notice = {
				key = "punish.notice.warn",
				args = { reason = entry.reason, by = entry.byName, count = count, limit = warnLimit },
			}
			if send(call, target, body, notice) then
				call.ok("punish.warn.done", { name = target.name, count = count, limit = warnLimit })
			end
			return
		end

		-- Chegou ao limite: tempban automático (regra do jogo, não do cargo de quem advertiu).
		local seconds = context.config.warnBanSeconds
		local reason = context.text("punish.warn.banReason", { limit = warnLimit, reason = entry.reason })
		local ok, problem = pcall(Punish.services.ban, {
			UserIds = { target.userId },
			Duration = seconds,
			DisplayReason = string.sub(context.text("punish.ban.screen", { reason = reason }), 1, 400),
			PrivateReason = string.sub(`{entry.byName} ({entry.by}): {reason}`, 1, 1000),
			ExcludeAltAccounts = false,
			ApplyToUniverse = true,
		})
		if not ok then
			call.fail("punish.err.roblox", { problem = tostring(problem) })
			return
		end
		body.banEntry = entryFor(call, "ban", seconds)
		body.banEntry.reason = reason
		send(call, target, body)
		call.ok("punish.warn.banned", {
			name = target.name,
			limit = warnLimit,
			duration = ArgTypes.formatDuration(seconds),
		})
	end)

	commands.on("unwarn", function(call)
		local target = authorize(call)
		if target == nil then
			return
		end
		local section = sectionOf(target)
		if section == false then
			call.fail("punish.err.lookup", { name = target.name })
			return
		end
		local current = if section then section.warns or 0 else 0
		local amount = math.min(call.args.amount or 1, current)
		if amount <= 0 then
			call.fail("punish.unwarn.none", { name = target.name })
			return
		end
		local left = current - amount
		local entry = entryFor(call, "unwarn")
		entry.amount = amount
		local notice = { key = "punish.notice.unwarn", args = { by = entry.byName, count = left } }
		if send(call, target, { op = "unwarn", amount = amount, entry = entry }, notice) then
			call.ok("punish.unwarn.done", { name = target.name, amount = amount, count = left })
		end
	end)

	commands.on("checkwarn", function(call)
		local section = context.data.global(call.player)
		if section == nil then
			call.fail("punish.err.lookup", { name = call.player.Name })
			return
		end
		local count = section.warns or 0
		call.reply("punish.checkwarn.result", {
			count = count,
			limit = context.config.warnLimit,
			duration = ArgTypes.formatDuration(context.config.warnBanSeconds),
		})
		local last = if count > 0 then lastWarn(section.history) else nil
		if last then
			call.reply("punish.checkwarn.last", {
				date = dateText(last.at),
				by = last.byName or tostring(last.by),
				reason = last.reason or "",
			})
		end
	end)

	commands.on("kick", function(call)
		local target = authorize(call)
		if target == nil then
			return
		end
		local body = { op = "kick", expires = now() + context.config.kickWindowSeconds, entry = entryFor(call, "kick") }
		if send(call, target, body) then
			if target.player then
				call.ok("punish.kick.done", { name = target.name })
			else
				call.reply("punish.kick.sent", { name = target.name })
			end
		end
	end)

	local function mute(call: any, seconds: number?)
		local target = authorize(call)
		if target == nil or not withinLimit(call, "staff.mute.max", seconds) then
			return
		end
		local entry = entryFor(call, "mute", seconds)
		local untilTime = if seconds then now() + seconds else Rules.FOREVER
		local duration = if seconds then ArgTypes.formatDuration(seconds) else nil
		local notice = if duration
			then { key = "punish.notice.mute", args = { duration = duration, reason = entry.reason, by = entry.byName } }
			else { key = "punish.notice.muteForever", args = { reason = entry.reason, by = entry.byName } }
		if send(call, target, { op = "mute", untilTime = untilTime, entry = entry }, notice) then
			call.ok("punish.mute.done", { name = target.name, duration = durationText(seconds, call.player) })
		end
	end
	commands.on("mute", function(call)
		mute(call, nil)
	end)
	commands.on("tempmute", function(call)
		mute(call, call.args.duration)
	end)

	commands.on("unmute", function(call)
		local target = authorize(call)
		if target == nil then
			return
		end
		local notice = { key = "punish.notice.unmute", args = { by = call.player.Name } }
		if send(call, target, { op = "unmute", entry = entryFor(call, "unmute") }, notice) then
			call.ok("punish.unmute.done", { name = target.name })
		end
	end)

	local function ban(call: any, seconds: number?)
		local target = authorize(call)
		if target == nil or not withinLimit(call, "staff.tempban.max", seconds) then
			return
		end
		local entry = entryFor(call, "ban", seconds)
		local ok, problem = pcall(Punish.services.ban, {
			UserIds = { target.userId },
			Duration = seconds or Rules.FOREVER,
			DisplayReason = string.sub(context.text("punish.ban.screen", { reason = entry.reason }), 1, 400),
			PrivateReason = string.sub(`{entry.byName} ({entry.by}): {entry.reason}`, 1, 1000),
			ExcludeAltAccounts = false,
			ApplyToUniverse = true,
		})
		if not ok then
			call.fail("punish.err.roblox", { problem = tostring(problem) })
			return
		end
		send(call, target, { op = "ban", entry = entry })
		call.ok("punish.ban.done", { name = target.name, duration = durationText(seconds, call.player) })
	end
	commands.on("ban", function(call)
		ban(call, nil)
	end)
	commands.on("tempban", function(call)
		ban(call, call.args.duration)
	end)

	commands.on("unban", function(call)
		local target = authorize(call)
		if target == nil then
			return
		end
		local ok, problem = pcall(Punish.services.unban, { UserIds = { target.userId }, ApplyToUniverse = true })
		if not ok then
			call.fail("punish.err.roblox", { problem = tostring(problem) })
			return
		end
		send(call, target, { op = "unban", entry = entryFor(call, "unban") })
		call.ok("punish.unban.done", { name = target.name })
	end)

	commands.on("jail", function(call)
		local target = authorize(call)
		local seconds = call.args.duration
		if target == nil or not withinLimit(call, "staff.jail.max", seconds) then
			return
		end
		local entry = entryFor(call, "jail", seconds)
		local duration = ArgTypes.formatDuration(seconds)
		local notice =
			{ key = "punish.notice.jail", args = { duration = duration, reason = entry.reason, by = entry.byName } }
		if send(call, target, { op = "jail", seconds = seconds, entry = entry }, notice) then
			call.ok("punish.jail.done", { name = target.name, duration = duration })
		end
	end)

	commands.on("unjail", function(call)
		local target = authorize(call)
		if target == nil then
			return
		end
		local notice = { key = "punish.notice.unjail", args = { by = call.player.Name } }
		if send(call, target, { op = "unjail", entry = entryFor(call, "unjail") }, notice) then
			call.ok("punish.unjail.done", { name = target.name })
		end
	end)

	commands.on("history", function(call)
		local target = call.args.target
		local section = sectionOf(target)
		if section == false then
			call.fail("punish.err.lookup", { name = target.name })
			return
		end
		local history = if section then section.history else {}
		call.reply("punish.history.header", {
			name = target.name,
			count = #history,
			warns = if section then section.warns or 0 else 0,
			limit = context.config.warnLimit,
		})
		if section and Rules.muted(section.mutedUntil, now()) then
			local untilText = if section.mutedUntil == Rules.FOREVER
				then context.text("punish.forever", nil, call.player)
				else dateText(section.mutedUntil)
			call.reply("punish.history.muted", { untilTime = untilText, reason = section.muteReason })
		end
		if section and section.jailLeft > 0 then
			call.reply("punish.history.jailed", { left = ArgTypes.formatDuration(section.jailLeft) })
		end
		if #history == 0 then
			call.reply("punish.history.none")
			return
		end
		local shown = math.min(#history, context.config.historyShown)
		for index = #history, #history - shown + 1, -1 do
			local entry = history[index]
			local parts = { dateText(entry.at), call.text("punish.kind." .. entry.kind) }
			if entry.duration then
				parts[2] ..= " " .. ArgTypes.formatDuration(entry.duration)
			elseif entry.amount then
				parts[2] ..= ` x{entry.amount}`
			end
			table.insert(parts, entry.byName or tostring(entry.by))
			if entry.reason and entry.reason ~= "" then
				table.insert(parts, `"{string.sub(entry.reason, 1, 60)}"`)
			end
			if entry.city then
				table.insert(parts, entry.city)
			end
			call.raw(table.concat(parts, " · "))
		end
	end)
end

-- Ficha do painel de admin: advertências, mute e prisão.
local function profileLines(target: any, viewer: any): { any }?
	local section = sectionOf(target)
	if not section then
		return nil
	end
	local lines = {
		{
			label = context.text("punish.profile.warns", nil, viewer),
			value = `{section.warns or 0}/{context.config.warnLimit}`,
		},
	}
	if Rules.muted(section.mutedUntil, now()) then
		table.insert(lines, {
			label = context.text("punish.profile.muted", nil, viewer),
			value = if section.mutedUntil == Rules.FOREVER
				then context.text("punish.forever", nil, viewer)
				else dateText(section.mutedUntil) .. " UTC",
		})
	end
	if section.jailLeft > 0 then
		table.insert(lines, {
			label = context.text("punish.profile.jailed", nil, viewer),
			value = ArgTypes.formatDuration(section.jailLeft),
		})
	end
	return lines
end

-- O chat: mensagens de quem está mutado não são entregues.
local function hookChannel(channel: Instance)
	if not channel:IsA("TextChannel") then
		return
	end
	channel.ShouldDeliverCallback = function(chatMessage: TextChatMessage, _recipient: TextSource): boolean
		local source = chatMessage.TextSource
		return source == nil or Punish.canSpeak(source.UserId)
	end
end

function Punish.init(ctx: Types.Context)
	context = ctx
	mutedUntil = {}
	lastMuteWarning = {}
	if ctx.data then
		ctx.data.onMessage(function(player: any, section: any, body: any): any
			return apply(player, section, body)
		end)
		ctx.data.onPlayerReady(function(player: any)
			local section = ctx.data.global(player)
			if section then
				refresh(player, section)
			end
		end)
	end
	if ctx.commands then
		registerCommands(ctx.commands)
	end
	if ctx.panel then
		ctx.panel.profile(profileLines)
	end
end

function Punish.start(ctx: Types.Context)
	Players.PlayerRemoving:Connect(function(player: Player)
		mutedUntil[player.UserId] = nil
		lastMuteWarning[player.UserId] = nil
	end)

	local channels = TextChatService:WaitForChild("TextChannels", 30)
	if channels then
		for _, channel in channels:GetChildren() do
			hookChannel(channel)
		end
		channels.ChildAdded:Connect(hookChannel)
	else
		ctx.log:warn("TextChannels não apareceu: o mute não vai bloquear o chat")
	end

	if ctx.place == "city" then
		Jail.floor() -- monta a cela provisória já no início
	end

	while true do
		local elapsed = task.wait(1)
		local ok, problem = pcall(Punish.tick, elapsed)
		if not ok then
			ctx.log:error("relógio das punições: %s", tostring(problem))
		end
	end
end

return Punish
