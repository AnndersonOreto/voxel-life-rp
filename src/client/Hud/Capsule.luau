--!strict
-- A barra em cápsula da HUD: vida, fome, sede e, no carro, estado e gasolina.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Style = require(ReplicatedStorage.Shared.Style)

local DARK = Style.Colors.hud
local OUTLINE = Style.Colors.outline
local ROUND = UDim.new(1, 0)
local FILL_TIME = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function frame(props: { [string]: any }, parent: Instance): Frame
	local item: any = Instance.new("Frame")
	item.BorderSizePixel = 0
	for key, value in props do
		item[key] = value
	end
	item.Parent = parent
	return item
end

-- fromRight: enche a partir da direita. Devolve a função que muda o valor.
return function(
	parent: Instance,
	color: Color3,
	props: { [string]: any },
	fromRight: boolean?
): (fraction: number, mark: number?, tone: Color3?) -> ()
	local base: { [string]: any } = {
		BackgroundColor3 = color:Lerp(DARK, 0.74),
		BackgroundTransparency = 0.2,
	}
	for key, value in props do
		base[key] = value
	end
	local track = frame(base, parent)
	Style.corner(track, ROUND)
	local edge = Instance.new("UIStroke")
	edge.Color, edge.Thickness, edge.Transparency = OUTLINE, 1.5, 0.25
	edge.Parent = track
	local side = if fromRight then 1 else 0
	local fill = frame({
		Name = "Cheio",
		AnchorPoint = Vector2.new(side, 0),
		BackgroundColor3 = color,
		Position = UDim2.fromScale(side, 0),
	}, track)
	Style.corner(fill, ROUND)
	local line = frame({
		Name = "Risco",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = OUTLINE,
		BackgroundTransparency = 0.25,
		Size = UDim2.new(0, 2, 1, 0),
		ZIndex = 2,
		Visible = false,
	}, track)
	local shown: number? = nil
	return function(fraction: number, mark: number?, tone: Color3?)
		fill.BackgroundColor3 = tone or color
		track.BackgroundColor3 = (tone or color):Lerp(DARK, 0.74)
		if fraction ~= shown then
			local size = UDim2.fromScale(fraction, 1)
			if shown == nil then
				fill.Size = size
			else
				TweenService:Create(fill, FILL_TIME, { Size = size }):Play()
			end
			fill.Visible = fraction > 0
			shown = fraction
		end
		line.Visible = mark ~= nil
		if mark then
			line.Position = UDim2.fromScale(mark, 0)
		end
	end
end
