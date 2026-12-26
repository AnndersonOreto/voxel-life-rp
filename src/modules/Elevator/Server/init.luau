--!strict
-- Runtime do Elevator no servidor.
--
-- Cada andar tem uma cabine igual e parada; só a do andar atual abre a porta. Na viagem, a
-- porta fecha, o visor conta os andares e, ao chegar, quem está dentro passa para a mesma
-- posição na cabine do destino (as cabines são idênticas, então não se percebe). Assim
-- ninguém cai nem fica preso no poço, e funciona igual no celular.
--
-- Pedidos: o botão de fora e os da cabine marcam andares. O elevador atende primeiro os que
-- estão no sentido em que vai e depois os do outro lado. Porta com alguém no vão reabre.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Layout = require(ReplicatedStorage.Modules.Elevator.Layout)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Elevator = {}

export type State = "closed" | "opening" | "open" | "closing" | "moving"

type Leaf = { part: BasePart, closed: CFrame, width: number, side: number }
type Floor = {
	order: number,
	label: string,
	short: string,
	center: CFrame,
	size: Vector3,
	leaves: { Leaf },
	displays: { TextLabel },
	buttons: { [number]: BasePart },
	call: BasePart?,
}
export type Lift = {
	name: string,
	floors: { Floor },
	at: number, -- andar atual (ordem)
	target: number?, -- para onde está indo
	direction: number, -- 1 sobe, -1 desce
	requests: { [number]: boolean },
	state: State,
	door: number, -- 0 = fechada, 1 = aberta
	timer: number,
	shown: string,
}

type Rider = { player: any, position: Vector3 }

local THIN = 0.15 -- largura da folha recolhida

local context: Types.Context
local lifts: { Lift } = {}
local enabled = true

-- Quem está no jogo e onde (os testes trocam).
function Elevator.riders(): { Rider }
	local list = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			table.insert(list, { player = player, position = root.Position })
		end
	end
	return list
end

-- Leva um jogador pelo mesmo deslocamento das cabines (os testes trocam).
function Elevator.move(player: any, from: CFrame, to: CFrame)
	local character = player.Character
	if character == nil then
		return
	end
	context.guard.allowTeleport(player)
	character:PivotTo(to * from:ToObjectSpace(character:GetPivot()))
end

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function poseDoor(floor: Floor, amount: number)
	local open = smooth(amount)
	for _, leaf in floor.leaves do
		local width = leaf.width + (THIN - leaf.width) * open
		local size = leaf.part.Size
		leaf.part.Size = Vector3.new(width, size.Y, size.Z)
		-- a borda de fora fica no batente; a de dentro recua
		leaf.part.CFrame = leaf.closed * CFrame.new(leaf.side * (leaf.width - width) / 2, 0, 0)
	end
end

local function show(lift: Lift, text: string)
	if lift.shown == text then
		return
	end
	lift.shown = text
	for _, floor in lift.floors do
		for _, label in floor.displays do
			label.Text = text
		end
	end
end

local function light(lift: Lift, order: number, on: boolean)
	local color = if on then Layout.BUTTON_ON else Layout.BUTTON_OFF
	for _, floor in lift.floors do
		local button = floor.buttons[order]
		if button then
			button.Color = color
		end
	end
	local own = lift.floors[order]
	if own.call then
		own.call.Color = if on then Layout.BUTTON_ON else Color3.fromRGB(236, 230, 223)
	end
end

-- Dentro da cabine do andar (margem em x e z)?
local function inside(floor: Floor, position: Vector3): boolean
	local p = floor.center:PointToObjectSpace(position)
	local half = floor.size / 2
	return math.abs(p.X) <= half.X and math.abs(p.Z) <= half.Z and p.Y >= -1 and p.Y <= floor.size.Y + 1
end

-- Alguém no vão da porta?
function Elevator.blocked(lift: Lift): boolean
	local floor = lift.floors[lift.at]
	for _, rider in Elevator.riders() do
		local p = floor.center:PointToObjectSpace(rider.position)
		if math.abs(p.X) <= 2.6 and math.abs(p.Z + floor.size.Z / 2) <= 1.1 and p.Y >= -1 and p.Y <= floor.size.Y then
			return true
		end
	end
	return false
end

-- Próximo pedido: o mais perto no sentido atual; se não houver, o mais perto no outro.
local function nextStop(lift: Lift): number?
	for _, direction in { lift.direction, -lift.direction } do
		local order = lift.at + direction
		while lift.floors[order] do
			if lift.requests[order] then
				lift.direction = direction
				return order
			end
			order += direction
		end
	end
	return nil
end

-- Pede uma parada. Devolve false se estiver desligado ou o andar não existir.
function Elevator.request(lift: Lift, order: number): boolean
	if not enabled or lift.floors[order] == nil then
		return false
	end
	if order == lift.at and lift.state ~= "moving" then
		if lift.state == "closed" or lift.state == "closing" then
			lift.state = "opening"
		elseif lift.state == "open" then
			lift.timer = 0
		end
		return true
	end
	lift.requests[order] = true
	light(lift, order, true)
	return true
end

function Elevator.step(lift: Lift, dt: number)
	local config = context.config
	local floor = lift.floors[lift.at]
	if lift.state == "closed" then
		local target = nextStop(lift)
		if target then
			lift.target = target
			lift.timer = 0
			lift.state = "moving"
		end
	elseif lift.state == "moving" then
		local target = lift.target :: number
		lift.timer += dt
		local distance = math.abs(target - lift.at)
		local passed = math.min(distance, math.floor(lift.timer / config.floorSeconds))
		local now = lift.floors[lift.at + lift.direction * passed]
		if passed < distance then
			show(lift, `{if lift.direction > 0 then "▲" else "▼"} {now.short}`)
			return
		end
		-- chegou: a cabine deste andar passa a ser a do destino
		local arrival = lift.floors[target]
		for _, rider in Elevator.riders() do
			if inside(floor, rider.position) then
				Elevator.move(rider.player, floor.center, arrival.center)
			end
		end
		lift.at = target
		lift.target = nil
		lift.requests[target] = nil
		light(lift, target, false)
		show(lift, arrival.short)
		lift.state = "opening"
	elseif lift.state == "opening" then
		lift.door = math.min(1, lift.door + dt / config.doorSeconds)
		poseDoor(floor, lift.door)
		if lift.door >= 1 then
			lift.timer = 0
			lift.state = "open"
		end
	elseif lift.state == "open" then
		lift.timer += dt
		if lift.timer >= config.openSeconds and enabled and not Elevator.blocked(lift) then
			lift.state = "closing"
		end
	elseif lift.state == "closing" then
		if Elevator.blocked(lift) then
			lift.state = "opening"
			return
		end
		lift.door = math.max(0, lift.door - dt / config.doorSeconds)
		poseDoor(floor, lift.door)
		if lift.door <= 0 then
			lift.state = "closed"
		end
	end
end

-- Lê um elevador (no formato do Layout). Devolve nil se tiver menos de dois andares.
function Elevator.attach(model: Model): Lift?
	local floors: { Floor } = {}
	for _, child in model:GetChildren() do
		local order, center, size =
			child:GetAttribute(Layout.ORDER), child:GetAttribute(Layout.CENTER), child:GetAttribute(Layout.SIZE)
		if child.Name ~= Layout.FLOOR or typeof(center) ~= "CFrame" or typeof(size) ~= "Vector3" then
			continue
		end
		local floor: Floor = {
			order = order :: number,
			label = tostring(child:GetAttribute(Layout.LABEL)),
			short = tostring(child:GetAttribute(Layout.SHORT)),
			center = center,
			size = size,
			leaves = {},
			displays = {},
			buttons = {},
			call = nil,
		}
		for _, part in child:GetDescendants() do
			if not part:IsA("BasePart") then
				continue
			end
			if part.Name == Layout.LEAF then
				local closed = part:GetAttribute(Layout.CLOSED)
				if typeof(closed) == "CFrame" then
					table.insert(floor.leaves, {
						part = part,
						closed = closed,
						width = tonumber(part:GetAttribute(Layout.WIDTH)) or part.Size.X,
						side = tonumber(part:GetAttribute(Layout.SIDE)) or 1,
					})
				end
			elseif part.Name == Layout.DISPLAY then
				local label = part:FindFirstChildWhichIsA("TextLabel", true)
				if label then
					table.insert(floor.displays, label)
				end
			elseif part.Name == Layout.BUTTON then
				local target = tonumber(part:GetAttribute(Layout.TARGET))
				if target then
					floor.buttons[target] = part
				end
			elseif part.Name == Layout.CALL then
				floor.call = part
			end
		end
		table.insert(floors, floor)
	end
	table.sort(floors, function(a, b)
		return a.order < b.order
	end)
	if #floors < 2 then
		return nil
	end
	-- começa no térreo (sigla "T"), ou no andar mais baixo
	local start = 1
	for i, floor in floors do
		floor.order = i
		if floor.short == "T" then
			start = i
		end
	end
	local lift: Lift = {
		name = tostring(model:GetAttribute(Layout.LABEL) or model.Name),
		floors = floors,
		at = start,
		target = nil,
		direction = 1,
		requests = {},
		state = "closed",
		door = 0,
		timer = 0,
		shown = "",
	}
	show(lift, floors[start].short)
	table.insert(lifts, lift)
	return lift
end

function Elevator.all(): { Lift }
	return lifts
end

function Elevator.isEnabled(): boolean
	return enabled
end

-- Desligado: termina a viagem em curso e fica parado, com a porta aberta.
function Elevator.setEnabled(on: boolean)
	enabled = on
	for _, lift in lifts do
		if not on then
			for order in lift.requests do
				if order ~= lift.target then
					lift.requests[order] = nil
					light(lift, order, false)
				end
			end
			if lift.state == "closed" or lift.state == "closing" then
				lift.state = "opening"
			end
		else
			lift.timer = 0
		end
	end
end

-- Um jogador apertou um botão (`part`), que pede o andar `order` do elevador.
function Elevator.press(player: any, lift: Lift, part: BasePart, order: number): boolean
	if not context.guard.near(player, part, context.config.reach) then
		return false
	end
	return Elevator.request(lift, order)
end

local function connect(lift: Lift)
	for i, floor in lift.floors do
		local call = floor.call
		if call then
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = context.text("elevator.prompt.call")
			prompt.ObjectText = context.text("elevator.prompt.name")
			-- curto, para não esconder o botão de uma porta vizinha (a tecla é a mesma)
			prompt.MaxActivationDistance = 5
			prompt.RequiresLineOfSight = false
			prompt.Parent = call
			CollectionService:AddTag(prompt, Layout.PROMPT)
			prompt.Triggered:Connect(function(player: Player)
				Elevator.press(player, lift, call, i)
			end)
		end
		for target, button in floor.buttons do
			local detector = Instance.new("ClickDetector")
			detector.MaxActivationDistance = context.config.reach
			detector.Parent = button
			detector.MouseClick:Connect(function(player: Player)
				-- botão de uma cabine que não é a atual: busca quem ficou nela
				if i ~= lift.at then
					Elevator.request(lift, i)
				end
				Elevator.press(player, lift, button, target)
			end)
		end
	end
end

function Elevator.init(ctx: Types.Context)
	context = ctx
	lifts = {}
	enabled = true

	local commands = ctx.commands
	if commands == nil then
		return
	end
	commands.on("elevator", function(call)
		if #lifts == 0 then
			call.reply("elevator.none")
			return
		end
		call.reply(if enabled then "elevator.status.on" else "elevator.status.off")
		for _, lift in lifts do
			call.reply("elevator.line", { name = lift.name, floor = lift.floors[lift.at].label })
		end
	end)
	commands.on("elevator on", function(call)
		if enabled then
			call.fail("elevator.err.alreadyOn")
			return
		end
		Elevator.setEnabled(true)
		call.ok("elevator.on")
	end)
	commands.on("elevator off", function(call)
		if not enabled then
			call.fail("elevator.err.alreadyOff")
			return
		end
		Elevator.setEnabled(false)
		call.ok("elevator.off")
	end)
end

function Elevator.start(_ctx: Types.Context)
	for _, model in CollectionService:GetTagged(Layout.TAG) do
		if model:IsA("Model") and model:IsDescendantOf(workspace) then
			local lift = Elevator.attach(model)
			if lift then
				connect(lift)
			end
		end
	end
	RunService.Heartbeat:Connect(function(dt: number)
		for _, lift in lifts do
			if lift.state ~= "closed" or next(lift.requests) then
				Elevator.step(lift, dt)
			end
		end
	end)
end

return Elevator
