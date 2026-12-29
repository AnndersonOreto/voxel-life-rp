--!strict
-- O corpo do carro que o jogador vê, só neste cliente: segue o chassi invisível, gira e vira as rodas,
-- mexe a suspensão e acende as luzes. A malha vem de ReplicatedStorage.Veiculos; enquanto ela não
-- existe, aparecem caixas do mesmo tamanho.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Models = require(ReplicatedStorage.Modules.Vehicles.Models)
local Physics = require(ReplicatedStorage.Modules.Vehicles.Physics)
local Rules = require(ReplicatedStorage.Modules.Vehicles.Rules)
local Siren = require(ReplicatedStorage.Modules.Vehicles.Siren)

local Body = {}
Body.__index = Body

local WHEELS = { "RodaFrenteEsquerda", "RodaFrenteDireita", "RodaTrasEsquerda", "RodaTrasDireita" }
local DROP = Physics.SAG -- até onde a roda desce no ar
local FOLLOW = 18 -- por segundo: a suspensão acompanha sem tremer
local HAZARD = 0.42 -- segundos de cada piscada do pisca-alerta

type Wheel = { parts: { BasePart }, frames: { CFrame }, center: Vector3, drop: number }
type Paint = { part: BasePart, color: Color3, material: Enum.Material }

export type Body = typeof(setmetatable(
	{} :: {
		chassis: BasePart,
		model: Models.Model,
		holder: Model,
		parts: { BasePart },
		frames: { CFrame },
		wheels: { Wheel },
		paints: { [string]: Paint },
		beams: { SpotLight },
		flashes: { PointLight },
		spin: number,
		shown: string,
		last: CFrame,
	},
	Body
))

local function ready(part: BasePart)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
end

local function box(name: string, size: Vector3, cf: CFrame, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- As caixas de quando não há malha.
local function plain(model: Models.Model): Model
	local holder = Instance.new("Model")
	local size, low = model.size, model.clearance
	local mid = size.Y * 0.62
	box("pintura", Vector3.new(size.X, mid - low, size.Z), CFrame.new(0, (low + mid) / 2, 0), model.color, holder)
	box(
		"vidro",
		Vector3.new(size.X * 0.86, size.Y - mid, size.Z * 0.56),
		CFrame.new(0, (size.Y + mid) / 2, size.Z * 0.12),
		Color3.fromRGB(40, 48, 58),
		holder
	)
	for index, at in model.wheels do
		local wheel = Instance.new("Model")
		wheel.Name = WHEELS[index]
		local tyre =
			box("roda_pneu", Vector3.new(0.9, at.Y * 2, at.Y * 2), CFrame.new(at), Color3.fromRGB(24, 24, 26), wheel)
		tyre.Shape = Enum.PartType.Cylinder
		wheel.Parent = holder
	end
	holder.WorldPivot = CFrame.identity
	return holder
end

function Body.new(chassis: BasePart, model: Models.Model, parent: Instance): Body
	local asset = Rules.asset(model)
	local holder = if asset then asset:Clone() else plain(model)
	local zero = holder.WorldPivot
	holder.Name = `Visual{model.asset}`

	local self: Body = setmetatable({
		chassis = chassis,
		model = model,
		holder = holder,
		parts = {},
		frames = {},
		wheels = {},
		paints = {},
		beams = {},
		flashes = {},
		spin = 0,
		shown = "",
		last = CFrame.identity,
	}, Body)

	for index, name in WHEELS do
		local group = holder:FindFirstChild(name)
		local center = model.wheels[index]
		local wheel: Wheel = { parts = {}, frames = {}, center = center, drop = 0 }
		for _, part in if group then group:GetDescendants() else {} do
			if part:IsA("BasePart") then
				ready(part)
				table.insert(wheel.parts, part)
				table.insert(wheel.frames, CFrame.new(-center) * zero:ToObjectSpace(part.CFrame))
			end
		end
		self.wheels[index] = wheel
	end
	local main: BasePart? = nil
	for _, part in holder:GetDescendants() do
		if part:IsA("BasePart") and not string.find((part.Parent :: Instance).Name, "^Roda") then
			ready(part)
			table.insert(self.parts, part)
			table.insert(self.frames, zero:ToObjectSpace(part.CFrame))
			if self.paints[part.Name] == nil then
				self.paints[part.Name] = { part = part, color = part.Color, material = part.Material }
			end
			if part.Name == "pintura" then
				main = part
			end
		end
	end

	-- As luzes, presas na lataria.
	if main then
		local from = zero:ToObjectSpace(main.CFrame):Inverse()
		for _, at in model.headlights do
			local spot = Instance.new("Attachment")
			spot.CFrame = from * CFrame.new(at) * CFrame.Angles(math.rad(-6), 0, 0)
			spot.Parent = main
			local beam = Instance.new("SpotLight")
			beam.Face = Enum.NormalId.Front
			beam.Angle, beam.Range, beam.Brightness = 62, 60, 3
			beam.Color = Color3.fromRGB(255, 244, 220)
			beam.Enabled = false
			beam.Parent = spot
			table.insert(self.beams, beam)
		end
		if model.siren then
			for index, color in { Color3.fromRGB(255, 40, 46), Color3.fromRGB(50, 100, 255) } do
				local spot = Instance.new("Attachment")
				spot.CFrame = from * CFrame.new(if index == 1 then -2 else 2, model.size.Y + 0.8, 0)
				spot.Parent = main
				local flash = Instance.new("PointLight")
				flash.Color, flash.Range, flash.Brightness, flash.Enabled = color, 26, 1.1, false
				flash.Parent = spot
				table.insert(self.flashes, flash)
			end
		end
	end
	holder.Parent = parent
	return self
end

function Body.paint(self: Body, name: string, on: boolean, dark: number)
	local paint = self.paints[name]
	if paint then
		paint.part.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		paint.part.Color = if on then paint.color else paint.color:Lerp(Color3.new(), dark)
	end
end

-- Farol, freio, pisca-alerta e luzes da viatura. Só mexe quando algo muda.
function Body.lights(self: Body, now: number, braking: boolean)
	local chassis = self.chassis
	local lights = chassis:GetAttribute(Rules.LIGHTS) == true
	local blink = chassis:GetAttribute(Rules.HAZARD) == true and math.floor(now / HAZARD) % 2 == 0
	local red, blue = false, false
	if chassis:GetAttribute(Rules.BEACON) == true then
		local _, _, _, left, right = Siren.step(chassis:GetAttribute(Rules.PATTERN), now)
		red, blue = left, right
	end
	local state = `{lights}{braking}{blink}{red}{blue}`
	if state == self.shown then
		return
	end
	self.shown = state
	for _, beam in self.beams do
		beam.Enabled = lights
	end
	self:paint("luz", lights, 0.25)
	self:paint("lanterna", braking or lights, 0.1)
	if lights and not braking and self.paints.lanterna then
		self.paints.lanterna.part.Color = self.paints.lanterna.color:Lerp(Color3.new(), 0.45)
	end
	self:paint("pisca", blink, 0.25)
	self:paint("sireneV", red, 0.45)
	self:paint("sireneA", blue, 0.45)
	for index, flash in self.flashes do
		flash.Enabled = if index == 1 then red else blue
	end
end

-- Um quadro. Junta em parts e frames o que mudou de lugar.
function Body.move(self: Body, dt: number, parts: { BasePart }, frames: { CFrame }, params: RaycastParams)
	local chassis, model = self.chassis, self.model
	local base = Rules.base(chassis, model)
	if chassis.Anchored and base == self.last then
		return
	end
	self.last = base
	for index, part in self.parts do
		table.insert(parts, part)
		table.insert(frames, base * self.frames[index])
	end
	local speed = if chassis.Anchored then 0 else chassis.AssemblyLinearVelocity:Dot(base.LookVector)
	local radius = model.wheels[1].Y
	self.spin = (self.spin + speed / radius * dt) % (2 * math.pi)
	local angle = chassis:GetAttribute(Rules.ANGLE)
	local turn = CFrame.Angles(0, if type(angle) == "number" then -angle else 0, 0)
	local spin = CFrame.Angles(-self.spin, 0, 0)
	local up = base.UpVector
	for _, wheel in self.wheels do
		local from = base * (wheel.center + Vector3.new(0, Physics.REACH, 0))
		local full = Physics.REACH + wheel.center.Y
		local hit = workspace:Raycast(from, -up * (full + DROP), params)
		local drop = math.clamp(if hit then full - hit.Distance else -DROP, -DROP, Physics.REACH * 0.5)
		wheel.drop += (drop - wheel.drop) * (1 - math.exp(-FOLLOW * dt))
		local frame = base
			* CFrame.new(wheel.center + Vector3.new(0, wheel.drop, 0))
			* (if wheel.center.Z < 0 then turn else CFrame.identity)
			* spin
		for index, part in wheel.parts do
			table.insert(parts, part)
			table.insert(frames, frame * wheel.frames[index])
		end
	end
end

function Body.destroy(self: Body)
	self.holder:Destroy()
end

return Body
