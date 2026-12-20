--!strict
-- Avisos ao jogador vindos do serviço de dados ("Sua casa foi vendida por $X"): chegam na
-- hora se ele estiver online, ou quando ele entrar. O servidor traduz no idioma do jogador
-- e o cliente mostra no chat como mensagem do sistema.
-- O celular (VOX-61) pode trocar a forma de mostrar ouvindo o mesmo remote.

local TextChatService = game:GetService("TextChatService")

local Net = require(script.Parent.Net)
local Types = require(script.Parent.Types)

local Notices = {}

Notices.NAME = "Notices"

Notices.REMOTES = {
	Notice = { kind = "event", from = "server", args = { "string" } },
} :: { [string]: Types.RemoteSpec }

-- Servidor: liga o sinal de avisos do serviço de dados ao remote.
-- format(player, key, args) devolve o texto no idioma do jogador.
function Notices.server(noticed: any, format: (player: any, key: string, args: any) -> string, log: Types.Logger)
	local endpoint = Net.server(Notices.NAME, Notices.REMOTES, log)
	return noticed:Connect(function(player: any, notice: any)
		local ok, text = pcall(format, player, notice.key, notice.args)
		if not ok then
			log:warn("aviso %s sem texto: %s", tostring(notice.key), tostring(text))
			text = notice.key
		end
		endpoint:fire("Notice", player, text)
	end)
end

-- Cliente: mostra cada aviso no chat.
function Notices.client(log: Types.Logger)
	local endpoint = Net.client(Notices.NAME, Notices.REMOTES, log)
	endpoint:on("Notice", function(text: string)
		log:info("aviso: %s", text)
		local channels = TextChatService:FindFirstChild("TextChannels")
		local channel = channels and (channels:FindFirstChild("RBXSystem") or channels:FindFirstChild("RBXGeneral"))
		if channel and channel:IsA("TextChannel") then
			channel:DisplaySystemMessage(text)
		end
	end)
end

return Notices
