--!strict
-- O app Banco do celular: saldo, transferência, extrato e o caixa eletrônico mais perto. Sacar e
-- depositar é no caixa ou na agência.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.Eco.Rules)
local Style = require(ReplicatedStorage.Shared.Style)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Transfer = require(script.Parent.Transfer)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local App = {}

local C = Style.Phone
local FEW = 4 -- linhas do extrato antes do "Ver mais"
local METERS = 0.28 -- um stud
local NEAR_SECONDS = 0.5
local KEEP_SECONDS = 120 -- os caixas quase nunca mudam de lugar

-- Devolve a função que atualiza o app quando o dinheiro muda.
function App.register(ctx: Types.Context, state: () -> Rules.Money?): () -> ()
	local me = Players.LocalPlayer
	local transfer = Transfer.new(ctx, state)
	local all = false
	local machines: { Rules.Machine } = {}
	local askedAt = -math.huge

	local function ask()
		if os.clock() - askedAt < KEEP_SECONDS then
			return
		end
		askedAt = os.clock()
		task.spawn(function()
			local ok, list = pcall(function()
				return ctx.net:invoke("Machines")
			end)
			if ok and type(list) == "table" then
				machines = list
			else
				askedAt = -math.huge
			end
		end)
	end

	ctx.phone.toggled:Connect(function(open: boolean)
		if not open then
			all = false
			transfer.reset()
		end
	end)
	ctx.phone.app({
		id = "banco",
		name = "eco.app",
		icon = "banco",
		colors = C.bank,
		order = 30,
		draw = function(page: any)
			if page.entered then
				transfer.reset()
			end
			if transfer.draw(page) then
				return
			end
			local now: Rules.Money = state() or { bank = 0, wallet = 0, history = {} }
			local language = ctx.language()
			page.title(ctx.text("eco.app"))

			local top = page.card({ colors = C.bank, pad = 13 })
			page.text(top, ctx.text("eco.app.balance"), 12, {
				FontFace = Style.Font,
				LayoutOrder = 1,
				TextColor3 = C.card,
				TextTransparency = 0.15,
			})
			page.text(top, Text.money(language, now.bank), 31, {
				FontFace = Style.FontBlack,
				LayoutOrder = 2,
				TextColor3 = C.card,
			})
			page.row(top, "", "Voxel Bank", { dark = true, height = 30 })
			page.button(ctx.text("eco.app.transfer"), C.bank, function()
				transfer.open(page)
			end)

			local list = page.card()
			if #now.history == 0 then
				page.row(list, ctx.text("eco.app.empty"), "")
			end
			for index, entry in now.history do
				if index > FEW and not all then
					break
				end
				page.row(
					list,
					ctx.text(entry.key, entry.args),
					(if entry.n > 0 and not entry.move then "+" else "") .. Text.money(language, entry.n),
					{ plain = true, color = if entry.n > 0 and not entry.move then C.good else C.ink }
				)
			end
			if #now.history > FEW and not all then
				page.link(list, ctx.text("eco.app.more"), C.bank[2], function()
					all = true
					page.refresh()
				end)
			end

			local near = page.card()
			local title = ctx.text("eco.app.near")
			local set = page.item(near, "pino", C.bank[2], title, ctx.text("eco.app.near.none"))
			ask()
			page.every(NEAR_SECONDS, function()
				local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
				if root == nil or not root:IsA("BasePart") then
					return
				end
				local machine, studs = Rules.nearest(machines, root.Position)
				if machine then
					set(
						title,
						ctx.text("eco.app.near.at", {
							place = ctx.text(`eco.place.{machine.place or "other"}`),
							meters = math.max(1, math.round(studs * METERS)),
						})
					)
				end
			end)
		end,
	})
	return function()
		if not transfer.typing() then
			ctx.phone.refresh("banco")
		end
	end
end

return App
