--!strict
-- Contas do Cash, sem serviços: o saldo, os pacotes, os itens da loja e o tempo dos efeitos.

local Rules = {}

Rules.MAX = 1e9
Rules.HISTORY = 50 -- movimentações guardadas
Rules.STAFF_SHOWN = 15 -- linhas do /cash history

-- Quanto Cash vem em cada pacote. O preço em Robux mora no Roblox (src/shared/Products.luau).
export type Pack = { key: string, amount: number }
Rules.PACKS = {
	{ key = "cash_100", amount = 100 },
	{ key = "cash_550", amount = 550 },
	{ key = "cash_1200", amount = 1200 },
	{ key = "cash_2600", amount = 2600 },
} :: { Pack }

-- O que a loja vende, na ordem da tela. price: a chave do preço na configuração do módulo.
-- Os textos são cash.item.<id> e cash.item.<id>.info.
export type Item = { id: string, price: string }
Rules.ITEMS = {
	{ id = "energetico", price = "energeticoPrice" },
	{ id = "kit_premium", price = "kitPrice" },
} :: { Item }

-- at: quando (os.time). key: chave de texto do motivo. n: quanto entrou (+) ou saiu (-).
export type Entry = { at: number, key: string, args: { [string]: any }?, n: number }
export type Section = {
	cash: number,
	history: { Entry },
	effects: { [string]: number }, -- item -> segundos de jogo que faltam
	used: { [string]: number }, -- item -> quando foi usado (os.time)
}
-- upTo: tira até onde der.
export type Operation = { n: number, at: number, key: string, args: { [string]: any }?, upTo: boolean? }

function Rules.item(id: string): Item?
	for _, item in Rules.ITEMS do
		if item.id == id then
			return item
		end
	end
	return nil
end

function Rules.ids(): { string }
	local ids = {}
	for _, item in Rules.ITEMS do
		table.insert(ids, item.id)
	end
	return ids
end

function Rules.valid(operation: any): boolean
	return type(operation) == "table"
		and type(operation.n) == "number"
		and operation.n % 1 == 0
		and math.abs(operation.n) <= Rules.MAX
		and type(operation.at) == "number"
		and type(operation.key) == "string"
end

-- Muda o saldo e anota. false: não tem o bastante, ou passou do teto.
function Rules.apply(section: Section, operation: Operation): boolean
	local amount = operation.n
	if operation.upTo then
		amount = math.max(amount, -section.cash)
	end
	local after = section.cash + amount
	if after < 0 or after > Rules.MAX then
		return false
	end
	section.cash = after
	table.insert(section.history, 1, { at = operation.at, key = operation.key, args = operation.args, n = amount })
	for index = #section.history, Rules.HISTORY + 1, -1 do
		table.remove(section.history, index)
	end
	return true
end

-- Quanto falta para usar de novo, em segundos (0 = já pode).
function Rules.wait(usedAt: number?, now: number, minutes: number): number
	return if usedAt then math.max(0, usedAt + minutes * 60 - now) else 0
end

-- 754 -> "12:34"; acima de uma hora, "1:02:34".
function Rules.clock(seconds: number): string
	local whole = math.max(0, math.ceil(seconds))
	local hours, minutes, rest = whole // 3600, whole % 3600 // 60, whole % 60
	return if hours > 0
		then string.format("%d:%02d:%02d", hours, minutes, rest)
		else string.format("%d:%02d", minutes, rest)
end

return Rules
