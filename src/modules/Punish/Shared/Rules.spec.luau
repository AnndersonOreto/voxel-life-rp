--!strict
-- Regras das punições: cargo, limites de tempo, mute e histórico.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

return function(t)
	local expect = t.expect
	local Rules = require(ReplicatedStorage.Modules.Punish.Rules)

	t.describe("Punish.Rules", function()
		t.test("só pune cargo abaixo; o dono pune todos e só o dono pune o dono", function()
			expect.equal(Rules.outranks(40, false, 20, false), true)
			expect.equal(Rules.outranks(40, false, 40, false), false)
			expect.equal(Rules.outranks(20, false, 40, false), false)
			expect.equal(Rules.outranks(100, true, 100, false), true)
			expect.equal(Rules.outranks(80, false, 100, true), false)
			expect.equal(Rules.outranks(100, true, 100, true), true)
		end)

		t.test("limite de tempo do cargo", function()
			expect.equal(Rules.durationProblem(600, 1800), nil)
			expect.equal(Rules.durationProblem(3600, 1800), "punish.err.limit")
			expect.equal(Rules.durationProblem(600, nil), "punish.err.noLimit")
			expect.equal(Rules.durationProblem(nil, 1800), "punish.err.forever")
			expect.equal(Rules.durationProblem(nil, math.huge), nil)
		end)

		t.test("mute com fim, para sempre e sem mute", function()
			expect.equal(Rules.muted(0, 100), false)
			expect.equal(Rules.muted(150, 100), true)
			expect.equal(Rules.muted(100, 100), false)
			expect.equal(Rules.muted(Rules.FOREVER, 100), true)
		end)

		t.test("advertências somam, o ban automático zera e o unwarn não fica negativo", function()
			local section = { warns = 0, history = {} }
			Rules.applyOp(section, { op = "warn", entry = { kind = "warn", at = 1 } }, 100, 0)
			Rules.applyOp(section, { op = "warn", entry = { kind = "warn", at = 2 } }, 100, 0)
			expect.equal(section.warns, 2)
			expect.equal(Rules.warnReachesLimit(2, 3), true)
			expect.equal(Rules.warnReachesLimit(1, 3), false)
			Rules.applyOp(section, {
				op = "warn",
				entry = { kind = "warn", at = 3 },
				banEntry = { kind = "ban", at = 3, duration = 3600 },
			}, 100, 0)
			expect.equal(section.warns, 0)
			expect.equal(#section.history, 4)
			expect.equal(section.history[4].kind, "ban")
			section.warns = 1
			Rules.applyOp(section, { op = "unwarn", amount = 5, entry = { kind = "unwarn", at = 4 } }, 100, 0)
			expect.equal(section.warns, 0)
		end)

		t.test("histórico corta os mais velhos e conta por tipo", function()
			local history = {}
			for index = 1, 5 do
				Rules.addHistory(history, { kind = if index % 2 == 0 then "warn" else "mute", at = index }, 3)
			end
			expect.equal(#history, 3)
			expect.equal(history[1].at, 3)
			expect.equal(Rules.count(history, "warn"), 1)
		end)
	end)
end
