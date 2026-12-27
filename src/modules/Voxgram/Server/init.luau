--!strict
-- Runtime do Voxgram no servidor: confere e grava as publicações, soma as curtidas e atende a staff.
--
-- As curtidas juntam na memória e vão ao banco de uma vez, para não gravar a cada toque.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArgTypes = require(ReplicatedStorage.Shared.Core.Commands.ArgTypes)
local Places = require(script.Places)
local Rules = require(ReplicatedStorage.Modules.Voxgram.Rules)
local Store = require(script.Store)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Voxgram = {}

local FEED_SECONDS, USER_SECONDS = 45, 60 -- quanto vale o que foi lido do banco
local FLUSH_SECONDS = 30
local STAFF_LINES = 10
local REPORT_SECONDS = 20

-- O que depende do Roblox (os testes trocam).
Voxgram.services = {
	now = os.time,
	place = function(player: any): string?
		local character = player.Character
		return if character and character.PrimaryPart then Places.at(character:GetPivot().Position) else nil
	end,
	-- Esta conta pode enviar e ver imagens de jogadores?
	mayShareAsync = function(player: any): boolean
		local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
		return ok and info.IsContentSharingAllowed == true
	end,
	-- A imagem existe e é dele (ou desta experiência), e não a de outra pessoa.
	ownsAsync = function(player: any, asset: number): boolean
		local ok, info = pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, asset, Enum.InfoType.Asset)
		if not ok or type(info) ~= "table" or type(info.Creator) ~= "table" then
			return false
		end
		local creator = info.Creator.CreatorTargetId or info.Creator.Id
		return creator == player.UserId or creator == game.CreatorId
	end,
	store = nil :: any, -- nil: o de verdade
}

type Cache = { at: number, list: { Rules.Post } }

local context: Types.Context
local store: any
local feed: Cache? = nil
local users: { [number]: Cache } = {}
local share: { [any]: boolean } = {}
local pending: { [number]: number } = {} -- curtidas ainda fora do banco
local sending: { [number]: number } = {} -- as que estão indo agora
local authors: { [number]: number } = {} -- autor de cada publicação com curtida pendente
local publishing: { [number]: boolean } = {}

local function now(): number
	return Voxgram.services.now()
end

local function mayShare(player: any): boolean
	if share[player] == nil then
		share[player] = Voxgram.services.mayShareAsync(player)
	end
	return share[player]
end

local function readFeed(): { Rules.Post }?
	local cached = feed
	if cached and now() - cached.at < FEED_SECONDS then
		return cached.list
	end
	local list = store.feedAsync()
	if list then
		feed = { at = now(), list = list }
		return list
	end
	return if cached then cached.list else nil
end

local function readUser(userId: number): { Rules.Post }?
	local cached = users[userId]
	if cached and now() - cached.at < USER_SECONDS then
		return cached.list
	end
	local list = store.ofAsync(userId)
	if list then
		users[userId] = { at = now(), list = list }
		return list
	end
	return if cached then cached.list else nil
end

-- Uma publicação que este servidor já leu.
local function known(id: number): Rules.Post?
	local post = if feed then Rules.find(feed.list, id) else nil
	if post then
		return post
	end
	for _, cached in users do
		local found = Rules.find(cached.list, id)
		if found then
			return found
		end
	end
	return nil
end

local function forget(id: number)
	local lists = { if feed then feed.list else {} }
	for _, cached in users do
		table.insert(lists, cached.list)
	end
	for _, list in lists do
		local _, index = Rules.find(list, id)
		if index then
			table.remove(list, index)
		end
	end
	pending[id] = nil
end

-- As publicações como este jogador as vê.
local function shown(player: any, list: { Rules.Post }): { Rules.Shown }
	local section = context.data.global(player)
	local contacts = context.getModule("Contacts")
	local photos = mayShare(player)
	local result = {}
	for _, post in list do
		if post.u ~= player.UserId and contacts.blocked(player, post.u) then
			continue
		end
		local photo = photos or post.u == player.UserId
		table.insert(result, {
			id = post.id,
			userId = post.u,
			name = post.n,
			at = post.t,
			likes = math.max(0, post.l + (pending[post.id] or 0) + (sending[post.id] or 0)),
			liked = section ~= nil and section.liked[tostring(post.id)] == true,
			caption = post.c,
			place = post.p,
			period = post.s,
			asset = if photo then post.a else nil,
			view = if photo then post.v else nil,
		})
	end
	return result
end

type Reply = { ok: boolean?, message: string?, posts: { Rules.Shown }?, share: boolean?, now: number? }

local function fail(player: any, key: string, args: any?): Reply
	return { ok = false, message = context.text(key, args, player) }
end

-- Por que ele não pode publicar agora: a chave e os argumentos.
local function refusal(section: any): (string?, any?)
	if section == nil then
		return "voxgram.err.save", nil
	end
	local banned = section.bannedUntil - now()
	if banned > 0 then
		return "voxgram.err.banned", { time = ArgTypes.formatDuration(banned) }
	end
	local wait = section.postedAt + context.config.postSeconds - now()
	if wait > 0 then
		return "voxgram.err.wait", { time = ArgTypes.formatDuration(wait) }
	end
	return nil, nil
end

function Voxgram.status(player: any): Reply
	local problem, args = refusal(context.data.global(player))
	if problem then
		return fail(player, problem, args)
	end
	return { ok = true, share = mayShare(player) }
end

function Voxgram.feed(player: any): Reply
	local list = readFeed()
	return if list then { posts = shown(player, list), now = now() } else fail(player, "voxgram.err.read")
end

function Voxgram.posts(player: any, userId: number): Reply
	local list = readUser(userId)
	return if list then { posts = shown(player, list), now = now() } else fail(player, "voxgram.err.read")
end

local where: { [any]: string? } = {} -- onde cada um tirou a última foto

function Voxgram.where(player: any): string?
	where[player] = Voxgram.services.place(player)
	return where[player]
end

local function publish(player: any, section: any, sent: any): Reply
	local caption = Rules.caption(sent.caption)
	if caption == nil then
		return fail(player, "voxgram.err.caption", { max = Rules.CAPTION })
	end
	local period = if table.find(Rules.PERIODS, sent.period) then sent.period else nil
	if caption == "" and sent.asset == nil and period == nil then
		return fail(player, "voxgram.err.empty")
	end
	local asset, view = nil, nil
	if sent.asset ~= nil then
		asset, view = sent.asset, Rules.view(sent.view)
		if
			type(asset) ~= "number"
			or asset % 1 ~= 0
			or asset <= 0
			or view == nil
			or not mayShare(player)
			or not Voxgram.services.ownsAsync(player, asset)
		then
			return fail(player, "voxgram.err.photo")
		end
	end
	if caption ~= "" then
		if not context.guard.cooldown(player, "caption", Rules.FILTER_SECONDS) then
			return fail(player, "voxgram.err.wait", { time = ArgTypes.formatDuration(Rules.FILTER_SECONDS) })
		end
		local clean = context.getModule("Chat").filter(caption, player.UserId)
		if clean == nil then
			return fail(player, "voxgram.err.filter")
		end
		caption = clean
	end
	local id = store.nextIdAsync()
	if id == nil then
		return fail(player, "voxgram.err.save")
	end
	local post: Rules.Post = {
		id = id,
		u = player.UserId,
		n = player.DisplayName,
		t = now(),
		l = 0,
		c = if caption ~= "" then caption else nil,
		p = if sent.showPlace == true then where[player] else nil,
		s = if asset then period or Rules.PERIODS[1] else period, -- com foto, sempre tem a cena
		a = asset,
		v = view,
	}
	local newFeed, mine = store.addAsync(post, context.config.feedSize, context.config.keepPosts)
	if newFeed == nil then
		return fail(player, "voxgram.err.save")
	end
	feed = { at = now(), list = newFeed }
	users[player.UserId] = { at = now(), list = mine }
	section.postedAt = now()
	return { ok = true }
end

function Voxgram.publish(player: any, sent: any): Reply
	local section = context.data.global(player)
	local problem, args = refusal(section)
	if problem then
		return fail(player, problem, args)
	elseif publishing[player.UserId] then
		return fail(player, "voxgram.err.save")
	end
	publishing[player.UserId] = true
	local ok, reply = pcall(publish, player, section, sent)
	publishing[player.UserId] = nil
	if not ok then
		context.log:error("publicar para %s: %s", player.Name, tostring(reply))
		return fail(player, "voxgram.err.save")
	end
	return reply
end

local function erase(post: Rules.Post): boolean
	if not store.removeAsync(post.id, post.u) then
		return false
	end
	forget(post.id)
	return true
end

function Voxgram.delete(player: any, id: number): Reply
	local post = known(id)
	if post == nil then
		return { ok = true } -- já não existe
	elseif post.u ~= player.UserId then
		return fail(player, "voxgram.err.owner")
	end
	return if erase(post) then { ok = true } else fail(player, "voxgram.err.save")
end

function Voxgram.like(player: any, id: number, on: boolean)
	local section = context.data.global(player)
	local post = known(id)
	if section == nil or post == nil then
		return
	end
	local change = Rules.like(section.liked, id, on)
	if change ~= 0 then
		pending[id] = (pending[id] or 0) + change
		authors[id] = post.u
	end
end

-- Manda ao banco as curtidas que juntaram.
function Voxgram.flushAsync()
	if next(sending) ~= nil then
		return
	end
	local batch, count = {}, 0
	for id, change in pending do
		if change ~= 0 then
			batch[id] = change
			count += 1
		end
	end
	pending = {}
	if count == 0 then
		return
	end
	sending = batch
	local list = store.likesAsync(batch, authors)
	sending = {}
	if list == nil then
		for id, change in batch do
			pending[id] = (pending[id] or 0) + change
		end
		return
	end
	feed = { at = now(), list = list }
	for _, cached in users do
		Rules.count(cached.list, batch)
	end
	for id in batch do
		if pending[id] == nil then
			authors[id] = nil
		end
	end
end

function Voxgram.report(player: any, id: number): Reply
	local post = known(id)
	if post == nil then
		return fail(player, "voxgram.err.notFound")
	elseif not context.guard.cooldown(player, "report", REPORT_SECONDS) then
		return fail(player, "voxgram.err.wait", { time = ArgTypes.formatDuration(REPORT_SECONDS) })
	end
	context.commands.notify("voxgram.delete", "voxgram.notify.report", { by = player.Name, name = post.n, id = id })
	context.audit.record("voxgram.report", { player = player, target = post.u, detail = `#{id}` })
	return { ok = true, message = context.text("voxgram.reported", nil, player) }
end

local function registerCommands(commands: any)
	commands.on("phone posts", function(call)
		local target = call.args.target
		local list = readUser(target.userId)
		if list == nil then
			call.fail("voxgram.err.read")
			return
		elseif #list == 0 then
			call.reply("voxgram.posts.none", { name = target.name })
			return
		end
		call.reply("voxgram.posts.title", { name = target.name, count = #list })
		for index, post in list do
			if index > STAFF_LINES then
				break
			end
			local key, n = Rules.ago(now() - post.t)
			call.reply("voxgram.posts.line", {
				id = post.id,
				when = context.text(key, { n = n }, call.player),
				likes = post.l,
				caption = post.c or "-",
			})
		end
	end)

	commands.on("phone deletepost", function(call)
		readFeed()
		local post = known(call.args.id)
		if post == nil then
			call.fail("voxgram.err.unknown")
			return
		end
		if post.u ~= call.player.UserId and not context.perms.outranksAsync(call.player, post.u) then
			call.fail("voxgram.err.rank", { name = post.n })
			return
		end
		if not erase(post) then
			call.fail("voxgram.err.save")
			return
		end
		call.ok("voxgram.deleted", { id = post.id, name = post.n })
		local author = context.getModule("Contacts").here(post.u)
		if author and author ~= call.player then
			context.phone.notify(author, "voxgram.notice.deleted")
		end
	end)

	local function ban(call: any, seconds: number)
		local target = call.args.target
		if not context.perms.outranksAsync(call.player, target.player or target.userId) then
			call.fail("voxgram.err.rank", { name = target.name })
			return
		end
		local untilTime = if seconds > 0 then now() + seconds else 0
		if not context.data.sendAsync("global", target.userId, { ban = untilTime }) then
			call.fail("voxgram.err.save")
			return
		end
		if seconds > 0 then
			call.ok("voxgram.banned", { name = target.name, time = ArgTypes.formatDuration(seconds) })
		else
			call.ok("voxgram.unbanned", { name = target.name })
		end
	end
	commands.on("phone ban", function(call)
		ban(call, call.args.duration)
	end)
	commands.on("phone unban", function(call)
		ban(call, 0)
	end)
end

function Voxgram.forget(player: any)
	share[player], where[player] = nil, nil
end

function Voxgram.init(ctx: Types.Context)
	context = ctx
	store = Voxgram.services.store or Store.new()
	feed, users, share, pending, sending, authors, publishing, where = nil, {}, {}, {}, {}, {}, {}, {}
	registerCommands(ctx.commands)
	ctx.data.onMessage(function(player: any, section: any, body: any): any
		section.bannedUntil = body.ban
		if body.ban > now() then
			ctx.phone.notify(player, "voxgram.notice.banned", { time = ArgTypes.formatDuration(body.ban - now()) })
		end
		return nil
	end)
	ctx.net:handle("Status", Voxgram.status)
	ctx.net:handle("Where", Voxgram.where)
	ctx.net:handle("Feed", Voxgram.feed)
	ctx.net:handle("Posts", Voxgram.posts)
	ctx.net:handle("Publish", Voxgram.publish)
	ctx.net:handle("Delete", Voxgram.delete)
	ctx.net:handle("Report", Voxgram.report)
	ctx.net:on("Like", Voxgram.like)
end

function Voxgram.start(_ctx: Types.Context)
	Players.PlayerRemoving:Connect(Voxgram.forget)
	task.spawn(function()
		while true do
			task.wait(FLUSH_SECONDS)
			Voxgram.flushAsync()
		end
	end)
	game:BindToClose(Voxgram.flushAsync)
end

return Voxgram
