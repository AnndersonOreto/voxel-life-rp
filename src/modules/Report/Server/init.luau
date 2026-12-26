--!strict
-- Runtime do Report no servidor: /report com provas, a fila da staff e o retorno a quem
-- denunciou.
--
-- Provas: cada servidor lembra, só na memória, as últimas mensagens de chat de cada jogador
-- (ctx.chat.onMessage). Na hora da denúncia, as de quem denunciou e as do denunciado passam
-- pelo filtro do Roblox e vão junto, com as posições e quem estava perto.

local HttpService = game:GetService("HttpService")
local MessagingService = game:GetService("MessagingService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local ArgTypes = require(ReplicatedStorage.Shared.Core.Commands.ArgTypes)
local Rules = require(ReplicatedStorage.Modules.Report.Rules)
local Store = require(script.Store)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Report = {}

Report.TOPIC = "VoxelDenuncias"
-- Quantos nomes de quem estava perto vão na denúncia.
Report.MAX_NEARBY = 10

local function rootOf(player: any): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- O que mexe no Roblox. Os testes trocam por versões falsas.
Report.services = {
	now = function(): number
		return os.time()
	end,
	players = function(): { any }
		return Players:GetPlayers()
	end,
	position = function(player: any): Vector3?
		local root = rootOf(player)
		return root and root.Position
	end,
	-- Texto que outro jogador vai ler. nil = o filtro falhou (não mostre nada).
	filter = function(text: string, userId: number): string?
		local ok, result = pcall(function()
			local filtered = TextService:FilterStringAsync(text, userId, Enum.TextFilterContext.PublicChat)
			return filtered:GetNonChatStringForBroadcastAsync()
		end)
		return if ok then result else nil
	end,
	publish = function(message: any): boolean
		return (pcall(MessagingService.PublishAsync, MessagingService, Report.TOPIC, message))
	end,
	subscribe = function(fn: (message: any) -> ()): boolean
		return (
			pcall(MessagingService.SubscribeAsync, MessagingService, Report.TOPIC, function(packet)
				fn(packet.Data)
			end)
		)
	end,
	serverId = HttpService:GenerateGUID(false),
	-- O banco. nil = o de verdade (Store), criado no init.
	store = nil :: any,
}

local context: Types.Context
local store: any
-- Últimas mensagens de cada jogador neste servidor: { [userId] = { { at, text } } }.
local buffers: { [number]: { any } } = {}
-- Quem está com uma denúncia sendo gravada agora (uma de cada vez).
local sending: { [number]: boolean } = {}

local function now(): number
	return Report.services.now()
end

local function hereName(): string
	return if context.city then context.city.id else "lobby"
end

local function playerHere(userId: number): any?
	for _, player in Report.services.players() do
		if player.UserId == userId then
			return player
		end
	end
	return nil
end

local function round(position: Vector3?): { number }?
	if position == nil then
		return nil
	end
	return { math.floor(position.X + 0.5), math.floor(position.Y + 0.5), math.floor(position.Z + 0.5) }
end

-- As provas de chat de um jogador que está aqui, já filtradas (as que falharem ficam de fora).
local function chatOf(player: any): { any }
	local config = context.config
	local list = {}
	for _, entry in Rules.recent(buffers[player.UserId], now(), config.chatMessages, config.chatSeconds) do
		local clean = Report.services.filter(entry.text, player.UserId)
		if clean then
			table.insert(list, { who = player.Name, at = entry.at, text = clean })
		end
	end
	return list
end

-- Quem estava perto do ponto (sem os dois envolvidos).
local function nearbyOf(center: Vector3?, skip: { [number]: boolean }): { string }
	local names = {}
	if center == nil then
		return names
	end
	for _, player in Report.services.players() do
		local position = not skip[player.UserId] and Report.services.position(player)
		if position and (position - center).Magnitude <= context.config.nearbyStuds then
			table.insert(names, player.Name)
			if #names >= Report.MAX_NEARBY then
				break
			end
		end
	end
	table.sort(names)
	return names
end

local function evidence(reporter: any, target: any): any
	local targetPlayer = playerHere(target.userId)
	local chat = chatOf(reporter)
	if targetPlayer then
		for _, entry in chatOf(targetPlayer) do
			table.insert(chat, entry)
		end
	end
	table.sort(chat, function(a, b)
		return a.at < b.at
	end)
	local reporterAt = Report.services.position(reporter)
	local targetAt = targetPlayer and Report.services.position(targetPlayer)
	return {
		chat = chat,
		reporterAt = round(reporterAt),
		targetAt = round(targetAt),
		targetHere = targetPlayer ~= nil,
		nearby = nearbyOf(targetAt or reporterAt, { [reporter.UserId] = true, [target.userId] = true }),
	}
end

local function short(text: string, size: number): string
	if utf8.len(text) and (utf8.len(text) :: number) > size then
		local cut = utf8.offset(text, size + 1)
		return string.sub(text, 1, (cut or #text + 1) - 1) .. "…"
	end
	return text
end

local function ago(at: number): string
	return ArgTypes.formatDuration(math.max(0, now() - at))
end

-- Mensagens entre servidores: só "denúncia nova", para avisar a staff de todas as cidades.
local function announce(message: any)
	context.commands.notify("report.view", "report.notify.new", {
		id = message.id,
		reporter = message.reporter,
		target = message.target,
		reason = message.reason,
		place = message.place,
	})
end

-- Comandos ------------------------------------------------------------------------------

local function registerCommands(commands: any)
	local function report(call: any)
		local reporter = call.player
		local target = call.args.target
		local section = context.data.global(reporter)
		if section == nil then
			call.fail("report.err.db")
			return
		end
		local config = context.config
		-- Primeira conferência, sem ir ao banco (o limite de tempo e a si mesmo).
		local problem, problemArgs =
			Rules.check({}, reporter.UserId, target.userId, section.lastReportAt, now(), config)
		if problem then
			call.fail(problem, problemArgs)
			return
		end
		local reason = Report.services.filter(string.sub(call.args.reason, 1, Rules.MAX_TEXT), reporter.UserId)
		if reason == nil then
			call.fail("report.err.filter")
			return
		end
		local id = store.nextIdAsync()
		if id == nil then
			call.fail("report.err.db")
			return
		end
		local at = now()
		local summary: Rules.Summary = {
			at = at,
			reporter = reporter.UserId,
			reporterName = reporter.Name,
			target = target.userId,
			targetName = target.name,
			reason = short(reason, 80),
			place = hereName(),
		}
		local ok, refused, refusedArgs = store.enqueueAsync(id, summary, function(queue: any)
			return Rules.check(queue, reporter.UserId, target.userId, section.lastReportAt, at, config)
		end)
		if not ok then
			call.fail(refused or "report.err.db", refusedArgs)
			return
		end
		local record = {
			id = id,
			at = at,
			place = hereName(),
			reporter = { userId = reporter.UserId, name = reporter.Name },
			target = { userId = target.userId, name = target.name },
			reason = reason,
			evidence = evidence(reporter, target),
			status = "open",
		}
		if not store.saveAsync(record) then
			store.dequeueAsync(id)
			call.fail("report.err.db")
			return
		end
		section.lastReportAt = at
		Rules.addMine(section.mine, { id = id, target = target.name, at = at, status = "open", note = "" })
		if context.audit then
			context.audit.record("report", {
				player = reporter,
				target = target,
				reason = reason,
				detail = `#{id}`,
			})
		end
		local message = {
			id = id,
			reporter = reporter.Name,
			target = target.name,
			reason = summary.reason,
			place = hereName(),
			server = Report.services.serverId,
		}
		announce(message)
		Report.services.publish(message)
		call.ok("report.sent", { id = id })
	end

	commands.on("report", function(call)
		local userId = call.player.UserId
		if sending[userId] then
			call.fail("report.err.busy")
			return
		end
		sending[userId] = true
		local ok, problem = pcall(report, call)
		sending[userId] = nil
		if not ok then
			error(problem, 0)
		end
	end)

	commands.on("myreports", function(call)
		local section = context.data.global(call.player)
		if section == nil or #section.mine == 0 then
			call.reply("report.mine.none")
			return
		end
		call.reply("report.mine.header", { count = #section.mine })
		for _, item in section.mine do
			if item.status == "closed" then
				call.reply("report.mine.closed", { id = item.id, target = item.target, note = item.note or "" })
			else
				call.reply("report.mine.open", { id = item.id, target = item.target, ago = ago(item.at) })
			end
		end
	end)

	commands.on("reports", function(call)
		local queue = store.queueAsync()
		if queue == nil then
			call.fail("report.err.db")
			return
		end
		local list = Rules.ordered(queue)
		if #list == 0 then
			call.reply("report.queue.none")
			return
		end
		call.reply("report.queue.header", { count = #list })
		for index, item in list do
			if index > context.config.listSize then
				call.reply("report.queue.more", { count = #list - context.config.listSize })
				break
			end
			local entry = item.entry
			call.reply(if entry.claimedBy then "report.queue.lineClaimed" else "report.queue.line", {
				id = item.id,
				ago = ago(entry.at),
				reporter = entry.reporterName,
				target = entry.targetName,
				reason = entry.reason,
				place = entry.place,
				staff = entry.claimedBy or "",
			})
		end
	end)

	commands.on("reports view", function(call)
		local id = call.args.id
		local record, ok = store.getAsync(id)
		if not ok then
			call.fail("report.err.db")
			return
		end
		if record == nil then
			call.fail("report.err.missing", { id = id })
			return
		end
		call.reply("report.view.header", {
			id = id,
			reporter = record.reporter.name,
			target = record.target.name,
			ago = ago(record.at),
			place = record.place,
		})
		call.reply("report.view.reason", { reason = record.reason })
		if record.status == "closed" then
			call.reply("report.view.closed", { staff = record.closedBy or "?", note = record.note or "" })
		elseif record.status == "claimed" then
			call.reply("report.view.claimed", { staff = record.claimedBy or "?" })
		else
			call.reply("report.view.open")
		end
		local proof = record.evidence or {}
		local function where(position: { number }?): string
			return if position then `{position[1]}, {position[2]}, {position[3]}` else "—"
		end
		call.reply("report.view.positions", {
			reporter = where(proof.reporterAt),
			target = if proof.targetHere
				then where(proof.targetAt)
				else context.text("report.view.away", nil, call.player),
		})
		if proof.nearby and #proof.nearby > 0 then
			call.reply("report.view.nearby", { names = table.concat(proof.nearby, ", ") })
		end
		if proof.chat == nil or #proof.chat == 0 then
			call.reply("report.view.noChat")
			return
		end
		call.reply("report.view.chat", { count = #proof.chat })
		for _, line in proof.chat do
			call.raw(`[-{ArgTypes.formatDuration(math.max(0, record.at - line.at))}] {line.who}: {line.text}`)
		end
	end)

	commands.on("reports claim", function(call)
		local id = call.args.id
		local ok, problem = store.claimAsync(id, call.player.Name)
		if not ok then
			call.fail(problem or "report.err.db", { id = id })
			return
		end
		call.ok("report.claimed", { id = id })
	end)

	commands.on("reports close", function(call)
		local id = call.args.id
		local note = ""
		if call.args.note and call.args.note ~= "" then
			local clean = Report.services.filter(string.sub(call.args.note, 1, Rules.MAX_TEXT), call.player.UserId)
			if clean == nil then
				call.fail("report.err.filter")
				return
			end
			note = clean
		end
		local ok, problem, summary = store.closeAsync(id, call.player.Name, note, now())
		if not ok then
			call.fail(problem or "report.err.db", { id = id })
			return
		end
		-- Quem denunciou fica sabendo, mesmo offline (aviso na próxima vez que entrar).
		local sent = context.data.sendAsync("global", summary.reporter, { op = "closed", id = id, note = note }, {
			notice = {
				key = if note ~= "" then "report.notice.closedNote" else "report.notice.closed",
				args = { id = id, target = summary.targetName, note = note },
			},
		})
		if not sent then
			context.log:warn("não deu para avisar %d do fechamento da #%d", summary.reporter, id)
		end
		call.ok("report.closedDone", { id = id })
	end)
end

-- Ficha do painel e do /whois: quantas denúncias abertas contra o jogador.
local function profileLines(target: any, viewer: any): { any }?
	if not context.perms.has(viewer, "report.view") then
		return nil
	end
	local queue = store.queueAsync()
	if queue == nil then
		return nil
	end
	local count = 0
	for _, entry in queue do
		if entry.target == target.userId then
			count += 1
		end
	end
	if count == 0 then
		return nil
	end
	return { { label = context.text("report.profile.open", nil, viewer), value = tostring(count) } }
end

Report.registerCommands = registerCommands

function Report.forget(userId: number)
	buffers[userId] = nil
end

function Report.init(ctx: Types.Context)
	context = ctx
	buffers = {}
	sending = {}
	store = Report.services.store or Store.new()
	if ctx.chat then
		ctx.chat.onMessage(function(player: any, text: string, channel: string)
			if channel == "VoxelStaff" then
				return -- a conversa da staff não é prova de denúncia
			end
			if player == nil or type(text) ~= "string" or text == "" or string.sub(text, 1, 1) == "/" then
				return
			end
			local config = ctx.config
			buffers[player.UserId] = Rules.remember(
				buffers[player.UserId] or {},
				{ at = now(), text = text },
				now(),
				config.chatMessages,
				config.chatSeconds
			)
		end)
	end
	if ctx.data then
		ctx.data.onMessage(function(_player: any, section: any, body: any): boolean?
			if type(body) == "table" and body.op == "closed" then
				Rules.closeMine(section.mine, body.id, body.note or "")
			end
			return true
		end)
	end
	if ctx.commands then
		registerCommands(ctx.commands)
	end
	if ctx.panel then
		ctx.panel.profile(profileLines)
	end
end

function Report.start(ctx: Types.Context)
	if
		not Report.services.subscribe(function(message: any)
			if type(message) == "table" and message.server ~= Report.services.serverId then
				announce(message)
			end
		end)
	then
		ctx.log:warn("sem MessagingService: a staff de outras cidades não é avisada das denúncias")
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		Report.forget(player.UserId)
	end)
	-- Retenção: as fechadas com mais de retentionDays somem (um servidor por dia faz).
	task.wait(math.random(30, 300))
	while true do
		local ok, removed = pcall(store.purgeAsync, now(), ctx.config.retentionDays)
		if not ok then
			ctx.log:error("retenção das denúncias: %s", tostring(removed))
		elseif removed and removed > 0 then
			ctx.log:info("retenção: %d denúncias fechadas apagadas", removed)
		end
		task.wait(3600)
	end
end

return Report
