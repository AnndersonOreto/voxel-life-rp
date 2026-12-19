--!strict
-- Lista de sinalizações de um jogador (funções puras). Sinalizações iguais (mesmo tipo e
-- mesmo detalhe) em pouco tempo viram uma só, com contagem, para a lista não encher.

local Flags = {}

-- Quantas guardar por jogador (as mais antigas saem).
Flags.MAX = 50
-- Mesma sinalização dentro deste tempo (segundos) soma na anterior.
Flags.MERGE_WINDOW = 60
-- Tamanho máximo do detalhe salvo.
Flags.MAX_DETAIL = 200

export type Entry = {
	kind: string, -- "speed", "teleport", "noclip", "remote", "spam", "distance", "money"...
	detail: string,
	count: number,
	firstAt: number, -- os.time()
	lastAt: number,
	city: string?,
	module: string?,
}

-- Junta uma sinalização na lista. Devolve a entrada criada ou atualizada.
function Flags.add(list: { Entry }, kind: string, detail: string, now: number, city: string?, module: string?): Entry
	local text = string.sub(detail, 1, Flags.MAX_DETAIL)
	for index = #list, 1, -1 do
		local entry = list[index]
		if now - entry.lastAt > Flags.MERGE_WINDOW then
			break
		end
		if entry.kind == kind and entry.detail == text then
			entry.count += 1
			entry.lastAt = now
			return entry
		end
	end
	local entry: Entry = {
		kind = kind,
		detail = text,
		count = 1,
		firstAt = now,
		lastAt = now,
		city = city,
		module = module,
	}
	table.insert(list, entry)
	while #list > Flags.MAX do
		table.remove(list, 1)
	end
	return entry
end

return Flags
