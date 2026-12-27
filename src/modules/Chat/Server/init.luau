--!strict
-- Runtime do Chat no servidor: cria os canais, decide quem recebe cada mensagem (distância,
-- facção, staff, ignorados, modo lento) e cuida das etiquetas, do apelido e dos comandos.
--
-- Quem envia é sempre o cliente, pelo TextChannel do Roblox: ele filtra o texto e respeita as
-- restrições de idade e de responsáveis. O mute continua no Punish (ctx.chat.canDeliver).
--
-- API para outros módulos (ctx.getModule("Chat")):
--   setJob(player, id ou nil)           etiqueta da profissão (ids em Shared/Jobs.luau)
--   setTag(player, texto ou nil)        tag especial, já filtrada
--   filter(texto, autor)                o texto filtrado, ou nil se o filtro falhou
--   setFaction(player, id ou nil)       quem está na mesma facção se ouve no /f
--
-- Atributos no Player, lidos pelo cliente: ChatStaff (cargo), ChatVip, ChatJob, ChatTag e
-- ChatNick (apelido já filtrado).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local TextService = game:GetService("TextService")

local Jobs = require(ReplicatedStorage.Shared.Jobs)
local Rules = require(ReplicatedStorage.Modules.Chat.Rules)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Chat = {}

-- Um apelido por minuto para cada staff: texto que outros leem não pode virar conversa
-- (regra do Roblox).
Chat.NICK_SECONDS = 60
Chat.MAX_IGNORED = 100
-- Cargos que ganham etiqueta (src/server/Permissions/Groups.luau).
Chat.STAFF = { ajudante = true, moderador = true, coordenador = true, administrador = true, dono = true }
Chat.VIP = "vip"

-- O que depende do Roblox, trocado nos testes.
Chat.services = {
	now = os.clock,
	players = function(): { any }
		return Players:GetPlayers()
	end,
	positionOf = function(player: any): Vector3?
		local character = player.Character
		return if character and character.PrimaryPart then character:GetPivot().Position else nil
	end,
	setAttribute = function(player: any, name: string, value: any)
		player:SetAttribute(name, value)
	end,
	-- O nome em cima da cabeça.
	setDisplayName = function(player: any, name: string)
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.DisplayName = name
		end
	end,
	-- Texto que os outros leem fora do chat. author: quem está no servidor. nil = o filtro falhou.
	filter = function(text: string, author: number): string?
		local ok, result = pcall(function()
			return TextService:FilterStringAsync(text, author):GetNonChatStringForBroadcastAsync()
		end)
		return if ok then result else nil
	end,
	-- Põe ou tira o jogador de um canal. Pode esperar pelo Roblox.
	joinAsync = function(channel: string, player: any, on: boolean)
		local channels = TextChatService:WaitForChild("TextChannels", 30)
		local target = channels and channels:FindFirstChild(channel)
		if target == nil or not target:IsA("TextChannel") then
			return
		end
		if not on then
			for _, source in target:GetChildren() do
				if source:IsA("TextSource") and source.UserId == player.UserId then
					source:Destroy()
				end
			end
			return
		end
		local ok, problem = pcall(target.AddUserAsync, target, player.UserId)
		if not ok and player.Parent then
			error(problem, 0)
		end
	end,
}

local context: Types.Context
local slowSeconds = 0
local spokeAt: { [number]: number } = {} -- última mensagem aceita de cada um
local factions: { [number]: string } = {}
-- O veredito do modo lento por mensagem: o mesmo para todos que recebem.
local judged: { [string]: boolean } = {}
local judgedCount = 0

local function playerOf(userId: number): any?
	for _, player in Chat.services.players() do
		if player.UserId == userId then
			return player
		end
	end
	return nil
end

local function line(player: any, kind: string, key: string, args: { [string]: any }?)
	context.net:fire("Line", player, context.text(key, args, player), kind)
end

-- Entrega ------------------------------------------------------------------------------

-- Regras que valem para a mensagem inteira. Roda uma vez por mensagem e avisa quem mandou.
local function accepts(sender: any, message: any): boolean
	local text = message.Text
	if text == "" then
		return false -- Enter com a caixa vazia
	end
	if type(text) == "string" and string.sub(text, 1, 1) == "/" then
		-- Um comando errado não vira conversa.
		line(sender, "error", "core.cmd.err.unknown", { command = string.match(text, "^/(%S*)") or "" })
		return false
	end
	local now = Chat.services.now()
	local left = Rules.slowLeft(spokeAt[sender.UserId], now, slowSeconds)
	if left > 0 and not context.perms.has(sender, "chat.bypass") then
		line(sender, "warn", "chat.slow.wait", { seconds = left })
		return false
	end
	spokeAt[sender.UserId] = now
	return true
end

local function accepted(sender: any, message: any): boolean
	local id = message.MessageId
	if type(id) ~= "string" or id == "" then
		return accepts(sender, message)
	end
	if judged[id] == nil then
		if judgedCount >= 200 then
			judged = {}
			judgedCount = 0
		end
		judged[id] = accepts(sender, message)
		judgedCount += 1
	end
	return judged[id]
end

-- Este jogador ignora o outro (/ignore)?
function Chat.ignores(userId: number, otherId: number): boolean
	local player = playerOf(userId)
	local section = player and context.data.global(player)
	return section ~= nil and section.ignored[tostring(otherId)] ~= nil
end

-- false = quem recebe não vê a mensagem.
function Chat.delivers(senderId: number, recipientId: number, message: any): boolean
	local channel = message.TextChannel and message.TextChannel.Name or ""
	if Rules.isPrivate(channel) then
		return false
	end
	local kind = Rules.kindOfChannel(channel)
	local sender = playerOf(senderId)
	if kind == nil or sender == nil then
		-- As conversas do celular são do módulo Messages. Quem está no /ignore não fala por lá também.
		return not (Rules.isPhone(channel) and Chat.ignores(recipientId, senderId))
	end
	if not accepted(sender, message) then
		return false
	end
	if senderId == recipientId then
		return true
	end
	local recipient = playerOf(recipientId)
	if recipient == nil then
		return false
	end
	if kind.name == "staff" then
		return context.perms.has(sender, "chat.staff") and context.perms.has(recipient, "chat.staff")
	end
	if Chat.ignores(recipientId, senderId) then
		return false
	end
	if kind.name == "faction" then
		return factions[senderId] ~= nil and factions[senderId] == factions[recipientId]
	end
	if context.place ~= "city" or kind.distance == nil then
		return true
	end
	return Rules.hears(
		Chat.services.positionOf(sender),
		Chat.services.positionOf(recipient),
		context.config[kind.distance]
	)
end

-- Etiquetas e apelido ------------------------------------------------------------------

function Chat.setJob(player: any, id: string?)
	assert(id == nil or Jobs.Colors[id], `profissão desconhecida: {id}`)
	Chat.services.setAttribute(player, "ChatJob", id)
end

function Chat.setTag(player: any, text: string?)
	Chat.services.setAttribute(player, "ChatTag", text)
end

function Chat.filter(text: string, author: number): string?
	return Chat.services.filter(text, author)
end

function Chat.setFaction(player: any, faction: string?)
	factions[player.UserId] = faction
end

-- Cargo e VIP conforme os grupos do jogador, e o canal da staff para quem pode.
function Chat.refresh(player: any)
	local rank: string? = nil
	local vip = false
	for _, group in context.perms.groupsOf(player) do -- do maior para o menor
		if Chat.STAFF[group] and rank == nil then
			rank = group
		end
		vip = vip or group == Chat.VIP
	end
	Chat.services.setAttribute(player, "ChatStaff", rank)
	Chat.services.setAttribute(player, "ChatVip", if vip then true else nil)
	local ok, problem = pcall(Chat.services.joinAsync, "VoxelStaff", player, context.perms.has(player, "chat.staff"))
	if not ok then
		context.log:warn("canal da staff para %s: %s", player.Name, tostring(problem))
	end
end

-- Mostra o apelido salvo, filtrado de novo (o filtro do Roblox muda com o tempo).
local function showNick(player: any, nick: string, author: number)
	local shown: string? = nil
	if nick ~= "" then
		local filtered = Chat.services.filter(nick, author)
		if filtered == nick then
			shown = nick
		end
	end
	Chat.services.setAttribute(player, "ChatNick", shown)
	Chat.services.setDisplayName(player, shown or player.DisplayName)
end

-- Comandos -----------------------------------------------------------------------------

local function ignoreList(call: any, section: any)
	local names = {}
	for _, name in section.ignored do
		table.insert(names, name)
	end
	table.sort(names)
	if #names == 0 then
		call.reply("chat.ignore.none")
	else
		call.reply("chat.ignore.list", { names = table.concat(names, ", ") })
	end
end

local function registerCommands(commands: any)
	-- O texto sai pelo cliente. Aqui só se avisa quando não vai a lugar nenhum.
	for _, name in { "s", "g", "me" } do
		commands.on(name, function(call)
			if context.place ~= "city" then
				call.fail("chat.err.lobby")
			end
		end)
	end
	commands.on("sc", function() end)
	commands.on("f", function(call)
		if context.place ~= "city" then
			call.fail("chat.err.lobby")
		elseif factions[call.player.UserId] == nil then
			call.fail("chat.err.noFaction")
		end
	end)

	commands.on("ignore", function(call)
		local section = context.data.global(call.player)
		if section == nil then
			call.fail("chat.err.loading")
			return
		end
		local target = call.args.target
		if target == nil then
			ignoreList(call, section)
			return
		end
		if target.userId == call.player.UserId then
			call.fail("chat.ignore.self")
			return
		end
		local key = tostring(target.userId)
		if section.ignored[key] then
			section.ignored[key] = nil
			call.ok("chat.ignore.off", { name = target.name })
			return
		end
		local count = 0
		for _ in section.ignored do
			count += 1
		end
		if count >= Chat.MAX_IGNORED then
			call.fail("chat.ignore.full", { max = Chat.MAX_IGNORED })
			return
		end
		section.ignored[key] = target.name
		call.ok("chat.ignore.on", { name = target.name })
	end)

	commands.on("chat clear", function(call)
		for _, player in Chat.services.players() do
			context.net:fire("Clear", player, context.text("chat.cleared", { by = call.player.Name }, player))
		end
	end)

	commands.on("chat slow", function(call)
		slowSeconds = call.args.seconds
		for _, player in Chat.services.players() do
			if slowSeconds == 0 then
				line(player, "ok", "chat.slow.off")
			else
				line(player, "warn", "chat.slow.on", { seconds = slowSeconds })
			end
		end
	end)

	commands.on("nick", function(call)
		local target = call.args.target
		local player = playerOf(target.userId)
		local section = player and context.data.global(player)
		if player == nil or section == nil then
			call.fail("chat.err.notHere", { name = target.name })
			return
		end
		if player ~= call.player and not context.perms.outranksAsync(call.player, player) then
			call.fail("chat.err.rank", { name = target.name })
			return
		end
		if call.args.nick == nil then
			section.nick = ""
			showNick(player, "", call.player.UserId)
			call.ok("chat.nick.off", { name = target.name })
			return
		end
		local nick = Rules.nick(call.args.nick)
		if nick == nil then
			call.fail("chat.nick.invalid", { min = Rules.NICK_MIN, max = Rules.NICK_MAX })
			return
		end
		if not context.guard.cooldown(call.player, "nick", Chat.NICK_SECONDS) then
			call.fail("chat.nick.wait", { seconds = Chat.NICK_SECONDS })
			return
		end
		if Chat.services.filter(nick, call.player.UserId) ~= nick then
			call.fail("chat.nick.filtered")
			return
		end
		section.nick = nick
		Chat.services.setAttribute(player, "ChatNick", nick)
		Chat.services.setDisplayName(player, nick)
		call.ok("chat.nick.on", { name = target.name, nick = nick })
	end)
end

-- Ficha do jogador (painel e /whois): o apelido, para a staff saber quem é quem.
local function profileLines(target: any, viewer: any): { any }?
	local player = playerOf(target.userId)
	local section = player and context.data.global(player)
	if section == nil or section.nick == "" then
		return nil
	end
	return { { label = context.text("chat.profile.nick", nil, viewer), value = section.nick } }
end

function Chat.forget(userId: number)
	spokeAt[userId] = nil
	factions[userId] = nil
end

function Chat.init(ctx: Types.Context)
	context = ctx
	slowSeconds = 0
	spokeAt = {}
	factions = {}
	judged = {}
	judgedCount = 0
	registerCommands(ctx.commands)
	ctx.chat.canDeliver(Chat.delivers)
	ctx.data.onPlayerReady(function(player: any)
		local section = ctx.data.global(player)
		if section and section.nick ~= "" then
			showNick(player, section.nick, player.UserId)
		end
	end)
	ctx.perms.changed:Connect(function(player: any)
		task.spawn(Chat.refresh, player)
	end)
	if ctx.panel then
		ctx.panel.profile(profileLines)
	end
end

function Chat.start(ctx: Types.Context)
	local channels = TextChatService:WaitForChild("TextChannels", 30)
	if channels == nil then
		ctx.log:warn("TextChannels não apareceu: só a fala normal vai funcionar")
		return
	end
	-- A fala particular do Roblox atravessa a cidade, e o /mute dele tem o mesmo nome do nosso.
	-- Os outros (/clear, /console, /e) ficam.
	for _, command in TextChatService:GetDescendants() do
		if
			command:IsA("TextChatCommand")
			and table.find(
				{ "RBXWhisperCommand", "RBXTeamCommand", "RBXMuteCommand", "RBXUnmuteCommand", "RBXHelpCommand" },
				command.Name
			)
		then
			command.Enabled = false
			command.AutocompleteVisible = false
		end
	end
	for _, kind in Rules.KINDS do
		if channels:FindFirstChild(kind.channel) == nil and (ctx.place == "city" or kind.name == "staff") then
			local channel = Instance.new("TextChannel")
			channel.Name = kind.channel
			channel.Parent = channels
		end
	end

	local function join(player: Player)
		Chat.refresh(player)
		if ctx.place ~= "city" then
			return
		end
		player.CharacterAdded:Connect(function()
			local nick = player:GetAttribute("ChatNick")
			if type(nick) == "string" then
				-- O Roblox põe o nome de volta a cada personagem novo.
				task.defer(Chat.services.setDisplayName, player, nick)
			end
		end)
		for _, kind in Rules.KINDS do
			if kind.command and kind.name ~= "staff" then
				local ok, problem = pcall(Chat.services.joinAsync, kind.channel, player, true)
				if not ok then
					ctx.log:warn("canal %s para %s: %s", kind.channel, player.Name, tostring(problem))
				end
			end
		end
	end
	Players.PlayerAdded:Connect(join)
	Players.PlayerRemoving:Connect(function(player: Player)
		Chat.forget(player.UserId)
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(join, player)
	end
end

return Chat
