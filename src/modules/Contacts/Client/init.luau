--!strict
-- Runtime do Contacts no cliente: o app Contatos. Para os outros módulos do celular
-- (ctx.getModule("Contacts")):
--
--   people(busca?)          quem está na cidade: { Person }, por nome
--   describe(player)        uma Person: { userId, name, note, player }
--   status(userId)          "friend", "sent", "received", "blocked" ou nil
--   lists(page, busca, fn)  os cartões Amigos e Todos na cidade; fn(person) devolve ações e o toque
--   options(person)         as escolhas do menu de uma pessoa (adicionar, bloquear...)
--   setMessenger(fn)        quem abre uma conversa com o UserId (módulo Messages)
--   changed                 sinal: mudou uma lista, ou alguém entrou ou saiu

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Jobs = require(ReplicatedStorage.Shared.Jobs)
local Rules = require(ReplicatedStorage.Modules.Contacts.Rules)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Contacts = {}

local C = Style.Phone
local WHITE = Color3.new(1, 1, 1)
local APP = "contatos"
local METERS = 0.28 -- um stud
local NEAR_STUDS, NEAREST = 100, 8 -- "Perto de você"
local LOOK_SECONDS = 2
local VANISH_ATTRIBUTE = "VoxelVanish"

export type Person = { userId: number, name: string, note: string, player: Player }

Contacts.changed = Signal.new()

local context: Types.Context
local book: Rules.Book = { friends = {}, sent = {}, received = {}, blocked = {} }
local messenger: ((userId: number) -> ())? = nil
local adding = false -- na tela de adicionar
local query = ""

function Contacts.status(userId: number): string?
	return Rules.status(book, userId)
end

function Contacts.setMessenger(fn: (userId: number) -> ())
	messenger = fn
end

function Contacts.describe(player: Player): Person
	local job = player:GetAttribute("ChatJob")
	return {
		userId = player.UserId,
		name = context.getModule("Chat").nameOf(player),
		note = context.text(`core.job.{if type(job) == "string" then job else Jobs.NONE}`),
		player = player,
	}
end

function Contacts.people(search: string?): { Person }
	local wanted = string.lower(search or "")
	local list = {}
	for _, player in Players:GetPlayers() do
		if player ~= Players.LocalPlayer and not player:GetAttribute(VANISH_ATTRIBUTE) then
			local person = Contacts.describe(player)
			local all = string.lower(`{person.name} {player.DisplayName} {player.Name}`)
			if wanted == "" or string.find(all, wanted, 1, true) then
				table.insert(list, person)
			end
		end
	end
	table.sort(list, function(a: Person, b: Person)
		local one, two = string.lower(a.name), string.lower(b.name)
		return if one == two then a.userId < b.userId else one < two
	end)
	return list
end

-- Quem está perto, com os studs, do mais perto ao mais longe.
local function near(): { { person: Person, studs: number } }
	local me = Players.LocalPlayer
	local list = {}
	for _, person in Contacts.people() do
		local character = person.player.Character
		local studs = if character then me:DistanceFromCharacter(character:GetPivot().Position) else 0
		if studs > 0 and studs <= NEAR_STUDS then
			table.insert(list, { person = person, studs = studs })
		end
	end
	table.sort(list, function(a: any, b: any)
		return a.studs < b.studs
	end)
	while #list > NEAREST do
		table.remove(list)
	end
	return list
end

local function act(action: string, userId: number)
	task.spawn(function()
		local ok, reply = pcall(function()
			return context.net:invoke("Act", action, userId)
		end)
		if not ok or type(reply) ~= "table" then
			context.phone.notify(context.text("contacts.err.save"), APP)
		elseif not reply.ok then
			context.phone.notify(reply.message, APP)
		end
	end)
end
Contacts.act = act

function Contacts.options(person: { userId: number, name: string }): { any }
	local function item(key: string, action: string, color: Color3?): any
		return {
			text = context.text(key),
			color = color,
			run = function()
				act(action, person.userId)
			end,
		}
	end
	local status = Contacts.status(person.userId)
	if status == "blocked" then
		return { item("contacts.unblock", "unblock") }
	end
	local first = if status == "friend"
		then item("contacts.remove", "remove", C.bad)
		elseif status == "sent" then item("contacts.cancelRequest", "cancel")
		elseif status == "received" then item("contacts.accept", "accept")
		else item("contacts.addFriend", "add")
	return { first, item("contacts.block", "block", C.bad) }
end

-- Os dois cartões de pessoas. each(person) -> ações da linha e o que acontece ao tocar nela.
function Contacts.lists(page: any, search: string, each: (person: Person) -> ({ any }?, (() -> ())?))
	local people = Contacts.people(search)
	local function card(label: string, empty: string, show: (person: Person) -> boolean)
		page.label(context.text(label))
		local list = page.card()
		local count = 0
		for _, person in people do
			if show(person) then
				count += 1
				local actions, run = each(person)
				page.person(list, {
					userId = person.userId,
					name = person.name,
					note = person.note,
					online = true,
					actions = actions,
				}, run)
			end
		end
		if count == 0 then
			page.row(list, context.text(if search == "" then empty else "contacts.notFound"), "")
		end
	end
	card("contacts.friends", "contacts.friends.none", function(person)
		return Contacts.status(person.userId) == "friend"
	end)
	card("contacts.everyone", "contacts.everyone.none", function()
		return true
	end)
end

-- Os botões ✓ e ✕ de um pedido.
local function answer(userId: number): { any }
	return {
		{
			icon = "fechar",
			back = C.track,
			color = C.muted,
			run = function()
				act("decline", userId)
			end,
		},
		{
			icon = "certo",
			back = C.good,
			color = WHITE,
			run = function()
				act("accept", userId)
			end,
		},
	}
end

local function drawList(page: any)
	page.title(context.text("contacts.app"), {
		{
			icon = "mais",
			colors = C.contacts,
			run = function()
				adding, query = true, ""
				page.refresh()
			end,
		},
	})
	local clear = page.mark()
	local function fill()
		clear()
		local waiting: any = nil
		for _, person in Contacts.people() do
			if Contacts.status(person.userId) == "received" then
				waiting = waiting or page.card({ color = C.request })
				page.person(waiting, {
					userId = person.userId,
					name = person.name,
					note = context.text("contacts.request"),
					actions = answer(person.userId),
				})
			end
		end
		Contacts.lists(page, "", function(person: Person)
			local actions = nil
			local open = messenger
			if open and Contacts.status(person.userId) ~= "blocked" then
				actions = {
					{
						icon = "mensagem",
						back = C.soft,
						color = C.messages[2],
						run = function()
							open(person.userId)
						end,
					},
				}
			end
			return actions, function()
				page.sheet(Contacts.options(person), context.text("contacts.close"))
			end
		end)
		if next(book.blocked) then
			page.label(context.text("contacts.blocked"))
			local card = page.card()
			for key, entry in book.blocked do
				local userId = tonumber(key) :: number
				page.person(card, {
					userId = userId,
					name = entry.name,
					note = context.text("contacts.blocked.note"),
					actions = {
						{
							text = context.text("contacts.unblock"),
							colors = { C.line },
							color = C.ink,
							run = function()
								act("unblock", userId)
							end,
						},
					},
				})
			end
		end
	end
	fill()
	page.connect(Contacts.changed, fill)
end

local function drawAdd(page: any)
	page.back(context.text("contacts.app"), C.contacts[2], function()
		adding = false
		page.refresh()
	end)
	page.title(context.text("contacts.add"))
	local clear: () -> ()
	local fill: () -> ()
	page.field(page.card(), {
		hint = context.text("contacts.search"),
		icon = "lupa",
		value = query,
		changed = function(text: string)
			query = string.match(text, "^%s*(.-)%s*$") or ""
			fill()
		end,
	})
	clear = page.mark()

	local function row(card: any, person: Person, note: string)
		local status = Contacts.status(person.userId)
		local function pill(key: string, colors: { Color3 }, color: Color3, action: string): { any }
			return {
				{
					text = context.text(key),
					colors = colors,
					color = color,
					run = function()
						act(action, person.userId)
					end,
				},
			}
		end
		local actions: { any }
		if status == "friend" then
			actions = { { icon = "certo", color = C.good } }
		elseif status == "received" then
			actions = pill("contacts.accept", { C.good }, WHITE, "accept")
		elseif status == "sent" then
			actions = pill("contacts.cancel", { C.line }, C.ink, "cancel")
		elseif status == "blocked" then
			actions = pill("contacts.unblock", { C.line }, C.ink, "unblock")
		else
			actions = pill("contacts.add", { C.contacts[2] }, WHITE, "add")
		end
		page.person(card, { userId = person.userId, name = person.name, note = note, actions = actions })
	end

	fill = function()
		clear()
		if query ~= "" then
			page.label(context.text("contacts.found"))
			local card = page.card()
			local found = Contacts.people(query)
			for _, person in found do
				row(card, person, person.note)
			end
			if #found == 0 then
				page.row(card, context.text("contacts.notFound"), "")
			end
			return
		end
		page.label(context.text("contacts.near"))
		local card = page.card()
		local close = near()
		for _, one in close do
			row(card, one.person, `{math.max(1, math.round(one.studs * METERS))} m`)
		end
		if #close == 0 then
			page.row(card, context.text("contacts.near.none"), "")
		end
		local waiting: any = nil
		for _, person in Contacts.people() do
			if Contacts.status(person.userId) == "sent" then
				if waiting == nil then
					page.label(context.text("contacts.waiting"))
					waiting = page.card()
				end
				row(waiting, person, context.text("contacts.waiting.note"))
			end
		end
	end
	fill()
	page.connect(Contacts.changed, fill)
	-- Quem chegou perto ou se afastou.
	local seen = ""
	page.every(LOOK_SECONDS, function()
		local parts = {}
		for _, one in near() do
			table.insert(parts, `{one.person.userId}:{one.studs // 8}`)
		end
		local now = table.concat(parts, " ")
		if seen ~= now and query == "" then
			fill()
		end
		seen = now
	end)
end

function Contacts.init(ctx: Types.Context)
	context = ctx
	ctx.net:on("State", function(sent: any)
		book = sent
		Contacts.changed:Fire()
	end)
end

function Contacts.start(ctx: Types.Context)
	ctx.phone.app({
		id = APP,
		name = "contacts.app",
		icon = "contatos",
		colors = C.contacts,
		order = 4,
		draw = function(page: any)
			if page.entered then
				adding = false
			end
			page.at(if adding then "adicionar" else nil)
			if adding then
				drawAdd(page)
			else
				drawList(page)
			end
		end,
	})
	local function badge()
		local count = 0
		for _, person in Contacts.people() do
			if Contacts.status(person.userId) == "received" then
				count += 1
			end
		end
		ctx.phone.badge(APP, count)
	end
	Contacts.changed:Connect(badge)
	badge()

	local function watch(player: Player)
		for _, name in { "ChatNick", "ChatJob", VANISH_ATTRIBUTE } do
			player:GetAttributeChangedSignal(name):Connect(function()
				Contacts.changed:Fire()
			end)
		end
	end
	Players.PlayerAdded:Connect(function(player: Player)
		watch(player)
		Contacts.changed:Fire()
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(Contacts.changed.Fire, Contacts.changed)
	end)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
end

return Contacts
