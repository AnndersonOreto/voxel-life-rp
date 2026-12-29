--!strict
-- Pontos de interação (VOX-113): o que servidor e cliente têm em comum. Regras puras, sem
-- serviços: os estilos, as cores, os campos padrão de um ponto, o que o cliente recebe de
-- cada ponto e a conferência do menu.
--
-- Os 4 estilos:
--   npc     atendente parado, com o nome em cima (tecla, clique ou toque)
--   circulo círculo no chão: entrar nele abre o menu ou faz a ação (cor = tipo)
--   placa   placa com título, texto e preço (tecla, clique ou toque)
--   botao   só o botão "Segure para ..." perto do ponto
--
-- O servidor (src/server/Interaction) confere tudo; o cliente (src/client/Interaction) só
-- mostra e pede. Guia para os módulos: src/modules/README.md.

local Style = require(script.Parent.Parent.Style)
local Types = require(script.Parent.Types)

local Interaction = {}

Interaction.NAME = "Interaction" -- pasta dos remotes
-- O servidor põe um StringValue (JSON do ponto) com esta etiqueta dentro da peça do ponto.
Interaction.TAG = "PontoDeInteracao"
Interaction.HOLDER = "Interacao"

Interaction.STYLES = { "npc", "circulo", "placa", "botao" }
-- trabalho = amarelo, comercio = verde, crime = vermelho, governo = azul.
Interaction.COLORS = { "trabalho", "comercio", "crime", "governo" }

-- Até onde dá para interagir (studs) e o raio do círculo, quando o módulo não diz.
Interaction.REACH = { npc = 10, placa = 10, botao = 8, circulo = 4 } :: { [string]: number }
-- Folga do servidor sobre o alcance (atraso da rede e altura do personagem).
Interaction.SLACK = 5
-- Altura máxima entre o personagem e o círculo.
Interaction.CIRCLE_HEIGHT = 6
Interaction.MAX_OPTIONS = 60
Interaction.MAX_HOLD = 60

Interaction.REMOTES = {
	-- O jogador usou um ponto (id). Responde { menu?, notice?, close? }.
	Use = { kind = "function", args = { "string" }, rateLimit = { limit = 8, per = 4 } },
	-- O jogador escolheu uma opção (id do ponto, id da opção). Mesma resposta.
	Choose = { kind = "function", args = { "string", "string" }, rateLimit = { limit = 12, per = 4 } },
	-- O jogador fechou o menu.
	Close = { kind = "event", from = "client", args = { "string" } },
	-- O servidor fecha o menu do ponto (id, aviso opcional).
	Closed = { kind = "event", from = "server", args = { "string", "string?" } },
} :: { [string]: Types.RemoteSpec }

export type Look = {
	-- Nomes de cor de Style.World. Pele e cabelo mudam sozinhos de um ponto para outro.
	camisa: string?,
	calca: string?,
	colete: string?,
	gravata: string?,
	chapeu: string?, -- "bone", "capacete" ou "quepe"
	corDoChapeu: string?,
}

export type Option = {
	id: string,
	name: string,
	icon: string?,
	detail: string?,
	price: number?,
	button: string?, -- texto do botão (padrão: Comprar se tem preço, senão Escolher)
	enabled: boolean?, -- false: aparece apagado e não pode ser escolhido
}

export type Menu = {
	title: string,
	text: string?,
	icon: string?,
	options: { Option },
}

-- O que um módulo diz sobre um tipo de ponto dele (ctx.interact.on).
export type Spec = {
	style: string?, -- padrão; o campo `estilo` do ponto vence
	color: string?, -- padrão; o campo `cor` do ponto vence
	title: string?, -- chave de texto, quando o campo `titulo` está vazio
	text: string?, -- chave de texto, quando o campo `texto` está vazio
	icon: string?, -- emoji
	action: string?, -- chave de texto do botão ("Falar", "Abastecer")
	hold: number?, -- segundos segurando (0: um toque só). O círculo ignora.
	label: boolean?, -- o texto do botão é um rótulo ("Água: $8"): não ganha o "Segure para" do hold
	reach: number?, -- alcance em studs (no círculo, o raio; o campo `raio` do ponto vence)
	vehicle: boolean?, -- funciona dirigindo
	offset: CFrame?, -- desloca o estilo em relação à peça do ponto
	look: Look?, -- roupa do atendente
	-- O que muda de um ponto para outro do mesmo tipo, pelos campos dele (ex.: uma prateleira para
	-- cada produto). args entra no texto de action: "@chave" vira o texto traduzido e price, dinheiro.
	-- active = false desliga o ponto. Mudou algo que não é campo? Chame ctx.interact.refresh(tipo).
	-- id é o do ponto (para o que vale só para um deles, como um aparelho ocupado).
	view: ((fields: { [string]: any }, id: string) -> { args: { [string]: any }?, active: boolean? })?,
	-- Alguém usou o ponto. Devolve um menu (abre), um texto (aviso) ou nil.
	use: (player: any, point: any) -> any,
	-- Alguém escolheu uma opção. Devolve um menu (troca), um texto (aviso, o menu fica
	-- aberto) ou nil (fecha).
	choose: ((player: any, point: any, optionId: string) -> any)?,
}

-- O ponto como o cliente recebe.
export type Point = {
	id: string,
	style: string,
	color: string,
	active: boolean,
	title: string?, -- texto escrito pela staff
	titleKey: string?, -- ou a chave de texto
	text: string?,
	textKey: string?,
	price: number?,
	icon: string?,
	actionKey: string,
	args: { [string]: any }?, -- do texto do botão
	hold: number,
	label: boolean?,
	reach: number,
	vehicle: boolean,
	offset: { number }?,
	look: Look?,
}

local function validReach(value: any): boolean
	return type(value) == "number" and value > 0 and value <= 60
end

-- Os campos padrão de um ponto de interação, para o manifesto do módulo:
--   venda = { description = "...", fields = Interaction.fields({ estilo = "npc", cor = "comercio" }, {
--       preco = { type = "number", default = 10, min = 1 },
--   }) }
-- A staff muda qualquer um com /pontos set, até o estilo.
function Interaction.fields(defaults: { [string]: any }?, extra: { [string]: any }?): { [string]: any }
	local values = defaults or {}
	local fields: { [string]: any } = {
		estilo = { type = "choice", options = Interaction.STYLES, default = values.estilo or "placa" },
		cor = { type = "choice", options = Interaction.COLORS, default = values.cor or "trabalho" },
		titulo = { type = "string", default = values.titulo or "", max = 40 },
		texto = { type = "string", default = values.texto or "", max = 120 },
		ativo = { type = "boolean", default = if values.ativo == nil then true else values.ativo },
	}
	for name, field in extra or {} do
		fields[name] = field
	end
	return fields
end

-- O módulo descreveu o ponto direito? Devolve o problema ou nil.
function Interaction.checkSpec(spec: any): string?
	if type(spec) ~= "table" or type(spec.use) ~= "function" then
		return "precisa da função use"
	end
	if spec.view ~= nil and type(spec.view) ~= "function" then
		return "view precisa ser uma função"
	end
	if spec.choose ~= nil and type(spec.choose) ~= "function" then
		return "choose precisa ser uma função"
	end
	if spec.style ~= nil and not table.find(Interaction.STYLES, spec.style) then
		return `estilo desconhecido: {tostring(spec.style)}`
	end
	if spec.color ~= nil and not table.find(Interaction.COLORS, spec.color) then
		return `cor desconhecida: {tostring(spec.color)}`
	end
	if spec.reach ~= nil and not validReach(spec.reach) then
		return "reach precisa ficar entre 0 e 60"
	end
	local hold = spec.hold
	if hold ~= nil and (type(hold) ~= "number" or hold < 0 or hold > Interaction.MAX_HOLD) then
		return `hold precisa ficar entre 0 e {Interaction.MAX_HOLD}`
	end
	for _, name in { "camisa", "calca", "colete", "gravata", "corDoChapeu" } do
		local color = spec.look and spec.look[name]
		if color ~= nil and Style.World[color] == nil then
			return `look.{name}: cor desconhecida: {tostring(color)}`
		end
	end
	return nil
end

local function filled(value: any): string?
	return if type(value) == "string" and value ~= "" then value else nil
end

-- Junta o que o módulo disse com os campos do ponto (os campos vencem).
function Interaction.describe(id: string, spec: Spec, fields: { [string]: any }): Point
	local style = fields.estilo
	if not table.find(Interaction.STYLES, style) then
		style = spec.style or "placa"
	end
	local color = fields.cor
	if not table.find(Interaction.COLORS, color) then
		color = spec.color or "trabalho"
	end
	local reach = spec.reach or Interaction.REACH[style]
	if style == "circulo" then
		-- Um alcance pensado para outro estilo daria um círculo enorme.
		reach = if validReach(fields.raio)
			then fields.raio
			elseif spec.style == "circulo" and spec.reach then spec.reach
			else Interaction.REACH.circulo
	end
	local view = if spec.view then spec.view(fields, id) else {} :: any
	local title, text = filled(fields.titulo), filled(fields.texto)
	return {
		id = id,
		style = style,
		color = color,
		active = fields.ativo ~= false and view.active ~= false,
		title = title,
		titleKey = if title then nil else spec.title,
		text = text,
		textKey = if text then nil else spec.text,
		price = if type(fields.preco) == "number" then fields.preco else nil,
		icon = spec.icon,
		actionKey = spec.action or `core.interact.action.{style}`,
		args = view.args,
		hold = if style == "circulo" then 0 else spec.hold or 0,
		label = if spec.label then true else nil,
		reach = reach,
		vehicle = spec.vehicle == true,
		offset = if spec.offset then { spec.offset:GetComponents() } else nil,
		look = spec.look,
	}
end

-- Onde o ponto fica no mundo (a peça mais o deslocamento do módulo).
function Interaction.place(part: CFrame, offset: { number }?): CFrame
	if offset == nil then
		return part
	end
	return part * (CFrame.new :: any)(table.unpack(offset))
end

-- Quem está neste assento pode usar o ponto? O círculo é para quem está a pé (ou dirigindo,
-- se o módulo quiser); os outros estilos só não aceitam o motorista.
function Interaction.seatAllows(point: Point, seat: Instance?): boolean
	if seat == nil or point.vehicle then
		return true
	end
	return point.style ~= "circulo" and not seat:IsA("VehicleSeat")
end

-- A posição está dentro do círculo? (margin: folga para sair, para não abrir e fechar na borda)
function Interaction.insideCircle(center: Vector3, radius: number, position: Vector3, margin: number?): boolean
	local delta = position - center
	return math.abs(delta.Y) <= Interaction.CIRCLE_HEIGHT
		and Vector2.new(delta.X, delta.Z).Magnitude <= radius + (margin or 0)
end

-- Confere e copia um menu feito por um módulo. Devolve o menu limpo ou nil e o problema.
function Interaction.cleanMenu(menu: any): (Menu?, string?)
	if type(menu) ~= "table" or type(menu.title) ~= "string" then
		return nil, "o menu precisa de title"
	end
	if type(menu.options) ~= "table" then
		return nil, "o menu precisa de options"
	end
	if #menu.options > Interaction.MAX_OPTIONS then
		return nil, `o menu tem opções demais (máximo {Interaction.MAX_OPTIONS})`
	end
	local options: { Option } = {}
	local seen: { [string]: boolean } = {}
	for index, option in menu.options do
		if type(option) ~= "table" or type(option.id) ~= "string" or type(option.name) ~= "string" then
			return nil, `opção {index}: precisa de id e name`
		end
		if seen[option.id] then
			return nil, `opção {index}: id repetido: {option.id}`
		end
		if option.price ~= nil and type(option.price) ~= "number" then
			return nil, `opção {index}: price precisa ser um número`
		end
		seen[option.id] = true
		table.insert(options, {
			id = option.id,
			name = option.name,
			icon = option.icon,
			detail = option.detail,
			price = option.price,
			button = option.button,
			enabled = option.enabled ~= false,
		})
	end
	return { title = menu.title, text = menu.text, icon = menu.icon, options = options }, nil
end

-- A opção existe no menu e pode ser escolhida?
function Interaction.canChoose(menu: Menu, optionId: string): boolean
	for _, option in menu.options do
		if option.id == optionId then
			return option.enabled ~= false
		end
	end
	return false
end

return Interaction
