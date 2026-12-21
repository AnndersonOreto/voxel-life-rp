--!strict
-- Guia de estilo de todas as telas: cores, fonte, cantos e tamanhos.
-- Toda interface usa daqui (nada de cor ou fonte solta no código). Resumo no README.
--
--   local Style = require(ReplicatedStorage.Shared.Style)
--   label.FontFace = Style.Font
--   label.TextColor3 = Style.Colors.text
--   Style.corner(frame)            -- cantos arredondados padrão
--   Style.stroke(button)           -- contorno escuro, no estilo blocos

local Style = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Fonte do jogo (decisão do Brief): Fredoka One em tudo.
Style.Font = Font.new("rbxasset://fonts/families/FredokaOne.json")
Style.FontBold = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)

-- Paleta: painéis azul-escuros e cores vivas e lisas, no estilo Minecraft.
Style.Colors = {
	-- fundos
	window = rgb(26, 30, 44), -- janela, painel
	header = rgb(36, 42, 60), -- barra de título
	card = rgb(42, 50, 72), -- cartão, linha de lista
	cardHover = rgb(56, 66, 94),
	input = rgb(18, 21, 32), -- caixa de texto
	-- textos
	text = rgb(245, 247, 252),
	muted = rgb(165, 173, 192),
	info = rgb(220, 226, 238),
	-- ações e estados
	primary = rgb(64, 150, 255), -- botão principal, destaque
	ok = rgb(80, 200, 95), -- confirmar, entrar, sucesso
	warn = rgb(255, 170, 40), -- atenção, fila
	error = rgb(240, 85, 85), -- erro, sair, perigo
	off = rgb(88, 96, 114), -- desligado, indisponível
	-- moedas e cargos
	money = rgb(95, 215, 105), -- dinheiro do jogo
	cash = rgb(175, 105, 255), -- Cash (comprado com Robux)
	vip = rgb(255, 205, 50),
	staff = rgb(255, 95, 95),
	-- avisos de tela cheia
	alert = rgb(150, 45, 35), -- punição, manutenção
	announce = rgb(35, 75, 150), -- anúncio da staff
	outline = rgb(10, 12, 20), -- contorno dos blocos
}

-- Cores do chat (formato hex, para RichText).
function Style.hex(color: Color3): string
	return "#" .. color:ToHex()
end

-- Cantos e espaçamentos.
Style.Corner = UDim.new(0, 12)
Style.CornerSmall = UDim.new(0, 8)
Style.Padding = 12
Style.StrokeThickness = 2

-- Tamanhos de texto (em pixels).
Style.TextSize = { title = 26, heading = 20, body = 17, small = 14 }

-- Ícones: por enquanto, emoji (os comandos já usam). A arte final vem no VOX-105.

function Style.corner(parent: Instance, radius: UDim?): UICorner
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius or Style.Corner
	corner.Parent = parent
	return corner
end

function Style.stroke(parent: Instance, color: Color3?, thickness: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color or Style.Colors.outline
	stroke.Thickness = thickness or Style.StrokeThickness
	stroke.Parent = parent
	return stroke
end

-- Fonte do chat do Roblox (janela, caixa de texto e balões). Chamado pelo cliente.
function Style.applyChat(textChatService: any)
	for _, name in { "ChatWindowConfiguration", "ChatInputBarConfiguration", "BubbleChatConfiguration" } do
		local config = textChatService:FindFirstChild(name)
		if config then
			pcall(function()
				config.FontFace = Style.Font
			end)
		end
	end
end

return Style
