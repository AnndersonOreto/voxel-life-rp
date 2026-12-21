--!strict
-- Guia de estilo do jogo: telas (cores, fonte, cantos, tamanhos) e mundo (paleta e
-- materiais do que é construído). Nada de cor ou fonte solta no código. Resumo no README.
--
-- Visual (decisão de 21/12): tudo em tons PASTEL, que combinam entre si.
--   * Natureza e chão (terreno, grama, pedra, areia, ruas, calçadas): com textura.
--   * O que é construído (prédios, carros, móveis, postes, placas): cores lisas.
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

-- Paleta das telas: painéis azul-escuros com destaques em tons pastel.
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
	primary = rgb(120, 175, 245), -- botão principal, destaque
	ok = rgb(120, 205, 140), -- confirmar, entrar, sucesso
	warn = rgb(245, 190, 110), -- atenção, fila
	error = rgb(240, 130, 130), -- erro, sair, perigo
	off = rgb(96, 104, 122), -- desligado, indisponível
	-- moedas e cargos
	money = rgb(130, 210, 140), -- dinheiro do jogo
	cash = rgb(190, 160, 245), -- Cash (comprado com Robux)
	vip = rgb(245, 215, 120),
	staff = rgb(240, 140, 140),
	-- avisos de tela cheia
	alert = rgb(150, 70, 70), -- punição, manutenção
	announce = rgb(60, 90, 150), -- anúncio da staff
	outline = rgb(10, 12, 20), -- contorno dos blocos
}

-- Paleta do mundo construído (prédios, carros, móveis, postes, placas), em tons pastel.
-- Paredes claras, fachadas e detalhes em pastel, e alguns tons fortes só para estrutura.
Style.World = {
	-- paredes e fundos
	branco = rgb(242, 240, 234),
	creme = rgb(238, 228, 208),
	bege = rgb(222, 206, 182),
	cinzaClaro = rgb(204, 206, 210),
	-- fachadas e detalhes
	menta = rgb(172, 216, 196),
	azul = rgb(164, 198, 228),
	rosa = rgb(236, 188, 192),
	pessego = rgb(244, 202, 164),
	lilas = rgb(198, 184, 226),
	amarelo = rgb(244, 226, 156),
	salvia = rgb(176, 194, 154),
	-- estrutura e acabamentos
	telha = rgb(178, 108, 92),
	madeira = rgb(160, 124, 94),
	grafite = rgb(72, 76, 86),
	vidro = rgb(140, 170, 190),
}

-- Materiais. Construído: liso (SmoothPlastic), Glass nas janelas e Neon só no que é luz.
-- Chão (ruas, calçadas, praças, estacionamentos, calçadão): materiais com textura.
Style.Material = {
	built = Enum.Material.SmoothPlastic,
	glass = Enum.Material.Glass,
	light = Enum.Material.Neon,
	street = Enum.Material.Asphalt,
	sidewalk = Enum.Material.Concrete,
	plaza = Enum.Material.Pavement,
	boardwalk = Enum.Material.WoodPlanks,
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
