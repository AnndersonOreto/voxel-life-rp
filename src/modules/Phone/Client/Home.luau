--!strict
-- A tela inicial do celular: papel de parede, data, hora do jogo e os apps, numa faixa de vidro
-- embaixo, quatro por linha. A bolinha vermelha é o ctx.phone.badge do app.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Phone = require(ReplicatedStorage.Shared.Core.Phone)
local Style = require(ReplicatedStorage.Shared.Style)
local Wallpaper = require(script.Parent.Wallpaper)

local Home = {}

local COLUMNS = 4
local TILE, CELL, LINE = 50, 61, 77
local WHITE = Color3.new(1, 1, 1)

export type Home = {
	root: Frame,
	clock: (time: string, date: string, period: string) -> (),
	badges: () -> (), -- escreve as bolinhas de novo
	first: GuiObject?,
}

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
	local tiles: { [string]: Frame } = {}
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
		tiles[app.id] = tile
		Kit.text(button, name(app.name), 10.5, {
			Position = UDim2.fromOffset(-2, TILE + 4),
			Size = UDim2.new(1, 4, 0, 13),
			TextColor3 = WHITE,
			TextStrokeColor3 = Color3.new(0, 0, 0),
			TextStrokeTransparency = 0.55, -- os prédios claros do fundo apagavam o nome
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		Kit.press(button, function()
			open(app.id)
		end)
		first = first or button
	end

	local apps = Phone.apps()
	local dock = Kit.box({
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.65,
		Name = "Faixa",
		Position = UDim2.new(0.5, 0, 1, -20),
		Size = UDim2.new(1, -22, 0, math.ceil(#apps / COLUMNS) * LINE + 16),
		ZIndex = 2,
	}, root)
	Style.corner(dock, UDim.new(0, 28))
	for index, app in apps do
		local column, line = (index - 1) % COLUMNS, (index - 1) // COLUMNS
		icon(app, dock, UDim2.fromOffset(2 + column * CELL, 13 + line * LINE))
	end
	local function badges()
		for id, tile in tiles do
			local old = tile:FindFirstChild("Contador")
			if old then
				old:Destroy()
			end
			local count = Phone.badges[id]
			if count then
				local label = Kit.count(tile, count, Style.Phone.badge, 18)
				label.AnchorPoint = Vector2.new(1, 0)
				label.Position = UDim2.new(1, 6, 0, -6)
				label.ZIndex = 5
			end
		end
	end
	badges()

	return {
		root = root,
		badges = badges,
		clock = function(time: string, day: string, period: string)
			clock.Text, date.Text = time, day
			paint(period)
		end,
		first = first,
	}
end

return Home
