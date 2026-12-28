--!strict
-- O registro de itens. Aqui ficam os itens que não são de uma mecânica só; cada módulo
-- registra os seus no servidor com Inventory.define, no mesmo formato. O cliente recebe o
-- catálogo pronto, por isso a definição só tem texto, número e tabela.
--
-- O desenho é uma lista de peças (a mesma coisa vira ícone, item no chão e item na mão). As
-- medidas são em studs, com o item em pé e centrado no chão dele: y = 0 é a base.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Style = require(ReplicatedStorage.Shared.Style)

local Items = {}

export type Piece = {
	shape: string?, -- "bloco" (padrão), "cilindro" (em pé) ou "bola"
	size: { number }, -- largura, altura, fundura
	at: { number }, -- centro
	turn: { number }?, -- giro em graus
	color: string, -- nome em Style.World ou "#rrggbb"
	clear: number?, -- transparência (0 a 1)
}
export type Item = {
	name: string, -- chave de texto
	info: string?, -- chave de texto: para que serve, numa linha
	infoArgs: { [string]: any }?, -- os valores de info; quem põe é o servidor (Inventory.about)
	stack: number, -- quantos por pilha (1 = não empilha)
	illegal: boolean?, -- a polícia apreende
	usable: boolean?, -- quem marca é o servidor, quando um módulo diz o que o item faz
	pieces: { Piece },
}

Items.MAX_STACK = 999

Items.BASE = {
	agua = {
		name = "inventory.item.agua",
		info = "inventory.item.agua.info",
		stack = 16,
		pieces = {
			{ shape = "cilindro", size = { 0.5, 0.86, 0.5 }, at = { 0, 0.43, 0 }, color = "#6fc3ee" },
			{ shape = "cilindro", size = { 0.52, 0.3, 0.52 }, at = { 0, 0.46, 0 }, color = "#1f6fc4" },
			{ shape = "cilindro", size = { 0.36, 0.14, 0.36 }, at = { 0, 0.92, 0 }, color = "#6fc3ee" },
			{ shape = "cilindro", size = { 0.26, 0.14, 0.26 }, at = { 0, 1.05, 0 }, color = "#eef2f6" },
		},
	},
	refrigerante = {
		name = "inventory.item.refrigerante",
		info = "inventory.item.refrigerante.info",
		stack = 16,
		pieces = {
			{ shape = "cilindro", size = { 0.46, 0.06, 0.46 }, at = { 0, 0.03, 0 }, color = "cinzaClaro" },
			{ shape = "cilindro", size = { 0.54, 0.76, 0.54 }, at = { 0, 0.44, 0 }, color = "#c62a2f" },
			{ shape = "cilindro", size = { 0.55, 0.16, 0.55 }, at = { 0, 0.46, 0 }, color = "branco" },
			{ shape = "cilindro", size = { 0.46, 0.06, 0.46 }, at = { 0, 0.85, 0 }, color = "#c3c9cc" },
		},
	},
	suco = {
		name = "inventory.item.suco",
		info = "inventory.item.suco.info",
		stack = 16,
		pieces = {
			{ size = { 0.56, 0.8, 0.4 }, at = { 0, 0.4, 0 }, color = "laranja" },
			{ size = { 0.58, 0.26, 0.42 }, at = { 0, 0.4, 0 }, color = "#ffd36b" },
			{ size = { 0.05, 0.4, 0.05 }, at = { 0.14, 0.96, 0 }, color = "quartzo" },
			{ size = { 0.22, 0.05, 0.05 }, at = { 0.23, 1.15, 0 }, color = "quartzo" },
		},
	},
	-- Em pé, com as gotas de chocolate para a frente.
	biscoito = {
		name = "inventory.item.biscoito",
		info = "inventory.item.biscoito.info",
		stack = 16,
		pieces = {
			{
				shape = "cilindro",
				size = { 0.96, 0.2, 0.96 },
				at = { 0, 0.48, 0 },
				turn = { 90, 0, 0 },
				color = "#b87434",
			},
			{
				shape = "cilindro",
				size = { 0.84, 0.24, 0.84 },
				at = { 0, 0.48, 0 },
				turn = { 90, 0, 0 },
				color = "#d0904a",
			},
			{ size = { 0.16, 0.16, 0.3 }, at = { -0.18, 0.66, 0 }, color = "#3f2415" },
			{ size = { 0.14, 0.14, 0.3 }, at = { 0.14, 0.72, 0 }, color = "#3f2415" },
			{ size = { 0.17, 0.17, 0.3 }, at = { 0.2, 0.42, 0 }, color = "#3f2415" },
			{ size = { 0.15, 0.15, 0.3 }, at = { -0.06, 0.44, 0 }, color = "#3f2415" },
			{ size = { 0.14, 0.14, 0.3 }, at = { -0.26, 0.34, 0 }, color = "#3f2415" },
			{ size = { 0.15, 0.15, 0.3 }, at = { 0.04, 0.2, 0 }, color = "#3f2415" },
		},
	},
	-- Pão de forma: a casca, o miolo da ponta cortada e o rótulo no meio.
	pao = {
		name = "inventory.item.pao",
		info = "inventory.item.pao.info",
		stack = 16,
		pieces = {
			{ size = { 1.2, 0.52, 0.56 }, at = { 0, 0.26, 0 }, color = "#c98a3f" },
			{ size = { 1.2, 0.24, 0.68 }, at = { 0, 0.6, 0 }, color = "#a9682b" },
			{ size = { 0.04, 0.44, 0.48 }, at = { -0.61, 0.28, 0 }, color = "#f3dfb3" },
			{ size = { 0.04, 0.16, 0.6 }, at = { -0.61, 0.58, 0 }, color = "#f3dfb3" },
			{ size = { 0.52, 0.76, 0.72 }, at = { 0.08, 0.38, 0 }, color = "#e9eef2" },
			{ size = { 0.53, 0.2, 0.74 }, at = { 0.08, 0.4, 0 }, color = "#c62a2f" },
		},
	},
	lanche = {
		name = "inventory.item.lanche",
		info = "inventory.item.lanche.info",
		stack = 16,
		pieces = {
			{ shape = "cilindro", size = { 1, 0.2, 1 }, at = { 0, 0.1, 0 }, color = "#c98a3f" },
			{ shape = "cilindro", size = { 1.04, 0.16, 1.04 }, at = { 0, 0.28, 0 }, color = "#5b3420" },
			{ size = { 0.84, 0.06, 0.84 }, at = { 0, 0.39, 0 }, turn = { 0, 45, 0 }, color = "amarelo" },
			{ shape = "cilindro", size = { 1.1, 0.08, 1.1 }, at = { 0, 0.46, 0 }, color = "lima" },
			{ shape = "cilindro", size = { 1, 0.16, 1 }, at = { 0, 0.58, 0 }, color = "#d6984b" },
			{ shape = "cilindro", size = { 0.8, 0.12, 0.8 }, at = { 0, 0.72, 0 }, color = "#dda35a" },
		},
	},
	refeicao = {
		name = "inventory.item.refeicao",
		info = "inventory.item.refeicao.info",
		stack = 8,
		pieces = {
			{ size = { 1.3, 0.3, 0.9 }, at = { 0, 0.15, 0 }, color = "#c3c9cc" },
			{ size = { 0.54, 0.12, 0.74 }, at = { -0.32, 0.32, 0 }, color = "quartzo" },
			{ size = { 0.54, 0.12, 0.34 }, at = { 0.32, 0.32, 0.2 }, color = "#5b3420" },
			{ size = { 0.54, 0.14, 0.34 }, at = { 0.32, 0.32, -0.2 }, color = "lima" },
			{ shape = "cilindro", size = { 0.18, 0.06, 0.18 }, at = { 0.42, 0.41, -0.2 }, color = "#c62a2f" },
		},
	},
	bandagem = {
		name = "inventory.item.bandagem",
		info = "inventory.item.bandagem.info",
		stack = 16,
		pieces = {
			{ shape = "cilindro", size = { 0.8, 0.56, 0.8 }, at = { 0, 0.28, 0 }, color = "quartzo" },
			{ shape = "cilindro", size = { 0.3, 0.58, 0.3 }, at = { 0, 0.28, 0 }, color = "cinzaClaro" },
			{ size = { 0.06, 0.56, 0.5 }, at = { 0.4, 0.28, 0.24 }, color = "quartzo" },
			{ size = { 0.1, 0.34, 0.12 }, at = { 0, 0.28, -0.38 }, color = "#d23b3b" },
			{ size = { 0.32, 0.12, 0.12 }, at = { 0, 0.28, -0.38 }, color = "#d23b3b" },
		},
	},
	kit_medico = {
		name = "inventory.item.kit_medico",
		info = "inventory.item.kit_medico.info",
		stack = 4,
		pieces = {
			{ size = { 1.3, 0.86, 0.5 }, at = { 0, 0.43, 0 }, color = "#d23b3b" },
			{ size = { 0.2, 0.52, 0.06 }, at = { 0, 0.43, -0.26 }, color = "quartzo" },
			{ size = { 0.52, 0.2, 0.06 }, at = { 0, 0.43, -0.26 }, color = "quartzo" },
			{ size = { 0.08, 0.18, 0.12 }, at = { -0.24, 0.95, 0 }, color = "cinza" },
			{ size = { 0.08, 0.18, 0.12 }, at = { 0.24, 0.95, 0 }, color = "cinza" },
			{ size = { 0.56, 0.08, 0.12 }, at = { 0, 1.05, 0 }, color = "cinza" },
		},
	},
	-- Usar é vestir (Server/init). A frente do desenho fica para fora das costas.
	mochila = {
		name = "inventory.item.mochila",
		info = "inventory.item.mochila.info",
		stack = 1,
		pieces = {
			{ size = { 1.3, 1.5, 0.62 }, at = { 0, 0.75, 0 }, color = "#2f5fae" },
			{ size = { 1.1, 0.26, 0.5 }, at = { 0, 1.62, 0 }, color = "#2f5fae" },
			{ size = { 0.96, 0.66, 0.2 }, at = { 0, 0.44, -0.4 }, color = "#244a89" },
			{ size = { 0.98, 0.1, 0.22 }, at = { 0, 0.78, -0.41 }, color = "amarelo" },
			{ size = { 1.02, 0.08, 0.04 }, at = { 0, 1.2, -0.32 }, color = "amarelo" },
			{ size = { 0.4, 0.14, 0.14 }, at = { 0, 1.82, 0 }, color = "cinza" },
			{ size = { 0.18, 1.2, 0.1 }, at = { -0.38, 0.8, 0.34 }, color = "cinza" },
			{ size = { 0.18, 1.2, 0.1 }, at = { 0.38, 0.8, 0.34 }, color = "cinza" },
		},
	},
	gazua = {
		name = "inventory.item.gazua",
		info = "inventory.item.gazua.info",
		stack = 8,
		illegal = true,
		pieces = {
			{ size = { 0.26, 0.56, 0.16 }, at = { -0.2, 0.28, 0 }, turn = { 0, 0, 14 }, color = "cinza" },
			{ size = { 0.08, 0.66, 0.08 }, at = { -0.35, 0.86, 0 }, turn = { 0, 0, 14 }, color = "#c3c9cc" },
			{ size = { 0.2, 0.08, 0.08 }, at = { -0.35, 1.18, 0 }, turn = { 0, 0, 14 }, color = "#c3c9cc" },
			{ size = { 0.26, 0.56, 0.16 }, at = { 0.2, 0.28, 0 }, turn = { 0, 0, -14 }, color = "vermelho" },
			{ size = { 0.08, 0.7, 0.08 }, at = { 0.36, 0.88, 0 }, turn = { 0, 0, -14 }, color = "#c3c9cc" },
		},
	},
} :: { [string]: Item }

-- Item salvo que não existe mais (o módulo dele saiu): aparece como uma caixa.
Items.UNKNOWN = {
	name = "inventory.item.unknown",
	stack = 1,
	pieces = {
		{ size = { 0.9, 0.9, 0.9 }, at = { 0, 0.45, 0 }, color = "carvalho" },
		{ size = { 0.94, 0.14, 0.94 }, at = { 0, 0.45, 0 }, color = "abeto" },
	},
} :: Item

local SHAPES = { bloco = true, cilindro = true, bola = true }

local function triple(value: any): boolean
	if type(value) ~= "table" or #value ~= 3 then
		return false
	end
	for _, number in value do
		if type(number) ~= "number" or number ~= number then
			return false
		end
	end
	return true
end

function Items.color(name: string): Color3?
	if string.match(name, "^#%x%x%x%x%x%x$") then
		return Color3.fromHex(name)
	end
	return (Style.World :: { [string]: Color3 })[name]
end

-- Confere uma definição. Devolve o problema ou nil.
function Items.check(id: any, item: any): string?
	if type(id) ~= "string" or not string.match(id, "^%l[%l%d_]*$") then
		return "o id usa letras minúsculas, números e _"
	end
	if type(item) ~= "table" or type(item.name) ~= "string" then
		return "falta name (chave de texto)"
	end
	if type(item.stack) ~= "number" or item.stack % 1 ~= 0 or item.stack < 1 or item.stack > Items.MAX_STACK then
		return `stack precisa ser um inteiro de 1 a {Items.MAX_STACK}`
	end
	if type(item.pieces) ~= "table" or #item.pieces == 0 then
		return "falta pieces (o desenho)"
	end
	for index, piece in item.pieces do
		if not triple(piece.size) or not triple(piece.at) or (piece.turn ~= nil and not triple(piece.turn)) then
			return `peça {index}: size, at e turn têm três números`
		end
		if type(piece.color) ~= "string" or Items.color(piece.color) == nil then
			return `peça {index}: cor desconhecida {tostring(piece.color)}`
		end
		if piece.shape ~= nil and not SHAPES[piece.shape] then
			return `peça {index}: forma desconhecida {tostring(piece.shape)}`
		end
	end
	return nil
end

return Items
