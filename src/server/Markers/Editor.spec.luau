--!strict
-- Testes de mover, criar e apagar pontos dentro do jogo (VOX-127), com banco de mentira.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local FakeDataStoreService = require(ServerStorage.Tests.Mocks.DataStoreService)
local Helpers = require(ServerStorage.Tests.Helpers)
local Places = require(ReplicatedStorage.Shared.Core.Places)
local Signal = require(ReplicatedStorage.Shared.Core.Signal)

local Editor = require(script.Parent.Editor)
local Markers = require(script.Parent)
local Rules = require(script.Parent.Rules)

return function(t: any)
	local expect = t.expect
	local silent = { info = function() end, warn = function() end }
	local WHO = { id = 10, name = "Staff" }
	local TYPES = {
		venda = { description = "loja.marker.venda", min = 1, fields = {} },
		coleta = { description = "loja.marker.coleta", fields = {} },
	}

	local function fakeCollection(): any
		local parts = {}
		local signals = {}
		local collection = {}
		local function signal(name: string): any
			signals[name] = signals[name] or Signal.new()
			return signals[name]
		end
		function collection.GetTagged(_: any, tag: string): { any }
			return if tag == Rules.TAG then table.clone(parts) else {}
		end
		function collection.GetInstanceAddedSignal(_: any, tag: string): any
			return signal("+" .. tag)
		end
		function collection.GetInstanceRemovedSignal(_: any, tag: string): any
			return signal("-" .. tag)
		end
		function collection.add(part: any)
			table.insert(parts, part)
		end
		return collection
	end

	local function server(service: any, spots: { [string]: Vector3 }): any
		local root = Instance.new("Folder")
		local collection = fakeCollection()
		local published = {}
		local markers = Markers.new({
			collection = collection,
			root = root,
			store = service:GetDataStore(Markers.STORE),
			publish = function(id: string)
				table.insert(published, id)
			end,
			log = silent,
		})
		local api = markers.forModule("Loja", TYPES)
		local parts = {}
		for id, position in spots do
			local part = Instance.new("Part")
			part.Position = position
			part:SetAttribute("modulo", "Loja")
			part:SetAttribute("tipo", "venda")
			part:SetAttribute("id", id)
			part.Parent = root
			parts[id] = part
			collection.add(part)
		end
		markers.start()
		return {
			markers = markers,
			api = api,
			root = root,
			collection = collection,
			parts = parts,
			published = published,
		}
	end

	local SPOTS = { ["loja-1"] = Vector3.new(0, 3, 0), ["loja-2"] = Vector3.new(20, 3, 0) }

	t.describe("lugares", function()
		t.test("mover leva a peça, avisa o módulo e vale em outro servidor", function()
			local service = FakeDataStoreService.new()
			local a, b = server(service, SPOTS), server(service, SPOTS)
			local changed = {}
			b.api.onChanged(function(marker: any, field: string?)
				table.insert(changed, `{marker.id}:{tostring(field)}`)
			end)
			local entry = a.markers.arrangeAsync(WHO, { { id = "loja-1", at = CFrame.new(5, 3, 9) } })
			expect.truthy(entry)
			expect.near(a.parts["loja-1"].Position.Z, 9, 0.01)
			expect.near(a.api.find("loja-1").position.X, 5, 0.01)
			expect.deepEqual(a.published, { Markers.PLACES_KEY })
			b.markers.loadAsync()
			task.wait()
			expect.near(b.parts["loja-1"].Position.Z, 9, 0.01)
			expect.deepEqual(changed, { "loja-1:nil" })
			a.markers.stop()
			b.markers.stop()
		end)

		t.test("criar e apagar, com desfazer", function()
			local service = FakeDataStoreService.new()
			local w = server(service, SPOTS)
			local events = {}
			w.api.onAdded(function(marker: any)
				table.insert(events, "+" .. marker.kind)
			end)
			w.api.onRemoved(function(marker: any)
				table.insert(events, "-" .. marker.id)
			end)
			local made = w.markers.arrangeAsync(WHO, {
				{ module = "Loja", kind = "coleta", at = CFrame.new(1, 3, 1) },
				{ id = "loja-2", gone = true },
			})
			task.wait()
			expect.equal(w.api.find("loja-2"), nil)
			expect.equal(#w.api.get("coleta"), 1)
			expect.truthy(table.find(events, "+coleta"))
			expect.truthy(table.find(events, "-loja-2"))
			expect.truthy(w.root:FindFirstChild(Markers.FOLDER))
			expect.equal(#w.markers.problems(), 0)
			expect.equal(select(2, w.markers.undoArrangeAsync(made.n + 1)), "core.points.err.newer")
			expect.truthy(w.markers.undoArrangeAsync(made.n))
			expect.truthy(w.api.find("loja-2"))
			expect.equal(#w.api.get("coleta"), 0)
			w.markers.stop()
		end)

		t.test("o mínimo da mecânica, id que sumiu e tipo que não existe são recusados", function()
			local w = server(FakeDataStoreService.new(), SPOTS)
			local both = { { id = "loja-1", gone = true }, { id = "loja-2", gone = true } }
			expect.equal(select(2, w.markers.arrangeAsync(WHO, both)), "core.points.err.min")
			expect.equal(
				select(2, w.markers.arrangeAsync(WHO, { { id = "nada", at = CFrame.identity } })),
				"core.points.err.gone"
			)
			expect.equal(
				select(2, w.markers.arrangeAsync(WHO, { { module = "Loja", kind = "x", at = CFrame.identity } })),
				"core.points.err.gone"
			)
			expect.equal(
				select(2, w.markers.arrangeAsync(WHO, { { id = "loja-1", at = CFrame.new(1e5, 0, 0) } })),
				"core.points.err.place"
			)
			expect.equal(#w.api.get("venda"), 2)
			w.markers.stop()
		end)

		t.test("voltar ao lugar do mapa apaga o ajuste", function()
			local w = server(FakeDataStoreService.new(), SPOTS)
			w.markers.arrangeAsync(WHO, { { id = "loja-1", at = CFrame.new(5, 3, 9) } })
			w.markers.arrangeAsync(WHO, { { id = "loja-1", at = CFrame.new(0, 3, 0) } })
			expect.equal(w.markers.places.points["loja-1"], nil)
			expect.near(w.parts["loja-1"].Position.Z, 0, 0.01)
			w.markers.stop()
		end)

		t.test("se o ponto mudou no Studio depois, vale o mapa", function()
			local service = FakeDataStoreService.new()
			local a = server(service, SPOTS)
			a.markers.arrangeAsync(WHO, { { id = "loja-1", at = CFrame.new(5, 3, 9) } })
			a.markers.stop()
			local b = server(service, { ["loja-1"] = Vector3.new(-30, 3, 0), ["loja-2"] = Vector3.new(20, 3, 0) })
			expect.near(b.parts["loja-1"].Position.X, -30, 0.01)
			b.markers.stop()
		end)
	end)

	t.test("bringStudio leva as mudanças para o mapa, uma vez só", function()
		local service = FakeDataStoreService.new()
		local a = server(service, SPOTS)
		a.markers.arrangeAsync(WHO, {
			{ id = "loja-1", at = CFrame.new(5, 3, 9) },
			{ id = "loja-2", gone = true },
			{ module = "Loja", kind = "coleta", at = CFrame.new(1, 3, 1) },
		})
		a.markers.stop()
		local root = Instance.new("Folder")
		local collection = fakeCollection()
		local parts = {}
		for id, position in SPOTS do
			local part = Instance.new("Part")
			part.Position = position
			part:SetAttribute("id", id)
			part.Parent = root
			parts[id] = part
			collection.add(part)
		end
		local options =
			{ collection = collection, root = root, store = service:GetDataStore(Markers.STORE), log = silent }
		expect.deepEqual(Markers.bringStudio(options :: any), { moved = 1, made = 1, gone = 1 })
		expect.near(parts["loja-1"].Position.Z, 9, 0.01)
		expect.equal(parts["loja-2"].Parent, nil)
		local folder: any = root:FindFirstChild(Markers.FOLDER)
		collection.add(folder.Loja:GetChildren()[1])
		expect.deepEqual(Markers.bringStudio(options :: any), { moved = 0, made = 0, gone = 0 })
	end)

	t.describe("editor", function()
		local function editor(allowed: { [string]: boolean }): any
			local w = server(FakeDataStoreService.new(), SPOTS)
			local handlers: { [string]: any } = {}
			local fired, records = {}, {}
			local offset = CFrame.new(0, 0, -2)
			w.editor = Editor.new({
				markers = w.markers,
				interact = {
					lookOf = function(_module: string, kind: string): any
						return if kind == "venda"
							then { style = "npc", color = "comercio", offset = { offset:GetComponents() } }
							else nil
					end,
				},
				perms = {
					has = function(player: any, node: string): boolean
						return allowed[`{player.Name}:{node}`] == true
					end,
				},
				audit = {
					record = function(entry: any)
						table.insert(records, entry)
					end,
				},
				text = function(_player: any, key: string): string
					return key
				end,
				log = silent,
				net = {
					handle = function(_: any, name: string, fn: any)
						handlers[name] = fn
					end,
					on = function(_: any, name: string, fn: any)
						handlers[name] = fn
					end,
					fire = function(_: any, name: string, player: any)
						table.insert(fired, `{name}:{player.Name}`)
					end,
				},
			})
			w.handlers, w.fired, w.records = handlers, fired, records
			return w
		end
		local ana = Helpers.fakePlayer({ Name = "Ana", UserId = 1 })
		local bia = Helpers.fakePlayer({ Name = "Bia", UserId = 2 })
		local both = { ["Ana:markers.edit.loja"] = true, ["Bia:markers.edit.loja"] = true }

		t.test("sem permissão não vê nem salva", function()
			local w = editor({ ["Ana:markers.edit.loja"] = true })
			expect.equal(w.handlers.List(bia), nil)
			local at = { x = 1, y = 3, z = 1, yaw = 0 }
			expect.equal(w.handlers.Save(bia, { { id = "loja-1", at = at } }).problem, "core.markers.err.noEdit")
			expect.equal(
				w.handlers.Save(bia, { { module = "Loja", kind = "coleta", at = at } }).problem,
				"core.markers.err.noEdit"
			)
			expect.near(w.parts["loja-1"].Position.X, 0, 0.01)
			w.markers.stop()
		end)

		t.test("o lugar é o que se vê, não o da peça", function()
			local w = editor(both)
			local list = w.handlers.List(ana)
			local point
			for _, item in list.points do
				if item.id == "loja-1" then
					point = item
				end
			end
			expect.near(point.at.z, -2, 0.01)
			expect.equal(point.color, "comercio")
			local answer = w.handlers.Save(ana, { { id = "loja-1", at = { x = 10, y = 3, z = -2, yaw = 90 } } })
			expect.equal(answer.problem, nil)
			local part = w.parts["loja-1"]
			local seen = part.CFrame * CFrame.new(0, 0, -2)
			expect.near(seen.X, 10, 0.02)
			expect.near(seen.Z, -2, 0.02)
			w.markers.stop()
		end)

		t.test("salvar entra no histórico, avisa quem edita e só quem pode desfaz", function()
			local w = editor(both)
			w.handlers.List(ana)
			w.handlers.List(bia)
			local at = { x = 1, y = 3, z = 1, yaw = 0 }
			local answer = w.handlers.Save(ana, {
				{ id = "loja-1", at = at },
				{ module = "Loja", kind = "coleta", at = at },
				{ id = "loja-2", gone = true },
			})
			expect.equal(answer.problem, nil)
			expect.deepEqual(w.fired, { "Changed:Bia" })
			local actions = {}
			for _, record in w.records do
				table.insert(actions, record.action)
			end
			expect.deepEqual(actions, { "ponto.mover", "ponto.criar", "ponto.apagar" })
			expect.equal(answer.list.last.byName, "Ana")
			expect.equal(#answer.list.last.ids, 3)
			local cida = Helpers.fakePlayer({ Name = "Cida", UserId = 3 })
			expect.equal(w.handlers.Undo(cida, answer.list.last.n).problem, "core.markers.err.noEdit")
			expect.equal(w.handlers.Undo(bia, answer.list.last.n).problem, nil)
			expect.equal(#w.api.all(), 2)
			w.handlers.Leave(bia)
			w.markers.stop()
		end)

		t.test("lixo vindo do cliente é recusado", function()
			local w = editor(both)
			for _, bad in
				{
					{},
					{ 5 },
					{ { id = "loja-1" } },
					{ { id = "loja-1", at = { x = 0 / 0, y = 0, z = 0, yaw = 0 } } },
					{ { id = 7, at = { x = 0, y = 0, z = 0, yaw = 0 } } },
					{ { module = "Loja", kind = "venda", gone = true } },
					table.create(Places.MAX_CHANGES + 1, { id = "loja-1", gone = true }),
				} :: { any }
			do
				expect.truthy(w.handlers.Save(ana, bad).problem)
			end
			expect.equal(#w.markers.places.history, 0)
			w.markers.stop()
		end)
	end)
end
