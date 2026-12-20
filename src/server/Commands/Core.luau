--!strict
-- Comandos do núcleo: /help, /module, /config, /reload, /lang, /data, /perms, /perm e /ac.
-- Usam as ferramentas da staff que cada parte do núcleo já expõe (registry.*).

local HttpService = game:GetService("HttpService")

local ArgTypes = require(game:GetService("ReplicatedStorage").Shared.Core.Commands.ArgTypes)

local Core = {}

Core.NODES = {
	["module.list"] = { description = "core.node.moduleList", default = "administrador" },
	["module.toggle"] = { description = "core.node.moduleToggle" },
	["config.view"] = { description = "core.node.configView", default = "administrador" },
	["config.edit"] = { description = "core.node.configEdit" },
	["lang.missing"] = { description = "core.node.langMissing", default = "administrador" },
	["lang.set"] = { description = "core.node.langSet", default = "moderador" },
	["data.inspect"] = { description = "core.node.dataInspect", default = "coordenador" },
	["data.snapshot"] = { description = "core.node.dataSnapshot", default = "administrador" },
	["data.rollback"] = { description = "core.node.dataRollback", default = "administrador" },
	["data.wipe"] = { description = "core.node.dataWipe" },
}

local PLAYER = { name = "target", type = "player" }
local SCOPE = { name = "scope", type = "choice", options = { "global", "player" } }

Core.COMMANDS = {
	help = {
		description = "core.cmd.help",
		icon = "📖",
		public = true,
		aliases = { "ajuda" },
		args = { { name = "topic", type = "string", label = "core.cmd.type.topic", optional = true } },
	},
	module = {
		description = "core.cmd.module",
		icon = "🧩",
		aliases = { "modulo" },
		permission = "module.list",
		subcommands = {
			list = { description = "core.cmd.module.list", icon = "📋" },
			enable = {
				description = "core.cmd.module.enable",
				icon = "✅",
				permission = "module.toggle",
				args = { { name = "module", type = "string", label = "core.cmd.type.module" } },
				log = true,
			},
			disable = {
				description = "core.cmd.module.disable",
				icon = "⛔",
				permission = "module.toggle",
				args = { { name = "module", type = "string", label = "core.cmd.type.module" } },
				log = true,
			},
			reset = {
				description = "core.cmd.module.reset",
				icon = "🔄",
				permission = "module.toggle",
				args = { { name = "module", type = "string", label = "core.cmd.type.module" } },
				log = true,
			},
		},
	},
	config = {
		description = "core.cmd.config",
		icon = "⚙️",
		permission = "config.view",
		subcommands = {
			get = {
				description = "core.cmd.config.get",
				icon = "🔍",
				args = { { name = "target", type = "string", label = "core.cmd.type.configKey" } },
			},
			set = {
				description = "core.cmd.config.set",
				icon = "✏️",
				permission = "config.edit",
				args = {
					{ name = "target", type = "string", label = "core.cmd.type.configKey" },
					{ name = "value", type = "text", label = "core.cmd.type.value" },
				},
				log = true,
			},
			clear = {
				description = "core.cmd.config.clear",
				icon = "🧹",
				permission = "config.edit",
				args = { { name = "target", type = "string", label = "core.cmd.type.configKey" } },
				log = true,
			},
		},
	},
	reload = {
		description = "core.cmd.reload",
		icon = "♻️",
		permission = "config.edit",
		subcommands = {
			config = { description = "core.cmd.reload.config", log = true },
		},
	},
	lang = {
		description = "core.cmd.lang",
		icon = "🌐",
		permission = "lang.missing",
		subcommands = {
			missing = { description = "core.cmd.lang.missing", icon = "❓" },
			set = {
				description = "core.cmd.lang.set",
				icon = "✏️",
				permission = "lang.set",
				args = { PLAYER, { name = "language", type = "choice", options = { "pt-br", "en" } } },
				log = true,
			},
		},
	},
	data = {
		description = "core.cmd.data",
		icon = "💾",
		aliases = { "dados" },
		permission = "data.inspect",
		subcommands = {
			inspect = {
				description = "core.cmd.data.inspect",
				icon = "🔍",
				args = { PLAYER, { name = "module", type = "string", label = "core.cmd.type.module", optional = true } },
				city = true,
			},
			versions = {
				description = "core.cmd.data.versions",
				icon = "🕘",
				args = { PLAYER, SCOPE },
				city = true,
			},
			snapshot = {
				description = "core.cmd.data.snapshot",
				icon = "📸",
				permission = "data.snapshot",
				args = { PLAYER },
				log = true,
			},
			rollback = {
				description = "core.cmd.data.rollback",
				icon = "⏪",
				permission = "data.rollback",
				args = { PLAYER, SCOPE, { name = "version", type = "string", label = "core.cmd.type.version" } },
				city = true,
				log = true,
			},
			wipe = {
				description = "core.cmd.data.wipe",
				icon = "🗑️",
				permission = "data.wipe",
				args = { PLAYER, SCOPE, { name = "confirm", type = "choice", options = { "confirm" } } },
				city = true,
				log = true,
			},
		},
	},
	perms = {
		description = "core.cmd.perms",
		icon = "🔑",
		permission = "perm.self",
	},
	perm = {
		description = "core.cmd.perm",
		icon = "🛡️",
		permission = "perm.user.edit",
		subcommands = {
			user = {
				description = "core.cmd.perm.user",
				icon = "👤",
				args = { PLAYER },
				subcommands = {
					info = { description = "core.cmd.perm.user.info", icon = "ℹ️", permission = "perm.user.info" },
					group = {
						description = "core.cmd.perm.user.group",
						subcommands = {
							add = {
								description = "core.cmd.perm.user.group.add",
								icon = "➕",
								args = {
									{ name = "group", type = "string", label = "core.cmd.type.group" },
									{ name = "duration", type = "duration", optional = true },
								},
								log = true,
							},
							remove = {
								description = "core.cmd.perm.user.group.remove",
								icon = "➖",
								args = { { name = "group", type = "string", label = "core.cmd.type.group" } },
								log = true,
							},
						},
					},
					set = {
						description = "core.cmd.perm.user.set",
						icon = "✅",
						args = {
							{ name = "node", type = "string", label = "core.cmd.type.node" },
							{ name = "value", type = "boolean", optional = true },
							{ name = "duration", type = "duration", optional = true },
						},
						log = true,
					},
					unset = {
						description = "core.cmd.perm.user.unset",
						icon = "❌",
						args = { { name = "node", type = "string", label = "core.cmd.type.node" } },
						log = true,
					},
				},
			},
			group = {
				description = "core.cmd.perm.group",
				icon = "👥",
				permission = "perm.group.edit",
				subcommands = {
					list = { description = "core.cmd.perm.group.list", icon = "📋", permission = "perm.user.info" },
					info = {
						description = "core.cmd.perm.group.info",
						icon = "ℹ️",
						permission = "perm.user.info",
						args = { { name = "group", type = "string", label = "core.cmd.type.group" } },
					},
					create = {
						description = "core.cmd.perm.group.create",
						icon = "➕",
						args = {
							{ name = "group", type = "string", label = "core.cmd.type.group" },
							{ name = "parent", type = "string", label = "core.cmd.type.group", optional = true },
						},
						log = true,
					},
					delete = {
						description = "core.cmd.perm.group.delete",
						icon = "🗑️",
						args = { { name = "group", type = "string", label = "core.cmd.type.group" } },
						log = true,
					},
					set = {
						description = "core.cmd.perm.group.set",
						icon = "✅",
						args = {
							{ name = "group", type = "string", label = "core.cmd.type.group" },
							{ name = "node", type = "string", label = "core.cmd.type.node" },
							{ name = "value", type = "boolean", optional = true },
						},
						log = true,
					},
					unset = {
						description = "core.cmd.perm.group.unset",
						icon = "❌",
						args = {
							{ name = "group", type = "string", label = "core.cmd.type.group" },
							{ name = "node", type = "string", label = "core.cmd.type.node" },
						},
						log = true,
					},
				},
			},
			check = {
				description = "core.cmd.perm.check",
				icon = "🔎",
				permission = "perm.check",
				args = { PLAYER, { name = "node", type = "string", label = "core.cmd.type.node" } },
			},
		},
	},
	ac = {
		description = "core.cmd.ac",
		icon = "🚨",
		permission = "ac.flags",
		subcommands = {
			flags = {
				description = "core.cmd.ac.flags",
				icon = "🚩",
				args = { { name = "target", type = "player", optional = true } },
			},
			clear = {
				description = "core.cmd.ac.clear",
				icon = "🧹",
				permission = "ac.clear",
				args = { PLAYER },
				log = true,
			},
		},
	},
}

export type Deps = {
	registry: any,
	-- Liga/desliga módulos nos próximos servidores (src/server/ModuleOverrides).
	overrides: any?,
	-- Temporada atual (para /data com -c).
	season: number?,
}

local function encode(value: any): string
	local ok, text = pcall(HttpService.JSONEncode, HttpService, value)
	return if ok then text else tostring(value)
end

local function cut(text: string, size: number): string
	return if #text > size then string.sub(text, 1, size) .. "…" else text
end

local function sortedKeys(map: { [any]: any }): { string }
	local list = {}
	for key in map do
		table.insert(list, tostring(key))
	end
	table.sort(list)
	return list
end

-- Registra os comandos do núcleo no motor e liga o código de cada um.
function Core.install(service: any, permissions: any, deps: Deps)
	permissions.forModule("Commands", Core.NODES)
	service.register("Core", Core.COMMANDS, permissions.admin.declared())
	local registry = deps.registry
	local on = function(path: string, fn: (call: any) -> ())
		service.on("Core", path, fn)
	end

	on("help", function(call)
		local lines = service.help(call.player, call.args.topic)
		if #lines == 0 then
			call.fail("core.cmd.help.none", { value = call.args.topic or "" })
			return
		end
		call.reply(
			if call.args.topic then "core.cmd.help.topic" else "core.cmd.help.header",
			{ value = call.args.topic or "" }
		)
		call.raw(table.concat(lines, "\n"))
	end)

	-- /module
	on("module list", function(call)
		local lines = {}
		local overrides = if deps.overrides then deps.overrides.current() else {}
		for _, name in sortedKeys(registry.status) do
			local override = overrides[name]
			local suffix = if override == nil then "" elseif override then " (+)" else " (-)"
			table.insert(lines, `{name}: {registry.status[name]}{suffix}`)
		end
		call.raw(table.concat(lines, "\n"))
	end)
	local function toggle(value: boolean?)
		return function(call)
			if deps.overrides == nil then
				call.fail("core.cmd.err.notReady")
				return
			end
			local ok, problem = deps.overrides.setAsync(call.args.module, value)
			if not ok then
				call.fail("core.cmd.module.failed", { problem = tostring(problem) })
				return
			end
			call.ok("core.cmd.module.saved", { module = call.args.module })
		end
	end
	on("module enable", toggle(true))
	on("module disable", toggle(false))
	on("module reset", toggle(nil))

	-- /config e /reload config
	local function splitTarget(target: string): (string, string?)
		local moduleName, key = string.match(target, "^([^%.]+)%.(.+)$")
		if moduleName then
			return moduleName, key
		end
		return target, nil
	end
	local function findModule(name: string): string?
		local lower = string.lower(name)
		for moduleName in registry.status do
			if string.lower(moduleName) == lower then
				return moduleName
			end
		end
		return nil
	end
	on("config get", function(call)
		local rawModule, key = splitTarget(call.args.target)
		local moduleName = findModule(rawModule)
		local values = moduleName and registry.config.get(moduleName)
		if values == nil then
			call.fail("core.cmd.config.noModule", { module = rawModule })
			return
		end
		local lines = {}
		for _, name in sortedKeys(values) do
			if key == nil or name == key then
				table.insert(lines, `{moduleName}.{name} = {encode(values[name])}`)
			end
		end
		if #lines == 0 then
			call.fail("core.cmd.config.noKey", { key = call.args.target })
			return
		end
		call.raw(table.concat(lines, "\n"))
	end)
	on("config set", function(call)
		local rawModule, key = splitTarget(call.args.target)
		local moduleName = findModule(rawModule)
		if moduleName == nil or key == nil then
			call.fail("core.cmd.config.noKey", { key = call.args.target })
			return
		end
		local ok, decoded = pcall(HttpService.JSONDecode, HttpService, call.args.value)
		local value = if ok then decoded else call.args.value
		local saved, problem = registry.config.set(moduleName, key, value)
		if not saved then
			call.fail("core.cmd.config.refused", { problem = tostring(problem) })
			return
		end
		call.ok("core.cmd.config.saved", { key = `{moduleName}.{key}`, value = encode(value) })
	end)
	on("config clear", function(call)
		local rawModule, key = splitTarget(call.args.target)
		local moduleName = findModule(rawModule)
		if moduleName == nil then
			call.fail("core.cmd.config.noModule", { module = rawModule })
			return
		end
		local ok, problem = registry.config.clear(moduleName, key)
		if not ok then
			call.fail("core.cmd.config.refused", { problem = tostring(problem) })
			return
		end
		call.ok("core.cmd.config.cleared", { key = call.args.target })
	end)
	on("reload config", function(call)
		local ok, problem = registry.config.reload()
		if not ok then
			call.fail("core.cmd.config.refused", { problem = tostring(problem) })
			return
		end
		call.ok("core.cmd.reload.done")
	end)

	-- /lang
	on("lang missing", function(call)
		local missing = if registry.lang then registry.lang.missing() else {}
		if #missing == 0 then
			call.ok("core.cmd.lang.none")
			return
		end
		call.reply("core.cmd.lang.count", { count = #missing })
		call.raw(cut(table.concat(missing, ", "), 800))
	end)
	on("lang set", function(call)
		local target = call.args.target
		if target.player == nil or registry.lang == nil then
			call.fail("core.cmd.err.offline", { name = target.name })
			return
		end
		local ok, problem = registry.lang.set(target.player, call.args.language)
		if not ok then
			call.fail("core.cmd.config.refused", { problem = tostring(problem) })
			return
		end
		call.ok("core.cmd.lang.saved", { name = target.name, language = call.args.language })
	end)

	-- /data
	local data = function()
		return registry.data
	end
	on("data inspect", function(call)
		local target = call.args.target
		local lines = {}
		for _, scope in { "global", "player" } do
			if scope == "player" and call.city == nil then
				continue
			end
			local info = data().inspectAsync(scope, target.userId, call.city, deps.season)
			if info == nil then
				table.insert(lines, call.text("core.cmd.data.empty", { scope = scope }))
				continue
			end
			local modules = (info.data and info.data.modules) or {}
			local where = call.text(if info.here then "core.cmd.data.here" else "core.cmd.data.away")
			if call.args.module then
				local section = modules[call.args.module]
				table.insert(lines, `[{scope}] {where} {call.args.module} = {cut(encode(section), 500)}`)
			else
				local names = {}
				for _, name in sortedKeys(modules) do
					table.insert(names, `{name} ({#encode(modules[name])} B)`)
				end
				table.insert(lines, `[{scope}] {where} {table.concat(names, ", ")}`)
			end
		end
		call.reply("core.cmd.data.header", { name = target.name, userId = target.userId })
		call.raw(table.concat(lines, "\n"))
	end)
	on("data versions", function(call)
		local target = call.args.target
		if call.args.scope == "player" and call.city == nil then
			call.fail("core.cmd.data.noCity")
			return
		end
		local list = data().versionsAsync(call.args.scope, target.userId, call.city, deps.season, 10)
		if #list == 0 then
			call.fail("core.cmd.data.empty", { scope = call.args.scope })
			return
		end
		local lines = {}
		for _, entry in list do
			table.insert(lines, `{entry.version}  {os.date("!%Y-%m-%d %H:%M UTC", entry.time or 0)}`)
		end
		call.raw(table.concat(lines, "\n"))
	end)
	on("data snapshot", function(call)
		local target = call.args.target
		if target.player == nil then
			call.fail("core.cmd.err.offline", { name = target.name })
			return
		end
		local versions = data().snapshotAsync(target.player)
		if versions == nil then
			call.fail("core.cmd.data.notLoaded", { name = target.name })
			return
		end
		local lines = {}
		for _, scope in sortedKeys(versions) do
			table.insert(lines, `[{scope}] {versions[scope]}`)
		end
		call.ok("core.cmd.data.snapshotDone", { name = target.name })
		call.raw(table.concat(lines, "\n"))
	end)
	on("data rollback", function(call)
		local target = call.args.target
		local ok, problem =
			data().rollbackAsync(call.args.scope, target.userId, call.args.version, call.city, deps.season)
		if not ok then
			call.fail("core.cmd.config.refused", { problem = tostring(problem) })
			return
		end
		call.ok("core.cmd.data.rolledBack", { name = target.name, version = call.args.version })
	end)
	on("data wipe", function(call)
		local target = call.args.target
		local ok, problem = data().wipeAsync(call.args.scope, target.userId, call.city, deps.season)
		if not ok then
			call.fail("core.cmd.config.refused", { problem = tostring(problem) })
			return
		end
		call.ok("core.cmd.data.wiped", { name = target.name, scope = call.args.scope })
	end)

	-- /perms e /perm
	local perm = function()
		return registry.perms
	end
	local function done(call: any, ok: boolean, problem: string?)
		if ok then
			call.ok("core.cmd.perm.saved")
		else
			call.fail("core.cmd.config.refused", { problem = tostring(problem) })
		end
	end
	on("perms", function(call)
		call.reply("core.cmd.perms.groups", { groups = table.concat(perm().groupsOf(call.player), ", ") })
	end)
	on("perm user info", function(call)
		local target = call.args.target
		local info = perm().infoAsync(target.userId)
		if info == nil then
			call.fail("core.cmd.data.notLoaded", { name = target.name })
			return
		end
		local now = os.time()
		local groups = {}
		for _, name in sortedKeys(info.groups) do
			local expires = info.groups[name]
			table.insert(groups, if expires == 0 then name else `{name} ({ArgTypes.formatDuration(expires - now)})`)
		end
		local nodes = {}
		for _, name in sortedKeys(info.nodes) do
			local entry = info.nodes[name]
			table.insert(nodes, `{name}={tostring(entry.value)}`)
		end
		call.reply("core.cmd.perm.info", {
			name = target.name,
			groups = if #groups > 0 then table.concat(groups, ", ") else "-",
			nodes = if #nodes > 0 then table.concat(nodes, ", ") else "-",
		})
		if info.owner then
			call.reply("core.cmd.perm.owner")
		end
	end)
	on("perm user group add", function(call)
		done(call, perm().addGroupAsync(call.args.target.userId, string.lower(call.args.group), call.args.duration))
	end)
	on("perm user group remove", function(call)
		done(call, perm().removeGroupAsync(call.args.target.userId, string.lower(call.args.group)))
	end)
	on("perm user set", function(call)
		local value = if call.args.value == nil then true else call.args.value
		done(
			call,
			perm().setNodeAsync(call.args.target.userId, string.lower(call.args.node), value, call.args.duration)
		)
	end)
	on("perm user unset", function(call)
		done(call, perm().unsetNodeAsync(call.args.target.userId, string.lower(call.args.node)))
	end)
	on("perm group list", function(call)
		local lines = {}
		for _, group in perm().groupList() do
			local parents = if #group.parents > 0 then ` ← {table.concat(group.parents, ", ")}` else ""
			table.insert(lines, `{group.name} ({group.weight}){parents}`)
		end
		call.raw(table.concat(lines, "\n"))
	end)
	on("perm group info", function(call)
		local nodes = perm().groupNodes(string.lower(call.args.group))
		if nodes == nil then
			call.fail("core.cmd.perm.noGroup", { group = call.args.group })
			return
		end
		local list = {}
		for _, name in sortedKeys(nodes) do
			table.insert(list, `{name}={tostring(nodes[name])}`)
		end
		call.raw(if #list > 0 then table.concat(list, ", ") else "-")
	end)
	on("perm group create", function(call)
		local parent = if call.args.parent then string.lower(call.args.parent) else nil
		done(call, perm().groupCreateAsync(string.lower(call.args.group), parent))
	end)
	on("perm group delete", function(call)
		done(call, perm().groupDeleteAsync(string.lower(call.args.group)))
	end)
	on("perm group set", function(call)
		local value = if call.args.value == nil then true else call.args.value
		done(call, perm().groupSetAsync(string.lower(call.args.group), string.lower(call.args.node), value))
	end)
	on("perm group unset", function(call)
		done(call, perm().groupUnsetAsync(string.lower(call.args.group), string.lower(call.args.node)))
	end)
	on("perm check", function(call)
		local target = call.args.target
		if target.player == nil then
			call.fail("core.cmd.err.offline", { name = target.name })
			return
		end
		local verdict = perm().check(target.player, string.lower(call.args.node))
		call.reply("core.cmd.perm.checked", {
			name = target.name,
			node = call.args.node,
			value = tostring(verdict.value),
			source = verdict.source or "-",
		})
	end)

	-- /ac
	on("ac flags", function(call)
		local ac = registry.anticheat
		local target = call.args.target
		if target == nil then
			local online = ac.online()
			if #online == 0 then
				call.ok("core.cmd.ac.none")
				return
			end
			local lines = {}
			for _, entry in online do
				table.insert(lines, `{entry.player.Name}: {entry.total} ({entry.last.kind} — {entry.last.detail})`)
			end
			call.raw(table.concat(lines, "\n"))
			return
		end
		local flags = ac.flagsAsync(target.userId)
		if #flags == 0 then
			call.ok("core.cmd.ac.noneFor", { name = target.name })
			return
		end
		local lines = {}
		for index = #flags, math.max(1, #flags - 9), -1 do
			local entry = flags[index]
			table.insert(
				lines,
				`{os.date("!%m-%d %H:%M", entry.lastAt)} {entry.kind} x{entry.count} — {entry.detail}{if entry.module
					then " [" .. entry.module .. "]"
					else ""}`
			)
		end
		call.reply("core.cmd.ac.header", { name = target.name, count = #flags })
		call.raw(table.concat(lines, "\n"))
	end)
	on("ac clear", function(call)
		local ok, problem = registry.anticheat.clearAsync(call.args.target.userId)
		if not ok then
			call.fail("core.cmd.config.refused", { problem = tostring(problem) })
			return
		end
		call.ok("core.cmd.ac.cleared", { name = call.args.target.name })
	end)
end

return Core
