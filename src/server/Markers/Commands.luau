--!strict
-- /pontos: a staff vê e ajusta os pontos das mecânicas dentro do jogo (VOX-21).
--   /pontos                         pontos perto de você (/pontos near <raio> para outro raio)
--   /pontos list <módulo> [tipo]    pontos de um módulo
--   /pontos info <id>               campos: valor do Studio, ajuste do jogo e o que vale
--   /pontos set <id> <campo> <valor> ajusta (confere tipo e limites; vale em todos os servidores)
--   /pontos reset <id> [campo]      volta ao valor do Studio
--   /pontos tp <id>                 leva até o ponto
--   /pontos edit                    modo de edição: mover, criar e apagar pontos (VOX-127)
--   /pontos check                   o validador (pontos faltando, repetidos, campos errados)
--
-- Ajustar pede markers.edit.<módulo> (ex.: markers.edit.hello; markers.edit.* para todos).
-- A aba "Pontos" do painel de admin sai destes comandos.

local TextService = game:GetService("TextService")

local Rules = require(script.Parent.Rules)

local MarkerCommands = {}

MarkerCommands.MODULE = "Pontos"
MarkerCommands.SHOWN = 15
MarkerCommands.NEAR_DEFAULT = 60
MarkerCommands.NEAR_MAX = 2000

MarkerCommands.NODES = {
	["markers.view"] = { description = "core.node.markersView", default = "moderador" },
	["markers.tp"] = { description = "core.node.markersTp", default = "moderador" },
	["markers.clean"] = { description = "core.node.markersClean", default = "administrador" },
}

local ID = { name = "id", type = "string", label = "core.cmd.type.marker" }

MarkerCommands.COMMANDS = {
	markers = {
		description = "core.cmd.markers",
		icon = "📍",
		aliases = { "pontos" },
		permission = "markers.view",
		subcommands = {
			near = {
				description = "core.cmd.markers.near",
				icon = "📡",
				args = {
					{ name = "radius", type = "integer", label = "core.cmd.type.radius", min = 1, max = 2000 },
				},
			},
			list = {
				description = "core.cmd.markers.list",
				icon = "📋",
				args = {
					{ name = "module", type = "string", label = "core.cmd.type.module" },
					{ name = "kind", type = "string", label = "core.cmd.type.markerKind", optional = true },
				},
			},
			info = { description = "core.cmd.markers.info", icon = "🔍", args = { ID } },
			set = {
				description = "core.cmd.markers.set",
				icon = "✏️",
				args = {
					ID,
					{ name = "field", type = "string", label = "core.cmd.type.markerField" },
					{ name = "value", type = "text", label = "core.cmd.type.value" },
				},
				log = true,
			},
			reset = {
				description = "core.cmd.markers.reset",
				icon = "↩️",
				args = {
					ID,
					{ name = "field", type = "string", label = "core.cmd.type.markerField", optional = true },
				},
				log = true,
			},
			tp = { description = "core.cmd.markers.tp", icon = "🧭", permission = "markers.tp", args = { ID } },
			edit = { description = "core.cmd.markers.edit", icon = "🛠️" },
			check = { description = "core.cmd.markers.check", icon = "🩺" },
		},
	},
}

-- Nó de edição de um módulo: "Hello" -> "markers.edit.hello".
function MarkerCommands.editNode(module: string): string
	return `markers.edit.{string.lower(module)}`
end

-- Os nós markers.edit.<módulo> de quem declarou tipos de ponto (administrador+ por padrão).
function MarkerCommands.nodesFor(declared: { [string]: any }): { [string]: any }
	local nodes = table.clone(MarkerCommands.NODES)
	for module in declared do
		nodes[MarkerCommands.editNode(module)] = {
			description = "core.node.markersEdit",
			default = "administrador",
		}
	end
	return nodes
end

local function distance(a: Vector3, b: Vector3): number
	return math.floor((a - b).Magnitude + 0.5)
end

export type Deps = {
	guard: any?, -- anti-trapaça (allowTeleport antes do /pontos tp)
	rootOf: ((player: any) -> BasePart?)?, -- os testes trocam
	-- Filtro do Roblox para textos que aparecem para todos (os testes trocam). nil se falhou.
	filter: ((text: string, player: any) -> string?)?,
	edit: ((player: any) -> ())?, -- abre o modo de edição
}

-- Texto digitado que vai aparecer para outros jogadores: sempre pelo filtro do Roblox.
local function robloxFilter(text: string, player: any): string?
	local ok, result = pcall(function()
		local filtered = TextService:FilterStringAsync(text, player.UserId, Enum.TextFilterContext.PublicChat)
		return filtered:GetNonChatStringForBroadcastAsync()
	end)
	return if ok then result else nil
end

function MarkerCommands.install(service: any, permissions: any, markers: any, deps: Deps?): any
	local options = deps or {}
	local nodes = MarkerCommands.nodesFor(markers.declared)
	local perms = permissions.forModule(MarkerCommands.MODULE, nodes)
	service.register(MarkerCommands.MODULE, MarkerCommands.COMMANDS, permissions.admin.declared())
	local on = function(path: string, fn: (call: any) -> ())
		service.on(MarkerCommands.MODULE, path, fn)
	end

	local function rootOf(player: any): BasePart?
		if options.rootOf then
			return options.rootOf(player)
		end
		local character = player.Character
		return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	end

	local function line(marker: any, from: Vector3?): string
		local text = `{marker.id} · {marker.module}.{marker.kind}`
		if from then
			text ..= ` · {distance(marker.part.Position, from)}m`
		end
		if marker.fields.ativo == false then
			text ..= " · off"
		end
		return text
	end

	local function show(call: any, list: { any }, from: Vector3?)
		local lines = {}
		for index, marker in list do
			if index > MarkerCommands.SHOWN then
				table.insert(lines, call.text("core.markers.more", { count = #list - MarkerCommands.SHOWN }))
				break
			end
			table.insert(lines, line(marker, from))
		end
		call.raw(table.concat(lines, "\n"))
	end

	local function findOr(call: any, id: string): any?
		local marker = markers.find(id)
		if marker == nil then
			call.fail("core.markers.err.unknown", { id = id })
		end
		return marker
	end

	-- Pode ajustar os pontos deste módulo?
	local function canEdit(call: any, module: string): boolean
		if perms.has(call.player, MarkerCommands.editNode(module)) then
			return true
		end
		call.fail("core.markers.err.noEdit", { module = module })
		return false
	end

	local function near(call: any)
		local root = rootOf(call.player)
		if root == nil then
			call.fail("core.markers.err.noCharacter")
			return
		end
		local radius = call.args.radius or MarkerCommands.NEAR_DEFAULT
		local list = markers.near(root.Position, radius)
		if #list == 0 then
			call.reply("core.markers.near.none", { radius = radius })
			return
		end
		call.reply("core.markers.near.header", { radius = radius, count = #list })
		show(call, list, root.Position)
	end
	on("markers", near)
	on("markers near", near)

	on("markers list", function(call)
		local wanted = string.lower(call.args.module)
		local module: string? = nil
		for name in markers.declared do
			if string.lower(name) == wanted then
				module = name
			end
		end
		if module == nil then
			call.fail("core.markers.err.module", { module = call.args.module })
			return
		end
		local list = markers.list(module, call.args.kind)
		if #list == 0 then
			call.reply("core.markers.list.none", { module = module })
			return
		end
		call.reply("core.markers.list.header", { module = module, count = #list })
		local root = rootOf(call.player)
		show(call, list, root and root.Position)
	end)

	on("markers info", function(call)
		local marker = findOr(call, call.args.id)
		if marker == nil then
			return
		end
		local spec = markers.specOf(marker)
		local adjusted = markers.overrides[marker.id] or {}
		local attributes = marker.part:GetAttributes()
		local position = marker.part.Position
		call.reply("core.markers.info.header", {
			id = marker.id,
			kind = `{marker.module}.{marker.kind}`,
			position = `{math.floor(position.X)}, {math.floor(position.Y)}, {math.floor(position.Z)}`,
		})
		local names = {}
		for name in (spec and spec.fields) or {} do
			table.insert(names, name)
		end
		table.sort(names)
		if #names == 0 then
			call.reply("core.markers.info.noFields")
			return
		end
		local lines = {}
		for _, name in names do
			local text = `{name} = {Rules.show(marker.fields[name])}`
			if adjusted[name] ~= nil then
				local studio = attributes[name]
				local base = if studio ~= nil then studio else spec.fields[name].default
				text ..= " " .. call.text("core.markers.info.adjusted", { studio = Rules.show(base) })
			end
			table.insert(lines, text)
		end
		call.raw(table.concat(lines, "\n"))
	end)

	on("markers set", function(call)
		local marker = findOr(call, call.args.id)
		if marker == nil or not canEdit(call, marker.module) then
			return
		end
		local spec = markers.specOf(marker)
		local fieldSpec = spec and spec.fields and spec.fields[call.args.field]
		if fieldSpec == nil then
			call.fail("core.markers.err.field", { field = call.args.field, id = marker.id })
			return
		end
		local value, problem = Rules.parse(fieldSpec, call.args.value)
		if problem then
			call.fail(problem, {
				field = call.args.field,
				min = fieldSpec.min or "-",
				max = fieldSpec.max or "-",
				options = table.concat(fieldSpec.options or {}, ", "),
			})
			return
		end
		if fieldSpec.type == "string" then
			local filtered = (options.filter or robloxFilter)(value, call.player)
			if filtered == nil then
				call.fail("core.markers.err.filter")
				return
			end
			value = filtered
		end
		local ok, why = markers.setAsync(marker.id, call.args.field, value)
		if not ok then
			call.fail(why or "core.markers.err.store")
			return
		end
		call.ok("core.markers.set.done", { id = marker.id, field = call.args.field, value = Rules.show(value) })
	end)

	on("markers reset", function(call)
		local id = call.args.id
		local marker = markers.find(id)
		-- Ponto que saiu do mapa: deixa limpar o ajuste esquecido (o validador aponta).
		local module = if marker then marker.module else nil
		if module and not canEdit(call, module) then
			return
		elseif module == nil and markers.overrides[id] == nil then
			call.fail("core.markers.err.unknown", { id = id })
			return
		elseif module == nil and not perms.has(call.player, "markers.clean") then
			call.fail("core.cmd.err.noPermission")
			return
		end
		local ok, why = markers.resetAsync(id, call.args.field)
		if not ok then
			call.fail(why or "core.markers.err.store", { id = id, field = call.args.field or "-" })
			return
		end
		if call.args.field then
			call.ok("core.markers.reset.field", { id = id, field = call.args.field })
		else
			call.ok("core.markers.reset.all", { id = id })
		end
	end)

	on("markers tp", function(call)
		local marker = findOr(call, call.args.id)
		if marker == nil then
			return
		end
		local character = call.player.Character
		if character == nil or rootOf(call.player) == nil then
			call.fail("core.markers.err.noCharacter")
			return
		end
		if options.guard then
			options.guard.allowTeleport(call.player)
		end
		character:PivotTo(CFrame.new(marker.part.Position + Vector3.new(0, 4, 0)))
		call.ok("core.markers.tp.done", { id = marker.id })
	end)

	on("markers edit", function(call)
		for module in markers.declared do
			if perms.has(call.player, MarkerCommands.editNode(module)) then
				if options.edit then
					options.edit(call.player)
				end
				call.ok("core.markers.edit.opened")
				return
			end
		end
		call.fail("core.cmd.err.noPermission")
	end)

	on("markers check", function(call)
		local problems = markers.problems()
		if #problems == 0 then
			call.ok("core.markers.check.ok", { count = #markers.list() })
			return
		end
		call.fail("core.markers.check.problems", { count = #problems })
		local lines = {}
		for index, problem in problems do
			if index > MarkerCommands.SHOWN then
				table.insert(lines, call.text("core.markers.more", { count = #problems - MarkerCommands.SHOWN }))
				break
			end
			table.insert(lines, problem)
		end
		call.raw(table.concat(lines, "\n"), "error")
	end)
	return perms
end

return MarkerCommands
