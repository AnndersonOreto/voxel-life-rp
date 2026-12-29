--!strict
-- Runtime do Eco no servidor: a conta do banco, a carteira, os caixas, a perda ao morrer e as
-- transferências entre jogadores. Os comandos da staff estão em Staff e o Tesouro em Treasury.
--
-- Para os outros módulos (amount é sempre um inteiro maior que zero):
--   Eco.get(player)                               -- { bank, wallet }, ou nil: ainda carregando
--   Eco.add(player, "bank", 500, "loja.reason")   -- entrou dinheiro; false: não deu
--   Eco.take(player, "wallet", 60, "loja.reason", { item = "..." }) -- false: não tem o bastante
--   Eco.move(player, "bank", 100)                 -- do banco para a carteira ("wallet": o contrário)
--   Eco.payAsync(player, { userId, name, player? }, 100, "pay") -- transferência entre jogadores
--   Eco.frozen(player)                            -- a staff congelou a conta (não saca nem transfere)
--   Eco.deferDeath()                              -- quem chamou passa a chamar Eco.died (o Hospital)
--   Eco.tax(120)                                  -- imposto: soma no Tesouro da cidade
--   Eco.Changed:Connect(fn(player))
-- "loja.reason" é a chave do texto que aparece no extrato. Cobre primeiro e entregue depois, só
-- se take devolver true.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.Eco.Rules)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Staff = require(script.Staff)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Treasury = require(script.Treasury)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Eco = {}

Eco.Changed = Signal.new()
Eco.PAY_SECONDS = 2 -- entre um pagamento e outro do mesmo jogador

local KINDS = { "caixa_eletronico", "atendente" }

-- O que mexe no Roblox de verdade (os testes trocam).
Eco.services = {
	now = os.time,
	-- Onde o jogador está, ou nil se ele está morto ou sem personagem.
	position = function(player: any): Vector3?
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = humanoid and humanoid.RootPart
		return if root and humanoid.Health > 0 then root.Position else nil
	end,
}

local context: Types.Context
local treasury: any
local deathDeferred = false

local function checkAmount(amount: any)
	if not Rules.valid(amount) then
		error(`Eco: valor inválido: {tostring(amount)}`, 3)
	end
end

local function checkAccount(account: any)
	if account ~= Rules.BANK and account ~= Rules.WALLET then
		error(`Eco: conta inválida: {tostring(account)}`, 3)
	end
end

local function money(player: any, amount: number): string
	return Text.money(context.language(player), amount)
end

-- O dinheiro mudou: avisa o cliente dele, os outros módulos e a lista dos mais ricos.
local function changed(player: any, section: any)
	local shown = {}
	for index = 1, math.min(#section.history, Rules.SHOWN) do
		shown[index] = section.history[index]
	end
	context.net:fire("State", player, { bank = section.bank, wallet = section.wallet, history = shown })
	local city = context.data.city()
	if city then
		Rules.rank(city.top, player.UserId, player.Name, section.bank + section.wallet)
	end
	Eco.Changed:Fire(player)
end

function Eco.get(player: any): { bank: number, wallet: number }?
	local section = context.data.player(player)
	return if section and section.started then { bank = section.bank, wallet = section.wallet } else nil
end

-- A staff congelou a conta: não saca, não transfere e não paga em mãos, mas recebe e deposita.
function Eco.frozen(player: any): boolean
	local section = context.data.player(player)
	return section ~= nil and section.frozen
end

-- Quanto há no Tesouro da cidade, ou nil: ainda carregando.
function Eco.treasury(): number?
	return treasury.get()
end

local function change(player: any, account: string, amount: number, key: string, args: { [string]: any }?): boolean
	local section = context.data.player(player)
	if section == nil or not section.started then
		return false
	end
	local entry = { at = Eco.services.now(), key = key, args = args, n = amount }
	if not Rules.change(section, account, amount, entry) then
		return false
	end
	changed(player, section)
	return true
end

function Eco.add(player: any, account: string, amount: number, key: string, args: { [string]: any }?): boolean
	checkAccount(account)
	checkAmount(amount)
	return change(player, account, amount, key, args)
end

function Eco.take(player: any, account: string, amount: number, key: string, args: { [string]: any }?): boolean
	checkAccount(account)
	checkAmount(amount)
	return change(player, account, -amount, key, args)
end

-- Um imposto pago: soma no Tesouro da cidade. Tire do jogador antes. false: os dados da cidade
-- ainda não carregaram.
function Eco.tax(amount: number): boolean
	checkAmount(amount)
	return treasury.change(amount)
end

function Eco.move(player: any, from: string, amount: number): boolean
	checkAccount(from)
	checkAmount(amount)
	local section = context.data.player(player)
	if section == nil or not section.started then
		return false
	end
	local key = if from == Rules.BANK then "eco.entry.withdraw" else "eco.entry.deposit"
	if not Rules.move(section, from, amount, { at = Eco.services.now(), key = key, n = amount, move = true }) then
		return false
	end
	changed(player, section)
	return true
end

-- O jogador morreu: parte da carteira some da economia. O banco não muda. Devolve quanto perdeu.
-- quiet: sem o aviso (quem chamou mostra de outro jeito).
function Eco.died(player: any, quiet: boolean?): number
	local have = Eco.get(player)
	local loss = if have then Rules.deathLoss(have.wallet, context.config.deathLoss) else 0
	if have and loss > 0 and Eco.take(player, Rules.WALLET, loss, "eco.entry.death") then
		if not quiet then
			local args = { amount = money(player, loss), left = money(player, have.wallet - loss) }
			context.hud.label(player, "esquerda", "eco.death", args, { seconds = 10 })
		end
		return loss
	end
	return 0
end

function Eco.deferDeath()
	deathDeferred = true
end

local function atCounter(player: any): boolean
	local position = Eco.services.position(player)
	if position == nil then
		return false
	end
	for _, kind in KINDS do
		for _, point in context.markers.get(kind) do
			if point.fields.ativo and (point.part.Position - position).Magnitude <= context.config.reach then
				return true
			end
		end
	end
	return false
end

-- Saque ou depósito pedido pelo jogador. amount 0: tudo. Devolve se deu certo, a chave do texto
-- e os argumentos dela.
function Eco.request(player: any, kind: string, amount: number): (boolean, string, { [string]: any }?)
	local from = if kind == "withdraw" then Rules.BANK elseif kind == "deposit" then Rules.WALLET else nil
	local have = Eco.get(player)
	if from == nil then
		return false, "eco.err.amount"
	elseif have == nil then
		return false, "eco.err.loading"
	elseif not atCounter(player) then
		return false, "eco.err.far"
	elseif kind == "withdraw" and Eco.frozen(player) then
		return false, "eco.err.frozen"
	end
	local available = (have :: any)[from]
	local value = if amount == 0 then available else amount
	if amount ~= 0 and not Rules.valid(amount) then
		return false, "eco.err.amount"
	elseif value > available or value == 0 then
		return false, `eco.err.{from}`, { amount = money(player, available) }
	elseif not Eco.move(player, from, value) then
		return false, "eco.err.amount"
	end
	return true, `eco.done.{kind}`, { amount = money(player, value) }
end

-- Transferências ----------------------------------------------------------------------

-- As duas formas de pagar: de banco para banco (chega também a quem está fora) e em mãos.
local WAYS = {
	pay = {
		account = Rules.BANK,
		out = "eco.entry.paid",
		into = "eco.entry.received",
		done = "eco.paid",
		notice = "eco.notice.received",
	},
	hand = {
		account = Rules.WALLET,
		out = "eco.entry.handed",
		into = "eco.entry.got",
		done = "eco.handed",
		notice = "eco.notice.got",
	},
}

-- Por que o jogador não pode pagar isto agora: a chave do texto e os argumentos, ou nil.
local function refusal(player: any, target: any, amount: number, way: string): (string?, { [string]: any }?)
	local section = context.data.player(player)
	local account = WAYS[way].account
	if target.userId == player.UserId then
		return "eco.err.self", nil
	elseif section == nil or not section.started then
		return "eco.err.loading", nil
	elseif section.frozen then
		return "eco.err.frozen", nil
	elseif not Rules.valid(amount) then
		return "eco.err.amount", nil
	elseif amount > section[account] then
		return `eco.err.{account}`, { amount = money(player, section[account]) }
	end
	if way == "hand" then
		local here = Eco.services.position(player)
		local there = if target.player then Eco.services.position(target.player) else nil
		if here == nil or there == nil or (there - here).Magnitude > context.config.handReach then
			return "eco.err.apart", { name = target.name }
		elseif Eco.get(target.player) == nil then
			return "eco.err.targetLoading", { name = target.name }
		end
	end
	if way == "pay" or context.config.handLimit then
		local limit = context.config.transferLimit
		local now = Eco.services.now()
		local sent = Rules.sentInHour(section.sent, now)
		if sent + amount > limit then
			local args: { [string]: any } = { limit = money(player, limit) }
			if sent == 0 then
				return "eco.err.limit", args
			end
			args.left = money(player, math.max(0, limit - sent))
			args.minutes = math.ceil((section.sent[1].at + Rules.HOUR - now) / 60)
			return "eco.err.limitUsed", args
		end
	end
	return nil, nil
end

-- Passa dinheiro de um jogador para outro. way: "pay" (banco) ou "hand" (carteira, só de perto).
-- target = { userId, name, player? }. Pode esperar o banco de dados. Devolve se deu certo, a
-- chave do texto e os argumentos dela.
function Eco.payAsync(player: any, target: any, amount: number, way: string): (boolean, string, { [string]: any }?)
	local key, args = refusal(player, target, amount, way)
	if key then
		return false, key, args
	end
	local loaded = target.player ~= nil and Eco.get(target.player) ~= nil
	local later = false
	if not loaded then
		-- Só para quem já jogou nesta cidade: um nome errado não pode sumir com o dinheiro.
		local ok, section, _, online = pcall(context.data.peekAsync, "player", target.userId)
		if not ok then
			context.log:warn("não deu para ler a conta de %s: %s", target.name, tostring(section))
			return false, "eco.err.transfer"
		elseif section == nil then
			return false, "eco.err.stranger", { name = target.name }
		end
		later = not online
		-- A leitura demorou: o saldo e o limite podem ter mudado.
		key, args = refusal(player, target, amount, way)
		if key then
			return false, key, args
		end
	end
	local spec = WAYS[way]
	local now = Eco.services.now()
	local counted = way == "pay" or context.config.handLimit
	local function operation(n: number, entry: string, name: string): Rules.Operation
		return { account = spec.account, n = n, at = now, key = entry, args = { name = name } }
	end
	local out = operation(-amount, spec.out, target.name)
	local undo = operation(amount, "eco.entry.refund", target.name)
	out.counted, undo.counted, undo.undo = counted, counted, true
	-- Primeiro sai de quem paga, que está aqui; se não chegar ao outro, volta.
	local ok, problem = context.data.transactAsync({
		{ scope = "player", userId = player.UserId, body = out, undo = undo },
		{
			scope = "player",
			userId = target.userId,
			body = operation(amount, spec.into, player.Name),
			notice = { key = spec.notice, args = { name = player.Name, amount = { money = amount } } },
		},
	})
	if not ok then
		context.log:warn("%s não conseguiu pagar %s: %s", player.Name, target.name, tostring(problem))
		return false, "eco.err.transfer"
	end
	return true, if later then "eco.paid.later" else spec.done, { name = target.name, amount = money(player, amount) }
end

-- Pelo app do banco: o mesmo /pay, com o alvo pelo ID.
local function payFromPhone(player: any, userId: number, amount: number): { ok: boolean, message: string }
	local function answer(ok: boolean, key: string, args: { [string]: any }?)
		return { ok = ok, message = context.text(key, args, player) }
	end
	if not context.perms.has(player, "eco.use") then
		return answer(false, "core.cmd.err.noPermission")
	elseif not context.guard.cooldown(player, "eco.pay", Eco.PAY_SECONDS) then
		return answer(false, "eco.err.wait")
	end
	local target, problem, args = context.commands.resolveAsync(tostring(userId))
	if target == nil then
		return answer(false, problem, args)
	end
	local ok, key, more = Eco.payAsync(player, target, amount, "pay")
	if ok then
		context.audit.record("eco.pay", { player = player, target = target, amount = amount, detail = "celular" })
	end
	return answer(ok, key, more)
end

-- O dinheiro de qualquer jogador, para a staff ler (uma cópia): { bank, wallet, history, frozen },
-- já com o que ainda espera ele entrar, e se ele está no jogo. other: em outra cidade. nil: nunca
-- jogou nela; false: não deu para ler.
local function accountAsync(target: any, other: Types.CityInfo?): (any, boolean?)
	local ok, section, pending, online = pcall(context.data.peekAsync, "player", target.userId, other)
	if not ok then
		context.log:warn("não deu para ler a conta de %s: %s", target.name, tostring(section))
		return false
	elseif section == nil then
		return nil
	end
	for _, operation in pending do
		Rules.apply(section, operation)
	end
	return section, online
end

local function registerCommands(commands: any)
	for way in WAYS do
		commands.on(way, function(call)
			if not context.guard.cooldown(call.player, "eco.pay", Eco.PAY_SECONDS) then
				call.fail("eco.err.wait")
				return
			end
			local ok, key, args = Eco.payAsync(call.player, call.args.target, call.args.amount, way)
			if ok then
				call.ok(key, args)
			else
				call.fail(key, args)
			end
		end)
	end
	commands.on("eco history", function(call)
		local target = call.args.target
		local other = Staff.cityAsync(context, call)
		if other == false then
			return
		end
		local account = accountAsync(target, other)
		if account == false then
			call.fail("eco.err.lookup", { name = target.name })
			return
		elseif account == nil then
			call.fail("eco.err.stranger", { name = target.name })
			return
		end
		call.reply("eco.history", {
			name = target.name,
			bank = money(call.player, account.bank),
			wallet = money(call.player, account.wallet),
		})
		if account.frozen then
			call.reply("eco.history.frozen")
		end
		if #account.history == 0 then
			call.reply("eco.history.empty")
		end
		for index = 1, math.min(#account.history, Rules.STAFF_SHOWN) do
			local entry = account.history[index]
			local reason = entry.args and entry.args.reason
			local what = context.text(entry.key, entry.args, call.player)
			call.reply("eco.history.line", {
				date = os.date("!%d/%m %H:%M", entry.at),
				what = if reason then `{what} ({reason})` else what,
				amount = money(call.player, entry.n),
			})
		end
	end)
	commands.on("balance", function(call)
		local have = Eco.get(call.player)
		if have == nil then
			call.fail("eco.err.loading")
			return
		end
		call.reply("eco.balance", { bank = money(call.player, have.bank), wallet = money(call.player, have.wallet) })
	end)
	for _, kind in { "withdraw", "deposit" } do
		commands.on(kind, function(call)
			local ok, key, args = Eco.request(call.player, kind, call.args.amount)
			if ok then
				call.ok(key, args)
			else
				call.fail(key, args)
			end
		end)
	end
	commands.on("eco top", function(call)
		local other = Staff.cityAsync(context, call)
		if other == false then
			return
		end
		local ok, city = pcall(context.data.peekCityAsync, other)
		if not ok then
			context.log:warn("não deu para ler os mais ricos: %s", tostring(city))
			call.fail("eco.err.read")
			return
		elseif city == nil or #city.top == 0 then
			call.fail("eco.top.empty")
			return
		end
		call.reply("eco.top")
		for place = 1, math.min(#city.top, Rules.TOP_SHOWN) do
			local rich = city.top[place]
			call.reply("eco.top.line", { place = place, name = rich.name, amount = money(call.player, rich.total) })
		end
	end)
end

function Eco.init(ctx: Types.Context)
	context = ctx
	-- Dinheiro de uma transferência ou da staff: na hora, ou quando os dados de quem estava fora abrem.
	ctx.data.onMessage(function(player: any, section: any, operation: any): any
		local problem = Rules.apply(section, operation)
		if problem then
			return problem
		end
		-- Ainda abrindo: o onPlayerReady avisa logo depois.
		if ctx.data.player(player) then
			changed(player, section)
		end
		return true
	end)
	ctx.data.onPlayerReady(function(player: any)
		local section = ctx.data.player(player)
		if section == nil then
			return
		end
		if not section.started then
			section.started = true
			local starting = ctx.config.startingBank
			if starting > 0 then
				local entry = { at = Eco.services.now(), key = "eco.entry.start", n = starting }
				Rules.change(section, Rules.BANK, starting, entry)
			end
		end
		changed(player, section)
	end)
	ctx.net:handle("Move", function(player: any, kind: string, amount: number)
		local ok, key, args = Eco.request(player, kind, amount)
		return { ok = ok, message = ctx.text(key, args, player) }
	end)
	ctx.net:handle("Pay", payFromPhone)
	ctx.net:handle("Find", function(player: any, name: string)
		local target, problem, args = ctx.commands.resolveAsync(string.sub(name, 1, 40))
		if target == nil then
			return { message = ctx.text(problem, args, player) }
		elseif target.userId == player.UserId then
			return { message = ctx.text("eco.err.self", nil, player) }
		end
		return { userId = target.userId, name = target.name }
	end)
	ctx.net:handle("Machines", function(): { Rules.Machine }
		local list = {}
		for _, point in ctx.markers.get("caixa_eletronico") do
			table.insert(list, { place = Rules.placeOf(point.id), position = point.position })
		end
		return list
	end)
	registerCommands(ctx.commands)
	local function now(): number
		return Eco.services.now()
	end
	Staff.register(ctx, { now = now, accountAsync = accountAsync })
	treasury = Treasury.new(ctx, { now = now, accountAsync = accountAsync, cityAsync = Staff.cityAsync })
end

function Eco.start(ctx: Types.Context)
	treasury.start()
	local function use(player: any, point: any): any
		if Eco.get(player) == nil then
			return ctx.text("eco.err.loading", nil, player)
		end
		ctx.net:fire("Open", player, point.kind)
		return nil
	end
	ctx.interact.on("caixa_eletronico", {
		style = "botao",
		action = "eco.point.atm",
		icon = "🏧",
		-- O ponto fica onde o jogador para; o botão aparece na tela do caixa.
		offset = CFrame.new(0, 1.5, -2.6),
		use = use,
	})
	ctx.interact.on("atendente", {
		style = "npc",
		title = "eco.point.teller",
		icon = "🏦",
		look = { camisa = "branco", colete = "azul", gravata = "latao" },
		-- Atrás do balcão, de frente para o cliente.
		offset = CFrame.new(0, 0, -5.2) * CFrame.Angles(0, math.pi, 0),
		use = use,
	})

	local function follow(player: Player)
		local function spawned(character: Model)
			local humanoid = character:WaitForChild("Humanoid", 15)
			if humanoid and humanoid:IsA("Humanoid") then
				humanoid.Died:Once(function()
					if not deathDeferred then
						Eco.died(player)
					end
				end)
			end
		end
		player.CharacterAdded:Connect(spawned)
		if player.Character then
			task.spawn(spawned, player.Character)
		end
	end
	Players.PlayerAdded:Connect(follow)
	for _, player in Players:GetPlayers() do
		task.spawn(follow, player)
	end
end

return Eco
