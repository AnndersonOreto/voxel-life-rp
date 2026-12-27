--!strict
-- Runtime do Eco no servidor: a conta do banco, a carteira, os caixas e a perda ao morrer.
--
-- Para os outros módulos (amount é sempre um inteiro maior que zero):
--   Eco.get(player)                               -- { bank, wallet }, ou nil: ainda carregando
--   Eco.add(player, "bank", 500, "loja.reason")   -- entrou dinheiro; false: não deu
--   Eco.take(player, "wallet", 60, "loja.reason", { item = "..." }) -- false: não tem o bastante
--   Eco.move(player, "bank", 100)                 -- do banco para a carteira ("wallet": o contrário)
--   Eco.Changed:Connect(fn(player))
-- "loja.reason" é a chave do texto que aparece no extrato. Cobre primeiro e entregue depois, só
-- se take devolver true.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Modules.Eco.Rules)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Text = require(ReplicatedStorage.Shared.Core.Text)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Eco = {}

Eco.Changed = Signal.new()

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

-- O jogador morreu: parte da carteira some da economia. O banco não muda.
function Eco.died(player: any)
	local have = Eco.get(player)
	local loss = if have then Rules.deathLoss(have.wallet, context.config.deathLoss) else 0
	if have and loss > 0 and Eco.take(player, Rules.WALLET, loss, "eco.entry.death") then
		local args = { amount = money(player, loss), left = money(player, have.wallet - loss) }
		context.hud.label(player, "esquerda", "eco.death", args, { seconds = 10 })
	end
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

local function registerCommands(commands: any)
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
		local city = context.data.city()
		if city == nil or #city.top == 0 then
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
	registerCommands(ctx.commands)
end

function Eco.start(ctx: Types.Context)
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
					Eco.died(player)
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
