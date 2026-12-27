--!strict
local Notices = require(script.Parent.Notices)
local Signal = require(script.Parent.Signal)

local QUIET: any = { warn = function() end, info = function() end }

return function(t: any)
	local expect = t.expect

	t.describe("Core.Notices", function()
		t.test("os avisos dos dados levam o módulo da chave; os do ctx.phone, o de quem mandou", function()
			local sent = {}
			local notices = Notices.new({
				log = QUIET,
				text = function(player: any, key: string, args: any): string
					return `{player}:{key}:{args and args.n or "-"}`
				end,
				send = function(...)
					table.insert(sent, { ... })
				end,
			})
			local noticed = Signal.new()
			notices.watch(noticed)
			noticed:Fire("Ana", { key = "eco.notice.got", args = { n = 5 } })
			notices.forModule("Vip").notify("Leo", "vip.oi")
			expect.deepEqual(sent[1], { "Notice", "Ana", "Ana:eco.notice.got:5", "eco" })
			expect.deepEqual(sent[2], { "Push", "Leo", "Leo:vip.oi:-", "Vip" })
		end)

		t.test("texto que falha vira a própria chave", function()
			local sent = {}
			local notices = Notices.new({
				log = QUIET,
				text = function(): string
					error("sem texto")
				end,
				send = function(...)
					table.insert(sent, { ... })
				end,
			})
			notices.forModule("Vip").notify("Leo", "vip.oi")
			expect.equal(sent[1][3], "vip.oi")
		end)
	end)
end
