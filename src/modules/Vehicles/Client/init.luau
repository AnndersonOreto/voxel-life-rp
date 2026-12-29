--!strict
-- Runtime dos veículos no cliente: desenha os carros por perto, toca os sons, mostra a velocidade e
-- manda buzina, farol, sirene e sair. Dirigir está em Shared/Simulation.
--
--   PC: W A S D, Espaço (freio de mão), K (buzina), L (farol), O (pisca-alerta), T (trancar), P (tirar
--     os passageiros), I (controles), F (sair). Viatura: J (luzes), B N M (toques), V (padrão)
--   Controle: R2, L2, analógico, A (freio de mão), L3 (buzina), R1 (farol), X (trancar), Y (tirar os
--     passageiros), R3 (controles), B (sair). Viatura: L1 (luzes), seta para baixo (próximo toque)
--   Toque: Touch.luau e, na viatura, SirenBox.luau

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local CoreSimulation = require(ReplicatedStorage.Shared.Core.Simulation)
local Gears = require(ReplicatedStorage.Modules.Vehicles.Gears)
local Keys = require(ReplicatedStorage.Shared.Core.Keys)
local Models = require(ReplicatedStorage.Modules.Vehicles.Models)
local Rules = require(ReplicatedStorage.Modules.Vehicles.Rules)
local Siren = require(ReplicatedStorage.Modules.Vehicles.Siren)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Body = require(script.Body)
local Controls = require(script.Controls)
local SirenBox = require(script.SirenBox)
local Sounds = require(script.Sounds)
local Touch = require(script.Touch)

local Vehicles = {}

local SHOW, HIDE = 420, 480 -- studs: monta e desmonta o corpo do carro
local NEAR_SECONDS = 0.5
local REVS_FOLLOW = 12 -- por segundo: o ponteiro do giro acompanha sem pular
local HINT_SECONDS = 9
local SKID = 14 -- studs/s de lado em que o pneu canta
local HEIGHT = 7
-- Mudou um destes: faz o clique do botão.
local SWITCHES = { Rules.LIGHTS, Rules.BEACON, Rules.SIREN, Rules.PATTERN, Rules.HAZARD, Rules.LOCKED }

type Car = {
	chassis: BasePart,
	model: Models.Model,
	body: Body.Body?,
	sounds: Sounds.Sounds?,
	taken: { [Instance]: boolean },
	buttons: string?, -- o que está ligado, para o clique
	gear: number,
	revs: number,
}

function Vehicles.start(ctx: Types.Context)
	local me = Players.LocalPlayer
	local cars: { [BasePart]: Car } = {}
	local slot = ctx.hud.slot("veiculo")
	local holder = Instance.new("Folder")
	holder.Name = "CarrosNaTela"
	holder.Parent = workspace
	local ground = RaycastParams.new()
	ground.FilterType = Enum.RaycastFilterType.Exclude
	ground.RespectCanCollide = true
	ground.IgnoreWater = true

	local function eye(): Vector3
		local camera = workspace.CurrentCamera
		return if camera then camera.CFrame.Position else Vector3.zero
	end

	-- Os carros --------------------------------------------------------------------------------
	local function hide(car: Car)
		if car.body then
			car.body:destroy()
			car.body = nil
		end
		if car.sounds then
			car.sounds:destroy()
			car.sounds = nil
		end
	end

	local function seatsOf(car: Car): { any }
		local list = {}
		for _, seat in (car.chassis.Parent or car.chassis):GetChildren() do
			if seat:GetAttribute(Rules.SEAT) then
				table.insert(list, seat)
			end
		end
		return list
	end

	local function add(chassis: Instance)
		if not chassis:IsA("BasePart") or cars[chassis] or not chassis:IsDescendantOf(workspace) then
			return
		end
		local model = Models.get(chassis:GetAttribute(Rules.MODEL))
		if model then
			cars[chassis] = { chassis = chassis, model = model, taken = {}, gear = 0, revs = Gears.IDLE }
		end
	end
	CollectionService:GetInstanceAddedSignal(Rules.TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(Rules.TAG):Connect(function(chassis)
		local car = cars[chassis :: BasePart]
		if car then
			hide(car)
			cars[chassis :: BasePart] = nil
		end
	end)
	for _, chassis in CollectionService:GetTagged(Rules.TAG) do
		add(chassis)
	end

	local function sort()
		local from = eye()
		local ignore: { Instance } = { holder }
		for chassis, car in cars do
			local far = (chassis.Position - from).Magnitude
			if car.body == nil and far < SHOW then
				car.body = Body.new(chassis, car.model, holder)
				car.sounds = Sounds.new(chassis)
			elseif car.body and far > HIDE then
				hide(car)
			end
			if chassis.Parent then
				table.insert(ignore, chassis.Parent)
			end
		end
		for _, player in Players:GetPlayers() do
			if player.Character then
				table.insert(ignore, player.Character)
			end
		end
		ground.FilterDescendantsInstances = ignore
	end

	-- A malha chegou depois (ou foi trocada): monta de novo.
	local function watch(folder: Instance)
		if folder.Name == Rules.ASSETS then
			local function again()
				for _, car in cars do
					hide(car)
				end
			end
			folder.ChildAdded:Connect(again)
			again()
		end
	end
	ReplicatedStorage.ChildAdded:Connect(watch)
	local assets = ReplicatedStorage:FindFirstChild(Rules.ASSETS)
	if assets then
		watch(assets)
	end

	local function number(value: any): number
		return if type(value) == "number" then value else 0
	end

	-- Som e luz de um carro montado.
	local function live(car: Car, now: number, dt: number)
		local chassis, sounds, body = car.chassis, car.sounds, car.body
		if sounds == nil or body == nil then
			return
		end
		local driver = false
		for _, seat in seatsOf(car) do
			local on = seat.Occupant ~= nil
			driver = driver or (on and seat:IsA("VehicleSeat"))
			if (car.taken[seat] == true) ~= on then
				car.taken[seat] = on
				sounds:once("door")
			end
		end
		local velocity = if chassis.Anchored then Vector3.zero else chassis.AssemblyLinearVelocity
		local speed = velocity:Dot(chassis.CFrame.LookVector)
		local gas = if driver then number(chassis:GetAttribute(Rules.GAS)) else 0
		local hand = driver and chassis:GetAttribute(Rules.HAND) == true
		local revs
		car.gear, revs = Gears.step(car.gear, speed, gas, car.model)
		car.revs += (revs - car.revs) * (1 - math.exp(-REVS_FOLLOW * dt))
		sounds:engine(driver, car.revs, math.abs(gas), car.model.pitch)
		sounds:loop("horn", chassis:GetAttribute(Rules.HORN) == true)
		local tone = chassis:GetAttribute(Rules.SIREN)
		for index in Siren.TONES do
			sounds:loop(`siren{index}`, tone == index)
		end
		local buttons = ""
		for _, name in SWITCHES do
			buttons ..= `{chassis:GetAttribute(name)} `
		end
		if car.buttons and car.buttons ~= buttons then
			sounds:once("click")
		end
		car.buttons = buttons
		sounds:loop("skid", math.abs(velocity:Dot(chassis.CFrame.RightVector)) > SKID)
		body:lights(now, hand or gas * speed < -1)
	end

	-- Eu no carro ------------------------------------------------------------------------------
	local function mySeat(): (Car?, any)
		local character = me.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local seat: any = humanoid and humanoid.SeatPart
		if seat and seat.Parent and seat:GetAttribute(Rules.SEAT) then
			local chassis = seat.Parent:FindFirstChild("Chassi")
			return chassis and cars[chassis], seat
		end
		return nil, nil
	end
	local function driving(): Car?
		local car, seat = mySeat()
		return if car and seat:IsA("VehicleSeat") then car else nil
	end

	local function ask(remote: string, ...: any)
		local ok, reply = pcall(ctx.net.invoke, ctx.net, remote, ...)
		if ok and type(reply) == "table" and reply.notice then
			if not reply.done then
				ctx.hud.sound("erro")
			end
			ctx.interact.notice(reply.notice)
		end
	end
	local function leave()
		if mySeat() then
			ask("Leave")
		end
	end

	-- No carro, estas teclas são só dele (R1 e L1 também trocam o item da mão).
	local keys = Keys.context("VoxelVeiculo", { Enabled = false, Priority = 2100, Sink = true })
	Keys.bind(keys, "SairDoCarro", { Enum.KeyCode.F, Enum.KeyCode.ButtonB }, leave)
	Keys.bind(
		keys,
		"Buzina",
		{ Enum.KeyCode.K, Enum.KeyCode.ButtonL3 },
		function()
			if driving() then
				ctx.net:fire("Horn", true)
			end
		end,
		nil,
		function()
			if driving() then
				ctx.net:fire("Horn", false)
			end
		end
	)
	Keys.bind(keys, "Farol", { Enum.KeyCode.L, Enum.KeyCode.ButtonR1 }, function()
		if driving() then
			ctx.net:fire("Lights")
		end
	end)
	Keys.bind(keys, "PiscaAlerta", { Enum.KeyCode.O }, function()
		if driving() then
			ctx.net:fire("Hazard")
		end
	end)
	-- Da viatura.
	local function patrol(remote: string, ...: any)
		local car = driving()
		if car and car.model.siren then
			ctx.net:fire(remote, ...)
		end
	end
	Keys.bind(keys, "Giroflex", { Enum.KeyCode.J, Enum.KeyCode.ButtonL1 }, function()
		patrol("Beacon")
	end)
	for index, key in { Enum.KeyCode.B, Enum.KeyCode.N, Enum.KeyCode.M } do
		Keys.bind(keys, `Sirene{index}`, { key }, function()
			patrol("Siren", index)
		end)
	end
	Keys.bind(keys, "ProximaSirene", { Enum.KeyCode.DPadDown }, function()
		local car = driving()
		local tone = car and car.chassis:GetAttribute(Rules.SIREN)
		-- no último toque, repetir desliga
		patrol("Siren", if type(tone) == "number" then math.min(tone + 1, #Siren.TONES) else 1)
	end)
	Keys.bind(keys, "PadraoDasLuzes", { Enum.KeyCode.V }, function()
		patrol("Pattern", 1)
	end)
	local function lock()
		if mySeat() then
			ask("Lock")
		end
	end
	local function eject()
		if mySeat() then
			ask("Eject")
		end
	end
	Keys.bind(keys, "Trancar", { Enum.KeyCode.T, Enum.KeyCode.ButtonX }, lock)
	Keys.bind(keys, "TirarPassageiros", { Enum.KeyCode.P, Enum.KeyCode.ButtonY }, eject)
	local controls = Controls.new(ctx, function()
		local car, seat = mySeat()
		return { driver = seat ~= nil and seat:IsA("VehicleSeat"), siren = car ~= nil and car.model.siren }
	end)
	Keys.bind(keys, "VerControles", { Enum.KeyCode.I, Enum.KeyCode.ButtonR3 }, controls.toggle)
	Keys.mount(keys)

	local sirenBox = SirenBox.new({
		parent = slot.box,
		text = function(key)
			return ctx.text(key)
		end,
		keyboard = function()
			return UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		end,
		tone = function(index)
			patrol("Siren", index)
		end,
		beacon = function()
			patrol("Beacon")
		end,
		pattern = function(direction)
			patrol("Pattern", direction)
		end,
		lights = function()
			patrol("Lights")
		end,
		hazard = function()
			patrol("Hazard")
		end,
	})

	local touch: any = nil
	task.spawn(function()
		touch = Touch.new({
			content = slot.content,
			context = me:WaitForChild(CoreSimulation.CONTEXT_NAME),
			texts = function()
				return { gas = ctx.text("vehicles.gas"), brake = ctx.text("vehicles.brake") }
			end,
			horn = function(on)
				if driving() then
					ctx.net:fire("Horn", on)
				end
			end,
			lights = function()
				ctx.net:fire("Lights")
			end,
			siren = function()
				patrol("Beacon")
			end,
			leave = leave,
		})
	end)
	ctx.languageChanged:Connect(function()
		sirenBox.rebuild()
		if touch then
			touch.relabel()
		end
	end)
	local function onTouch(car: Car?, seat: any)
		if touch then
			local on = car ~= nil and UserInputService.PreferredInput == Enum.PreferredInput.Touch
			touch.show(if on then seat:IsA("VehicleSeat") else nil, car ~= nil and car.model.siren)
		end
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		sirenBox.rebuild()
		onTouch(mySeat())
	end)

	local inside: Instance? = nil
	local function changed(car: Car?, seat: any)
		inside = seat
		keys.Enabled = seat ~= nil
		local character = me.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			-- o Espaço é do freio de mão
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, seat == nil)
		end
		if car and seat:IsA("VehicleSeat") then
			local input = UserInputService.PreferredInput
			if input == Enum.PreferredInput.KeyboardAndMouse then
				ctx.hud.label("esquerda", ctx.text("vehicles.hint"), { seconds = HINT_SECONDS })
			end
		else
			ctx.hud.clear("esquerda")
		end
		if car == nil then
			slot.clear()
			sirenBox.render(nil, 0)
			controls.close()
		end
		onTouch(car, seat)
	end

	-- A cada quadro -----------------------------------------------------------------------------
	local sinceSort = NEAR_SECONDS
	local padlock = { icon = "cadeadoAberto", use = lock }
	local seen = { icon = "cadeadoAberto", on = false } -- o passageiro só vê
	local help = { icon = "ajuda", use = controls.toggle }
	local driverButtons = { { icon = "bota", use = eject }, padlock, help }
	local otherButtons = { seen, help }
	RunService.PreRender:Connect(function(dt: number)
		sinceSort += dt
		if sinceSort >= NEAR_SECONDS then
			sinceSort = 0
			sort()
		end
		local car, seat = mySeat()
		if seat ~= inside then
			changed(car, seat)
		end
		local parts: { BasePart }, frames: { CFrame } = {}, {}
		local now = workspace:GetServerTimeNow()
		for _, other in cars do
			if other.body then
				other.body:move(dt, parts, frames, ground)
				live(other, now, dt)
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
		end
		if car then
			local chassis = car.chassis
			local speed = chassis.AssemblyLinearVelocity.Magnitude
			local driver = seat:IsA("VehicleSeat")
			padlock.icon = if chassis:GetAttribute(Rules.LOCKED) then "cadeado" else "cadeadoAberto"
			seen.icon = padlock.icon
			local lights = chassis:GetAttribute(Rules.LIGHTS) == true
			slot.set({
				speed = if speed < 0.5 then 0 else Rules.kmh(speed),
				gear = Gears.name(car.gear),
				lights = lights,
				condition = number(chassis:GetAttribute(Rules.HEALTH)),
				fuel = number(chassis:GetAttribute(Rules.FUEL)),
				buttons = if driver then driverButtons else otherButtons,
			})
			local beacon = chassis:GetAttribute(Rules.BEACON) == true
			sirenBox.render(
				if driver and car.model.siren
					then {
						beacon = beacon,
						tone = chassis:GetAttribute(Rules.SIREN),
						pattern = chassis:GetAttribute(Rules.PATTERN),
						lights = lights,
						hazard = chassis:GetAttribute(Rules.HAZARD) == true,
					}
					else nil,
				now
			)
			if touch then
				touch.render(lights, beacon)
			end
		end
	end)

	-- O botão E: o lugar livre com a porta mais perto.
	ctx.interact.source(function(position: Vector3, humanoid: Humanoid): any
		if humanoid.SeatPart then
			return nil
		end
		local best: any, bestAt, bestDistance = nil, Vector3.zero, Rules.ENTER_REACH
		local bestCar: Car? = nil
		for chassis, car in cars do
			if (chassis.Position - position).Magnitude > car.model.size.Z + Rules.ENTER_REACH then
				continue
			end
			local base = Rules.base(chassis, car.model)
			for _, seat in seatsOf(car) do
				if seat.Occupant then
					continue
				end
				local door = base * Rules.door(car.model, seat:GetAttribute(Rules.SEAT))
				local flat = (door - position) * Vector3.new(1, 0, 1)
				if flat.Magnitude < bestDistance and math.abs(door.Y - position.Y) < HEIGHT then
					best, bestAt, bestDistance, bestCar = seat, door, flat.Magnitude, car
				end
			end
		end
		local car = bestCar
		if best == nil or car == nil then
			return nil
		end
		local index = best:GetAttribute(Rules.SEAT)
		return {
			key = best,
			position = bestAt,
			distance = bestDistance,
			text = ctx.text(
				if car.chassis:GetAttribute(Rules.LOCKED)
					then "vehicles.locked"
					elseif best:IsA("VehicleSeat") then "vehicles.drive"
					else "vehicles.enter"
			),
			use = function()
				ask("Enter", car.chassis, index)
			end,
		}
	end)
end

return Vehicles
