--!strict
-- Testes do salário: a profissão, o imposto e o extra do VIP, quando e para quem.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Signal = require(ReplicatedStorage.Shared.Core.Signal)
	local manifest = require(ReplicatedStorage.Modules.Salary) :: any

	type Setup = { job: number?, vip: number?, full: boolean?, tax: number? }

	local function setup(options: Setup)
		local got = { paid = {} :: { any }, taxed = 0, shown = {} :: { any } }
		local level = { LevelUp = Signal.new() }
		local modules: { [string]: any } = {
			Level = level,
			Jobs = {
				salaryOf = function(): number
					return options.job or 0
				end,
			},
			Vip = {
				salary = function(): number
					return options.vip or 0
				end,
			},
			Eco = {
				add = function(_player: any, account: string, amount: number, key: string): boolean
					if options.full then
						return false
					end
					table.insert(got.paid, { account = account, amount = amount, key = key })
					return true
				end,
				tax = function(amount: number): boolean
					got.taxed += amount
					return true
				end,
			},
		}
		local ctx: any = Helpers.makeContext(manifest, {
			getModule = function(name: string): any
				return modules[name]
			end,
			hud = {
				label = function(_player: any, _place: string, key: string, args: any)
					table.insert(got.shown, { key = key, args = args })
				end,
			},
		})
		ctx.config.tax = options.tax or 10
		Helpers.requireFresh(script.Parent).init(ctx)
		return level, got, Helpers.fakePlayer({ UserId = 1, Name = "Ana" }), ctx
	end

	t.test("a cada nível ganho jogando, o salário cai no banco e o imposto vai para o Tesouro", function()
		local level, got, ana = setup({ job = 10000 })
		level.LevelUp:Fire(ana, 1, 1, "time")
		expect.deepEqual(got.paid, { { account = "bank", amount = 9000, key = "salary.entry.job" } })
		expect.equal(got.taxed, 1000)
		expect.equal(got.shown[1].key, "salary.paid.job.tax")
		expect.equal(got.shown[1].args.amount, "$9.000")
		-- Dois níveis de uma vez: duas horas.
		level.LevelUp:Fire(ana, 3, 2, "time")
		expect.equal(got.paid[2].amount, 18000)
		expect.equal(got.taxed, 3000)
	end)

	t.test("o extra do VIP vem junto e não paga imposto", function()
		local level, got, ana = setup({ job = 150, vip = 2000 })
		level.LevelUp:Fire(ana, 1, 1, "time")
		expect.equal(got.paid[1].amount, 135)
		expect.equal(got.paid[2].amount, 2000)
		expect.equal(got.paid[2].key, "salary.entry.vip")
		expect.equal(got.taxed, 15)
		expect.equal(#got.shown, 1)
		expect.equal(got.shown[1].key, "salary.paid.job.tax.vip")
		expect.equal(got.shown[1].args.vip, "$2.000")
	end)

	t.test("VIP desempregado recebe só o extra", function()
		local level, got, ana = setup({ vip = 2000 })
		level.LevelUp:Fire(ana, 1, 1, "time")
		expect.equal(#got.paid, 1)
		expect.equal(got.taxed, 0)
		expect.equal(got.shown[1].key, "salary.paid.vip")
	end)

	t.test("nível dado pela staff e quem não tem salário não recebem", function()
		local level, got, ana = setup({ job = 150, vip = 2000 })
		level.LevelUp:Fire(ana, 50, 50, "staff")
		expect.equal(#got.paid, 0)
		level, got, ana = setup({})
		level.LevelUp:Fire(ana, 1, 1, "time")
		expect.equal(#got.paid, 0)
		expect.equal(#got.shown, 0)
	end)

	t.test("o imposto começa em 0%", function()
		expect.equal(manifest.Config.tax, 0)
	end)

	t.test("sem imposto, o salário vem inteiro; com 100%, vai todo para o Tesouro", function()
		local level, got, ana = setup({ job = 100, tax = 0 })
		level.LevelUp:Fire(ana, 1, 1, "time")
		expect.equal(got.paid[1].amount, 100)
		expect.equal(got.shown[1].key, "salary.paid.job")
		level, got, ana = setup({ job = 100, tax = 100 })
		level.LevelUp:Fire(ana, 1, 1, "time")
		expect.equal(#got.paid, 0)
		expect.equal(got.taxed, 100)
	end)

	t.test("se o banco recusar, não cobra imposto nem avisa que pagou", function()
		local level, got, ana = setup({ job = 100, vip = 2000, full = true })
		level.LevelUp:Fire(ana, 1, 1, "time")
		expect.equal(#got.paid, 0)
		expect.equal(got.taxed, 0)
		expect.equal(#got.shown, 0)
	end)

	t.test("/salary tick paga uma hora na hora", function()
		local _, got, ana, ctx = setup({ job = 100 })
		expect.equal(ctx.commands.run(ana, "salary tick")[1].kind, "ok")
		expect.equal(got.paid[1].amount, 90)
		local away = { userId = 9, name = "Beto" }
		expect.equal(ctx.commands.run(ana, "salary tick", { target = away })[1].key, "salary.err.notHere")
	end)
end
