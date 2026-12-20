--!strict
-- Regras das denúncias: limites, ordem da fila, histórico de chat e retenção.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

return function(t)
	local expect = t.expect
	local Rules = require(ReplicatedStorage.Modules.Report.Rules)
	local manifest = require(ReplicatedStorage.Modules.Report)
	local config = manifest.Config

	local function summary(reporter: number, target: number, at: number): any
		return {
			at = at,
			reporter = reporter,
			reporterName = "A",
			target = target,
			targetName = "B",
			reason = "x",
			place = "geral-1",
		}
	end

	t.describe("Report.Rules", function()
		t.test("não denuncia a si mesmo nem antes do tempo", function()
			expect.equal(Rules.check({}, 1, 1, 0, 1000, config), "report.err.self")
			local problem, args = Rules.check({}, 1, 2, 980, 1000, config)
			expect.equal(problem, "report.err.cooldown")
			expect.equal(args and args.seconds, 40)
			expect.equal(Rules.check({}, 1, 2, 900, 1000, config), nil)
		end)

		t.test("no máximo 3 abertas, e a mesma pessoa só depois de 10 min", function()
			local queue = { ["1"] = summary(1, 2, 900), ["2"] = summary(1, 3, 900) }
			expect.equal(Rules.check(queue, 1, 2, 0, 1000, config), "report.err.same")
			expect.equal(Rules.check(queue, 1, 2, 0, 1600, config), nil)
			queue["3"] = summary(1, 4, 900)
			expect.equal(Rules.check(queue, 1, 5, 0, 1000, config), "report.err.maxOpen")
			expect.equal(Rules.check(queue, 9, 5, 0, 1000, config), nil)
		end)

		t.test("fila em ordem: a mais antiga primeiro", function()
			local list =
				Rules.ordered({ ["5"] = summary(1, 2, 300), ["2"] = summary(1, 2, 100), ["9"] = summary(1, 2, 100) })
			expect.deepEqual({ list[1].id, list[2].id, list[3].id }, { 2, 9, 5 })
		end)

		t.test("histórico de chat: guarda as últimas e esquece as velhas", function()
			local buffer = {}
			for i = 1, 5 do
				buffer = Rules.remember(buffer, { at = i * 10, text = `m{i}` }, i * 10, 3, 300)
			end
			expect.deepEqual({ buffer[1].text, buffer[3].text }, { "m3", "m5" })
			buffer = Rules.remember(buffer, { at = 500, text = "nova" }, 500, 3, 300)
			expect.equal(#buffer, 1)
			expect.equal(#Rules.recent({ { at = 10 }, { at = 400 } }, 500, 20, 300), 1)
		end)

		t.test("lista do perfil: mais nova primeiro, até 10, e fecha pelo número", function()
			local mine = {}
			for i = 1, 12 do
				Rules.addMine(mine, { id = i, status = "open" })
			end
			expect.equal(#mine, 10)
			expect.equal(mine[1].id, 12)
			expect.equal(Rules.closeMine(mine, 5, "punido"), true)
			expect.equal(mine[8].note, "punido")
			expect.equal(Rules.closeMine(mine, 1, ""), false)
		end)

		t.test("retenção: só os dias além do limite", function()
			local now = 90 * 86400 + 86400 * 10
			expect.deepEqual(Rules.expiredDays({ "1970-01-05", "1970-01-15", "1970-04-10" }, now, 90), { "1970-01-05" })
		end)
	end)
end
