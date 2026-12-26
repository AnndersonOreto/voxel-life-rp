--!strict
-- Runtime do Tags no servidor: a tag especial de cada jogador (/tag). Ela fica salva e aparece no
-- chat e em cima da cabeça.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ChatRules = require(ReplicatedStorage.Modules.Chat.Rules)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Tags = {}

-- Uma tag por minuto para cada staff: texto que outros leem não pode virar conversa (regra do
-- Roblox).
Tags.SECONDS = 60
Tags.MIN, Tags.MAX = 2, 16

-- O que depende do Roblox, trocado nos testes.
Tags.services = {
	playerOf = function(userId: number): any?
		return Players:GetPlayerByUserId(userId)
	end,
}

function Tags.init(ctx: Types.Context)
	local chat = ctx.getModule("Chat")

	-- O jogador e os dados dele, se a staff pode mexer. Responde sozinho quando não pode.
	local function target(call: any): (any?, any?)
		local who = call.args.target
		local player = Tags.services.playerOf(who.userId)
		local section = player and ctx.data.global(player)
		if section == nil then
			call.fail("tags.err.notHere", { name = who.name })
			return nil, nil
		end
		if player ~= call.player and not ctx.perms.outranksAsync(call.player, player) then
			call.fail("tags.err.rank", { name = who.name })
			return nil, nil
		end
		return player, section
	end

	ctx.commands.on("tag set", function(call)
		local player, section = target(call)
		if player == nil or section == nil then
			return
		end
		local text = ChatRules.cleanName(call.args.text, Tags.MIN, Tags.MAX)
		if text == nil then
			call.fail("tags.err.invalid", { min = Tags.MIN, max = Tags.MAX })
			return
		end
		if not ctx.guard.cooldown(call.player, "tag", Tags.SECONDS) then
			call.fail("tags.err.wait", { seconds = Tags.SECONDS })
			return
		end
		if chat.filter(text, call.player.UserId) ~= text then
			call.fail("tags.err.filtered")
			return
		end
		section.text = text
		chat.setTag(player, text)
		call.ok("tags.set", { name = call.args.target.name, tag = text })
	end)

	ctx.commands.on("tag reset", function(call)
		local player, section = target(call)
		if player == nil or section == nil then
			return
		end
		section.text = ""
		chat.setTag(player, nil)
		call.ok("tags.reset", { name = call.args.target.name })
	end)

	-- Filtrada de novo a cada entrada: o filtro do Roblox muda com o tempo.
	ctx.data.onPlayerReady(function(player: any)
		local section = ctx.data.global(player)
		if section and section.text ~= "" and chat.filter(section.text, player.UserId) == section.text then
			chat.setTag(player, section.text)
		end
	end)
end

return Tags
