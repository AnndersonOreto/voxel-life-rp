--!strict
-- O balcão dos planos no cliente: abre a janela, diz o que ela mostra e manda os pedidos. Quem cobra e
-- confere tudo é o servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Keys = require(ReplicatedStorage.Shared.Core.Keys)
local PlansWindow = require(script.Parent.PlansWindow)
local Rules = require(ReplicatedStorage.Modules.Hospital.Rules)
local Style = require(ReplicatedStorage.Shared.Style)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Plans = {}

local NOTE_SECONDS = 5

type Note = { text: string, look: string }

-- have(): o plano do jogador e quantos usos sobram. Devolve { render, close }.
function Plans.start(ctx: Types.Context, have: () -> (string, number)): { render: () -> (), close: () -> () }
	local cash = ctx.getModule("Cash")
	local keys = Keys.context("VoxelPlanos", { Enabled = false })
	local window: any
	local sending = false
	local notes: { [string]: Note? } = {}

	local function render()
		if not window.isOpen() then
			return
		end
		local config: any = ctx.config
		local language = ctx.language()
		local plan, uses = have()
		local cards: { PlansWindow.Card } = {}
		for index, one in Rules.PLANS do
			local id = one.id
			local mine = plan == id
			local cut: number = config[`{id}Seconds`]
			local most = math.max(config[`{id}Uses`], if mine then uses else 0)
			local refusal = Rules.refusal(plan, id)
			local price = if one.pays == "cash"
				then `₡{Text.number(language, config[`{id}Price`])} Cash`
				else Text.money(language, config[`{id}Price`])
			local note
			if mine then
				note = ctx.text("hospital.window.again")
			elseif refusal then
				note = ""
			elseif plan ~= "" then
				note = ctx.plural("hospital.window.swap", uses)
			elseif one.pays == "cash" then
				local balance = cash.balance()
				note = if balance
					then ctx.text("hospital.window.cash", { amount = Text.number(language, balance) })
					else ""
			else
				note = ctx.text("hospital.window.bank")
			end
			local said = notes[id]
			cards[index] = {
				title = ctx.text(`hospital.window.plan.{id}`),
				big = if mine
					then ctx.text("hospital.window.left", { uses = uses, most = most })
					else ctx.text("hospital.window.uses", { uses = most }),
				uses = if mine then uses else most,
				most = most,
				bill = ctx.text("hospital.window.bill"),
				time = ctx.text("hospital.window.time", { seconds = cut }),
				change = ctx.text("hospital.window.time.change", {
					from = Text.clock(config.bedSeconds),
					to = Text.clock(
						Rules.seconds(config.bedSeconds, config.leastSeconds, { { id = id, seconds = cut } })
					),
				}),
				buy = if mine
					then ctx.text("hospital.window.have")
					elseif refusal then ctx.text("hospital.window.covered")
					else `{ctx.text("hospital.window.buy")}  <font weight="900">{price}</font>`,
				canBuy = refusal == nil and not sending,
				note = if said then said.text else note,
				look = if said then said.look else nil,
			}
		end
		local color = `#{Style.Hospital.bad:ToHex()}`
		local hint = ctx.text("hospital.window.none", {
			bill = Text.money(language, config.bill),
			time = Text.clock(config.bedSeconds),
		})
		window.render(cards, (string.gsub(hint, "%*(.-)%*", `<font color="{color}">%1</font>`)))
	end

	local function close()
		if window.isOpen() then
			window.close()
			keys.Enabled = false
			ctx.hud.cover(nil)
			ctx.interact.window(nil)
		end
	end

	window = PlansWindow.new({
		parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
		onClose = close,
		onBuy = function(id: string)
			if sending then
				return
			end
			sending = true
			render()
			local ok, reply: any = pcall(function()
				return ctx.net:invoke("Buy", id, (ctx.config :: any)[`{id}Price`])
			end)
			sending = false
			local good = ok and type(reply) == "table"
			local note: Note = {
				text = if good then reply.message else ctx.text("core.interact.error"),
				look = if good and reply.ok then "bom" else "ruim",
			}
			notes[id] = note
			ctx.hud.sound(if note.look == "bom" then "concluido" else "erro")
			render()
			task.delay(NOTE_SECONDS, function()
				if notes[id] == note then
					notes[id] = nil
					render()
				end
			end)
		end,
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
	end)
	cash.onChanged(render)
	Keys.bind(keys, "FecharPlanos", { Enum.KeyCode.ButtonB }, close)
	Keys.mount(keys)
	ctx.languageChanged:Connect(render)
	ctx.configChanged:Connect(render)
	return { render = render, close = close }
end

return Plans
