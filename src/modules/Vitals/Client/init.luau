--!strict
-- Runtime do Vitals no cliente: as barras de vida, fome e sede na HUD, e o descanso do treino
-- acima delas. A barra da stamina é do Sprint, porque só aparece para quem corre.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local App = require(script.App)
local Rules = require(ReplicatedStorage.Modules.Vitals.Rules)
local Stamina = require(ReplicatedStorage.Modules.Vitals.Stamina)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Vitals = {}

function Vitals.start(ctx: Types.Context)
	local me = Players.LocalPlayer
	local life, food, drink = ctx.hud.slot("vida"), ctx.hud.slot("fome"), ctx.hud.slot("sede")
	local effects = ctx.hud.slot("efeitos")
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

	-- O relógio do descanso: com o halter e, depois do Energético, com a lata.
	local counting = false
	local function showRest(): boolean
		local left = (me:GetAttribute(Rules.REST) or 0) - workspace:GetServerTimeNow()
		if left <= 0 then
			effects.clear()
			return false
		end
		local icon = if me:GetAttribute(Rules.REST_CUT) then "energetico" else "treino"
		effects.set({ list = { { icon = icon, text = Text.clock(left) } } })
		return true
	end
	local function countRest()
		if showRest() and not counting then
			counting = true
			task.spawn(function()
				repeat
					task.wait(1)
				until not showRest()
				counting = false
			end)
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
	me:GetAttributeChangedSignal(Rules.REST):Connect(countRest)
	ctx.configChanged:Connect(show)
	App.register(ctx)
	show()
	countRest()
end

return Vitals
