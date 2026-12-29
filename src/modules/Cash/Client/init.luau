--!strict
-- Runtime do Cash no cliente: o saldo na HUD e a janela da loja. O preço dos pacotes vem do
-- Roblox; quem cobra, entrega e soma é o servidor.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Keys = require(ReplicatedStorage.Shared.Core.Keys)
local Products = require(ReplicatedStorage.Shared.Products)
local Rules = require(ReplicatedStorage.Modules.Cash.Rules)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)
local Window = require(script.Window)

-- Para outros módulos venderem um item da loja na própria janela (a recepção da Academia):
--
--   Cash.offer("energetico")     -- { cash = 475, price = 25, off = false }, ou nil (carregando)
--   Cash.buyAsync("energetico")  -- (deu certo, mensagem no idioma do jogador)
--   Cash.balance()               -- 475, ou nil (carregando)
--   Cash.onChanged(fn)           -- o saldo ou o que está à venda mudou
local Cash = {}

-- Quanto esperar o servidor entregar antes de tirar o "Processando".
local DELIVERY_SECONDS = 30
local NOTE_SECONDS = 4

type State = { cash: number, off: { [string]: boolean } }

local state: State? = nil
local changed: () -> () = function() end
local open: () -> () = function() end
local listeners: { () -> () } = {}
local context: Types.Context
local sending = false -- um item indo para o servidor

function Cash.offer(id: string): { cash: number, price: number, off: boolean }?
	local item = Rules.item(id)
	if state == nil or item == nil then
		return nil
	end
	return { cash = state.cash, price = context.config[item.price], off = state.off[id] == true }
end

-- Quanto Cash o jogador tem (nil: ainda carregando).
function Cash.balance(): number?
	return if state then state.cash else nil
end

-- Sem mensagem: já havia uma compra a caminho.
function Cash.buyAsync(id: string): (boolean, string?)
	local item = Rules.item(id)
	if sending or item == nil then
		return false, nil
	end
	sending = true
	local ok, reply: any = pcall(function()
		return context.net:invoke("Buy", id, context.config[item.price])
	end)
	sending = false
	if ok and type(reply) == "table" then
		return reply.ok, reply.message
	end
	return false, context.text("core.interact.error")
end

function Cash.onChanged(fn: () -> ())
	table.insert(listeners, fn)
end

function Cash.init(ctx: Types.Context)
	context = ctx
	ctx.net:on("State", function(sent: any)
		state = sent
		changed()
		for _, fn in listeners do
			fn()
		end
	end)
	ctx.net:on("Open", function()
		open()
	end)
end

function Cash.start(ctx: Types.Context)
	local me = Players.LocalPlayer
	local cashSlot = ctx.hud.slot("cash")
	local prices: { [string]: number } = {} -- pacote -> Robux
	-- O pacote sendo comprado. paid: pagou, esperando o servidor.
	local buying: { key: string, paid: boolean }? = nil
	local window: any
	local keys = Keys.context("VoxelCash", { Enabled = false })

	local function number(amount: number): string
		return Text.number(ctx.language(), amount)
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
				info = ctx.text(`cash.item.{item.id}.info`, { minutes = config.kitWaitMinutes }),
				buy = if off
					then ctx.text("cash.window.off")
					else ctx.text("cash.window.buy", { price = number(price) }),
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
			local ok, message = Cash.buyAsync(Rules.ITEMS[index].id)
			if message then
				context.hud.sound(if ok then "concluido" else "erro")
				window.note(message, ok, NOTE_SECONDS)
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
			text = ctx.text("cash.hud", { amount = number(now.cash) }),
			onClick = function()
				open()
			end,
		})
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
