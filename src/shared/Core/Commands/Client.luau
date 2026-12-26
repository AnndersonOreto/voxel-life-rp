--!strict
-- Cliente dos comandos: mostra as respostas no chat e deixa nas sugestões do chat só os
-- comandos que o jogador pode usar.

local TextChatService = game:GetService("TextChatService")

local Net = require(script.Parent.Parent.Net)
local Style = require(script.Parent.Parent.Parent.Style)
local Types = require(script.Parent.Parent.Types)

local Client = {}

-- Os mesmos nomes do servidor (src/server/Commands).
Client.NET = "Commands"
Client.FOLDER = "VoxelCommands"
Client.REMOTES = {
	Reply = { kind = "event", from = "server", args = { "string", "string" } },
	UsableChanged = { kind = "event", from = "server" },
	Run = { kind = "function", args = { "string" } },
	Suggest = { kind = "function", args = { "string" } },
	GetUsable = { kind = "function", args = {} },
} :: { [string]: Types.RemoteSpec }

local COLORS = {
	info = Style.hex(Style.Colors.info),
	ok = Style.hex(Style.Colors.ok),
	error = Style.hex(Style.Colors.error),
	warn = Style.hex(Style.Colors.warn),
}

-- Escapa o texto para o rich text do chat.
function Client.escape(text: string): string
	local escaped = string.gsub(text, "&", "&amp;")
	escaped = string.gsub(escaped, "<", "&lt;")
	escaped = string.gsub(escaped, ">", "&gt;")
	return escaped
end

local endpoint: any = nil

-- Uma linha do sistema no chat, na cor do tipo ("info", "ok", "error" ou "warn").
local function line(text: string, kind: string)
	local channels = TextChatService:FindFirstChild("TextChannels")
	local channel = channels and (channels:FindFirstChild("RBXSystem") or channels:FindFirstChild("RBXGeneral"))
	if channel and channel:IsA("TextChannel") then
		for _, part in string.split(text, "\n") do
			local color = COLORS[kind] or COLORS.info
			channel:DisplaySystemMessage(`<font color="{color}">{Client.escape(part)}</font>`)
		end
	end
end

-- O que vai em ctx.commands dos módulos no cliente.
Client.api = {
	line = line,
	-- Dica para o texto digitado: { usage, note, options, notes }, ou nil se não deu agora.
	suggestAsync = function(text: string): any?
		if endpoint == nil then
			return nil
		end
		local ok, result = pcall(endpoint.invoke, endpoint, "Suggest", text)
		return if ok and type(result) == "table" then result else nil
	end,
}

function Client.start(log: Types.Logger)
	endpoint = Net.client(Client.NET, Client.REMOTES, log)

	endpoint:on("Reply", line)

	local function refresh()
		local ok, usable = pcall(function()
			return endpoint:invoke("GetUsable")
		end)
		if not ok or type(usable) ~= "table" then
			return
		end
		local allowed = {}
		for _, name in usable do
			allowed[name] = true
		end
		local folder = TextChatService:WaitForChild(Client.FOLDER, 30)
		if folder == nil then
			return
		end
		for _, command in folder:GetChildren() do
			if command:IsA("TextChatCommand") and command.Name == command:GetAttribute("Root") then
				command.AutocompleteVisible = allowed[command.Name] == true
			end
		end
	end

	endpoint:on("UsableChanged", function()
		task.spawn(refresh)
	end)
	refresh()

	return {
		-- O painel de admin roda comandos pelo mesmo caminho do chat.
		run = function(text: string): boolean
			return endpoint:invoke("Run", text)
		end,
	}
end

return Client
