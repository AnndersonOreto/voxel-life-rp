--!strict
-- Runtime do Cash no cliente: o saldo e o tempo do Energético na HUD, e a janela da loja. O preço
-- dos pacotes vem do Roblox; quem cobra, entrega e soma é o servidor.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Keys = require(ReplicatedStorage.Shared.Core.Keys)
local Products = require(ReplicatedStorage.Shared.Products)
local Rules = require(ReplicatedStorage.Modules.Cash.Rules)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)
local Window = require(script.Window)

local Cash = {}

-- Quanto esperar o servidor entregar antes de tirar o "Processando".
local DELIVERY_SECONDS = 30
local NOTE_SECONDS = 4

type State = { cash: number, effects: { [string]: number }, off: { [string]: boolean } }

local state: State? = nil
local stateAt = 0
local changed: () -> () = function() end
local open: () -> () = function() end

function Cash.init(ctx: Types.Context)
	ctx.net:on("State", function(sent: any)
		state, stateAt = sent, os.clock()
		changed()
	end)
	ctx.net:on("Open", function()
		open()
	end)
end

function Cash.start(ctx: Types.Context)
	local me = Players.LocalPlayer
	local cashSlot, effectSlot = ctx.hud.slot("cash"), ctx.hud.slot("efeitos")
	local prices: { [string]: number } = {} -- pacote -> Robux
	-- O pacote sendo comprado. paid: pagou, esperando o servidor.
	local buying: { key: string, paid: boolean }? = nil
	local sending = false -- um item indo para o servidor
	local window: any
	local keys = Keys.context("VoxelCash", { Enabled = false })

	local function number(amount: number): string
		return Text.number(ctx.language(), amount)
	end

	-- Devolve true enquanto algum efeito corre.
	local function drawEffects(): boolean
		local list = {}
		for _, item in Rules.ITEMS do
			local left = if state then state.effects[item.id] else nil
			if left then
				left -= os.clock() - stateAt
				if left > 0 then
					table.insert(list, { icon = item.id, text = Rules.clock(left) })
				end
			end
		end
		if #list > 0 then
			effectSlot.set({ list = list })
		else
			effectSlot.clear()
		end
		return #list > 0
	end

	local function render()
		local now = state
		if now == nil or not window.isOpen() then
			return
		end
		local config = ctx.config
		local items, packs = {}, {}
		for index, item in Rules.ITEMS do
			local price = config[item.price]
			local off = now.off[item.id] == true
			items[index] = {
				name = ctx.text(`cash.item.{item.id}`),
				info = ctx.text(`cash.item.{item.id}.info`, {
					times = config.energeticoTimes,
					minutes = if item.id == "energetico" then config.energeticoMinutes else config.kitWaitMinutes,
				}),
				buy = ctx.text(if off then "cash.window.off" else "cash.window.buy"),
				price = if off then "" else number(price),
				-- Sem saldo o botão fica apagado, mas o toque ainda diz quanto falta.
				lit = not off and now.cash >= price,
				active = not off,
			}
		end
		for index, pack in Rules.PACKS do
			local price = prices[pack.key]
			local waiting = buying ~= nil and buying.key == pack.key and buying.paid
			packs[index] = {
				name = ctx.text("cash.window.pack", { amount = number(pack.amount) }),
				-- U+E002 é o símbolo do Robux nas fontes do Roblox.
				price = if waiting
					then ctx.text("cash.window.wait")
					elseif Products.id(pack.key) == nil then ctx.text("cash.window.off")
					elseif price then `{utf8.char(0xE002)} {number(price)}`
					else "...",
				active = buying == nil and Products.id(pack.key) ~= nil,
			}
		end
		window.render({
			title = ctx.text("cash.window.title"),
			cash = number(now.cash),
			items = items,
			packs = packs,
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
	local function readPrices()
		for _, pack in Rules.PACKS do
			local product = Products.id(pack.key)
			if product and prices[pack.key] == nil then
				task.spawn(function()
					local ok, info: any = pcall(function()
						return MarketplaceService:GetProductInfoAsync(product, Enum.InfoType.Product)
					end)
					if ok and type(info) == "table" and info.PriceInRobux then
						prices[pack.key] = info.PriceInRobux
						render()
					else
						ctx.log:warn("não deu para ler o preço de %s: %s", pack.key, tostring(info))
					end
				end)
			end
		end
	end

	window = Window.new({
		parent = me:WaitForChild("PlayerGui"),
		onItem = function(index: number)
			local item = Rules.ITEMS[index]
			if sending then
				return
			end
			sending = true
			local ok, reply = pcall(function()
				return ctx.net:invoke("Buy", item.id, ctx.config[item.price])
			end)
			sending = false
			if ok and type(reply) == "table" then
				window.note(reply.message, reply.ok, NOTE_SECONDS)
			else
				window.note(ctx.text("core.interact.error"), false, NOTE_SECONDS)
			end
		end,
		onPack = function(index: number)
			local key = Rules.PACKS[index].key
			local product = Products.id(key)
			if product == nil or buying then
				return
			end
			buying = { key = key, paid = false }
			render()
			local ok, problem = pcall(function()
				MarketplaceService:PromptProductPurchase(me, product)
			end)
			if not ok then
				ctx.log:warn("a tela de compra não abriu: %s", tostring(problem))
				buying = nil
				render()
			end
		end,
		onClose = closeWindow,
	})

	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId: number, id: number, bought: boolean)
		local current = buying
		-- O recibo pode chegar ao servidor antes deste aviso: aí o saldo já mudou, e buying é nil.
		if userId ~= me.UserId or current == nil or id ~= Products.id(current.key) then
			return
		end
		if bought then
			current.paid = true
			task.delay(DELIVERY_SECONDS, function()
				if buying == current then
					buying = nil
					render()
				end
			end)
		else
			buying = nil
		end
		render()
	end)

	open = function()
		if state == nil then
			ctx.hud.label("baixo", ctx.text("cash.err.loading"), { seconds = NOTE_SECONDS })
			return
		end
		if not window.isOpen() then
			ctx.hud.cover(closeWindow)
			keys.Enabled = true
			window.open()
		end
		render()
		readPrices()
	end

	local ticking = false
	local lastCash: number? = nil
	changed = function()
		local now = state
		if now == nil then
			return
		end
		if now.cash ~= lastCash then
			lastCash = now.cash
			buying = nil
		end
		cashSlot.set({
			text = number(now.cash),
			onClick = function()
				open()
			end,
		})
		if drawEffects() and not ticking then
			ticking = true
			task.spawn(function()
				repeat
					task.wait(1)
				until not drawEffects()
				ticking = false
			end)
		end
		render()
	end

	Keys.bind(keys, "FecharCash", { Enum.KeyCode.ButtonB }, closeWindow)
	Keys.mount(keys)
	ctx.languageChanged:Connect(function()
		changed()
	end)
	ctx.configChanged:Connect(render)
	changed()
end

return Cash
