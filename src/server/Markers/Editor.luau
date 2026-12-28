--!strict
-- O modo de edição dos pontos (VOX-127), o servidor: diz o que cada um pode editar, confere e
-- salva o que ele moveu, criou ou apagou, desfaz a última mudança e escreve no histórico. A tela
-- fica em src/client/PointEditor.
--
-- O editor mexe no lugar que o jogador vê (o atendente, o círculo). Alguns módulos desenham isso
-- deslocado da peça do ponto (offset do ctx.interact.on); a conta entre os dois é feita aqui.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Interaction = require(ReplicatedStorage.Shared.Core.Interaction)
local Net = require(ReplicatedStorage.Shared.Core.Net)
local Places = require(ReplicatedStorage.Shared.Core.Places)

local MarkerCommands = require(script.Parent.Commands)
local Rules = require(script.Parent.Rules)

local Editor = {}

export type Options = {
	markers: any, -- src/server/Markers
	interact: any, -- src/server/Interaction (lookOf)
	perms: any, -- permissões de /pontos (has)
	audit: any,
	text: (player: any, key: string, args: { [string]: any }?) -> string,
	log: any,
	net: any?, -- os remotes (os testes trocam)
}

local ALIVE = { style = "botao", color = "trabalho" }

function Editor.new(options: Options)
	local markers, perms, audit = options.markers, options.perms, options.audit
	local net = options.net or Net.server(Places.NAME, Places.REMOTES, options.log)
	local editing: { [any]: boolean } = {}
	local self = {}

	local function canEdit(player: any, module: string): boolean
		return perms.has(player, MarkerCommands.editNode(module))
	end

	local function lookOf(module: string, kind: string, fields: any): any
		return options.interact.lookOf(module, kind, fields) or ALIVE
	end

	-- Do lugar que se vê para o da peça.
	local function partFrame(place: Places.Place, offset: { number }?): CFrame
		return Places.toCFrame(place) * Interaction.place(CFrame.identity, offset):Inverse()
	end

	function self.list(player: any): any
		local points, kinds = {}, {}
		for _, marker in markers.list() do
			if canEdit(player, marker.module) then
				local spec = markers.specOf(marker)
				local look = lookOf(marker.module, marker.kind, marker.fields)
				local place = markers.placeOf(marker)
				table.insert(points, {
					id = marker.id,
					module = marker.module,
					kind = marker.kind,
					name = spec and spec.description or marker.kind,
					color = look.color,
					offset = look.offset,
					at = Places.fromCFrame(Interaction.place(place.at, look.offset)),
					original = if place.made
						then nil
						else Places.fromCFrame(Interaction.place(place.original, look.offset)),
				})
			end
		end
		for module, types in markers.declared do
			if canEdit(player, module) then
				for kind, spec in types do
					local look = lookOf(module, kind, (Rules.resolve(spec.fields or {}, {}, nil)))
					table.insert(kinds, {
						module = module,
						kind = kind,
						name = spec.description,
						color = look.color,
						offset = look.offset,
					})
				end
			end
		end
		if #kinds == 0 then
			return nil
		end
		table.sort(kinds, function(a: any, b: any): boolean
			return if a.module == b.module then a.kind < b.kind else a.module < b.module
		end)
		-- A última mudança salva, se esta pessoa puder desfazer ela inteira.
		local last = markers.lastArrange()
		local names = {}
		for _, change in if last then last.changes else {} do
			if not canEdit(player, change.module) then
				last = nil
				break
			end
			table.insert(names, change.id)
		end
		return {
			points = points,
			kinds = kinds,
			last = if last then { n = last.n, time = last.time, byName = last.byName, ids = names } else nil,
		}
	end

	local function tellOthers(player: any)
		for other in editing do
			if other ~= player then
				net:fire("Changed", other)
			end
		end
	end

	local function record(player: any, entry: Places.Entry, action: string?)
		for _, change in entry.changes do
			local after: any = change.after
			local what = action
			if what == nil then
				if after == nil then
					what = if change.before and change.before.made then "ponto.apagar" else "ponto.original"
				elseif after.gone then
					what = "ponto.apagar"
				else
					what = if after.made and change.before == nil then "ponto.criar" else "ponto.mover"
				end
			end
			local at = after and after.at
			audit.record({
				module = "staff",
				action = what,
				by = player.UserId,
				byName = player.Name,
				detail = if at then `{change.id} para {at.x}, {at.y}, {at.z}` else change.id,
			})
		end
	end

	local function answer(player: any, key: string?, args: any?): any
		return {
			problem = if key then options.text(player, key, args) else nil,
			list = self.list(player),
		}
	end

	function self.save(player: any, changes: any): any
		if #changes == 0 or #changes > Places.MAX_CHANGES then
			return answer(player, "core.points.err.many", { max = Places.MAX_CHANGES })
		end
		local moves = {}
		for index = 1, #changes do
			local change = changes[index]
			if type(change) ~= "table" then
				return answer(player, "core.points.err.gone")
			end
			local at = if change.gone == true then nil else Places.clean(change.at)
			if at == nil and change.gone ~= true then
				return answer(player, "core.points.err.place")
			end
			local module, kind, fields = change.module, change.kind, nil
			if type(change.id) == "string" then
				local marker = markers.find(change.id)
				if marker == nil then
					return answer(player, "core.points.err.gone")
				end
				module, kind, fields = marker.module, marker.kind, marker.fields
			elseif type(module) ~= "string" or type(kind) ~= "string" or change.gone then
				return answer(player, "core.points.err.gone")
			end
			if not canEdit(player, module) then
				return answer(player, "core.markers.err.noEdit", { module = module })
			end
			table.insert(moves, {
				id = if type(change.id) == "string" then change.id else nil,
				module = module,
				kind = kind,
				gone = change.gone == true or nil,
				at = if at then partFrame(at, lookOf(module, kind, fields).offset) else nil,
			})
		end
		local entry, why, args = markers.arrangeAsync({ id = player.UserId, name = player.Name }, moves)
		if entry == nil then
			return answer(player, why or "core.markers.err.store", args)
		end
		record(player, entry)
		tellOthers(player)
		return answer(player)
	end

	function self.undo(player: any, n: number): any
		local last = markers.lastArrange()
		for _, change in if last and last.n == n then last.changes else {} do
			if not canEdit(player, change.module) then
				return answer(player, "core.markers.err.noEdit", { module = change.module })
			end
		end
		local entry, why = markers.undoArrangeAsync(n)
		if entry == nil then
			return answer(player, why or "core.markers.err.store")
		end
		record(player, entry, "ponto.desfazer")
		tellOthers(player)
		return answer(player)
	end

	function self.open(player: any)
		net:fire("Open", player)
	end

	function self.forget(player: any)
		editing[player] = nil
	end

	net:handle("List", function(player: any): any
		local list = self.list(player)
		editing[player] = if list then true else nil
		return list
	end)
	net:handle("Save", self.save)
	net:handle("Undo", self.undo)
	net:on("Leave", self.forget)
	if options.net == nil then
		Players.PlayerRemoving:Connect(self.forget)
	end

	return self
end

return Editor
