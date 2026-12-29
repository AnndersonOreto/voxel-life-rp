--!strict
-- As peças das janelas em forma de cartão (a mensalidade da Academia, os planos de saúde, o
-- prontuário): texto, placa, desenho em blocos e o botão que afunda.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Style = require(ReplicatedStorage.Shared.Style)

local Pieces = {}

local WHITE = Color3.new(1, 1, 1)

-- Um desenho em blocos, numa grade de 24 x 24: x, y, largura, altura e, no fim, true para um furo.
export type Block = { any }
Pieces.CROSS = { { 9, 2, 6, 20 }, { 2, 9, 20, 6 } } :: { Block }

function Pieces.make(className: string, props: { [string]: any }, parent: Instance?): any
	local instance: any = Instance.new(className)
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

function Pieces.label(props: { [string]: any }, parent: Instance): TextLabel
	local base: { [string]: any } = {
		AutoLocalize = false,
		BackgroundTransparency = 1,
		FontFace = Style.Font,
		TextColor3 = WHITE,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for key, value in props do
		base[key] = value
	end
	return Pieces.make("TextLabel", base, parent)
end

function Pieces.plate(
	name: string,
	color: Color3,
	position: UDim2,
	size: UDim2,
	corner: number,
	parent: Instance
): Frame
	local frame: Frame = Pieces.make("Frame", {
		Name = name,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Position = position,
		Size = size,
	}, parent)
	if corner > 0 then
		Style.corner(frame, UDim.new(0, corner))
	end
	return frame
end

-- hole: a cor dos furos (a do fundo).
function Pieces.blocks(
	list: { Block },
	color: Color3,
	hole: Color3,
	position: UDim2,
	size: number,
	parent: Instance
): Frame
	local holder: Frame = Pieces.make("Frame", {
		Name = "Icone",
		BackgroundTransparency = 1,
		Position = position,
		Size = UDim2.fromOffset(size, size),
	}, parent)
	for _, one in list do
		Pieces.plate(
			"Bloco",
			if one[5] then hole else color,
			UDim2.fromScale(one[1] / 24, one[2] / 24),
			UDim2.fromScale(one[3] / 24, one[4] / 24),
			0,
			holder
		)
	end
	return holder
end

-- Botão com a base escura, que afunda ao apertar. Devolve o botão e a função que muda o texto, as
-- cores (em cima, embaixo, base e letra) e se dá para apertar.
function Pieces.button(
	name: string,
	corner: number,
	base: number,
	textSize: number,
	hover: Color3,
	parent: Instance
): (TextButton, (value: string, look: { Color3 }, active: boolean) -> ())
	local button: TextButton = Pieces.make("TextButton", {
		Name = name,
		AutoButtonColor = false,
		AutoLocalize = false,
		BorderSizePixel = 0,
		Text = "",
	}, parent)
	Style.corner(button, UDim.new(0, corner))
	local cap = Pieces.plate("Tampa", WHITE, UDim2.new(), UDim2.new(1, 0, 1, -base), corner, button)
	local shade: UIGradient = Pieces.make("UIGradient", { Rotation = 90 }, cap)
	local text = Pieces.label({
		Name = "Texto",
		FontFace = Style.FontBold,
		Position = UDim2.fromOffset(6, 0),
		RichText = true,
		Size = UDim2.new(1, -12, 1, 0),
		TextSize = textSize,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, cap)
	button:GetPropertyChangedSignal("GuiState"):Connect(function()
		local now = button.GuiState
		cap.Position = UDim2.fromOffset(0, if now == Enum.GuiState.Press then base - 2 else 0)
		cap.BackgroundColor3 = if now == Enum.GuiState.Hover then hover else WHITE
	end)
	return button,
		function(value: string, look: { Color3 }, active: boolean)
			text.Text, text.TextColor3 = value, look[4]
			shade.Color = ColorSequence.new(look[1], look[2])
			button.BackgroundColor3 = look[3]
			button.Active, button.Interactable = active, active
		end
end

return Pieces
