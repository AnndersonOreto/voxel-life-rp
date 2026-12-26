--!strict
-- O quadrado de um item, igual na janela do inventário e na barra da HUD: linha fina, canto
-- levemente arredondado e uma abertura em cima, onde fica a quantidade.
--
--   local border = Slot.border(button, 6)
--   border(Color3.new(1, 1, 1), 0.7)  -- cor e transparência da linha
--
-- Uma linha do Roblox não tem abertura, então ela é desenhada em três recortes do quadrado.

local Slot = {}

local FROM, TO, TOP = 0.15, 0.44, 0.13 -- a abertura, em partes do lado
local CLIPS = {
	{ 0, 0, FROM, TOP },
	{ 0, TOP, TO, 1 - TOP },
	{ TO, 0, 1 - TO, 1 },
}

-- Onde a quantidade fica (AnchorPoint 0, 0.5).
Slot.AMOUNT = UDim2.fromScale(FROM + 0.02, 0.02)

function Slot.border(parent: GuiObject, radius: number, thickness: number?): (color: Color3, transparency: number) -> ()
	local strokes: { UIStroke } = {}
	for _, clip in CLIPS do
		local x, y, width, height = clip[1], clip[2], clip[3], clip[4]
		local window = Instance.new("Frame")
		window.Name = "Linha"
		window.BackgroundTransparency = 1
		window.ClipsDescendants = true
		-- Um ponto de folga para fora: em telas pequenas o arredondamento comeria a linha.
		local left, top = if x == 0 then 1 else 0, if y == 0 then 1 else 0
		local wide = left + (if x + width == 1 then 1 else 0)
		local tall = top + (if y + height == 1 then 1 else 0)
		window.Position = UDim2.new(x, -left, y, -top)
		window.Size = UDim2.new(width, wide, height, tall)
		local whole = Instance.new("Frame")
		whole.BackgroundTransparency = 1
		whole.Position = UDim2.new(-x / width, left + x / width * wide, -y / height, top + y / height * tall)
		whole.Size = UDim2.new(1 / width, -wide / width, 1 / height, -tall / height)
		whole.Parent = window
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, radius)
		corner.Parent = whole
		local stroke = Instance.new("UIStroke")
		stroke.BorderStrokePosition = Enum.BorderStrokePosition.Inner
		stroke.Thickness = thickness or 1
		stroke.Parent = whole
		table.insert(strokes, stroke)
		window.Parent = parent
	end
	return function(color: Color3, transparency: number)
		for _, stroke in strokes do
			stroke.Color = color
			stroke.Transparency = transparency
		end
	end
end

return Slot
