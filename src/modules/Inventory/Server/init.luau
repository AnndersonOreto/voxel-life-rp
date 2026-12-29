--!strict
-- Runtime do Inventory no servidor, dono de todos os itens. O cliente só pede; aqui se
-- confere e se guarda.
--
-- Contra duplicar: todo item sai de um lugar antes de entrar no outro, sem esperar nada no
-- meio, e quem larga um item é gravado na hora (senão, se o servidor caísse, ele voltaria com
-- o item que outro jogador já levou).
--
-- Para os outros módulos (ponha "Inventory" em dependencies):
--   Inventory.define(id, item)             -- no init: registra um item (veja Shared/Items)
--   Inventory.onUse(id, function(player, stack) return true end)
--        -- o que o item faz. true gasta um (com uma "chave", é o aviso no lugar do comum); false,
--        -- "chave", valores? não gasta e diz por quê. Pode demorar (task.wait): o item sai antes e volta se não foi gasto
--   Inventory.onUse(id, fn, { seconds, how = "comer" ou "beber", check })
--        -- leva seconds com o item na mão e a animação how; só no fim chama fn. Trocar de
--        -- item, largar ou morrer cancela. check(player, stack): dá para começar?
--   Inventory.about(id, { value = 40 })    -- os valores do texto info do item ("Recupera {value} de fome")
--   Inventory.give(player, id, n, data?)   -- devolve quantos não couberam
--   Inventory.giveOrDrop(player, id, n)    -- o que não couber cai no chão
--   Inventory.take(player, id, n)          -- tira tudo ou nada (true se tirou)
--   Inventory.count(player, id) · Inventory.room(player, id)
--   Inventory.selected(player)             -- { id, n, data? } na mão, ou nil
--   Inventory.dropAt(position, id, n)      -- põe no chão (ex.: a colheita da fazenda)
--   Inventory.clear(player, motivo, onlyIllegal?) -- perde tudo (ou só o ilegal)
--   Inventory.setBackpack(player, on) · Inventory.hasBackpack(player)
--   Inventory.Changed(player) · Inventory.SelectedChanged(player, stack ou nil)

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ground = require(script.Ground)
local Hands = require(ReplicatedStorage.Modules.Inventory.Hands)
local Items = require(ReplicatedStorage.Modules.Inventory.Items)
local Rules = require(ReplicatedStorage.Modules.Inventory.Rules)
local Shape = require(ReplicatedStorage.Modules.Inventory.Shape)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Inventory = {}

Inventory.Changed = Signal.new()
Inventory.SelectedChanged = Signal.new()

-- Quando recusa: a chave de texto do motivo e os valores dela.
type Args = { [string]: any }
type Use = (player: any, stack: Rules.Stack) -> (boolean, string?, Args?)
export type UseOptions = {
	seconds: () -> number,
	how: string, -- a animação, em Client/Using
	check: Use?,
}

local VIP_GROUP = "vip"
local VANISH_ATTRIBUTE = "VoxelVanish"
local STEP_SECONDS = 0.1
local DROP_STUDS = 6 -- a que distância cai: fora do alcance de pegar
local DROP_ANGLES = { 0, 16, -16, 32, -32, 48, -48 }
local FULL_SECONDS = 6 -- entre um aviso de "cheio" e outro
local SAVE_SECONDS = 30 -- entre uma gravação e outra de quem larga itens
local HAND = "ItemNaMao"
local BACKPACK = "mochila" -- o item; vestida, deixa de ser item e abre a linha
local WORN = "MochilaNasCostas"
local WORN_SCALE = 0.95
local GRIP = CFrame.new(0, 0.1, 0) -- onde a mão pega o item, a partir da base dele

local context: Types.Context
local deathDeferred = false
local level: any
local catalog: { [string]: Items.Item } = {}
local uses: { [string]: Use } = {}
local slow: { [string]: UseOptions } = {} -- os que levam um tempo
local using: { [any]: { slot: number, id: string } } = {} -- quem está no meio de um deles
local chosen: { [any]: number } = {} -- espaço da barra na mão (nil: mão vazia)
local vips: { [any]: boolean } = {}
local seqs: { [any]: number } = {} -- último pedido atendido
local hands: { [any]: { character: any, id: string } } = {}
local saved: { [any]: number } = {} -- última gravação por largar
local unsaved: { [any]: boolean } = {} -- largou de novo logo depois dela
local folder: Folder? = nil

local function maxOf(id: string): number
	local item = catalog[id]
	return if item then item.stack else 1
end

-- O que mexe no Roblox de verdade (os testes trocam).
Inventory.services = {
	now = os.clock,
	date = os.time,
	find = function(userId: number): any
		return Players:GetPlayerByUserId(userId)
	end,
	root = function(player: any): BasePart?
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		return if humanoid and humanoid.Health > 0 then humanoid.RootPart else nil
	end,
	-- Quem pode pegar do chão agora: vivo, a pé e visível.
	people = function(): { { player: any, position: Vector3 } }
		local list = {}
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = humanoid and humanoid.RootPart
			if
				humanoid
				and root
				and humanoid.Health > 0
				and humanoid.SeatPart == nil
				and player:GetAttribute(VANISH_ATTRIBUTE) ~= true
			then
				table.insert(list, { player = player, position = root.Position })
			end
		end
		return list
	end,
	-- Onde cai o que o jogador larga: à frente dele, sem atravessar parede, no chão e fora de
	-- cima de outro item.
	landing = function(player: any, root: BasePart): Vector3
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { player.Character }
		params.RespectCanCollide = true
		local look = root.CFrame.LookVector
		local forward = Vector3.new(look.X, 0, look.Z)
		forward = if forward.Magnitude > 0.01 then forward.Unit else Vector3.zAxis
		local first: Vector3? = nil
		for _, degrees in DROP_ANGLES do
			local way = CFrame.Angles(0, math.rad(degrees), 0):VectorToWorldSpace(forward)
			local wall = workspace:Raycast(root.Position, way * (DROP_STUDS + 1), params)
			local distance = if wall then math.max(0, wall.Distance - 1) else DROP_STUDS
			local over = root.Position + way * distance
			local floor = workspace:Raycast(over, Vector3.new(0, -60, 0), params)
			local spot = if floor then floor.Position else over - Vector3.new(0, 3, 0)
			if not Inventory.ground.taken(spot) then
				return spot
			end
			first = first or spot
		end
		return first :: Vector3
	end,
	-- Com thrower, o cliente mostra o item saindo do corpo dele.
	show = function(entry: Ground.Entry, thrower: any?): any
		local function thrown(model: any)
			-- Quem está invisível não se entrega largando um item.
			if thrower and thrower:GetAttribute(VANISH_ATTRIBUTE) ~= true then
				model:SetAttribute("Quem", thrower.UserId)
				model:SetAttribute("Largado", workspace:GetServerTimeNow())
			end
		end
		if entry.model then
			thrown(entry.model)
			entry.model:SetAttribute("Quantidade", entry.stack.n)
			return entry.model
		end
		local model = Shape.build(catalog[entry.stack.id] or Items.UNKNOWN, Shape.GROUND_SCALE)
		thrown(model)
		model.Name = entry.stack.id
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		model:SetAttribute("Item", entry.stack.id)
		model:SetAttribute("Quantidade", entry.stack.n)
		model:PivotTo(CFrame.new(entry.position + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, math.random() * 6, 0))
		CollectionService:AddTag(model, Shape.TAG)
		model.Parent = folder
		return model
	end,
	hide = function(model: any)
		model:Destroy()
	end,
	-- Põe (ou tira) o item da mão, para todos verem.
	hold = function(player: any, item: Items.Item?)
		local character = player.Character
		if character == nil then
			return
		end
		local old = character:FindFirstChild(HAND)
		if old then
			old:Destroy()
		end
		if item == nil then
			return
		end
		-- Um Tool do Roblox: o Animate só ergue o braço (e só não corta a pose) com um deles.
		local tool = Instance.new("Tool")
		tool.Name = HAND
		tool.CanBeDropped = false
		tool.ManualActivationOnly = true
		Shape.fill(tool, item, 0.75)
		tool:SetAttribute("Altura", tool:GetExtentsSize().Y)
		tool.Grip = GRIP
		tool.Parent = character
	end,
	-- Põe (ou tira) a mochila das costas, para todos verem.
	wear = function(player: any, item: Items.Item?)
		local character = player.Character
		local torso = character and character:FindFirstChild("UpperTorso")
		local old = character and character:FindFirstChild(WORN)
		if old then
			old:Destroy()
		end
		if item == nil or torso == nil or not torso:IsA("BasePart") then
			return
		end
		local model = Shape.build(item, WORN_SCALE)
		model.Name = WORN
		local base = model.PrimaryPart :: BasePart
		-- A frente dela olha para trás, com as alças encostadas nas costas.
		local back = torso.Size.Z / 2 + 0.36 * WORN_SCALE
		model:PivotTo(torso.CFrame * CFrame.new(0, -torso.Size.Y / 2 - 0.1, back) * CFrame.Angles(0, math.pi, 0))
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = if part == base then torso else base
				weld.Part1 = part
				weld.Parent = part
				part.Anchored = false
			end
		end
		model.Parent = character
	end,
	-- A animação de usar, que cada cliente faz (nil: parou).
	animate = function(player: any, how: string?)
		local character = player.Character
		if character == nil then
			return
		end
		local tool, hand = character:FindFirstChild(HAND), character:FindFirstChild("RightHand")
		if tool then
			local way = if how then Hands.ways[how] else nil
			local attachment = hand and hand:FindFirstChild("RightGripAttachment")
			tool.Grip = if way and attachment
				then Hands.grip(way, tool:GetAttribute("Altura"), attachment.CFrame)
				else GRIP
		end
		character:SetAttribute(Shape.USING, how)
	end,
}

local ground: Ground.Ground = Ground.new({
	show = function(entry, thrower)
		return Inventory.services.show(entry, thrower)
	end,
	hide = function(model)
		Inventory.services.hide(model)
	end,
})
Inventory.ground = ground

-- Os dados do jogador como o resto do módulo usa. Mexer em slots mexe no que é salvo.
local function bagFrom(player: any, section: any): Rules.Bag
	return { slots = section.slots, backpack = section.backpack, vip = vips[player] == true }
end
local function bagOf(player: any): (Rules.Bag?, any)
	local section = context.data.player(player)
	if section == nil then
		return nil, nil
	end
	return bagFrom(player, section), section
end

local function heldBy(player: any): Rules.Stack?
	local bag = bagOf(player)
	local current = using[player]
	local slot = if current then current.slot else chosen[player]
	return if bag and slot then Rules.get(bag, slot) else nil
end

-- A mão mostra o item do espaço escolhido.
local function refreshHand(player: any)
	local stack = heldBy(player)
	local shown = hands[player]
	local character = player.Character
	if stack and shown and shown.id == stack.id and shown.character == character then
		return
	end
	if stack == nil and (shown == nil or shown.character ~= character) then
		hands[player] = nil
		return
	end
	hands[player] = if stack then { character = character, id = stack.id } else nil
	Inventory.services.hold(player, if stack then catalog[stack.id] or Items.UNKNOWN else nil)
	Inventory.SelectedChanged:Fire(player, stack)
end

-- As costas mostram a mochila vestida.
local function refreshBack(player: any)
	local bag = bagOf(player)
	Inventory.services.wear(player, if bag and bag.backpack then catalog[BACKPACK] else nil)
end

local function send(player: any)
	local bag = bagOf(player)
	if bag then
		context.net:fire("State", player, {
			seq = seqs[player] or 0,
			slots = bag.slots,
			backpack = bag.backpack,
			vip = bag.vip,
		})
	end
end

local function changed(player: any)
	send(player)
	refreshHand(player)
	Inventory.Changed:Fire(player)
end

-- Grava logo quem largou um item: a primeira vez na hora, depois no máximo a cada SAVE_SECONDS.
local function secure(player: any)
	local now = Inventory.services.now()
	if saved[player] and now - saved[player] < SAVE_SECONDS then
		unsaved[player] = true
		return
	end
	saved[player], unsaved[player] = now, nil
	context.data.saveNow(player)
end

local function stopUsing(player: any)
	if using[player] then
		using[player] = nil
		Inventory.services.animate(player, nil)
		refreshHand(player)
	end
end

-- Catálogo -------------------------------------------------------------------------------

function Inventory.define(id: string, item: Items.Item)
	local problem = Items.check(id, item)
	if problem == nil and catalog[id] then
		problem = "já existe"
	end
	if problem then
		error(`item {tostring(id)}: {problem}`, 2)
	end
	local own = table.clone(item)
	own.usable = uses[id] ~= nil
	catalog[id] = own
	local options = (context.manifest.Commands :: any).give.args[2].options
	if table.find(options, id) == nil then
		table.insert(options, id)
		table.sort(options)
	end
	context.net:fireAll("Item", id, own)
end

function Inventory.item(id: string): Items.Item?
	return catalog[id]
end

function Inventory.onUse(id: string, use: Use, options: UseOptions?)
	uses[id] = use
	slow[id] = options :: any
	local item = catalog[id]
	if item and not item.usable then
		item.usable = true
		context.net:fireAll("Item", id, item)
	end
end

-- Preenche o texto info do item. Pode chamar de novo quando a config mudar.
function Inventory.about(id: string, args: { [string]: any })
	local item = catalog[id]
	if item then
		item.infoArgs = args
		context.net:fireAll("Item", id, item)
	end
end

-- Itens de um jogador -------------------------------------------------------------------

function Inventory.count(player: any, id: string): number
	local bag = bagOf(player)
	return if bag then Rules.count(bag, id) else 0
end

function Inventory.room(player: any, id: string): number
	local bag = bagOf(player)
	return if bag and catalog[id] then Rules.room(bag, id, maxOf) else 0
end

function Inventory.selected(player: any): Rules.Stack?
	local stack = heldBy(player)
	return if stack then Rules.copy(stack) else nil
end

local function giveStack(player: any, stack: Rules.Stack, section: any?): number
	local own = section or context.data.player(player)
	if own == nil then
		return stack.n
	end
	local left = Rules.add(bagFrom(player, own), stack, maxOf)
	if left < stack.n then
		changed(player)
		context.net:fire("Got", player, stack.id, stack.n - left)
	end
	return left
end

function Inventory.give(player: any, id: string, amount: number, data: { [string]: any }?): number
	if catalog[id] == nil then
		error(`Inventory.give: o item "{id}" não existe`, 2)
	end
	amount = math.floor(amount)
	return if amount > 0 then giveStack(player, { id = id, n = amount, data = data }) else 0
end

function Inventory.dropAt(position: Vector3, id: string, amount: number, data: { [string]: any }?, owner: any?)
	if catalog[id] == nil then
		error(`Inventory.dropAt: o item "{id}" não existe`, 2)
	end
	local left = math.floor(amount)
	while left > 0 do
		local n = math.min(left, maxOf(id))
		ground.drop(
			{ id = id, n = n, data = data },
			position,
			owner,
			Inventory.services.now(),
			context.config,
			maxOf(id)
		)
		left -= n
	end
end

function Inventory.giveOrDrop(player: any, id: string, amount: number, data: { [string]: any }?)
	local left = Inventory.give(player, id, amount, data)
	local root = if left > 0 then Inventory.services.root(player) else nil
	if root then
		Inventory.dropAt(Inventory.services.landing(player, root), id, left, data, player)
	end
end

function Inventory.take(player: any, id: string, amount: number): boolean
	local bag = bagOf(player)
	if bag == nil or not Rules.take(bag, id, math.floor(amount)) then
		return false
	end
	changed(player)
	return true
end

function Inventory.hasBackpack(player: any): boolean
	local bag = bagOf(player)
	return bag ~= nil and bag.backpack
end

function Inventory.setBackpack(player: any, on: boolean): boolean
	local _, section = bagOf(player)
	if section == nil then
		return false
	end
	section.backpack = on
	changed(player)
	refreshBack(player)
	return true
end

-- Guarda uma cópia do que vai ser perdido, para o /inv restore.
local function remember(section: any, why: string)
	if next(section.slots) == nil then
		return
	end
	table.insert(section.history, 1, {
		at = Inventory.services.date(),
		why = why,
		slots = Rules.cloneSlots(section.slots),
	})
	while #section.history > context.config.snapshots do
		table.remove(section.history)
	end
end

-- Perde tudo (ou só o que é ilegal). Devolve a lista do que saiu. why: "death", "staff",
-- "combat", "prison"...
local function clear(player: any, section: any, why: string, onlyIllegal: boolean?): { Rules.Stack }
	local lost = {}
	local gone = {}
	for slot, stack in section.slots do
		local item = catalog[stack.id]
		if not onlyIllegal or (item and item.illegal) then
			gone[slot] = stack
		end
	end
	if next(gone) == nil then
		return lost
	end
	remember(section, why)
	for slot, stack in gone do
		section.slots[slot] = nil
		table.insert(lost, stack)
	end
	changed(player)
	return lost
end

function Inventory.clear(player: any, why: string, onlyIllegal: boolean?): { Rules.Stack }
	local section = context.data.player(player)
	return if section then clear(player, section, why, onlyIllegal) else {}
end

-- Tira a mochila vestida e as que ele levava como item. Devolve quantas eram. Saem antes da cópia
-- do /inv restore, porque continuam na cidade: caem no chão, vazias (decisão do dono em 28/12).
local function losePacks(player: any): number
	local bag, section = bagOf(player)
	if bag == nil then
		return 0
	end
	local carried = Rules.count(bag, BACKPACK)
	Rules.take(bag, BACKPACK, carried)
	if not section.backpack then
		if carried > 0 then
			changed(player)
		end
		return carried
	end
	Inventory.setBackpack(player, false)
	return carried + 1
end

-- Quem chamou passa a chamar Inventory.died: o Hospital espera, porque quem é reanimado não perde nada.
function Inventory.deferDeath()
	deathDeferred = true
end

-- O jogador morreu.
function Inventory.died(player: any, position: Vector3?)
	stopUsing(player)
	local config = context.config
	if not config.loseOnDeath then
		return
	end
	local backpacks = if position then losePacks(player) else 0
	local lost = Inventory.clear(player, "death")
	if position and backpacks > 0 then
		secure(player)
		Inventory.dropAt(position, BACKPACK, backpacks, nil, player)
	end
	if config.dropOnDeath and position and #lost > 0 then
		-- Os itens continuam na cidade: a cópia do /inv restore os faria existir duas vezes.
		table.remove(context.data.player(player).history, 1)
		secure(player)
		for index, stack in lost do
			-- Espalha em volta, senão tudo cai num ponto só.
			local angle = index * 2.4
			local away = Vector3.new(math.cos(angle), 0, math.sin(angle)) * (1 + index * 0.18)
			ground.drop(stack, position + away, player, Inventory.services.now(), config, maxOf(stack.id))
		end
	end
end

-- Pedidos do cliente --------------------------------------------------------------------

local function refuse(player: any, reason: string?, args: Args?)
	if reason then
		context.hud.label(player, "baixo", reason, args, { seconds = 2 })
	end
end

local function finish(player: any, bag: Rules.Bag, slot: number, stack: Rules.Stack, action: Use)
	-- Sai antes: um uso que demora não pode deixar largar ou trocar o item no meio dele.
	local taken = Rules.remove(bag, slot, 1) :: Rules.Stack
	local ok, spent, reason, args = pcall(action, player, Rules.copy(stack))
	if not (ok and spent) then
		local now = bagOf(player) -- nil: saiu do jogo no meio
		local left = if now then Rules.putBack(now, slot, taken, maxOf) else 0
		local root = if left > 0 then Inventory.services.root(player) else nil
		if root then
			Inventory.dropAt(Inventory.services.landing(player, root), taken.id, left, taken.data, player)
		end
	end
	changed(player)
	if not ok then
		context.log:error("uso de %s: %s", stack.id, tostring(spent))
	elseif spent then
		context.hud.label(player, "baixo", reason or "inventory.used", args or {
			item = context.text((catalog[stack.id] or Items.UNKNOWN).name, nil, player),
		}, { seconds = 2 })
	else
		refuse(player, reason, args)
	end
end

local function use(player: any, slot: number)
	local bag = bagOf(player)
	local stack = if bag and Rules.valid(slot) then Rules.get(bag, slot) else nil
	local action = stack and uses[stack.id]
	if
		bag == nil
		or stack == nil
		or action == nil
		or using[player]
		or Inventory.services.root(player) == nil
		or not context.guard.cooldown(player, "inventory.use", context.config.useSeconds)
	then
		return
	end
	local options = slow[stack.id]
	if options == nil then
		finish(player, bag, slot, stack, action)
		return
	end
	if options.check then
		local ok, reason, args = options.check(player, Rules.copy(stack))
		if not ok then
			refuse(player, reason, args)
			return
		end
	end
	local id = stack.id
	local current = { slot = slot, id = id }
	using[player] = current
	refreshHand(player) -- usado pela janela, o item também vai para a mão
	Inventory.services.animate(player, options.how)
	task.delay(options.seconds(), function()
		if using[player] ~= current then
			return -- cancelado
		end
		local now = bagOf(player)
		local still = if now then Rules.get(now, slot) else nil
		stopUsing(player)
		-- O item pode ter saído do espaço no meio (pela janela, ou tirado pela staff).
		if now and still and still.id == id and Inventory.services.root(player) then
			finish(player, now, slot, still, action)
		end
	end)
end

function Inventory.act(player: any, seq: number, kind: string, from: number, to: number, amount: number)
	local bag = bagOf(player)
	if bag == nil then
		return
	end
	seqs[player] = seq
	level.active(player)
	if kind == "select" then
		chosen[player] = if from >= 1 and from <= Rules.COLUMNS then from else nil
		stopUsing(player)
		refreshHand(player)
		return
	elseif kind == "use" then
		use(player, from)
		return
	end
	local root = Inventory.services.root(player)
	if kind == "drop" and root == nil then
		send(player) -- desfaz o que o cliente já mostrou
		return
	end
	local ok, dropped = Rules.apply(bag, { kind = kind, from = from, to = to, amount = amount }, maxOf)
	if dropped and root then
		ground.drop(
			dropped,
			Inventory.services.landing(player, root),
			player,
			Inventory.services.now(),
			context.config,
			maxOf(dropped.id)
		)
		secure(player)
	end
	if ok then
		local current = using[player]
		local still = if current then Rules.get(bag, current.slot) else nil
		if current and (still == nil or still.id ~= current.id) then
			stopUsing(player)
		end
		changed(player)
	else
		send(player)
	end
end

-- Quem passou por cima de um item. Devolve quantos ficaram no chão.
local function pick(player: any, stack: Rules.Stack, position: Vector3): number
	local left = giveStack(player, stack)
	if left < stack.n then
		context.net:fireAll("Taken", player.UserId, stack.id, position)
	end
	if
		left == stack.n
		and context.data.player(player)
		and context.guard.cooldown(player, "inventory.full", FULL_SECONDS)
	then
		context.hud.label(player, "baixo", "inventory.full", nil, { seconds = 2 })
	end
	return left
end

function Inventory.step(now: number)
	if #ground.entries > 0 then
		ground.step(now, Inventory.services.people(), context.config.pickupStuds, pick)
	end
	for player in table.clone(unsaved) do
		if now - saved[player] >= SAVE_SECONDS then
			secure(player)
		end
	end
end

local function refreshVip(player: any)
	local vip = table.find(context.perms.groupsOf(player), VIP_GROUP) ~= nil
	if vip ~= (vips[player] == true) then
		vips[player] = if vip then true else nil
		send(player)
	end
end

function Inventory.forget(player: any)
	chosen[player], vips[player], seqs[player], hands[player] = nil, nil, nil, nil
	using[player] = nil
	saved[player], unsaved[player] = nil, nil -- ao sair, os dados já são gravados
end

-- Staff ---------------------------------------------------------------------------------

-- Mudanças da staff, também para quem está offline (valem quando ele entrar). Nesse caso chegam
-- antes de context.data.player existir: use só a section.
local function apply(player: any, section: any, body: any): any
	if body.op == "give" then
		local bag = bagFrom(player, section)
		if catalog[body.id] == nil then
			return "o item não existe"
		end
		if Rules.room(bag, body.id, maxOf) < body.n then
			return "cheio"
		end
		giveStack(player, { id = body.id, n = body.n }, section)
	elseif body.op == "clear" then
		clear(player, section, "staff")
	elseif body.op == "backpack" then
		section.backpack = body.on
		changed(player)
		refreshBack(player)
	elseif body.op == "restore" then
		for index, old in section.history do
			if old.at == body.at then
				local slots = Rules.cloneSlots(old.slots)
				table.remove(section.history, index) -- vale uma vez só
				remember(section, "restore") -- o que ele tinha agora também dá para trazer de volta
				table.clear(section.slots)
				for slot, stack in slots do
					section.slots[slot] = stack
				end
				changed(player)
				return true
			end
		end
		return "não está mais guardado"
	end
	return true
end

-- Seção de qualquer jogador, para ler: a de quem está aqui ou a cópia salva.
local function read(call: any): any
	local target = call.args.target
	local player = Inventory.services.find(target.userId)
	local section = player and context.data.player(player)
	if section then
		return section, player
	end
	local ok, stored = pcall(context.data.peekAsync, "player", target.userId)
	if not ok then
		call.fail("inventory.err.load", { name = target.name })
		return nil
	elseif stored == nil then
		call.fail("inventory.err.never", { name = target.name })
		return nil
	end
	return stored
end

local function change(call: any, body: any, key: string, args: { [string]: any })
	local target = call.args.target
	args.name = target.name
	local ok, problem = context.data.sendAsync("player", target.userId, body)
	if ok then
		call.ok(if Inventory.services.find(target.userId) then key else "inventory.later", args)
	elseif problem == "cheio" then
		call.fail("inventory.err.full", args)
	else
		context.log:warn("mudança em %s: %s", target.name, tostring(problem))
		call.fail("inventory.err.save", args)
	end
end

local function total(slots: { [string]: Rules.Stack }): number
	local count = 0
	for _, stack in slots do
		count += stack.n
	end
	return count
end

local function registerCommands(commands: any)
	commands.on("invsee", function(call)
		local section, player = read(call)
		if section then
			context.net:fire("See", call.player, call.args.target.name, {
				slots = section.slots,
				backpack = section.backpack,
				vip = player ~= nil and vips[player] == true,
			})
		end
	end)
	commands.on("give", function(call)
		local id, n = call.args.item, call.args.amount or 1
		change(call, { op = "give", id = id, n = n }, "inventory.given", {
			count = n,
			item = context.text(catalog[id].name, nil, call.player),
		})
	end)
	commands.on("clearinv", function(call)
		change(call, { op = "clear" }, "inventory.cleared", {})
	end)
	commands.on("inv backpack", function(call)
		local on = call.args.on
		change(call, { op = "backpack", on = on }, if on then "inventory.backpack.on" else "inventory.backpack.off", {})
	end)
	local function age(at: number): string
		local minutes = math.max(0, Inventory.services.date() - at) // 60
		if minutes < 60 then
			return `{minutes}min`
		end
		return if minutes < 1440 then `{minutes // 60}h {minutes % 60}min` else `{minutes // 1440}d`
	end
	commands.on("inv history", function(call)
		local section = read(call)
		if section == nil then
			return
		end
		if #section.history == 0 then
			call.reply("inventory.history.none", { name = call.args.target.name })
			return
		end
		call.reply("inventory.history", { name = call.args.target.name })
		for index, old in section.history do
			call.reply("inventory.history.line", {
				number = index,
				why = context.text("inventory.why." .. old.why, nil, call.player),
				age = age(old.at),
				count = total(old.slots),
			})
		end
	end)
	commands.on("inv restore", function(call)
		local section = read(call)
		if section == nil then
			return
		end
		local number = call.args.number or 1
		local old = section.history[number]
		if old == nil then
			call.fail("inventory.history.missing", { name = call.args.target.name, number = number })
			return
		end
		change(call, { op = "restore", at = old.at }, "inventory.restored", { count = total(old.slots) })
	end)
end

-- Início ---------------------------------------------------------------------------------

function Inventory.init(ctx: Types.Context)
	context = ctx
	level = ctx.getModule("Level")
	for id, item in Items.BASE do
		Inventory.define(id, item)
	end
	Inventory.onUse(BACKPACK, function(player: any): (boolean, string?)
		if Inventory.hasBackpack(player) then
			return false, "inventory.backpack.already"
		end
		return Inventory.setBackpack(player, true), "inventory.backpack.worn"
	end)

	ctx.data.onMessage(apply)
	ctx.data.onPlayerReady(function(player: any)
		vips[player] = if table.find(ctx.perms.groupsOf(player), VIP_GROUP) then true else nil
		send(player)
		refreshBack(player)
	end)
	ctx.perms.changed:Connect(function(player: any)
		if player then
			refreshVip(player)
		else
			for _, everyone in Players:GetPlayers() do
				refreshVip(everyone)
			end
		end
	end)
	ctx.net:handle("Load", function(player: any): any
		local bag = bagOf(player)
		return {
			items = catalog,
			state = if bag
				then { seq = seqs[player] or 0, slots = bag.slots, backpack = bag.backpack, vip = bag.vip }
				else nil,
		}
	end)
	ctx.net:on("Act", Inventory.act)
	registerCommands(ctx.commands)
end

function Inventory.start()
	local home = Instance.new("Folder")
	home.Name = "ItensNoChao"
	home.Parent = workspace
	folder = home

	local function follow(player: Player)
		local function spawned(character: Model)
			local humanoid = character:WaitForChild("Humanoid", 15)
			if humanoid == nil or not humanoid:IsA("Humanoid") then
				return
			end
			humanoid.Died:Once(function()
				if deathDeferred then
					stopUsing(player)
					return
				end
				local root = humanoid.RootPart
				Inventory.died(player, if root then root.Position - Vector3.new(0, 2.5, 0) else nil)
			end)
			character:WaitForChild("RightHand", 15)
			character:WaitForChild("UpperTorso", 15)
			if player.Character == character then
				refreshHand(player)
				refreshBack(player)
			end
		end
		player.CharacterAdded:Connect(spawned)
		if player.Character then
			task.spawn(spawned, player.Character)
		end
	end
	Players.PlayerAdded:Connect(follow)
	Players.PlayerRemoving:Connect(Inventory.forget)
	for _, player in Players:GetPlayers() do
		follow(player)
	end

	while true do
		task.wait(STEP_SECONDS)
		local ok, problem = pcall(Inventory.step, Inventory.services.now())
		if not ok then
			context.log:error("itens no chão: %s", tostring(problem))
		end
	end
end

return Inventory
