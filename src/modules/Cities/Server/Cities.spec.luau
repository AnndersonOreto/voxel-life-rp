--!strict
-- Testes do Lobby e da Cidade juntos, com MemoryStore e DataStore falsos: servidor
-- reservado único, entrar direto, fila com VIP na frente, chamada da fila, requisitos,
-- cidade cheia no teleporte e horas globais.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local CityServer = require(script.Parent.CityServer)
local Lobby = require(script.Parent.Lobby)
local Registry = require(script.Parent.Registry)
local Rules = require(ReplicatedStorage.Modules.Cities.Rules)

return function(t)
	local expect = t.expect
	local Clock = require(ServerStorage.Tests.Mocks.Clock)
	local FakeDataStoreService = require(ServerStorage.Tests.Mocks.DataStoreService)
	local FakeMemoryStoreService = require(ServerStorage.Tests.Mocks.MemoryStoreService)

	local CONFIG = {
		cities = {
			{ id = "geral-1", kind = "general" },
			{ id = "experientes-1", kind = "experienced" },
			{ id = "vip-1", kind = "vip" },
		},
		maxPlayers = 3,
		experiencedHours = 50,
		heartbeatSeconds = 5,
		offlineAfterSeconds = 20,
		lobbyRefreshSeconds = 3,
		queueMinutes = 10,
		ticketSeconds = 60,
	}

	local silent = { info = function() end, warn = function() end }

	local function player(name: string, userId: number): any
		return { Name = name, UserId = userId }
	end

	-- Um "mundo": serviços falsos compartilhados por um Lobby e uma Cidade.
	local function world()
		local clock = Clock.new(1000)
		local memory = FakeMemoryStoreService.new(clock.now)
		local stores = FakeDataStoreService.new(clock.now)
		local ids = 0
		local function registry()
			return Registry.new({
				memory = memory,
				store = stores:GetDataStore("Cidades"),
				newId = function(): string
					ids += 1
					return `guid-{ids}`
				end,
			})
		end
		local w = {
			clock = clock,
			stores = stores,
			registry = registry,
			state = Rules.state(nil, CONFIG.cities),
			facts = {} :: { [any]: any },
			teleported = {} :: { any },
			pushed = {} :: { [any]: any },
			lobbyPlayers = {} :: { any },
			cityPlayers = {} :: { any },
			sentBack = {} :: { any },
			saved = {} :: { [any]: any },
		}
		local function facts(who: any): any
			return w.facts[who] or { hours = 0, vip = false, bypass = false }
		end
		w.lobby = Lobby.new({
			registry = registry(),
			config = CONFIG,
			state = function()
				return w.state
			end,
			now = clock.now,
			players = function()
				return w.lobbyPlayers
			end,
			facts = facts,
			teleport = function(who: any, cityId: string, reservedId: string): (boolean, string?)
				table.insert(w.teleported, { player = who, city = cityId, reserved = reservedId })
				return true, nil
			end,
			push = function(who: any, payload: any)
				w.pushed[who] = payload
			end,
			text = function(_who: any, key: string): string
				return key
			end,
			log = silent,
		})
		w.city = CityServer.new({
			registry = registry(),
			config = CONFIG,
			state = function()
				return w.state
			end,
			now = clock.now,
			players = function()
				return w.cityPlayers
			end,
			jobId = "job-1",
			cityId = "geral-1",
			facts = facts,
			toLobby = function(who: any, notice: string?)
				table.insert(w.sentBack, { player = who, notice = notice })
			end,
			global = function(who: any): any
				return w.saved[who]
			end,
			log = silent,
		})
		return w
	end

	local function viewOf(w: any, who: any, cityId: string): any
		for _, view in w.pushed[who].cities do
			if view.id == cityId then
				return view
			end
		end
		return nil
	end

	t.test("cidade desligada: vai direto e o servidor reservado é sempre o mesmo", function()
		local w = world()
		local ana = player("Ana", 1)
		local state = w.lobby.joinAsync(ana, "geral-1")
		expect.equal(state, "moving")
		expect.equal(w.teleported[1].city, "geral-1")
		expect.equal(w.teleported[1].reserved, "guid-1")
		-- Outro Lobby (outro servidor) acha o mesmo GUID, e a volta leva à cidade.
		expect.equal(w.registry().reservedIdAsync("geral-1"), "guid-1")
		expect.equal(w.stores:peek("Cidades", "servidor:guid-1"), "geral-1")
	end)

	t.test("cidade cheia: entra na fila, VIP na frente, e a posição aparece", function()
		local w = world()
		w.cityPlayers = { player("A", 11), player("B", 12), player("C", 13) }
		w.city.beatAsync()
		w.lobby.refreshAsync()
		local bia, vip = player("Bia", 2), player("Vip", 3)
		w.lobbyPlayers = { bia, vip }
		w.facts[vip] = { hours = 0, vip = true, bypass = false }
		expect.equal(w.lobby.joinAsync(bia, "geral-1"), "queued")
		w.clock.advance(1)
		expect.equal(w.lobby.joinAsync(vip, "geral-1"), "queued")
		expect.equal(#w.teleported, 0)
		w.city.beatAsync()
		w.lobby.refreshAsync()
		expect.equal(viewOf(w, vip, "geral-1").position, 1)
		expect.equal(viewOf(w, bia, "geral-1").position, 2)
		expect.equal(viewOf(w, bia, "geral-1").queueSize, 2)
	end)

	t.test("abre vaga: a cidade chama o primeiro e o Lobby teleporta", function()
		local w = world()
		w.cityPlayers = { player("A", 11), player("B", 12), player("C", 13) }
		w.city.beatAsync()
		w.lobby.refreshAsync()
		local bia, caio = player("Bia", 2), player("Caio", 4)
		w.lobbyPlayers = { bia, caio }
		w.lobby.joinAsync(bia, "geral-1")
		w.clock.advance(1)
		w.lobby.joinAsync(caio, "geral-1")
		table.remove(w.cityPlayers) -- alguém saiu da cidade
		w.city.beatAsync()
		expect.equal(w.city.pending[2], 1000 + 1 + CONFIG.ticketSeconds)
		w.lobby.refreshAsync()
		expect.equal(#w.teleported, 1)
		expect.equal(w.teleported[1].player, bia)
		expect.equal(viewOf(w, caio, "geral-1").position, 1)
		-- A vaga fica guardada para quem foi chamado: ninguém entra direto na frente.
		expect.equal(w.lobby.joinAsync(player("Duda", 5), "geral-1"), "queued")
	end)

	t.test("requisitos: horas para Experientes, VIP para a VIP, staff passa", function()
		local w = world()
		local novato, staff = player("Novato", 6), player("Staff", 7)
		w.facts[staff] = { hours = 0, vip = false, bypass = true }
		expect.equal(w.lobby.joinAsync(novato, "experientes-1"), "blocked")
		expect.equal(w.lobby.joinAsync(novato, "vip-1"), "blocked")
		expect.equal(w.lobby.joinAsync(staff, "vip-1"), "moving")
		expect.equal(w.lobby.joinAsync(novato, "praia-1"), "error")
	end)

	t.test("lotou no meio do teleporte: entra na fila sozinho", function()
		local w = world()
		local ana = player("Ana", 1)
		w.lobbyPlayers = { ana }
		w.lobby.joinAsync(ana, "geral-1")
		w.lobby.teleportFailed(ana, Enum.TeleportResult.GameFull, "cheio")
		expect.equal(w.lobby.waiting[ana].city, "geral-1")
		expect.equal(w.pushed[ana].notice, "cities.queue.full")
	end)

	t.test("quem sai do Lobby sai da fila; cidade desligada leva quem esperava direto", function()
		local w = world()
		w.cityPlayers = { player("A", 11), player("B", 12), player("C", 13) }
		w.city.beatAsync()
		w.lobby.refreshAsync()
		local bia, caio = player("Bia", 2), player("Caio", 4)
		w.lobbyPlayers = { bia, caio }
		w.lobby.joinAsync(bia, "geral-1")
		w.lobby.joinAsync(caio, "geral-1")
		w.lobby.removed(bia)
		w.city.beatAsync()
		expect.deepEqual(w.city.lastEntry.queue, { 4 })
		w.city.closeAsync()
		w.lobby.refreshAsync()
		expect.equal(#w.teleported, 1)
		expect.equal(w.teleported[1].player, caio)
	end)

	t.test("na chegada: quem não cumpre o requisito volta ao Lobby", function()
		local w = world()
		local vipCity = CityServer.new({
			registry = w.registry(),
			config = CONFIG,
			state = function()
				return w.state
			end,
			now = w.clock.now,
			players = function()
				return {}
			end,
			jobId = "job-2",
			cityId = "vip-1",
			facts = function(): any
				return { hours = 0, vip = false, bypass = false }
			end,
			toLobby = function(who: any, notice: string?)
				table.insert(w.sentBack, { player = who, notice = notice })
			end,
			global = function(): any
				return nil
			end,
			log = silent,
		})
		local ana = player("Ana", 1)
		vipCity.pending[1] = 9999
		vipCity.arrived(ana)
		expect.equal(vipCity.pending[1], nil)
		expect.deepEqual(w.sentBack, { { player = ana, notice = "cities.need.vip" } })
		w.city.arrived(ana)
		expect.equal(#w.sentBack, 1)
	end)

	t.test("horas globais somam o tempo na cidade", function()
		local w = world()
		local ana = player("Ana", 1)
		w.saved[ana] = { playSeconds = 100 }
		w.cityPlayers = { ana }
		w.city.count(ana)
		w.clock.advance(90)
		w.city.countAll()
		w.clock.advance(30)
		w.city.removed(ana)
		expect.equal(w.saved[ana].playSeconds, 220)
	end)

	t.test("ausente não soma horas globais", function()
		local w = world()
		local ana = player("Ana", 1)
		w.saved[ana] = { playSeconds = 0 }
		w.city.count(ana)
		w.clock.advance(60)
		w.city.pause(ana, true)
		w.clock.advance(500)
		w.city.count(ana)
		expect.equal(w.saved[ana].playSeconds, 60)
		w.city.pause(ana, false)
		w.clock.advance(5)
		w.city.removed(ana)
		expect.equal(w.saved[ana].playSeconds, 65)
	end)

	t.test("/queue skip põe o jogador na frente", function()
		local w = world()
		w.cityPlayers = { player("A", 11), player("B", 12), player("C", 13) }
		w.city.beatAsync()
		w.lobby.refreshAsync()
		local bia, caio = player("Bia", 2), player("Caio", 4)
		w.lobby.joinAsync(bia, "geral-1")
		w.clock.advance(1)
		w.lobby.joinAsync(caio, "geral-1")
		local registry = w.registry()
		expect.equal(registry.skipAsync({ "vip-1", "geral-1" }, 4, 600, 0), "geral-1")
		expect.equal(registry.skipAsync({ "geral-1" }, 99, 600, 0), nil)
		w.city.beatAsync()
		expect.deepEqual(w.city.lastEntry.queue, { 4, 2 })
	end)
end
