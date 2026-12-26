--!strict
-- Runtime do Doors no servidor: a verdade sobre cada porta (aberta, fechada, trancada).
--
-- As folhas já vêm fechadas do mapa e o servidor não mexe nelas: abrir é desligar a
-- colisão e trocar o atributo EstaAberta; quem gira a folha é cada cliente, liso e sem
-- gastar rede. A folha só volta a ser sólida quando terminou de fechar e o vão está livre,
-- então ela não prende nem empurra ninguém.
--
-- Para os outros módulos:
--   Doors.rule("policia", function(player, door) return ... end)  -- quem abre estas portas
--   Doors.setAccess(porta, "imovel-12")                           -- muda a regra da porta
--   Doors.find(peça) · Doors.nearest(posição, distância)          -- acha uma porta
--   Doors.open(porta) · Doors.close(porta) · Doors.lock(porta, true)
--   Doors.Changed(porta, aberta)                                  -- evento

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Layout = require(ReplicatedStorage.Modules.Doors.Layout)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Doors = {}

local STEP_SECONDS = 0.15
local CELL = 32
local SLACK = 5 -- folga do servidor sobre o alcance (atraso da rede)
local COMMAND_REACH = 16 -- /door pega a porta mais perto até aqui
local HEIGHT = 6 -- diferença de altura para ainda ser o mesmo andar
local PAIR_GAP = 1.2 -- distância entre as pontas de duas folhas da mesma porta

type Leaf = {
	model: Model,
	hinge: CFrame,
	side: number,
	degrees: number,
	axis: string?,
	width: number,
	height: number,
	solids: { BasePart },
}
export type Door = {
	id: number,
	leaves: { Leaf },
	kind: Layout.Kind,
	center: Vector3, -- meio do vão, na altura da mão
	auto: boolean,
	access: string?,
	group: string?,
	number: number?,
	lock: boolean?, -- true: trancada pela staff; false: liberada; nil: vale a regra
	open: boolean,
	solid: boolean,
	closeAt: number?, -- quando fechar sozinha
	solidAt: number?, -- fechando: quando a folha volta a ser sólida
}
type Rule = (player: any, door: Door) -> boolean
export type Person = { player: any, position: Vector3, driving: boolean }

-- Evento público: Changed(porta, aberta).
Doors.Changed = Signal.new()

local context: Types.Context
local doors: { [number]: Door } = {}
local byModel: { [Instance]: Door } = {}
local moving: { [Door]: boolean } = {} -- abertas ou fechando: só estas são conferidas
local rules: { [string]: { Rule } } = {}
local noPass: { [any]: boolean } = {} -- staff que quer ser tratada como jogador comum
local allGrid = Layout.grid(CELL)
local autoGrid = Layout.grid(CELL)
local lastId = 0

-- Troca nos testes.
Doors.now = os.clock

-- Quem está vivo na cidade, e se está dirigindo (os testes trocam).
function Doors.people(): { Person }
	local list = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
			local seat = humanoid.SeatPart
			table.insert(list, {
				player = player,
				position = root.Position,
				driving = seat ~= nil and seat:IsA("VehicleSeat"),
			})
		end
	end
	return list
end

-- Alguma coisa solta (personagem, carro) no caminho da folha fechada? (os testes trocam)
local overlap = OverlapParams.new()
overlap.MaxParts = 40
function Doors.isBlocked(door: Door): boolean
	for _, leaf in door.leaves do
		local depth = if door.kind == "cancela" then 6 else 2.4
		local low = if door.kind == "cancela" then -3 else 0.2
		local height = if door.kind == "cancela" then 7 else leaf.height - 0.2
		local cf = leaf.hinge * CFrame.new(leaf.side * leaf.width / 2, low + height / 2, 0)
		for _, part in workspace:GetPartBoundsInBox(cf, Vector3.new(leaf.width, height, depth), overlap) do
			if not part.Anchored then
				return true
			end
		end
	end
	return false
end

local function setAttribute(door: Door, name: string, value: any)
	for _, leaf in door.leaves do
		leaf.model:SetAttribute(name, value)
	end
end

local function setSolid(door: Door, solid: boolean)
	door.solid = solid
	for _, leaf in door.leaves do
		for _, part in leaf.solids do
			part.CanCollide = solid
			part.CanQuery = solid
		end
	end
end

-- O cliente mostra o cadeado: trancada pela staff ou com regra.
local function publishLock(door: Door)
	setAttribute(door, Layout.LOCKED, door.lock == true or (door.lock == nil and door.access ~= nil))
end

local function setAuto(door: Door)
	local auto = door.kind == "cancela" or (door.kind == "vidro" and door.access == nil and door.group == nil)
	if auto and door.kind == "vidro" then
		for _, name in Layout.HOMES do
			local homes = workspace:FindFirstChild("Predios") and (workspace :: any).Predios:FindFirstChild(name)
			if homes and door.leaves[1].model:IsDescendantOf(homes) then
				auto = false
			end
		end
	end
	door.auto = auto
	setAttribute(door, Layout.AUTO, auto)
	Layout.remove(autoGrid, door, door.center)
	if auto then
		Layout.insert(autoGrid, door, door.center)
	end
end

local function place(door: Door)
	Layout.remove(allGrid, door, door.center)
	Layout.remove(autoGrid, door, door.center)
	local sum = Vector3.zero
	for _, leaf in door.leaves do
		sum += (leaf.hinge * CFrame.new(leaf.side * leaf.width / 2, 0, 0)).Position
	end
	local up = if door.kind == "cancela" then 0 elseif door.kind == "cofre" then -1 else 3.6
	door.center = sum / #door.leaves + Vector3.yAxis * up
	Layout.insert(allGrid, door, door.center)
	setAttribute(door, Layout.CENTER, door.center)
	setAttribute(door, Layout.ID, door.id)
	setAttribute(door, Layout.OPEN, door.open)
	setAuto(door)
	publishLock(door)
end

-- Lê a folha e a põe fechada. nil: não é uma porta completa.
local function readLeaf(model: Model): Leaf?
	local side = tonumber(model:GetAttribute(Layout.SIDE))
	local degrees = tonumber(model:GetAttribute(Layout.DEGREES))
	if side == nil or degrees == nil then
		return nil
	end
	local axis = model:GetAttribute(Layout.AXIS) :: string?
	local hinge = model:GetPivot()
	-- a folha salva aberta (mapa antigo) é fechada aqui, uma vez só (depois disso tem PortaId)
	local closed = model:GetAttribute(Layout.CLOSED) == true or model:GetAttribute(Layout.ID) ~= nil
	local current = if closed then hinge else Layout.pose(hinge, side, degrees, axis, 1)
	local leaf: Leaf = {
		model = model,
		hinge = hinge,
		side = side,
		degrees = degrees,
		axis = axis,
		width = 0,
		height = 0,
		solids = {},
	}
	local parts, frames = {}, {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			local offset = current:ToObjectSpace(part.CFrame)
			local half = (offset - offset.Position):VectorToWorldSpace(part.Size) / 2
			leaf.width = math.max(leaf.width, side * offset.X + math.abs(half.X))
			leaf.height = math.max(leaf.height, offset.Y + math.abs(half.Y))
			table.insert(parts, part)
			table.insert(frames, hinge * offset)
			part.CanTouch = false
			if part.CanCollide then
				table.insert(leaf.solids, part)
			end
		end
	end
	if #parts == 0 then
		return nil
	end
	if not closed then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		model.WorldPivot = hinge -- o pivô continua na dobradiça
	end
	model:SetAttribute(Layout.HINGE, hinge)
	return leaf
end

local function tip(leaf: Leaf): Vector3
	return (leaf.hinge * CFrame.new(leaf.side * leaf.width, 0, 0)).Position
end

-- A outra folha da mesma porta: de frente, na mesma parede, com as pontas encostadas.
local function partnerOf(leaf: Leaf, kind: Layout.Kind): Door?
	if kind == "cancela" or kind == "cofre" then
		return nil
	end
	local found: Door? = nil
	local at = tip(leaf)
	Layout.near(allGrid, at, function(other: Door)
		local first = other.leaves[1]
		if
			#other.leaves == 1
			and other.kind == kind
			and first.side ~= leaf.side
			and first.hinge.LookVector:Dot(leaf.hinge.LookVector) > 0.99
			and (tip(first) - at).Magnitude <= PAIR_GAP
			and first.model.Parent == leaf.model.Parent
		then
			found = other
		end
	end)
	return found
end

-- Passa a cuidar de uma folha. Devolve a porta dela.
function Doors.attach(model: Model): Door?
	if byModel[model] then
		return byModel[model]
	end
	local leaf = readLeaf(model)
	if leaf == nil then
		return nil
	end
	local kind = Layout.kindOf(model)
	local door = partnerOf(leaf, kind)
	if door then
		table.insert(door.leaves, leaf)
	else
		lastId += 1
		door = {
			id = lastId,
			leaves = { leaf },
			kind = kind,
			center = leaf.hinge.Position,
			auto = false,
			access = model:GetAttribute(Layout.ACCESS) :: string?,
			group = model:GetAttribute(Layout.GROUP) :: string?,
			number = tonumber(model:GetAttribute(Layout.NUMBER)),
			lock = nil,
			open = false,
			solid = true,
			closeAt = nil,
			solidAt = nil,
		} :: Door
	end
	local result = door :: Door
	doors[result.id] = result
	byModel[model] = result
	place(result)
	setSolid(result, result.solid)
	return result
end

function Doors.detach(model: Instance)
	local door = byModel[model]
	if door == nil then
		return
	end
	byModel[model] = nil
	for index, leaf in door.leaves do
		if leaf.model == model then
			table.remove(door.leaves, index)
			break
		end
	end
	if #door.leaves == 0 then
		Layout.remove(allGrid, door, door.center)
		Layout.remove(autoGrid, door, door.center)
		doors[door.id] = nil
		moving[door] = nil
	else
		place(door)
	end
end

function Doors.count(): number
	local n = 0
	for _ in doors do
		n += 1
	end
	return n
end

-- A porta de um Model ou de uma peça dele.
function Doors.find(instance: Instance?): Door?
	while instance and instance ~= workspace do
		if byModel[instance] then
			return byModel[instance]
		end
		instance = instance.Parent
	end
	return nil
end

function Doors.nearest(position: Vector3, distance: number): Door?
	local best: Door?, bestDistance = nil, distance
	Layout.near(allGrid, position, function(door: Door, at: Vector3)
		local d = (at - position).Magnitude
		if d <= bestDistance then
			best, bestDistance = door, d
		end
	end)
	return best
end

-- Os portões de um grupo, em ordem.
function Doors.inGroup(group: string): { Door }
	local list = {}
	for _, door in doors do
		if door.group == group then
			table.insert(list, door)
		end
	end
	table.sort(list, function(a, b)
		return (a.number or 0) < (b.number or 0)
	end)
	return list
end

-- Diz quem abre as portas com esta regra. Vários módulos podem somar: basta um aceitar.
function Doors.rule(name: string, fn: Rule)
	rules[name] = rules[name] or {}
	table.insert(rules[name], fn)
end

function Doors.setAccess(door: Door, access: string?)
	door.access = access
	setAuto(door)
	publishLock(door)
end

-- A staff passa por qualquer regra (menos por /door lock), até desligar com /door pass.
local function staffPasses(player: any): boolean
	return not noPass[player] and context.perms ~= nil and context.perms.has(player, "doors.open")
end

local function followsRule(player: any, door: Door): boolean
	if door.access == nil or door.lock == false or staffPasses(player) then
		return true
	end
	for _, fn in rules[door.access] or {} do
		local ok, allowed = pcall(fn, player, door)
		if ok and allowed == true then
			return true
		elseif not ok then
			context.log:error("regra %s: %s", door.access :: string, tostring(allowed))
		end
	end
	return false
end

-- O jogador pode abrir esta porta? Se não, a chave do aviso.
function Doors.allows(player: any, door: Door): (boolean, string?)
	if door.lock == true then
		return false, "doors.err.locked"
	end
	if not followsRule(player, door) then
		return false, Layout.NOTICES[door.access :: string] or "doors.only.other"
	end
	return true, nil
end

-- Outro portão do mesmo grupo que ainda não terminou de fechar.
local function otherOpen(door: Door): Door?
	if door.group == nil then
		return nil
	end
	for other in moving do
		if other ~= door and other.group == door.group then
			return other
		end
	end
	return nil
end

-- Abre. seconds: em quanto tempo fecha sozinha (padrão: o do Config).
-- Devolve false, a chave do motivo e os dados dela quando não abre.
function Doors.open(door: Door, seconds: number?): (boolean, string?, { [string]: any }?)
	if door.lock == true then
		return false, "doors.err.locked", nil
	end
	local other = otherOpen(door)
	if other then
		return false, "doors.err.oneAtATime", { number = other.number or 0 }
	end
	local config = context.config
	local wait = seconds
		or (
			if door.group then config.gateSeconds elseif door.auto then config.autoCloseSeconds else config.closeSeconds
		)
	door.closeAt = Doors.now() + wait
	if not door.open then
		door.open = true
		door.solidAt = nil
		moving[door] = true
		setSolid(door, false)
		setAttribute(door, Layout.OPEN, true)
		Doors.Changed:Fire(door, true)
	end
	return true, nil, nil
end

-- Fecha. Com alguém no vão, espera (devolve false).
function Doors.close(door: Door): boolean
	if not door.open then
		return true
	end
	if Doors.isBlocked(door) then
		return false
	end
	door.open = false
	door.closeAt = nil
	door.solidAt = Doors.now() + (Layout.SWING[door.kind] or 0.5)
	setAttribute(door, Layout.OPEN, false)
	Doors.Changed:Fire(door, false)
	return true
end

-- Tranca de verdade: ninguém abre, nem a staff, até destrancar.
function Doors.lock(door: Door, locked: boolean?)
	door.lock = locked
	publishLock(door)
	if locked == true and door.open then
		door.closeAt = Doors.now()
		Doors.close(door)
	end
end

-- Alguém chega perto das automáticas: abre, ou deixa aberta mais um pouco.
local function greet(person: Person)
	local config = context.config
	Layout.near(autoGrid, person.position, function(door: Door, center: Vector3)
		local gate = door.kind == "cancela"
		if gate ~= person.driving then
			return
		end
		local reach = if gate then config.vehicleDistance else config.autoDistance
		if (center - person.position).Magnitude > reach + 8 or math.abs(center.Y - person.position.Y) > HEIGHT then
			return
		end
		-- de frente para o vão: perto na direção de passar e dentro da largura
		for _, leaf in door.leaves do
			local p = leaf.hinge:PointToObjectSpace(person.position)
			local along = p.X * leaf.side
			if math.abs(p.Z) <= reach and along >= -3 and along <= leaf.width + 3 then
				if door.open then
					door.closeAt = Doors.now() + config.autoCloseSeconds
				elseif Doors.allows(person.player, door) then
					Doors.open(door)
				end
				return
			end
		end
	end)
end

-- Um passo: abre as automáticas, fecha as que venceram e firma as que terminaram.
function Doors.step()
	for _, person in Doors.people() do
		greet(person)
	end
	local now = Doors.now()
	for door in table.clone(moving) do
		if door.open then
			if door.closeAt and now >= door.closeAt then
				Doors.close(door) -- com gente no vão, tenta de novo no próximo passo
			end
		elseif door.solidAt and now >= door.solidAt then
			if Doors.isBlocked(door) then
				-- alguém entrou enquanto ela fechava: abre de novo
				moving[door] = nil
				door.solidAt = nil
				if door.lock == true then
					door.solidAt = now + STEP_SECONDS
					moving[door] = true
				else
					Doors.open(door, context.config.autoCloseSeconds)
				end
			else
				door.solidAt = nil
				moving[door] = nil
				setSolid(door, true)
			end
		end
	end
end

-- O botão numa porta. Devolve o aviso para o jogador, ou nil.
function Doors.use(player: any, door: Door): string?
	local function say(key: string, args: { [string]: any }?): string
		return context.text(key, args, player)
	end
	if door.kind == "cancela" then
		return nil
	end
	if door.open then
		if not Doors.close(door) then
			return say("doors.err.blocked")
		end
		return nil
	end
	-- os portões em camadas só abrem pela sala de controle
	if door.group and not staffPasses(player) then
		return say("doors.err.control", { number = door.number or 0 })
	end
	local allowed, why = Doors.allows(player, door)
	if not allowed then
		return say(why :: string)
	end
	local ok, problem, args = Doors.open(door)
	return if ok then nil else say(problem :: string, args)
end

-- Sala de controle da prisão -------------------------------------------------------------
local PRISON = "prisao"

local function controlMenu(player: any): any
	local function say(key: string, args: { [string]: any }?): string
		return context.text(key, args, player)
	end
	local options = {}
	for _, door in Doors.inGroup(PRISON) do
		table.insert(options, {
			id = `{if door.open then "fechar" else "abrir"}-{door.number or 0}`,
			name = say("doors.control.gate", { number = door.number or 0 }),
			icon = if door.open then "🟢" else "🔴",
			detail = say(if door.open then "doors.control.isOpen" else "doors.control.isClosed"),
			button = say(if door.open then "doors.control.close" else "doors.control.open"),
		})
	end
	return {
		title = say("doors.control.title"),
		text = say("doors.control.text", { seconds = context.config.gateSeconds }),
		icon = "🚨",
		options = options,
	}
end

local function mayControl(player: any): string?
	-- a mesa segue a regra dos próprios portões (polícia)
	for _, door in Doors.inGroup(PRISON) do
		if not followsRule(player, door) then
			return context.text(Layout.NOTICES[door.access :: string] or "doors.only.other", nil, player)
		end
	end
	return nil
end

function Doors.init(ctx: Types.Context)
	context = ctx
	doors, byModel, moving, rules, noPass = {}, {}, {}, {}, {}
	allGrid, autoGrid = Layout.grid(CELL), Layout.grid(CELL)
	lastId = 0

	ctx.net:handle("Use", function(player: any, model: any)
		local door = byModel[model]
		if door == nil then
			return {}
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and (humanoid.Health <= 0 or humanoid.SeatPart ~= nil) then
			return {}
		end
		if ctx.guard and not ctx.guard.near(player, door.center, ctx.config.reach + SLACK) then
			return { notice = ctx.text("doors.err.far", nil, player) }
		end
		return { notice = Doors.use(player, door) }
	end)

	local interact = ctx.interact
	if interact then
		interact.on("controle", {
			style = "botao",
			color = "governo",
			title = "doors.control.title",
			action = "doors.control.use",
			reach = 6,
			use = function(player: any)
				return mayControl(player) or controlMenu(player)
			end,
			choose = function(player: any, _point: any, optionId: string)
				local refusal = mayControl(player)
				if refusal then
					return refusal
				end
				local action, number = string.match(optionId, "^(%a+)%-(%d+)$")
				for _, door in Doors.inGroup(PRISON) do
					if door.number == tonumber(number) then
						if action == "fechar" then
							if not Doors.close(door) then
								return ctx.text("doors.err.blocked", nil, player)
							end
						else
							local ok, problem, args = Doors.open(door)
							if not ok then
								return ctx.text(problem :: string, args, player)
							end
						end
					end
				end
				return controlMenu(player)
			end,
		})
	end

	local commands = ctx.commands
	if commands == nil then
		return
	end

	-- A porta mais perto de quem digitou, ou o aviso de que não há nenhuma.
	local function pick(call: any): Door?
		local character = call.player and call.player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local door = if root then Doors.nearest(root.Position, COMMAND_REACH) else nil
		if door == nil then
			call.fail("doors.err.none")
		end
		return door
	end

	commands.on("door", function(call)
		local door = pick(call)
		if door == nil then
			return
		end
		local function say(key: string): string
			return ctx.text(key, nil, call.player)
		end
		call.reply("doors.status", {
			state = say(if door.open then "doors.state.open" else "doors.state.closed"),
			lock = say(
				if door.lock == true
					then "doors.lock.locked"
					elseif door.access and door.lock == nil then Layout.NOTICES[door.access] or "doors.only.other"
					else "doors.lock.public"
			),
		})
	end)
	commands.on("door open", function(call)
		local door = pick(call)
		if door then
			local ok, problem, args = Doors.open(door)
			if ok then
				call.ok("doors.opened")
			else
				call.fail(problem :: string, args)
			end
		end
	end)
	commands.on("door close", function(call)
		local door = pick(call)
		if door then
			if Doors.close(door) then
				call.ok("doors.closed")
			else
				call.fail("doors.err.blocked")
			end
		end
	end)
	commands.on("door lock", function(call)
		local door = pick(call)
		if door == nil then
			return
		end
		if door.lock == true then
			call.fail("doors.err.alreadyLocked")
		elseif door.lock == false and door.access then
			-- estava liberada: volta para a regra dela
			Doors.lock(door, nil)
			call.ok("doors.ruled")
		else
			Doors.lock(door, true)
			call.ok("doors.locked")
		end
	end)
	commands.on("door unlock", function(call)
		local door = pick(call)
		if door == nil then
			return
		end
		if door.lock == true then
			Doors.lock(door, nil)
			call.ok(if door.access then "doors.ruled" else "doors.unlocked")
		elseif door.access and door.lock == nil then
			Doors.lock(door, false)
			call.ok("doors.freed")
		else
			call.fail("doors.err.alreadyUnlocked")
		end
	end)
	commands.on("door pass", function(call)
		if call.player == nil then
			return
		end
		noPass[call.player] = if noPass[call.player] then nil else true
		call.ok(if noPass[call.player] then "doors.pass.off" else "doors.pass.on")
	end)
end

function Doors.start(ctx: Types.Context)
	local savedOpen = 0
	for _, model in CollectionService:GetTagged(Layout.TAG) do
		if model:IsA("Model") and model:IsDescendantOf(workspace) then
			if model:GetAttribute(Layout.CLOSED) ~= true then
				savedOpen += 1
			end
			Doors.attach(model)
		end
	end
	ctx.log:info("%d portas, portões e cancelas", Doors.count())
	if savedOpen > 0 then
		ctx.log:warn("%d folhas salvas abertas no mapa: gere os prédios delas de novo", savedOpen)
	end
	CollectionService:GetInstanceAddedSignal(Layout.TAG):Connect(function(model)
		-- espera as peças entrarem junto com o Model
		task.defer(function()
			if model:IsA("Model") and model:IsDescendantOf(workspace) then
				Doors.attach(model)
			end
		end)
	end)
	CollectionService:GetInstanceRemovedSignal(Layout.TAG):Connect(Doors.detach)
	Players.PlayerRemoving:Connect(function(player)
		noPass[player] = nil
	end)
	local since = 0
	RunService.Heartbeat:Connect(function(dt: number)
		since += dt
		if since >= STEP_SECONDS then
			since = 0
			Doors.step()
		end
	end)
end

return Doors
