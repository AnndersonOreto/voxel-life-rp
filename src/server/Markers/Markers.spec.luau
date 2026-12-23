--!strict
-- Testes dos pontos das mecânicas (VOX-21): regras dos campos, tipos no manifesto, o
-- validador, ajustes do jogo no banco, avisos aos módulos e o /pontos.

local ServerStorage = game:GetService("ServerStorage")

local MarkerCommands = require(script.Parent.Commands)
local Markers = require(script.Parent)
local Rules = require(script.Parent.Rules)

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local FakeDataStoreService = require(ServerStorage.Tests.Mocks.DataStoreService)

	local silent = { info = function() end, warn = function() end, error = function() end }

	local SALE = {
		venda = {
			description = "x.marker.venda",
			min = 1,
			fields = {
				produto = { type = "string", default = "Água", max = 20 },
				preco = { type = "number", default = 10, min = 1, max = 1000, integer = true },
				ativo = { type = "boolean", default = true },
				estilo = { type = "choice", options = { "npc", "placa" }, default = "placa" },
			},
		},
		entrega = { description = "x.marker.entrega" },
	}

	-- CollectionService falso: as peças marcadas ficam numa pasta fora do Workspace.
	local function fakeCollection()
		local tags: { [string]: any } = {}
		for _, tag in { Rules.TAG, Rules.BUILDING_TAG } do
			tags[tag] = {
				parts = {} :: { Instance },
				added = Instance.new("BindableEvent"),
				removed = Instance.new("BindableEvent"),
			}
		end
		local collection = {}
		function collection.GetTagged(_: any, tag: string): { Instance }
			return table.clone(tags[tag].parts)
		end
		function collection.GetInstanceAddedSignal(_: any, tag: string)
			return tags[tag].added.Event
		end
		function collection.GetInstanceRemovedSignal(_: any, tag: string)
			return tags[tag].removed.Event
		end
		function collection.add(part: Instance, tag: string?)
			local set = tags[tag or Rules.TAG]
			table.insert(set.parts, part)
			set.added:Fire(part)
		end
		function collection.remove(part: Instance, tag: string?)
			local set = tags[tag or Rules.TAG]
			table.remove(set.parts, table.find(set.parts, part))
			set.removed:Fire(part)
		end
		return collection
	end

	local function world(options: { parts: { any }?, types: any? }?)
		local opts = options or {}
		local root = Instance.new("Folder")
		local collection = fakeCollection()
		local service = FakeDataStoreService.new()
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
		local api = markers.forModule("Loja", opts.types or SALE)
		local function part(attributes: { [string]: any }, position: Vector3?): Part
			local made = Instance.new("Part")
			made.Name = attributes.id or "Ponto"
			made.Position = position or Vector3.zero
			for name, value in attributes do
				made:SetAttribute(name, value)
			end
			made.Parent = root
			return made
		end
		for _, attributes in opts.parts or {} do
			collection.add(part(attributes))
		end
		return {
			markers = markers,
			api = api,
			root = root,
			collection = collection,
			service = service,
			published = published,
			part = part,
		}
	end

	local function sale(id: string, extra: { [string]: any }?): { [string]: any }
		local attributes = { modulo = "Loja", tipo = "venda", id = id }
		for name, value in extra or {} do
			attributes[name] = value
		end
		return attributes
	end

	t.describe("regras", function()
		t.test("confere tipo e limites dos campos", function()
			local preco = SALE.venda.fields.preco
			expect.equal((Rules.coerce(preco, 50)), 50)
			expect.equal(select(2, Rules.coerce(preco, 0)), "core.markers.err.range")
			expect.equal(select(2, Rules.coerce(preco, 2.5)), "core.markers.err.integer")
			expect.equal(select(2, Rules.coerce(preco, "50")), "core.markers.err.number")
			expect.equal(
				select(2, Rules.coerce(SALE.venda.fields.produto, string.rep("a", 21))),
				"core.markers.err.long"
			)
			expect.equal(select(2, Rules.coerce(SALE.venda.fields.estilo, "circulo")), "core.markers.err.choice")
		end)

		t.test("lê o que a staff digita no chat", function()
			local fields = SALE.venda.fields
			expect.equal((Rules.parse(fields.preco, " 7 ")), 7)
			expect.equal((Rules.parse(fields.preco, "250")), 250)
			expect.equal((Rules.parse(fields.ativo, "não")), false)
			expect.equal((Rules.parse(fields.ativo, "sim")), true)
			expect.equal((Rules.parse(fields.estilo, "NPC")), "npc")
			expect.equal(select(2, Rules.parse(fields.ativo, "talvez")), "core.markers.err.boolean")
		end)

		t.test("padrão < Studio < jogo; valor errado fica de fora", function()
			local values, problems = Rules.resolve(SALE.venda.fields, { preco = 20 }, { produto = "Suco" })
			expect.equal(values.preco, 20)
			expect.equal(values.produto, "Suco")
			expect.equal(values.ativo, true)
			expect.equal(#problems, 0)
			values, problems = Rules.resolve(SALE.venda.fields, { preco = 5000 }, { preco = 30 })
			expect.equal(values.preco, 30)
			expect.equal(#problems, 1)
		end)

		t.test("tipos de ponto do manifesto", function()
			expect.equal(Rules.validateTypes(SALE), nil)
			expect.truthy(Rules.validateTypes({ Venda = { description = "x" } }))
			expect.truthy(Rules.validateTypes({ venda = {} }))
			expect.truthy(Rules.validateTypes({
				venda = { description = "x", fields = { id = { type = "string", default = "" } } },
			}))
			expect.truthy(
				Rules.validateTypes({ venda = { description = "x", fields = { a = { type = "cor", default = 1 } } } })
			)
			expect.truthy(Rules.validateTypes({
				venda = { description = "x", fields = { a = { type = "number", default = 0, min = 1 } } },
			}))
			expect.truthy(Rules.validateTypes({
				venda = { description = "x", fields = { a = { type = "choice", default = "a" } } },
			}))
		end)

		t.test("o validador acha faltando, repetido, desconhecido e campo errado", function()
			local declared = { Loja = SALE }
			local entries = {
				{ id = "a", module = "Loja", kind = "venda", path = "M/a", attributes = { preco = 0 } },
				{ id = "a", module = "Loja", kind = "venda", path = "M/a2", attributes = {} },
				{ id = "b", module = "Banco", kind = "caixa", path = "M/b", attributes = {} },
				{ id = "c", module = "Loja", kind = "loja", path = "M/c", attributes = {} },
				{ id = nil, module = "Loja", kind = "venda", path = "M/d", attributes = {} },
				{ id = "e", module = "Loja", kind = "entrega", path = "M/e", attributes = { cor = "azul" } },
			}
			local problems = table.concat(Rules.check(entries, declared, { sumiu = { preco = 2 } }), "\n")
			expect.contains(problems, "valor do Studio 0")
			expect.contains(problems, "id a repetido")
			expect.contains(problems, "módulo desconhecido: Banco")
			expect.contains(problems, "não tem o tipo de ponto loja")
			expect.contains(problems, "M/d: sem o atributo id")
			expect.contains(problems, "atributo cor não é campo")
			expect.contains(problems, "ponto sumiu")
			-- min da venda é 1 e existe 1 (o "a"): não reclama de faltar.
			expect.falsy(string.find(problems, "Loja.venda: precisa", 1, true))
			expect.contains(table.concat(Rules.check({}, declared, nil), "\n"), "Loja.venda: precisa de pelo menos 1")
		end)
	end)

	t.describe("serviço", function()
		t.test("lê os pontos do mapa com os valores do Studio", function()
			local w = world({ parts = { sale("loja-1", { preco = 25 }), sale("loja-2") } })
			w.markers.start()
			local list = w.api.get("venda")
			expect.equal(#list, 2)
			expect.equal(list[1].id, "loja-1")
			expect.equal(list[1].fields.preco, 25)
			expect.equal(list[2].fields.preco, 10)
			expect.equal(w.api.find("loja-2").fields.produto, "Água")
			w.markers.stop()
		end)

		t.test("módulo com tipos errados não carrega", function()
			local w = world()
			local ok, problem = pcall(w.markers.forModule, "Outro", { Venda = { description = "x" } })
			expect.falsy(ok)
			expect.contains(tostring(problem), "Outro")
		end)

		t.test("pontos de tipo desconhecido e ids repetidos ficam de fora", function()
			local w = world({
				parts = {
					sale("loja-1"),
					sale("loja-1"),
					{ modulo = "Loja", tipo = "caixa", id = "x" },
					{ modulo = "Loja", tipo = "venda" },
				},
			})
			w.markers.start()
			expect.equal(#w.api.all(), 1)
			expect.truthy(#w.markers.problems() >= 3)
			w.markers.stop()
		end)

		t.test("pontos dos prédios entram no módulo que declarou o tipo", function()
			local w = world({
				types = {
					caixa = {
						description = "x.marker.caixa",
						min = 1,
						building = { "caixa", "atm" },
						fields = { taxa = { type = "number", default = 1, min = 0, max = 10 } },
					},
				},
			})
			w.collection.add(w.part({ tipo = "caixa", id = "banco-caixa-1", numero = 1 }), Rules.BUILDING_TAG)
			w.collection.add(w.part({ tipo = "atm", id = "banco-atm-1", taxa = 3 }), Rules.BUILDING_TAG)
			w.collection.add(w.part({ tipo = "cofre", id = "banco-cofre-1" }), Rules.BUILDING_TAG)
			w.markers.start()
			expect.equal(#w.api.get("caixa"), 2)
			expect.equal(w.api.find("banco-atm-1").fields.taxa, 3)
			expect.equal(w.api.find("banco-atm-1").module, "Loja")
			expect.equal(w.api.find("banco-cofre-1"), nil) -- ninguém declarou: fica quieto
			expect.equal(#w.markers.problems(), 0) -- numero não é campo, mas é do prédio
			expect.equal((w.markers.setAsync("banco-caixa-1", "taxa", 5)), true)
			expect.equal(w.api.find("banco-caixa-1").fields.taxa, 5)
			-- dois módulos não ficam com o mesmo ponto
			expect.falsy((pcall(w.markers.forModule, "Outro", {
				saque = { description = "x.marker.saque", building = "atm" },
			})))
			expect.truthy(Rules.validateTypes({ a = { description = "x", building = "Caixa Forte" } }))
			w.markers.stop()
		end)

		t.test("ajuste do jogo vence o Studio, avisa o módulo e os outros servidores", function()
			local w = world({ parts = { sale("loja-1", { preco = 25 }) } })
			w.markers.start()
			local changes = {}
			w.api.onChanged(function(marker: any, field: string?)
				table.insert(changes, `{marker.id}.{field}`)
			end)
			local ok = w.markers.setAsync("loja-1", "preco", 99)
			expect.truthy(ok)
			task.wait()
			expect.equal(w.api.find("loja-1").fields.preco, 99)
			expect.deepEqual(changes, { "loja-1.preco" })
			expect.deepEqual(w.published, { "loja-1" })
			expect.deepEqual(w.service:peek(Markers.STORE, Markers.KEY), { ["loja-1"] = { preco = 99 } })

			-- Outro servidor lê o ajuste do banco.
			local other = Markers.new({
				collection = w.collection,
				root = w.root,
				store = w.service:GetDataStore(Markers.STORE),
				publish = function() end,
				log = silent,
			})
			local otherApi = other.forModule("Loja", SALE)
			other.start()
			expect.equal(otherApi.find("loja-1").fields.preco, 99)
			other.stop()
			w.markers.stop()
		end)

		t.test("ajuste fora do limite é recusado e não grava", function()
			local w = world({ parts = { sale("loja-1") } })
			w.markers.start()
			local ok, why = w.markers.setAsync("loja-1", "preco", 5000)
			expect.falsy(ok)
			expect.equal(why, "core.markers.err.range")
			expect.equal(select(2, w.markers.setAsync("loja-1", "cor", "azul")), "core.markers.err.field")
			expect.equal(w.service:peek(Markers.STORE, Markers.KEY), nil)
			w.markers.stop()
		end)

		t.test("reset volta ao Studio, campo a campo ou tudo", function()
			local w = world({ parts = { sale("loja-1", { preco = 25 }) } })
			w.markers.start()
			w.markers.setAsync("loja-1", "preco", 99)
			w.markers.setAsync("loja-1", "produto", "Suco")
			expect.truthy(w.markers.resetAsync("loja-1", "preco"))
			expect.equal(w.api.find("loja-1").fields.preco, 25)
			expect.equal(w.api.find("loja-1").fields.produto, "Suco")
			expect.truthy(w.markers.resetAsync("loja-1"))
			expect.equal(w.api.find("loja-1").fields.produto, "Água")
			expect.equal(select(2, w.markers.resetAsync("loja-1")), "core.markers.err.noAdjust")
			w.markers.stop()
		end)

		t.test("mudar o atributo no Studio e pôr/tirar pontos avisa o módulo", function()
			local w = world({ parts = { sale("loja-1") } })
			w.markers.start()
			local events = {}
			w.api.onAdded(function(marker: any)
				table.insert(events, "+" .. marker.id)
			end)
			w.api.onRemoved(function(marker: any)
				table.insert(events, "-" .. marker.id)
			end)
			w.api.onChanged(function(marker: any, field: string?)
				table.insert(events, `{marker.id}.{field}`)
			end)
			local first = w.api.find("loja-1").part
			first:SetAttribute("preco", 40)
			local second = w.part(sale("loja-2"))
			w.collection.add(second)
			w.collection.remove(first)
			task.wait()
			expect.deepEqual(events, { "loja-1.preco", "+loja-2", "-loja-1" })
			expect.equal(w.api.find("loja-1"), nil)
			w.markers.stop()
		end)

		t.test("ajuste de ponto que saiu do mapa aparece no validador e não quebra", function()
			local w = world({ parts = { sale("loja-1") } })
			w.service:GetDataStore(Markers.STORE):SetAsync(Markers.KEY, { velho = { preco = 3 } })
			w.markers.start()
			expect.contains(table.concat(w.markers.problems(), "\n"), "ponto velho")
			expect.truthy(w.markers.resetAsync("velho"))
			expect.equal(#w.markers.problems(), 0)
			w.markers.stop()
		end)

		t.test("pontos perto, do mais perto ao mais longe", function()
			local w = world()
			w.collection.add(w.part(sale("longe"), Vector3.new(50, 0, 0)))
			w.collection.add(w.part(sale("perto"), Vector3.new(5, 0, 0)))
			w.collection.add(w.part(sale("fora"), Vector3.new(500, 0, 0)))
			w.markers.start()
			local list = w.markers.near(Vector3.zero, 100)
			expect.equal(#list, 2)
			expect.equal(list[1].id, "perto")
			w.markers.stop()
		end)
	end)

	t.describe("/pontos", function()
		local function commandsWorld()
			local w = world({ parts = { sale("loja-1", { preco = 25 }) } })
			w.markers.start()
			local commands = Helpers.fakeCommands()
			local perms = Helpers.fakePerms()
			local registeredNodes
			local permissions = {
				forModule = function(_name: string, nodes: any)
					registeredNodes = nodes
					return perms
				end,
				admin = {
					declared = function(): any
						return {}
					end,
				},
			}
			local service = {
				register = function() end,
				on = function(_module: string, path: string, fn: any)
					commands.on(path, fn)
				end,
			}
			local guard = Helpers.fakeGuard()
			local filtered = {}
			MarkerCommands.install(service, permissions, w.markers, {
				guard = guard,
				rootOf = function(): any
					return { Position = Vector3.zero }
				end,
				filter = function(text: string): string?
					table.insert(filtered, text)
					return text
				end,
			})
			local staff = Helpers.fakePlayer({ Name = "Staff", UserId = 10 })
			return {
				w = w,
				commands = commands,
				perms = perms,
				nodes = registeredNodes,
				staff = staff,
				guard = guard,
				filtered = filtered,
			}
		end

		t.test("cada módulo com pontos ganha o seu nó de edição", function()
			local c = commandsWorld()
			expect.truthy(c.nodes["markers.edit.loja"])
			expect.equal(c.nodes["markers.edit.loja"].default, "administrador")
			expect.truthy(c.nodes["markers.view"])
			c.w.markers.stop()
		end)

		t.test("set pede a permissão do módulo, confere e filtra o texto", function()
			local c = commandsWorld()
			local replies = c.commands.run(c.staff, "markers set", { id = "loja-1", field = "preco", value = "50" })
			expect.equal(replies[1].key, "core.markers.err.noEdit")
			c.perms.grant(c.staff, "markers.edit.loja")
			replies = c.commands.run(c.staff, "markers set", { id = "loja-1", field = "preco", value = "0" })
			expect.equal(replies[1].key, "core.markers.err.range")
			replies = c.commands.run(c.staff, "markers set", { id = "loja-1", field = "preco", value = "50" })
			expect.equal(replies[1].key, "core.markers.set.done")
			expect.equal(c.w.api.find("loja-1").fields.preco, 50)
			replies = c.commands.run(c.staff, "markers set", { id = "loja-1", field = "produto", value = "Suco" })
			expect.equal(replies[1].kind, "ok")
			expect.deepEqual(c.filtered, { "Suco" })
			replies = c.commands.run(c.staff, "markers set", { id = "nada", field = "preco", value = "5" })
			expect.equal(replies[1].key, "core.markers.err.unknown")
			c.w.markers.stop()
		end)

		t.test("info mostra o valor do Studio ao lado do ajuste", function()
			local c = commandsWorld()
			c.w.markers.setAsync("loja-1", "preco", 70)
			local replies = c.commands.run(c.staff, "markers info", { id = "loja-1" })
			expect.equal(replies[1].key, "core.markers.info.header")
			expect.contains(replies[2].text, "preco = 70 core.markers.info.adjusted")
			expect.contains(replies[2].text, 'produto = "Água"')
			c.w.markers.stop()
		end)

		t.test("reset, perto, tp e check", function()
			local c = commandsWorld()
			c.perms.grant(c.staff, "markers.edit.loja")
			c.w.markers.setAsync("loja-1", "preco", 70)
			local replies = c.commands.run(c.staff, "markers reset", { id = "loja-1" })
			expect.equal(replies[1].key, "core.markers.reset.all")
			expect.equal(c.w.api.find("loja-1").fields.preco, 25)
			replies = c.commands.run(c.staff, "markers", {})
			expect.equal(replies[1].key, "core.markers.near.header")
			expect.contains(replies[2].text, "loja-1 · Loja.venda · 0m")
			replies = c.commands.run(c.staff, "markers check", {})
			expect.equal(replies[1].key, "core.markers.check.ok")
			c.w.markers.stop()
		end)

		t.test("os textos do /pontos existem nos dois idiomas", function()
			local ReplicatedStorage = game:GetService("ReplicatedStorage")
			local Text = require(ReplicatedStorage.Shared.Core.Text)
			local Commands = require(ReplicatedStorage.Shared.Core.Commands)
			local catalog = Text.load(ReplicatedStorage.Shared.Lang)
			for _, language in { "pt-br", "en" } do
				Commands.walk("markers", MarkerCommands.COMMANDS.markers, function(names, chain)
					local node = chain[#chain]
					expect.truthy(catalog[language][node.description], table.concat(names, " "))
					for _, spec in node.args or {} do
						local key = spec.label or `core.cmd.type.{spec.type}`
						expect.truthy(catalog[language][key], key)
					end
				end)
				for _, spec in MarkerCommands.nodesFor({ Loja = SALE }) do
					expect.truthy(catalog[language][spec.description], spec.description)
				end
			end
		end)
	end)
end
