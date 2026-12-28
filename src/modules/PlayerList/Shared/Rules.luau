--!strict
-- As regras da lista de jogadores (funções puras): quem aparece, a ordem e o lugar de cada linha.

local Rules = {}

-- Atributo no Player com o aparelho, e os que existem. No console não há nenhum dos dois.
Rules.DEVICE = "Device"
Rules.DEVICES = { "pc", "phone" }

function Rules.device(facts: { console: boolean, touch: boolean, mouse: boolean }): string?
	if facts.console then
		return nil
	end
	-- Um notebook com tela de toque também tem mouse: conta como PC.
	return if facts.touch and not facts.mouse then "phone" else "pc"
end

-- rank: a posição do cargo da staff (1 = o maior) ou nil. hidden: está no /vanish.
export type Entry = { name: string, rank: number?, level: number, hidden: boolean }

-- Quem está no /vanish só aparece para a staff, e também não entra na contagem.
function Rules.visible(entry: Entry, viewerIsStaff: boolean): boolean
	return viewerIsStaff or not entry.hidden
end

-- Staff primeiro, do maior cargo ao menor; depois do maior nível ao menor; empate, pelo nome.
function Rules.before(a: Entry, b: Entry): boolean
	local rankA, rankB = a.rank or math.huge, b.rank or math.huge
	if rankA ~= rankB then
		return rankA < rankB
	end
	if a.level ~= b.level then
		return a.level > b.level
	end
	return string.lower(a.name) < string.lower(b.name)
end

-- A coluna e a linha (a partir de 0) do item index. down: enche uma coluna e passa para a outra
-- (PC, onde cabem todos); sem down, vai de lado, que é melhor para rolar.
function Rules.place(index: number, count: number, columns: number, down: boolean): (number, number)
	if down then
		local rows = Rules.rows(count, columns)
		return (index - 1) // rows, (index - 1) % rows
	end
	return (index - 1) % columns, (index - 1) // columns
end

-- Uma coluna no meio da tela; a segunda só quando passa de limit jogadores.
function Rules.columns(count: number, limit: number): number
	return if count > limit then 2 else 1
end

function Rules.rows(count: number, columns: number): number
	return math.max(1, math.ceil(count / columns))
end

return Rules
