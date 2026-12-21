--!strict
-- Restart da cidade: avisos aos 10, 5 e 1 min, bloqueio no último minuto, troca do GUID no
-- registro, migração, servidor antigo redirecionando e /city restart.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local CityServer = require(script.Parent.CityServer)
local Registry = require(script.Parent.Registry)

return function(t)
	local expect = t.expect
	local Clock = require(ServerStorage.Tests.Mocks.Clock)
	local FakeDataStoreService = require(ServerStorage.Tests.Mocks.DataStoreService)
	local FakeMemoryStoreService = require(ServerStorage.Tests.Mocks.MemoryStoreService)
	local Rules = require(ReplicatedStorage.Modules.Cities.Rules)

	local CONFIG = {
		cities = { { id = "geral-1", kind = "general" } },
		maxPlayers = 50,
		experiencedHours = 50,
		heartbeatSeconds = 5,
		offlineAfterSeconds = 20,
		queueMinutes = 10,
		ticketSeconds = 60,
		restartHours = 3,
		restartWarnings = { 600, 300, 60 },
		restartLockSeconds = 60,
	}

	local silent = { info = function() end, warn = function() end }

	local function setup()
		local clock = Clock.new(1000)
		local memory = FakeMemoryStoreService.new(clock.now)
		local stores = FakeDataStoreService.new(clock.now)
		local ids = 0
		local function registry(): any
			return Registry.new({
				memory = memory,
				store = stores:GetDataStore("Cidades"),
				clock = clock.now,
				newId = function(): string
					ids += 1
					return `guid-{ids}`
				end,
			})
		end
		local lobbyRegistry = registry()
		local first = lobbyRegistry.reservedIdAsync("geral-1") -- o Lobby criou a cidade: guid-1
		local w = {
			clock = clock,
			stores = stores,
			registry = registry,
			state = Rules.state(nil, CONFIG.cities),
			lobbyRegistry = lobbyRegistry,
			announced = {} :: { any },
			locks = {} :: { boolean },
			migratedTo = nil :: string?,
			redirected = {} :: { any },
			players = { { Name = "Ana", UserId = 1 }, { Name = "Bia", UserId = 2 } },
		}
		w.city = CityServer.new({
			registry = registry(),
			config = CONFIG,
			state = function()
				return w.state
			end,
			now = clock.now,
			players = function()
				return w.players
			end,
			jobId = "job-1",
			cityId = "geral-1",
			facts = function()
				return { hours = 0, vip = false, bypass = false }
			end,
			toLobby = function() end,
			global = function() end,
			log = silent,
			serverId = first :: string,
			newId = function(): string
				return "guid-novo"
			end,
			announce = function(key: string, args: any, seconds: number?)
				table.insert(w.announced, { key = key, time = args and args.time, seconds = seconds })
			end,
			setLocked = function(on: boolean)
				table.insert(w.locks, on)
			end,
			migrate = function(serverId: string)
				w.migratedTo = serverId
			end,
			redirect = function(player: any, serverId: string)
				table.insert(w.redirected, { player = player, to = serverId })
			end,
		})
		return w
	end

	t.describe("Cities restart", function()
		t.test("regras: um aviso por vez, e o manual pula os avisos maiores", function()
			local warned = {}
			expect.equal(Rules.dueWarning({ 600, 300, 60 }, 700, warned), false)
			expect.equal(Rules.dueWarning({ 600, 300, 60 }, 590, warned), true)
			expect.equal(Rules.dueWarning({ 600, 300, 60 }, 580, warned), false)
			-- Vários vencidos juntos (servidor travou): um aviso só.
			expect.equal(Rules.dueWarning({ 600, 300, 60 }, 30, warned), true)
			expect.deepEqual(warned, { [600] = true, [300] = true, [60] = true })
			expect.deepEqual(Rules.skipWarnings({ 600, 300, 60 }, 120), { [600] = true, [300] = true })
			expect.deepEqual(Rules.warnings({ 600, "x", -5, 60 }), { 600, 60 })
			expect.deepEqual(Rules.warnings("errado"), {})
		end)

		t.test("3 h depois de abrir: avisos aos 10, 5 e 1 min, bloqueio e troca do GUID", function()
			local w = setup()
			expect.equal(w.city.restartIn(), 3 * 3600)
			w.clock.advance(3 * 3600 - 601)
			w.city.tickRestart()
			expect.equal(#w.announced, 0)
			w.clock.advance(1)
			w.city.tickRestart()
			expect.equal(w.announced[1].key, "cities.restart.warn")
			expect.equal(w.announced[1].time, 600)
			w.clock.advance(300)
			w.city.tickRestart()
			expect.equal(w.announced[2].time, 300)
			expect.equal(#w.locks, 0)
			w.clock.advance(240)
			w.city.tickRestart()
			expect.equal(w.announced[3].time, 60)
			expect.deepEqual(w.locks, { true })
			expect.equal(w.city.locked, true)
			w.clock.advance(60)
			w.city.tickRestart()
			-- Troca: o registro aponta para o servidor novo, com o caminho de volta.
			expect.equal(w.migratedTo, "guid-novo")
			expect.equal(w.registry().currentIdAsync("geral-1"), "guid-novo")
			expect.equal(w.stores:peek("Cidades", "servidor:guid-novo"), "geral-1")
			expect.equal(w.city.stale, "guid-novo")
			-- O antigo não avisa mais que está vivo e manda quem chega para o novo.
			w.city.beatAsync()
			expect.equal(w.registry().readAllAsync()["geral-1"], nil)
			local caio = { Name = "Caio", UserId = 3 }
			w.city.arrived(caio)
			expect.deepEqual(w.redirected, { { player = caio, to = "guid-novo" } })
			-- Mais passos do relógio não migram de novo.
			w.migratedTo = nil
			w.city.tickRestart()
			expect.equal(w.migratedTo, nil)
		end)

		t.test("o Lobby passa a usar o GUID novo (o cache dura pouco)", function()
			local w = setup()
			w.city.migrateAsync()
			expect.equal(w.lobbyRegistry.reservedIdAsync("geral-1"), "guid-1") -- ainda no cache
			w.clock.advance(Registry.CACHE_SECONDS + 1)
			expect.equal(w.lobbyRegistry.reservedIdAsync("geral-1"), "guid-novo")
		end)

		t.test("/city restart: avisa já e pula os avisos maiores", function()
			local w = setup()
			w.city.schedule(60)
			expect.equal(#w.announced, 1)
			expect.equal(w.announced[1].time, 60)
			w.clock.advance(10)
			w.city.tickRestart()
			expect.equal(#w.announced, 1)
			expect.deepEqual(w.locks, { true })
			w.clock.advance(50)
			w.city.tickRestart()
			expect.equal(w.migratedTo, "guid-novo")
		end)

		t.test("outro servidor já trocou: fica o GUID dele, sem trocar de novo", function()
			local w = setup()
			w.registry().rotateAsync("geral-1", "guid-1", "guid-outro")
			w.city.migrateAsync()
			expect.equal(w.migratedTo, "guid-outro")
			expect.equal(w.registry().currentIdAsync("geral-1"), "guid-outro")
		end)

		t.test("servidor antigo que abriu de novo vira só redirecionador", function()
			local w = setup()
			w.registry().rotateAsync("geral-1", "guid-1", "guid-atual")
			w.city.checkStaleAsync()
			expect.equal(w.city.stale, "guid-atual")
			w.city.beatAsync()
			expect.equal(w.registry().readAllAsync()["geral-1"], nil)
			w.city.arrived({ Name = "Ana", UserId = 1 })
			expect.equal(w.redirected[1].to, "guid-atual")
		end)

		t.test("sem restart automático com restartHours = 0", function()
			local w = setup()
			local config = table.clone(CONFIG)
			config.restartHours = 0
			local city = CityServer.new({
				registry = w.registry(),
				config = config,
				state = function()
					return w.state
				end,
				now = w.clock.now,
				players = function()
					return {}
				end,
				jobId = "job-2",
				cityId = "geral-1",
				facts = function() end,
				toLobby = function() end,
				global = function() end,
				log = silent,
				serverId = "guid-1",
				newId = function(): string
					return "x"
				end,
				announce = function() end,
				setLocked = function() end,
				migrate = function()
					error("não devia migrar")
				end,
				redirect = function() end,
			} :: any)
			expect.equal(city.restartIn(), nil)
			w.clock.advance(10 * 3600)
			city.tickRestart()
		end)
	end)
end
