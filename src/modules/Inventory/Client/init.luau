--!strict
-- Runtime do Inventory no cliente: a barra na HUD, a janela, as teclas e o que aparece no
-- chão. O que o jogador faz aparece na hora; o servidor confere e a resposta dele vale.
--
--   1 a 9 (ou L1 e R1): item na mão; a mesma tecla guarda. E (ou Y): abre e fecha.
--   O E é também o dos pontos de interação: com um botão deles na tela, vale o ponto. O G
--   abre sempre.
--   Q (ou seta para baixo): larga um. Ctrl + Q: a pilha toda.
--   Clique (ou R2): usa o item da mão. No toque, tocar de novo no item da mão.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Ground = require(script.Ground)
local Icon = require(ReplicatedStorage.Modules.Inventory.Icon)
local Items = require(ReplicatedStorage.Modules.Inventory.Items)
local Keys = require(ReplicatedStorage.Shared.Core.Keys)
local Rules = require(ReplicatedStorage.Modules.Inventory.Rules)
local Sounds = require(script.Sounds)
local Types = require(ReplicatedStorage.Shared.Core.Types)
local Using = require(script.Using)
local Window = require(script.Window)

local Inventory = {}

local WAIT_SECONDS = 3 -- pedido sem resposta depois disto: vale o que o servidor disse
local PER_SECOND = 20 -- abaixo do limite do remote

type Pending = { seq: number, action: Rules.Action, at: number }
type State = { seq: number, slots: { [string]: Rules.Stack }, backpack: boolean, vip: boolean }

local catalog: { [string]: Items.Item } = {}
local server: State = { seq = 0, slots = {}, backpack = false, vip = false }
local pending: { Pending } = {}
local bag: Rules.Bag = { slots = {}, backpack = false, vip = false }
local seen: Rules.Bag? = nil -- /invsee: o inventário de outra pessoa na janela
local seq = 0
local held = 0
local sent = { at = 0, count = 0 }
local refresh: () -> () = function() end

local function itemOf(id: string): Items.Item
	return catalog[id] or Items.UNKNOWN
end

local function maxOf(id: string): number
	local item = catalog[id]
	return if item then item.stack else 1
end

-- O último estado do servidor mais o que ele ainda não respondeu.
local function rebuild()
	bag = { slots = Rules.cloneSlots(server.slots), backpack = server.backpack, vip = server.vip }
	local now = os.clock()
	for index = #pending, 1, -1 do
		if pending[index].seq <= server.seq or now - pending[index].at > WAIT_SECONDS then
			table.remove(pending, index)
		end
	end
	for _, waiting in pending do
		Rules.apply(bag, waiting.action, maxOf)
	end
	refresh()
end

function Inventory.init(ctx: Types.Context)
	ctx.net:on("State", function(state: any)
		server = state
		rebuild()
	end)
	ctx.net:on("Item", function(id: string, item: any)
		catalog[id] = item
		refresh()
	end)
end

function Inventory.start(ctx: Types.Context)
	local me = Players.LocalPlayer
	local playerGui = me:WaitForChild("PlayerGui")
	local bar = ctx.hud.slot("itens")
	local bagButton = ctx.hud.slot("inventario")
	local window: any

	local function say(message: string, seconds: number)
		ctx.hud.label("baixo", message, { seconds = seconds })
	end

	local function caption(id: string, amount: number): string
		local name = ctx.text(itemOf(id).name)
		return if amount > 1 then `{amount}x {name}` else name
	end

	-- Pede ao servidor e já mostra o resultado.
	local function act(kind: string, from: number, to: number, amount: number): boolean
		local now = os.clock()
		if now - sent.at > 1 then
			sent = { at = now, count = 0 }
		end
		if sent.count >= PER_SECOND then
			return false
		end
		local action: Rules.Action = { kind = kind, from = from, to = to, amount = amount }
		if kind ~= "use" and kind ~= "select" then
			if not Rules.apply(bag, action, maxOf) then
				return false
			end
			Sounds.play(if kind == "drop" then "largar" else "mover")
		end
		sent.count += 1
		seq += 1
		table.insert(pending, { seq = seq, action = action, at = now })
		ctx.net:fire("Act", seq, kind, from, to, amount)
		refresh()
		task.delay(WAIT_SECONDS + 0.1, function()
			if pending[1] and os.clock() - pending[1].at > WAIT_SECONDS then
				rebuild()
			end
		end)
		return true
	end

	local function hold(index: number)
		held = if index == held then 0 else index
		act("select", held, 0, 0)
		local stack = if held > 0 then Rules.get(bag, held) else nil
		if stack then
			say(ctx.text(itemOf(stack.id).name), 1.5)
		end
	end

	local function flying(): boolean
		local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		return root ~= nil and root:GetAttribute("StaffFly") == true
	end

	local function useHeld(): boolean
		local stack = if held > 0 then Rules.get(bag, held) else nil
		if stack and itemOf(stack.id).usable then
			act("use", held, 0, 1)
			return true
		end
		return false
	end

	local function closeWindow()
		if window.isOpen() then
			window.close()
			seen = nil
			ctx.hud.cover(nil)
			Sounds.play("fechar")
		end
	end
	local function openWindow(name: string?)
		if window.isOpen() then
			window.close()
		end
		ctx.hud.cover(closeWindow)
		window.render(seen or bag, if seen then 0 else held)
		window.open(name or ctx.text("inventory.title"), seen ~= nil)
		Sounds.play("abrir")
	end

	window = Window.new({
		parent = playerGui,
		text = ctx.text,
		item = itemOf,
		act = act,
		onClose = closeWindow,
	})

	local loaded = false -- sem o catálogo ainda não dá para desenhar
	refresh = function()
		if not loaded then
			return
		end
		local items: { [number]: any } = {}
		for index = 1, Rules.COLUMNS do
			local stack = Rules.get(bag, index)
			if stack then
				items[index] = {
					icon = "item:" .. stack.id,
					amount = stack.n,
					draw = function(parent: Instance)
						Icon.draw(parent, itemOf(stack.id))
					end,
				}
			end
		end
		bar.set({
			items = items,
			selected = if held > 0 then held else nil,
			onSelect = function(index: number)
				if index == held and UserInputService.PreferredInput == Enum.PreferredInput.Touch and useHeld() then
					return
				end
				hold(index)
			end,
		})
		bagButton.set({})
		if window.isOpen() then
			window.render(seen or bag, if seen then 0 else held)
		end
	end

	ctx.net:on("Got", function(id: string, amount: number)
		Sounds.play("pegar")
		say(`+{amount} {ctx.text(itemOf(id).name)}`, 2)
	end)
	ctx.net:on("See", function(name: string, other: any)
		seen = other
		openWindow(ctx.text("inventory.of", { name = name }))
	end)
	ctx.languageChanged:Connect(refresh)

	-- Teclas --------------------------------------------------------------------------------
	-- O clique serviu para outra coisa: um botão da tela ou um atendente.
	local function clickTaken(): boolean
		local mouse = me:GetMouse()
		for _, item in playerGui:GetGuiObjectsAtPosition(mouse.X, mouse.Y) do
			if item:IsA("GuiButton") or item.Active then
				return true
			end
		end
		local target: Instance? = mouse.Target
		while target and target ~= workspace do
			if target:FindFirstChildOfClass("ClickDetector") then
				return true
			end
			target = target.Parent
		end
		return false
	end

	local context = Keys.context("VoxelInventario")
	local digits = { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }
	for index, digit in digits do
		Keys.bind(context, `Item{index}`, { (Enum.KeyCode :: any)[digit] }, function()
			if not window.isOpen() then
				hold(index)
				return
			end
			-- Com a janela aberta, leva o item apontado para esse espaço da barra.
			local from = window.target()
			if from and seen == nil and from ~= index then
				act("move", from, index, 0)
			end
		end)
	end
	local function step(way: number)
		if not window.isOpen() then
			hold(if held == 0 then (if way > 0 then 1 else 9) else (held - 1 + way) % Rules.COLUMNS + 1)
		end
	end
	Keys.bind(context, "ItemSeguinte", { Enum.KeyCode.ButtonR1 }, function()
		step(1)
	end)
	Keys.bind(context, "ItemAnterior", { Enum.KeyCode.ButtonL1 }, function()
		step(-1)
	end)
	Keys.bind(context, "Largar", { Enum.KeyCode.Q, Enum.KeyCode.DPadDown }, function()
		-- No /fly da staff, o Q desce.
		if seen or flying() then
			return
		end
		local slot: number? = if window.isOpen() then window.target() elseif held > 0 then held else nil
		if slot and Rules.get(bag, slot) then
			local all = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl)
				or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
			act("drop", slot, 0, if all then 0 else 1)
		end
	end)
	Keys.bind(context, "Usar", { Enum.KeyCode.MouseLeftButton, Enum.KeyCode.ButtonR2 }, function()
		local input = UserInputService.PreferredInput
		if input == Enum.PreferredInput.Touch then
			return
		elseif window.isOpen() then
			-- Controle: usa o escolhido. O mouse usa com o botão direito, na própria janela.
			local slot = window.target()
			local stack = if slot and seen == nil then Rules.get(bag, slot) else nil
			if input == Enum.PreferredInput.Gamepad and stack and itemOf(stack.id).usable then
				act("use", slot, 0, 1)
			end
			return
		end
		if input == Enum.PreferredInput.Gamepad or not clickTaken() then
			useHeld()
		end
	end)
	local function toggle()
		if window.isOpen() then
			closeWindow()
		else
			openWindow()
		end
	end
	Keys.bind(context, "Inventario", { Enum.KeyCode.G, Enum.KeyCode.ButtonY }, toggle, bagButton.button)
	ctx.interact.idle(function()
		-- No /fly da staff, o E sobe.
		if window.isOpen() or not flying() then
			toggle()
		end
	end, window.isOpen)
	Keys.mount(context)

	local taken = Ground.start(caption, itemOf)
	ctx.net:on("Taken", taken)
	Using.start()
	task.spawn(Sounds.load)

	while true do
		local ok, reply = pcall(function()
			return ctx.net:invoke("Load")
		end)
		if ok and type(reply) == "table" then
			for id, item in reply.items do
				catalog[id] = item
			end
			if reply.state and reply.state.seq >= server.seq then
				server = reply.state
			end
			loaded = true
			break
		end
		task.wait(3)
	end
	rebuild()
end

return Inventory
