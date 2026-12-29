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
	bank = rgb(212, 120, 255), -- saldo do banco (D478FF)
	vida = rgb(255, 156, 180), -- barra de vida e destaque dos avisos (FF9CB4)
	fome = rgb(255, 176, 102), -- barra de fome (FFB066)
	sede = rgb(124, 255, 220), -- barra de sede (7CFFDC)
	espera = rgb(45, 241, 221), -- o tempo que falta, dentro de um aviso (2DF1DD)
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

-- Tela do treino na Academia: sem janela, com letra grande e contorno escuro, como no GTA San
-- Andreas (escolha do dono em 28/12).
Style.Gym = {
	strength = rgb(255, 138, 0), -- a barra da força, laranja como os aparelhos
	stamina = Style.Colors.sprint,
	good = Style.Colors.ok,
	bad = Style.Colors.critico,
	label = rgb(255, 179, 92), -- os nomes, em cima dos números
	text = rgb(255, 255, 255),
	outline = Style.Colors.outline,
}

-- Janela da mensalidade, na recepção da Academia (escolha do dono em 28/12): uma carteirinha grafite
-- e laranja, com o quadro do Energético na cor do Cash.
Style.GymPass = {
	accent = Style.Gym.strength,
	edge = rgb(168, 90, 0), -- grossura da carteirinha
	body = { rgb(43, 48, 59), rgb(27, 31, 39) },
	ink = rgb(27, 31, 39), -- letra em cima do laranja
	off = rgb(75, 80, 91), -- os dias que já passaram
	photo = rgb(59, 66, 80),
	hole = rgb(20, 23, 29), -- os furos dos ícones
	muted = rgb(185, 192, 205),
	good = rgb(128, 226, 140),
	bad = rgb(255, 128, 128),
	close = rgb(255, 97, 97),
	box = rgb(12, 16, 28), -- fundo do quadro do Energético
	cash = Style.Colors.cash,
	hover = rgb(255, 240, 220),
	-- botões: em cima, embaixo, base e letra
	button = { rgb(255, 171, 61), rgb(240, 127, 0), rgb(154, 82, 0), rgb(36, 19, 0) },
	buttonOff = { rgb(112, 116, 126), rgb(92, 96, 106), rgb(62, 65, 74), rgb(190, 194, 204) },
	cashButton = { rgb(255, 208, 66), rgb(255, 192, 10), rgb(168, 125, 0), rgb(43, 31, 0) },
}

-- Os controles do carro (escolha do dono em 29/12): o teclado, com as teclas coloridas por assunto.
Style.CarKeys = {
	panel = rgb(27, 31, 46),
	edge = rgb(52, 58, 80),
	key = rgb(40, 45, 64), -- tecla sem uso no carro
	keyText = rgb(98, 106, 134),
	base = rgb(16, 19, 29), -- grossura das teclas
	ink = rgb(21, 25, 39), -- letra em cima da cor
	drive = rgb(127, 245, 218),
	lights = rgb(245, 184, 25),
	doors = rgb(255, 147, 168),
	other = rgb(207, 212, 224),
}

-- A caixa de luzes e sirene da viatura, na HUD (escolha do dono em 29/12): cinza, com salmão no que
-- está ligado.
Style.SirenBox = {
	header = rgb(91, 92, 98),
	body = { rgb(60, 61, 67), rgb(35, 36, 41) },
	tab = rgb(106, 107, 114),
	button = { rgb(90, 91, 96), rgb(70, 71, 76) },
	edge = rgb(133, 134, 140),
	text = rgb(255, 255, 255),
	on = rgb(208, 138, 114),
	onEdge = rgb(230, 173, 153),
	ink = rgb(36, 23, 18),
	off = rgb(77, 78, 84), -- lâmpada apagada
}

-- O Hospital (escolhas do dono em 28/12): o prontuário na prancheta, enquanto se está na maca, e as
-- carteirinhas dos planos de saúde, azul para o Padrão e amarela para o Max.
Style.Hospital = {
	wood = rgb(138, 90, 44),
	woodEdge = rgb(94, 59, 26),
	clip = { rgb(211, 216, 222), rgb(142, 150, 159) },
	clipHole = rgb(94, 102, 112),
	paper = rgb(247, 248, 244),
	ink = rgb(34, 48, 58),
	inkSoft = rgb(91, 107, 118),
	line = rgb(201, 214, 220),
	title = rgb(26, 167, 223),
	out = rgb(215, 48, 56), -- "Você desmaiou" (cor do dono: D73038)
	gain = rgb(26, 156, 80), -- tempo a menos e conta zerada
	loss = rgb(214, 58, 58), -- o que ele pagou ou perdeu, e o carimbo
	photo = rgb(207, 216, 226),
	body = Style.GymPass.body,
	plans = {
		padrao = {
			accent = rgb(26, 167, 223),
			edge = rgb(11, 94, 130),
			ink = rgb(4, 32, 46),
			button = { rgb(60, 195, 247), rgb(19, 145, 198), rgb(11, 94, 130), rgb(4, 32, 46) },
		},
		max = {
			accent = rgb(255, 198, 25),
			edge = rgb(168, 125, 0),
			ink = rgb(43, 31, 0),
			button = Style.GymPass.cashButton,
		},
	},
	off = rgb(75, 80, 91), -- os usos gastos
	buttonOff = Style.GymPass.buttonOff,
	hover = rgb(235, 245, 255),
	muted = Style.GymPass.muted,
	good = Style.GymPass.good,
	bad = Style.GymPass.bad,
	close = Style.GymPass.close,
}

-- Tela do banco: a frente de um caixa eletrônico roxo e dourado (escolha do dono em 26/12).
Style.Atm = {
	body = rgb(102, 48, 191), -- corpo da máquina
	bodyEdge = rgb(58, 22, 118), -- as laterais, na sombra
	bodyDark = rgb(51, 18, 106), -- sombra embaixo das peças
	bodyLight = rgb(132, 80, 218), -- linha clara embaixo do visor
	gold = rgb(237, 197, 92), -- placa do título
	goldDark = rgb(208, 155, 49),
	goldEdge = rgb(168, 119, 32),
	goldLight = rgb(250, 221, 146),
	title = rgb(75, 29, 146),
	close = rgb(185, 58, 53),
	closeEdge = rgb(140, 38, 35),
	bezel = rgb(28, 11, 60), -- moldura do visor
	bezelDark = rgb(17, 6, 42),
	screen = rgb(90, 42, 166), -- visor
	screenDark = rgb(42, 17, 88),
	screenText = rgb(220, 203, 247),
	screenGood = rgb(140, 240, 150),
	screenBad = rgb(255, 146, 146),
	steel = rgb(211, 213, 218), -- chapa dos botões
	steelDark = rgb(166, 169, 178),
	steelLight = rgb(236, 238, 241),
	input = rgb(36, 16, 71), -- campo de digitar
	inputDark = rgb(21, 7, 48),
	inputText = rgb(196, 174, 234),
	slot = rgb(18, 6, 43), -- fenda do extrato
	paper = rgb(255, 253, 246), -- extrato
	paperShade = rgb(207, 202, 187),
	paperLine = rgb(181, 176, 162),
	ink = rgb(42, 42, 42),
	inkSoft = rgb(125, 120, 108),
	inkGood = rgb(31, 122, 58),
	inkBad = rgb(181, 48, 43),
	-- teclas: em cima, embaixo, borda, base e letra
	key = { rgb(253, 253, 254), rgb(220, 222, 228), rgb(155, 159, 170), rgb(117, 122, 134), rgb(36, 27, 51) },
	keyOn = { rgb(255, 224, 138), rgb(240, 186, 62), rgb(189, 135, 32), rgb(117, 122, 134), rgb(67, 33, 10) },
	keyOff = { rgb(163, 166, 175), rgb(163, 166, 175), rgb(137, 141, 151), rgb(124, 128, 139), rgb(116, 120, 131) },
	keyOk = { rgb(63, 159, 79), rgb(63, 159, 79), rgb(42, 114, 55), rgb(117, 122, 134), rgb(255, 255, 255) },
	keyOkOff = { rgb(143, 174, 150), rgb(143, 174, 150), rgb(122, 150, 129), rgb(124, 128, 139), rgb(230, 238, 232) },
}

-- Janela do VIP: um cartão de metal preto e dourado (escolha do dono em 27/12).
Style.Vip = {
	metal = { rgb(29, 30, 35), rgb(12, 13, 17), rgb(38, 41, 50), rgb(23, 24, 29) }, -- o brilho passa no meio
	rim = rgb(210, 162, 74), -- borda dourada
	rimDark = rgb(93, 66, 22),
	edge = rgb(109, 77, 24), -- grossura do cartão
	gold = { rgb(255, 231, 166), rgb(233, 189, 89), rgb(168, 116, 32), rgb(240, 202, 110) }, -- letra e chip
	chipLine = rgb(125, 87, 23),
	brand = rgb(226, 187, 104),
	name = rgb(243, 220, 163),
	soft = rgb(201, 165, 92),
	icon = rgb(239, 195, 100),
	hole = rgb(20, 23, 29), -- os furos dos ícones
	muted = rgb(185, 192, 205),
	close = rgb(255, 97, 97),
	hover = rgb(255, 246, 224),
	-- botão: em cima, embaixo, base e letra
	button = { rgb(255, 223, 140), rgb(227, 174, 68), rgb(142, 100, 32), rgb(43, 28, 4) },
	buttonOff = { rgb(112, 116, 126), rgb(92, 96, 106), rgb(62, 65, 74), rgb(190, 194, 204) },
}

-- Lista de jogadores do Tab (pedido do dono em 28/12): placa azul, com as células mais escuras.
Style.PlayerList = {
	top = rgb(66, 92, 158), -- a placa clareia em cima
	middle = rgb(40, 56, 102),
	bottom = rgb(27, 36, 70),
	cell = rgb(11, 15, 30),
	mine = rgb(24, 40, 84), -- a célula de quem está olhando
	info = rgb(190, 204, 236), -- cidade e lotação
	device = rgb(112, 126, 162), -- ícone do aparelho
	close = rgb(255, 97, 97),
}

-- Janela da vaga, na Agência de Empregos (escolha do dono em 27/12). O destaque é a cor da profissão.
Style.Job = {
	shade = rgb(12, 15, 20), -- faixas e o lado escuro
	text = rgb(255, 255, 255),
	soft = rgb(214, 217, 222), -- descrição
	muted = rgb(172, 176, 184),
	inkDark = rgb(29, 21, 3), -- letra em cima de cor clara
	off = rgb(62, 67, 78), -- botão parado
	offText = rgb(176, 181, 192),
	take = rgb(22, 146, 72), -- escolher a profissão
	danger = rgb(196, 58, 58), -- sair da profissão
	bad = rgb(255, 128, 128),
	soon = rgb(255, 170, 40), -- a faixa "Em breve" dos expositores
}

-- O celular do jogo: um smartphone claro (escolha do dono em 27/12).
Style.Phone = {
	metal = { rgb(91, 96, 107), rgb(27, 29, 35), rgb(12, 13, 16), rgb(75, 79, 89) }, -- carcaça
	island = rgb(0, 0, 0), -- o recorte da câmera
	page = rgb(238, 240, 244), -- fundo dos apps
	card = rgb(255, 255, 255),
	dark = rgb(23, 24, 29), -- cartão escuro
	ink = rgb(20, 22, 28),
	muted = rgb(108, 114, 128),
	line = rgb(230, 232, 238),
	track = rgb(217, 220, 228), -- fundo dos controles
	blue = rgb(31, 124, 240),
	blueDark = rgb(21, 101, 224),
	good = rgb(22, 153, 74),
	bad = rgb(232, 36, 63),
	switch = rgb(52, 199, 89),
	vip = rgb(184, 134, 11),
	shadow = rgb(0, 0, 0),
	-- ícones dos apps: em cima e embaixo
	profile = { rgb(58, 160, 255), rgb(21, 101, 224) },
	fitness = { rgb(255, 106, 136), rgb(232, 36, 63) },
	bank = { rgb(180, 92, 255), rgb(122, 31, 209) },
	settings = { rgb(169, 176, 187), rgb(106, 114, 128) },
	contacts = { rgb(255, 192, 74), rgb(240, 138, 0) },
	messages = { rgb(98, 224, 124), rgb(18, 163, 71) },
	voxgram = { rgb(255, 79, 163), rgb(255, 138, 60) },
	request = rgb(255, 246, 226), -- cartão de um pedido de amizade
	soft = rgb(223, 245, 230), -- fundo claro do botão de mensagem
	like = rgb(255, 48, 92),
	online = rgb(52, 199, 89),
	badge = rgb(255, 59, 48),
	system = { rgb(64, 72, 96), rgb(26, 30, 44) }, -- avisos sem app
	-- anéis do Fitness
	life = rgb(255, 59, 92),
	stamina = rgb(33, 165, 255),
	food = rgb(255, 154, 46),
	drink = rgb(20, 201, 160),
	-- papel de parede: a cidade em blocos, conforme a hora do jogo. sky: de cima para baixo.
	wallpaper = {
		dia = {
			sky = { rgb(63, 155, 232), rgb(143, 203, 245), rgb(213, 237, 250) },
			sun = rgb(255, 243, 176),
			cloud = rgb(226, 241, 252),
			mountain = rgb(122, 135, 145),
			snow = rgb(238, 243, 246),
			buildings = { rgb(207, 213, 214), rgb(150, 97, 79), rgb(224, 177, 90), rgb(95, 127, 153) },
			window = rgb(51, 83, 107),
			ground = rgb(90, 127, 51),
			tree = rgb(79, 143, 42),
			trunk = rgb(90, 58, 28),
		},
		tarde = {
			sky = { rgb(74, 59, 125), rgb(168, 86, 140), rgb(244, 154, 108) },
			sun = rgb(255, 227, 154),
			cloud = rgb(196, 120, 150),
			mountain = rgb(91, 63, 120),
			snow = rgb(233, 183, 185),
			buildings = { rgb(53, 38, 79), rgb(67, 44, 88), rgb(44, 33, 69), rgb(60, 41, 84) },
			window = rgb(255, 211, 107),
			ground = rgb(36, 26, 56),
			tree = rgb(59, 43, 80),
			trunk = rgb(30, 20, 44),
		},
		noite = {
			sky = { rgb(11, 16, 48), rgb(28, 35, 80), rgb(51, 58, 112) },
			sun = rgb(232, 236, 255),
			cloud = rgb(38, 46, 92),
			mountain = rgb(27, 32, 64),
			snow = rgb(74, 82, 128),
			buildings = { rgb(16, 20, 44), rgb(22, 27, 56), rgb(12, 16, 36), rgb(19, 24, 50) },
			window = rgb(255, 211, 107),
			ground = rgb(10, 13, 30),
			tree = rgb(18, 26, 38),
			trunk = rgb(8, 10, 22),
		},
	},
}

-- Pontos de interação: a cor do círculo e do destaque diz o tipo do ponto.
Style.Point = {
	trabalho = rgb(255, 196, 40),
	comercio = rgb(70, 205, 90),
	crime = rgb(230, 50, 50),
	governo = rgb(60, 130, 255),
	desligado = rgb(110, 116, 128),
}

-- Mover pontos dentro do jogo (escolha do dono em 27/12): quadrados como os do inventário e setas.
Style.Editor = {
	panel = rgb(15, 21, 28),
	dark = rgb(11, 17, 22),
	ink = rgb(13, 18, 24), -- desenho em cima da cor do ponto
	light = rgb(255, 255, 255),
	lightInk = rgb(23, 34, 42), -- letra no botão branco
	close = rgb(255, 97, 97),
	bad = rgb(255, 74, 66),
	x = rgb(255, 90, 80),
	y = rgb(97, 212, 108),
	z = rgb(77, 155, 255),
	ring = rgb(255, 211, 77),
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
