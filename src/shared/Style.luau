--!strict
-- Guia de estilo do jogo: telas (cores, fonte, cantos, tamanhos) e mundo (paleta e
-- materiais do que é construído). Nada de cor ou fonte solta no código. Resumo no README.
--
-- Visual (decisão de 21/12): tudo nos tons do Minecraft, numa paleta só.
--   * Natureza e chão (terreno, grama, pedra, areia, ruas, calçadas): com textura.
--   * O que é construído (prédios, carros, móveis, postes, placas): cores lisas.
--
--   local Style = require(ReplicatedStorage.Shared.Style)
--   label.FontFace = Style.Font          -- texto comum; FontBold em título, número e botão
--   label.TextColor3 = Style.Colors.text
--   Style.corner(frame)            -- cantos arredondados padrão
--   Style.stroke(button)           -- contorno escuro, no estilo blocos

local Style = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Fonte do jogo (decisão do dono em 26/12, antes era a Fredoka One): Montserrat em tudo.
-- Os três pesos vêm no próprio aplicativo do Roblox, sem baixar nada.
local MONTSERRAT = "rbxasset://fonts/families/Montserrat.json"
Style.Font = Font.new(MONTSERRAT, Enum.FontWeight.Medium) -- texto comum
Style.FontBold = Font.new(MONTSERRAT, Enum.FontWeight.Bold) -- títulos, números, botões, placas
Style.FontBlack = Font.new(MONTSERRAT, Enum.FontWeight.Heavy) -- só o aviso grande do centro

-- Paleta das telas: painéis azul-escuros e destaques em cores vivas, no estilo Minecraft.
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
	money = rgb(97, 212, 108), -- dinheiro do jogo (61D46C)
	cash = rgb(255, 198, 25), -- Cash (comprado com Robux, FFC619)
	vida = rgb(255, 156, 180), -- barra de vida e destaque dos avisos (FF9CB4)
	fome = rgb(255, 176, 102), -- barra de fome (FFB066)
	sede = rgb(124, 255, 220), -- barra de sede (7CFFDC)
	critico = rgb(255, 59, 48), -- vida, fome ou sede no fim: a mesma cor nas três (FF3B30)
	sprint = rgb(143, 211, 255), -- barra de sprint (8FD3FF)
	xp = rgb(196, 160, 255), -- XP na HUD
	level = rgb(110, 178, 255), -- nível na HUD e brilho de quem sobe
	hud = rgb(16, 18, 28), -- fundo das peças da HUD, meio transparente
	vip = rgb(255, 205, 50),
	staff = rgb(255, 95, 95),
	tag = rgb(255, 130, 200), -- tag especial dada pela staff
	tagLevel = rgb(190, 194, 202), -- nível ao lado do nome
	-- chat: a cor de cada canal
	chatWhisper = rgb(200, 212, 235),
	chatShout = rgb(255, 190, 90),
	chatMe = rgb(214, 170, 255),
	chatFaction = rgb(110, 235, 190),
	chatStaff = rgb(255, 150, 150),
	-- avisos de tela cheia
	alert = rgb(150, 45, 35), -- punição, manutenção
	announce = rgb(35, 75, 150), -- anúncio da staff
	outline = rgb(10, 12, 20), -- contorno dos blocos
}

-- Paleta do mundo construído (prédios, carros, móveis, postes, placas), nos tons do
-- Minecraft: as 16 cores dos blocos de concreto e lã, mais as dos blocos de construção.
Style.World = {
	-- 16 cores (concreto e lã)
	branco = rgb(207, 213, 214),
	cinzaClaro = rgb(125, 125, 115),
	cinza = rgb(55, 58, 62),
	preto = rgb(8, 10, 15),
	marrom = rgb(96, 60, 32),
	vermelho = rgb(142, 33, 33),
	laranja = rgb(224, 97, 1),
	amarelo = rgb(241, 175, 21),
	lima = rgb(94, 169, 24),
	verde = rgb(73, 91, 36),
	ciano = rgb(21, 119, 136),
	azulClaro = rgb(36, 137, 199),
	azul = rgb(45, 47, 143),
	roxo = rgb(100, 32, 156),
	magenta = rgb(169, 48, 159),
	rosa = rgb(214, 101, 143),
	-- blocos de construção
	quartzo = rgb(236, 230, 223),
	pedra = rgb(125, 125, 125),
	tijolo = rgb(150, 97, 83),
	terracota = rgb(152, 94, 67),
	arenito = rgb(216, 203, 155),
	carvalho = rgb(162, 130, 78),
	abeto = rgb(115, 85, 49),
	betula = rgb(192, 175, 121),
	folha = rgb(88, 142, 40), -- copa das árvores, cercas-vivas e plantas
	latao = rgb(168, 126, 58), -- metal dourado (corrimão, moldura, maçaneta)
	vidro = rgb(170, 210, 230),
	vidroEscuro = rgb(52, 74, 92), -- janela vista de fora, em prédio sem interior
}

-- Pontos de interação: a cor do círculo e do destaque diz o tipo do ponto.
Style.Point = {
	trabalho = rgb(255, 196, 40),
	comercio = rgb(70, 205, 90),
	crime = rgb(230, 50, 50),
	governo = rgb(60, 130, 255),
	desligado = rgb(110, 116, 128),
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
	ballast = Enum.Material.Pebble, -- pedras do leito do trilho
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
	local fonts = {
		ChatWindowConfiguration = Style.FontBold, -- letra clara em cima do jogo
		ChatInputBarConfiguration = Style.Font,
		BubbleChatConfiguration = Style.Font,
	}
	for name, font in fonts do
		local config = textChatService:FindFirstChild(name)
		if config then
			pcall(function()
				config.FontFace = font
				if name == "ChatWindowConfiguration" then
					config.TextSize = 14
				end
			end)
		end
	end
end

return Style
