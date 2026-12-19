--!strict
-- Testes da localização: de onde vem cada texto, plural, idioma do jogador e /lang missing.

local ServerStorage = game:GetService("ServerStorage")

local Localization = require(script.Parent.Localization)
local Logger = require(script.Parent.Logger)

return function(t)
	local expect = t.expect
	local Helpers = require(ServerStorage.Tests.Helpers)

	local CATALOG = {
		["pt-br"] = {
			["shop.title"] = "Loja",
			["shop.price"] = "Preço: {value}",
			["shop.items.one"] = "{count} item",
			["shop.items.other"] = "{count} itens",
			["shop.items.zero"] = "Nenhum item",
		},
		en = {
			["shop.title"] = "Shop",
			["shop.price"] = "Price: {value}",
			["shop.items.one"] = "{count} item",
			["shop.items.other"] = "{count} items",
			["shop.items.zero"] = "No items",
		},
	}

	local quiet = Logger.new("Lang")
	quiet.warn = function() end

	local function make()
		return Localization.new(CATALOG, { log = quiet })
	end

	t.describe("format", function()
		t.test("texto do código no idioma pedido", function()
			local localizer = make()
			expect.equal(localizer:format("pt-br", "shop.price", { value = 10 }), "Preço: 10")
			expect.equal(localizer:format("en", "shop.price", { value = 10 }), "Price: 10")
		end)

		-- Texto que falta em en usa o de pt-br.
		t.test("falta no idioma usa pt-br", function()
			local localizer = Localization.new({ ["pt-br"] = { ["a.b"] = "Só em português" } }, { log = quiet })
			expect.equal(localizer:format("en", "a.b"), "Só em português")
		end)

		-- Idioma que o jogo não tem usa pt-br.
		t.test("idioma desconhecido usa pt-br", function()
			local localizer = make()
			expect.equal(localizer:format("es", "shop.title"), "Loja")
		end)

		-- Chave que não existe aparece como a própria chave e vai para o /lang missing.
		t.test("chave sem texto", function()
			local localizer = make()
			expect.equal(localizer:format("pt-br", "shop.nada"), "shop.nada")
			expect.contains(localizer:missing(), "chave usada no código sem texto: shop.nada")
		end)
	end)

	t.describe("plural", function()
		t.test("escolhe one, other e zero", function()
			local localizer = make()
			expect.equal(localizer:plural("pt-br", "shop.items", 1), "1 item")
			expect.equal(localizer:plural("pt-br", "shop.items", 3), "3 itens")
			expect.equal(localizer:plural("en", "shop.items", 3), "3 items")
			expect.equal(localizer:plural("en", "shop.items", 0), "No items")
		end)

		-- Sem ".zero", o zero usa ".other".
		t.test("zero sem chave própria usa other", function()
			local localizer = Localization.new({
				["pt-br"] = { ["bag.slots.one"] = "{count} vaga", ["bag.slots.other"] = "{count} vagas" },
				en = { ["bag.slots.one"] = "{count} slot", ["bag.slots.other"] = "{count} slots" },
			}, { log = quiet })
			expect.equal(localizer:plural("pt-br", "bag.slots", 0), "0 vagas")
		end)
	end)

	t.describe("missing", function()
		-- Texto que só existe em um idioma aparece na lista, com os problemas dos arquivos.
		t.test("lista o que falta em cada idioma", function()
			local localizer = Localization.new(
				{ ["pt-br"] = { ["half.a"] = "A {x}" } },
				{ log = quiet, problems = { "en_us.txt:3: half.b repetida" } }
			)
			expect.deepEqual(localizer:missing(), { "en: falta half.a", "en_us.txt:3: half.b repetida" })
		end)
	end)

	t.describe("languageOf", function()
		-- Escolha do jogador primeiro; depois o idioma da conta.
		t.test("idioma do jogador", function()
			expect.equal(Localization.languageOf(Helpers.fakePlayer({ Language = "en", LocaleId = "pt-br" })), "en")
			expect.equal(Localization.languageOf(Helpers.fakePlayer({ LocaleId = "es-es" })), "en")
			expect.equal(Localization.languageOf(Helpers.fakePlayer({ LocaleId = "pt-pt" })), "pt-br")
			expect.equal(Localization.languageOf("en"), "en")
			expect.equal(Localization.languageOf("en-gb"), "en")
		end)

		-- No servidor, sem alvo, é pt-br.
		t.test("sem alvo no servidor é pt-br", function()
			expect.equal(Localization.languageOf(nil), "pt-br")
		end)
	end)

	t.describe("contextFunctions", function()
		t.test("text, plural e language usam o alvo", function()
			local fns = Localization.contextFunctions(make())
			local bob = Helpers.fakePlayer({ Language = "en" })
			expect.equal(fns.text("shop.title", nil, bob), "Shop")
			expect.equal(fns.plural("shop.items", 2, nil, bob), "2 items")
			expect.equal(fns.language(bob), "en")
			expect.equal(fns.text("shop.title"), "Loja")
		end)
	end)
end
