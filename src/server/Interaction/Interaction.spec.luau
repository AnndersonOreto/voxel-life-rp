--!strict
-- Testes dos pontos de interação (VOX-113): as regras comuns, o que o cliente recebe de cada
-- ponto e o que o servidor recusa (longe, desligado, dirigindo, opção que não ofereceu).

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Interaction = require(script.Parent)
local MarkerRules = require(script.Parent.Parent.Markers.Rules)
local Rules = require(ReplicatedStorage.Shared.Core.Interaction)
local Text = require(ReplicatedStorage.Shared.Core.Text)

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)

	local MENU = {
		title = "Loja",
		options = {
			{ id = "agua", name = "Água", price = 5 },
			{ id = "bolo", name = "Bolo", enabled = false },
		},
	}

	-- Pontos falsos (a parte de src/server/Markers que o serviço usa).
	local function fakeMarkers()
		local list: { any } = {}
		local fns: { [string]: any } = {}
		local markers = {}
		function markers.get(kind: string): { any }
			local found = {}
			for _, marker in list do
				if marker.kind == kind then
					table.insert(found, marker)
				end
			end
			return found
		end
		function markers.onAdded(fn: any)
			fns.added = fn
		end
		function markers.onRemoved(fn: any)
			fns.removed = fn
		end
		function markers.onChanged(fn: any)
			fns.changed = fn
		end
		function markers.add(id: string, kind: string, fields: { [string]: any }?): any
			local marker = { id = id, kind = kind, part = Instance.new("Part"), fields = fields or {} }
			table.insert(list, marker)
			if fns.added then
				fns.added(marker)
			end
			return marker
		end
		function markers.set(marker: any, field: string, value: any)
			marker.fields[field] = value
			fns.changed(marker, field)
		end
		function markers.remove(marker: any)
			fns.removed(marker)
		end
		return markers
	end

	local function world()
		local net = Helpers.makeNet()
		local guard = Helpers.fakeGuard()
		local service = Interaction.new({
			guard = guard,
			net = net,
			log = { error = function() end, warn = function() end },
			text = function(_player: any, key: string): string
				return key
			end,
		})
		local markers = fakeMarkers()
		return {
			net = net,
			guard = guard,
			service = service,
			markers = markers,
			api = service.forModule("Loja", markers),
			player = Helpers.fakePlayer(),
		}
	end

	-- Uma venda pronta: devolve o mundo, o ponto e o que o módulo recebeu.
	local function shop(spec: { [string]: any }?)
		local w = world()
		local chosen: { string } = {}
		local base: { [string]: any } = {
			style = "npc",
			use = function(): any
				return MENU
			end,
			choose = function(_: any, _: any, id: string): any
				table.insert(chosen, id)
				return "Comprado!"
			end,
		}
		for key, value in spec or {} do
			base[key] = value
		end
		w.api.on("venda", base :: any)
		return w, w.markers.add("loja-venda-1", "venda"), chosen
	end

	local function pointOf(marker: any): any
		return HttpService:JSONDecode(marker.part:FindFirstChild(Rules.HOLDER).Value)
	end

	t.describe("regras", function()
		t.test("os campos padrão servem para o manifesto", function()
			local types = {
				venda = {
					description = "x",
					fields = Rules.fields({ estilo = "npc" }, { preco = { type = "number", default = 1 } }),
				},
			}
			expect.equal(MarkerRules.validateTypes(types), nil)
			expect.equal(types.venda.fields.estilo.default, "npc")
			expect.equal(types.venda.fields.preco.default, 1)
		end)

		-- O que a staff escreveu vence o texto do módulo, que é traduzido.
		t.test("os campos do ponto vencem o que o módulo disse", function()
			local spec: any = { style = "npc", color = "crime", title = "a.b", use = print }
			local point = Rules.describe("x", spec, {})
			expect.equal(point.style, "npc")
			expect.equal(point.color, "crime")
			expect.equal(point.titleKey, "a.b")
			point = Rules.describe("x", spec, { estilo = "placa", cor = "governo", titulo = "Oi", ativo = false })
			expect.equal(point.style, "placa")
			expect.equal(point.color, "governo")
			expect.equal(point.title, "Oi")
			expect.equal(point.titleKey, nil)
			expect.equal(point.active, false)
		end)

		-- Trocar um NPC de alcance 12 para círculo não faz um círculo de 12 studs.
		t.test("o raio do círculo não vem do alcance de outro estilo", function()
			local npc: any = { style = "npc", reach = 12, hold = 3, use = print }
			expect.equal(Rules.describe("x", npc, {}).reach, 12)
			expect.equal(Rules.describe("x", npc, { estilo = "circulo" }).reach, Rules.REACH.circulo)
			expect.equal(Rules.describe("x", npc, { estilo = "circulo", raio = 6 }).reach, 6)
			expect.equal(Rules.describe("x", npc, { estilo = "circulo" }).hold, 0)
		end)

		t.test("dentro do círculo: conta o raio e a altura", function()
			local center = Vector3.new(10, 5, 10)
			expect.truthy(Rules.insideCircle(center, 4, Vector3.new(13, 7, 10)))
			expect.falsy(Rules.insideCircle(center, 4, Vector3.new(15, 5, 10)))
			expect.truthy(Rules.insideCircle(center, 4, Vector3.new(15, 5, 10), 1.5))
			expect.falsy(Rules.insideCircle(center, 4, Vector3.new(10, 20, 10)))
		end)

		t.test("recusa menu e ponto mal feitos", function()
			expect.truthy(Rules.cleanMenu(MENU))
			expect.equal(Rules.cleanMenu({ title = "x" }), nil)
			expect.equal(Rules.cleanMenu({ options = {} }), nil)
			local repeated = { title = "x", options = { { id = "a", name = "A" }, { id = "a", name = "B" } } }
			expect.equal(Rules.cleanMenu(repeated), nil)
			expect.truthy(Rules.checkSpec({ style = "npc" }))
			expect.truthy(Rules.checkSpec({ style = "balao", use = print }))
			expect.truthy(Rules.checkSpec({ look = { camisa = "furta-cor" }, use = print }))
			expect.equal(Rules.checkSpec({ use = print }), nil)
		end)

		t.test("dinheiro com separador do idioma", function()
			expect.equal(Text.money("pt-br", 1500), "$1.500")
			expect.equal(Text.money("en", 1234567), "$1,234,567")
			expect.equal(Text.money("pt-br", 100), "$100")
			expect.equal(Text.money("pt-br", -250000), "-$250.000")
		end)
	end)

	t.describe("pontos", function()
		-- Tanto faz o ponto chegar antes ou depois do on().
		t.test("publica o ponto para o cliente e atualiza na hora", function()
			local w = world()
			local before = w.markers.add("loja-venda-1", "venda", { titulo = "Zé" })
			w.api.on("venda", { style = "npc", use = print })
			local after = w.markers.add("loja-venda-2", "venda")
			expect.equal(pointOf(before).title, "Zé")
			expect.equal(pointOf(after).style, "npc")
			w.markers.set(before, "titulo", "Maria")
			expect.equal(pointOf(before).title, "Maria")
		end)

		t.test("view muda o texto e desliga; refresh publica o que não é campo", function()
			local w = world()
			local price, on = 10, true
			w.api.on("venda", {
				style = "botao",
				label = true,
				use = print,
				view = function(fields)
					return { args = { item = fields.produto, price = price }, active = on }
				end,
			})
			local marker = w.markers.add("loja-venda-1", "venda", { produto = "agua" })
			expect.deepEqual(pointOf(marker).args, { item = "agua", price = 10 })
			expect.truthy(pointOf(marker).active)
			expect.truthy(pointOf(marker).label)
			price, on = 12, false
			expect.equal(pointOf(marker).args.price, 10)
			w.api.refresh("venda")
			expect.equal(pointOf(marker).args.price, 12)
			expect.falsy(pointOf(marker).active)
			expect.truthy(Rules.checkSpec({ use = print, view = 1 }))
		end)

		t.test("ponto de outro tipo fica quieto", function()
			local w = shop()
			local other = w.markers.add("loja-entrega-1", "entrega")
			expect.equal(other.part:FindFirstChild(Rules.HOLDER), nil)
			expect.equal(w.service.use(w.player, "loja-entrega-1"), nil)
		end)

		t.test("on repetido ou errado acusa o módulo", function()
			local w = shop()
			expect.falsy((pcall(w.api.on, "venda", { use = print })))
			expect.falsy((pcall(w.api.on, "outro", {} :: any)))
		end)
	end)

	t.describe("usar", function()
		t.test("abre o menu e aceita a opção oferecida", function()
			local w, _, chosen = shop()
			expect.equal(w.net:invoke("Use", w.player, "loja-venda-1").menu.title, "Loja")
			local reply = w.net:invoke("Choose", w.player, "loja-venda-1", "agua")
			expect.equal(reply.notice, "Comprado!")
			expect.falsy(reply.close)
			expect.deepEqual(chosen, { "agua" })
			expect.truthy(w.service.menuOf(w.player))
		end)

		t.test("de longe é recusado, ao abrir e ao escolher", function()
			local w, _, chosen = shop()
			w.guard.far[w.player] = true
			local reply = w.service.use(w.player, "loja-venda-1") :: any
			expect.equal(reply.notice, "core.interact.far")
			expect.equal(reply.menu, nil)
			w.guard.far[w.player] = nil
			w.service.use(w.player, "loja-venda-1")
			w.guard.far[w.player] = true
			reply = w.service.choose(w.player, "loja-venda-1", "agua") :: any
			expect.equal(reply.notice, "core.interact.far")
			expect.truthy(reply.close)
			expect.deepEqual(chosen, {})
		end)

		t.test("avisa que o jogador usou um ponto, só quando a ação vale", function()
			local w = shop()
			local count = 0
			w.api.used:Connect(function()
				count += 1
			end)
			w.guard.far[w.player] = true
			w.service.use(w.player, "loja-venda-1")
			w.guard.far[w.player] = nil
			w.service.use(w.player, "loja-venda-1")
			w.service.choose(w.player, "loja-venda-1", "agua")
			w.service.choose(w.player, "loja-venda-1", "ouro")
			task.wait()
			expect.equal(count, 2)
		end)

		-- O cliente não inventa: sem menu aberto, opção que não existe ou apagada.
		t.test("só vale opção que o servidor ofereceu", function()
			local w, _, chosen = shop()
			w.service.choose(w.player, "loja-venda-1", "agua")
			w.service.use(w.player, "loja-venda-1")
			w.service.choose(w.player, "loja-venda-1", "ouro")
			w.service.choose(w.player, "loja-venda-1", "bolo")
			w.service.choose(w.player, "loja-venda-2", "agua")
			expect.deepEqual(chosen, {})
		end)

		t.test("ponto desligado não abre", function()
			local w, marker = shop()
			w.markers.set(marker, "ativo", false)
			expect.equal((w.service.use(w.player, "loja-venda-1") :: any).notice, "core.interact.off")
		end)

		-- Mudou o preço com o menu aberto: fecha, para ninguém pagar o valor antigo.
		t.test("mudar um campo fecha o menu de quem está nele", function()
			local w, marker, chosen = shop()
			w.service.use(w.player, "loja-venda-1")
			w.markers.set(marker, "preco", 99)
			expect.deepEqual(w.net.fired, { { "Closed", w.player, "loja-venda-1", "core.interact.changed" } })
			expect.truthy((w.service.choose(w.player, "loja-venda-1", "agua") :: any).close)
			expect.deepEqual(chosen, {})
		end)

		t.test("tirar o ponto do mapa fecha o menu e o ponto some", function()
			local w, marker = shop()
			w.service.use(w.player, "loja-venda-1")
			w.markers.remove(marker)
			expect.equal(w.service.menuOf(w.player), nil)
			expect.equal(marker.part:FindFirstChild(Rules.HOLDER), nil)
			expect.equal(w.service.use(w.player, "loja-venda-1"), nil)
		end)

		-- "Segure E" por 10 s: a segunda ação não pode vir antes disso, nem em outro ponto.
		t.test("segurar: respeita o tempo entre duas ações", function()
			local uses = 0
			local w = shop({
				style = "botao",
				hold = 10,
				use = function(): any
					uses += 1
					return "ok"
				end,
			})
			w.markers.add("loja-venda-2", "venda")
			w.service.use(w.player, "loja-venda-1")
			w.service.use(w.player, "loja-venda-2")
			expect.equal(uses, 1)
			w.guard.now = 10
			w.service.use(w.player, "loja-venda-2")
			expect.equal(uses, 2)
		end)

		t.test("nil fecha o menu; erro no módulo vira aviso", function()
			local w = shop({
				choose = function(_: any, _: any, id: string): any
					return if id == "agua" then nil else MENU
				end,
			})
			w.service.use(w.player, "loja-venda-1")
			expect.truthy((w.service.choose(w.player, "loja-venda-1", "agua") :: any).close)
			expect.equal(w.service.menuOf(w.player), nil)
			local broken = shop({
				use = function(): any
					error("opa")
				end,
			})
			local reply = broken.service.use(broken.player, "loja-venda-1") :: any
			expect.equal(reply.notice, "core.interact.error")
		end)

		-- Dois cliques seguidos com o módulo ainda respondendo contam uma vez só.
		t.test("clique repetido enquanto o módulo responde não conta", function()
			local thread: thread? = nil
			local calls = 0
			local w = shop({
				choose = function(): any
					calls += 1
					thread = coroutine.running()
					coroutine.yield()
					return "ok"
				end,
			})
			w.service.use(w.player, "loja-venda-1")
			task.spawn(w.service.choose, w.player, "loja-venda-1", "agua")
			w.service.choose(w.player, "loja-venda-1", "agua")
			expect.equal(calls, 1)
			task.spawn(thread :: thread)
			task.spawn(w.service.choose, w.player, "loja-venda-1", "agua")
			expect.equal(calls, 2)
			task.spawn(thread :: thread)
		end)

		t.test("dirigindo não usa, a não ser que o módulo deixe", function()
			local w = world()
			w.api.on("venda", {
				style = "circulo",
				use = function(): any
					return MENU
				end,
			})
			w.api.on("posto", {
				style = "circulo",
				vehicle = true,
				use = function(): any
					return MENU
				end,
			})
			w.markers.add("a", "venda")
			w.markers.add("b", "posto")
			local seat = Instance.new("VehicleSeat")
			local humanoid = { Health = 100, SeatPart = seat }
			w.player.Character = {
				FindFirstChildOfClass = function(): any
					return humanoid
				end,
			}
			expect.equal((w.service.use(w.player, "a") :: any).notice, "core.interact.driving")
			expect.truthy((w.service.use(w.player, "b") :: any).menu)
			humanoid.Health = 0
			expect.equal((w.service.use(w.player, "b") :: any).notice, "core.interact.dead")
		end)
	end)
end
