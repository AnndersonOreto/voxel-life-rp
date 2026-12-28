--!strict
-- Runtime do Salary no servidor: paga no banco quando o jogador sobe de nível jogando.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Salary = {}

local NOTICE_SECONDS = 10

local context: Types.Context

-- Paga estas horas: a profissão atual, sem o imposto, e o extra do VIP. Devolve se pagou algo.
function Salary.pay(player: any, hours: number): boolean
	local eco = context.getModule("Eco")
	local function deposit(amount: number, key: string): number
		if amount <= 0 then
			return 0
		elseif not eco.add(player, "bank", amount, key) then
			context.log:warn("%s de %s ($%d) não entrou no banco", key, player.Name, amount)
			return 0
		end
		return amount
	end

	local gross = context.getModule("Jobs").salaryOf(player) * hours
	local tax = math.floor(gross * context.config.tax / 100)
	local paid = deposit(gross - tax, "salary.entry.job")
	if gross > 0 and tax > 0 and (paid > 0 or tax == gross) then
		if not eco.tax(tax) then
			context.log:warn("o imposto de %s ($%d) não entrou no Tesouro", player.Name, tax)
		end
	else
		tax = 0
	end
	local extra = deposit(context.getModule("Vip").salary(player) * hours, "salary.entry.vip")
	if paid == 0 and extra == 0 then
		return false
	end

	local language = context.language(player)
	local key = if paid == 0
		then "salary.paid.vip"
		else `salary.paid.job{if tax > 0 then ".tax" else ""}{if extra > 0 then ".vip" else ""}`
	context.hud.label(player, "esquerda", key, {
		amount = Text.money(language, paid),
		tax = Text.money(language, tax),
		vip = Text.money(language, extra),
	}, { seconds = NOTICE_SECONDS })
	return true
end

function Salary.init(ctx: Types.Context)
	context = ctx
	ctx.getModule("Level").LevelUp:Connect(function(player: any, _level: number, gained: number, source: string)
		-- Nível dado pela staff não é hora jogada: não paga.
		if source == "time" then
			Salary.pay(player, gained)
		end
	end)
	-- Para testar sem esperar uma hora.
	ctx.commands.on("salary tick", function(call)
		local target = call.args.target
		local player = if target then target.player else call.player
		local name = if target then target.name else call.player.Name
		if player == nil then
			call.fail("salary.err.notHere", { name = name })
		elseif Salary.pay(player, 1) then
			call.ok("salary.tick", { name = name })
		else
			call.fail("salary.err.nothing", { name = name })
		end
	end)
end

return Salary
