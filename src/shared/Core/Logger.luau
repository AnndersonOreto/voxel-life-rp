--!strict
-- Logger com níveis e prefixo. Uso: local log = Logger.new("Hello"); log:info("Olá %s", nome)
-- No Studio mostra tudo a partir de "debug"; nos servidores reais, a partir de "info".

local RunService = game:GetService("RunService")

local Types = require(script.Parent.Types)

type Logger = Types.Logger
type LogLevel = Types.LogLevel

local ROOT_PREFIX = "[VLRP]"

local LEVEL_ORDER: { [LogLevel]: number } = {
	debug = 1,
	info = 2,
	warn = 3,
	error = 4,
}

local minLevel: number = if RunService:IsStudio() then LEVEL_ORDER.debug else LEVEL_ORDER.info

local function format(message: string, ...: any): string
	if select("#", ...) == 0 then
		return message
	end
	local ok, result = pcall(string.format, message, ...)
	if ok then
		return result
	end
	-- Formato errado não pode derrubar quem chamou: mostra a mensagem e os valores crus.
	local parts = { message }
	for i = 1, select("#", ...) do
		table.insert(parts, tostring((select(i, ...))))
	end
	return table.concat(parts, " ")
end

local function emit(self: Logger, level: LogLevel, message: string, ...: any)
	if LEVEL_ORDER[level] < minLevel then
		return
	end
	local line = `{self.prefix} {format(message, ...)}`
	if level == "error" then
		warn(`{line} [ERRO]`)
	elseif level == "warn" then
		warn(line)
	else
		print(line)
	end
end

local Logger = {}

function Logger.new(name: string?): Logger
	local prefix = if name then `{ROOT_PREFIX}[{name}]` else ROOT_PREFIX
	local self = {} :: Logger
	self.prefix = prefix
	function self.debug(this: Logger, message: string, ...: any)
		emit(this, "debug", message, ...)
	end
	function self.info(this: Logger, message: string, ...: any)
		emit(this, "info", message, ...)
	end
	function self.warn(this: Logger, message: string, ...: any)
		emit(this, "warn", message, ...)
	end
	function self.error(this: Logger, message: string, ...: any)
		emit(this, "error", message, ...)
	end
	function self.child(this: Logger, child: string): Logger
		local sub = Logger.new()
		sub.prefix = `{this.prefix}[{child}]`
		return sub
	end
	return self
end

local OFF = 99

-- Muda o nível mínimo de todos os loggers (ex.: "warn" para silenciar o resto, "off" para tudo).
function Logger.setLevel(level: LogLevel | "off")
	minLevel = if level == "off" then OFF else LEVEL_ORDER[level]
end

function Logger.getLevel(): LogLevel | "off"
	if minLevel == OFF then
		return "off"
	end
	for name, order in LEVEL_ORDER do
		if order == minLevel then
			return name
		end
	end
	return "info"
end

return Logger
