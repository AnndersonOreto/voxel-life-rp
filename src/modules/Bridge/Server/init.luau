--!strict
-- Runtime do Bridge no servidor: sobe e desce a ponte de içamento.
--
-- Subir: as cancelas fecham e os sinais piscam; com as cancelas fechadas, o vão só sobe
-- quando não há ninguém em cima dele (espera até clearSeconds e desiste, abrindo de novo).
-- Descer: o vão desce e, quando chega, as cancelas abrem e os sinais apagam. Dá para
-- inverter no meio do caminho. Enquanto o vão não está embaixo, barreiras invisíveis nas
-- pontas fixas impedem que alguém pule as cancelas e caia.
--
-- O servidor move as peças (com Server Authority, o servidor manda nas posições).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Layout = require(ReplicatedStorage.Modules.Bridge.Layout)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Bridge = {}

export type State = "down" | "closing" | "rising" | "up" | "lowering" | "opening"

-- Evento público: StateChanged(estado novo).
Bridge.StateChanged = Signal.new()

type Weight = { model: Model, rest: CFrame }
-- rel: onde fica o pivô do Model em relação à dobradiça (lido com a cancela aberta)
type Gate = { model: Model, open: CFrame, closed: CFrame, rel: CFrame }
type Rig = {
	model: Model,
	lift: number,
	span: Model,
	spanRest: CFrame,
	weights: { Weight },
	cables: { BasePart },
	gates: { Gate },
	signals: { BasePart },
	barriers: { BasePart },
}

local context: Types.Context
local rigs: { Rig } = {}
local state: State = "down"
local lift = 0 -- 0 = vão embaixo, 1 = erguido
local gate = 0 -- 0 = cancelas abertas, 1 = fechadas
local waited = 0 -- segundos esperando o vão ficar vazio
local blinkClock = 0
local operator: any = nil -- o call de quem mandou (para avisar no fim)

-- Onde estão os personagens (os testes trocam).
function Bridge.characters(): { Vector3 }
	local list = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			table.insert(list, root.Position)
		end
	end
	return list
end

local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function setCable(part: BasePart, bottom: Vector3, top: Vector3)
	local length = (top - bottom).Magnitude
	if length < 0.05 then
		return
	end
	part.Size = Vector3.new(part.Size.X, part.Size.Y, length)
	part.CFrame = CFrame.lookAt((bottom + top) / 2, top)
end

-- Põe a ponte na pose: vão erguido `lift` (0 a 1), cancelas fechadas `gate` (0 a 1) e
-- sinais acesos (`blink`: nil = apagados; true/false = qual luz de cada par acende).
local function pose(rig: Rig, liftAmount: number, gateAmount: number, blink: boolean?)
	local rise = rig.lift * smooth(liftAmount)
	rig.span:PivotTo(rig.spanRest + Vector3.yAxis * rise)
	for _, weight in rig.weights do
		weight.model:PivotTo(weight.rest - Vector3.yAxis * rise)
	end
	for _, cable in rig.cables do
		local top = cable:GetAttribute(Layout.TOP)
		local bottom = cable:GetAttribute(Layout.BOTTOM)
		if typeof(top) == "Vector3" and typeof(bottom) == "Vector3" then
			local sign = if cable:GetAttribute(Layout.GROUP) == Layout.COUNTERWEIGHT then -1 else 1
			setCable(cable, bottom + Vector3.yAxis * rise * sign, top)
		end
	end
	local closed = smooth(gateAmount)
	for _, g in rig.gates do
		g.model:PivotTo(g.open:Lerp(g.closed, closed) * g.rel)
	end
	for index, light in rig.signals do
		local on = blink ~= nil and ((index % 2 == 0) == blink)
		light.Color = if on then Layout.SIGNAL_ON else Layout.SIGNAL_OFF
		light.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		local glow = light:FindFirstChildWhichIsA("PointLight")
		if glow then
			glow.Enabled = on
		end
	end
	local blocked = liftAmount > 0 or gateAmount > 0.5
	for _, barrier in rig.barriers do
		barrier.CanCollide = blocked
	end
end

-- Lê um modelo de ponte (no formato do Layout). Devolve nil se faltar o vão.
function Bridge.attach(model: Model): Rig?
	local span = model:FindFirstChild(Layout.SPAN)
	if span == nil or not span:IsA("Model") then
		return nil
	end
	local rig: Rig = {
		model = model,
		lift = tonumber(model:GetAttribute(Layout.LIFT)) or 30,
		span = span,
		spanRest = span:GetPivot(),
		weights = {},
		cables = {},
		gates = {},
		signals = {},
		barriers = {},
	}
	for _, child in model:GetDescendants() do
		if child:IsA("Model") and child.Name == Layout.COUNTERWEIGHT then
			table.insert(rig.weights, { model = child, rest = child:GetPivot() })
		elseif child:IsA("Model") and child.Name == Layout.GATE then
			local open, closed = child:GetAttribute(Layout.OPEN), child:GetAttribute(Layout.CLOSED)
			if typeof(open) == "CFrame" and typeof(closed) == "CFrame" then
				-- o modelo é salvo com a cancela aberta: a dobradiça está em `open`
				table.insert(
					rig.gates,
					{ model = child, open = open, closed = closed, rel = open:Inverse() * child:GetPivot() }
				)
			end
		elseif child:IsA("BasePart") and child.Name == Layout.CABLE then
			table.insert(rig.cables, child)
		elseif child:IsA("BasePart") and child.Name == Layout.SIGNAL then
			table.insert(rig.signals, child)
		elseif child:IsA("BasePart") and child.Name == Layout.BARRIER then
			table.insert(rig.barriers, child)
		end
	end
	table.insert(rigs, rig)
	pose(rig, lift, gate, nil)
	return rig
end

function Bridge.count(): number
	return #rigs
end

function Bridge.state(): State
	return state
end

-- Quanto o vão está erguido (0 a 1) e as cancelas fechadas (0 a 1).
function Bridge.progress(): (number, number)
	return lift, gate
end

-- Tem alguém em cima do vão (ou logo acima dele)?
function Bridge.isOccupied(): boolean
	local characters = Bridge.characters()
	for _, rig in rigs do
		local cf, size = rig.span:GetBoundingBox()
		local half = size / 2 + Vector3.new(1, 0, 1)
		for _, position in characters do
			local p = cf:PointToObjectSpace(position)
			if math.abs(p.X) <= half.X and math.abs(p.Z) <= half.Z and p.Y >= -half.Y and p.Y <= half.Y + 8 then
				return true
			end
		end
	end
	return false
end

local function setState(new: State)
	if new == state then
		return
	end
	state = new
	Bridge.StateChanged:Fire(new)
end

local function tell(key: string, kind: string?)
	local call = operator
	if call == nil then
		return
	end
	local ok = pcall(function()
		if kind == "error" then
			call.fail(key)
		elseif kind == "ok" then
			call.ok(key)
		else
			call.reply(key)
		end
	end)
	if not ok then
		operator = nil
	end
end

-- Manda subir. Devolve false (e o motivo) se já está erguida ou subindo.
function Bridge.raise(): (boolean, string?)
	if #rigs == 0 then
		return false, "bridge.none"
	end
	if state == "up" or state == "rising" or state == "closing" then
		return false, "bridge.err.alreadyUp"
	end
	waited = 0
	setState(if lift > 0 then "rising" else "closing")
	return true, nil
end

-- Manda descer. Devolve false (e o motivo) se já está baixa ou descendo.
function Bridge.lower(): (boolean, string?)
	if #rigs == 0 then
		return false, "bridge.none"
	end
	if state == "down" or state == "lowering" or state == "opening" then
		return false, "bridge.err.alreadyDown"
	end
	setState(if lift > 0 then "lowering" else "opening")
	return true, nil
end

-- Avança a ponte `dt` segundos.
function Bridge.step(dt: number)
	local config = context.config
	if state == "closing" then
		gate = math.min(1, gate + dt / config.gateSeconds)
		if gate >= 1 then
			if Bridge.isOccupied() then
				if waited == 0 then
					tell("bridge.waiting")
				end
				waited += dt
				if waited >= config.clearSeconds then
					setState("opening")
					tell("bridge.err.occupied", "error")
					operator = nil
				end
			else
				setState("rising")
			end
		end
	elseif state == "rising" then
		lift = math.min(1, lift + dt / config.liftSeconds)
		if lift >= 1 then
			setState("up")
			tell("bridge.raised", "ok")
			operator = nil
		end
	elseif state == "lowering" then
		lift = math.max(0, lift - dt / config.liftSeconds)
		if lift <= 0 then
			setState("opening")
		end
	elseif state == "opening" then
		gate = math.max(0, gate - dt / config.gateSeconds)
		if gate <= 0 then
			setState("down")
			tell("bridge.lowered", "ok")
			operator = nil
		end
	end
	local blink: boolean? = nil
	if state ~= "down" then
		blinkClock += dt
		blink = math.floor(blinkClock / config.blinkSeconds) % 2 == 0
	else
		blinkClock = 0
	end
	for _, rig in rigs do
		pose(rig, lift, gate, blink)
	end
end

local STATE_KEYS: { [State]: string } = {
	down = "bridge.state.down",
	closing = "bridge.state.closing",
	rising = "bridge.state.rising",
	up = "bridge.state.up",
	lowering = "bridge.state.lowering",
	opening = "bridge.state.opening",
}

function Bridge.init(ctx: Types.Context)
	context = ctx
	rigs = {}
	state = "down"
	lift, gate, waited, blinkClock = 0, 0, 0, 0
	operator = nil

	local commands = ctx.commands
	if commands == nil then
		return
	end

	commands.on("bridge", function(call)
		if #rigs == 0 then
			call.reply("bridge.none")
			return
		end
		call.reply("bridge.status", { state = ctx.text(STATE_KEYS[state], nil, call.player) })
	end)

	commands.on("bridge up", function(call)
		local ok, problem = Bridge.raise()
		if not ok then
			call.fail(problem :: string)
			return
		end
		operator = call
		call.ok("bridge.up")
	end)

	commands.on("bridge down", function(call)
		local ok, problem = Bridge.lower()
		if not ok then
			call.fail(problem :: string)
			return
		end
		operator = call
		call.ok("bridge.down")
	end)
end

function Bridge.start(_ctx: Types.Context)
	for _, model in CollectionService:GetTagged(Layout.TAG) do
		if model:IsA("Model") then
			Bridge.attach(model)
		end
	end
	RunService.Heartbeat:Connect(function(dt: number)
		if state ~= "down" then
			Bridge.step(dt)
		end
	end)
end

return Bridge
