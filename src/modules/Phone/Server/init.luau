--!strict
-- Runtime do Phone no servidor: guarda as configurações do jogador, que valem em todas as cidades, e
-- conta aos outros quem está com o celular na mão.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.Phone.Rules)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Phone = {}

-- O que mexe no Roblox de verdade (os testes trocam).
Phone.services = {
	hold = function(player: any, on: boolean)
		player:SetAttribute(Rules.HOLDING, on)
	end,
}

function Phone.init(ctx: Types.Context)
	ctx.data.onPlayerReady(function(player: any)
		local section = ctx.data.global(player)
		if section == nil then
			return
		end
		if Text.isSupported(section.language) and section.language ~= ctx.language(player) then
			ctx.setLanguage(player, section.language)
		end
		ctx.net:fire("State", player, {
			sound = section.sound,
			notify = section.notify,
			notifySound = section.notifySound,
		})
	end)
	-- Trocou no celular, ou a staff trocou com /lang set.
	ctx.languageChanged:Connect(function(player: any, language: string)
		local section = ctx.data.global(player)
		if section then
			section.language = language
		end
	end)
	ctx.net:on("Hold", function(player: any, on: boolean)
		Phone.services.hold(player, on)
	end)
	ctx.net:on("Set", function(player: any, name: string, value: any)
		local section = ctx.data.global(player)
		local clean = Rules.clean(name, value)
		if section and clean ~= nil then
			section[name] = clean
		end
	end)
end

return Phone
