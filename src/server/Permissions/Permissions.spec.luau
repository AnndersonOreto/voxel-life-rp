--!strict
-- Testes do serviço de permissões com o serviço de dados de verdade (ProfileStore em
-- modo simulado) e os grupos guardados em memória.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local DataService = require(script.Parent.Parent.Data)
local GroupStore = require(script.Parent.GroupStore)
local Permissions = require(script.Parent) :: any

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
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

	local OWNER_ID = 777

	local function newPlayer(userId: number?): any
		local player = Helpers.fakePlayer({ UserId = userId or math.random(1000, 2 ^ 30), Name = "Teste" })
		player.attributes = {}
		function player.SetAttribute(self: any, name: string, value: any)
			self.attributes[name] = value
		end
		function player.Kick() end
		return player
	end

	-- Um "servidor" com dados, permissões e os módulos de exemplo Eco e Staff.
	local function server(groupStore: any?)
		local players = { PlayerAdded = Signal.new(), PlayerRemoving = Signal.new(), list = {} }
		function players.GetPlayers(): { any }
			return players.list
		end
		local now = 1000
		local data = DataService.new({
			stores = mockFactory,
			city = { id = `perm-{math.random(1, 2 ^ 30)}`, season = 1 },
			players = players,
		})
		local perms = Permissions.new({
			data = data,
			groupStore = groupStore or GroupStore.memory(),
			players = players,
			owners = { [OWNER_ID] = true },
			expiryCheck = 0.05,
			clock = function()
				return now
			end,
		})
		local eco = perms.forModule("Eco", {
			["eco.balance"] = { description = "x", default = "default" },
			["eco.balance.others"] = { description = "x", default = "coordenador" },
			["eco.give"] = { description = "x", default = "administrador" },
		})
		local staff = perms.forModule("Staff", {
			["staff.kick"] = { description = "x", default = "moderador" },
		})
		perms.start()
		data.start()
		local world = {
			data = data,
			perms = perms,
			eco = eco,
			staff = staff,
			players = players,
			advance = function(by: number)
				now += by
			end,
		}
		function world.join(player: any)
			table.insert(players.list, player)
			players.PlayerAdded:Fire(player)
			local limit = os.clock() + 5
			while not (data.sessions[player] and data.sessions[player].ready) and os.clock() < limit do
				task.wait()
			end
			task.wait()
		end
		function world.leave(player: any)
			table.remove(players.list, table.find(players.list, player) :: number)
			players.PlayerRemoving:Fire(player)
		end
		function world.close()
			perms.stop()
			data.close()
		end
		return world
	end

	t.test("jogador comum: o do default, nada da staff", function()
		local w = server()
		local player = newPlayer()
		w.join(player)
		expect.truthy(w.eco.has(player, "eco.balance"))
		expect.falsy(w.eco.has(player, "eco.balance.others"))
		expect.falsy(w.staff.has(player, "staff.kick"))
		expect.equal(player.attributes.PermGroups, "default")
		w.close()
	end)

	t.test("dono fixo pelo ID tem tudo", function()
		local w = server()
		local owner = newPlayer(OWNER_ID)
		w.join(owner)
		expect.truthy(w.eco.has(owner, "eco.give"))
		expect.truthy(w.perms.admin.check(owner, "perm.group.edit").value)
		expect.equal(owner.attributes.PermGroups, "dono,default")
		w.close()
	end)

	-- O "Como testar" do VOX-9: moderador pode kick e não pode dar dinheiro.
	t.test("moderador: kick sim, eco give não", function()
		local w = server()
		local player = newPlayer()
		w.join(player)
		expect.truthy(w.perms.admin.addGroupAsync(player.UserId, "moderador"))
		expect.truthy(w.staff.has(player, "staff.kick"))
		expect.falsy(w.eco.has(player, "eco.give"))
		expect.equal(w.staff.limit(player, "staff.tempban.max"), 86400)
		expect.equal(player.attributes.PermGroups, "moderador,default")
		w.close()
	end)

	t.test("negação explícita vence o grupo", function()
		local w = server()
		local player = newPlayer()
		w.join(player)
		w.perms.admin.addGroupAsync(player.UserId, "administrador")
		expect.truthy(w.eco.has(player, "eco.give"))
		w.perms.admin.setNodeAsync(player.UserId, "eco.give", false)
		expect.falsy(w.eco.has(player, "eco.give"))
		expect.deepEqual(
			w.perms.admin.check(player, "eco.give"),
			{ value = false, source = "jogador", entry = "eco.give" }
		)
		w.perms.admin.unsetNodeAsync(player.UserId, "eco.give")
		expect.truthy(w.eco.has(player, "eco.give"))
		w.close()
	end)

	t.test("grupo temporário vence sozinho", function()
		local w = server()
		local player = newPlayer()
		w.join(player)
		local changes = 0
		w.perms.changed:Connect(function()
			changes += 1
		end)
		w.perms.admin.addGroupAsync(player.UserId, "moderador", 60)
		expect.truthy(w.staff.has(player, "staff.kick"))
		w.advance(61)
		task.wait(0.3)
		expect.falsy(w.staff.has(player, "staff.kick"))
		expect.truthy(changes >= 2, `avisos de mudança: {changes}`)
		w.close()
	end)

	t.test("mudança para jogador offline chega quando ele entra, e fica salva", function()
		local w = server()
		local userId = math.random(1000, 2 ^ 30)
		expect.truthy(w.perms.admin.addGroupAsync(userId, "coordenador"))
		local player = newPlayer(userId)
		w.join(player)
		task.wait(0.2)
		expect.truthy(w.eco.has(player, "eco.balance.others"))
		w.leave(player)
		task.wait(0.5)
		local info = w.perms.admin.infoAsync(userId)
		expect.equal(info and info.groups.coordenador, 0)
		w.close()
	end)

	t.test("grupo de cargo ligado pelo módulo", function()
		local w = server()
		local player = newPlayer()
		w.join(player)
		w.staff.defineRole("pm.comandante", { nodes = { ["pm.fire"] = true } })
		expect.falsy(w.perms.has(player, "pm.fire"))
		w.staff.setRole(player, "pm.comandante", true)
		expect.truthy(w.perms.has(player, "pm.fire"))
		expect.equal(player.attributes.PermGroups, "pm.comandante,default")
		local ok, problem = w.perms.admin.addGroupAsync(player.UserId, "pm.comandante")
		expect.falsy(ok)
		expect.contains(problem, "grupo de cargo")
		w.staff.setRole(player, "pm.comandante", false)
		expect.falsy(w.perms.has(player, "pm.fire"))
		w.close()
	end)

	t.test("staff cria, ajusta e apaga grupos (vale para todos os servidores)", function()
		local shared = GroupStore.memory()
		local a = server(shared)
		local player = newPlayer()
		a.join(player)
		expect.truthy(a.perms.admin.groupCreateAsync("streamer", "vip"))
		expect.truthy(a.perms.admin.groupSetAsync("streamer", "eco.give", true))
		a.perms.admin.addGroupAsync(player.UserId, "streamer")
		expect.truthy(a.eco.has(player, "eco.give"))

		local b = server(shared)
		expect.truthy(b.perms.admin.groupNodes("streamer")["eco.give"])

		local ok, problem = a.perms.admin.groupDeleteAsync("moderador")
		expect.falsy(ok)
		expect.contains(problem, "padrão")
		expect.truthy(a.perms.admin.groupDeleteAsync("streamer"))
		expect.falsy(a.eco.has(player, "eco.give"))
		a.close()
		b.close()
	end)

	t.test("grupo com fim: soma no que falta, tira, e vale para quem está fora", function()
		local w = server()
		local player = newPlayer()
		-- Nunca entrou: a operação espera, e já aparece na conta.
		expect.truthy(w.eco.extendAsync(player.UserId, "vip", 100, { id = "compra-1" }))
		local expires, online = w.eco.expiresAtAsync(player.UserId, "vip")
		expect.equal(expires, 1100)
		expect.equal(online, false)
		w.advance(50)
		w.join(player)
		expect.equal(w.eco.expiresAt(player, "vip"), 1150) -- conta a partir de quando ele entra
		expect.truthy(table.find(w.eco.groupsOf(player), "vip"))
		w.eco.extendAsync(player.UserId, "vip", 100, { id = "compra-2" })
		w.eco.extendAsync(player.UserId, "vip", 100, { id = "compra-2" }) -- a mesma: não soma
		expect.equal(w.eco.expiresAt(player, "vip"), 1250)
		w.eco.extendAsync(player.UserId, "vip", -150)
		expect.equal(w.eco.expiresAt(player, "vip"), 1100)
		w.advance(60)
		expect.equal(w.eco.expiresAt(player, "vip"), nil)
		w.eco.extendAsync(player.UserId, "vip", 100)
		expect.equal(w.eco.expiresAt(player, "vip"), 1210) -- já tinha acabado: conta de agora
		w.eco.extendAsync(player.UserId, "vip", -500)
		expect.equal(w.eco.expiresAt(player, "vip"), nil)
		-- Sem fim (dado por /perm) continua sem fim; nil tira.
		w.perms.admin.addGroupAsync(player.UserId, "vip")
		w.eco.extendAsync(player.UserId, "vip", 100)
		expect.equal(w.eco.expiresAt(player, "vip"), 0)
		w.eco.extendAsync(player.UserId, "vip", nil)
		expect.equal(w.eco.expiresAt(player, "vip"), nil)
		expect.throws(function()
			w.eco.extendAsync(player.UserId, "administrador", 100)
		end, "não pode ser dado")
		w.close()
	end)

	t.test("permissões inválidas no manifesto são recusadas", function()
		local w = server()
		expect.throws(function()
			w.perms.forModule("Bad", { ["Bad.Node"] = { description = "x" } })
		end, "inválido")
		expect.throws(function()
			w.perms.forModule("Bad", { ["bad.x"] = { description = "x", default = "chefe" } })
		end, "não é um grupo padrão")
		expect.throws(function()
			w.perms.forModule("Other", { ["eco.give"] = { description = "x" } })
		end, "já foi declarada por Eco")
		w.close()
	end)
end
