--!strict
-- Runtime do Shop no cliente: desenha as prateleiras que estão perto. O servidor só diz onde cada
-- uma fica, o produto e o preço (veja Shared/Layout).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layout = require(ReplicatedStorage.Modules.Shop.Layout)
local Shelf = require(script.Shelf)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Shop = {}

local SHOW_STUDS = 110
local HIDE_STUDS = 130
local STEP_SECONDS = 0.1

function Shop.start(ctx: Types.Context)
	local world = Instance.new("Folder")
	world.Name = "PrateleirasDesenhadas"
	world.Parent = workspace
	local shown: { [BasePart]: Model } = {}
	local watched: { [BasePart]: { RBXScriptConnection } } = {}

	local function clear(part: BasePart)
		if shown[part] then
			shown[part]:Destroy()
			shown[part] = nil
		end
	end

	local function draw(part: BasePart)
		local id = part:GetAttribute(Layout.PRODUCT)
		local off = part:GetAttribute(Layout.OFF) == true
		shown[part] = Shelf.build(id, part.CFrame * CFrame.new(0, -part.Size.Y / 2, 0), {
			name = ctx.text(`inventory.item.{id}`),
			price = if off
				then ctx.text("shop.shelf.off")
				else Text.money(ctx.language(), part:GetAttribute(Layout.PRICE) or 0),
			empty = off,
		}, world)
	end

	local function add(part: Instance)
		if part:IsA("BasePart") and watched[part] == nil then
			-- Mudou o produto, o preço ou o lugar: o laço desenha de novo.
			watched[part] = {
				part.AttributeChanged:Connect(function()
					clear(part)
				end),
				part:GetPropertyChangedSignal("CFrame"):Connect(function()
					clear(part)
				end),
			}
		end
	end
	local function forget(part: Instance)
		for _, connection in watched[part :: BasePart] or {} do
			connection:Disconnect()
		end
		watched[part :: BasePart] = nil
		clear(part :: BasePart)
	end
	CollectionService:GetInstanceAddedSignal(Layout.TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Layout.TAG):Connect(forget)
	for _, part in CollectionService:GetTagged(Layout.TAG) do
		add(part)
	end
	ctx.languageChanged:Connect(function()
		for part in table.clone(shown) do
			clear(part)
		end
	end)

	-- Uma prateleira por passo, a mais perto primeiro, para não travar ao chegar numa loja.
	while true do
		task.wait(STEP_SECONDS)
		local camera = workspace.CurrentCamera
		if camera == nil then
			continue
		end
		local eye = camera.CFrame.Position
		local nearest: BasePart?, best = nil, SHOW_STUDS
		for part in watched do
			local distance = (part.Position - eye).Magnitude
			if shown[part] and distance > HIDE_STUDS then
				clear(part)
			elseif shown[part] == nil and distance < best then
				nearest, best = part, distance
			end
		end
		if nearest then
			draw(nearest)
		end
	end
end

return Shop
