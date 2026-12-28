--!strict
-- Runtime do Vip no cliente: a janela do /vip e o pedido de compra. O preço vem do Roblox, e quem
-- soma os dias é o servidor, quando o recibo da compra chega.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Keys = require(ReplicatedStorage.Shared.Core.Keys)
local Products = require(ReplicatedStorage.Shared.Products)
local Rules = require(ReplicatedStorage.Modules.Vip.Rules)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)
local Window = require(script.Window)

local Vip = {}

-- Quanto esperar o servidor entregar antes de tirar o "Processando".
local DELIVERY_SECONDS = 30

-- left: segundos que faltam (nil = não é VIP, 0 = sem fim); days: quantos uma compra soma.
type State = { left: number?, days: number }

local state: State? = nil
local stateAt = 0
local open: () -> () = function() end
local changed: () -> () = function() end

-- Este jogador é VIP agora? (Para outros módulos; quem decide de verdade é o servidor.)
function Vip.is(): boolean
	local left = state and state.left
	return left ~= nil and (left == 0 or left > os.time() - stateAt)
end

-- "VIP · 60 dias", embaixo do nome no Perfil do celular.
local function profileBadge(ctx: Types.Context)
	ctx.phone.section({
		app = "perfil",
		group = "topo",
		order = 1,
		draw = function(page: any, parent: any)
			local left = state and state.left
			if left and left > 0 then
				left -= os.time() - stateAt
				if left <= 0 then
					return -- venceu agora
				end
			end
			if left == nil then
				return
			end
			local time = ctx.text("vip.left.forever")
			if left > 0 then
				local key, count = Rules.left(left)
				time = ctx.plural(key, count)
			end
			page.text(parent, `VIP · {time}`, 12, {
				LayoutOrder = 9,
				TextColor3 = page.colors.vip,
				TextXAlignment = Enum.TextXAlignment.Center,
			})
		end,
	})
end

function Vip.init(ctx: Types.Context)
	if ctx.place ~= "lobby" then
		profileBadge(ctx)
	end
	ctx.net:on("State", function(sent: any)
		state, stateAt = sent, os.time()
		changed()
		ctx.phone.refresh("perfil")
	end)
	ctx.net:on("Open", function(sent: any)
		state, stateAt = sent, os.time()
		open()
	end)
end

function Vip.start(ctx: Types.Context)
	local me = Players.LocalPlayer
	local product = Products.id("vip")
	local price: number? = nil
	-- nil: parado; "asking": a tela do Roblox está aberta; "paid": pagou, esperando o servidor.
	local step: string? = nil
	local tries = 0
	local window: any
	local keys = Keys.context("VoxelVip", { Enabled = false })

	local function render()
		local now = state
		if now == nil or not window.isOpen() then
			return
		end
		local left = now.left
		if left and left > 0 then
			left -= os.time() - stateAt
			if left :: number <= 0 then
				left = nil
			end
		end
		local days, till, note
		if left == nil then
			days, note = ctx.text("vip.card.none"), ctx.text("vip.note.first")
		elseif left == 0 then
			days, note = ctx.text("vip.card.forever"), ctx.text("vip.note.forever")
		else
			local key, count = Rules.left(left)
			days = ctx.plural(key, count)
			till = DateTime.fromUnixTimestamp(os.time() + left)
				:FormatLocalTime(if ctx.language() == "en" then "MM/DD/YYYY" else "DD/MM/YYYY", "en-us")
			note = ctx.text("vip.note.more", { days = now.days, left = days })
		end
		local buy = ctx.text(if left == nil then "vip.buy.first" else "vip.buy.more", { days = now.days })
		local canBuy = product ~= nil and left ~= 0 and step == nil
		if product == nil then
			note = ctx.text("vip.note.unavailable")
		elseif step == "paid" then
			buy = ctx.text("vip.buy.wait")
		end
		window.render({
			name = me.DisplayName,
			days = days,
			till = till,
			buy = buy,
			price = if product and step ~= "paid" and left ~= 0 then price else nil,
			canBuy = canBuy,
			note = note,
			salary = Text.money(ctx.language(), ctx.config.salary),
		})
	end

	local function closeWindow()
		if window.isOpen() then
			window.close()
			keys.Enabled = false
			ctx.hud.cover(nil)
		end
	end

	-- O preço pode mudar por região: vale o que o Roblox disser para este jogador.
	local function readPrice()
		if product == nil or price then
			return
		end
		local ok, info: any = pcall(function()
			return MarketplaceService:GetProductInfoAsync(product, Enum.InfoType.Product)
		end)
		if ok and type(info) == "table" then
			price = info.PriceInRobux
			render()
		else
			ctx.log:warn("não deu para ler o preço do VIP: %s", tostring(info))
		end
	end

	window = Window.new({
		parent = me:WaitForChild("PlayerGui"),
		text = ctx.text,
		onBuy = function()
			if product and step == nil then
				step = "asking"
				render()
				local ok, problem = pcall(function()
					MarketplaceService:PromptProductPurchase(me, product)
				end)
				if not ok then
					ctx.log:warn("a tela de compra não abriu: %s", tostring(problem))
					step = nil
					render()
				end
			end
		end,
		onClose = closeWindow,
	})

	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number, id: number, bought: boolean)
		if userId ~= me.UserId or id ~= product then
			return
		end
		tries += 1
		local mine = tries
		-- O recibo pode chegar ao servidor antes deste aviso: aí os dias já mudaram na tela.
		step = if bought and step == "asking" then "paid" else nil
		render()
		task.delay(DELIVERY_SECONDS, function()
			if step == "paid" and tries == mine then
				step = nil
				render()
			end
		end)
	end)

	open = function()
		if not window.isOpen() then
			ctx.hud.cover(closeWindow)
			keys.Enabled = true
			window.open()
		end
		render()
		task.spawn(readPrice)
	end
	changed = function()
		if step then
			step = nil
		end
		render()
	end

	Keys.bind(keys, "FecharVip", { Enum.KeyCode.ButtonB }, closeWindow)
	Keys.mount(keys)
	ctx.languageChanged:Connect(render)
end

return Vip
