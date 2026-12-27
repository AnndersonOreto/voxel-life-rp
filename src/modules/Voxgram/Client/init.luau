--!strict
-- Runtime do Voxgram no cliente: o app de fotos. A câmera fica em Camera, o envio ao Roblox em
-- Upload e o desenho de cada foto em Photo.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Camera = require(script.Camera)
local CommandsClient = require(ReplicatedStorage.Shared.Core.Commands.Client)
local Icons = require(ReplicatedStorage.Shared.Icons)
local Phone = require(ReplicatedStorage.Shared.Core.Phone)
local Photo = require(script.Photo)
local Rules = require(ReplicatedStorage.Modules.Voxgram.Rules)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Core.Types)
local Upload = require(script.Upload)

local Voxgram = {}

local C = Style.Phone
local WHITE = Color3.new(1, 1, 1)
local APP = "voxgram"
local BATCH = 8 -- publicações por vez no app
local FRESH_SECONDS = 30 -- antes disso, voltar ao app não pergunta de novo ao servidor
local CELL, GAP = 89, 2 -- as fotos em três colunas

type Draft = {
	photo: boolean, -- falso: só texto
	share: boolean, -- pode mandar imagem? Se não, a foto vira a cena
	capture: any, -- nil: sem imagem, vai a cena
	view: Rules.View?,
	period: string,
	place: string?,
	caption: string,
	showPlace: boolean,
	asset: number?, -- já enviada: tentar de novo não manda outra vez
	problem: string?,
}

local context: Types.Context
local me = Players.LocalPlayer
local step: string? = nil -- nil: o feed; "pessoa", "foto" (uma publicação) ou "nova"
local back: string? = nil -- para onde a foto aberta volta
local feed: { Rules.Shown }? = nil
local feedAt = -math.huge
local person: { userId: number, name: string }? = nil
local theirs: { Rules.Shown }? = nil
local opened: Rules.Shown? = nil
local visible = BATCH
local clockGap = 0 -- a hora do servidor menos a daqui
local problem: string? = nil
local loading = false
local draft: Draft? = nil
local sending = false
local shooting = false

local function redraw()
	context.phone.refresh(APP)
end

local function go(to: string?)
	step = to
	redraw()
end

local function invoke(name: string, ...: any): any
	local sent = { ... }
	local ok, reply = pcall(function()
		return context.net:invoke(name, unpack(sent))
	end)
	return if ok then reply else nil
end

local function notify(text: string)
	context.phone.notify(text, APP)
end

-- Lê o feed, ou as fotos de alguém.
local function load(userId: number?)
	if loading then
		return
	end
	loading = true
	task.spawn(function()
		local reply = if userId then invoke("Posts", userId) else invoke("Feed")
		loading = false
		if type(reply) == "table" and reply.posts then
			problem = nil
			clockGap = reply.now - os.time()
			if userId == nil then
				feed, feedAt = reply.posts, os.clock()
			elseif person and person.userId == userId then
				theirs = reply.posts
			end
		else
			problem = if type(reply) == "table" then reply.message else context.text("voxgram.err.read")
		end
		redraw()
	end)
end

local function ago(at: number): string
	local key, n = Rules.ago(math.max(0, os.time() + clockGap - at))
	return context.text(key, { n = n })
end

local function visit(userId: number, name: string)
	person, theirs = { userId = userId, name = name }, nil
	go("pessoa")
	load(userId)
end

-- A curtida muda na hora em todas as cópias que estão na tela.
local function like(post: Rules.Shown): boolean
	local on = not post.liked
	for _, list in { feed or {}, theirs or {}, if opened then { opened } else {} } do
		for _, other in list do
			if other.id == post.id and other.liked ~= on then
				other.liked = on
				other.likes = math.max(0, other.likes + (if on then 1 else -1))
			end
		end
	end
	if post.liked ~= on then
		post.liked = on
		post.likes = math.max(0, post.likes + (if on then 1 else -1))
	end
	context.net:fire("Like", post.id, on)
	return on
end

local function remove(post: Rules.Shown)
	task.spawn(function()
		local reply = invoke("Delete", post.id)
		if type(reply) ~= "table" or not reply.ok then
			notify(if type(reply) == "table" then reply.message else context.text("voxgram.err.save"))
			return
		end
		for _, list in { feed or {}, theirs or {} } do
			for index = #list, 1, -1 do
				if list[index].id == post.id then
					table.remove(list, index)
				end
			end
		end
		if step == "foto" then
			step = back
		end
		redraw()
	end)
end

local function more(page: any, post: Rules.Shown)
	local items: { any } = {}
	if post.userId == me.UserId then
		table.insert(items, {
			text = context.text("voxgram.delete"),
			color = C.bad,
			run = function()
				remove(post)
			end,
		})
	else
		table.insert(items, {
			text = context.text("voxgram.person"),
			run = function()
				visit(post.userId, post.name)
			end,
		})
		table.insert(items, {
			text = context.text("voxgram.report"),
			color = C.bad,
			run = function()
				task.spawn(function()
					local reply = invoke("Report", post.id)
					notify(if type(reply) == "table" then reply.message else context.text("voxgram.err.save"))
				end)
			end,
		})
	end
	page.sheet(items, context.text("contacts.close"))
end

-- Uma publicação de ponta a ponta da tela.
local function drawPost(page: any, post: Rules.Shown)
	local kit = page.kit
	local written = Rules.onlyText(post)
	local frame: Frame = page.wide(if written then 46 else 46 + Rules.HEIGHT + 34)
	frame.Name = `Foto{post.id}`
	local head = kit.box({ Size = UDim2.new(1, 0, 0, 46) }, frame)
	kit.face(head, post.userId, 30).Position = UDim2.new(0, 12, 0.5, 0)
	kit.text(head, post.name, 13, {
		Position = UDim2.fromOffset(51, 6),
		Size = UDim2.new(1, -95, 0, 17),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	kit.text(head, if post.place then `{post.place} · {ago(post.at)}` else ago(post.at), 11, {
		FontFace = Style.Font,
		Position = UDim2.fromOffset(51, 23),
		Size = UDim2.new(1, -95, 0, 15),
		TextColor3 = C.muted,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local who = kit.hit(head, function()
		visit(post.userId, post.name)
	end)
	who.Name, who.Size = "Autor", UDim2.new(1, -50, 1, 0)
	local dots = kit.box({ Position = UDim2.new(1, -30, 0.5, -8), Size = UDim2.fromOffset(16, 16) }, head)
	Icons.draw(dots, "pontos", C.muted, WHITE)
	local menu = kit.hit(head, function()
		more(page, post)
	end)
	menu.Name, menu.Position, menu.Size = "Mais", UDim2.new(1, -46, 0, 0), UDim2.new(0, 46, 1, 0)

	local foot: Frame
	if written then
		page.note(page.list, post.caption or "", { color = C.ink, size = 15, wide = true })
		foot = page.wide(34)
	else
		Photo.draw(kit, frame, Rules.WIDTH, Rules.HEIGHT, post).Position = UDim2.fromOffset(0, 46)
		foot = kit.box({ Position = UDim2.fromOffset(0, 46 + Rules.HEIGHT), Size = UDim2.new(1, 0, 0, 34) }, frame)
	end
	local heart = kit.box({ Position = UDim2.fromOffset(13, 9), Size = UDim2.fromOffset(20, 20) }, foot)
	local count = kit.text(foot, "", 13, { Position = UDim2.fromOffset(41, 10), Size = UDim2.fromOffset(120, 18) })
	local function show()
		heart:ClearAllChildren()
		Icons.draw(heart, if post.liked then "vida" else "curtir", if post.liked then C.like else C.ink, WHITE)
		count.Text = tostring(post.likes)
	end
	show()
	local button = kit.hit(foot, function()
		like(post)
		show()
	end)
	button.Name, button.Size = "Curtir", UDim2.new(0, 90, 1, 0)

	if post.caption and not written then
		local text = `<b>{CommandsClient.escape(post.name)}</b> {CommandsClient.escape(post.caption)}`
		page.note(page.list, text, { color = C.ink, rich = true, size = 12.5, wide = true })
	end
end

local function periodNow(): string
	local hour = if Phone.clock then Phone.clock() else Lighting.ClockTime
	if hour >= 7 and hour < 17 then
		return "dia"
	end
	return if (hour >= 5.5 and hour < 7) or (hour >= 17 and hour < 19) then "tarde" else "noite"
end

-- A câmera precisa da tela toda: o celular vai para o bolso e volta com a foto.
local function shoot(own: Draft)
	shooting = true
	context.hud.cover(Camera.close)
	Camera.open(function(capture: any, view: Rules.View?)
		context.hud.cover(nil)
		shooting = false
		if draft ~= own then
			return
		end
		if capture then
			own.photo, own.asset, own.problem = true, nil, nil
			own.capture = if own.share then capture else nil
			own.view = if own.share then view else nil
			own.period = periodNow()
			local place = invoke("Where")
			own.place = if type(place) == "string" then place else nil
		end
		context.phone.open(APP)
		go("nova")
	end)
end

local function compose()
	if sending then
		notify(context.text("voxgram.sending"))
		return
	elseif draft then
		go("nova")
		return
	end
	task.spawn(function()
		local status = invoke("Status")
		if type(status) ~= "table" or not status.ok then
			notify(if type(status) == "table" then status.message else context.text("voxgram.err.read"))
			return
		end
		local place = invoke("Where")
		draft = {
			photo = false,
			share = status.share == true,
			period = periodNow(),
			place = if type(place) == "string" then place else nil,
			caption = "",
			showPlace = true,
		}
		go("nova")
	end)
end

local function publish()
	local own = draft
	if own == nil or sending then
		return
	elseif not own.photo and string.match(own.caption, "%S") == nil then
		notify(context.text("voxgram.err.empty"))
		return
	end
	sending, own.problem = true, nil
	redraw()
	task.spawn(function()
		if own.capture and own.asset == nil then
			local asset, why = Upload.sendAsync(own.capture)
			if asset == nil then
				sending = false
				own.problem = context.text(why or "voxgram.upload.other")
				notify(own.problem)
				redraw()
				return
			end
			own.asset = asset
		end
		local reply = invoke("Publish", {
			asset = own.asset,
			view = if own.asset then own.view else nil,
			caption = own.caption,
			showPlace = own.showPlace,
			period = if own.photo then own.period else nil,
		})
		sending = false
		if type(reply) == "table" and reply.ok then
			draft, feedAt = nil, -math.huge
			notify(context.text("voxgram.published"))
			if step == "nova" then
				step = nil
			end
			load(nil)
		else
			own.problem = if type(reply) == "table" then reply.message else context.text("voxgram.err.save")
			notify(own.problem)
		end
		redraw()
	end)
end

-- Telas ---------------------------------------------------------------------------------

local function drawFeed(page: any)
	page.title(context.text("voxgram.app"), {
		{ icon = "mais", colors = C.voxgram, run = compose },
		{
			face = me.UserId,
			run = function()
				visit(me.UserId, me.DisplayName)
			end,
		},
	})
	if os.clock() - feedAt > FRESH_SECONDS and problem == nil then
		load(nil)
	end
	problem = nil
	local list = feed
	if list == nil or #list == 0 then
		local key = if list == nil then "voxgram.loading" else "voxgram.none"
		page.note(page.list, context.text(key), { size = 13, wide = true })
		if list then
			page.button(context.text("voxgram.new"), C.voxgram, compose)
		end
		return
	end
	for index, post in list do
		if index > visible then
			page.link(page.block(), context.text("voxgram.more"), C.voxgram[1], function()
				visible += BATCH
				redraw()
			end)
			break
		end
		drawPost(page, post)
	end
end

local function drawPerson(page: any, who: { userId: number, name: string })
	local kit = page.kit
	page.back(context.text("voxgram.app"), C.voxgram[1], function()
		go(nil)
	end)
	local top = page.wide(150)
	local photo = kit.face(top, who.userId, 84)
	photo.AnchorPoint, photo.Position = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0)
	local function center(text: string, size: number, x: number, y: number, props: any): TextLabel
		local label = kit.text(top, text, size, props)
		label.AnchorPoint = Vector2.new(0.5, 0)
		label.Position, label.Size = UDim2.new(0.5, x, 0, y), UDim2.fromOffset(if x == 0 then 230 else 100, size + 6)
		label.TextXAlignment = Enum.TextXAlignment.Center
		label.TextTruncate = Enum.TextTruncate.AtEnd
		return label
	end
	center(who.name, 20, 0, 88, { FontFace = Style.FontBlack })
	local list = theirs or {}
	local likes = 0
	for _, post in list do
		likes += post.likes
	end
	local soft = { FontFace = Style.Font, TextColor3 = C.muted }
	center(tostring(#list), 15, -42, 115, {})
	center(context.text("voxgram.photos"), 11, -42, 133, soft)
	center(tostring(likes), 15, 42, 115, {})
	center(context.text("voxgram.likes"), 11, 42, 133, soft)
	if theirs == nil then
		page.note(page.list, context.text("voxgram.loading"), { size = 13, center = true, wide = true })
		return
	elseif #list == 0 then
		page.note(page.list, context.text("voxgram.person.none"), { size = 13, center = true, wide = true })
		return
	end
	local grid = page.wide(math.ceil(#list / 3) * (CELL + GAP))
	for index, post in list do
		local column, line = (index - 1) % 3, (index - 1) // 3
		local frame = Photo.draw(kit, grid, CELL + (if column == 1 then 1 else 0), CELL, post)
		frame.Position = UDim2.fromOffset(column * (CELL + GAP) + (if column == 2 then 1 else 0), line * (CELL + GAP))
		kit.hit(frame, function()
			opened, back = post, "pessoa"
			go("foto")
		end).Name = `Foto{post.id}`
	end
end

local function drawNew(page: any, own: Draft)
	local kit = page.kit
	page.paint(C.page)
	page.back(context.text("voxgram.app"), C.voxgram[1], function()
		if not sending then
			draft = nil
		end
		go(nil)
	end)
	page.title(context.text("voxgram.new.title"))
	if own.photo then
		local width = Rules.WIDTH - 32
		local height = math.round(width * Rules.HEIGHT / Rules.WIDTH)
		local holder: CanvasGroup = kit.make("CanvasGroup", { -- arredonda a foto também
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(width, height),
		}, page.block())
		Style.corner(holder, UDim.new(0, 18))
		Photo.draw(kit, holder, width, height, {
			userId = me.UserId,
			period = own.period,
			view = own.view,
			capture = own.capture,
		})
	end

	local card = page.card()
	local slot = page.slot(card, 72)
	local left = kit.text(slot, "", 11, {
		AnchorPoint = Vector2.new(0, 1),
		FontFace = Style.Font,
		Position = UDim2.new(0, 0, 1, -6),
		Size = UDim2.new(1, 0, 0, 14),
		TextColor3 = C.muted,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	local field: TextBox = kit.make("TextBox", {
		AutoLocalize = false,
		BackgroundTransparency = 1,
		ClearTextOnFocus = false,
		FontFace = Style.Font,
		Name = "Legenda",
		PlaceholderColor3 = C.muted,
		PlaceholderText = context.text(if own.photo then "voxgram.caption" else "voxgram.write"),
		Position = UDim2.fromOffset(0, 8),
		Size = UDim2.new(1, 0, 1, -28),
		Text = own.caption,
		TextColor3 = C.ink,
		TextSize = 13,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
	}, slot)
	local function typed()
		local text = string.gsub(field.Text, "[\r\n]", " ")
		local length = utf8.len(text) or 0
		if length > Rules.CAPTION then
			text = string.sub(text, 1, (utf8.offset(text, Rules.CAPTION + 1) or #text + 1) - 1)
		end
		if text ~= field.Text then
			field.Text = text
			return
		end
		own.caption = text
		left.Text = `{length}/{Rules.CAPTION}`
	end
	field:GetPropertyChangedSignal("Text"):Connect(typed)
	typed()

	if not sending then
		local options = page.card()
		page.link(options, context.text(if own.photo then "voxgram.again" else "voxgram.add"), C.voxgram[1], function()
			shoot(own)
		end)
		if own.photo then
			page.link(options, context.text("voxgram.remove"), C.muted, function()
				own.photo, own.capture, own.view, own.asset, own.problem = false, nil, nil, nil, nil
				redraw()
			end)
		end
	end
	if own.place then
		page.switch(page.card(), {
			name = context.text("voxgram.showPlace"),
			note = own.place,
			value = own.showPlace,
			changed = function(on: boolean)
				own.showPlace = on
			end,
		})
	end
	local set = page.button(context.text(if sending then "voxgram.sending" else "voxgram.publish"), C.voxgram, publish)
	if sending then
		set(context.text("voxgram.sending"), false)
	end
	if own.problem then
		page.note(page.list, own.problem, { center = true, color = C.bad, wide = true })
		if own.capture then
			page.link(page.card(), context.text("voxgram.useScene"), C.voxgram[1], function()
				own.capture, own.view, own.asset, own.problem = nil, nil, nil, nil
				redraw()
			end)
		end
	elseif own.photo then
		local key = if own.capture then "voxgram.review" else "voxgram.scene"
		page.note(page.list, context.text(key), { center = true, size = 11, wide = true })
	end
end

local function draw(page: any)
	if page.entered then
		step, visible = if draft then "nova" else nil, BATCH
	end
	page.at(step)
	page.paint(WHITE)
	if step == "nova" and draft then
		drawNew(page, draft)
	elseif step == "pessoa" and person then
		drawPerson(page, person)
	elseif step == "foto" and opened then
		page.back(
			if back == "pessoa" and person then person.name else context.text("voxgram.app"),
			C.voxgram[1],
			function()
				go(back)
			end
		)
		drawPost(page, opened)
	else
		step = nil
		drawFeed(page)
	end
end

function Voxgram.init(ctx: Types.Context)
	context = ctx
end

function Voxgram.start(ctx: Types.Context)
	ctx.phone.app({
		id = APP,
		name = "voxgram.app",
		icon = "camera",
		colors = C.voxgram,
		order = 6,
		draw = draw,
	})
	-- Guardou o celular: o que estava escrito não fica para depois. A câmera também o guarda, e uma
	-- publicação que está indo pode falhar e precisar do rascunho.
	ctx.phone.toggled:Connect(function(open: boolean)
		if not open and not shooting and not sending then
			draft = nil
		end
	end)
end

return Voxgram
