--!strict
-- Testes das profissões (VOX-47): quem pode pegar a vaga, a espera, a experiência, os cargos e os
-- comandos da staff.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Catalog = require(ReplicatedStorage.Modules.Jobs.Catalog)
	local Colors = require(ReplicatedStorage.Shared.Jobs).Colors
	local manifest = require(ReplicatedStorage.Modules.Jobs) :: any

	local NOW = 1_000_000

	local function setup(ranks: any)
		local Jobs = Helpers.requireFresh(script.Parent)
		local world = { level = 100, vip = false, now = NOW, tags = {} :: { any }, where = Vector3.zero }
		local modules: { [string]: any } = {
			Chat = {
				setJob = function(_player: any, id: string?)
					table.insert(world.tags, id or "nenhuma")
				end,
			},
			Level = {
				get = function(): any
					return { level = world.level, xp = 0 }
				end,
			},
			Vip = {
				is = function(): boolean
					return world.vip
				end,
			},
		}
		local points = {}
		for _, job in Catalog.LIST do
			table.insert(points, {
				kind = "vaga",
				fields = { profissao = job.id, ativo = true },
				part = { Position = Vector3.zero },
			})
		end
		local ctx: any = Helpers.makeContext(manifest, {
			getModule = function(name: string): any
				return modules[name]
			end,
			markers = {
				get = function(): any
					return points
				end,
			},
		})
		Jobs.services = {
			now = function(): number
				return world.now
			end,
			players = function(): { any }
				return {}
			end,
			position = function(): Vector3?
				return world.where
			end,
		}
		Jobs.init(ctx)
		Jobs.define("medico", { ranks = ranks })
		Jobs.define("piloto")
		local ana = Helpers.fakePlayer({ UserId = 1, Name = "Ana" })
		ctx.data.online[1] = ana
		ctx.data.ready:Fire(ana)
		return Jobs, ctx, ana, world
	end

	local function target(player: any): any
		return { name = player.Name, userId = player.UserId, player = player }
	end

	t.test("toda profissão do catálogo tem cor, nome, descrição e valores no Config", function()
		local ctx = Helpers.makeContext(manifest)
		for _, job in Catalog.LIST do
			expect.truthy(Colors[job.id])
			for _, language in { "pt-br", "en" } do
				expect.notEqual(ctx.text(`core.job.{job.id}`, nil, language), `core.job.{job.id}`)
				expect.notEqual(ctx.text(`jobs.about.{job.id}`, nil, language), `jobs.about.{job.id}`)
				if job.extra then
					expect.notEqual(ctx.text(`jobs.extra.{job.id}`, nil, language), `jobs.extra.{job.id}`)
				end
			end
			expect.equal(ctx.config[Catalog.configKey("salary", job.id)], job.salary)
			expect.equal(ctx.config[Catalog.configKey("level", job.id)], job.level)
		end
		expect.equal(Catalog.configKey("salary", "pescador"), "salaryPescador")
	end)

	t.test("começa Desempregado e vira Aposentado no nível 100", function()
		local Jobs, _, ana, world = setup()
		expect.equal(Jobs.get(ana), "desempregado")
		expect.equal(Jobs.salaryOf(ana), 0)
		world.level = 99
		local ok, key, args = Jobs.take(ana, "aposentado")
		expect.falsy(ok)
		expect.equal(key, "jobs.err.level")
		expect.equal(args.level, 100)
		world.level = 100
		local changes = {}
		Jobs.Changed:Connect(function(_player: any, new: string, old: string)
			table.insert(changes, `{old}>{new}`)
		end)
		expect.truthy(Jobs.take(ana, "aposentado"))
		expect.equal(Jobs.get(ana), "aposentado")
		expect.equal(Jobs.salaryOf(ana), 10000)
		expect.deepEqual(changes, { "desempregado>aposentado" })
		expect.equal(world.tags[#world.tags], "aposentado")
	end)

	t.test("espera 10 minutos entre uma troca e outra, e sair pode sempre", function()
		local Jobs, _, ana, world = setup()
		Jobs.take(ana, "aposentado")
		world.now += 60
		local ok, key, args = Jobs.take(ana, "medico")
		expect.falsy(ok)
		expect.equal(key, "jobs.err.wait")
		expect.equal(args.time, "9m")
		expect.truthy(Jobs.take(ana, "desempregado"))
		expect.equal(world.tags[#world.tags], "nenhuma")
		-- Sair não livra da espera.
		_, key = Jobs.take(ana, "medico")
		expect.equal(key, "jobs.err.wait")
		world.now += 540
		expect.truthy(Jobs.take(ana, "medico"))
	end)

	t.test("recusa longe do expositor, vaga em breve, a mesma profissão, sem VIP e profissão inventada", function()
		local Jobs, _, ana, world = setup()
		local function why(id: string): string
			local _, key = Jobs.take(ana, id)
			return key
		end
		expect.equal(why("pescador"), "jobs.err.soon")
		expect.equal(why("desempregado"), "jobs.err.mine")
		expect.equal(why("astronauta"), "jobs.err.unknown")
		expect.equal(why("piloto"), "jobs.err.vip")
		world.vip = true
		world.where = Vector3.new(50, 0, 0)
		expect.equal(why("piloto"), "jobs.err.far")
		expect.equal(Jobs.get(ana), "desempregado")
	end)

	t.test("a experiência sobe de cargo sozinha e fica guardada ao trocar", function()
		local Jobs, _, ana = setup({
			{ id = "enfermeiro", xp = 0 },
			{ id = "clinico", xp = 100, salary = 1500 },
			{ id = "doutor" }, -- só pela staff
		})
		Jobs.take(ana, "medico")
		expect.equal(Jobs.rankOf(ana), "enfermeiro")
		expect.equal(Jobs.salaryOf(ana), 1200)
		Jobs.addXp(ana, 5000)
		expect.equal(Jobs.rankOf(ana), "clinico")
		expect.equal(Jobs.salaryOf(ana), 1500)
		Jobs.setRank(ana, "doutor")
		expect.equal(Jobs.rankOf(ana), "doutor")
		Jobs.leave(ana)
		expect.equal(Jobs.rankOf(ana), nil)
		expect.equal(Jobs.xpOf(ana), 0)
	end)

	t.test("a staff põe, tira, muda a experiência e zera a espera", function()
		local Jobs, ctx, ana, world = setup({ { id = "enfermeiro", xp = 0 }, { id = "doutor", xp = 50 } })
		local boss = Helpers.fakePlayer({ UserId = 2, Name = "Chefe" })
		ctx.perms.ranks[2] = { 100, true }
		world.level = 0
		local run = ctx.commands.run
		expect.equal(run(boss, "job set", { target = target(ana), job = "medico" })[1].key, "jobs.staff.set")
		expect.equal(Jobs.get(ana), "medico")
		run(boss, "job xp add", { target = target(ana), value = 60 })
		expect.equal(Jobs.rankOf(ana), "doutor")
		expect.equal(run(boss, "job rank set", { target = target(ana), rank = "rei" })[1].key, "jobs.err.noRank")
		run(boss, "job remove", { target = target(ana) })
		expect.equal(Jobs.get(ana), "desempregado")
		expect.equal(run(boss, "job remove", { target = target(ana) })[1].key, "jobs.err.none")
		world.level = 100
		Jobs.take(ana, "aposentado")
		run(boss, "job cooldown reset", { target = target(ana) })
		expect.truthy(Jobs.take(ana, "medico"))
		-- Quem tem cargo igual ou acima não é mexido.
		expect.equal(run(ana, "job set", { target = target(boss), job = "medico" })[1].key, "jobs.err.rank")
	end)

	t.test("proibido de uma profissão sai dela e não volta até o prazo", function()
		local Jobs, ctx, ana, world = setup()
		local boss = Helpers.fakePlayer({ UserId = 2, Name = "Chefe" })
		ctx.perms.ranks[2] = { 100, true }
		Jobs.take(ana, "medico")
		ctx.commands.run(boss, "job ban", { target = target(ana), job = "medico", duration = 7200 })
		expect.equal(Jobs.get(ana), "desempregado")
		world.now += 3600
		local _, key, args = Jobs.take(ana, "medico")
		expect.equal(key, "jobs.err.banned")
		expect.equal(args.time, "1h")
		ctx.commands.run(boss, "job unban", { target = target(ana), job = "medico" })
		expect.truthy(Jobs.take(ana, "medico"))
	end)
end
