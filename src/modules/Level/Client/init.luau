--!strict
-- Runtime do Level no cliente: XP e nível na HUD e o brilho de quem sobe de nível. Tudo vem dos
-- atributos que o servidor escreve. O "Ausente" em cima da cabeça é do módulo Tags.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Effects = require(script.Effects)
local Rules = require(ReplicatedStorage.Modules.Level.Rules)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Level = {}

function Level.init(ctx: Types.Context)
	ctx.net:on("LeveledUp", function(userId: number)
		local player = Players:GetPlayerByUserId(userId)
		if player == nil then
			return
		end
		if player == Players.LocalPlayer then
			Effects.sound("nivel")
		end
		if player.Character then
			Effects.glow(player.Character)
		end
	end)
	ctx.net:on("GainedXp", function()
		Effects.sound("xp")
	end)
end

function Level.start(ctx: Types.Context)
	local me = Players.LocalPlayer
	local slot = ctx.hud.slot("nivel")
	local function show()
		local level = me:GetAttribute(Rules.LEVEL)
		if level then
			slot.set({ xp = `{me:GetAttribute(Rules.XP) or 0}/{ctx.config.xpPerLevel}`, level = tostring(level) })
		end
	end
	me:GetAttributeChangedSignal(Rules.LEVEL):Connect(show)
	me:GetAttributeChangedSignal(Rules.XP):Connect(show)
	ctx.configChanged:Connect(show)
	ctx.phone.section({
		app = "perfil",
		group = "nivel",
		order = 10,
		draw = function(page: any, card: any)
			local set = page.row(card, "", "", { strong = true, color = page.colors.blueDark, height = 40 })
			local fill = page.bar(card)
			local function update()
				local xp, needed = me:GetAttribute(Rules.XP) or 0, ctx.config.xpPerLevel
				local level = ctx.text("level.phone", { level = me:GetAttribute(Rules.LEVEL) or 0 })
				if me:GetAttribute(Rules.AFK) == true then
					level = `{level} · {ctx.text("level.afk.tag")}`
				end
				set(ctx.text("level.phone.xp", { xp = xp, needed = needed }), nil, level)
				fill(xp / needed)
			end
			update()
			for _, name in { Rules.LEVEL, Rules.XP, Rules.AFK } do
				page.connect(me:GetAttributeChangedSignal(name), update)
			end
		end,
	})
	show()
	task.spawn(Effects.load)
end

return Level
