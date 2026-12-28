--!strict
-- Runtime da lista de jogadores no servidor: guarda em que aparelho cada um joga, para o ícone no
-- fim da linha. Quem sabe o aparelho é o cliente; é só enfeite, nada do jogo depende disso.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.PlayerList.Rules)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local PlayerList = {}

-- O que mexe no Roblox de verdade (os testes trocam).
PlayerList.services = {
	setAttribute = function(player: any, name: string, value: any)
		player:SetAttribute(name, value)
	end,
}

function PlayerList.init(ctx: Types.Context)
	ctx.net:on("Device", function(player: any, device: string)
		if table.find(Rules.DEVICES, device) then
			PlayerList.services.setAttribute(player, Rules.DEVICE, device)
		end
	end)
end

return PlayerList
