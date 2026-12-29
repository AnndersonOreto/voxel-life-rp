--!strict
-- A Academia no app Fitness do celular: os níveis, os treinos, o descanso e a mensalidade.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.Gym.Rules)
local Style = require(ReplicatedStorage.Shared.Style)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)
local VitalsRules = require(ReplicatedStorage.Modules.Vitals.Rules)

local Card = {}

local C = Style.Phone
local COLORS = { vida = C.life, stamina = C.stamina } :: { [string]: Color3 }
local DAY = 86400

function Card.draw(ctx: Types.Context, page: any)
	local me = Players.LocalPlayer
	page.label(ctx.text("gym.desk"))
	for _, kind in Rules.KINDS do
		local card = page.card()
		local level = page.row(card, ctx.text(`gym.kind.{kind}`), "", { strong = true, height = 30 })
		local bar = page.bar(card, COLORS[kind])
		local rest = page.row(card, ctx.text("gym.app.rest"), "", { below = true, height = 28 })
		local note = page.note(card, "")
		local function show()
			local now = me:GetAttribute(Rules.LEVEL[kind]) or 0
			local trainings = me:GetAttribute(Rules.TRAININGS[kind]) or 0
			local done, lost = Rules.progress(trainings, now)
			level(`{now}/{Rules.LEVELS}`)
			bar(trainings / (Rules.LEVELS * Rules.PER_LEVEL))
			local left = (me:GetAttribute(VitalsRules.REST[kind]) or 0) - workspace:GetServerTimeNow()
			if left <= 0 then
				rest(ctx.text("gym.app.ready"), C.good)
			elseif me:GetAttribute(VitalsRules.REST_CUT[kind]) then
				rest(ctx.text("gym.app.rest.cut", { time = Text.clock(left) }), C.bad)
			else
				rest(Text.clock(left), C.bad)
			end
			if lost > 0 then
				note(ctx.plural("gym.app.lost", lost), C.bad)
			elseif now == Rules.LEVELS then
				note(ctx.text("gym.app.max"), C.muted)
			else
				note(ctx.text("gym.app.next", { done = done, need = Rules.PER_LEVEL }), C.muted)
			end
		end
		show()
		page.every(1, show)
	end
	local left = (me:GetAttribute(Rules.PASS) or 0) - workspace:GetServerTimeNow()
	local days = math.max(0, math.ceil(left / DAY))
	page.row(
		page.card(),
		ctx.text("gym.app.pass"),
		if days == 0 then ctx.text("gym.app.expired") else ctx.plural("gym.app.days", days),
		{ strong = true, color = if days == 0 then C.bad else nil }
	)
end

return Card
