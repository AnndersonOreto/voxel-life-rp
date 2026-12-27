--!strict
-- Runtime do Voxgram no servidor: confere as publicações, soma as curtidas e atende a staff. As
-- publicações ficam só na memória e somem quando o servidor fecha.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArgTypes = require(ReplicatedStorage.Shared.Core.Commands.ArgTypes)
local Places = require(script.Places)
local Rules = require(ReplicatedStorage.Modules.Voxgram.Rules)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Voxgram = {}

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
}

local context: Types.Context
local posts: { Rules.Post } = {} -- da mais nova à mais velha
local lastId = 0
local share: { [any]: boolean } = {}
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

local function ofUser(userId: number): { Rules.Post }
	local list = {}
	for _, post in posts do
		if post.userId == userId then
			table.insert(list, post)
		end
	end
	return list
end

-- As publicações como este jogador as vê, no máximo as do tamanho do feed.
local function shown(player: any, list: { Rules.Post }): { Rules.Shown }
	local contacts = context.getModule("Contacts")
	local photos = mayShare(player)
	local result = {}
	for _, post in list do
		if post.userId ~= player.UserId and contacts.blocked(player, post.userId) then
			continue
		end
		if #result >= context.config.feedSize then
			break
		end
		local photo = photos or post.userId == player.UserId
		table.insert(result, {
			id = post.id,
			userId = post.userId,
			name = post.name,
			at = post.at,
			likes = post.likes,
			liked = post.fans[player.UserId] == true,
			caption = post.caption,
			place = post.place,
			period = post.period,
			asset = if photo then post.asset else nil,
			view = if photo then post.view else nil,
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
	return { posts = shown(player, posts), now = now() }
end

function Voxgram.posts(player: any, userId: number): Reply
	return { posts = shown(player, ofUser(userId)), now = now() }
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
	lastId += 1
	Rules.add(posts, {
		id = lastId,
		userId = player.UserId,
		name = player.DisplayName,
		at = now(),
		likes = 0,
		fans = {},
		caption = if caption ~= "" then caption else nil,
		place = if sent.showPlace == true then where[player] else nil,
		period = if asset then period or Rules.PERIODS[1] else period, -- com foto, sempre tem a cena
		asset = asset,
		view = view,
	}, context.config.keepPosts)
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

local function erase(id: number)
	local _, index = Rules.find(posts, id)
	if index then
		table.remove(posts, index)
	end
end

function Voxgram.delete(player: any, id: number): Reply
	local post = Rules.find(posts, id)
	if post and post.userId ~= player.UserId then
		return fail(player, "voxgram.err.owner")
	end
	erase(id)
	return { ok = true }
end

function Voxgram.like(player: any, id: number, on: boolean)
	local post = Rules.find(posts, id)
	if post then
		Rules.like(post, player.UserId, on)
	end
end

function Voxgram.report(player: any, id: number): Reply
	local post = Rules.find(posts, id)
	if post == nil then
		return fail(player, "voxgram.err.notFound")
	elseif not context.guard.cooldown(player, "report", REPORT_SECONDS) then
		return fail(player, "voxgram.err.wait", { time = ArgTypes.formatDuration(REPORT_SECONDS) })
	end
	context.commands.notify("voxgram.delete", "voxgram.notify.report", { by = player.Name, name = post.name, id = id })
	context.audit.record("voxgram.report", { player = player, target = post.userId, detail = `#{id}` })
	return { ok = true, message = context.text("voxgram.reported", nil, player) }
end

local function registerCommands(commands: any)
	commands.on("phone posts", function(call)
		local target = call.args.target
		local list = ofUser(target.userId)
		if #list == 0 then
			call.reply("voxgram.posts.none", { name = target.name })
			return
		end
		call.reply("voxgram.posts.title", { name = target.name, count = #list })
		for index, post in list do
			if index > STAFF_LINES then
				break
			end
			local key, n = Rules.ago(now() - post.at)
			call.reply("voxgram.posts.line", {
				id = post.id,
				when = context.text(key, { n = n }, call.player),
				likes = post.likes,
				caption = post.caption or "-",
			})
		end
	end)

	commands.on("phone deletepost", function(call)
		local post = Rules.find(posts, call.args.id)
		if post == nil then
			call.fail("voxgram.err.unknown")
			return
		end
		if post.userId ~= call.player.UserId and not context.perms.outranksAsync(call.player, post.userId) then
			call.fail("voxgram.err.rank", { name = post.name })
			return
		end
		erase(post.id)
		call.ok("voxgram.deleted", { id = post.id, name = post.name })
		local author = context.getModule("Contacts").here(post.userId)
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
	posts, lastId, share, publishing, where = {}, 0, {}, {}, {}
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
end

return Voxgram
