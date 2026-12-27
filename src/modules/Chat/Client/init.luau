--!strict
-- Runtime do Chat no cliente: manda o texto dos comandos de conversa pelo canal certo, monta
-- "[Staff] [Profissão] [VIP] Nome: mensagem" com as cores e cuida dos balões. A caixa de
-- digitar e a dica dos comandos ficam em InputBar.
--
-- A janela é a do Roblox (canto superior esquerdo): ela já some sem conversa e volta quando a
-- caixa é aberta. Em maio de 2027 o Roblox passa a mostrar os nomes do jeito dele e esconde o
-- texto das mensagens do código: as etiquetas aqui vão deixar de aparecer (veja o README).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Commands = require(ReplicatedStorage.Shared.Core.Commands)
local CommandsClient = require(ReplicatedStorage.Shared.Core.Commands.Client)
local Jobs = require(ReplicatedStorage.Shared.Jobs)
local Marks = require(ReplicatedStorage.Modules.Chat.Marks)
local Rules = require(ReplicatedStorage.Modules.Chat.Rules)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Style = require(ReplicatedStorage.Shared.Style)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local InputBar = require(script.InputBar)

local Chat = {}

local order = "" -- a ordem das etiquetas (tagOrder)

local COLORS = {
	whisper = Style.Colors.chatWhisper,
	shout = Style.Colors.chatShout,
	me = Style.Colors.chatMe,
	faction = Style.Colors.chatFaction,
	staff = Style.Colors.chatStaff,
} :: { [string]: Color3 }

local function colored(text: string, color: Color3): string
	return `<font color="{Style.hex(color)}">{CommandsClient.escape(text)}</font>`
end

-- O nome que os outros veem. A staff também vê o nome de verdade de quem tem apelido.
local function nameOf(player: Player): string
	local nick = player:GetAttribute("ChatNick")
	if type(nick) ~= "string" then
		return player.DisplayName
	end
	return if Players.LocalPlayer:GetAttribute("ChatStaff") then `{nick} ({player.Name})` else nick
end

local function tagsOf(ctx: Types.Context, player: Player): { string }
	local tags = {}
	for _, mark in Marks.of(player, order) do
		table.insert(tags, colored(`[{mark.text or ctx.text(mark.key :: string)}]`, mark.color))
	end
	return tags
end

local function prefixOf(ctx: Types.Context, kind: Rules.Kind, player: Player): string
	local name = nameOf(player)
	local color = COLORS[kind.name]
	if kind.name == "me" then
		return colored(`* {name}`, color)
	end
	local parts = tagsOf(ctx, player)
	if kind.name == "faction" or kind.name == "staff" then
		table.insert(parts, 1, colored(`[{ctx.text("chat.tag." .. kind.name)}]`, color))
	end
	local said = if kind.name == "whisper" or kind.name == "shout"
		then ctx.text(`chat.name.{kind.name}`, { name = name })
		else name
	table.insert(parts, colored(`{said}:`, Style.Colors.text))
	return table.concat(parts, " ")
end

local function kindOf(message: TextChatMessage): (Rules.Kind?, Player?)
	local source = message.TextSource
	local channel = message.TextChannel
	if source == nil or channel == nil then
		return nil, nil
	end
	return Rules.kindOfChannel(channel.Name), Players:GetPlayerByUserId(source.UserId)
end

-- Mensagem do celular: quem mostra é o aparelho. O Roblox não deixa tirar da janela, só encolher a
-- linha até sumir.
local function isPhone(message: TextChatMessage): boolean
	return message.TextChannel ~= nil and Rules.isPhone(message.TextChannel.Name)
end

local function styleWindow(ctx: Types.Context)
	local window = TextChatService:FindFirstChildOfClass("ChatWindowConfiguration")
	if window == nil then
		return
	end
	TextChatService.OnChatWindowAdded = function(message: TextChatMessage): ChatWindowMessageProperties?
		if isPhone(message) then
			local hidden = window:DeriveNewMessageProperties()
			hidden.PrefixText, hidden.Text, hidden.TextSize = " ", " ", 1
			return hidden
		end
		local kind, player = kindOf(message)
		if kind == nil or player == nil then
			return nil
		end
		local properties = window:DeriveNewMessageProperties()
		properties.PrefixText = prefixOf(ctx, kind, player)
		local color = COLORS[kind.name]
		if color then
			properties.TextColor3 = color
		end
		if kind.name == "me" or kind.name == "whisper" then
			properties.Text = `<i>{message.Text}</i>`
		end
		return properties
	end
end

local function styleBubbles(ctx: Types.Context)
	local bubbles = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
	if bubbles == nil then
		return
	end
	-- Quem não recebeu a mensagem nem vê o balão: o alcance de cada fala é decidido no servidor.
	-- Aqui só não pode ser menor que o do grito.
	local function apply()
		bubbles.MaxDistance = ctx.config.shoutDistance + 40 -- a câmera fica atrás do jogador
		bubbles.MinimizeDistance = ctx.config.shoutDistance + 40
		bubbles.BubbleDuration = ctx.config.bubbleSeconds
		bubbles.TextSize = 17
		bubbles.BackgroundColor3 = Style.Colors.text
		bubbles.TextColor3 = Style.Colors.window
	end
	apply()
	ctx.configChanged:Connect(apply)

	TextChatService.OnBubbleAdded = function(message: TextChatMessage): BubbleChatMessageProperties?
		local kind = kindOf(message)
		local phone = isPhone(message)
		if not phone and (kind == nil or kind.name == "say") then
			return nil
		end
		local properties = Instance.new("BubbleChatMessageProperties")
		if phone or kind == nil or not kind.bubble then
			-- Conversa de facção, de staff e do celular não aparece em cima da cabeça. O Roblox não deixa
			-- cancelar o balão, só apagar.
			properties.BackgroundTransparency = 1
			properties.TailVisible = false
			properties.TextSize = 1
			return properties
		end
		if kind.name == "shout" then
			properties.TextSize = 23
			properties.FontFace = Style.FontBold
			properties.BackgroundColor3 = Style.Colors.chatShout
		else
			properties.TextSize = 14
			properties.BackgroundColor3 = Style.Colors.card
			properties.TextColor3 = if kind.name == "me" then Style.Colors.chatMe else Style.Colors.text
		end
		return properties
	end
end

-- "/s oi" no chat vira "oi" no canal do sussurro.
local function forwardCommands(ctx: Types.Context)
	local channels = TextChatService:WaitForChild("TextChannels", 30)
	local folder = TextChatService:WaitForChild("VoxelCommands", 30)
	if channels == nil or folder == nil then
		ctx.log:warn("sem os canais do chat: /s, /g, /me, /f e /sc não vão funcionar")
		return
	end
	local userId = Players.LocalPlayer.UserId
	local function connect(command: Instance)
		local root = command:GetAttribute("Root")
		local kind = if type(root) == "string" then Rules.kindOfCommand(root) else nil
		if kind == nil or not command:IsA("TextChatCommand") then
			return
		end
		command.Triggered:Connect(function(_source: TextSource, raw: string)
			local body = Rules.body(Commands.unescape(raw))
			local channel = channels:FindFirstChild(kind.channel)
			if body == "" or channel == nil or not channel:IsA("TextChannel") then
				return -- o servidor responde o que faltou
			end
			for _, source in channel:GetChildren() do
				if source:IsA("TextSource") and source.UserId == userId then
					channel:SendAsync(body)
					return
				end
			end
		end)
	end
	for _, command in folder:GetChildren() do
		connect(command)
	end
	folder.ChildAdded:Connect(connect)
end

-- Para o módulo Tags: o nome e as etiquetas em cima da cabeça são os mesmos do chat.
Chat.nameOf = nameOf
Chat.orderChanged = Signal.new()

function Chat.marksOf(player: Player): { Marks.Mark }
	return Marks.of(player, order)
end

function Chat.init(ctx: Types.Context)
	order = ctx.config.tagOrder
	ctx.configChanged:Connect(function()
		if order ~= ctx.config.tagOrder then
			order = ctx.config.tagOrder
			Chat.orderChanged:Fire()
		end
	end)
	ctx.net:on("Line", function(text: string, kind: string)
		ctx.commands.line(text, kind)
	end)
	ctx.net:on("Clear", function(text: string)
		local channels = TextChatService:FindFirstChild("TextChannels")
		local general = channels and channels:FindFirstChild("RBXGeneral")
		if general and general:IsA("TextChannel") then
			-- O /clear do Roblox é o único jeito de esvaziar a janela. O envio de um comando não
			-- volta nunca, por isso fica numa thread à parte.
			task.spawn(general.SendAsync, general, "/clear")
		end
		task.delay(0.3, ctx.commands.line, text, "info")
	end)
end

-- Profissão e cargo, no Perfil do celular.
local function profileRows(ctx: Types.Context)
	local me = Players.LocalPlayer
	ctx.phone.section({
		app = "perfil",
		group = "dados",
		order = 20,
		draw = function(page: any, card: any)
			local job = page.row(card, ctx.text("chat.phone.job"), "")
			local rank = page.row(card, ctx.text("chat.phone.rank"), "")
			local function update()
				local mine: { [string]: string } = {}
				for _, mark in Marks.of(me, "job staff") do
					mine[mark.kind] = mark.text or ctx.text(mark.key :: string)
				end
				job(mine.job or ctx.text(`core.job.{Jobs.NONE}`))
				rank(mine.staff or ctx.text("chat.phone.none"))
			end
			update()
			page.connect(me:GetAttributeChangedSignal("ChatJob"), update)
			page.connect(me:GetAttributeChangedSignal("ChatStaff"), update)
		end,
	})
end

function Chat.start(ctx: Types.Context)
	profileRows(ctx)
	styleWindow(ctx)
	styleBubbles(ctx)
	task.spawn(forwardCommands, ctx)
	InputBar.start(ctx)
end

return Chat
