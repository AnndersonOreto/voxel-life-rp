--!strict
-- Runtime do Shop no servidor: cobra, entrega e diz onde fica cada prateleira.
--
-- Uma compra confere tudo e só então cobra e entrega, sem esperar nada no meio. Paga com a carteira;
-- se ela não tem tudo, com o cartão do banco (nunca um pouco de cada).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Catalog = require(ReplicatedStorage.Modules.Shop.Catalog)
local Layout = require(ReplicatedStorage.Modules.Shop.Layout)
local Prices = require(script.Prices)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Shop = {}

local KIND = "prateleira"
local REFRESH_SECONDS = 60 -- de quanto em quanto tempo olha o que a staff mudou em outra cidade
local OFFSET = CFrame.new(0, 1.4, -1.2) -- o botão, do ponto para perto da frente do móvel

local context: Types.Context
local eco: any
local inventory: any
local prices: any
local folder: Folder? = nil
local shelves: { [string]: Part } = {} -- id do ponto -> o bloco no lugar do móvel

-- O que mexe no Roblox de verdade (os testes trocam).
Shop.services = {
	store = nil :: any,
	floor = function(position: Vector3): number
		local ignore: { Instance } = { folder :: any }
		for _, player in Players:GetPlayers() do
			if player.Character then
				table.insert(ignore, player.Character)
			end
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = ignore
		params.RespectCanCollide = true
		local hit = workspace:Raycast(position, Vector3.new(0, -14, 0), params)
		return if hit then hit.Position.Y else position.Y - 3
	end,
}

local function nameOf(player: any, id: string): string
	return context.text(`inventory.item.{id}`, nil, player)
end

local function money(player: any, amount: number): string
	return Text.money(context.language(player), amount)
end

-- Compra uma unidade. Devolve (deu certo, chave de texto, valores).
function Shop.buy(player: any, id: string): (boolean, string, { [string]: any }?)
	local now = eco.get(player)
	if now == nil then
		return false, "shop.err.loading", nil
	elseif prices.isOff(id) then
		return false, "shop.err.off", nil
	elseif inventory.room(player, id) < 1 then
		return false, "shop.err.full", nil
	end
	local price = prices.priceOf(id)
	-- Com a conta congelada pela staff, o cartão não passa.
	local account = if now.wallet >= price
		then "wallet"
		elseif now.bank >= price and not eco.frozen(player) then "bank"
		else nil
	if account == nil then
		return false, "shop.err.poor", { item = nameOf(player, id), price = money(player, price) }
	elseif not eco.take(player, account, price, "shop.entry.buy", { item = nameOf(player, id) }) then
		return false, "shop.err.loading", nil
	end
	inventory.give(player, id, 1)
	return true, `shop.bought.{account}`, { item = nameOf(player, id), price = money(player, price) }
end

-- As prateleiras ----------------------------------------------------------------------------

local function describe(shelf: Part, id: string)
	shelf:SetAttribute(Layout.PRODUCT, id)
	shelf:SetAttribute(Layout.PRICE, prices.priceOf(id))
	shelf:SetAttribute(Layout.OFF, prices.isOff(id))
end

-- O bloco invisível que segura quem encosta no móvel (desenhado em cada cliente).
local function place(marker: any)
	local shelf = shelves[marker.id]
	if shelf == nil then
		local part = Instance.new("Part")
		part.Name = marker.id
		part.Anchored = true
		part.Transparency = 1
		part.CastShadow = false
		part.Size = Layout.SIZE
		CollectionService:AddTag(part, Layout.TAG)
		shelves[marker.id] = part
		shelf = part
	end
	local base = Layout.base(marker.part.CFrame, Shop.services.floor(marker.part.Position))
	shelf.CFrame = base * CFrame.new(0, Layout.SIZE.Y / 2, 0)
	describe(shelf, marker.fields.produto)
	shelf.Parent = folder
end

local function remove(marker: any)
	local shelf = shelves[marker.id]
	if shelf then
		shelves[marker.id] = nil
		shelf:Destroy()
	end
end

-- Um preço mudou: na placa e no botão.
local function refresh()
	for _, marker in context.markers.get(KIND) do
		local shelf = shelves[marker.id]
		if shelf then
			describe(shelf, marker.fields.produto)
		end
	end
	context.interact.refresh(KIND)
end

-- Staff ---------------------------------------------------------------------------------

local function changeAsync(call: any, change: any, key: string)
	local id = call.args.item
	local ok, problem = prices.setAsync(id, change)
	if not ok then
		context.log:warn("a loja não mudou: %s", tostring(problem))
		call.fail("shop.err.save")
		return
	end
	refresh()
	call.ok(key, { item = nameOf(call.player, id), price = money(call.player, prices.priceOf(id)) })
end

local function registerCommands(commands: any)
	commands.on("shop list", function(call)
		call.reply("shop.list")
		for _, id in Catalog.ids() do
			call.reply(if prices.isOff(id) then "shop.list.off" else "shop.list.line", {
				id = id,
				item = nameOf(call.player, id),
				price = money(call.player, prices.priceOf(id)),
			})
		end
	end)
	commands.on("shop price", function(call)
		changeAsync(call, { price = call.args.amount }, "shop.staff.price")
	end)
	commands.on("shop enable", function(call)
		changeAsync(call, { off = false }, "shop.staff.on")
	end)
	commands.on("shop disable", function(call)
		changeAsync(call, { off = true }, "shop.staff.off")
	end)
end

-- Início ---------------------------------------------------------------------------------

function Shop.init(ctx: Types.Context)
	context = ctx
	eco = ctx.getModule("Eco")
	inventory = ctx.getModule("Inventory")
	prices = Prices.new(Shop.services.store)
	registerCommands(ctx.commands)
	ctx.interact.on(KIND, {
		style = "botao",
		color = "comercio",
		action = "shop.action",
		hold = ctx.config.holdSeconds,
		label = true,
		reach = 6,
		offset = OFFSET,
		view = function(fields)
			local id = fields.produto
			if id == nil then
				return {} -- só para mostrar o tipo do ponto, no /pontos edit
			end
			return {
				args = { item = `@inventory.item.{id}`, price = prices.priceOf(id) },
				active = not prices.isOff(id),
			}
		end,
		use = function(player, marker)
			local _, key, args = Shop.buy(player, marker.fields.produto)
			ctx.hud.label(player, "baixo", key, args, { seconds = 2.5 })
			return nil
		end,
	})
end

function Shop.start(ctx: Types.Context)
	local home = Instance.new("Folder")
	home.Name = "Prateleiras"
	home.Parent = workspace
	folder = home
	for _, marker in ctx.markers.get(KIND) do
		place(marker)
	end
	ctx.markers.onAdded(place)
	ctx.markers.onRemoved(remove)
	ctx.markers.onChanged(place)
	while true do
		local changed, problem = prices.loadAsync()
		if problem then
			ctx.log:warn("não deu para ler os preços das lojas: %s", problem)
		elseif changed then
			refresh()
		end
		task.wait(REFRESH_SECONDS)
	end
end

return Shop
