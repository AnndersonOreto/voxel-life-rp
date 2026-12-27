--!strict
-- Runtime do Messages no cliente: o app Mensagens. As conversas ficam só na memória deste jogador.
-- Quem mostra os balões é o próprio app: o módulo Chat tira estes canais da janela do Roblox.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Commands = require(ReplicatedStorage.Shared.Core.Commands)
local Phone = require(ReplicatedStorage.Shared.Core.Phone)
local Rules = require(ReplicatedStorage.Modules.Messages.Rules)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Messages = {}

local C = Style.Phone
local WHITE = Color3.new(1, 1, 1)
local APP = "mensagens"
local KEEP = 100 -- mensagens guardadas por conversa
local PAUSE_SECONDS = 300 -- depois disto sem conversa, a hora aparece de novo
local CHANNEL_SECONDS = 10

type Line = { mine: boolean, text: string, name: string?, time: string, system: boolean? }
type Talk = {
	id: string,
	direct: boolean,
	name: string,
	owner: number,
	members: { { userId: number, name: string } },
	lines: { Line },
	last: number, -- os.clock da última mensagem
	unread: number,
	draft: string,
}

local context: Types.Context
local me = Players.LocalPlayer
local talks: { [string]: Talk } = {}
local early: { [string]: { any } } = {} -- mensagens que chegaram antes da conversa
local step: string? = nil -- nil: a lista; "conversa", "nova", "grupo", "pessoas" ou "incluir"
local current: string? = nil -- a conversa aberta
local view: any = nil -- { id, page, thread } do que está na tela
local query, groupName = "", ""
local picked: { [number]: boolean } = {}
local problem = ""
local busy = false

local function contacts(): any
	return context.getModule("Contacts")
end

-- A hora do jogo, a mesma do relógio do celular.
local function stamp(): string
	local hour = if Phone.clock then Phone.clock() else 0
	return string.format("%02d:%02d", hour // 1, (hour % 1) * 60 // 1)
end

local function redraw()
	context.phone.refresh(APP)
end

local function go(to: string?, id: string?)
	step, current, problem = to, id, ""
	redraw()
end

-- A outra pessoa de uma conversa a dois.
local function otherOf(talk: Talk): { userId: number, name: string }
	for _, member in talk.members do
		if member.userId ~= me.UserId then
			return member
		end
	end
	return talk.members[1]
end

local function titleOf(talk: Talk): string
	return if talk.direct then otherOf(talk).name else talk.name
end

-- As fotos: a pessoa, ou duas do grupo.
local function facesOf(talk: Talk): (number, number?)
	local first = otherOf(talk).userId
	if talk.direct then
		return first, nil
	end
	for _, member in talk.members do
		if member.userId ~= me.UserId and member.userId ~= first then
			return first, member.userId
		end
	end
	return first, me.UserId
end

local function onScreen(id: string): any?
	local now = view
	if now and now.id == id and now.page.root.Parent and context.phone.isOpen() then
		return now.thread
	end
	return nil
end

local function badge()
	local count = 0
	for _, talk in talks do
		count += talk.unread
	end
	context.phone.badge(APP, count)
end

local function push(talk: Talk, line: Line)
	local previous = talk.lines[#talk.lines]
	if previous and os.clock() - talk.last < PAUSE_SECONDS then
		line.time = previous.time
	end
	table.insert(talk.lines, line)
	if #talk.lines > KEEP then
		table.remove(talk.lines, 1)
	end
	talk.last = os.clock()
	local thread = onScreen(talk.id)
	if thread then
		thread.push(line)
	end
end

local function note(talk: Talk, key: string, args: any?)
	push(talk, { mine = false, system = true, text = context.text(key, args), time = stamp() })
end

local function nameIn(talk: Talk, userId: number): string
	for _, member in talk.members do
		if member.userId == userId then
			return member.name
		end
	end
	return "?"
end

-- Receber -------------------------------------------------------------------------------

local function received(message: any)
	local source, channel = message.TextSource, message.TextChannel
	if source == nil or channel == nil or string.sub(channel.Name, 1, #Phone.CHANNEL) ~= Phone.CHANNEL then
		return
	end
	if source.UserId == me.UserId then
		return -- a minha já está na tela
	end
	local talk = talks[channel.Name]
	if talk == nil then
		early[channel.Name] = early[channel.Name] or {}
		table.insert(early[channel.Name], message)
		return
	end
	local text = Commands.unescape(message.Text)
	local name = nameIn(talk, source.UserId)
	push(talk, { mine = false, text = text, name = if talk.direct then nil else name, time = stamp() })
	if onScreen(talk.id) then
		return
	end
	talk.unread += 1
	badge()
	if Phone.isOpen and step == nil then
		redraw()
	end
	local said = if talk.direct then `{name}: {text}` else `{talk.name} · {name}: {text}`
	context.phone.notify(said, APP, function()
		go("conversa", talk.id)
	end)
end

-- Mandar --------------------------------------------------------------------------------

local FAILS = {
	[Enum.TextChatMessageStatus.Floodchecked] = "messages.fail.flood",
	[Enum.TextChatMessageStatus.InvalidPrivacySettings] = "messages.fail.privacy",
	[Enum.TextChatMessageStatus.ModerationTimeout] = "messages.fail.timeout",
	[Enum.TextChatMessageStatus.MessageTooLong] = "messages.fail.long",
	[Enum.TextChatMessageStatus.TextFilterFailed] = "messages.fail.filter",
	[Enum.TextChatMessageStatus.InvalidTextChannelPermissions] = "messages.fail.other",
	[Enum.TextChatMessageStatus.Unknown] = "messages.fail.other",
}

local function send(talk: Talk, text: string)
	if string.sub(text, 1, 1) == "/" then
		note(talk, "messages.fail.command")
		return
	end
	local line: Line = { mine = true, text = text, time = stamp() }
	push(talk, line)
	task.spawn(function()
		local folder = TextChatService:FindFirstChild("TextChannels")
		local channel = folder and folder:WaitForChild(talk.id, CHANNEL_SECONDS) :: TextChannel?
		local ok, sent = pcall(function()
			return (channel :: TextChannel):SendAsync(text)
		end)
		if not ok then
			note(talk, "messages.fail.other")
			return
		end
		local why = FAILS[sent.Status]
		if why then
			note(talk, why)
			return
		end
		-- O que o filtro do Roblox trocou aparece igual para mim.
		local shown = Commands.unescape(sent.Text)
		if shown ~= "" and shown ~= line.text then
			line.text = shown
			local thread = onScreen(talk.id)
			if thread then
				thread.rewrite(line)
			end
		end
	end)
end

-- Pede algo ao servidor. done(id) quando deu certo; senão, o motivo aparece na tela.
local function ask(name: string, done: (id: string) -> (), ...: any)
	if busy then
		return
	end
	busy = true
	local sent = { ... }
	task.spawn(function()
		local ok, reply = pcall(function()
			return context.net:invoke(name, unpack(sent))
		end)
		busy = false
		if ok and type(reply) == "table" and reply.id then
			done(reply.id)
			return
		end
		problem = if ok and type(reply) == "table" then reply.message else context.text("messages.err.try")
		context.phone.notify(problem, APP)
	end)
end

-- Abre a conversa com alguém, criando se ainda não existe.
local function talkTo(userId: number)
	for _, talk in talks do
		if talk.direct and otherOf(talk).userId == userId then
			go("conversa", talk.id)
			return
		end
	end
	ask("Open", function(id: string)
		go("conversa", id)
	end, userId)
end

-- Telas ---------------------------------------------------------------------------------

local function backTo(page: any, name: string, to: string?, id: string?)
	page.back(name, C.messages[2], function()
		go(to, id)
	end)
end

local function drawList(page: any)
	page.title(context.text("messages.app"), {
		{
			icon = "mais",
			colors = C.messages,
			run = function()
				query = ""
				go("nova")
			end,
		},
	})
	local list: { Talk } = {}
	for _, talk in talks do
		if #talk.lines > 0 or not talk.direct then
			table.insert(list, talk)
		end
	end
	table.sort(list, function(a, b)
		return a.last > b.last
	end)
	local card = page.card()
	for _, talk in list do
		local last = talk.lines[#talk.lines]
		local preview = context.plural("messages.people", #talk.members)
		if last then
			local who = if last.mine then context.text("messages.you") else last.name
			preview = if who then `{who}: {last.text}` else last.text
		end
		local face, second = facesOf(talk)
		page.person(card, {
			userId = face,
			second = second,
			name = titleOf(talk),
			note = preview,
			online = talk.direct,
			strong = talk.unread > 0,
			count = talk.unread,
			side = if last then last.time else nil,
		}, function()
			go("conversa", talk.id)
		end)
	end
	if #list == 0 then
		page.row(card, context.text("messages.none"), "")
		page.link(card, context.text("messages.new"), C.messages[2], function()
			query = ""
			go("nova")
		end)
	end
end

local function drawTalk(page: any, talk: Talk)
	talk.unread = 0
	badge()
	local other = otherOf(talk)
	local face, second = facesOf(talk)
	local blocked = talk.direct and contacts().status(other.userId) == "blocked"
	local thread = page.thread({
		name = titleOf(talk),
		note = if talk.direct then context.text("messages.here") else context.plural("messages.people", #talk.members),
		userId = face,
		second = second,
		online = talk.direct,
		messages = talk.lines,
		hint = context.text("messages.hint"),
		value = talk.draft,
		limit = Rules.LENGTH,
		blocked = if blocked then context.text("messages.blocked", { name = other.name }) else nil,
		colors = C.messages,
		back = function()
			go(nil)
		end,
		more = function()
			local items: { any } = {}
			if talk.direct then
				items = contacts().options(other)
			else
				table.insert(items, {
					text = context.text("messages.group.people"),
					run = function()
						go("pessoas", talk.id)
					end,
				})
				table.insert(items, {
					text = context.text("messages.group.leave"),
					color = C.bad,
					run = function()
						ask("Leave", function() end, talk.id, me.UserId)
					end,
				})
			end
			page.sheet(items, context.text("contacts.close"))
		end,
		changed = function(text: string)
			talk.draft = text
		end,
		send = function(text: string)
			send(talk, text)
		end,
	})
	view = { id = talk.id, page = page, thread = thread, blocked = blocked }
end

local function searchField(page: any, fill: () -> ())
	page.field(page.card(), {
		hint = context.text("contacts.search"),
		icon = "lupa",
		value = query,
		changed = function(text: string)
			query = string.match(text, "^%s*(.-)%s*$") or ""
			fill()
		end,
	})
end

local function drawNew(page: any)
	backTo(page, context.text("messages.app"), nil)
	page.title(context.text("messages.new"))
	local clear: () -> ()
	local function fill()
		clear()
		if query == "" then
			local card = page.card()
			page.link(card, context.text("messages.group.new"), C.messages[2], function()
				groupName, picked = "", {}
				go("grupo")
			end)
		end
		contacts().lists(page, query, function(person: any)
			return nil, function()
				talkTo(person.userId)
			end
		end)
	end
	searchField(page, function()
		fill()
	end)
	clear = page.mark()
	fill()
	page.connect(contacts().changed, fill)
end

local function pickedIds(): { number }
	local ids = {}
	for userId in picked do
		table.insert(ids, userId)
	end
	return ids
end

-- As pessoas da cidade com a marca de quem foi escolhido.
local function drawPicker(page: any, skip: { [number]: boolean }, max: number, changed: () -> ())
	local clear: () -> ()
	local fill: () -> ()
	fill = function()
		clear()
		page.label(context.text("contacts.everyone"))
		local card = page.card()
		local count = 0
		for _, person in contacts().people() do
			if not skip[person.userId] and contacts().status(person.userId) ~= "blocked" then
				count += 1
				local on = picked[person.userId]
				local function toggle()
					if on then
						picked[person.userId] = nil
					elseif #pickedIds() < max then
						picked[person.userId] = true
					end
					fill()
					changed()
				end
				page.person(card, {
					userId = person.userId,
					name = person.name,
					note = person.note,
					online = true,
					actions = {
						if on
							then { icon = "certo", back = C.messages[2], color = WHITE, run = toggle }
							else { icon = "mais", back = C.line, color = C.muted, run = toggle },
					},
				}, toggle)
			end
		end
		if count == 0 then
			page.row(card, context.text("contacts.everyone.none"), "")
		end
	end
	clear = page.mark()
	fill()
	page.connect(contacts().changed, fill)
end

local function drawGroup(page: any)
	backTo(page, context.text("messages.new"), "nova")
	page.title(context.text("messages.group.new"))
	page.field(page.card(), {
		hint = context.text("messages.group.name"),
		value = groupName,
		changed = function(text: string)
			groupName = text
		end,
	})
	local max = context.config.groupMax - 1
	local set: (string, boolean) -> ()
	local function update()
		local count = #pickedIds()
		set(context.text("messages.group.create", { count = count + 1, max = max + 1 }), count > 0)
	end
	set = page.button("", C.messages, function()
		ask("Create", function(id: string)
			go("conversa", id)
		end, groupName, pickedIds())
	end)
	update()
	drawPicker(page, {}, max, update)
end

local function drawPeople(page: any, talk: Talk)
	backTo(page, titleOf(talk), "conversa", talk.id)
	page.title(context.text("messages.group.people"))
	local mine = talk.owner == me.UserId
	local card = page.card()
	for _, member in talk.members do
		local actions = nil
		if mine and member.userId ~= me.UserId then
			actions = {
				{
					icon = "fechar",
					back = C.line,
					color = C.muted,
					run = function()
						ask("Leave", function() end, talk.id, member.userId)
					end,
				},
			}
		end
		page.person(card, {
			userId = member.userId,
			name = member.name,
			note = context.text(
				if member.userId == talk.owner then "messages.group.owner" else "messages.group.member"
			),
			actions = actions,
		})
	end
	if mine and #talk.members < context.config.groupMax then
		page.link(card, context.text("messages.group.add"), C.messages[2], function()
			picked = {}
			go("incluir", talk.id)
		end)
	end
end

local function drawInclude(page: any, talk: Talk)
	backTo(page, context.text("messages.group.people"), "pessoas", talk.id)
	page.title(context.text("messages.group.add"))
	local set: (string, boolean) -> ()
	local function update()
		set(context.text("messages.group.include"), #pickedIds() > 0)
	end
	set = page.button("", C.messages, function()
		ask("Add", function(id: string)
			go("conversa", id)
		end, talk.id, pickedIds())
	end)
	update()
	local skip = {}
	for _, member in talk.members do
		skip[member.userId] = true
	end
	drawPicker(page, skip, context.config.groupMax - #talk.members, update)
end

local function draw(page: any)
	view = nil
	if page.entered then
		step, current = nil, nil
	end
	page.at(step)
	local talk = if current then talks[current] else nil
	if step == "nova" then
		drawNew(page)
	elseif step == "grupo" then
		drawGroup(page)
	elseif talk and step == "pessoas" then
		drawPeople(page, talk)
	elseif talk and step == "incluir" then
		drawInclude(page, talk)
	elseif talk then
		drawTalk(page, talk)
	else
		step, current = nil, nil
		drawList(page)
	end
end

-- Uma conversa nova, ou mudou quem está nela.
local function updated(sent: any)
	local talk = talks[sent.id]
	if talk == nil then
		talk = {
			id = sent.id,
			direct = sent.direct,
			name = sent.name,
			owner = sent.owner,
			members = sent.members,
			lines = {},
			last = os.clock(),
			unread = 0,
			draft = "",
		}
		talks[sent.id] = talk
		if not talk.direct then
			note(talk, "messages.group.start", { name = nameIn(talk, talk.owner) })
			if talk.owner ~= me.UserId then
				talk.unread = 1
				badge()
				context.phone.notify(
					context.text("messages.notice.group", { name = nameIn(talk, talk.owner), group = talk.name }),
					APP,
					function()
						go("conversa", sent.id)
					end
				)
			end
		end
	else
		local before, now = {}, {}
		for _, member in talk.members do
			before[member.userId] = member.name
		end
		for _, member in sent.members do
			now[member.userId] = true
		end
		local old = talk.members
		talk.owner, talk.members = sent.owner, sent.members
		for _, member in sent.members do
			if before[member.userId] == nil then
				note(talk, "messages.group.joined", { name = member.name })
			end
		end
		for _, member in old do
			if now[member.userId] == nil then
				note(talk, "messages.group.left", { name = member.name })
			end
		end
	end
	local waiting = early[sent.id]
	early[sent.id] = nil
	for _, message in waiting or {} do
		received(message)
	end
	if step == nil or current == sent.id then
		redraw()
	end
end

function Messages.init(ctx: Types.Context)
	context = ctx
	ctx.net:on("Talk", updated)
	ctx.net:on("Gone", function(id: string)
		local talk = talks[id]
		talks[id], early[id] = nil, nil
		badge()
		if talk and current == id then
			if onScreen(id) then
				ctx.phone.notify(ctx.text("messages.ended", { name = titleOf(talk) }), APP)
			end
			go(nil)
		elseif step == nil then
			redraw()
		end
	end)
	contacts().setMessenger(function(userId: number)
		ctx.phone.open(APP)
		talkTo(userId)
	end)
end

function Messages.start(ctx: Types.Context)
	ctx.phone.app({
		id = APP,
		name = "messages.app",
		icon = "mensagem",
		colors = C.messages,
		order = 2,
		draw = draw,
	})
	TextChatService.MessageReceived:Connect(received)
	-- Bloqueou ou desbloqueou quem está na conversa aberta.
	contacts().changed:Connect(function()
		local talk = if current then talks[current] else nil
		if talk and talk.direct and step == "conversa" and onScreen(talk.id) then
			local blocked = contacts().status(otherOf(talk).userId) == "blocked"
			if blocked ~= (view.blocked == true) then
				redraw()
			end
		end
	end)
end

return Messages
