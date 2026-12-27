--!strict
-- Runtime dos passos no servidor: só guarda o volume que cada jogador escolheu. Os sons são
-- tocados por cada cliente (Client).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Core.Types)

local Steps = {}

function Steps.init(ctx: Types.Context)
	ctx.data.onPlayerReady(function(player: any)
		local section = ctx.data.global(player)
		if section then
			ctx.net:fire("Volume", player, section.volume)
		end
	end)
	ctx.net:on("Save", function(player: any, volume: number)
		local section = ctx.data.global(player)
		if section and volume >= 0 and volume <= 100 then
			section.volume = volume
		end
	end)
	ctx.commands.on("steps", function(call)
		local section = ctx.data.global(call.player)
		if section == nil then
			call.fail("steps.err.loading")
			return
		end
		call.reply("steps.help", { volume = section.volume })
	end)
	ctx.commands.on("steps volume", function(call)
		local section = ctx.data.global(call.player)
		if section == nil then
			call.fail("steps.err.loading")
			return
		end
		section.volume = call.args.volume
		ctx.net:fire("Volume", call.player, section.volume)
		call.ok(if section.volume == 0 then "steps.volume.off" else "steps.volume.set", { volume = section.volume })
	end)
end

return Steps
