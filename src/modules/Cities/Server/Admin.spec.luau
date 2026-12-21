--!strict
-- Ferramentas da staff para as cidades: estado guardado (lista, bloqueio, manutenção,
-- whitelist), manutenção no Lobby e na Cidade, cidade bloqueada e apagada, e temporadas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local CityServer = require(script.Parent.CityServer)
local Lobby = require(script.Parent.Lobby)
local Registry = require(script.Parent.Registry)
local State = require(script.Parent.State)

return function(t)
	local expect = t.expect
	local Clock = require(ServerStorage.Tests.Mocks.Clock)
	local FakeDataStoreService = require(ServerStorage.Tests.Mocks.DataStoreService)
	local FakeMemoryStoreService = require(ServerStorage.Tests.Mocks.MemoryStoreService)
	local Rules = require(ReplicatedStorage.Modules.Cities.Rules)

	local CONFIG = {
		cities = {
			{ id = "geral-1", kind = "general" },
			{ id = "vip-1", kind = "vip" },
		},
		maxPlayers = 3,
		experiencedHours = 50,
		heartbeatSeconds = 5,
		offlineAfterSeconds = 20,
		lobbyRefreshSeconds = 3,
		queueMinutes = 10,
		ticketSeconds = 60,
		restartHours = 0,
		restartWarnings = { 600, 300, 60 },
		restartLockSeconds = 60,
		maintenanceKickSeconds = 60,
	}

	local silent = { info = function() end, warn = function() end }
	local NORMAL = { hours = 0, vip = false, bypass = false, access = false }
	local STAFF = { hours = 0, vip = false, bypass = true, access = true }

	local function player(name: string, userId: number): any
		return { Name = name, UserId = userId }
	end

	local function world()
		local clock = Clock.new(1000)
		local memory = FakeMemoryStoreService.new(clock.now)
		local stores = FakeDataStoreService.new(clock.now)
		local function registry(): any
			return Registry.new({ memory = memory, store = stores:GetDataStore("Cidades"), clock = clock.now })
		end
		local w = {
			clock = clock,
			stores = stores,
			registry = registry,
			state = Rules.state(nil, CONFIG.cities),
			facts = {} :: { [any]: any },
			published = 0,
			sentBack = {} :: { any },
			announced = {} :: { any },
			teleported = {} :: { any },
			pushed = {} :: { [any]: any },
			lobbyPlayers = {} :: { any },
			cityPlayers = {} :: { any },
		}
		local function facts(who: any): any
			return w.facts[who] or NORMAL
		end
		local function currentState(): any
			return w.state
		end
		w.store = State.new({
			registry = registry(),
			configCities = function()
				return CONFIG.cities
			end,
			publish = function()
				w.published += 1
			end,
			log = silent,
		})
		w.lobby = Lobby.new({
			registry = registry(),
			config = CONFIG,
			now = clock.now,
			players = function()
				return w.lobbyPlayers
			end,
			facts = facts,
			state = currentState,
			teleport = function(who: any, cityId: string): (boolean, string?)
				table.insert(w.teleported, { player = who, city = cityId })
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
			state = currentState,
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
			global = function() end,
			log = silent,
			serverId = "guid-1",
			newId = function(): string
				return "guid-2"
			end,
			announce = function(key: string, args: any, seconds: number?)
				table.insert(w.announced, { key = key, time = args and args.time, seconds = seconds })
			end,
			setLocked = function() end,
			migrate = function() end,
			redirect = function() end,
		})
		return w
	end

	t.describe("Cities admin", function()
		t.test("estado: sem lista no banco vale a do painel; entradas erradas ficam de fora", function()
			local fresh = Rules.state(nil, CONFIG.cities)
			expect.equal(fresh.stored, false)
			expect.equal(#fresh.cities, 2)
			expect.equal(fresh.maintenance, nil)
			expect.deepEqual(Rules.pack(fresh), { whitelist = {} })
			local saved = Rules.state({
				cities = { { id = "geral-2", kind = "general", locked = true }, { id = "X", kind = "vip" } },
				maintenance = "",
				whitelist = { ["10"] = "Ana", abc = "x", ["11"] = 5 },
			}, CONFIG.cities)
			expect.equal(saved.stored, true)
			expect.deepEqual(saved.cities, { { id = "geral-2", kind = "general", locked = true } })
			expect.equal(saved.maintenance, nil)
			expect.deepEqual(saved.whitelist, { ["10"] = "Ana" })
		end)

		t.test("requisito: manutenção e bloqueio só deixam staff e whitelist", function()
			local geral = { id = "geral-1", kind = "general" }
			local locked = { id = "geral-2", kind = "general", locked = true }
			expect.equal(Rules.requirement(geral, NORMAL, 50, true), "cities.need.maintenance")
			expect.equal(Rules.requirement(geral, STAFF, 50, true), nil)
			expect.equal(Rules.requirement(locked, NORMAL, 50, false), "cities.need.unlocked")
			local whitelisted = { hours = 0, vip = false, bypass = false, access = true }
			expect.equal(Rules.requirement(locked, whitelisted, 50, false), nil)
			-- A whitelist não pula o requisito do tipo da cidade.
			expect.equal(Rules.requirement({ id = "vip-1", kind = "vip" }, whitelisted, 50, true), "cities.need.vip")
			expect.equal(Rules.requirement(geral, NORMAL, 50, false), nil)
		end)

		t.test("confirmação do reset: mesma cidade, até 60 s", function()
			expect.equal(Rules.confirmed(nil, "geral-1", 100, 60), false)
			expect.equal(Rules.confirmed({ city = "geral-1", at = 50 }, "geral-1", 100, 60), true)
			expect.equal(Rules.confirmed({ city = "geral-1", at = 30 }, "geral-1", 100, 60), false)
			expect.equal(Rules.confirmed({ city = "vip-1", at = 90 }, "geral-1", 100, 60), false)
		end)

		t.test("mudar o estado grava no banco, avisa os outros e outro servidor lê", function()
			local w = world()
			local ok = w.store.updateAsync(function(current: any)
				table.insert(current.cities, { id = "geral-2", kind = "general" })
				current.stored = true
				current.whitelist["10"] = "Ana"
				return current
			end)
			expect.truthy(ok)
			expect.equal(w.published, 1)
			expect.truthy(w.store.find("geral-2"))
			expect.truthy(w.store.whitelisted(10))
			local other = State.new({
				registry = w.registry(),
				configCities = function()
					return CONFIG.cities
				end,
				log = silent,
			})
			expect.equal(other.find("geral-2"), nil)
			expect.truthy(other.refreshAsync())
			expect.equal(#other.cities(), 3)
			-- Recusa: nada muda e o motivo volta.
			local refused, reason = w.store.updateAsync(function()
				return nil, "cities.err.exists"
			end)
			expect.equal(refused, false)
			expect.equal(reason, "cities.err.exists")
			expect.equal(w.published, 1)
		end)

		t.test("temporadas: começa na 1 e o reset passa para a próxima", function()
			local w = world()
			local registry = w.registry()
			expect.equal(registry.seasonAsync("geral-1"), 1)
			expect.equal(registry.nextSeasonAsync("geral-1"), 2)
			expect.equal(registry.nextSeasonAsync("geral-1"), 3)
			expect.equal(w.stores:peek("Cidades", "temporada:geral-1"), 3)
			expect.equal(registry.seasonAsync("vip-1"), 1)
		end)

		t.test("Lobby em manutenção: só staff e whitelist entram, e a fila esvazia", function()
			local w = world()
			local ana, staff = player("Ana", 1), player("Staff", 2)
			w.facts[staff] = STAFF
			w.lobbyPlayers = { ana, staff }
			-- Ana entrou na fila antes da manutenção.
			w.city.beatAsync()
			w.cityPlayers = { player("A", 11), player("B", 12), player("C", 13) }
			w.city.beatAsync()
			w.lobby.refreshAsync()
			expect.equal(w.lobby.joinAsync(ana, "geral-1"), "queued")
			w.state = Rules.state({ maintenance = Rules.MAINTENANCE_DEFAULT }, CONFIG.cities)
			w.lobby.refreshAsync()
			expect.equal(w.lobby.waiting[ana], nil)
			expect.equal(w.pushed[ana].maintenance, "cities.maintenance.default")
			expect.equal(w.pushed[ana].cities[1].blocked, "cities.need.maintenance")
			expect.equal(w.lobby.joinAsync(ana, "geral-1"), "blocked")
			expect.equal(w.lobby.joinAsync(staff, "geral-1"), "queued")
		end)

		t.test("Cidade em manutenção: aviso, e depois quem não tem acesso vai ao Lobby", function()
			local w = world()
			local ana, staff = player("Ana", 1), player("Staff", 2)
			w.facts[staff] = STAFF
			w.cityPlayers = { ana, staff }
			w.city.sweep()
			expect.equal(#w.announced, 0)
			w.state = Rules.state({ maintenance = "Atualização" }, CONFIG.cities)
			w.city.sweep()
			expect.equal(w.announced[1].key, "cities.maintenance.warn")
			expect.equal(w.announced[1].time, 60)
			w.clock.advance(59)
			w.city.sweep()
			expect.equal(#w.sentBack, 0)
			w.clock.advance(1)
			w.city.sweep()
			w.city.sweep()
			expect.deepEqual(w.sentBack, { { player = ana, notice = "cities.need.maintenance" } })
			-- Quem chega durante a manutenção sem acesso volta na hora.
			local bia = player("Bia", 3)
			w.city.arrived(bia)
			expect.equal(w.sentBack[2].player, bia)
			-- Desligou: começa do zero na próxima.
			w.state = Rules.state(nil, CONFIG.cities)
			w.city.sweep()
			expect.equal(w.city.closingAt, nil)
		end)

		t.test("cidade bloqueada: quem chega sem acesso volta; quem veio no restart fica", function()
			local w = world()
			w.state = Rules.state({ cities = { { id = "geral-1", kind = "general", locked = true } } }, CONFIG.cities)
			local ana, bia = player("Ana", 1), player("Bia", 2)
			w.city.arrived(ana)
			expect.deepEqual(w.sentBack, { { player = ana, notice = "cities.need.unlocked" } })
			w.city.arrived(bia, true)
			expect.equal(#w.sentBack, 1)
		end)

		t.test("cidade apagada: todos voltam ao Lobby e ela sai do registro", function()
			local w = world()
			local ana = player("Ana", 1)
			w.cityPlayers = { ana }
			w.city.beatAsync()
			expect.truthy(w.registry().readAllAsync()["geral-1"])
			w.state = Rules.state({ cities = { { id = "vip-1", kind = "vip" } } }, CONFIG.cities)
			w.city.sweep()
			expect.deepEqual(w.sentBack, { { player = ana, notice = "cities.notice.deleted" } })
			expect.equal(w.registry().readAllAsync()["geral-1"], nil)
			w.city.beatAsync()
			expect.equal(w.registry().readAllAsync()["geral-1"], nil)
			w.city.arrived(player("Bia", 2))
			expect.equal(w.sentBack[2].notice, "cities.notice.deleted")
			-- No Lobby, quem esperava pela cidade apagada sai da fila.
			w.lobby.waiting[ana] = { city = "geral-1", renewedAt = w.clock.now() }
			w.lobbyPlayers = { ana }
			w.lobby.refreshAsync()
			expect.equal(w.lobby.waiting[ana], nil)
		end)
	end)
end
