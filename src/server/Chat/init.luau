--!strict
-- Chat no servidor: o único ponto que olha as mensagens do TextChatService.
--
-- O Roblox aceita um só ShouldDeliverCallback por canal, então o núcleo fica com ele e os
-- módulos se inscrevem por ctx.chat:
--   ctx.chat.canDeliver(fn(senderId, recipientId, message) -> boolean?)  false = não entrega
--       (ex.: mute). Roda uma vez por quem recebe; precisa ser rápido e não pode esperar.
--   ctx.chat.onMessage(fn(player, text, channel))  uma vez por mensagem (ex.: provas das
--       denúncias). O texto é o original, SEM filtro: nunca mostre a outro jogador sem passar
--       pelo TextService.

local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")

local Logger = require(game:GetService("ReplicatedStorage").Shared.Core.Logger)

local Chat = {}

-- Por quanto tempo lembrar de uma mensagem já vista (o callback roda uma vez por quem recebe).
Chat.SEEN_SECONDS = 30

type Hook = { module: string, fn: any }

export type Options = {
	players: any?, -- os testes trocam: { GetPlayerByUserId = fn }
	clock: (() -> number)?,
}

function Chat.new(options: Options?)
	local opts: any = options or {}
	local players = opts.players or Players
	local clock = opts.clock or os.clock
	local log = Logger.new("Chat")
	local self = {}
	local deliverHooks: { Hook } = {}
	local messageHooks: { Hook } = {}
	local seen: { [string]: number } = {}
	local seenCount = 0

	local function firstTime(id: string): boolean
		local now = clock()
		if seen[id] then
			return false
		end
		seen[id] = now
		seenCount += 1
		if seenCount > 200 then
			seenCount = 0
			for key, at in seen do
				if now - at > Chat.SEEN_SECONDS then
					seen[key] = nil
				else
					seenCount += 1
				end
			end
		end
		return true
	end

	-- O que o ShouldDeliverCallback faz. message: TextChatMessage (ou uma tabela parecida nos
	-- testes), recipient: TextSource de quem recebe.
	function self.shouldDeliver(message: any, recipient: any): boolean
		local source = message.TextSource
		if source == nil then
			return true
		end
		local id = message.MessageId
		if type(id) == "string" and id ~= "" and firstTime(id) then
			local player = players:GetPlayerByUserId(source.UserId)
			local channel = message.TextChannel and message.TextChannel.Name or ""
			for _, hook in messageHooks do
				task.spawn(function()
					local ok, problem = pcall(hook.fn, player, message.Text, channel)
					if not ok then
						log:error("%s: erro no chat.onMessage: %s", hook.module, tostring(problem))
					end
				end)
			end
		end
		local recipientId = recipient and recipient.UserId or 0
		for _, hook in deliverHooks do
			local ok, allowed = pcall(hook.fn, source.UserId, recipientId, message)
			if not ok then
				log:error("%s: erro no chat.canDeliver: %s", hook.module, tostring(allowed))
			elseif allowed == false then
				return false
			end
		end
		return true
	end

	local function hookChannel(channel: Instance)
		if channel:IsA("TextChannel") then
			channel.ShouldDeliverCallback = function(message: TextChatMessage, recipient: TextSource): boolean
				return self.shouldDeliver(message, recipient)
			end
		end
	end

	function self.forModule(name: string)
		local api = {}
		function api.canDeliver(fn: (senderId: number, recipientId: number, message: any) -> boolean?)
			table.insert(deliverHooks, { module = name, fn = fn })
		end
		function api.onMessage(fn: (player: Player?, text: string, channel: string) -> ())
			table.insert(messageHooks, { module = name, fn = fn })
		end
		return api
	end

	function self.start()
		task.spawn(function()
			local channels = TextChatService:WaitForChild("TextChannels", 30)
			if channels == nil then
				log:warn("TextChannels não apareceu: mute e provas do chat não vão funcionar")
				return
			end
			for _, channel in channels:GetChildren() do
				hookChannel(channel)
			end
			channels.ChildAdded:Connect(hookChannel)
		end)
	end

	return self
end

return Chat
