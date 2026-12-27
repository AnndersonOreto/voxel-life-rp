--!strict
-- Contas do dinheiro, sem serviços: valores inteiros, nunca negativos, e uma linha no extrato
-- para cada movimentação.

local Rules = {}

-- Acima disto um número do Roblox ainda é exato, com folga para as somas.
Rules.MAX = 1e12
Rules.HISTORY = 50 -- linhas guardadas
Rules.SHOWN = 12 -- linhas na tela do caixa
Rules.TOP = 50 -- ricos guardados
Rules.TOP_SHOWN = 10
Rules.QUICK = { 50, 100, 500 }

Rules.BANK = "bank"
Rules.WALLET = "wallet"

-- at: quando (os.time). key: chave de texto do motivo. n: quanto entrou (+) ou saiu (-);
-- entre banco e carteira, o valor, com move = true.
export type Entry = { at: number, key: string, args: { [string]: any }?, n: number, move: boolean? }
export type Money = { bank: number, wallet: number, history: { Entry } }
export type Rich = { id: number, name: string, total: number }

function Rules.valid(amount: any): boolean
	return type(amount) == "number" and amount >= 1 and amount <= Rules.MAX and amount % 1 == 0
end

local function record(money: Money, entry: Entry)
	table.insert(money.history, 1, entry)
	for index = #money.history, Rules.HISTORY + 1, -1 do
		table.remove(money.history, index)
	end
end

-- Põe (amount > 0) ou tira dinheiro de uma conta. false: não tem o bastante, ou passou do teto.
function Rules.change(money: Money, account: string, amount: number, entry: Entry): boolean
	local after = (money :: any)[account] + amount
	if after < 0 or after > Rules.MAX then
		return false
	end
	(money :: any)[account] = after
	record(money, entry)
	return true
end

-- Passa dinheiro de uma conta para a outra.
function Rules.move(money: Money, from: string, amount: number, entry: Entry): boolean
	local to = if from == Rules.BANK then Rules.WALLET else Rules.BANK
	local accounts: any = money
	if accounts[from] < amount or accounts[to] + amount > Rules.MAX then
		return false
	end
	accounts[from] -= amount
	accounts[to] += amount
	record(money, entry)
	return true
end

-- Quanto se perde da carteira ao morrer (os centavos ficam com o jogador).
function Rules.deathLoss(wallet: number, percent: number): number
	return math.floor(wallet * math.clamp(percent, 0, 100) / 100)
end

-- Atualiza a lista dos mais ricos, do maior para o menor.
function Rules.rank(list: { Rich }, id: number, name: string, total: number)
	for index = #list, 1, -1 do
		if list[index].id == id then
			table.remove(list, index)
		end
	end
	local place = 1
	while list[place] and list[place].total >= total do
		place += 1
	end
	if place <= Rules.TOP then
		table.insert(list, place, { id = id, name = name, total = total })
		list[Rules.TOP + 1] = nil
	end
end

-- O que o jogador digitou no caixa: só os algarismos, até o teto.
function Rules.typed(text: string): number
	local digits = string.sub((string.gsub(text, "%D", "")), 1, 13)
	return math.min(tonumber(digits) or 0, Rules.MAX)
end

return Rules
