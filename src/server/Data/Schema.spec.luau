--!strict
-- Testes dos esquemas de dados: padrões, migrações e o que pode ser salvo.

local Schema = require(script.Parent.Schema)

return function(t)
	local expect = t.expect

	t.describe("validate", function()
		t.test("aceita um esquema completo", function()
			expect.equal(
				Schema.validate({
					version = 2,
					player = { coins = 0, items = { "a", "b" } },
					global = { cash = 0 },
					city = { treasury = 0 },
					migrations = {
						[2] = function(section)
							return section
						end,
					},
				}),
				nil
			)
			expect.equal(Schema.validate(nil), nil)
		end)

		t.test("recusa o que não dá para salvar ou não existe", function()
			expect.contains(Schema.validate({ player = { f = print } }) :: string, "function não pode ser salvo")
			expect.contains(Schema.validate({ player = { p = Vector3.zero } }) :: string, "Vector3 não pode ser salvo")
			expect.contains(Schema.validate({ player = { 1, nil, 3 } }) :: string, "buracos")
			-- selene: allow(mixed_table)
			expect.contains(Schema.validate({ player = { 1, x = 2 } }) :: string, "mistura")
			expect.contains(Schema.validate({ inventory = {} }) :: string, "DataSchema.inventory não existe")
			expect.contains(Schema.validate({ version = 0 }) :: string, "inteiro a partir de 1")
			expect.contains(
				Schema.validate({ version = 2, migrations = { [3] = print } }) :: string,
				"versão de destino"
			)
		end)
	end)

	t.describe("prepare", function()
		local SCHEMAS = {
			Bank = { version = 1, player = { money = 100, log = {} } },
			Bag = { version = 1, global = { slots = 9 } },
		}

		-- Perfil novo: cada módulo do escopo ganha a seção com os padrões.
		t.test("perfil novo recebe os padrões", function()
			local root, outcome = Schema.prepare({}, "player", SCHEMAS)
			expect.deepEqual(
				root,
				{ versions = { Bank = 1 }, modules = { Bank = { money = 100, log = {} } }, ops = {}, notices = {} }
			)
			expect.deepEqual(outcome, { failed = {}, notes = {} })
		end)

		-- Campo novo no esquema aparece; o que já existe não muda; módulo desligado fica intacto.
		t.test("completa o que falta sem mexer no resto", function()
			local data = { versions = { Bank = 1, Off = 3 }, modules = { Bank = { money = 7 }, Off = { x = 1 } } }
			local root = Schema.prepare(data, "player", SCHEMAS)
			expect.deepEqual(root.modules, { Bank = { money = 7, log = {} }, Off = { x = 1 } })
			expect.equal(root.versions.Off, 3)
		end)

		-- As migrações rodam em ordem, de cada versão para a seguinte.
		t.test("migra em ordem", function()
			local schemas = {
				Bank = {
					version = 3,
					player = { cents = 0, history = {} },
					migrations = {
						[2] = function(section)
							section.cents = section.money * 100
							section.money = nil
							return section
						end,
						[3] = function(section, scope)
							section.history = { `migrado em {scope}` }
						end,
					},
				},
			}
			local root, outcome =
				Schema.prepare({ versions = { Bank = 1 }, modules = { Bank = { money = 5 } } }, "player", schemas)
			expect.deepEqual(root.modules.Bank, { cents = 500, history = { "migrado em player" } })
			expect.equal(root.versions.Bank, 3)
			expect.deepEqual(outcome.notes, { "Bank: dados migrados da versão 1 para a 3" })
		end)

		-- Migração com erro: a seção fica como estava e o módulo fica sem dados.
		t.test("migração com erro não estraga os dados", function()
			local schemas = {
				Bank = {
					version = 2,
					player = { money = 0 },
					migrations = {
						[2] = function(section)
							section.money = nil
							error("quebrou")
						end,
					},
				},
			}
			local data = { versions = { Bank = 1 }, modules = { Bank = { money = 5 } } }
			local root, outcome = Schema.prepare(data, "player", schemas)
			expect.deepEqual(root.modules.Bank, { money = 5 })
			expect.equal(root.versions.Bank, 1)
			expect.contains(outcome.failed.Bank, "quebrou")
		end)

		-- Dados de uma versão mais nova que o código (servidor antigo): não migra, só avisa.
		t.test("versão mais nova que o código", function()
			local root, outcome =
				Schema.prepare({ versions = { Bank = 5 }, modules = { Bank = { money = 1 } } }, "player", SCHEMAS)
			expect.equal(root.versions.Bank, 5)
			expect.contains(outcome.notes[1], "versão 5")
		end)
	end)
end
