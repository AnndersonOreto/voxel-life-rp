--!strict
-- Runtime dos veículos no servidor: cria e tira carros, põe e tira gente dos bancos, prende o carro
-- vazio, desvira o capotado e tira a vida de quem é atropelado. Dirigir está em Shared/Simulation.
--
-- Para os outros módulos:
--   Vehicles.spawn(modelo, cf) -- cf no chão, com a frente para -Z; devolve o chassi, ou nil
--   Vehicles.remove(chassi)
--   Vehicles.of(player)        -- o chassi e o número do banco de quem está num carro
--   Vehicles.leave(player, true) -- tira do carro mesmo andando
--   Vehicles.RanOver(vítima, motorista?, dano, velocidade) -- sinal

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Models = require(ReplicatedStorage.Modules.Vehicles.Models)
local Rules = require(ReplicatedStorage.Modules.Vehicles.Rules)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Siren = require(ReplicatedStorage.Modules.Vehicles.Siren)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Vehicles = {}

Vehicles.RanOver = Signal.new()
Vehicles.services = {
	players = function(): { any }
		return Players:GetPlayers()
	end,
}

local FOLDER = "Veiculos"
local STILL = 0.6 -- studs/s: abaixo disto está parado
local PARK_SECONDS = 0.7 -- vazio e parado por este tempo: prende
local FLIP_SECONDS = 2 -- tombado e parado por este tempo: desvira
local HIT_SECONDS = 1.2 -- a mesma pessoa não apanha duas vezes da mesma batida
local HIT_MARGIN = Vector3.new(1.2, 1, 1.6)
local NEAR = 40 -- até onde /vehicle flip e /vehicle remove procuram
local LIFT = 0.35

type Car = {
	chassis: BasePart,
	model: Models.Model,
	seats: { Seat | VehicleSeat },
	stillFor: number,
	tippedFor: number,
	hit: { [any]: number },
}

local context: Types.Context
local cars: { [BasePart]: Car } = {}
local count = 0

-- Criar e tirar -----------------------------------------------------------------------------

local function folder(): Folder
	local found = workspace:FindFirstChild(FOLDER)
	if found == nil then
		local made = Instance.new("Folder")
		made.Name = FOLDER
		made.Parent = workspace
		return made
	end
	return found :: Folder
end

local function block(name: string, size: Vector3, cf: CFrame, model: Models.Model, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cf
	part.Transparency = 1
	part.Anchored = true
	part.CustomPhysicalProperties = PhysicalProperties.new(model.density, 0.15, 0.05, 100, 1)
	part.Parent = parent
	return part
end

local function weld(chassis: BasePart, part: BasePart)
	local joint = Instance.new("WeldConstraint")
	joint.Part0, joint.Part1 = chassis, part
	joint.Parent = part
	part.Anchored = false
end

function Vehicles.spawn(id: string, cf: CFrame): BasePart?
	local model = Models.get(id)
	if model == nil or count >= context.config.maxCars then
		return nil
	end
	local car = Instance.new("Model")
	car.Name = model.asset
	car.ModelStreamingMode = Enum.ModelStreamingMode.Atomic

	local size, offset = Rules.box(model)
	local chassis = block("Chassi", size, cf * offset, model, car)
	chassis:SetAttribute(Rules.MODEL, model.id)
	chassis:SetAttribute(Rules.HEALTH, 100)
	chassis:SetAttribute(Rules.FUEL, 100)
	-- A cabine só serve para bater: sem peso, o carro fica baixo e não capota.
	local top = model.clearance + size.Y
	local roof = model.size.Y - top
	local cabin = block(
		"Cabine",
		Vector3.new(model.size.X * 0.78, roof, model.size.Z * 0.56),
		cf * CFrame.new(0, top + roof / 2, model.size.Z * 0.12),
		model,
		car
	)
	cabin.Massless = true
	weld(chassis, cabin)

	local seats = {}
	for index, spec in model.seats do
		local seat: any = Instance.new(if spec.driver then "VehicleSeat" else "Seat")
		seat.Name = `Banco{index}`
		seat.Size = Vector3.new(1.6, 0.4, 1.6)
		seat.CFrame = cf * CFrame.new(spec.position)
		seat.Transparency = 1
		seat.CanCollide = false
		seat.CanTouch = false -- não senta quem encosta: só pelo botão
		seat.CanQuery = false
		seat.Massless = true
		seat.Anchored = true
		seat:SetAttribute(Rules.SEAT, index)
		if spec.driver then
			seat.HeadsUpDisplay = false
			-- a direção é da simulação
			seat.MaxSpeed, seat.Torque, seat.TurnSpeed = 0, 0, 0
		end
		seat.Parent = car
		weld(chassis, seat)
		seats[index] = seat
	end

	local center = Instance.new("Attachment")
	center.Name = "Centro"
	center.Parent = chassis
	local push = Instance.new("VectorForce")
	push.Name = "Empurra"
	push.Attachment0 = center
	push.ApplyAtCenterOfMass = true
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.Force = Vector3.zero
	push.Parent = chassis
	local turn = Instance.new("Torque")
	turn.Name = "Gira"
	turn.Attachment0 = center
	turn.RelativeTo = Enum.ActuatorRelativeTo.World
	turn.Torque = Vector3.zero
	turn.Parent = chassis

	car.PrimaryPart = chassis
	car.Parent = folder()
	CollectionService:AddTag(chassis, Rules.TAG)

	cars[chassis] = {
		chassis = chassis,
		model = model,
		seats = seats,
		stillFor = 0,
		tippedFor = 0,
		hit = setmetatable({}, { __mode = "k" }) :: any,
	}
	count += 1
	chassis.Destroying:Once(function()
		if cars[chassis] then
			cars[chassis] = nil
			count -= 1
		end
	end)
	return chassis
end

-- Quem está em pé num banco ---------------------------------------------------------------------

local function humanoidOf(player: any): (Humanoid?, BasePart?)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and humanoid.Health > 0 then
		return humanoid, root
	end
	return nil, nil
end

function Vehicles.of(player: any): (BasePart?, number?)
	local humanoid = humanoidOf(player)
	local seat = humanoid and humanoid.SeatPart
	local index = seat and seat:GetAttribute(Rules.SEAT)
	if seat and seat.Parent and type(index) == "number" then
		return seat.Parent:FindFirstChild("Chassi") :: BasePart?, index
	end
	return nil, nil
end

-- O chassi de quem está ao volante.
local function driving(player: any): BasePart?
	local chassis, index = Vehicles.of(player)
	local car = chassis and cars[chassis]
	return if car and index and car.model.seats[index].driver then chassis else nil
end

function Vehicles.remove(chassis: BasePart)
	local car = cars[chassis]
	if car == nil then
		return
	end
	for _, seat in car.seats do
		local occupant = seat.Occupant
		local player = occupant and Players:GetPlayerFromCharacter(occupant.Parent)
		if player then
			Vehicles.leave(player, true)
		end
	end
	if chassis.Parent then
		chassis.Parent:Destroy()
	end
end

-- Solta o carro para andar.
local function free(car: Car)
	if car.chassis.Anchored then
		car.chassis.Anchored = false
	end
	car.stillFor = 0
end

local function park(car: Car)
	local chassis = car.chassis
	chassis.AssemblyLinearVelocity = Vector3.zero
	chassis.AssemblyAngularVelocity = Vector3.zero
	chassis.Anchored = true
	chassis:SetAttribute(Rules.ANGLE, 0)
	car.stillFor = 0
end

-- Senta. Devolve a chave do aviso, ou nil se deu certo.
function Vehicles.enter(player: any, chassis: any, index: number): string?
	local car = cars[chassis]
	local humanoid, root = humanoidOf(player)
	local seat = car and car.seats[index]
	if car == nil or seat == nil or humanoid == nil or root == nil or humanoid.SeatPart or root.Anchored then
		return "vehicles.err.gone"
	end
	if seat.Occupant then
		return "vehicles.err.taken"
	end
	if chassis:GetAttribute(Rules.LOCKED) then
		return "vehicles.err.locked"
	end
	context.guard.allowTeleport(player)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false) -- o Espaço é do freio de mão
	humanoid:UnequipTools()
	seat:Sit(humanoid)
	if car.model.seats[index].driver then
		chassis:SetAttribute(Rules.GAS, 0)
		chassis:SetAttribute(Rules.WISH, 0)
		free(car)
	end
	return nil
end

-- Um lugar livre para quem desce: a porta dele, a outra, atrás, na frente ou em cima.
local function exitFor(car: Car, index: number, character: Instance): CFrame
	local base = Rules.base(car.chassis, car.model)
	local door = Rules.door(car.model, index)
	local half = car.model.size.Z / 2 + 2.5
	local out = Vector3.new(math.sign(door.X) * 1.6, 0, 0)
	local heading = CFrame.lookAlong(Vector3.zero, (base.LookVector * Vector3.new(1, 0, 1) + Vector3.zAxis * 1e-4).Unit)

	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = { car.chassis.Parent :: Instance, character }
	ray.RespectCanCollide = true
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { character }
	overlap.RespectCanCollide = true
	for _, spot in
		{
			door + out,
			Vector3.new(-door.X - out.X, door.Y, door.Z),
			Vector3.new(0, door.Y, half),
			Vector3.new(0, door.Y, -half),
		}
	do
		local from = base * spot
		-- nem do outro lado de uma parede
		local start = base * Vector3.new(0, car.model.size.Y * 0.7, spot.Z)
		if workspace:Raycast(start, from - start, ray) then
			continue
		end
		local floor = workspace:Raycast(from + Vector3.yAxis * 2, -Vector3.yAxis * 9, ray)
		if floor then
			local at = floor.Position + Vector3.yAxis * 3.1
			if #workspace:GetPartBoundsInBox(CFrame.new(at) * heading, Vector3.new(2.2, 4.4, 1.6), overlap) == 0 then
				return CFrame.new(at) * heading
			end
		end
	end
	return CFrame.new(base.Position + Vector3.yAxis * (car.model.size.Y + 3.2)) * heading
end

-- Desce do carro. forced: mesmo andando. Devolve a chave do aviso, ou nil.
function Vehicles.leave(player: any, forced: boolean?): string?
	local chassis, index = Vehicles.of(player)
	local car = chassis and cars[chassis]
	local humanoid = humanoidOf(player)
	if car == nil or index == nil or humanoid == nil then
		return nil
	end
	if not forced and car.chassis.AssemblyLinearVelocity.Magnitude > context.config.leaveSpeed then
		return "vehicles.err.moving"
	end
	local character = player.Character :: Model
	local at = exitFor(car, index, character)
	context.guard.allowTeleport(player)
	humanoid.Sit = false
	-- a solda do banco some no próximo passo; antes disso, mover o personagem moveria o carro
	task.delay(0.1, function()
		if character.Parent and humanoid.Health > 0 and humanoid.SeatPart == nil then
			context.guard.allowTeleport(player)
			character:PivotTo(at)
		end
	end)
	return nil
end

-- Tranca ou destranca, para quem está ao volante. Devolve a chave do aviso e se está trancado.
function Vehicles.lock(player: any): (string, boolean?)
	local chassis = driving(player)
	if chassis == nil then
		return "vehicles.err.driver", nil
	end
	local locked = not chassis:GetAttribute(Rules.LOCKED)
	chassis:SetAttribute(Rules.LOCKED, if locked then true else nil)
	return if locked then "vehicles.locked.on" else "vehicles.locked.off", locked
end

-- O motorista tira todos os passageiros. Devolve quantos saíram, ou a chave do aviso.
function Vehicles.eject(player: any): (number, string?)
	local chassis = driving(player)
	if chassis == nil then
		return 0, "vehicles.err.driver"
	end
	if chassis.AssemblyLinearVelocity.Magnitude > context.config.leaveSpeed then
		return 0, "vehicles.err.ejectMoving"
	end
	local total = 0
	for _, other in Vehicles.services.players() do
		if other ~= player and Vehicles.of(other) == chassis then
			Vehicles.leave(other, true)
			context.hud.label(other, "baixo", "vehicles.ejected.you", nil, { seconds = 4, sound = "erro" })
			total += 1
		end
	end
	return total, if total == 0 then "vehicles.err.alone" else nil
end

-- O banco esvaziou, por qualquer motivo (desceu, morreu, saiu do jogo).
local function released(player: Player, humanoid: Humanoid, seat: BasePart?)
	local index = seat and seat:GetAttribute(Rules.SEAT)
	if seat == nil or type(index) ~= "number" then
		return
	end
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
	local chassis = seat.Parent and seat.Parent:FindFirstChild("Chassi")
	local car = chassis and cars[chassis :: BasePart]
	if car and car.model.seats[index].driver then
		car.chassis:SetAttribute(Rules.HORN, nil)
		car.chassis:SetAttribute(Rules.SIREN, nil) -- as luzes ficam: viatura parada na ocorrência
		-- trancado é por dentro: sem motorista, ninguém teria como abrir (a chave é do VOX-76)
		car.chassis:SetAttribute(Rules.LOCKED, nil)
		context.log:debug("%s largou o volante", player.Name)
	end
end

-- Atropelar ---------------------------------------------------------------------------------

function Vehicles.runOver(car: Car, player: any, humanoid: any, root: any, speed: number, now: number)
	local damage = Rules.damage(speed, context.config.safeSpeed, context.config.lethalSpeed)
	if damage <= 0 or now < (car.hit[player] or 0) then
		return
	end
	car.hit[player] = now + HIT_SECONDS
	local before = humanoid.Health
	humanoid:TakeDamage(damage)
	if humanoid.Health >= before then
		return -- protegido
	end
	context.guard.allowTeleport(player)
	local away = car.chassis.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	root.AssemblyLinearVelocity = away * 0.7 + Vector3.yAxis * math.min(speed * 0.45, 35)
	local occupant = car.seats[1].Occupant
	local driver = occupant and Players:GetPlayerFromCharacter(occupant.Parent)
	Vehicles.RanOver:Fire(player, driver, damage, speed)
end

local function sweep(car: Car, dt: number)
	local chassis = car.chassis
	local velocity = chassis.AssemblyLinearVelocity
	if chassis.Anchored or velocity.Magnitude <= context.config.safeSpeed then
		return
	end
	local people = {}
	for _, player in Players:GetPlayers() do
		local humanoid, root = humanoidOf(player)
		if humanoid and root and humanoid.SeatPart == nil and not root.Anchored then
			if (root.Position - chassis.Position).Magnitude < car.model.size.Z + velocity.Magnitude * 0.1 then
				people[player] = { humanoid, root }
			end
		end
	end
	if next(people) == nil then
		return
	end
	local now = time()
	local size = car.model.size + HIT_MARGIN * 2
	for player, pair in people do
		local root = pair[2] :: BasePart
		local ahead = CFrame.new(velocity * (dt + 0.05)) * chassis.CFrame
		for _, at in { chassis.CFrame, ahead } do
			local spot = at:PointToObjectSpace(root.Position)
			if
				math.abs(spot.X) < size.X / 2
				and math.abs(spot.Z) < size.Z / 2
				and math.abs(spot.Y) < size.Y / 2 + 1
			then
				-- só o que vem na direção dele: quem anda ao lado do carro não apanha
				local toward = (root.Position - chassis.Position) * Vector3.new(1, 0, 1)
				local speed = if toward.Magnitude > 0.1 then velocity:Dot(toward.Unit) else velocity.Magnitude
				Vehicles.runOver(car, player, pair[1], root, speed, now)
				break
			end
		end
	end
end

-- Estacionar e desvirar -----------------------------------------------------------------------

-- Põe de rodas no chão, no mesmo lugar e olhando para o mesmo lado.
function Vehicles.flip(chassis: BasePart)
	local car = cars[chassis]
	if car == nil then
		return
	end
	local look = chassis.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.1 then
		look = Vector3.zAxis
	end
	local size, offset = Rules.box(car.model)
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = { chassis.Parent :: Instance }
	ray.RespectCanCollide = true
	local from = chassis.Position + Vector3.yAxis * size.X
	local floor = workspace:Raycast(from, -Vector3.yAxis * 40, ray)
	local ground = if floor then floor.Position else chassis.Position - Vector3.yAxis * (car.model.size.Y / 2)
	chassis.AssemblyLinearVelocity = Vector3.zero
	chassis.AssemblyAngularVelocity = Vector3.zero
	chassis.CFrame = CFrame.lookAlong(ground + Vector3.yAxis * LIFT, look) * offset
	car.tippedFor = 0
end

local function number(value: any): number
	return if type(value) == "number" then value else 0
end

local function tend(car: Car, dt: number)
	local chassis = car.chassis
	-- Quem dirige pelo toque não passa pelo controle do Roblox: é daqui que o Level vê que ele está ativo.
	local wheel: any = car.seats[1]
	local gas, wish = number(chassis:GetAttribute(Rules.GAS)), number(chassis:GetAttribute(Rules.WISH))
	if wheel.ThrottleFloat ~= gas then
		wheel.ThrottleFloat = gas
	end
	if wheel.SteerFloat ~= wish then
		wheel.SteerFloat = wish
	end
	if chassis.Anchored then
		return
	end
	local slow = chassis.AssemblyLinearVelocity.Magnitude < STILL and chassis.AssemblyAngularVelocity.Magnitude < STILL
	local tipped = chassis.CFrame.UpVector.Y < 0.45
	car.tippedFor = if tipped and chassis.AssemblyLinearVelocity.Magnitude < 4 then car.tippedFor + dt else 0
	if car.tippedFor >= FLIP_SECONDS then
		Vehicles.flip(chassis)
	end
	car.stillFor = if slow and not tipped and car.seats[1].Occupant == nil then car.stillFor + dt else 0
	if car.stillFor >= PARK_SECONDS then
		park(car)
	end
end

function Vehicles.step(dt: number)
	for chassis, car in table.clone(cars) do
		if not chassis:IsDescendantOf(workspace) then
			cars[chassis] = nil -- caiu no vazio
			count -= 1
			continue
		end
		tend(car, dt)
		sweep(car, dt)
	end
end

-- Comandos --------------------------------------------------------------------------------

local function nearest(player: any): BasePart?
	local inside = Vehicles.of(player)
	if inside then
		return inside
	end
	local _, root = humanoidOf(player)
	local best, distance = nil :: BasePart?, NEAR
	if root then
		for chassis in cars do
			local far = (chassis.Position - root.Position).Magnitude
			if far < distance then
				best, distance = chassis, far
			end
		end
	end
	return best
end

local function setCommands(ctx: Types.Context)
	local commands = ctx.commands
	if commands == nil then
		return
	end
	commands.on("vehicle spawn", function(call)
		local model = Models.get(call.args.model)
		local _, root = humanoidOf(call.player or {})
		if model == nil or root == nil then
			call.fail("vehicles.err.body")
			return
		end
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		look = if look.Magnitude > 0.1 then look.Unit else -Vector3.zAxis
		local ray = RaycastParams.new()
		ray.FilterType = Enum.RaycastFilterType.Exclude
		ray.FilterDescendantsInstances = { root.Parent :: Instance }
		ray.RespectCanCollide = true
		local from = root.Position + look * (model.size.X / 2 + 5) + Vector3.yAxis * 4
		local floor = workspace:Raycast(from, -Vector3.yAxis * 20, ray)
		if floor == nil then
			call.fail("vehicles.err.floor")
			return
		end
		-- de lado, com a porta do motorista para quem chamou
		local side = -look:Cross(Vector3.yAxis)
		local chassis = Vehicles.spawn(model.id, CFrame.lookAlong(floor.Position, side, floor.Normal))
		if chassis then
			call.ok("vehicles.spawned", { name = model.name })
		else
			call.fail("vehicles.err.many", { max = ctx.config.maxCars })
		end
	end)
	commands.on("vehicle flip", function(call)
		local chassis = nearest(call.player or {})
		if chassis then
			Vehicles.flip(chassis)
			call.ok("vehicles.flipped")
		else
			call.fail("vehicles.err.none")
		end
	end)
	commands.on("vehicle remove", function(call)
		local chassis = nearest(call.player or {})
		if chassis then
			Vehicles.remove(chassis)
			call.ok("vehicles.removed")
		else
			call.fail("vehicles.err.none")
		end
	end)
	commands.on("vehicle clear", function(call)
		local total = count
		for chassis in table.clone(cars) do
			Vehicles.remove(chassis)
		end
		call.ok("vehicles.cleared", { count = total })
	end)
end

function Vehicles.init(ctx: Types.Context)
	context = ctx
	cars, count = {}, 0

	local function reply(player: any, key: string?): any
		return { notice = if key then ctx.text(key, nil, player) else nil }
	end
	ctx.net:handle("Enter", function(player: any, chassis: any, index: number)
		local car = cars[chassis]
		if car == nil or car.model.seats[index] == nil then
			return reply(player, "vehicles.err.gone")
		end
		local door = Rules.base(chassis, car.model) * Rules.door(car.model, index)
		if not ctx.guard.near(player, door, Rules.ENTER_REACH + Rules.ENTER_SLACK) then
			return reply(player, "vehicles.err.gone")
		end
		return reply(player, Vehicles.enter(player, chassis, index))
	end)
	ctx.net:handle("Leave", function(player: any)
		return reply(player, Vehicles.leave(player))
	end)
	ctx.net:on("Horn", function(player: any, on: boolean)
		local chassis = driving(player)
		if chassis then
			chassis:SetAttribute(Rules.HORN, if on then true else nil)
		end
	end)
	ctx.net:on("Lights", function(player: any)
		local chassis = driving(player)
		if chassis then
			chassis:SetAttribute(Rules.LIGHTS, if chassis:GetAttribute(Rules.LIGHTS) then nil else true)
		end
	end)
	ctx.net:on("Hazard", function(player: any)
		local chassis = driving(player)
		if chassis then
			chassis:SetAttribute(Rules.HAZARD, if chassis:GetAttribute(Rules.HAZARD) then nil else true)
		end
	end)
	-- A viatura que ele dirige.
	local function patrol(player: any): BasePart?
		local chassis = driving(player)
		return if chassis and cars[chassis].model.siren then chassis else nil
	end
	ctx.net:on("Beacon", function(player: any)
		local chassis = patrol(player)
		if chassis then
			local on = not chassis:GetAttribute(Rules.BEACON)
			chassis:SetAttribute(Rules.BEACON, if on then true else nil)
			if not on then
				chassis:SetAttribute(Rules.SIREN, nil)
			end
		end
	end)
	ctx.net:on("Siren", function(player: any, tone: number)
		local chassis = patrol(player)
		if chassis and Siren.TONES[tone] then
			local on = chassis:GetAttribute(Rules.SIREN) ~= tone
			chassis:SetAttribute(Rules.SIREN, if on then tone else nil)
			if on then
				chassis:SetAttribute(Rules.BEACON, true) -- sirene sem luz não existe
			end
		end
	end)
	ctx.net:on("Pattern", function(player: any, direction: number)
		local chassis = patrol(player)
		if chassis then
			chassis:SetAttribute(Rules.PATTERN, Siren.turn(chassis:GetAttribute(Rules.PATTERN), direction))
		end
	end)
	ctx.net:handle("Lock", function(player: any)
		local key, locked = Vehicles.lock(player)
		return { notice = ctx.text(key, nil, player), done = locked ~= nil }
	end)
	ctx.net:handle("Eject", function(player: any)
		local total, problem = Vehicles.eject(player)
		if problem then
			return reply(player, problem)
		end
		return { notice = ctx.plural("vehicles.ejected", total, nil, player), done = true }
	end)
	setCommands(ctx)
end

function Vehicles.start()
	local function character(player: Player, model: Model)
		local humanoid = model:WaitForChild("Humanoid", 10) :: Humanoid?
		if humanoid == nil then
			return
		end
		local seat: BasePart? = nil
		humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
			local before = seat
			seat = humanoid.SeatPart
			if before and before ~= seat then
				released(player, humanoid, before)
			end
		end)
	end
	local function follow(player: Player)
		player.CharacterAdded:Connect(function(model)
			character(player, model)
		end)
		if player.Character then
			task.spawn(character, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(follow)
	for _, player in Players:GetPlayers() do
		follow(player)
	end
	RunService.PostSimulation:Connect(function(dt: number)
		local ok, problem = pcall(Vehicles.step, dt)
		if not ok then
			context.log:error("%s", tostring(problem))
		end
	end)
end

return Vehicles
