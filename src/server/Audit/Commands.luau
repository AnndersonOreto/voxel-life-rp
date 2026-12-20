--!strict
-- /logs [jogador|módulo] [período]: consulta o histórico (coordenador+).
--   /logs               hoje, tudo
--   /logs Chumiga 3d    o que Chumiga fez ou sofreu nos últimos 3 dias
--   /logs staff         só comandos da staff
--   /logs Economy 2d    só eventos do módulo Economy

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArgTypes = require(ReplicatedStorage.Shared.Core.Commands.ArgTypes)

local AuditCommands = {}

AuditCommands.SHOWN = 15

AuditCommands.NODES = {
	["logs.view"] = { description = "core.node.logsView", default = "coordenador" },
}

AuditCommands.COMMANDS = {
	logs = {
		description = "core.cmd.logs",
		icon = "📜",
		permission = "logs.view",
		aliases = { "historico" },
		args = {
			{ name = "filter", type = "string", label = "core.cmd.type.logFilter", optional = true },
			{ name = "period", type = "duration", optional = true },
		},
	},
}

-- Uma linha do histórico para o chat.
function AuditCommands.format(entry: any): string
	local parts = { os.date("!%d/%m %H:%M", entry.time) :: string }
	table.insert(parts, if entry.module == "staff" then `/{entry.action}` else `{entry.module}: {entry.action}`)
	local who = entry.byName or (entry.by and tostring(entry.by)) or "-"
	if entry.target then
		who ..= ` → {entry.targetName or tostring(entry.target)}`
	end
	table.insert(parts, who)
	if entry.amount then
		table.insert(parts, `${entry.amount}`)
	end
	if entry.detail then
		table.insert(parts, string.sub(entry.detail, 1, 80))
	end
	if entry.reason then
		table.insert(parts, `"{string.sub(entry.reason, 1, 60)}"`)
	end
	if entry.city then
		table.insert(parts, entry.city)
	end
	if entry.result and entry.result ~= "ok" then
		table.insert(parts, `[{entry.result}]`)
	end
	return table.concat(parts, " · ")
end

export type Deps = {
	registry: any, -- para saber os nomes dos módulos (registry.status)
	now: (() -> number)?,
}

function AuditCommands.install(service: any, permissions: any, audit: any, deps: Deps)
	permissions.forModule("Historico", AuditCommands.NODES)
	service.register("Historico", AuditCommands.COMMANDS, permissions.admin.declared())
	local now = deps.now or os.time

	service.on("Historico", "logs", function(call)
		local filterText: string? = call.args.filter
		local period: number? = call.args.period
		-- "/logs 3d": o primeiro argumento já é o período.
		if filterText and period == nil then
			local asPeriod = ArgTypes.duration(filterText)
			if asPeriod then
				period, filterText = asPeriod, nil
			end
		end
		local maxDays = audit.settings.maxQueryDays
		local seconds = period or 86400
		local days = math.max(1, math.ceil(seconds / 86400))
		if days > maxDays then
			call.fail("core.cmd.logs.tooLong", { days = maxDays })
			return
		end

		local filter: any = { days = days, since = now() - seconds, limit = AuditCommands.SHOWN }
		local label = call.text("core.cmd.logs.everything")
		if filterText then
			local lower = string.lower(filterText)
			local moduleName: string? = if lower == "staff" then "staff" else nil
			for name in (deps.registry and deps.registry.status) or {} do
				if string.lower(name) == lower then
					moduleName = name
				end
			end
			if moduleName then
				filter.module = moduleName
				label = moduleName
			else
				local target, problem, args = service.resolveAsync(filterText)
				if target == nil then
					call.fail(problem, args)
					return
				end
				filter.player = target.userId
				label = target.name
			end
		end

		local entries, partial = audit.queryAsync(filter)
		if #entries == 0 then
			call.reply("core.cmd.logs.none", { what = label, period = ArgTypes.formatDuration(seconds) })
			return
		end
		call.reply("core.cmd.logs.header", {
			what = label,
			period = ArgTypes.formatDuration(seconds),
			count = #entries,
		})
		local lines = {}
		for _, entry in entries do
			table.insert(lines, AuditCommands.format(entry))
		end
		call.raw(table.concat(lines, "\n"))
		if partial then
			call.reply("core.cmd.logs.partial")
		end
	end)
end

return AuditCommands
