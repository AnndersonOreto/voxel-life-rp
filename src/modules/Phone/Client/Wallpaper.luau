--!strict
-- O papel de parede do celular: a cidade em blocos, só com retângulos (nenhuma imagem enviada). As
-- cores seguem a hora do jogo.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Style = require(ReplicatedStorage.Shared.Style)

local Wallpaper = {}

local MOUNTAINS = {
	0.02,
	0.05,
	0.09,
	0.14,
	0.19,
	0.17,
	0.13,
	0.1,
	0.12,
	0.16,
	0.2,
	0.22,
	0.18,
	0.13,
	0.08,
	0.05,
	0.03,
}
local CLOUDS = { { 0.05, 0.36, 70 }, { 0.12, 0.343, 40 }, { 0.7, 0.33, 62 }, { 0.4, 0.41, 50 } }
local CLOCK_BOTTOM = 168 -- na tela baixa (celular deitado), o sol e as nuvens ficam embaixo da hora
local LIT = 0.62 -- parte das janelas acesas fora do dia
local WINDOWS = 0.8 -- parte dos andares que tem janela

function Wallpaper.period(hour: number): string
	if hour >= 7 and hour < 17 then
		return "dia"
	end
	return if (hour >= 5.5 and hour < 7) or (hour >= 17 and hour < 19) then "tarde" else "noite"
end

-- Desenha na peça toda, de width x height. Devolve a função que troca as cores ("dia", "tarde" ou
-- "noite").
function Wallpaper.build(parent: Instance, width: number, height: number): (period: string) -> ()
	-- Sempre os mesmos números: a cidade não muda a cada vez que o celular abre.
	local seed = 7
	local function random(): number
		seed = (seed * 16807) % 2147483647
		return seed / 2147483647
	end
	local painted: { { item: Frame, color: (palette: any) -> Color3 } } = {}
	local windows: { { item: Frame, chance: number } } = {}
	local function block(x: number, y: number, w: number, h: number, color: (palette: any) -> Color3): Frame
		local item = Kit.box({
			BackgroundTransparency = 0,
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h),
		}, parent)
		table.insert(painted, { item = item, color = color })
		return item
	end
	local function named(name: string): (palette: any) -> Color3
		return function(palette: any): Color3
			return palette[name]
		end
	end

	local sky = Kit.box({
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0,
		Size = UDim2.fromScale(1, 1),
	}, parent)
	local gradient = Kit.make("UIGradient", { Rotation = 90 }, sky)
	local down = math.max(0, CLOCK_BOTTOM - height * 0.33)
	block(width * 0.62, height * 0.35 + down, 46, 46, named("sun"))
	for _, cloud in CLOUDS do
		block(width * cloud[1], height * cloud[2] + down, cloud[3], 10, named("cloud")).BackgroundTransparency = 0.25
	end

	local step = width / #MOUNTAINS
	for index, tall in MOUNTAINS do
		local h = math.round(height * tall / 8) * 8 + height * 0.1
		local x, y = (index - 1) * step - 0.5, height * 0.74 - h
		block(x, y, step + 1, h + height * 0.1, named("mountain"))
		if tall > 0.17 then
			block(x, y, step + 1, 12, named("snow"))
		end
	end

	local x = -6
	while x < width do
		local w, h = 26 + random() * 28, height * (0.1 + random() * 0.2)
		local y = height * 0.8 - h
		local tone = math.floor(random() * 4) + 1
		block(x, y, w, h + 4, function(palette: any): Color3
			return palette.buildings[tone]
		end)
		for a = x + 6, x + w - 7.01, 9 do
			for b = y + 8, height * 0.8 - 6.01, 12 do
				local chance = random()
				if chance < WINDOWS then
					table.insert(windows, { item = block(a, b, 4.5, 6, named("window")), chance = chance })
				end
			end
		end
		x += w + 2
	end

	block(0, height * 0.8, width, height * 0.2, named("ground"))
	for index = 0, 8 do
		local a, size = index * width / 8.3 + random() * 10 - 8, 12 + random() * 7
		block(a + size / 2 - 2, height * 0.8 - 6, 4, 10, named("trunk"))
		block(a, height * 0.8 - 6 - size, size, size, named("tree"))
	end

	local current = ""
	return function(period: string)
		if period == current then
			return
		end
		current = period
		local palette = (Style.Phone.wallpaper :: any)[period]
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, palette.sky[1]),
			ColorSequenceKeypoint.new(0.6, palette.sky[2]),
			ColorSequenceKeypoint.new(1, palette.sky[3]),
		})
		for _, one in painted do
			one.item.BackgroundColor3 = one.color(palette)
		end
		for _, window in windows do
			window.item.Visible = period == "dia" or window.chance < LIT
		end
	end
end

return Wallpaper
