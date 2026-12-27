--!strict
-- O valor no painel do Tesouro, no saguão da Prefeitura, no idioma de quem lê. A tela é uma peça
-- do servidor com o valor num atributo.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.Eco.Rules)
local Style = require(ReplicatedStorage.Shared.Style)

local Treasury = {}

export type Options = {
	text: (key: string, args: { [string]: any }?) -> string,
	money: (amount: number) -> string,
	languageChanged: any,
}

local function row(face: SurfaceGui, name: string, y: number, height: number, font: Font, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0.03, y)
	label.Size = UDim2.fromScale(0.94, height)
	label.FontFace = font
	label.TextColor3 = color
	label.TextScaled = true
	label.TextWrapped = true
	label.Parent = face
	return label
end

function Treasury.start(options: Options)
	local refreshers: { [Instance]: () -> () } = {}

	local function added(screen: Instance)
		local face = Instance.new("SurfaceGui")
		face.Name = "Valor"
		face.Face = Enum.NormalId.Back -- o ponto olha para o quadro: as costas da peça olham para ele
		face.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		face.PixelsPerStud = 50
		face.LightInfluence = 0
		face.MaxDistance = 150
		local value = row(face, "Quanto", 0.12, 0.44, Style.FontBold, Style.Colors.money)
		local caption = row(face, "Legenda", 0.66, 0.16, Style.Font, Style.Colors.text)
		local function refresh()
			local amount = screen:GetAttribute(Rules.TREASURY_VALUE)
			value.Text = if type(amount) == "number" then options.money(amount) else "…"
			caption.Text = options.text("eco.treasury.caption")
		end
		refreshers[screen] = refresh
		screen:GetAttributeChangedSignal(Rules.TREASURY_VALUE):Connect(refresh)
		refresh()
		face.Parent = screen
	end

	CollectionService:GetInstanceAddedSignal(Rules.TREASURY_TAG):Connect(added)
	CollectionService:GetInstanceRemovedSignal(Rules.TREASURY_TAG):Connect(function(screen: Instance)
		refreshers[screen] = nil
	end)
	for _, screen in CollectionService:GetTagged(Rules.TREASURY_TAG) do
		added(screen)
	end
	options.languageChanged:Connect(function()
		for _, refresh in refreshers do
			refresh()
		end
	end)
end

return Treasury
