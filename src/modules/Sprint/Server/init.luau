--!strict
-- Runtime do Sprint no servidor. A corrida em si está em Shared/Simulation; aqui ficam os
-- números da configuração e a preferência da câmera.
--
-- Para os outros módulos: Sprint.isRunning(player).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.Sprint.Rules)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Sprint = {}

function Sprint.isRunning(player: any): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and root:GetAttribute(Rules.RUNNING) == true
end

function Sprint.init(ctx: Types.Context)
	Rules.tune(ctx.config)
	ctx.configChanged:Connect(function()
		Rules.tune(ctx.config)
	end)

	ctx.data.onPlayerReady(function(player: any)
		local section = ctx.data.player(player)
		if section and not section.camera then
			ctx.net:fire("Camera", player, false)
		end
	end)
	ctx.commands.on("sprint", function(call)
		call.reply("sprint.help", {
			seconds = math.floor(ctx.config.runSeconds + 0.5),
			minimum = math.floor(ctx.config.minimum + 0.5),
		})
	end)
	ctx.commands.on("sprint camera", function(call)
		local section = ctx.data.player(call.player)
		if section == nil then
			call.fail("sprint.err.loading")
			return
		end
		section.camera = not section.camera
		ctx.net:fire("Camera", call.player, section.camera)
		call.ok(if section.camera then "sprint.camera.on" else "sprint.camera.off")
	end)
end

return Sprint
