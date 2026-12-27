--!strict
-- Regras dos contatos, sem estado: o que muda nas listas de um jogador (o "livro" dele).

local Rules = {}

Rules.MAX_PENDING = 40 -- pedidos guardados de cada lado; o mais velho sai
Rules.MAX_BLOCKED = 200

export type Entry = { name: string, at: number }
export type Book = {
	friends: { [string]: Entry },
	sent: { [string]: Entry },
	received: { [string]: Entry },
	blocked: { [string]: Entry },
}

function Rules.count(list: { [string]: Entry }): number
	local count = 0
	for _ in list do
		count += 1
	end
	return count
end

-- O que esta pessoa é no livro: "blocked", "friend", "received", "sent" ou nil.
function Rules.status(book: Book, userId: number): string?
	local key = tostring(userId)
	if book.blocked[key] then
		return "blocked"
	elseif book.friends[key] then
		return "friend"
	elseif book.received[key] then
		return "received"
	end
	return if book.sent[key] then "sent" else nil
end

-- Deixa no máximo max, tirando os mais velhos.
function Rules.trim(list: { [string]: Entry }, max: number)
	local extra = Rules.count(list) - max
	while extra > 0 do
		local oldest: string? = nil
		for key, entry in list do
			if oldest == nil or entry.at < list[oldest].at then
				oldest = key
			end
		end
		list[oldest :: string] = nil
		extra -= 1
	end
end

-- Esquece os pedidos sem resposta há mais de seconds.
function Rules.expire(book: Book, now: number, seconds: number)
	for _, list in { book.sent, book.received } do
		for key, entry in list do
			if now - entry.at > seconds then
				list[key] = nil
			end
		end
	end
end

function Rules.forget(book: Book, userId: number)
	local key = tostring(userId)
	book.friends[key], book.sent[key], book.received[key] = nil, nil, nil
end

-- O outro lado mandou: "request" (pediu), "accepted" (aceitou o meu pedido) ou "gone" (cancelou,
-- recusou, desfez ou bloqueou). Devolve se é novidade para avisar o jogador.
function Rules.hear(book: Book, kind: string, from: number, name: string, now: number): boolean
	local key = tostring(from)
	if kind == "gone" then
		Rules.forget(book, from)
		return false
	end
	if book.blocked[key] then
		return false
	end
	if kind == "request" then
		if book.friends[key] then
			return false
		elseif book.sent[key] then
			-- Os dois pediram ao mesmo tempo.
			Rules.forget(book, from)
			book.friends[key] = { name = name, at = now }
			return false
		end
		local new = book.received[key] == nil
		book.received[key] = { name = name, at = now }
		Rules.trim(book.received, Rules.MAX_PENDING)
		return new
	elseif kind == "accepted" and book.sent[key] then
		Rules.forget(book, from)
		book.friends[key] = { name = name, at = now }
		return true
	end
	return false
end

return Rules
