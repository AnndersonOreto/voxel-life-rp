--!strict
-- A mensalidade no cliente: abre a janela da recepção, diz o que ela mostra e manda os pedidos. Quem
-- cobra e confere tudo é o servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Keys = require(ReplicatedStorage.Shared.Core.Keys)
local PassWindow = require(script.Parent.PassWindow)
local Rules = require(ReplicatedStorage.Modules.Gym.Rules)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Pass = {}

local DAY = 86400
local NOTE_SECONDS = 5
local DRINK = "energetico"

type Note = { text: string, look: string }

function Pass.start(ctx: Types.Context)
	local me = Players.LocalPlayer
	local cash = ctx.getModule("Cash")
	local keys = Keys.context("VoxelMensalidade", { Enabled = false })
	local window: any
	local sending = false
	local notes: { [string]: Note? } = {} -- "assinar" e "energetico": a resposta do servidor

	local function render()
		if not window.isOpen() then
			return
		end
		local config = ctx.config
		local ends = me:GetAttribute(Rules.PASS) or 0
		local left = ends - workspace:GetServerTimeNow()
		local active = left > 0
		local money = Text.money(ctx.language(), config.price)
		local rows = {}
		for index, id in { "machines", "levels", "days", "bank" } do
			rows[index] = {
				name = ctx.text(`gym.pass.{id}`, { days = config.passDays, most = Rules.LEVELS * Rules.BONUS }),
				info = ctx.text(`gym.pass.{id}.info`, { need = Rules.PER_LEVEL, bonus = Rules.BONUS }),
			}
		end
		local said, drinkSaid = notes.assinar, notes.energetico
		local offer = cash.offer(DRINK)
		window.render({
			name = me.DisplayName,
			role = ctx.text(if active then "gym.pass.member" else "gym.pass.visitor"),
			days = if active then ctx.plural("gym.app.days", math.ceil(left / DAY)) else ctx.text("gym.pass.none"),
			share = math.clamp(math.ceil(left / DAY) / config.passDays, 0, 1),
			till = if active
				then {
					name = ctx.text("gym.pass.till"),
					value = DateTime.fromUnixTimestamp(ends):FormatLocalTime(
						if ctx.language() == "en" then "MM/DD/YYYY hh:mm A" else "DD/MM/YYYY HH:mm",
						"en-us"
					),
				}
				else nil,
			hint = ctx.text("gym.pass.hint"),
			rows = rows,
			buy = if active
				then ctx.text("gym.pass.on")
				else ctx.text("gym.pass.buy", { days = config.passDays, price = money }),
			canBuy = not active and not sending,
			note = if said then said.text else ctx.text(if active then "gym.pass.note.on" else "gym.pass.note"),
			noteLook = if said then said.look else nil,
			offer = {
				name = ctx.text("cash.item.energetico"),
				info = if drinkSaid then drinkSaid.text else ctx.text("gym.pass.drink"),
				look = if drinkSaid then drinkSaid.look else nil,
				buy = if offer == nil
					then "..."
					elseif offer.off then ctx.text("cash.window.off")
					else ctx.text("cash.window.buy", { price = Text.number(ctx.language(), offer.price) }),
				have = if offer
					then ctx.text("gym.pass.cash", { amount = Text.number(ctx.language(), offer.cash) })
					else "",
				-- Sem saldo o botão fica apagado, mas o toque ainda diz quanto falta.
				lit = offer ~= nil and not offer.off and offer.cash >= offer.price,
				active = offer ~= nil and not offer.off,
			},
		}, ctx.text("gym.app.pass"))
	end

	local function say(where: string, text: string, ok: boolean)
		local note: Note = { text = text, look = if ok then "bom" else "ruim" }
		notes[where] = note
		ctx.hud.sound(if ok then "concluido" else "erro")
		render()
		task.delay(NOTE_SECONDS, function()
			if notes[where] == note then
				notes[where] = nil
				render()
			end
		end)
	end

	local function close()
		if window.isOpen() then
			window.close()
			keys.Enabled = false
			ctx.hud.cover(nil)
			ctx.interact.window(nil)
		end
	end

	window = PassWindow.new({
		parent = me:WaitForChild("PlayerGui"),
		userId = me.UserId,
		title = "ACADEMIA VOXEL",
		onBuy = function()
			if sending then
				return
			end
			sending = true
			render()
			local ok, reply: any = pcall(function()
				return ctx.net:invoke("Subscribe", ctx.config.price)
			end)
			sending = false
			if ok and type(reply) == "table" then
				say("assinar", reply.message, reply.ok)
			else
				say("assinar", ctx.text("core.interact.error"), false)
			end
		end,
		onOffer = function()
			local ok, message = cash.buyAsync(DRINK)
			if message then
				say("energetico", message, ok)
			end
		end,
		onClose = close,
	})

	ctx.net:on("Desk", function()
		if window.isOpen() then
			return
		end
		notes = {}
		ctx.hud.cover(close)
		ctx.interact.window(close)
		keys.Enabled = true
		window.open()
		render()
		task.spawn(function()
			while window.isOpen() do
				task.wait(1) -- a mensalidade pode acabar com a janela aberta
				render()
			end
		end)
	end)
	me:GetAttributeChangedSignal(Rules.PASS):Connect(render)
	cash.onChanged(render)
	Keys.bind(keys, "FecharMensalidade", { Enum.KeyCode.ButtonB }, close)
	Keys.mount(keys)
	ctx.languageChanged:Connect(render)
	ctx.configChanged:Connect(render)
end

return Pass
