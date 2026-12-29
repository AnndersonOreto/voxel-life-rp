--!strict
-- Runtime do Vitals no cliente: as barras de vida, fome e sede na HUD, e o app Fitness. A barra da
-- stamina é do Sprint, porque só aparece para quem corre. O descanso do treino só aparece no app e
-- no botão dos aparelhos (pedido do dono).
--
--   Vitals.card(fn(page)) -- outro módulo (ponha "Vitals" em dependencies) desenha uma parte do
--                            app Fitness. Chame no init.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local App = require(script.App)
local Rules = require(ReplicatedStorage.Modules.Vitals.Rules)
local Stamina = require(ReplicatedStorage.Modules.Vitals.Stamina)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Vitals = {}

Vitals.card = App.card

function Vitals.start(ctx: Types.Context)
	local me = Players.LocalPlayer
	local life, food, drink = ctx.hud.slot("vida"), ctx.hud.slot("fome"), ctx.hud.slot("sede")
	local humanoid: Humanoid? = nil

	local function show()
		local config = ctx.config
		Stamina.fillSeconds = config.staminaFillSeconds
		local hunger, thirst = me:GetAttribute(Rules.FOOD), me:GetAttribute(Rules.DRINK)
		if hunger then
			food.set({ value = hunger, alert = hunger < config.low })
		end
		if thirst then
			drink.set({ value = thirst, alert = thirst < config.low })
		end
		if humanoid then
			life.set({
				value = humanoid.Health,
				max = humanoid.MaxHealth,
				mark = Rules.mark(humanoid.MaxHealth, hunger ~= nil and hunger < config.low, config.half),
				alert = humanoid.Health < config.low,
			})
		end
	end

	local function follow(character: Model)
		local found = character:WaitForChild("Humanoid", 15)
		if found == nil or not found:IsA("Humanoid") or me.Character ~= character then
			return
		end
		humanoid = found
		found.HealthChanged:Connect(show)
		found:GetPropertyChangedSignal("MaxHealth"):Connect(show)
		show()
	end
	me.CharacterAdded:Connect(follow)
	if me.Character then
		task.spawn(follow, me.Character)
	end
	me:GetAttributeChangedSignal(Rules.FOOD):Connect(show)
	me:GetAttributeChangedSignal(Rules.DRINK):Connect(show)
	ctx.configChanged:Connect(show)
	App.register(ctx)
	show()
end

return Vitals
