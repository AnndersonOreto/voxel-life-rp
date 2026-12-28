--!strict
-- Runtime do Vitals no servidor: dono da vida, da stamina, da fome e da sede.
--
-- Para os outros módulos (ponha "Vitals" em dependencies):
--   Vitals.get(player)               -- { life, lifeMax, stamina, staminaMax, food, drink,
--                                       hungry, thirsty }, ou nil se os dados não carregaram
--   Vitals.heal(player, amount)      -- cura até o máximo, mesmo com fome. false: já cheia
--   Vitals.feed(player, food, drink) -- mata a fome e a sede
--   Vitals.spendStamina(player, n)   -- true se tinha tudo isso e gastou
--   Vitals.setBonus(player, "vida" ou "stamina", 0 a 100) -- Academia; fica salvo
--   Vitals.startRest(player, seconds) -- Academia, depois do treino: o descanso até o próximo
--   Vitals.rest(player)              -- segundos que faltam e se já foi cortado; nil: carregando
--   Vitals.halveRest(player)         -- Energético: corta pela metade, uma vez por descanso
-- Dano: Humanoid:TakeDamage. Qualquer perda de vida pausa a regeneração por combatSeconds.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Rules = require(ReplicatedStorage.Modules.Vitals.Rules)
local Stamina = require(ReplicatedStorage.Modules.Vitals.Stamina)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Vitals = {}

local TICK_SECONDS = 0.5
local NOTICE_SECONDS = 7

local function humanoidOf(player: any): Humanoid?
	local character = player.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

-- O que mexe no Roblox de verdade (os testes trocam).
Vitals.services = {
	now = os.clock,
	time = time, -- o relógio da simulação
	date = os.time,
	find = function(userId: number): any
		return Players:GetPlayerByUserId(userId)
	end,
	-- Vida e máximo do personagem, ou nil sem personagem.
	life = function(player: any): (number?, number?)
		local humanoid = humanoidOf(player)
		if humanoid == nil then
			return nil, nil
		end
		return humanoid.Health, humanoid.MaxHealth
	end,
	setLife = function(player: any, value: number, max: number)
		local humanoid = humanoidOf(player)
		if humanoid then
			humanoid.MaxHealth = max
			humanoid.Health = value
		end
	end,
	-- Onde fica a stamina do personagem de agora (ver Stamina), ou nil.
	root = function(player: any): any
		local character = player.Character
		return if character then character:FindFirstChild("HumanoidRootPart") else nil
	end,
	publish = function(player: any, name: string, value: any)
		player:SetAttribute(name, value)
	end,
}

type State = {
	ready: boolean, -- a vida salva já foi posta neste personagem
	life: number, -- a última que este módulo conhece
	hurtAt: number,
	lifeCarry: number,
	hungry: boolean,
	thirsty: boolean,
	shown: { [string]: number },
}

local context: Types.Context
local states: { [any]: State } = {}

local function stateOf(player: any): State
	local state = states[player]
	if state == nil then
		state = {
			ready = false,
			life = 0,
			hurtAt = -math.huge,
			lifeCarry = 0,
			hungry = false,
			thirsty = false,
			shown = {},
		}
		states[player] = state
	end
	return state
end

local function lifeLimits(section: Rules.Section): (number, number)
	return Rules.limits(section.lifeBonus, section.food < context.config.low, context.config.half)
end
local function staminaLimits(section: Rules.Section): (number, number)
	return Rules.limits(section.staminaBonus, section.drink < context.config.low, context.config.half)
end

-- Muda a vida sem contar como dano.
local function setLife(player: any, section: Rules.Section, value: number, max: number)
	stateOf(player).life = value
	section.life = value
	Vitals.services.setLife(player, value, max)
end

-- Vida do personagem de agora, ou nil se ele está morto ou ainda não recebeu a vida salva.
local function alive(player: any): (number?, number)
	local value, max = Vitals.services.life(player)
	if value == nil or value <= 0 or not stateOf(player).ready then
		return nil, 0
	end
	return value, max or Rules.BASE
end

-- Desconta a fome e a sede do tempo que passou fora do jogo.
local function catchUp(section: Rules.Section)
	local now = Vitals.services.date()
	local config = context.config
	if section.seenAt > 0 and config.offlineDecay then
		section.food = Rules.decay(section.food, now - section.seenAt, config.foodMinutes)
		section.drink = Rules.decay(section.drink, now - section.seenAt, config.drinkMinutes)
	end
	section.seenAt = now
end

-- Quem gasta e recupera é a simulação, no personagem. Traz o valor de agora para os dados e
-- leva para lá os limites do momento. change: quanto a stamina passa a ser.
local function syncStamina(player: any, section: Rules.Section, change: number?)
	local max, to = staminaLimits(section)
	local root = Vitals.services.root(player)
	local now = Vitals.services.time()
	if root and stateOf(player).ready then
		local current = Stamina.limits(root, now, max, to)
		if current == nil then
			-- Personagem novo: recebe a stamina salva.
			root:SetAttribute(Stamina.MAX, max)
			root:SetAttribute(Stamina.LIMIT, to)
			Stamina.set(root, now, math.min(section.stamina, max))
			current = Stamina.read(root, now)
		end
		section.stamina = current :: number
	end
	section.stamina = math.clamp(change or section.stamina, 0, max)
	if change and root and root:GetAttribute(Stamina.VALUE) then
		-- No mesmo ritmo: quem está correndo continua gastando.
		Stamina.set(root, now, section.stamina, root:GetAttribute(Stamina.RATE))
	end
end

-- Aplica os limites do momento, avisa quem ficou com fome ou sede e conta à HUD.
local function refresh(player: any, section: Rules.Section)
	local state = stateOf(player)
	local config = context.config

	local lifeMax = lifeLimits(section)
	local life, max = alive(player)
	if life and (max ~= lifeMax or life > lifeMax) then
		setLife(player, section, math.min(life, lifeMax), lifeMax)
	end
	syncStamina(player, section)

	local hungry, thirsty = section.food < config.low, section.drink < config.low
	if (hungry and not state.hungry) or (thirsty and not state.thirsty) then
		local key = if hungry and thirsty then "vitals.both" elseif hungry then "vitals.hungry" else "vitals.thirsty"
		context.hud.label(player, "esquerda", key, nil, { seconds = NOTICE_SECONDS })
	elseif (state.hungry or state.thirsty) and not (hungry or thirsty) then
		context.hud.clear(player, "esquerda")
	end
	state.hungry, state.thirsty = hungry, thirsty

	for name, value in
		{
			[Rules.FOOD] = section.food,
			[Rules.DRINK] = section.drink,
			[Rules.LIFE_BONUS] = section.lifeBonus,
			[Rules.STAMINA_BONUS] = section.staminaBonus,
		}
	do
		-- Para baixo: abaixo de 20 já mostra 19, junto com a barra vermelha.
		local whole = math.floor(value)
		if state.shown[name] ~= whole then
			state.shown[name] = whole
			Vitals.services.publish(player, name, whole)
		end
	end

	-- Uma vez por mudança: quem conta os segundos é a tela.
	local rest = if section.restUntil > Vitals.services.date() then section.restUntil else 0
	if state.shown[Rules.REST] ~= rest then
		state.shown[Rules.REST] = rest
		Vitals.services.publish(player, Rules.REST_CUT, section.restCut)
		Vitals.services.publish(player, Rules.REST, rest)
	end
end

local function setRest(player: any, section: Rules.Section, seconds: number, cut: boolean)
	section.restUntil = Vitals.services.date() + math.ceil(seconds)
	section.restCut = cut
	refresh(player, section)
end

-- API -----------------------------------------------------------------------------------

function Vitals.get(player: any): { [string]: any }?
	local section = context.data.player(player)
	if section == nil then
		return nil
	end
	syncStamina(player, section)
	local lifeMax = lifeLimits(section)
	local staminaMax = staminaLimits(section)
	return {
		life = section.life,
		lifeMax = lifeMax,
		stamina = section.stamina,
		staminaMax = staminaMax,
		food = section.food,
		drink = section.drink,
		hungry = section.food < context.config.low,
		thirsty = section.drink < context.config.low,
	}
end

function Vitals.heal(player: any, amount: number): boolean
	local section = context.data.player(player)
	local life, max = alive(player)
	if section == nil or life == nil or life >= max then
		return false
	end
	setLife(player, section, math.min(max, life + amount), max)
	return true
end

function Vitals.feed(player: any, food: number, drink: number): boolean
	local section = context.data.player(player)
	if section == nil then
		return false
	end
	section.food = math.clamp(section.food + food, 0, Rules.BASE)
	section.drink = math.clamp(section.drink + drink, 0, Rules.BASE)
	refresh(player, section)
	return true
end

function Vitals.spendStamina(player: any, amount: number): boolean
	local section = context.data.player(player)
	if section == nil then
		return false
	end
	syncStamina(player, section)
	if section.stamina < amount then
		return false
	end
	syncStamina(player, section, section.stamina - amount)
	return true
end

local function setBonus(player: any, section: Rules.Section, kind: string, value: number)
	local bonus = math.clamp(value, 0, Rules.MAX_BONUS)
	if kind == "vida" then
		section.lifeBonus = bonus
	else
		section.staminaBonus = bonus
	end
	refresh(player, section)
end

function Vitals.setBonus(player: any, kind: string, value: number)
	local section = context.data.player(player)
	if section then
		setBonus(player, section, kind, value)
	end
end

function Vitals.startRest(player: any, seconds: number)
	local section = context.data.player(player)
	if section then
		setRest(player, section, seconds, false)
	end
end

function Vitals.rest(player: any): (number?, boolean)
	local section = context.data.player(player)
	if section == nil then
		return nil, false
	end
	local left = math.max(0, section.restUntil - Vitals.services.date())
	return left, left > 0 and section.restCut
end

function Vitals.halveRest(player: any): boolean
	local left, cut = Vitals.rest(player)
	if left == nil or left <= 0 or cut then
		return false
	end
	setRest(player, context.data.player(player), left / 2, true)
	return true
end

-- O que acontece com o personagem --------------------------------------------------------

-- Personagem novo (ou dados que acabaram de carregar): recebe a vida salva. Quem morreu volta
-- com tudo cheio.
function Vitals.spawned(player: any)
	local section = context.data.player(player)
	if section == nil or Vitals.services.life(player) == nil then
		return
	end
	if section.life <= 0 then
		section.food = math.max(section.food, context.config.respawnFood)
		section.drink = math.max(section.drink, context.config.respawnFood)
		section.life = lifeLimits(section)
		section.stamina = staminaLimits(section)
	end
	local state = stateOf(player)
	state.ready = true
	state.hurtAt = -math.huge
	local max = lifeLimits(section)
	setLife(player, section, math.min(section.life, max), max)
	refresh(player, section)
end

-- A vida mudou no Roblox. O que não foi este módulo é dano ou cura de fora.
function Vitals.lifeChanged(player: any, value: number)
	local section = context.data.player(player)
	local state = stateOf(player)
	if section == nil or not state.ready then
		return
	end
	if value < state.life - 0.01 then
		state.hurtAt = Vitals.services.now()
	end
	state.life = value
	section.life = math.max(0, value)
end

function Vitals.left(player: any)
	stateOf(player).ready = false
end

function Vitals.tick(player: any, seconds: number)
	local section = context.data.player(player)
	if section == nil then
		return
	end
	local config = context.config
	local state = stateOf(player)
	local now = Vitals.services.now()

	section.food = Rules.decay(section.food, seconds, config.foodMinutes)
	section.drink = Rules.decay(section.drink, seconds, config.drinkMinutes)
	section.seenAt = Vitals.services.date()
	refresh(player, section)

	local life, max = alive(player)
	local _, lifeTo = lifeLimits(section)
	if life and now - state.hurtAt >= config.combatSeconds then
		local value
		value, state.lifeCarry = Rules.regen(life, lifeTo, state.lifeCarry, seconds, config.lifeSeconds)
		if value ~= life then
			setLife(player, section, value, max)
		end
	else
		state.lifeCarry = 0
	end
end

function Vitals.forget(player: any)
	states[player] = nil
end

-- Itens ---------------------------------------------------------------------------------

local FOODS = {
	{ id = "lanche", food = "snackFood" },
	{ id = "refeicao", food = "mealFood" },
	{ id = "biscoito", food = "cookieFood" },
	{ id = "pao", food = "breadFood" },
	{ id = "agua", drink = "waterDrink" },
	{ id = "suco", drink = "juiceDrink" },
	{ id = "refrigerante", drink = "sodaDrink" },
}
local HEALS = { bandagem = "bandageHeal", kit_medico = "medkitHeal" }

-- Quanto cada item recupera, no texto que aparece no inventário.
local function describeItems(inventory: any)
	for _, item in FOODS do
		inventory.about(item.id, { value = context.config[item.food or item.drink] })
	end
	for id, key in HEALS do
		inventory.about(id, { value = context.config[key] })
	end
end

local function registerItems(inventory: any)
	for _, item in FOODS do
		local eats = item.food ~= nil
		inventory.onUse(item.id, function(player: any)
			local config = context.config
			return Vitals.feed(
				player,
				if item.food then config[item.food] else 0,
				if item.drink then config[item.drink] else 0
			)
		end, {
			how = if eats then "comer" else "beber",
			seconds = function(): number
				return context.config.eatSeconds
			end,
			check = function(player: any): (boolean, string?)
				local now = Vitals.get(player)
				if now == nil then
					return false, nil
				end
				local value = if eats then now.food else now.drink
				return value <= Rules.BASE - 1, if eats then "vitals.full.food" else "vitals.full.drink"
			end,
		})
	end
	for id, key in HEALS do
		inventory.onUse(id, function(player: any): (boolean, string?)
			local healed = Vitals.heal(player, context.config[key])
			return healed, if healed then nil else "vitals.full.life"
		end)
	end
end

-- Staff ---------------------------------------------------------------------------------

-- Também para quem está offline (vale quando ele entrar). Nesse caso chega antes de
-- context.data.player existir: use só a section.
local function apply(player: any, section: any, body: any): any
	if body.bonus then
		setBonus(player, section, body.bonus, body.value)
		return true
	elseif body.rest then
		setRest(player, section, body.rest, false)
		return true
	end
	catchUp(section) -- senão o tempo fora do jogo seria descontado do valor novo
	if body.kind == "fome" then
		section.food = math.clamp(body.value, 0, Rules.BASE)
	elseif body.kind == "sede" then
		section.drink = math.clamp(body.value, 0, Rules.BASE)
	elseif body.kind == "stamina" then
		syncStamina(player, section, body.value)
	else
		-- Zero mataria: para isso existe o /kill.
		local max = lifeLimits(section)
		local value = math.clamp(body.value, 1, max)
		if alive(player) then
			setLife(player, section, value, max)
		else
			section.life = value
		end
	end
	refresh(player, section)
	return true
end

local function lineArgs(now: { [string]: any }): { [string]: any }
	return {
		life = math.floor(now.life),
		lifeMax = now.lifeMax,
		stamina = math.floor(now.stamina),
		staminaMax = now.staminaMax,
		food = math.floor(now.food),
		drink = math.floor(now.drink),
	}
end

local function registerCommands(commands: any)
	commands.on("vitals", function(call)
		local now = Vitals.get(call.player)
		if now then
			call.reply("vitals.mine", lineArgs(now))
		else
			call.fail("vitals.err.loading")
		end
	end)
	commands.on("vitals check", function(call)
		local target = call.args.target
		local player = Vitals.services.find(target.userId)
		local now = player and Vitals.get(player)
		if now == nil then
			call.fail("vitals.err.notHere", { name = target.name })
			return
		end
		local args = lineArgs(now)
		args.name = target.name
		call.reply("vitals.of", args)
	end)
	local function change(call: any, body: any, key: string)
		local target = call.args.target
		local kind = call.args.kind
		local args = {
			name = target.name,
			kind = if kind then context.text("vitals.kind." .. kind, nil, call.player) else nil,
			value = call.args.value or call.args.minutes,
		}
		local ok, problem = context.data.sendAsync("player", target.userId, body)
		if not ok then
			context.log:warn("mudança em %s: %s", target.name, tostring(problem))
			call.fail("vitals.err.save", args)
		else
			call.ok(if Vitals.services.find(target.userId) then key else "vitals.later", args)
		end
	end
	commands.on("vitals set", function(call)
		change(call, { kind = call.args.kind, value = call.args.value }, "vitals.set")
	end)
	commands.on("vitals bonus", function(call)
		change(call, { bonus = call.args.kind, value = call.args.value }, "vitals.bonus")
	end)
	commands.on("vitals rest", function(call)
		change(call, { rest = call.args.minutes * 60 }, "vitals.rest")
	end)
end

-- Início ---------------------------------------------------------------------------------

function Vitals.init(ctx: Types.Context)
	context = ctx
	Stamina.fillSeconds = ctx.config.staminaFillSeconds
	local inventory = ctx.getModule("Inventory")
	ctx.configChanged:Connect(function()
		Stamina.fillSeconds = ctx.config.staminaFillSeconds
		describeItems(inventory)
	end)
	registerItems(inventory)
	describeItems(inventory)
	ctx.data.onMessage(apply)
	ctx.data.onPlayerReady(function(player: any)
		local section = ctx.data.player(player)
		if section then
			catchUp(section)
			refresh(player, section)
			Vitals.spawned(player)
		end
	end)
	registerCommands(ctx.commands)
end

function Vitals.start()
	-- O Roblox põe em cada personagem um script "Health" que cura 1% por segundo. Um vazio com
	-- esse nome aqui impede; os personagens que já nasceram perdem o deles.
	local starter = StarterPlayer:FindFirstChildOfClass("StarterCharacterScripts")
	if starter and starter:FindFirstChild("Health") == nil then
		local empty = Instance.new("Script")
		empty.Name = "Health"
		empty.Parent = starter
	end

	local function follow(player: Player)
		local function spawned(character: Model)
			Vitals.left(player) -- o personagem novo ainda não tem a vida salva
			local humanoid = character:WaitForChild("Humanoid", 15)
			character:WaitForChild("HumanoidRootPart", 15)
			if humanoid == nil or not humanoid:IsA("Humanoid") or player.Character ~= character then
				return
			end
			local healer = character:FindFirstChild("Health")
			if healer then
				healer:Destroy()
			end
			humanoid.HealthChanged:Connect(function(value: number)
				if player.Character == character then
					Vitals.lifeChanged(player, value)
				end
			end)
			Vitals.spawned(player)
		end
		player.CharacterAdded:Connect(spawned)
		if player.Character then
			task.spawn(spawned, player.Character)
		end
	end
	Players.PlayerAdded:Connect(follow)
	Players.PlayerRemoving:Connect(Vitals.forget)
	for _, player in Players:GetPlayers() do
		follow(player)
	end

	local last = os.clock()
	while true do
		task.wait(TICK_SECONDS)
		local now = os.clock()
		local passed = now - last
		last = now
		for _, player in Players:GetPlayers() do
			local ok, problem = pcall(Vitals.tick, player, passed)
			if not ok then
				context.log:error("%s: %s", player.Name, tostring(problem))
			end
		end
	end
end

return Vitals
