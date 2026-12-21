--!strict
-- Runtime do Time no servidor: a hora da cidade (salva), os eventos de amanhecer e
-- anoitecer para os outros módulos, o visual fixo da luz e o comando /time.
--
-- A hora não trafega pela rede a cada segundo: o servidor publica só o estado
-- (deslocamento e se está parada) em atributos do Lighting, e cada cliente calcula a
-- mesma hora com o relógio sincronizado do Roblox (workspace:GetServerTimeNow).

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Clock = require(ReplicatedStorage.Modules.Time.Clock)
local Look = require(ReplicatedStorage.Modules.Time.Look)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)
local Types = require(ReplicatedStorage.Shared.Core.Types)

local Time = {}

-- Eventos públicos. HourChanged(hora inteira 0–23), Dawn() e Dusk().
Time.HourChanged = Signal.new()
Time.Dawn = Signal.new()
Time.Dusk = Signal.new()

-- Atributos do Lighting que levam o estado aos clientes.
Time.ATTRIBUTES = { offset = "TimeOffset", frozen = "TimeFrozen", frozenHour = "TimeFrozenHour" }

local context: Types.Context
local state: Clock.State = { offset = 0, frozen = false, frozenHour = 12 }

-- Relógio em segundos (os testes trocam).
function Time.now(): number
	return workspace:GetServerTimeNow()
end

-- Onde o estado é publicado (os testes trocam por uma tabela).
Time.target = Lighting :: any

function Time.cycle(): Clock.Cycle
	local config = context.config
	return {
		dawn = config.dawn,
		dusk = config.dusk,
		dayMinutes = config.dayMinutes,
		nightMinutes = config.nightMinutes,
	}
end

-- Hora atual (0 a 24, com fração).
function Time.hour(): number
	return Clock.hour(state, Time.now(), Time.cycle())
end

function Time.isNight(): boolean
	return Clock.isNight(Time.hour(), Time.cycle())
end

-- "20:30"
function Time.format(hour: number?): string
	return Clock.format(hour or Time.hour())
end

function Time.isFrozen(): boolean
	return state.frozen
end

local function publish()
	local target = Time.target
	target:SetAttribute(Time.ATTRIBUTES.offset, state.offset)
	target:SetAttribute(Time.ATTRIBUTES.frozen, state.frozen)
	target:SetAttribute(Time.ATTRIBUTES.frozenHour, state.frozenHour)
end

-- Grava no estado salvo da cidade (se carregou) e avisa os clientes.
local function commit()
	local saved = context.data and context.data.city()
	if saved then
		saved.offset = state.offset
		saved.frozen = state.frozen
		saved.frozenHour = state.frozenHour
	end
	publish()
end

-- Muda a hora da cidade. Se o relógio está parado, continua parado na hora nova.
function Time.set(hour: number)
	hour = hour % 24
	if state.frozen then
		state.frozenHour = hour
	else
		state.offset = Clock.offsetFor(hour, Time.now(), Time.cycle())
	end
	commit()
end

-- Para o relógio na hora atual.
function Time.freeze()
	if state.frozen then
		return
	end
	state.frozenHour = Time.hour()
	state.frozen = true
	commit()
end

-- Solta o relógio, que continua da hora em que parou.
function Time.unfreeze()
	if not state.frozen then
		return
	end
	state.offset = Clock.offsetFor(state.frozenHour, Time.now(), Time.cycle())
	state.frozen = false
	commit()
end

-- Lê o estado salvo da cidade (chamado quando ela carrega).
function Time.load(saved: any)
	if saved == nil then
		return
	end
	state = {
		offset = tonumber(saved.offset) or 0,
		frozen = saved.frozen == true,
		frozenHour = tonumber(saved.frozenHour) or 12,
	}
	publish()
end

-- Confere a hora e dispara os eventos. Devolve a hora inteira vista agora.
local lastHour: number? = nil
local lastNight: boolean? = nil
function Time.tick()
	local hour = Time.hour()
	local whole = math.floor(hour) % 24
	local night = Clock.isNight(hour, Time.cycle())
	if lastHour ~= nil and whole ~= lastHour then
		Time.HourChanged:Fire(whole)
	end
	if lastNight ~= nil and night ~= lastNight then
		if night then
			Time.Dusk:Fire()
		else
			Time.Dawn:Fire()
		end
	end
	lastHour, lastNight = whole, night
	return whole
end

-- Aplica o visual fixo (névoa, nuvens, sombras). As cores de cada hora são do cliente.
-- Devolve as configurações do lugar que estão diferentes do esperado (Look.PLACE).
function Time.applyLook(lighting: any, terrain: any): { string }
	for key, value in Look.LIGHTING do
		lighting[key] = value
	end
	local wrong = {}
	for key, value in Look.PLACE do
		local ok, current = pcall(function()
			return lighting[key]
		end)
		if ok and current ~= value then
			table.insert(wrong, `{key} = {tostring(value)}`)
		end
	end
	local atmosphere = lighting:FindFirstChildOfClass("Atmosphere")
	if atmosphere == nil then
		atmosphere = Instance.new("Atmosphere")
		atmosphere.Parent = lighting
	end
	for key, value in Look.ATMOSPHERE do
		(atmosphere :: any)[key] = value
	end
	for _, className in Look.DISABLE do
		for _, effect in lighting:GetChildren() do
			if effect.ClassName == className .. "Effect" then
				(effect :: any).Enabled = false
			end
		end
	end
	if terrain then
		local clouds = terrain:FindFirstChildOfClass("Clouds")
		if clouds == nil then
			clouds = Instance.new("Clouds")
			clouds.Parent = terrain
		end
		for key, value in Look.CLOUDS do
			(clouds :: any)[key] = value
		end
	end
	table.sort(wrong)
	return wrong
end

local function nightKey(hour: number): string
	return if Clock.isNight(hour, Time.cycle()) then "time.night" else "time.day"
end

function Time.init(ctx: Types.Context)
	context = ctx
	state = { offset = 0, frozen = false, frozenHour = 12 }
	lastHour, lastNight = nil, nil
	publish()

	-- Mudar o ciclo no painel muda a velocidade, não a hora de agora.
	local cycle = Time.cycle()
	ctx.configChanged:Connect(function()
		local hour = Clock.hour(state, Time.now(), cycle)
		cycle = Time.cycle()
		if not state.frozen then
			state.offset = Clock.offsetFor(hour, Time.now(), cycle)
			commit()
		end
	end)

	local commands = ctx.commands
	if commands == nil then
		return
	end

	commands.on("time", function(call)
		local hour = Time.hour()
		call.reply("time.now", {
			time = Clock.format(hour),
			period = ctx.text(nightKey(hour), nil, call.player),
		})
		if state.frozen then
			call.reply("time.isFrozen")
		end
	end)

	commands.on("time set", function(call)
		local hour = Clock.parse(call.args.hour)
		if hour == nil then
			call.fail("time.err.hour", { value = call.args.hour })
			return
		end
		Time.set(hour)
		call.ok("time.set", { time = Clock.format(hour) })
	end)

	commands.on("time freeze", function(call)
		if state.frozen then
			call.fail("time.err.alreadyFrozen", { time = Clock.format(state.frozenHour) })
			return
		end
		Time.freeze()
		call.ok("time.frozen", { time = Clock.format(state.frozenHour) })
	end)

	commands.on("time unfreeze", function(call)
		if not state.frozen then
			call.fail("time.err.notFrozen")
			return
		end
		Time.unfreeze()
		call.ok("time.unfrozen", { time = Clock.format(Time.hour()) })
	end)
end

function Time.start(ctx: Types.Context)
	local ok, result = pcall(Time.applyLook, Lighting, workspace.Terrain)
	if not ok then
		ctx.log:warn("não deu para aplicar o visual: %s", tostring(result))
	elseif #result > 0 then
		ctx.log:warn("ajuste no Studio, em Lighting: %s", table.concat(result, ", "))
	end
	if ctx.data then
		ctx.data.onCityReady(function()
			Time.load(ctx.data.city())
			ctx.log:info("hora da cidade: %s%s", Time.format(), if state.frozen then " (parada)" else "")
		end)
	end
	while true do
		Time.tick()
		task.wait(0.5)
	end
end

return Time
