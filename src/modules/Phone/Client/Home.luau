--!strict
-- A tela inicial do celular: papel de parede, data, hora do jogo e os apps. Os quatro primeiros
-- ficam na faixa de baixo; os outros, em cima dela.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Phone = require(ReplicatedStorage.Shared.Core.Phone)
local Style = require(ReplicatedStorage.Shared.Style)
local Wallpaper = require(script.Parent.Wallpaper)

local Home = {}

local DOCK = 4
local TILE, CELL = 50, 62
local WHITE = Color3.new(1, 1, 1)

export type Home = { root: Frame, clock: (time: string, date: string, period: string) -> (), first: GuiObject? }

function Home.build(canvas: Instance, height: number, name: (key: string) -> string, open: (id: string) -> ()): Home
	local root = Kit.box({ Name = "Inicio", Size = UDim2.fromScale(1, 1) }, canvas)
	local wall = Kit.box({ Name = "Papel", Size = UDim2.fromScale(1, 1) }, root)
	local paint = Wallpaper.build(wall, Kit.WIDTH, height)

	local date = Kit.text(root, "", 15, {
		Position = UDim2.fromOffset(0, 64),
		TextColor3 = WHITE,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 2,
	})
	local clock = Kit.text(root, "", 64, {
		Position = UDim2.fromOffset(0, 80),
		TextColor3 = WHITE,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 2,
	})

	local first: GuiObject? = nil
	local function icon(app: Phone.App, parent: Instance, position: UDim2)
		local button: TextButton = Kit.make("TextButton", {
			BackgroundTransparency = 1,
			Name = app.id,
			Position = position,
			Size = UDim2.fromOffset(CELL, TILE + 19),
			Text = "",
			ZIndex = 3,
		}, parent)
		local tile = Kit.tile(button, app.icon, app.colors, TILE)
		tile.AnchorPoint = Vector2.new(0.5, 0)
		tile.Position = UDim2.fromScale(0.5, 0)
		Kit.text(button, name(app.name), 11, {
			Position = UDim2.fromOffset(0, TILE + 4),
			TextColor3 = WHITE,
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		button.Activated:Connect(function()
			open(app.id)
		end)
		first = first or button
	end

	local dock = Kit.box({
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.65,
		Name = "Faixa",
		Position = UDim2.new(0.5, 0, 1, -20),
		Size = UDim2.new(1, -22, 0, TILE + 41),
		ZIndex = 2,
	}, root)
	Style.corner(dock, UDim.new(0, 28))
	for index, app in Phone.apps() do
		if index <= DOCK then
			icon(app, dock, UDim2.fromOffset((index - 1) * CELL, 12))
		else
			local place = index - DOCK - 1
			local column, line = place % 4, place // 4
			icon(app, root, UDim2.new(0, 12 + column * CELL, 1, -192 - line * (TILE + 30)))
		end
	end

	return {
		root = root,
		clock = function(time: string, day: string, period: string)
			clock.Text, date.Text = time, day
			paint(period)
		end,
		first = first,
	}
end

return Home
