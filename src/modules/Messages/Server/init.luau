--!strict
-- Runtime do Messages no servidor: cria o canal de cada conversa e decide quem recebe. O texto não
-- passa por aqui: o cliente manda pelo TextChannel, e o núcleo do chat aplica o mute e guarda as
-- provas das denúncias.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Phone = require(ReplicatedStorage.Shared.Core.Phone)
local Rules = require(ReplicatedStorage.Modules.Messages.Rules)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Messages = {}

-- O que depende do Roblox (os testes trocam). channel: o que open devolve.
Messages.services = {
	open = function(name: string): any
		local channel = Instance.new("TextChannel")
		channel.Name = name
		channel.Parent = TextChatService:WaitForChild("TextChannels", 30)
		return channel
	end,
	close = function(channel: any)
		channel:Destroy()
	end,
	-- Só recebe quem pode ter conversa particular com esta pessoa (idade e configurações da conta).
	requester = function(channel: any, player: any)
		channel:SetDirectChatRequester(player)
	end,
	joinAsync = function(channel: any, userId: number): boolean
		local ok, source = pcall(channel.AddUserAsync, channel, userId)
		return ok and source ~= nil
	end,
	leave = function(channel: any, userId: number)
		for _, source in channel:GetChildren() do
			if source:IsA("TextSource") and source.UserId == userId then
				source:Destroy()
			end
		end
	end,
	-- Destes, com quem o Roblox deixa este jogador conversar. nil: não deu para saber.
	allowedAsync = function(player: any, userIds: { number }): { number }?
		local ok, list = pcall(TextChatService.CanUsersDirectChatAsync, TextChatService, player.UserId, userIds)
		return if ok and type(list) == "table" then list else nil
	end,
}

type Talk = Rules.Talk & { channel: any }

local context: Types.Context
local talks: { [string]: Talk } = {}
local counter = 0

local function contacts(): any
	return context.getModule("Contacts")
end

local function announce(talk: Talk)
	local members = {}
	for _, userId in talk.members do
		local player = contacts().here(userId)
		table.insert(members, { userId = userId, name = if player then contacts().nameOf(player) else "?" })
	end
	for _, userId in talk.members do
		local player = contacts().here(userId)
		if player then
			context.net:fire("Talk", player, {
				id = talk.id,
				direct = talk.direct,
				name = talk.name,
				owner = talk.owner,
				members = members,
			})
		end
	end
end

-- Cria a conversa com quem conseguiu entrar no canal.
local function start(owner: any, name: string, direct: boolean, others: { number }): Talk?
	counter += 1
	local id = `{Phone.CHANNEL}{counter}`
	local channel = Messages.services.open(id)
	local talk: Talk = {
		id = id,
		direct = direct,
		name = name,
		owner = owner.UserId,
		members = {},
		channel = channel,
	}
	talks[id] = talk
	Messages.services.requester(channel, owner)
	for _, userId in { owner.UserId, unpack(others) } do
		if Messages.services.joinAsync(channel, userId) and contacts().here(userId) then
			table.insert(talk.members, userId)
		end
	end
	if #talk.members < 2 or talk.members[1] ~= owner.UserId then
		talks[id] = nil
		Messages.services.close(channel)
		return nil
	end
	announce(talk)
	return talk
end

local function directBetween(one: number, two: number): Talk?
	for _, talk in talks do
		if talk.direct and Rules.reaches(talk, one, two) then
			return talk
		end
	end
	return nil
end

type Reply = { id: string?, message: string? }

local function fail(player: any, key: string, args: any?): Reply
	return { message = context.text(key, args, player) }
end

local opening: { [string]: boolean } = {}

function Messages.open(player: any, userId: number): Reply
	local other = contacts().here(userId)
	if other == nil or userId == player.UserId then
		return fail(player, "messages.err.gone")
	end
	local name = contacts().nameOf(other)
	if contacts().blocked(player, userId) then
		return fail(player, "messages.err.blocked", { name = name })
	end
	local talk = directBetween(player.UserId, userId)
	if talk then
		return { id = talk.id }
	end
	local pair = `{math.min(player.UserId, userId)}:{math.max(player.UserId, userId)}`
	if opening[pair] then
		return fail(player, "messages.err.try")
	end
	opening[pair] = true
	local allowed = Messages.services.allowedAsync(player, { userId })
	local made = if allowed and table.find(allowed, userId) then start(player, "", true, { userId }) else nil
	opening[pair] = nil
	if made then
		return { id = made.id }
	end
	return fail(player, if allowed then "messages.err.account" else "messages.err.try", { name = name })
end

-- Destas pessoas, quem pode entrar num grupo deste jogador.
local function invited(player: any, userIds: { number }): { number }
	local here = {}
	for _, userId in userIds do
		if contacts().here(userId) and not contacts().hides(player, userId) then
			table.insert(here, userId)
		end
	end
	if #here == 0 then
		return here
	end
	local allowed = Messages.services.allowedAsync(player, here) or {}
	local list = {}
	for _, userId in here do
		if table.find(allowed, userId) then
			table.insert(list, userId)
		end
	end
	return list
end

function Messages.create(player: any, rawName: string, sent: { any }): Reply
	local max = context.config.groupMax
	local ids = Rules.ids(sent, { player.UserId }, max - 1)
	local name = Rules.name(rawName)
	if ids == nil or #ids == 0 then
		return fail(player, "messages.err.pick", { max = max })
	elseif name == nil then
		return fail(player, "messages.err.name", { min = Rules.NAME_MIN, max = Rules.NAME_MAX })
	end
	local mine = 0
	for _, talk in talks do
		if not talk.direct and talk.owner == player.UserId then
			mine += 1
		end
	end
	if mine >= context.config.groupsEach then
		return fail(player, "messages.err.groups", { max = context.config.groupsEach })
	end
	if not context.guard.cooldown(player, "groupName", Rules.NAME_SECONDS) then
		return fail(player, "messages.err.wait", { seconds = Rules.NAME_SECONDS })
	end
	local shown = context.getModule("Chat").filter(name, player.UserId)
	if shown == nil then
		return fail(player, "messages.err.try")
	elseif shown ~= name then
		return fail(player, "messages.err.filtered")
	end
	local people = invited(player, ids)
	local talk = if #people > 0 then start(player, shown, false, people) else nil
	return if talk then { id = talk.id } else fail(player, "messages.err.nobody")
end

function Messages.add(player: any, id: string, sent: { any }): Reply
	local talk = talks[id]
	if talk == nil or talk.direct or talk.owner ~= player.UserId then
		return fail(player, "messages.err.owner")
	end
	local max = context.config.groupMax
	local ids = Rules.ids(sent, talk.members, max - #talk.members)
	if ids == nil or #ids == 0 then
		return fail(player, "messages.err.pick", { max = max })
	end
	local added = 0
	for _, userId in invited(player, ids) do
		if
			#talk.members < max
			and Messages.services.joinAsync(talk.channel, userId)
			and contacts().here(userId)
			and not table.find(talk.members, userId)
		then
			table.insert(talk.members, userId)
			added += 1
		end
	end
	if talks[id] == nil or added == 0 then
		return fail(player, "messages.err.nobody")
	end
	announce(talk)
	return { id = id }
end

local function finish(talk: Talk)
	talks[talk.id] = nil
	Messages.services.close(talk.channel)
	for _, userId in talk.members do
		local player = contacts().here(userId)
		if player then
			context.net:fire("Gone", player, talk.id)
		end
	end
end

-- Tira alguém. Uma conversa a dois acaba; um grupo passa para quem entrou depois do dono.
local function drop(talk: Talk, userId: number)
	local at = table.find(talk.members, userId)
	if at == nil then
		return
	end
	if talk.direct or #talk.members <= 2 then
		finish(talk)
		return
	end
	table.remove(talk.members, at)
	Messages.services.leave(talk.channel, userId)
	if talk.owner == userId then
		talk.owner = talk.members[1]
		local owner = contacts().here(talk.owner)
		if owner then
			Messages.services.requester(talk.channel, owner)
		end
	end
	announce(talk)
end

function Messages.leave(player: any, id: string, userId: number): Reply
	local talk = talks[id]
	if talk == nil or not table.find(talk.members, player.UserId) then
		return { id = id }
	end
	if userId ~= player.UserId and (talk.direct or talk.owner ~= player.UserId) then
		return fail(player, "messages.err.owner")
	end
	drop(talk, userId)
	local gone = contacts().here(userId)
	if gone and talks[id] then
		context.net:fire("Gone", gone, id)
	end
	return { id = id }
end

-- Saiu da cidade.
function Messages.forget(userId: number)
	local mine = {}
	for _, talk in talks do
		if table.find(talk.members, userId) then
			table.insert(mine, talk)
		end
	end
	for _, talk in mine do
		drop(talk, userId)
	end
end

function Messages.delivers(senderId: number, recipientId: number, message: any): boolean
	local name = message.TextChannel and message.TextChannel.Name or ""
	if string.sub(name, 1, #Phone.CHANNEL) ~= Phone.CHANNEL then
		return true -- não é do celular
	end
	if not Rules.reaches(talks[name], senderId, recipientId) then
		return false
	end
	if string.sub(message.Text or "", 1, 1) == "/" then
		return false -- um comando errado não vira conversa
	end
	return senderId == recipientId or not contacts().hidesIds(senderId, recipientId)
end

function Messages.init(ctx: Types.Context)
	context = ctx
	talks, opening, counter = {}, {}, 0
	ctx.chat.canDeliver(Messages.delivers)
	ctx.net:handle("Open", Messages.open)
	ctx.net:handle("Create", Messages.create)
	ctx.net:handle("Add", Messages.add)
	ctx.net:handle("Leave", Messages.leave)
end

function Messages.start(_ctx: Types.Context)
	Players.PlayerRemoving:Connect(function(player: Player)
		Messages.forget(player.UserId)
	end)
end

return Messages
