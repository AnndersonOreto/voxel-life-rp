--!strict
local Helpers = require(game:GetService("ServerStorage").Tests.Helpers)

local function fresh(): any
	return Helpers.requireFresh(script.Parent.Phone)
end

local function app(id: string, order: number): any
	return { id = id, name = "x", icon = "vida", colors = {}, order = order, draw = function() end }
end

return function(t: any)
	local expect = t.expect

	t.describe("Core.Phone", function()
		t.test("apps na ordem, cada um com o módulo dono", function()
			local Phone = fresh()
			Phone.forModule("Eco").app(app("banco", 30))
			Phone.forModule("Phone").app(app("perfil", 10))
			local list = Phone.apps()
			expect.equal(#list, 2)
			expect.equal(list[1].id, "perfil")
			expect.equal(Phone.ofModule("eco").id, "banco")
			expect.equal(Phone.ofModule("vip"), nil)
			expect.equal(Phone.find("banco").module, "Eco")
		end)

		t.test("dois módulos não registram o mesmo app", function()
			local Phone = fresh()
			Phone.forModule("Eco").app(app("banco", 30))
			expect.throws(function()
				Phone.forModule("Outro").app(app("banco", 1))
			end)
		end)

		t.test("pedaços do mesmo grupo ficam juntos, na ordem", function()
			local Phone = fresh()
			local function add(group: string, order: number)
				Phone.forModule("M").section({ app = "ajustes", group = group, order = order, draw = function() end })
			end
			add("idioma", 30)
			add("som", 20)
			add("som", 10)
			add("aviso", 40)
			local groups = Phone.groups("ajustes")
			expect.equal(#groups, 3)
			expect.equal(#groups[1], 2)
			expect.equal(groups[1][1].order, 10)
			expect.equal(groups[2][1].group, "idioma")
			expect.equal(#Phone.groups("perfil"), 0)
		end)

		t.test("bolinhas: só avisa quando o número muda", function()
			local Phone = fresh()
			local count = 0
			Phone.badged:Connect(function()
				count += 1
			end)
			local api = Phone.forModule("Messages")
			api.badge("mensagens", 2)
			api.badge("mensagens", 2)
			expect.equal(Phone.badges.mensagens, 2)
			api.badge("mensagens", 0)
			expect.falsy((Phone.badges.mensagens or 0) > 0)
			expect.equal(count, 2)
		end)

		t.test("um módulo abre um app e guarda o aparelho", function()
			local Phone = fresh()
			local seen = {}
			Phone.asked:Connect(function(id: string?)
				table.insert(seen, id or "fechar")
			end)
			local api = Phone.forModule("Messages")
			api.open("mensagens")
			api.close()
			expect.deepEqual(seen, { "mensagens", "fechar" })
		end)

		t.test("abrir e fechar avisa uma vez só", function()
			local Phone = fresh()
			local seen = {}
			Phone.toggled:Connect(function(open: boolean)
				table.insert(seen, open)
			end)
			Phone.setOpen(true)
			Phone.setOpen(true)
			Phone.setOpen(false)
			expect.deepEqual(seen, { true, false })
		end)
	end)
end
