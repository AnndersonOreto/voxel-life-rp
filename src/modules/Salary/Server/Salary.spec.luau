--!strict
-- Testes do salário extra do VIP: quem recebe, quanto e quando.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)
	local Signal = require(ReplicatedStorage.Shared.Core.Signal)
	local manifest = require(ReplicatedStorage.Modules.Salary) :: any

	local function setup(salary: number, full: boolean?)
		local paid: { any } = {}
		local level = { LevelUp = Signal.new() }
		local modules: { [string]: any } = {
			Level = level,
			Vip = {
				salary = function(): number
					return salary
				end,
			},
			Eco = {
				add = function(_player: any, account: string, amount: number, key: string): boolean
					if full then
						return false
					end
					table.insert(paid, { account = account, amount = amount, key = key })
					return true
				end,
			},
		}
		local shown: { any } = {}
		local ctx: any = Helpers.makeContext(manifest, {
			getModule = function(name: string): any
				return modules[name]
			end,
			hud = {
				label = function(_player: any, _place: string, key: string, args: any)
					table.insert(shown, { key = key, amount = args.amount })
				end,
			},
		})
		Helpers.requireFresh(script.Parent).init(ctx)
		return level, paid, shown, Helpers.fakePlayer({ UserId = 1, Name = "Ana" })
	end

	t.test("o VIP recebe no banco a cada nível ganho jogando", function()
		local level, paid, shown, ana = setup(2000)
		level.LevelUp:Fire(ana, 1, 1, "time")
		expect.deepEqual(paid, { { account = "bank", amount = 2000, key = "salary.entry.vip" } })
		expect.equal(shown[1].key, "salary.paid.vip")
		expect.equal(shown[1].amount, "$2.000")
		-- Dois níveis de uma vez: duas horas.
		level.LevelUp:Fire(ana, 3, 2, "time")
		expect.equal(paid[2].amount, 4000)
	end)

	t.test("nível dado pela staff e quem não é VIP não recebem", function()
		local level, paid, shown, ana = setup(2000)
		level.LevelUp:Fire(ana, 50, 50, "staff")
		expect.equal(#paid, 0)
		level, paid, shown, ana = setup(0)
		level.LevelUp:Fire(ana, 1, 1, "time")
		expect.equal(#paid, 0)
		expect.equal(#shown, 0)
	end)

	t.test("se o banco recusar, não avisa que pagou", function()
		local level, paid, shown, ana = setup(2000, true)
		level.LevelUp:Fire(ana, 1, 1, "time")
		expect.equal(#paid, 0)
		expect.equal(#shown, 0)
	end)
end
