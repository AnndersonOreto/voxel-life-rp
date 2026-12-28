--!strict
-- Mover, girar, criar e apagar os pontos das mecânicas dentro do jogo (VOX-127), só para quem tem
-- markers.edit.<módulo>. Abre com /pontos edit, ou pela aba Pontos do painel.
--
-- Nada vai para o servidor antes do Salvar: as mudanças ficam em `edits` (por ponto) e cada passo
-- guarda uma cópia, para o Desfazer. O servidor confere tudo de novo (src/server/Markers/Editor).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local GizmoMath = require(ReplicatedStorage.Shared.Core.GizmoMath)
local Keys = require(ReplicatedStorage.Shared.Core.Keys)
local Localization = require(ReplicatedStorage.Shared.Core.Localization)
local Net = require(ReplicatedStorage.Shared.Core.Net)
local Places = require(ReplicatedStorage.Shared.Core.Places)
local Style = require(ReplicatedStorage.Shared.Style)

local Gizmo = require(script.Gizmo)
local View = require(script.View)

local PointEditor = {}

local NEAR = 140 -- studs: até onde as marcas aparecem
local MAX_MARKS = 40
local REFRESH = 0.4
local MOVE_STEP, TURN_STEP = 0.25, 5
local HEIGHT = 3 -- do chão até um ponto novo
local AIR = 6 -- acima disto, sem chão embaixo, o ponto está no ar
local LOOK_DOWN = 60
local PERSON = Vector3.new(1.6, 4, 1.6) -- o espaço de quem fica no ponto
local MOUSE_SLACK, TOUCH_SLACK = 13, 30
local KEYS = { "One", "Two", "Three", "Four", "Five", "Six", "Seven" }

type Place = Places.Place
type Base = {
	id: string,
	module: string,
	kind: string,
	name: string,
	color: string,
	at: Place,
	original: Place?,
}
-- Uma mudança ainda não salva. Nunca é alterada: cada passo cria outra.
type Edit = { at: Place, gone: boolean, problem: string?, made: Base? }
type Edits = { [string]: Edit }

export type Deps = { hud: any, pause: (on: boolean) -> (), restPanel: (on: boolean) -> () }

local TOOLS = {
	{ id = "mover", icon = "mover" },
	{ id = "girar", icon = "girar" },
	{ id = "trazer", icon = "pessoa" },
	{ id = "desfazer", icon = "desfazer" },
	{ id = "original", icon = "casa" },
	{ id = "novo", icon = "mais" },
	{ id = "apagar", icon = "lixeira" },
}

function PointEditor.start(log: any, localizer: any, deps: Deps)
	local player = Players.LocalPlayer
	local net = Net.client(Places.NAME, Places.REMOTES, log)
	local running: { close: (force: boolean?) -> (), refresh: () -> () }? = nil
	local opening = false

	local function text(key: string, args: { [string]: any }?): string
		return localizer:format(Localization.languageOf(player), key, args)
	end

	local function open(first: any)
		local bases: { [string]: Base } = {}
		local kinds: { any } = {}
		local last: any = nil
		local edits: Edits = {}
		local steps: { Edits } = {}
		local chosen: string? = nil
		local tool = "mover"
		local made = 0
		local busy = false
		local alive = true
		local allowed: { [string]: number } = {} -- a altura que o ponto já tinha no mapa
		local connections: { RBXScriptConnection } = {}
		local view: any, gizmo: any
		local redraw: () -> ()

		local function adopt(list: any)
			bases = {}
			for _, point in list.points do
				bases[point.id] = point
			end
			kinds, last = list.kinds, list.last
			for id, edit in table.clone(edits) do
				if edit.made == nil and bases[id] == nil then
					edits[id] = nil
				end
			end
			if chosen and bases[chosen] == nil and edits[chosen] == nil then
				chosen = nil
			end
		end
		adopt(first)

		local function baseOf(id: string): Base?
			local edit = edits[id]
			return bases[id] or (edit and edit.made)
		end

		local function placeOf(id: string): Place?
			local edit = edits[id]
			local base = bases[id]
			return if edit then edit.at elseif base then base.at else nil
		end

		local function changed(): number
			local count = 0
			for _ in edits do
				count += 1
			end
			return count
		end

		-- O chão e o lugar ruim ---------------------------------------------------------------
		local function ignored(): { Instance }
			local list: { Instance } = {}
			for _, other in Players:GetPlayers() do
				if other.Character then
					table.insert(list, other.Character)
				end
			end
			return list
		end

		local function floorUnder(from: Vector3): number?
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = ignored()
			params.RespectCanCollide = true
			local hit = workspace:Raycast(from, Vector3.yAxis * -LOOK_DOWN, params)
			return if hit then hit.Position.Y else nil
		end

		local function floorOf(at: Place): Vector3
			local position = Vector3.new(at.x, at.y, at.z)
			local y = floorUnder(position + Vector3.yAxis * 0.5)
			return Vector3.new(at.x, y or at.y - HEIGHT, at.z)
		end

		-- "wall", "air", "water" ou nil.
		local function problemAt(id: string, at: Place): string?
			local position = Vector3.new(at.x, at.y, at.z)
			local floor = floorUnder(position + Vector3.yAxis * 0.5)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = { workspace.Terrain }
			params.IgnoreWater = false
			local wet = workspace:Raycast(position + Vector3.yAxis * 30, Vector3.yAxis * -(30 + LOOK_DOWN), params)
			if wet and wet.Material == Enum.Material.Water and (floor == nil or floor < wet.Position.Y - 0.5) then
				return "water"
			end
			if floor == nil or at.y - floor > math.max(AIR, (allowed[id] or 0) + 1) then
				return "air"
			end
			local overlap = OverlapParams.new()
			overlap.FilterType = Enum.RaycastFilterType.Exclude
			overlap.FilterDescendantsInstances = ignored()
			overlap.RespectCanCollide = true
			overlap.MaxParts = 1
			local center = Vector3.new(at.x, floor + PERSON.Y / 2 + 0.6, at.z)
			if #workspace:GetPartBoundsInBox(CFrame.new(center), PERSON, overlap) > 0 then
				return "wall"
			end
			return nil
		end

		-- Mudanças ------------------------------------------------------------------------------
		local function remember()
			table.insert(steps, table.clone(edits))
			if #steps > 100 then
				table.remove(steps, 1)
			end
		end

		-- Troca o lugar de um ponto (sem guardar o passo). Voltou para onde estava: deixa de ser
		-- mudança.
		local function place(id: string, at: Place, check: boolean)
			local base, old = bases[id], edits[id]
			if base and Places.same(base.at, at) then
				edits[id] = nil
				return
			end
			edits[id] = {
				at = at,
				gone = false,
				made = if old then old.made else nil,
				problem = if check then problemAt(id, at) elseif old then old.problem else nil,
			}
		end

		local function character(): (BasePart?, Model?)
			local model = player.Character
			return if model then model.PrimaryPart else nil, model
		end

		-- Um lugar no chão, na altura que o ponto tem.
		local function onFloor(x: number, z: number, from: number, height: number, yaw: number): Place
			local y = floorUnder(Vector3.new(x, from, z))
			return Places.fromCFrame(Places.toCFrame({ x = x, y = (y or from - HEIGHT) + height, z = z, yaw = yaw }))
		end

		local function heightOf(at: Place): number
			return math.max(0, at.y - floorOf(at).Y)
		end

		-- Tela -----------------------------------------------------------------------------------
		local shown: { [string]: boolean } = {}
		local nearCount = 0

		local function pointsNear(): { string }
			local root = character()
			local camera = workspace.CurrentCamera
			local eye = if root then root.Position elseif camera then camera.CFrame.Position else Vector3.zero
			local list = {}
			local function consider(id: string, at: Place)
				local distance = (Vector3.new(at.x, at.y, at.z) - eye).Magnitude
				if distance < NEAR then
					table.insert(list, { id = id, distance = distance })
				end
			end
			for id, base in bases do
				consider(id, if edits[id] then edits[id].at else base.at)
			end
			for id, edit in edits do
				if edit.made then
					consider(id, edit.at)
				end
			end
			table.sort(list, function(a, b)
				return a.distance < b.distance
			end)
			nearCount = #list
			local ids = {}
			for index = 1, math.min(#list, MAX_MARKS) do
				table.insert(ids, list[index].id)
			end
			if chosen and table.find(ids, chosen) == nil then
				table.insert(ids, chosen)
			end
			return ids
		end

		redraw = function()
			if not alive then
				return
			end
			local now: { [string]: boolean } = {}
			for _, id in pointsNear() do
				local base, at = baseOf(id), placeOf(id)
				if base == nil or at == nil then
					continue
				end
				now[id] = true
				local edit = edits[id]
				local floor = floorOf(at)
				if edit == nil and allowed[id] == nil then
					allowed[id] = at.y - floor.Y
				end
				local state = nil
				if edit then
					state = if edit.gone
						then "core.points.state.gone"
						elseif edit.problem then `core.points.problem.{edit.problem}`
						elseif edit.made then "core.points.state.new"
						else "core.points.state.moved"
				end
				gizmo.mark(id, {
					floor = floor,
					yaw = at.yaw,
					color = Style.Point[base.color] or Style.Point.trabalho,
					name = text(base.name),
					detail = if state then `{base.module} · {text(state)}` else base.module,
					selected = id == chosen,
					alert = edit ~= nil and (edit.gone or edit.problem ~= nil),
				})
			end
			for id in shown do
				if not now[id] then
					gizmo.mark(id, nil)
				end
			end
			shown = now

			local base = if chosen then baseOf(chosen) else nil
			local at = if chosen then placeOf(chosen) else nil
			local gone = chosen ~= nil and edits[chosen] ~= nil and edits[chosen].gone
			if base and at then
				local original = base.original
				local from = if original and not Places.same(original, at) then original else nil
				gizmo.choose(
					{
						floor = floorOf(at),
						yaw = at.yaw,
						arrows = tool == "mover" and not gone,
						ring = tool == "girar" and not gone,
					},
					if from then floorOf(from) else nil,
					if from
						then text("core.points.distance", { studs = math.round(Places.distance(from, at)) })
						else nil
				)
			else
				gizmo.choose(nil)
			end
			local count = changed()
			view.count(text("core.points.count", { near = nearCount, changes = count }))
			view.tools(tool, {
				trazer = chosen == nil or gone,
				desfazer = #steps == 0 and last == nil,
				original = base == nil
					or base.original == nil
					or (at ~= nil and not gone and Places.same(base.original, at)),
				apagar = chosen == nil,
			})
			view.saving(count > 0 and not busy)
		end

		local function choose(id: string?)
			chosen = id
			redraw()
		end

		-- Salvar -----------------------------------------------------------------------------------
		local close: (force: boolean?) -> ()

		local function call(name: string, value: any, done: string, after: () -> ())
			busy = true
			redraw()
			task.spawn(function()
				local ok, answer = pcall(function()
					return net:invoke(name, value)
				end)
				busy = false
				if not alive then
					return
				end
				local problem = if ok and type(answer) == "table"
					then answer.problem
					else text("core.markers.err.store")
				if problem == nil then
					after()
				end
				if ok and type(answer) == "table" then
					if answer.list == nil then
						close(true) -- perdeu a permissão
						return
					end
					adopt(answer.list)
				end
				view.notice(problem or text(done), problem ~= nil)
				redraw()
			end)
		end

		local function send()
			local list = {}
			for id, edit in edits do
				local new = edit.made
				table.insert(
					list,
					if new
						then { module = new.module, kind = new.kind, at = edit.at }
						elseif edit.gone then { id = id, gone = true }
						else { id = id, at = edit.at }
				)
			end
			if #list > Places.MAX_CHANGES then
				view.notice(text("core.points.err.many", { max = Places.MAX_CHANGES }), true)
				return
			end
			call("Save", list, "core.points.saved", function()
				edits, steps = {}, {}
				allowed = {}
			end)
		end

		local function save()
			if busy or view.asking() then
				return
			end
			if changed() == 0 then
				view.notice(text("core.points.nothing"))
				return
			end
			local bad: string?, gone = nil, 0
			for id, edit in edits do
				if edit.gone then
					gone += 1
				elseif edit.problem and (bad == nil or id == chosen) then
					bad = id
				end
			end
			local function confirmGone()
				if gone == 0 then
					send()
					return
				end
				view.ask({
					icon = "lixeira",
					title = text("core.points.ask.gone", { count = gone }),
					text = text("core.points.ask.goneText"),
					yes = text("core.points.ask.goneYes"),
					no = text("core.points.ask.back"),
				}, function(yes)
					if yes then
						send()
					end
				end)
			end
			if bad == nil then
				confirmGone()
				return
			end
			choose(bad)
			view.ask({
				title = text(`core.points.ask.{edits[bad].problem}`),
				text = text("core.points.ask.badText"),
				yes = text("core.points.ask.fix"),
				no = text("core.points.ask.anyway"),
			}, function(fix)
				if not fix then
					confirmGone()
				end
			end)
		end

		-- As ferramentas --------------------------------------------------------------------------
		local function create()
			local lines = {}
			for index, kind in kinds do
				lines[index] = { name = text(kind.name), color = Style.Point[kind.color] or Style.Point.trabalho }
			end
			view.pick(lines, function(index)
				local root = character()
				local kind = kinds[index]
				if root == nil or kind == nil then
					return
				end
				local spot = root.Position + root.CFrame.LookVector * 5
				local yaw = GizmoMath.yawTo(spot, root.Position)
				local at = onFloor(spot.X, spot.Z, root.Position.Y + 1, HEIGHT, GizmoMath.snap(yaw, TURN_STEP))
				remember()
				made += 1
				local id = `novo-{made}`
				edits[id] = {
					at = at,
					gone = false,
					problem = problemAt(id, at),
					made = {
						id = id,
						module = kind.module,
						kind = kind.kind,
						name = kind.name,
						color = kind.color,
						at = at,
					},
				}
				tool = "mover"
				choose(id)
			end)
		end

		local function undoSaved()
			local entry = last
			if entry == nil then
				view.notice(text("core.points.nothingUndo"))
				return
			end
			view.ask({
				icon = "desfazer",
				color = Style.Editor.ring,
				title = text("core.points.ask.undo", { name = entry.byName }),
				text = text("core.points.ask.undoText", { count = #entry.ids }),
				yes = text("core.points.tool.desfazer"),
				no = text("core.points.ask.back"),
			}, function(yes)
				if yes then
					call("Undo", entry.n, "core.points.undone", function()
						allowed = {}
					end)
				end
			end)
		end

		local function use(id: string)
			if busy or view.asking() then
				return
			end
			if id == "mover" or id == "girar" then
				tool = id
				redraw()
				return
			elseif id == "novo" then
				create()
				return
			elseif id == "desfazer" then
				local before = table.remove(steps)
				if before then
					edits = before
					if chosen and baseOf(chosen) == nil then
						chosen = nil
					end
					redraw()
				else
					undoSaved()
				end
				return
			end
			local mine = chosen
			local at = if mine then placeOf(mine) else nil
			if mine == nil or at == nil then
				view.notice(text("core.points.pickFirst"))
				return
			end
			local old = edits[mine]
			if id == "trazer" then
				local root = character()
				if root == nil or (old and old.gone) then
					return
				end
				local yaw = GizmoMath.snap(Places.fromCFrame(root.CFrame).yaw, TURN_STEP)
				local spot = onFloor(root.Position.X, root.Position.Z, root.Position.Y, heightOf(at), yaw)
				remember()
				place(mine, spot, true)
			elseif id == "original" then
				local base = bases[mine]
				if base == nil or base.original == nil then
					view.notice(text("core.points.noOriginal"))
					return
				end
				remember()
				place(mine, base.original, false)
				if edits[mine] then
					edits[mine].problem = nil -- é o lugar do mapa
				end
			elseif id == "apagar" then
				remember()
				if old and old.made then
					edits[mine] = nil
					chosen = nil
				elseif old and old.gone then
					edits[mine] = nil -- apertou de novo: não apaga mais
				else
					edits[mine] = { at = (bases[mine] :: Base).at, gone = true }
				end
			end
			redraw()
		end

		-- Puxar com o mouse ou o dedo ----------------------------------------------------------
		type Drag = {
			input: InputObject,
			what: string,
			id: string,
			start: Place,
			height: number,
			floor: Vector3,
			grab: any, -- onde pegou: distância na seta, ou ponto no chão
			before: Edits,
		}
		local drag: Drag? = nil

		local function cursorOf(input: InputObject): Vector2
			local inset = GuiService:GetGuiInset()
			return Vector2.new(input.Position.X, input.Position.Y) + inset
		end

		local function grabAt(what: string, floor: Vector3, cursor: Vector2): any
			local camera = workspace.CurrentCamera
			local ray = camera:ViewportPointToRay(cursor.X, cursor.Y)
			if what == "livre" or what == "girar" then
				return GizmoMath.onFloor(floor.Y, ray.Origin, ray.Direction)
			end
			local axis = if what == "x" then Vector3.xAxis elseif what == "y" then Vector3.yAxis else Vector3.zAxis
			return GizmoMath.along(floor, axis, ray.Origin, ray.Direction)
		end

		local function pull(cursor: Vector2)
			local now = drag
			if now == nil then
				return
			end
			local grab = grabAt(now.what, now.floor, cursor)
			if grab == nil then
				return
			end
			local start = now.start
			local at: Place
			if now.what == "girar" then
				local turn = GizmoMath.yawTo(now.floor, grab) - GizmoMath.yawTo(now.floor, now.grab)
				local yaw = GizmoMath.snap(start.yaw + turn, TURN_STEP)
				at = { x = start.x, y = start.y, z = start.z, yaw = (yaw + 180) % 360 - 180 }
			elseif now.what == "y" then
				local up = GizmoMath.snap(grab - now.grab, MOVE_STEP)
				at = { x = start.x, y = start.y + up, z = start.z, yaw = start.yaw }
			else
				local move = grab - now.grab
				local x = if now.what == "x" then move elseif now.what == "livre" then move.X else 0
				local z = if now.what == "z" then move elseif now.what == "livre" then move.Z else 0
				x, z = GizmoMath.snap(x, MOVE_STEP), GizmoMath.snap(z, MOVE_STEP)
				-- Acompanha o chão, degrau por degrau, sem subir no telhado.
				at = onFloor(start.x + x, start.z + z, now.floor.Y + 4, now.height, start.yaw)
			end
			place(now.id, at, true)
			redraw()
		end

		local function letGo()
			local now = drag
			if now == nil then
				return
			end
			drag = nil
			local at = placeOf(now.id)
			if at and not Places.same(at, now.start) then
				table.insert(steps, now.before)
			end
			redraw()
		end

		local function press(input: InputObject, processed: boolean)
			local touch = input.UserInputType == Enum.UserInputType.Touch
			if processed or busy or drag or view.asking() then
				return
			end
			if not touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
				return
			end
			local cursor = cursorOf(input)
			local part, other = gizmo.hit(cursor, if touch then TOUCH_SLACK else MOUSE_SLACK)
			if other then
				choose(other)
				return
			end
			local id = chosen
			local at = if id then placeOf(id) else nil
			if part == nil or id == nil or at == nil or (edits[id] and edits[id].gone) then
				return
			end
			if part == "livre" and tool ~= "mover" then
				return
			end
			local floor = floorOf(at)
			local grab = grabAt(part, floor, cursor)
			if grab == nil then
				return
			end
			drag = {
				input = input,
				what = part,
				id = id,
				start = at,
				height = heightOf(at),
				floor = floor,
				grab = grab,
				before = table.clone(edits),
			}
		end

		-- Abrir e fechar -----------------------------------------------------------------------------
		local keys = Keys.context("VoxelPontos", { Priority = 3000, Sink = true })
		local function finish()
			if not alive then
				return
			end
			letGo()
			alive = false
			running = nil
			keys:Destroy()
			for _, connection in connections do
				connection:Disconnect()
			end
			gizmo.destroy()
			view.destroy()
			deps.pause(false)
			deps.restPanel(false)
			deps.hud.cover(nil)
			net:fire("Leave")
		end

		close = function(force: boolean?)
			if force or changed() == 0 then
				finish()
				return
			end
			if view.asking() then
				view.dismiss()
				return
			end
			view.ask({
				title = text("core.points.ask.leave"),
				text = text("core.points.ask.leaveText", { count = changed() }),
				yes = text("core.points.ask.back"),
				no = text("core.points.ask.leaveYes"),
			}, function(stay)
				if not stay then
					finish()
				end
			end)
		end

		local tools, more = {}, { original = true, novo = true, apagar = true }
		for index, item in TOOLS do
			tools[index] = { id = item.id, icon = item.icon, text = text(`core.points.tool.{item.id}`) }
		end
		view = View.new({
			tools = tools,
			more = more,
			text = text,
			onTool = use,
			onSave = save,
			onCancel = function()
				if changed() > 0 and not busy then
					remember()
					edits = {}
					if chosen and bases[chosen] == nil then
						chosen = nil
					end
					view.notice(text("core.points.dropped"))
					redraw()
				end
			end,
			onClose = function()
				close()
			end,
		})
		gizmo = Gizmo.new(function(id)
			if not busy and not view.asking() then
				choose(id)
			end
		end)

		-- Os números são das ferramentas, e o clique não usa o item da mão.
		for index, name in KEYS do
			Keys.bind(keys, `Ferramenta{index}`, { (Enum.KeyCode :: any)[name] }, function()
				use(TOOLS[index].id)
			end)
		end
		Keys.bind(keys, "Salvar", { Enum.KeyCode.Return }, save)
		Keys.bind(keys, "Fechar", { Enum.KeyCode.ButtonB }, function()
			close()
		end)
		Keys.bind(keys, "Nada", {
			Enum.KeyCode.Eight,
			Enum.KeyCode.Nine,
			Enum.KeyCode.E,
			Enum.KeyCode.G,
			Enum.KeyCode.Q,
			Enum.KeyCode.X,
			Enum.KeyCode.MouseLeftButton,
		}, function() end)
		Keys.mount(keys)

		table.insert(connections, UserInputService.InputBegan:Connect(press))
		-- No toque, quem pega o dedo em cima das setas é um botão invisível: assim o Roblox não gira
		-- a câmera com o mesmo dedo.
		gizmo.onGrip(function(input)
			if input.UserInputType == Enum.UserInputType.Touch then
				press(input, false)
			end
		end)
		table.insert(
			connections,
			UserInputService.InputChanged:Connect(function(input)
				local now = drag
				if now == nil then
					return
				end
				if input == now.input or input.UserInputType == Enum.UserInputType.MouseMovement then
					pull(cursorOf(input))
				end
			end)
		)
		table.insert(
			connections,
			UserInputService.InputEnded:Connect(function(input)
				if drag and input == drag.input then
					letGo()
				end
			end)
		)
		local waited = 0
		table.insert(
			connections,
			RunService.RenderStepped:Connect(function(delta)
				gizmo.step()
				local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
				gizmo.grips(if touch and not view.asking() then TOUCH_SLACK else nil)
				waited += delta
				if waited > REFRESH and drag == nil then
					waited = 0
					redraw()
				end
			end)
		)
		running = {
			close = close,
			refresh = function()
				task.spawn(function()
					local ok, list = pcall(function()
						return net:invoke("List")
					end)
					if alive and ok and type(list) == "table" and not busy then
						adopt(list)
						redraw()
					end
				end)
			end,
		}
		deps.restPanel(true)
		deps.hud.cover(finish)
		deps.pause(true)
		redraw()
		if nearCount == 0 then
			view.notice(text("core.points.none"))
		end
	end

	net:on("Open", function()
		if running or opening then
			return
		end
		opening = true
		local ok, list = pcall(function()
			return net:invoke("List")
		end)
		opening = false
		if ok and type(list) == "table" then
			open(list)
		else
			log:warn("a lista dos pontos não chegou")
		end
	end)
	net:on("Changed", function()
		if running then
			running.refresh()
		end
	end)
end

return PointEditor
