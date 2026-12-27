--!strict
-- Avisos do servidor para um jogador, já no idioma dele:
--   * os do serviço de dados ("Sua casa foi vendida por $X"), na hora ou quando ele entrar: vão para
--     o chat, onde ficam guardados, e para o celular;
--   * os do ctx.phone.notify de um módulo: só para o celular.
-- Quem desenha a notificação no alto da tela é o módulo Phone (Core.Phone, noticed).

local TextChatService = game:GetService("TextChatService")

local Net = require(script.Parent.Net)
local Phone = require(script.Parent.Phone)
local Types = require(script.Parent.Types)

local Notices = {}

Notices.NAME = "Notices"

Notices.REMOTES = {
	-- texto e o módulo de onde veio (o ícone da notificação).
	Notice = { kind = "event", from = "server", args = { "string", "string?" } },
	Push = { kind = "event", from = "server", args = { "string", "string?" } },
} :: { [string]: Types.RemoteSpec }

export type Options = {
	log: Types.Logger,
	-- Texto de uma chave no idioma do jogador.
	text: (player: any, key: string, args: { [string]: any }?) -> string,
	-- Só nos testes: no lugar do remote.
	send: ((remote: string, player: any, text: string, module: string?) -> ())?,
}

-- Servidor. watch(sinal) liga os avisos do serviço de dados; forModule é o ctx.phone.
function Notices.new(options: Options)
	local send: (remote: string, player: any, text: string, module: string?) -> ()
	if options.send then
		send = options.send
	else
		local endpoint = Net.server(Notices.NAME, Notices.REMOTES, options.log)
		send = function(remote: string, player: any, text: string, module: string?)
			endpoint:fire(remote, player, text, module)
		end
	end
	local function format(player: any, key: string, args: any): string
		local ok, text = pcall(options.text, player, key, args)
		if not ok then
			options.log:warn("aviso %s sem texto: %s", tostring(key), tostring(text))
			return key
		end
		return text
	end

	return {
		watch = function(noticed: any): any
			return noticed:Connect(function(player: any, notice: any)
				local module = string.match(notice.key, "^([%w_]+)%.")
				send("Notice", player, format(player, notice.key, notice.args), module)
			end)
		end,
		forModule = function(moduleName: string): any
			return {
				-- Notificação no celular do jogador.
				notify = function(player: any, key: string, args: { [string]: any }?)
					send("Push", player, format(player, key, args), moduleName)
				end,
			}
		end,
	}
end

function Notices.client(log: Types.Logger)
	local endpoint = Net.client(Notices.NAME, Notices.REMOTES, log)
	endpoint:on("Notice", function(text: string, module: string?)
		log:info("aviso: %s", text)
		local channels = TextChatService:FindFirstChild("TextChannels")
		local channel = channels and (channels:FindFirstChild("RBXSystem") or channels:FindFirstChild("RBXGeneral"))
		if channel and channel:IsA("TextChannel") then
			channel:DisplaySystemMessage(text)
		end
		Phone.noticed:Fire({ text = text, module = module })
	end)
	endpoint:on("Push", function(text: string, module: string?)
		Phone.noticed:Fire({ text = text, module = module })
	end)
end

return Notices
