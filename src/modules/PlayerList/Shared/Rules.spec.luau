--!strict
-- Testes da lista de jogadores: a ordem, quem aparece, o lugar das linhas e as etiquetas.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Marks = require(ReplicatedStorage.Modules.Chat.Marks)
local Rules = require(script.Parent.Rules)

return function(t)
	local expect = t.expect

	local function entry(name: string, level: number, rank: number?, hidden: boolean?): Rules.Entry
		return { name = name, level = level, rank = rank, hidden = hidden == true }
	end

	local function player(attributes: { [string]: any }): any
		return {
			GetAttribute = function(_self: any, name: string): any
				return attributes[name]
			end,
		}
	end

	t.test("staff primeiro pelo cargo, depois o maior nível, depois o nome", function()
		local list = {
			entry("zeca", 5),
			entry("Ana", 5),
			entry("Mod", 90, 4),
			entry("Alto", 300),
			entry("Dono", 0, 1),
			entry("Novo", 0),
		}
		table.sort(list, Rules.before)
		local names = {}
		for _, one in list do
			table.insert(names, one.name)
		end
		expect.equal(table.concat(names, " "), "Dono Mod Alto Ana zeca Novo")
	end)

	t.test("quem está no /vanish só aparece para a staff", function()
		expect.falsy(Rules.visible(entry("X", 1, 1, true), false))
		expect.truthy(Rules.visible(entry("X", 1, 1, true), true))
		expect.truthy(Rules.visible(entry("Y", 1), false))
	end)

	t.test("no PC enche a coluna; no celular vai de lado", function()
		local function at(index: number, count: number, columns: number, down: boolean): string
			local column, row = Rules.place(index, count, columns, down)
			return `{column},{row}`
		end
		expect.equal(at(1, 5, 2, true), "0,0")
		expect.equal(at(3, 5, 2, true), "0,2")
		expect.equal(at(4, 5, 2, true), "1,0")
		expect.equal(at(50, 50, 2, true), "1,24")
		expect.equal(at(2, 5, 2, false), "1,0")
		expect.equal(at(5, 5, 2, false), "0,2")
		expect.equal(at(3, 5, 1, false), "0,2")
		expect.equal(at(1, 1, 2, true), "0,0")
	end)

	t.test("a segunda coluna só abre com muita gente", function()
		expect.equal(Rules.columns(1, 25), 1)
		expect.equal(Rules.columns(25, 25), 1)
		expect.equal(Rules.columns(26, 25), 2)
		expect.equal(Rules.rows(26, 2), 13)
	end)

	t.test("celular, PC e console", function()
		expect.equal(Rules.device({ console = false, touch = true, mouse = false }), "phone")
		expect.equal(Rules.device({ console = false, touch = true, mouse = true }), "pc")
		expect.equal(Rules.device({ console = false, touch = false, mouse = true }), "pc")
		expect.equal(Rules.device({ console = true, touch = false, mouse = false }), nil)
	end)

	t.test("a etiqueta é o cargo; o VIP só aparece em quem não é staff", function()
		local function kind(attributes: { [string]: any }): string?
			local mark = Marks.main(player(attributes))
			return mark and mark.kind
		end
		expect.equal(kind({ ChatStaff = "administrador", ChatVip = true, ChatJob = "medico" }), "staff")
		expect.equal(kind({ ChatVip = true, ChatJob = "assassino" }), "vip")
		expect.equal(kind({ ChatJob = "medico", ChatTag = "Streamer" }), nil)
	end)

	t.test("o lugar do cargo na lista", function()
		local owner = Marks.rank(player({ ChatStaff = "dono" })) :: number
		local helper = Marks.rank(player({ ChatStaff = "ajudante" })) :: number
		expect.truthy(owner < helper)
		-- Um cargo criado depois fica no fim da staff, mas antes de quem não é.
		expect.truthy(Marks.rank(player({ ChatStaff = "estagiario" })) :: number > helper)
		expect.equal(Marks.rank(player({})), nil)
	end)
end
