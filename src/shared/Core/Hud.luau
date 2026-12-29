--!strict
-- A HUD (VOX-121): o que servidor e cliente têm em comum. Regras puras, sem serviços: os
-- lugares da tela, as medidas, a conta das barras e o destaque dos avisos.
--
-- Cada parte da tela é um ENCAIXE com um dono só. O módulo pega o encaixe dele, diz os
-- valores e a HUD desenha. Encaixe vazio não aparece e não deixa buraco.
--
-- O cliente (src/client/Hud) desenha; o servidor (src/server/Hud) só manda avisos. Guia para
-- os módulos: src/modules/README.md.

local Style = require(script.Parent.Parent.Style)
local Types = require(script.Parent.Types)

local Hud = {}

Hud.NAME = "Hud" -- pasta dos remotes

Hud.REMOTES = {
	-- (lugar, dono, texto já traduzido, { sub, seconds, sound, accent })
	Label = { kind = "event", from = "server", args = { "string", "string", "string", "table?" } },
	-- (lugar, dono)
	ClearLabel = { kind = "event", from = "server", args = { "string", "string" } },
} :: { [string]: Types.RemoteSpec }

-- Os três avisos: embaixo (acima dos itens), à esquerda (abaixo do chat) e grande no centro.
Hud.LABELS = { "baixo", "esquerda", "centro" }
-- O do centro some sozinho; os outros ficam até o módulo tirar (ou até o tempo pedido).
Hud.CENTER_SECONDS = 4
Hud.MAX_SECONDS = 600
-- O som que pode tocar junto com um aviso (src/client/Hud/Sounds).
Hud.LABEL_SOUNDS = { "erro", "concluido", "sininho", "plano" }

-- As barras, de cima para baixo. A cor é a do ícone e a da barra.
Hud.BARS = { "sprint", "vida", "fome", "sede" }
Hud.BAR_COLORS = {
	sprint = Style.Colors.sprint,
	vida = Style.Colors.vida,
	fome = Style.Colors.fome,
	sede = Style.Colors.sede,
} :: { [string]: Color3 }

Hud.SLOTS = {
	"sprint",
	"vida",
	"fome",
	"sede",
	"efeitos", -- o que está valendo por um tempo (ex.: o descanso do treino)
	"mapa",
	"procurado",
	"cash",
	"banco",
	"dinheiro",
	"nivel",
	"profissao",
	"staff",
	"itens",
	"arma",
	"veiculo",
	"celular",
	"correr", -- só no toque: botão perto do pulo
	"inventario", -- só no toque: botão perto do pulo
}
Hud.STARS = 5
Hud.ITEMS = 9

-- Tamanhos em pixels na tela de referência. A HUD inteira cresce ou diminui junto (scale).
export type Layout = {
	screen: Vector2,
	min: number, -- a HUD não diminui além disto
	margin: number,
	circle: number,
	bar: number,
	map: Vector2,
	barWidth: number,
	money: number,
	ring: number,
	star: number,
	item: number,
	label: number,
	side: number,
	sideWidth: number,
	big: number,
	sub: number,
	job: number,
}
Hud.PC = {
	screen = Vector2.new(1396, 779),
	min = 0.6, -- janela pequena ou celular com teclado: a barra de itens não encosta no mapa
	margin = 24,
	circle = 23,
	bar = 11,
	map = Vector2.new(240, 134),
	barWidth = 240,
	money = 21,
	ring = 27,
	star = 22,
	item = 50,
	label = 18,
	side = 15,
	sideWidth = 300,
	big = 50,
	sub = 18,
	job = 14,
} :: Layout
Hud.TOUCH = {
	screen = Vector2.new(844, 390),
	min = 0.8,
	margin = 10,
	circle = 19,
	bar = 9,
	map = Vector2.new(158, 78),
	barWidth = 126,
	money = 16,
	ring = 22,
	star = 17,
	item = 34,
	label = 15,
	side = 12,
	sideWidth = 200,
	big = 38,
	sub = 15,
	job = 11,
} :: Layout

local MAX_SCALE = 1.4

-- Quanto a HUD cresce nesta tela. Em pé (celular), a largura manda.
function Hud.scale(layout: Layout, screen: Vector2): number
	local reference = layout.screen
	if screen.Y > screen.X then
		reference = Vector2.new(layout.screen.Y, layout.screen.X)
	end
	local fit = math.min(screen.X / reference.X, screen.Y / reference.Y)
	return math.clamp(math.floor(fit * 100 + 0.5) / 100, layout.min, MAX_SCALE)
end

export type Bar = {
	value: number,
	max: number?, -- padrão 100
	mark: number?, -- risco num valor (ex.: 100 com bônus da Academia, 50 com fome)
	alert: boolean?, -- nível crítico: a barra e o ícone ficam vermelhos, e o ícone pisca
}

-- Quanto a barra enche (0 a 1) e onde fica o risco (nil: sem risco).
function Hud.bar(view: Bar): (number, number?)
	local max = view.max or 100
	if max ~= max or max <= 0 then
		return 0, nil
	end
	local value = if view.value == view.value then view.value else 0
	local mark = view.mark
	local at = if mark and mark > 0 and mark < max then mark / max else nil
	return math.clamp(value / max, 0, 1), at
end

-- Estrelas acesas (0 a 5).
function Hud.stars(count: number?): number
	if count == nil or count ~= count then
		return 0
	end
	return math.clamp(math.floor(count), 0, Hud.STARS)
end

local ESCAPES = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;" }

-- "Vá até a *Agência*" -> a parte entre asteriscos na cor de destaque. O resto do texto não
-- pode virar marcação (nomes de jogador entram aqui). accent: outra cor de Style.Colors.
function Hud.rich(text: string, accent: string?): string
	local safe = string.gsub(text, "[&<>\"']", ESCAPES)
	local color = `<font color="#{((Style.Colors :: any)[accent or "vida"] :: Color3):ToHex()}">`
	return (string.gsub(safe, "%*([^%*]+)%*", color .. "%1</font>"))
end

-- Direção (graus, 0 = para cima, sentido horário) -> ponto na borda de um retângulo, a
-- partir do centro. É onde fica o N do mini-mapa.
function Hud.edge(angle: number, size: Vector2): Vector2
	local radians = math.rad(angle)
	local x, y = math.sin(radians), -math.cos(radians)
	local half = size / 2
	local reach = math.min(
		if math.abs(x) < 1e-6 then math.huge else half.X / math.abs(x),
		if math.abs(y) < 1e-6 then math.huge else half.Y / math.abs(y)
	)
	return Vector2.new(x * reach, y * reach)
end

-- Confere um aviso (do servidor ou de um módulo). Devolve o problema ou nil.
function Hud.checkLabel(place: any, text: any, options: any): string?
	if table.find(Hud.LABELS, place) == nil then
		return `lugar desconhecido: {tostring(place)} (use baixo, esquerda ou centro)`
	end
	if type(text) ~= "string" or text == "" then
		return "falta o texto"
	end
	if options ~= nil and type(options) ~= "table" then
		return "as opções precisam ser uma tabela"
	end
	local seconds = options and options.seconds
	if seconds ~= nil and (type(seconds) ~= "number" or not (seconds > 0 and seconds <= Hud.MAX_SECONDS)) then
		return `seconds precisa ficar entre 0 e {Hud.MAX_SECONDS}`
	end
	local sound = options and options.sound
	if sound ~= nil and table.find(Hud.LABEL_SOUNDS, sound) == nil then
		return `som desconhecido: {tostring(sound)} (use {table.concat(Hud.LABEL_SOUNDS, ", ")})`
	end
	local accent = options and options.accent
	if accent ~= nil and (Style.Colors :: any)[accent] == nil then
		return `cor desconhecida: {tostring(accent)} (use um nome de Style.Colors)`
	end
	return nil
end

-- Avisos por lugar, um por dono. Aparece o mais novo; quando ele sai, volta o anterior.
export type Label = { owner: string, text: string, sub: string?, accent: string?, id: number }
export type Labels = {
	set: (place: string, owner: string, text: string, sub: string?, accent: string?) -> number,
	clear: (place: string, owner: string, id: number?) -> boolean,
	top: (place: string) -> Label?,
}
function Hud.labels(): Labels
	local stacks: { [string]: { Label } } = {}
	local nextId = 0
	local function remove(place: string, owner: string, id: number?): boolean
		for index, label in stacks[place] or {} do
			if label.owner == owner and (id == nil or label.id == id) then
				table.remove(stacks[place], index)
				return true
			end
		end
		return false
	end
	return {
		set = function(place, owner, text, sub, accent)
			remove(place, owner)
			nextId += 1
			stacks[place] = stacks[place] or {}
			table.insert(stacks[place], { owner = owner, text = text, sub = sub, accent = accent, id = nextId })
			return nextId
		end,
		clear = remove,
		top = function(place)
			local stack = stacks[place]
			return if stack then stack[#stack] else nil
		end,
	}
end

return Hud
