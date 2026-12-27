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
Rules.HOUR = 3600 -- janela do limite de transferência
Rules.STAFF_SHOWN = 15 -- linhas do /eco history

-- A tela do painel do Tesouro: a etiqueta e o atributo com o valor.
Rules.TREASURY_TAG = "TelaDoTesouro"
Rules.TREASURY_VALUE = "Valor"

-- Os prédios com caixa eletrônico, com o nome no texto eco.place.<nome>.
Rules.PLACES = {
	banco = true,
	caixa_da_praia = true,
	caixa_do_residencial = true,
	caixa_industrial = true,
	delegacia = true,
	estacao_centro = true,
	hospital = true,
	hotel = true,
	jornal = true,
	mercado = true,
	posto_1 = true,
	terminal = true,
}

-- O nome do lugar de um caixa pelo id do ponto ("estacao-centro-atm-2"), ou nil se ele foi posto à
-- mão pela staff.
function Rules.placeOf(id: string): string?
	local building = string.match(id, "^(.+)%-atm%-%d+$")
	local place = building and string.gsub(building, "%-", "_")
	return if place and Rules.PLACES[place] then place else nil
end

export type Machine = { place: string?, position: Vector3 }

-- O caixa mais perto e a distância em studs.
function Rules.nearest(machines: { Machine }, here: Vector3): (Machine?, number)
	local best: Machine? = nil
	local distance = math.huge
	for _, machine in machines do
		local far = (machine.position - here).Magnitude
		if far < distance then
			best, distance = machine, far
		end
	end
	return best, distance
end

Rules.BANK = "bank"
Rules.WALLET = "wallet"

-- at: quando (os.time). key: chave de texto do motivo. n: quanto entrou (+) ou saiu (-);
-- entre banco e carteira, o valor, com move = true.
export type Entry = { at: number, key: string, args: { [string]: any }?, n: number, move: boolean? }
export type Money = { bank: number, wallet: number, history: { Entry } }
-- O que já foi transferido, somado por minuto, do mais velho para o mais novo.
export type Sent = { at: number, n: number }
-- O que chega na conta de um jogador, aqui ou fora do jogo. Numa transferência, a ponta de quem
-- paga (n < 0) ou de quem recebe; counted: conta no limite por hora; undo: devolve a quem pagou.
-- Da staff: upTo (tira até onde der), set (a conta passa a ter isto), reset (o banco volta a isto e
-- a carteira zera) e freeze (congela ou descongela).
export type Operation = {
	account: string,
	n: number,
	at: number,
	key: string,
	args: { [string]: any }?,
	counted: boolean?,
	undo: boolean?,
	upTo: boolean?,
	set: number?,
	reset: number?,
	freeze: boolean?,
}
export type Account = Money & { sent: { Sent }, frozen: boolean? }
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

-- Quanto o jogador transferiu na última hora. Esquece o que já passou.
function Rules.sentInHour(sent: { Sent }, now: number): number
	while sent[1] and now - sent[1].at >= Rules.HOUR do
		table.remove(sent, 1)
	end
	local total = 0
	for _, item in sent do
		total += item.n
	end
	return total
end

-- Anota uma transferência. No mesmo minuto vira um item só, com a hora da mais nova.
local function addSent(sent: { Sent }, now: number, amount: number)
	local last = sent[#sent]
	if last and now // 60 == last.at // 60 then
		last.at = now
		last.n += amount
	else
		table.insert(sent, { at = now, n = amount })
	end
end

-- Uma transferência não chegou: ela deixa de contar.
local function removeSent(sent: { Sent }, amount: number)
	for index = #sent, 1, -1 do
		local part = math.min(amount, sent[index].n)
		sent[index].n -= part
		amount -= part
		if sent[index].n == 0 then
			table.remove(sent, index)
		end
	end
end

-- Aplica uma operação. Devolve nil, ou por que não deu.
function Rules.apply(money: Account, operation: Operation): string?
	local amount = operation.n
	if operation.freeze ~= nil then
		money.frozen = operation.freeze
		return nil
	elseif operation.reset then
		amount = operation.reset - money.bank - money.wallet
		money.bank, money.wallet = operation.reset, 0
		table.clear(money.sent)
	elseif operation.set then
		amount = operation.set - (money :: any)[operation.account]
	elseif operation.upTo then
		amount = -math.min(-amount, (money :: any)[operation.account])
	end
	local entry: Entry = { at = operation.at, key = operation.key, args = operation.args, n = amount }
	if operation.reset then
		record(money, entry)
		return nil
	elseif not Rules.change(money, operation.account, amount, entry) then
		return "sem saldo ou acima do teto"
	end
	if operation.counted and operation.undo then
		removeSent(money.sent, operation.n)
	elseif operation.counted then
		addSent(money.sent, operation.at, -operation.n)
	end
	return nil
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
