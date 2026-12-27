--!strict
-- Runtime do Contacts no servidor: pedidos, amigos e bloqueados. Pedir só dá para quem está na
-- cidade; o resto chega ao outro também se ele já saiu (ctx.data.sendAsync).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.Contacts.Rules)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Contacts = {}

local VANISH_ATTRIBUTE = "VoxelVanish"

-- O que depende do Roblox (os testes trocam).
Contacts.services = {
	now = os.time,
	players = function(): { any }
		return Players:GetPlayers()
	end,
}

local context: Types.Context

local function bookOf(player: any): Rules.Book?
	return context.data.global(player)
end

local function tell(player: any)
	local book = bookOf(player)
	if book then
		context.net:fire("State", player, {
			friends = book.friends,
			sent = book.sent,
			received = book.received,
			blocked = book.blocked,
		})
	end
end

local function find(userId: number): any?
	for _, player in Contacts.services.players() do
		if player.UserId == userId then
			return player
		end
	end
	return nil
end

-- O jogador que está nesta cidade e que os outros podem ver (staff invisível não conta).
function Contacts.here(userId: number): any?
	local player = find(userId)
	return if player and not player:GetAttribute(VANISH_ATTRIBUTE) then player else nil
end

function Contacts.nameOf(player: any): string
	local nick = player:GetAttribute("ChatNick")
	return if type(nick) == "string" then nick else player.DisplayName
end

function Contacts.isFriend(player: any, userId: number): boolean
	local book = bookOf(player)
	return book ~= nil and book.friends[tostring(userId)] ~= nil
end

local function blocks(userId: number, otherId: number): boolean
	local player = find(userId)
	local book = player and bookOf(player)
	return book ~= nil and book.blocked[tostring(otherId)] ~= nil
end

-- Este jogador bloqueou o outro.
function Contacts.blocked(player: any, userId: number): boolean
	return blocks(player.UserId, userId)
end

-- Um dos dois bloqueou o outro.
function Contacts.hidesIds(one: number, two: number): boolean
	return blocks(one, two) or blocks(two, one)
end

function Contacts.hides(player: any, userId: number): boolean
	return Contacts.hidesIds(player.UserId, userId)
end

local function send(player: any, userId: number, kind: string): boolean
	return (
		context.data.sendAsync("global", userId, {
			kind = kind,
			from = player.UserId,
			name = Contacts.nameOf(player),
		})
	)
end

type Reply = { ok: boolean, message: string? }

local ACTIONS: { [string]: (player: any, book: Rules.Book, userId: number, key: string) -> (string?, any?) } = {}

local function befriend(player: any, book: Rules.Book, userId: number, name: string): (string?, any?)
	if Rules.count(book.friends) >= context.config.maxFriends then
		return "contacts.err.full", { max = context.config.maxFriends }
	end
	if not send(player, userId, "accepted") then
		return "contacts.err.save", nil
	end
	Rules.forget(book, userId)
	book.friends[tostring(userId)] = { name = name, at = Contacts.services.now() }
	return nil, nil
end

function ACTIONS.add(player, book, userId, key)
	local target = Contacts.here(userId)
	if target == nil or userId == player.UserId then
		return "contacts.err.gone", nil
	end
	local name = Contacts.nameOf(target)
	if book.blocked[key] then
		return "contacts.err.blocked", { name = name }
	elseif book.friends[key] or book.sent[key] then
		return nil, nil
	elseif book.received[key] then
		return befriend(player, book, userId, name)
	elseif Rules.count(book.friends) >= context.config.maxFriends then
		return "contacts.err.full", { max = context.config.maxFriends }
	end
	-- Quem me bloqueou não recebe o pedido, e eu não fico sabendo.
	if not blocks(userId, player.UserId) and not send(player, userId, "request") then
		return "contacts.err.save", nil
	end
	if book.friends[key] == nil then -- o pedido dele pode ter chegado enquanto o meu ia
		book.sent[key] = { name = name, at = Contacts.services.now() }
		Rules.trim(book.sent, Rules.MAX_PENDING)
	end
	return nil, nil
end

function ACTIONS.accept(player, book, userId, key)
	local entry = book.received[key]
	return if entry then befriend(player, book, userId, entry.name) else nil, nil
end

-- Recusar, cancelar e desfazer: some dos dois lados.
local function undo(player: any, book: Rules.Book, userId: number, _key: string): (string?, any?)
	if Rules.status(book, userId) == nil then
		return nil, nil
	end
	if not send(player, userId, "gone") then
		return "contacts.err.save", nil
	end
	Rules.forget(book, userId)
	return nil, nil
end
ACTIONS.decline, ACTIONS.cancel, ACTIONS.remove = undo, undo, undo

function ACTIONS.block(player, book, userId, key)
	local target = find(userId)
	local known = book.friends[key] or book.received[key] or book.sent[key]
	if userId == player.UserId or (target == nil and known == nil) then
		return "contacts.err.gone", nil
	end
	-- Bloqueia já, mesmo que o aviso ao outro lado falhe.
	book.blocked[key] = { name = if target then Contacts.nameOf(target) else known.name, at = Contacts.services.now() }
	Rules.trim(book.blocked, Rules.MAX_BLOCKED)
	if known then
		Rules.forget(book, userId)
		send(player, userId, "gone")
	end
	return nil, nil
end

function ACTIONS.unblock(_player, book, _userId, key)
	book.blocked[key] = nil
	return nil, nil
end

function Contacts.act(player: any, action: string, userId: number): Reply
	local run = ACTIONS[action]
	local book = bookOf(player)
	if run == nil or book == nil then
		return { ok = false, message = context.text("contacts.err.save", nil, player) }
	end
	local problem, args = run(player, book, userId, tostring(userId))
	tell(player)
	if problem then
		return { ok = false, message = context.text(problem, args, player) }
	end
	return { ok = true }
end

function Contacts.init(ctx: Types.Context)
	context = ctx
	ctx.data.onMessage(function(player: any, book: Rules.Book, body: any): any
		local new = Rules.hear(book, body.kind, body.from, body.name, Contacts.services.now())
		task.defer(tell, player) -- na entrada, os dados só ficam prontos depois daqui
		if new then
			ctx.phone.notify(player, `contacts.notice.{body.kind}`, { name = body.name })
		end
		return nil
	end)
	ctx.data.onPlayerReady(function(player: any)
		local book = bookOf(player)
		if book then
			Rules.expire(book, Contacts.services.now(), ctx.config.requestDays * 86400)
			tell(player)
		end
	end)
	ctx.net:handle("Act", Contacts.act)
end

return Contacts
