--!strict
-- Testes do anti-trapaça com o serviço de dados de verdade (ProfileStore em modo simulado).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local AntiCheat = require(script.Parent) :: any
local DataService = require(script.Parent.Parent.Data)
local GroupStore = require(script.Parent.Parent.Permissions.GroupStore)
local Permissions = require(script.Parent.Parent.Permissions) :: any

return function(t)
	local expect = t.expect
	local Net = require(ReplicatedStorage.Shared.Core.Net)
	local Signal = require(ReplicatedStorage.Shared.Core.Signal)
	local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore) :: any

	local mockStores: { [string]: any } = {}
	local function mockFactory(storeName: string): any
		local store = mockStores[storeName]
		if store == nil then
			store = ProfileStore.New(storeName).Mock
			mockStores[storeName] = store
		end
		return store
	end

	-- Um personagem de verdade fora do Workspace: Model com HumanoidRootPart e Humanoid.
	local function newPlayer(): any
		local character = Instance.new("Model")
		local root = Instance.new("Part")
		root.Name = "HumanoidRootPart"
		root.Anchored = true
		root.Parent = character
		Instance.new("Humanoid").Parent = character
		character.PrimaryPart = root
		return {
			Name = "Teste",
			UserId = math.random(1000, 2 ^ 30),
			Character = character,
			Kick = function() end,
			SetAttribute = function() end,
			GetAttribute = function() end,
		}
	end

	local function server()
		local players = { PlayerAdded = Signal.new(), PlayerRemoving = Signal.new(), list = {} }
		function players.GetPlayers(): { any }
			return players.list
		end
		local now = 0
		local data = DataService.new({
			stores = mockFactory,
			city = { id = `ac-{math.random(1, 2 ^ 30)}`, season = 1 },
			players = players,
		})
		local perms = Permissions.new({ data = data, groupStore = GroupStore.memory(), players = players, owners = {} })
		local ac = AntiCheat.new({
			data = data,
			permissions = perms,
			players = players,
			city = "teste",
			monitor = false,
			monotonic = function()
				return now
			end,
		})
		local guard = ac.forModule("Loja")
		perms.start()
		ac.start()
		data.start()
		local world = { data = data, perms = perms, ac = ac, guard = guard, players = players }
		function world.advance(by: number)
			now += by
		end
		function world.join(player: any)
			table.insert(players.list, player)
			players.PlayerAdded:Fire(player)
			local limit = os.clock() + 5
			while not (data.sessions[player] and data.sessions[player].ready) and os.clock() < limit do
				task.wait()
			end
			task.wait()
		end
		function world.move(player: any, position: Vector3, by: number)
			now += by
			player.Character.HumanoidRootPart.CFrame = CFrame.new(position)
			ac.sampleNow(player)
		end
		function world.close()
			ac.stop()
			perms.stop()
			data.close()
		end
		return world
	end

	t.test("remote recusado vira sinalização, e excesso vira spam", function()
		local w = server()
		local player = newPlayer()
		w.join(player)
		Net.Rejected:Fire(player, "Hello", "RequestGreeting", "rateLimit")
		Net.Rejected:Fire(player, "Hello", "RequestGreeting", "rateLimit")
		Net.Rejected:Fire(player, "Hello", "Greeted", "serverOnly")
		local flags = w.ac.admin.flagsOf(player)
		expect.equal(#flags, 2)
		expect.equal(flags[1].kind, "spam")
		expect.equal(flags[1].count, 2)
		expect.equal(flags[2].kind, "remote")
		expect.equal(flags[2].module, "Hello")
		w.close()
	end)

	t.test("sinalização antes dos dados carregarem vai para o perfil depois", function()
		local w = server()
		local player = newPlayer()
		w.ac.flag(player, "money", "saldo negativo")
		w.join(player)
		-- espera os dados chegarem (com o servidor ocupado, demora mais)
		local limite = os.clock() + 5
		local profile
		repeat
			task.wait(0.1)
			local session = w.data.sessions[player]
			profile = session and session.profiles.global
		until profile or os.clock() > limite
		task.wait(0.1)
		local section = profile.Data.modules.AntiCheat
		expect.equal(#section.flags, 1)
		expect.equal(section.flags[1].kind, "money")
		w.close()
	end)

	t.test("guarda de distância sinaliza quem está longe", function()
		local w = server()
		local player = newPlayer()
		w.join(player)
		player.Character.HumanoidRootPart.CFrame = CFrame.new(0, 0, 0)
		expect.truthy(w.guard.near(player, Vector3.new(5, 0, 0), 10))
		expect.falsy(w.guard.near(player, Vector3.new(50, 0, 0), 10))
		local flags = w.ac.admin.flagsOf(player)
		expect.equal(flags[1].kind, "distance")
		expect.equal(flags[1].module, "Loja")
		w.close()
	end)

	t.test("cooldown por jogador e por ação", function()
		local w = server()
		local a, b = newPlayer(), newPlayer()
		expect.truthy(w.guard.cooldown(a, "comprar", 2))
		expect.falsy(w.guard.cooldown(a, "comprar", 2))
		expect.truthy(w.guard.cooldown(b, "comprar", 2))
		expect.truthy(w.guard.cooldown(a, "vender", 2))
		w.advance(2.1)
		expect.truthy(w.guard.cooldown(a, "comprar", 2))
		expect.equal(#w.ac.admin.flagsOf(a), 0)
		w.close()
	end)

	t.test("movimento: teleporte e speed sinalizam; teleporte do jogo não", function()
		local w = server()
		local player = newPlayer()
		w.join(player)
		w.advance(AntiCheat.GRACE + 1)
		w.move(player, Vector3.new(0, 300, 0), 0.25)
		w.move(player, Vector3.new(3, 300, 0), 0.25)
		expect.equal(#w.ac.admin.flagsOf(player), 0)
		w.move(player, Vector3.new(400, 300, 0), 0.25)
		w.move(player, Vector3.new(425, 300, 0), 0.25)
		local flags = w.ac.admin.flagsOf(player)
		expect.equal(flags[1].kind, "teleport")
		expect.equal(flags[2].kind, "speed")

		w.ac.allowTeleport(player)
		w.move(player, Vector3.new(2000, 300, 0), 0.25)
		w.move(player, Vector3.new(2001, 300, 0), AntiCheat.GRACE)
		expect.equal(#w.ac.admin.flagsOf(player), 2)
		w.close()
	end)

	t.test("dispensado (fly da staff) não é conferido; ao voltar, ganha a folga", function()
		local w = server()
		local player = newPlayer()
		w.join(player)
		w.advance(AntiCheat.GRACE + 1)
		w.guard.exempt(player, "fly", true)
		expect.equal(w.ac.isExempt(player), true)
		w.move(player, Vector3.new(0, 300, 0), 0.25)
		w.move(player, Vector3.new(500, 300, 0), 0.25)
		w.move(player, Vector3.new(1000, 300, 0), 0.25)
		expect.equal(#w.ac.admin.flagsOf(player), 0)
		w.guard.exempt(player, "fly", false)
		expect.equal(w.ac.isExempt(player), false)
		w.move(player, Vector3.new(1500, 300, 0), 0.25)
		expect.equal(#w.ac.admin.flagsOf(player), 0)
		w.close()
	end)

	t.test("noclip: atravessar uma parede grossa sinaliza", function()
		local w = server()
		local wall = Instance.new("Part")
		wall.Anchored = true
		wall.Size = Vector3.new(4, 20, 40)
		wall.CFrame = CFrame.new(5000, 300, 0)
		wall.Parent = workspace
		local player = newPlayer()
		w.join(player)
		w.advance(AntiCheat.GRACE + 1)
		w.move(player, Vector3.new(4996, 300, 0), 0.25)
		w.move(player, Vector3.new(5004, 300, 0), 0.5)
		wall:Destroy()
		local flags = w.ac.admin.flagsOf(player)
		expect.equal(#flags, 1)
		expect.equal(flags[1].kind, "noclip")
		w.close()
	end)

	t.test("staff vê offline, limpa, e só moderador+ recebe aviso", function()
		local w = server()
		local player = newPlayer()
		local staff = newPlayer()
		w.join(player)
		w.join(staff)
		w.perms.admin.addGroupAsync(staff.UserId, "moderador")
		w.ac.flag(player, "money", "item duplicado")
		expect.deepEqual(w.ac.watchers(), { staff })
		expect.equal(w.ac.admin.online()[1].player, player)
		expect.truthy(w.ac.admin.clearAsync(player.UserId))
		expect.equal(#w.ac.admin.flagsOf(player), 0)
		w.close()
	end)
end
