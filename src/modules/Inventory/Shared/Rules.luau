--!strict
-- As regras do inventário (VOX-37), sem serviços: o servidor decide com elas e o cliente usa
-- as mesmas para a tela responder na hora.
--
-- São 36 espaços: 1 a 9 na barra, 10 a 18 no inventário, 19 a 27 na mochila e 28 a 36 no VIP.
-- Quem perde o VIP tira o que ficou lá, mas não põe mais nada.

local Rules = {}

Rules.COLUMNS = 9
Rules.SIZE = 36
Rules.BAR, Rules.EXTRA, Rules.BACKPACK, Rules.VIP = 1, 2, 3, 4 -- as linhas

export type Stack = {
	id: string,
	n: number,
	data: { [string]: any }?, -- estado próprio (ex.: balas na arma); não junta com outra pilha
}
export type Bag = {
	slots: { [string]: Stack }, -- "1" a "36"
	backpack: boolean,
	vip: boolean,
}
-- Quantos cabem numa pilha deste item.
export type MaxOf = (id: string) -> number

function Rules.row(slot: number): number
	return (slot - 1) // Rules.COLUMNS + 1
end

function Rules.valid(slot: any): boolean
	return type(slot) == "number" and slot % 1 == 0 and slot >= 1 and slot <= Rules.SIZE
end

-- Dá para pôr coisas nesta linha?
function Rules.open(bag: Bag, row: number): boolean
	return row <= Rules.EXTRA or (row == Rules.BACKPACK and bag.backpack) or (row == Rules.VIP and bag.vip)
end

function Rules.get(bag: Bag, slot: number): Stack?
	return bag.slots[tostring(slot)]
end

local function put(bag: Bag, slot: number, stack: Stack?)
	bag.slots[tostring(slot)] = if stack and stack.n > 0 then stack else nil
end

function Rules.copy(stack: Stack, amount: number?): Stack
	return { id = stack.id, n = amount or stack.n, data = if stack.data then table.clone(stack.data) else nil }
end

local function joins(a: Stack, b: Stack): boolean
	return a.id == b.id and a.data == nil and b.data == nil
end

-- Tira do espaço. Sem amount, a pilha toda.
function Rules.remove(bag: Bag, slot: number, amount: number?): Stack?
	local stack = Rules.get(bag, slot)
	if stack == nil then
		return nil
	end
	local taken = math.clamp(math.floor(amount or stack.n), 1, stack.n)
	local out = Rules.copy(stack, taken)
	put(bag, slot, Rules.copy(stack, stack.n - taken))
	return out
end

-- Leva de um espaço a outro: ocupa o vazio, junta com o igual ou troca de lugar com o
-- diferente (só a pilha toda). Devolve se mudou alguma coisa.
function Rules.move(bag: Bag, from: number, to: number, amount: number?, maxOf: MaxOf): boolean
	if not (Rules.valid(from) and Rules.valid(to)) or from == to then
		return false
	end
	local stack = Rules.get(bag, from)
	if stack == nil or not Rules.open(bag, Rules.row(to)) then
		return false
	end
	local count = math.clamp(math.floor(amount or stack.n), 1, stack.n)
	local target = Rules.get(bag, to)
	if target == nil then
		put(bag, to, Rules.copy(stack, count))
		put(bag, from, Rules.copy(stack, stack.n - count))
		return true
	end
	if joins(stack, target) then
		local moved = math.min(count, maxOf(stack.id) - target.n)
		if moved <= 0 then
			return false
		end
		put(bag, to, Rules.copy(target, target.n + moved))
		put(bag, from, Rules.copy(stack, stack.n - moved))
		return true
	end
	if count < stack.n or not Rules.open(bag, Rules.row(from)) then
		return false
	end
	put(bag, to, stack)
	put(bag, from, target)
	return true
end

-- Guarda nos espaços da lista de linhas: completa as pilhas iguais e depois ocupa os vazios.
-- Devolve quantos sobraram.
local function fill(bag: Bag, stack: Stack, rows: { number }, maxOf: MaxOf): number
	local left = stack.n
	local max = if stack.data then 1 else maxOf(stack.id)
	for _, empty in { false, true } do
		for _, row in rows do
			if not Rules.open(bag, row) then
				continue
			end
			for slot = (row - 1) * Rules.COLUMNS + 1, row * Rules.COLUMNS do
				if left <= 0 then
					return 0
				end
				local target = Rules.get(bag, slot)
				if empty and target == nil then
					local moved = math.min(left, max)
					put(bag, slot, Rules.copy(stack, moved))
					left -= moved
				elseif not empty and target and joins(target, stack) and target.n < max then
					local moved = math.min(left, max - target.n)
					put(bag, slot, Rules.copy(target, target.n + moved))
					left -= moved
				end
			end
		end
	end
	return left
end

local ALL = { Rules.BAR, Rules.EXTRA, Rules.BACKPACK, Rules.VIP }

-- Guarda onde couber. Devolve quantos sobraram.
function Rules.add(bag: Bag, stack: Stack, maxOf: MaxOf): number
	return fill(bag, stack, ALL, maxOf)
end

-- Devolve ao espaço de onde saiu; se ele foi ocupado, onde couber. Devolve quantos sobraram.
function Rules.putBack(bag: Bag, slot: number, stack: Stack, maxOf: MaxOf): number
	local target = Rules.get(bag, slot)
	if target == nil then
		put(bag, slot, stack)
		return 0
	elseif joins(stack, target) and target.n + stack.n <= maxOf(stack.id) then
		put(bag, slot, Rules.copy(target, target.n + stack.n))
		return 0
	end
	return Rules.add(bag, stack, maxOf)
end

-- Shift + clique: da barra para o resto e do resto para a barra.
function Rules.quick(bag: Bag, from: number, maxOf: MaxOf): boolean
	local stack = if Rules.valid(from) then Rules.get(bag, from) else nil
	if stack == nil then
		return false
	end
	local rows = if Rules.row(from) == Rules.BAR then { Rules.EXTRA, Rules.BACKPACK, Rules.VIP } else { Rules.BAR }
	local left = fill(bag, stack, rows, maxOf)
	put(bag, from, Rules.copy(stack, left))
	return left < stack.n
end

function Rules.count(bag: Bag, id: string): number
	local total = 0
	for _, stack in bag.slots do
		if stack.id == id then
			total += stack.n
		end
	end
	return total
end

-- Quantos deste item ainda cabem.
function Rules.room(bag: Bag, id: string, maxOf: MaxOf): number
	local total = 0
	for slot = 1, Rules.SIZE do
		if Rules.open(bag, Rules.row(slot)) then
			local stack = Rules.get(bag, slot)
			if stack == nil then
				total += maxOf(id)
			elseif stack.id == id and stack.data == nil then
				total += math.max(0, maxOf(id) - stack.n)
			end
		end
	end
	return total
end

-- Tira a quantidade pedida, começando do fim (a barra fica por último). Tudo ou nada.
function Rules.take(bag: Bag, id: string, amount: number): boolean
	if not (amount > 0 and Rules.count(bag, id) >= amount) then -- assim o NaN também não passa
		return false
	end
	local left = amount
	for slot = Rules.SIZE, 1, -1 do
		local stack = Rules.get(bag, slot)
		if left > 0 and stack and stack.id == id then
			local removed = math.min(left, stack.n)
			Rules.remove(bag, slot, removed)
			left -= removed
		end
	end
	return true
end

function Rules.cloneSlots(slots: { [string]: Stack }): { [string]: Stack }
	local copy = {}
	for slot, stack in slots do
		copy[slot] = Rules.copy(stack)
	end
	return copy
end

-- Um pedido do jogador. O cliente aplica na hora e o servidor confere com a mesma função.
-- Devolve se mudou e, ao largar, a pilha que saiu.
export type Action = { kind: string, from: number, to: number, amount: number }
function Rules.apply(bag: Bag, action: Action, maxOf: MaxOf): (boolean, Stack?)
	local amount = if action.amount > 0 then action.amount else nil
	if action.kind == "move" then
		return Rules.move(bag, action.from, action.to, amount, maxOf), nil
	elseif action.kind == "quick" then
		return Rules.quick(bag, action.from, maxOf), nil
	elseif action.kind == "drop" and Rules.valid(action.from) then
		local stack = Rules.remove(bag, action.from, amount)
		return stack ~= nil, stack
	end
	return false, nil
end

return Rules
