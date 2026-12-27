--!strict
-- Runtime do Salary no servidor: paga no banco quando o jogador sobe de nível jogando.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Salary = {}

local NOTICE_SECONDS = 10

function Salary.init(ctx: Types.Context)
	local eco, vip = ctx.getModule("Eco"), ctx.getModule("Vip")
	ctx.getModule("Level").LevelUp:Connect(function(player: any, _level: number, gained: number, source: string)
		-- Nível dado pela staff não é hora jogada: não paga.
		if source ~= "time" then
			return
		end
		local amount = vip.salary(player) * gained
		if amount <= 0 then
			return
		elseif not eco.add(player, "bank", amount, "salary.entry.vip") then
			ctx.log:warn("o salário VIP de %s ($%d) não entrou no banco", player.Name, amount)
			return
		end
		local args = { amount = Text.money(ctx.language(player), amount) }
		ctx.hud.label(player, "esquerda", "salary.paid.vip", args, { seconds = NOTICE_SECONDS })
	end)
end

return Salary
