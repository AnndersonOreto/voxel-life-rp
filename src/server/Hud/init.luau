--!strict
-- A HUD no servidor (VOX-121): os três avisos da tela (embaixo, à esquerda e o grande no
-- centro), traduzidos no idioma de cada jogador. O resto da HUD é do cliente: cada módulo
-- desenha os próprios valores nos encaixes (src/client/Hud).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Core.Net)
local Rules = require(ReplicatedStorage.Shared.Core.Hud)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Hud = {}

export type Options = {
	log: Types.Logger,
	-- Texto de uma chave no idioma do jogador.
	text: (player: any, key: string, args: { [string]: any }?) -> string,
	-- Só nos testes: no lugar dos remotes e dos jogadores.
	send: ((remote: string, player: any, ...any) -> ())?,
	players: (() -> { any })?,
}

export type LabelOptions = {
	sub: string?, -- chave da linha menor (só no aviso do centro)
	seconds: number?, -- some sozinho
	sound: string?, -- toca junto: "erro" ou "concluido"
	accent: string?, -- a cor do que está entre asteriscos: um nome de Style.Colors
}

function Hud.new(options: Options)
	local send: (remote: string, player: any, ...any) -> ()
	if options.send then
		send = options.send
	else
		local net = Net.server(Rules.NAME, Rules.REMOTES, options.log)
		send = function(remote: string, player: any, ...: any)
			net:fire(remote, player, ...)
		end
	end
	local everyone = options.players or function(): { any }
		return Players:GetPlayers()
	end

	return {
		forModule = function(moduleName: string): any
			return {
				-- player nil: todos neste servidor. *Entre asteriscos* fica na cor de destaque.
				label = function(player: any, place: string, key: string, args: any, extra: LabelOptions?)
					local problem = Rules.checkLabel(place, key, extra)
					if problem then
						error(`{moduleName}: aviso da HUD: {problem}`, 2)
					end
					for _, target in if player then { player } else everyone() do
						send("Label", target, place, moduleName, options.text(target, key, args), {
							sub = if extra and extra.sub then options.text(target, extra.sub, args) else nil,
							seconds = if extra then extra.seconds else nil,
							sound = if extra then extra.sound else nil,
							accent = if extra then extra.accent else nil,
						})
					end
				end,
				clear = function(player: any, place: string)
					for _, target in if player then { player } else everyone() do
						send("ClearLabel", target, place, moduleName)
					end
				end,
			}
		end,
	}
end

return Hud
