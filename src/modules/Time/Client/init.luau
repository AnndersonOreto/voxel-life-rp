--!strict
-- Runtime do Time no cliente: calcula a hora (mesma conta do servidor, com o relógio
-- sincronizado), move o sol e a lua, aplica a luz de cada hora e acende as luzes à noite.
--
-- Luzes da noite: marque com a etiqueta "LuzNoturna" (CollectionService) um poste, uma
-- janela ou qualquer modelo. À noite, toda luz dentro dele (PointLight, SpotLight,
-- SurfaceLight) acende, e as peças com o atributo Lampada = true viram Neon (de dia
-- voltam ao material original). Funciona com streaming: o que aparece já vem certo.
-- O clarão que corre pelas luzes de aproximação da pista fica em Sequence.luau.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Clock = require(ReplicatedStorage.Modules.Time.Clock)
local Look = require(ReplicatedStorage.Modules.Time.Look)
local Sequence = require(script.Sequence)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Time = {}

Time.TAG = "LuzNoturna"
Time.Dawn = Signal.new()
Time.Dusk = Signal.new()

local context: Types.Context
local night: boolean? = nil

local function cycle(): Clock.Cycle
	local config = context.config
	return {
		dawn = config.dawn,
		dusk = config.dusk,
		dayMinutes = config.dayMinutes,
		nightMinutes = config.nightMinutes,
	}
end

local function state(): Clock.State
	return {
		offset = Lighting:GetAttribute("TimeOffset") or 0,
		frozen = Lighting:GetAttribute("TimeFrozen") == true,
		frozenHour = Lighting:GetAttribute("TimeFrozenHour") or 12,
	}
end

-- Hora atual (0 a 24), igual à do servidor.
function Time.hour(): number
	return Clock.hour(state(), workspace:GetServerTimeNow(), cycle())
end

function Time.isNight(): boolean
	return Clock.isNight(Time.hour(), cycle())
end

local function applyLamp(item: Instance, on: boolean)
	if item:IsA("Light") then
		item.Enabled = on
	elseif item:IsA("BasePart") and item:GetAttribute("Lampada") == true then
		if item:GetAttribute("MaterialDoDia") == nil then
			item:SetAttribute("MaterialDoDia", item.Material.Name)
		end
		local dayMaterial = (Enum.Material :: any)[item:GetAttribute("MaterialDoDia")] or Enum.Material.SmoothPlastic
		item.Material = if on then Enum.Material.Neon else dayMaterial
	end
end

local function setLamp(instance: Instance, on: boolean)
	applyLamp(instance, on)
	for _, item in instance:GetDescendants() do
		applyLamp(item, on)
	end
end

local function setAllLamps(on: boolean)
	for _, lamp in CollectionService:GetTagged(Time.TAG) do
		setLamp(lamp, on)
	end
end

local lastHour = -1
local atmosphere: Atmosphere? = nil

local function render()
	local hour = Time.hour()
	if math.abs(hour - lastHour) < 0.002 then
		return
	end
	lastHour = hour
	local sun = Clock.sunHour(hour, cycle())
	Lighting.ClockTime = sun
	local frame = Look.at(sun)
	Lighting.Brightness = frame.Brightness
	Lighting.Ambient = frame.Ambient
	Lighting.OutdoorAmbient = frame.OutdoorAmbient
	Lighting.ColorShift_Top = frame.ColorShift_Top
	Lighting.ExposureCompensation = frame.ExposureCompensation
	if atmosphere == nil or atmosphere.Parent ~= Lighting then
		atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
	end
	if atmosphere then
		atmosphere.Color = frame.AtmosphereColor
		atmosphere.Decay = frame.AtmosphereDecay
		atmosphere.Glare = frame.AtmosphereGlare
	end
	local isNight = Clock.isNight(hour, cycle())
	if isNight ~= night then
		local first = night == nil
		night = isNight
		setAllLamps(isNight)
		if not first then
			if isNight then
				Time.Dusk:Fire()
			else
				Time.Dawn:Fire()
			end
		end
	end
end

function Time.init(ctx: Types.Context)
	context = ctx
end

function Time.start(ctx: Types.Context)
	ctx.phone.clock(Time.hour)
	-- Com streaming, as partes de um poste podem chegar depois dele: acompanha cada um.
	local watching: { [Instance]: RBXScriptConnection } = {}
	local function watch(lamp: Instance)
		setLamp(lamp, night == true)
		if watching[lamp] == nil then
			watching[lamp] = lamp.DescendantAdded:Connect(function(item: Instance)
				applyLamp(item, night == true)
			end)
		end
	end
	for _, lamp in CollectionService:GetTagged(Time.TAG) do
		watch(lamp)
	end
	CollectionService:GetInstanceAddedSignal(Time.TAG):Connect(watch)
	CollectionService:GetInstanceRemovedSignal(Time.TAG):Connect(function(lamp: Instance)
		local connection = watching[lamp]
		if connection then
			connection:Disconnect()
			watching[lamp] = nil
		end
	end)
	Sequence.start()
	RunService.Heartbeat:Connect(function()
		render()
		Sequence.step(night == true, workspace:GetServerTimeNow())
	end)
	render()
end

return Time
