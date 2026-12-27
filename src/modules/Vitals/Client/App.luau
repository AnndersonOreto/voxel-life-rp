--!strict
-- O app Fitness do celular: vida, stamina, fome e sede em anéis, a Academia e o descanso do treino.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.Vitals.Rules)
local Stamina = require(ReplicatedStorage.Modules.Vitals.Stamina)
local Style = require(ReplicatedStorage.Shared.Style)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local App = {}

local C = Style.Phone
local READ_SECONDS = 0.2
local VALUES = {
	{ text = "vitals.app.life", color = C.life },
	{ text = "vitals.app.stamina", color = C.stamina },
	{ text = "vitals.app.food", color = C.food },
	{ text = "vitals.app.drink", color = C.drink },
}

-- O valor e o máximo de cada anel, na ordem de VALUES.
local function read(me: Player): { { number } }
	local character = me.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local stamina = if root then Stamina.read(root, time()) else nil
	return {
		if humanoid then { humanoid.Health, humanoid.MaxHealth } else { 0, Rules.BASE },
		{ stamina or 0, if root then root:GetAttribute(Stamina.MAX) or Rules.BASE else Rules.BASE },
		{ me:GetAttribute(Rules.FOOD) or 0, Rules.BASE },
		{ me:GetAttribute(Rules.DRINK) or 0, Rules.BASE },
	}
end

function App.register(ctx: Types.Context)
	local me = Players.LocalPlayer
	ctx.phone.app({
		id = "fitness",
		name = "vitals.app",
		icon = "treino",
		colors = C.fitness,
		order = 20,
		draw = function(page: any)
			page.title(ctx.text("vitals.app"))

			local card = page.card({ color = C.dark, pad = 10 })
			local colors = {}
			for index, value in VALUES do
				colors[index] = value.color
			end
			local ring = page.rings(card, colors)
			-- Dois em cada linha.
			local numbers = {}
			for line = 0, 1 do
				local slot = page.slot(card, 27, true)
				for column = 1, 2 do
					local index = line * 2 + column
					local value = VALUES[index]
					local half = {
						Position = UDim2.new((column - 1) * 0.5, (column - 1) * 7, 0, 5),
						Size = UDim2.new(0.5, -7, 0, 17),
						TextColor3 = value.color,
					}
					page.text(slot, ctx.text(value.text), 13, half)
					half.TextColor3 = C.card
					local number = page.text(slot, "", 13, half)
					number.TextXAlignment = Enum.TextXAlignment.Right
					numbers[index] = number
				end
			end
			page.every(READ_SECONDS, function()
				for index, value in read(me) do
					ring(index, value[1] / value[2])
					numbers[index].Text = tostring(math.floor(value[1] + 0.5))
				end
			end)

			local gym = page.card()
			local level = page.row(gym, ctx.text("vitals.app.gym"), "", { strong = true, height = 34 })
			local bonus = page.note(gym, "")
			local function showGym()
				level(ctx.text("vitals.app.gym.level", { level = me:GetAttribute(Rules.GYM) or 0 }))
				bonus(ctx.text("vitals.app.gym.bonus", {
					life = me:GetAttribute(Rules.LIFE_BONUS) or 0,
					stamina = me:GetAttribute(Rules.STAMINA_BONUS) or 0,
				}))
			end
			showGym()
			for _, name in { Rules.GYM, Rules.LIFE_BONUS, Rules.STAMINA_BONUS } do
				page.connect(me:GetAttributeChangedSignal(name), showGym)
			end

			local rest = page.card()
			local clock = page.row(rest, ctx.text("vitals.app.rest"), "", { strong = true, color = C.bad })
			page.every(1, function()
				local left = (me:GetAttribute(Rules.REST) or 0) - workspace:GetServerTimeNow()
				rest.Visible = left > 0
				clock(Text.clock(math.max(0, left)))
			end)
			page.connect(me:GetAttributeChangedSignal(Rules.REST), function()
				page.refresh()
			end)
		end,
	})
end

return App
