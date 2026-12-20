--!strict
-- Testes do serviço de dados com a ProfileStore em modo simulado (.Mock: nada vai
-- para o banco de verdade). O bloqueio entre dois servidores é da ProfileStore e é
-- conferido no play test da DEV; aqui ficam as regras do nosso lado.

local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local DataService = require(script.Parent)

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Signal = require(game:GetService("ReplicatedStorage").Shared.Core.Signal)
	local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore) :: any

	-- Lojas simuladas da ProfileStore (uma por nome, como no jogo).
	local mockStores: { [string]: any } = {}
	local function mockFactory(storeName: string): any
		local store = mockStores[storeName]
		if store == nil then
			store = ProfileStore.New(storeName).Mock
			mockStores[storeName] = store
		end
		return store
	end

	-- Um serviço de jogadores falso, com jogadores que registram o Kick.
	local function fakePlayers()
		local service = { PlayerAdded = Signal.new(), PlayerRemoving = Signal.new(), list = {} }
		function service.GetPlayers(): { any }
			return service.list
		end
		return service
	end

	local function newPlayer(): any
		local player = Helpers.fakePlayer({ UserId = math.random(1, 2 ^ 30), Name = "Teste" })
		player.kicked = nil :: string?
		function player.Kick(self: any, message: string)
			self.kicked = message
		end
		return player
	end

	-- Um "servidor": serviço novo, com a mesma loja simulada e a mesma cidade.
	local function server(cityId: string, stores: any?)
		local players = fakePlayers()
		local service = DataService.new({
			stores = stores or mockFactory,
			city = { id = cityId, season = 1 },
			players = players,
		})
		return service, players
	end

	local function join(_service: any, players: any, player: any)
		table.insert(players.list, player)
		players.PlayerAdded:Fire(player)
	end

	local function newCity(): string
		return `teste-{math.random(1, 2 ^ 30)}`
	end

	local DEMO = { version = 1, player = { coins = 0 }, global = { cash = 0 }, city = { treasury = 0 } }

	t.test("salva e volta com os dados no próximo servidor", function()
		local city = newCity()
		local player = newPlayer()
		local a, playersA = server(city)
		local demoA = a.forModule("Demo", DEMO)
		a.start()
		join(a, playersA, player)
		expect.truthy(demoA.waitForPlayer(player, 5), "os dados não carregaram")
		demoA.player(player).coins = 5
		demoA.global(player).cash = 2
		expect.truthy(a.releaseAsync(player), "a última gravação não terminou")
		a.close()

		local b, playersB = server(city)
		local demoB = b.forModule("Demo", DEMO)
		b.start()
		join(b, playersB, player)
		expect.truthy(demoB.waitForPlayer(player, 5), "os dados não carregaram no segundo servidor")
		expect.equal(demoB.player(player).coins, 5)
		expect.equal(demoB.global(player).cash, 2)
		b.close()
	end)

	t.test("dados por cidade: outra cidade começa do zero, o global segue", function()
		local player = newPlayer()
		local a, playersA = server(newCity())
		local demoA = a.forModule("Demo", DEMO)
		a.start()
		join(a, playersA, player)
		demoA.waitForPlayer(player, 5)
		demoA.player(player).coins = 9
		demoA.global(player).cash = 4
		a.close()

		local b, playersB = server(newCity())
		local demoB = b.forModule("Demo", DEMO)
		b.start()
		join(b, playersB, player)
		demoB.waitForPlayer(player, 5)
		expect.equal(demoB.player(player).coins, 0)
		expect.equal(demoB.global(player).cash, 4)
		b.close()
	end)

	t.test("migra os dados ao carregar com o esquema novo", function()
		local city = newCity()
		local player = newPlayer()
		local a, playersA = server(city)
		local v1 = a.forModule("Demo", { version = 1, player = { coins = 0 } })
		a.start()
		join(a, playersA, player)
		v1.waitForPlayer(player, 5)
		v1.player(player).coins = 3
		a.close()

		local b, playersB = server(city)
		local v2 = b.forModule("Demo", {
			version = 2,
			player = { cents = 0 },
			migrations = {
				[2] = function(section)
					section.cents = section.coins * 100
					section.coins = nil
					return section
				end,
			},
		})
		b.start()
		join(b, playersB, player)
		v2.waitForPlayer(player, 5)
		expect.deepEqual(v2.player(player), { cents = 300 })
		b.close()
	end)

	t.test("migração com erro: o módulo fica sem dados e nada se perde", function()
		local city = newCity()
		local player = newPlayer()
		local a, playersA = server(city)
		local v1 = a.forModule("Demo", { version = 1, player = { coins = 0 } })
		a.start()
		join(a, playersA, player)
		v1.waitForPlayer(player, 5)
		v1.player(player).coins = 3
		a.close()

		local b, playersB = server(city)
		local broken = b.forModule("Demo", {
			version = 2,
			player = { coins = 0 },
			migrations = {
				[2] = function()
					error("bug na migração")
				end,
			},
		})
		local other = b.forModule("Other", { version = 1, player = { ok = true } })
		b.start()
		join(b, playersB, player)
		broken.waitForPlayer(player, 5)
		expect.equal(broken.player(player), nil)
		expect.equal(other.player(player).ok, true)
		b.close()

		local c, playersC = server(city)
		local again = c.forModule("Demo", { version = 1, player = { coins = 0 } })
		c.start()
		join(c, playersC, player)
		again.waitForPlayer(player, 5)
		expect.equal(again.player(player).coins, 3)
		c.close()
	end)

	t.test("estado da cidade fica pronto e é da cidade", function()
		local a = server(newCity())
		local demo = a.forModule("Demo", DEMO)
		a.start()
		local ready = false
		demo.onCityReady(function()
			ready = true
		end)
		local limit = os.clock() + 5
		while not ready and os.clock() < limit do
			task.wait()
		end
		expect.truthy(ready, "o estado da cidade não carregou")
		expect.deepEqual(demo.city(), { treasury = 0 })
		a.close()
	end)

	t.test("sem conseguir abrir os dados, o jogador é desconectado", function()
		local failing = function(_storeName: string): any
			return {
				StartSessionAsync = function()
					return nil
				end,
			}
		end
		local a, players = server(newCity(), failing)
		local demo = a.forModule("Demo", DEMO)
		a.start({
			text = function(key: string)
				return `texto:{key}`
			end,
		})
		local player = newPlayer()
		join(a, players, player)
		task.wait()
		expect.equal(player.kicked, "texto:core.data.loadFailed")
		expect.falsy(demo.isReady(player))
		-- Fecha o "servidor": sem isso ele fica tentando abrir a cidade a cada 30 s.
		a.close()
	end)

	t.test("sessão tomada por outro servidor desconecta o jogador", function()
		local ended = Signal.new()
		local fakeProfile = {
			Data = {},
			OnSessionEnd = ended,
			OnAfterSave = Signal.new(),
			active = true,
		}
		function fakeProfile.IsActive(self: any)
			return self.active
		end
		function fakeProfile.AddUserId() end
		function fakeProfile.MessageHandler() end
		function fakeProfile.EndSession(self: any)
			self.active = false
			-- Como a ProfileStore: avisa a última gravação logo depois de fechar.
			task.defer(function()
				self.OnAfterSave:Fire()
			end)
		end
		local stores = function(_storeName: string): any
			return {
				StartSessionAsync = function()
					return fakeProfile
				end,
			}
		end
		local a, players = server(newCity(), stores)
		a.forModule("Demo", { version = 1, global = { cash = 0 } })
		a.start({
			text = function(key: string)
				return key
			end,
		})
		local player = newPlayer()
		join(a, players, player)
		task.wait()
		ended:Fire()
		task.wait()
		expect.equal(player.kicked, "core.data.sessionEnded")
		-- Fecha o "servidor": sem isso ele fica tentando abrir a cidade a cada 30 s.
		a.close()
	end)

	t.test("saída normal não desconecta nem reclama", function()
		local a, players = server(newCity())
		local demo = a.forModule("Demo", DEMO)
		a.start()
		local player = newPlayer()
		join(a, players, player)
		demo.waitForPlayer(player, 5)
		players.PlayerRemoving:Fire(player)
		task.wait(0.2)
		expect.equal(player.kicked, nil)
		expect.falsy(demo.isReady(player))
		a.close()
	end)

	t.test("módulo só usa os escopos que declarou", function()
		local a = server(newCity())
		local onlyGlobal = a.forModule("Demo", { version = 1, global = { cash = 0 } })
		local ok, problem = pcall(onlyGlobal.player, newPlayer())
		expect.falsy(ok)
		expect.contains(tostring(problem), "não declarou DataSchema.player")
	end)

	t.test("esquema inválido é recusado no registro", function()
		local a = server(newCity())
		local ok, problem = pcall(a.forModule, "Bad", { player = { when = DateTime.now() } })
		expect.falsy(ok)
		expect.contains(tostring(problem), "DateTime não pode ser salvo")
	end)

	t.describe("staff", function()
		t.test("inspect lê quem está offline, wipe zera", function()
			local city = newCity()
			local player = newPlayer()
			local a, players = server(city)
			local demo = a.forModule("Demo", DEMO)
			a.start()
			join(a, players, player)
			demo.waitForPlayer(player, 5)
			demo.player(player).coins = 8
			a.close()

			local seen = a.admin.inspectAsync("player", player.UserId)
			expect.equal(seen.data.modules.Demo.coins, 8)
			expect.falsy(seen.here)

			expect.truthy(a.admin.wipeAsync("player", player.UserId))
			local b, playersB = server(city)
			local demoB = b.forModule("Demo", DEMO)
			b.start()
			join(b, playersB, player)
			demoB.waitForPlayer(player, 5)
			expect.equal(demoB.player(player).coins, 0)
			b.close()
		end)

		t.test("wipe de quem está online aqui grava, solta e desconecta", function()
			local a, players = server(newCity())
			local demo = a.forModule("Demo", DEMO)
			a.start({
				text = function(key: string)
					return key
				end,
			})
			local player = newPlayer()
			join(a, players, player)
			demo.waitForPlayer(player, 5)
			demo.player(player).coins = 8
			local here = a.admin.inspectAsync("player", player.UserId)
			expect.truthy(here.here)
			expect.truthy(a.admin.wipeAsync("player", player.UserId))
			expect.equal(player.kicked, "core.data.wiped")
			local after = a.admin.inspectAsync("player", player.UserId)
			expect.deepEqual(after.data, {})
			a.close()
		end)

		t.test("não mexe no estado da cidade aberta aqui", function()
			local city = newCity()
			local a = server(city)
			local demo = a.forModule("Demo", DEMO)
			a.start()
			local ready = false
			demo.onCityReady(function()
				ready = true
			end)
			local limit = os.clock() + 5
			while not ready and os.clock() < limit do
				task.wait()
			end
			local ok, problem = a.admin.wipeAsync("city", nil, city, 1)
			expect.falsy(ok)
			expect.contains(problem, "manutenção")
			a.close()
		end)
	end)
end
