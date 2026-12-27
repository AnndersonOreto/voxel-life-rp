--!strict
-- Regras do chat, sem nada do Roblox (fáceis de testar): os canais, quem ouve cada um, o
-- apelido e a dica do que falta escrever num comando.

local Phone = require(game:GetService("ReplicatedStorage").Shared.Core.Phone)

local Rules = {}

-- Um canal do chat.
--   channel   nome do TextChannel do Roblox (é ele que filtra e aceita denúncia)
--   command   comando que fala nele (nil = a fala normal, sem comando)
--   distance  valor de Config com o alcance em studs (nil = não depende da distância)
--   bubble    mostra o balão em cima da cabeça
export type Kind = {
	name: string,
	channel: string,
	command: string?,
	distance: string?,
	bubble: boolean,
}

Rules.KINDS = {
	{ name = "say", channel = "RBXGeneral", distance = "sayDistance", bubble = true },
	{ name = "whisper", channel = "VoxelWhisper", command = "s", distance = "whisperDistance", bubble = true },
	{ name = "shout", channel = "VoxelShout", command = "g", distance = "shoutDistance", bubble = true },
	{ name = "me", channel = "VoxelMe", command = "me", distance = "sayDistance", bubble = true },
	{ name = "faction", channel = "VoxelFaction", command = "f", bubble = false },
	{ name = "staff", channel = "VoxelStaff", command = "sc", bubble = false },
} :: { Kind }

local byChannel: { [string]: Kind } = {}
local byCommand: { [string]: Kind } = {}
for _, kind in Rules.KINDS do
	byChannel[kind.channel] = kind
	if kind.command then
		byCommand[kind.command] = kind
	end
end

function Rules.kindOfChannel(channel: string): Kind?
	return byChannel[channel]
end

function Rules.kindOfCommand(command: string): Kind?
	return byCommand[command]
end

-- Conversas particulares e de time que o Roblox cria sozinho: aqui não existem (longe, só
-- pelo telefone).
function Rules.isPrivate(channel: string): boolean
	return string.match(channel, "^RBXWhisper") ~= nil or string.match(channel, "^RBXTeam") ~= nil
end

-- As conversas do celular (módulo Messages) aparecem no aparelho, e não na janela do chat.
function Rules.isPhone(channel: string): boolean
	return string.sub(channel, 1, #Phone.CHANNEL) == Phone.CHANNEL
end

-- Quem está em `to` ouve o que foi dito em `from`?
function Rules.hears(from: Vector3?, to: Vector3?, distance: number): boolean
	return from ~= nil and to ~= nil and (from - to).Magnitude <= distance
end

-- O que vem depois do comando: "/s  oi, tudo bem" -> "oi, tudo bem".
function Rules.body(text: string): string
	local rest = string.match(text, "^%s*/%S+%s+(.-)%s*$")
	return rest or ""
end

-- Segundos que faltam para poder falar de novo no modo lento (0 = pode).
function Rules.slowLeft(lastAt: number?, now: number, seconds: number): number
	if lastAt == nil or seconds <= 0 then
		return 0
	end
	return math.max(0, math.ceil(lastAt + seconds - now))
end

Rules.NICK_MIN = 3
Rules.NICK_MAX = 20

-- Nome curto pronto para guardar (apelido, tag), ou nil se não serve. Só letras (com acento), números, espaço,
-- ponto, traço e _.
function Rules.cleanName(text: string, min: number, max: number): string?
	local clean = string.gsub(string.match(text, "^%s*(.-)%s*$") or "", "%s+", " ")
	local length = utf8.len(clean)
	if length == nil or length < min or length > max then
		return nil
	end
	for _, code in utf8.codes(clean) do
		local letter = code >= 0xC0 and code <= 0x24F and code ~= 0xD7 and code ~= 0xF7
		if not letter and not (code < 128 and string.match(string.char(code), "^[%w _%.%-]$")) then
			return nil
		end
	end
	return clean
end

function Rules.nick(text: string): string?
	return Rules.cleanName(text, Rules.NICK_MIN, Rules.NICK_MAX)
end

-- Uma parte da dica: "done" (já escrita), "now" (o que escrever agora) ou "next".
export type HintPart = { text: string, state: string }

-- Divide a sintaxe ("/eco give <jogador> <valor>") conforme o que já foi digitado.
function Rules.hint(usage: string, typed: string): { HintPart }
	local words = {}
	local index = 1
	while index <= #usage do
		local first = string.sub(usage, index, index)
		if first == " " then
			index += 1
		else
			-- Dentro de <> e [] pode ter espaço: "[-c cidade]".
			local close = if first == "<" then ">" elseif first == "[" then "]" else nil
			local finish = if close
				then string.find(usage, close, index, true)
				else (string.find(usage, " ", index, true) or (#usage + 1)) - 1
			finish = finish or #usage
			table.insert(words, string.sub(usage, index, finish))
			index = (finish :: number) + 1
		end
	end
	local written = 0
	local open = false -- a última palavra ainda está sendo escrita
	local quoted = false
	local inWord = false
	for char in string.gmatch(typed, ".") do
		if char == '"' then
			quoted = not quoted
		end
		local blank = char == " " and not quoted
		if not blank and not inWord then
			written += 1
		end
		inWord = not blank
	end
	open = inWord
	local now = if open then written else written + 1
	now = math.min(now, #words)
	local parts = {}
	for position, word in words do
		local state = if position < now then "done" elseif position == now then "now" else "next"
		table.insert(parts, { text = word, state = state })
	end
	return parts
end

return Rules
